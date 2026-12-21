# Architecture

Three layers with one dependency direction:

```
scripts/ui, scripts/apartment, scripts/player, scripts/town      views
                 |
                 v
scripts/core, scripts/simulation                                 rules + state,
                                                                 no scenes, no Controls
                 |
                 v
scripts/data  +  resources/*.tres                                static content
```

The simulation never references a scene, a Control or a Node3D. The UI and the
3D world are views over it. That is what lets a test bot play whole weeks
headlessly through the same API the game uses.

## Directory layout

```
scenes/              main.tscn plus one folder each for main_menu, apartment, player, ui
scripts/core/        GameManager, TimeManager, PlayerStats, EconomyManager,
                     SaveManager, Bus, Cfg, audio, prefs, main (screen flow)
scripts/simulation/  Home, Needs, Boss, Coach, Activities
scripts/data/        Resource classes (one per content type) and Db
scripts/player/      Player (first person), Character (the body in the menus)
scripts/apartment/   World, Apartment, Interactable, Holdable, Kit, FoodKit
scripts/town/        Town, TownPerson
scripts/ui/          HUD, menus, the opening cards, the end screen, shared widgets
resources/           all authored content, as .tres
tests/               headless tests and the screenshot/autoplay harness
tools/               setup, validation, tests, screenshots, audio generation
```

## The systems

`Game` (GameManager) is the composition root: it creates one instance of each
system as a child node and exposes it as a typed member.

| Access | Class | Responsibility |
| --- | --- | --- |
| `Game` | GameManager | Run lifecycle, difficulty and pressure, the list of bars, warnings, the night, winning and losing, run statistics |
| `Game.time` | TimeManager | The clock (`day`, `minute`), advancing it, fast-forward |
| `Game.stats` | PlayerStats | The four bars everybody has: Food, Sleep, Fun, Job. What each does by itself every minute |
| `Game.needs` | Needs | Habits (one more bar each), and what a cigarette, a drink, a joint or a line does to anybody |
| `Game.economy` | EconomyManager | Money: pay by the minute, spending, the portfolio |
| `Game.activities` | Activities | The one thing you are sat doing (working, the TV, a nap) and its per-minute effects |
| `Game.home` | Home | What every object in the flat and the street does; loose items, pockets, shops, eating |
| `Game.boss` | Boss | When he rings, picking up, missing him, the smoke break |
| `Game.coach` | Coach | The opening cards and the WHAT NOW advice |
| `Game.saves` | SaveManager | The one save, and the record of the longest run |

Every system extends `GameSystem`: `setup_run()` (a new week), `new_day()`
(every morning after the first), `save_state()` and `load_state()`.

### Autoloads

`Bus` (signals between the simulation and the views), `Game`, `Sfx` (audio),
`Prefs` (settings).

### A minute

`TimeManager.tick()` is one game minute, in this order:

1. the clock moves (midnight rolls the day over);
2. `Activities.tick()`: what you are sat doing adds its `per` to the bars;
3. `minute_passed` is emitted (views only);
4. `Game.after_minute()`: `PlayerStats.tick()` (every bar's own rate, and pay
   while working), `Needs.tick()`, `Home.tick()` (the pizza), `Boss.tick()`,
   then the low/critical warnings, muttering, and the fixed points of the day
   (09:00, 12:00, 17:00).

In play `_process` calls it at `Cfg.MIN_PER_SEC` times `speed`; tests and bots
set `time.manual` and call `time.advance(n)`. Either way a run is the same
sequence of ticks.

### The bars: one write path

`PlayerStats.add(stat, delta, reason)` is the only way a core bar changes
during play. It multiplies gains by the character's trait for that bar
(`GAIN_TRAIT`), clamps, emits `changed`, and calls `Game.lose(stat)` at zero.
`PlayerStats.rates()` is what each bar does by itself this minute, and is the
only place the drain constants are read. `Needs` does the same for habits.

`Game.bars()`, `bar_value(id)`, `bar_info(id)`, `bar_rate(id)` and
`minutes_left(id)` treat the four bars and the habits as one list, which is
what the HUD, the coach and the end screen use.

`set_value()` and `set_level()` bypass the rules; only the night and the
tests use them.

### Traits and states

`Game.factor(key)` is the character's trait (`CharacterDef.traits[key]`,
default 1) times `Needs.mod(key)`, what being drunk, high or buzzing does to
it. Every rule that a character or a state can change asks for a factor by
name: `speed`, `hunger`, `tired`, `rest`, `slack`, `work`, `pay`, `food`,
`fun`, `call`, `grind`. Nothing in the rules names a character.
`Game.quirk(id)` is for the five things only one character does.

`trait` is a reserved word in GDScript, which is why the function is not
called that.

### State and saving

All run state lives in the systems and in a few fields of `Game` (`player`,
`flags`, `week`, `rng`). `Game.save_state()` asks each system for a
Dictionary; `SaveManager` writes it with `FileAccess.store_var` (objects
disabled) alongside a small `meta` for the Continue button. A save whose
`SAVE_VERSION` differs is ignored rather than half loaded. Ending a run
deletes the save and updates `best.cfg`.

### Static content is Resources

`Db` loads every `.tres` under `resources/` once and flattens each to a
Dictionary keyed by id: `Db.difficulties`, `Db.foods`, `Db.characters`,
`Db.texts`. The simulation works with those Dictionaries and never mutates
them.

| Kind | Class | Folder |
| --- | --- | --- |
| Difficulty | `DifficultyDef` | `resources/balancing` |
| Food, drink and vices | `FoodDef` | `resources/food` |
| Character | `CharacterDef` | `resources/characters` |
| Lines people say | `TextBankDef` | `resources/text` |

### Randomness

`Game.rng` is seeded per run. Anything that should not depend on what the
player did (the boss's calls, shop stock, what is lying about in the morning,
the portfolio, muttering) rolls its own dice seeded from `[rng.seed, day,
name]`, so the same seed is the same week whatever you do in it.

## Home: objects are ids

The 3D world knows object ids and nothing about rules. For an object it asks
`Game.home.options(id)`, which returns a list of `{id, label, hint, ok, why}`,
and calls `Game.home.use(id, option_id)`. One option runs on E; several open a
list. An object with no options is not selectable (`Home.usable`), which is
how furniture that does nothing stays out of the way.

Sit-down things are rows of `Home.TIMED`: where, a label, how long, how fast
time runs, and `per`, what is added to which bar every minute. `open: true`
runs until stopped (work). Adding a way to have Fun is one row and one line
in `options()`.

Loose items are dictionaries in `Home.items` (`{id, food, bites, hot, trash,
spot, at}`); `held` and `pockets` hold ids. The world gives each a `Holdable`
body and keeps the bodies in step with the list on `Bus.items_changed`.
`Home.fills(def)` is what a whole item does to which bar; `bite_view(item)` is
what the next go at it would do, which is what the HUD shows.

For the coach and the bots: `carried_for(bar)`, `loose_for(bar)`,
`supplier(bar)` (the nearest open shop selling something for a bar that you
can afford) and `pizza_ok()`.

## Coach: advice a program can follow

`Coach.advice()` returns `{text, at, urgent, do}`. `text` is the WHAT NOW
line; `at` is an object id, `item:<id>` or `front_door`, where the world hangs
the yellow point (`World.marker_point`); `do` is the same advice as data:
`{k: "use", thing, opt}`, `{k: "eat", item}`, `{k: "pick", item}`, `{k: "buy",
shop, what}`, `{k: "stop"}` or `{k: "wait"}`.

Two bots carry `do` out. `tests/run_test` does it headlessly, charging game
minutes for every walk (`WALK`), and is the balance test: if following the
advice stops being enough, it fails. `tests/harness/shots.gd` (autoplay) does
it on foot in the real scene, and is for finding script errors and places
where the world and the rules disagree.

## Views

- `main.gd` owns the screen flow: menu, new game, play, the end, again. It
  decides who has the mouse and whether the game is paused.
- `World` is the flat and the street as you see them: lighting by the clock,
  what the crosshair is on (`_look_hits`), the thing in your hand, the yellow
  point, and seating the player when an activity starts.
- `Hud` draws the bars from `Game.bars()`, the time left on a low one from
  `Game.minutes_left()`, the call, WHAT NOW, the prompt for what you are
  looking at, what is in your hand and pockets, and toasts.
- `NewGameScreen` shows difficulty names with a "?" each, and the cast.
- `ResultsScreen` shows `Game.result`.

## Decisions worth knowing

- **No health bar.** A need at zero ends the run directly. One rule to learn.
- **The night is a jump, with a floor.** Sleeping simulates nothing minute by
  minute; it applies the night's cost in one step and never takes a bar below
  14, so the run cannot end while the player has no control.
- **Critical stops what you are doing.** Fast-forward can never run a bar out
  unseen, except the one the activity is filling.
- **Job is frozen outside work hours**, and warnings and the coach ignore it
  then.
- **What fills a bar is never scaled by difficulty.** Only how fast it falls.
- **One save, deleted at the end of a run.**
- **Views may be late, the simulation may not.** The HUD asks the coach twice
  a second and the world asks four times; the rules run on ticks.

## Adding content

- **A food or a vice:** a `FoodDef` in `resources/food` (`fullness`, `bites`,
  `price`, `group`, and `smoke`/`booze`/`weed`/`coke` for a vice), and a model
  in `FoodKit` if it is not reusing one. Put it in a shop's `groups` or
  `extra` in `Home.SHOPS`.
- **A character:** a `CharacterDef` in `resources/characters`: `look`,
  `habits`, `traits`, `kit`, `story`, `answer`, `mutters`, `perks`, `flaws`.
  The perks and flaws are text for the player; the tests check the traits
  they describe are ones the rules read.
- **A habit:** an entry in `Needs.HABITS`, a field on `FoodDef` and a line in
  `Needs.fills()`, an icon in `UIIcon`, and something that sells it.
- **Something to sit at:** a row in `Home.TIMED`, an entry in `Home.THINGS`,
  an option in `Home.options()`, and the object in `Apartment` or `Town`.
- **A difficulty:** a `DifficultyDef` in `resources/balancing` and its id in
  `Cfg.DIFF_ORDER`.

After any of these: `tools/test.sh`, and `tools/shots.sh autoplay`.

## Known limitations

- The balance is tuned against a bot that never hesitates and never gets
  lost. A person is slower. Normal has not been played through by a person
  since the redesign.
- The exercise bike, the bookshelf, the park bench, the basketball hoop and
  the toys all give Fun, and the coach never suggests them.
- The wardrobe, the router, the printer, the laptop and the phone charger
  are still in the flat as furniture and do nothing.
- The only thing said aloud is your own line when you pick up the phone.
  The boss has a voice file and never uses it.
- No controller support, no key rebinding, no localisation.
