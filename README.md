# Remote Work Simulator

**Eat. Sleep. Work. Don't run out of anything.**

A first-person survival game about working from home. Every bar on the screen
falls all day. If one of them reaches zero you lose, and start again from
Monday. Get to Friday, 17:00.

![Monday morning: the bars, and what to do next](docs/screenshots/survive.png)

| | |
| --- | --- |
| ![Working](docs/screenshots/working.png) | ![The boss is ringing](docs/screenshots/call.png) |
| ![The fridge](docs/screenshots/fridge.png) | ![A bar nearly out](docs/screenshots/low.png) |
| ![The Tabac next door](docs/screenshots/tabac.png) | ![It is over](docs/screenshots/over.png) |

- Engine: Godot 4.7 (Forward+), typed GDScript only
- Platforms: Linux and Windows
- A whole week is roughly 35 to 50 minutes of play, if you get that far (from the game clock and the bot; not timed with a person)
- No imported art or audio: every mesh, icon and sound is generated in code

## Run it

```bash
tools/setup_godot.sh   # once: downloads the pinned Godot 4.7.2 into .tools/ and verifies its checksum
./run.sh               # play
```

`./run.sh` uses `.tools/godot` if present, otherwise `godot4`/`godot` from your
PATH, or `GODOT=/path/to/godot ./run.sh`.

## The rules

Four rooms, four bars:

| Bar | Falls | Fill it in | With |
| --- | --- | --- | --- |
| **Food** | all the time | the kitchen | the fridge, what is lying about, the shops across the road, a pizza ordered at the gaming PC |
| **Sleep** | while you are awake | the bedroom | the bed (from 20:00 it takes you to 08:00 the next day; before that it is a nap), coffee |
| **Fun** | slowly, and fast while you work | the living room | the console, the TV, the sofa |
| **Job** | from 09:00 to 17:00, whenever you are not at your computer | the office | sitting at the work computer, which also pays you by the minute |

**The boss rings** a few times a day, between 09:00 and 17:00. Get to your
computer before the time runs out, or lose a large piece of Job. He never
rings between 12:00 and 13:00, which is when to go shopping.

**Every day everything falls faster**, and he rings more often.

**Not sure what to do?** The line under the bars, WHAT NOW, always says the
most useful thing to do, and a yellow point hangs over where to do it. A test
bot that does nothing but follow it survives a Normal week as anybody.

## Who you are

Six people to play as, or one you put together yourself. Most of them smoke,
drink, or worse, and each habit is **one more bar with the same rule**. More
habits is a harder week.

![Offermane, The Manager, Nass Boulette, Cockpit, Moritz and The Fintech Bro](docs/screenshots/lineup.png)

| | Bars | Good | Bad | Only he |
| --- | --- | --- | --- | --- |
| Offermane (default) | 5: Drink | Food does 40% more; more Fun from everything | Slow; hungry a quarter faster | eats the wrapper |
| The Manager | 7: Smoke, Drink, Weed | Job falls 30% slower when he is away | Job rises 10% slower | a cigarette in work hours stops Job falling for 20 minutes |
| Nass Boulette | 4 | No habits; fast; hungry slower | Paid a fifth less; less Fun from everything | |
| Cockpit | 6: Smoke, Weed | Tires slower; more Fun from everything | Less time to answer a call; Job rises slower | wakes up with something in his pocket |
| Moritz | 6: Drink, Smoke | Job rises 30% faster; paid more; longer to answer a call | Less Fun from everything | gets his Fun from putting rubbish in a bin |
| The Fintech Bro | 8: Smoke, Drink, Weed, Coke | Starts with $120 more; paid 25% more; fast | Less Fun from everything | has a portfolio that moves by itself at 17:00 |

What fills a habit starts in your pocket. After that: the Tabac next door
(cigarettes, beer, wine, whisky, joints, brownies), the fridge door (a beer a
day), and a man in a grey car across the road from half past ten. A drink is
also Fun, a joint makes everything funnier and you hungrier, and a line keeps
you awake and takes it back later. Drink too much and you walk, and work, like
it.

## Controls

| Key | Action |
| --- | --- |
| Mouse | Look around |
| W A S D / arrows | Walk (Shift to hurry) |
| E or left click | Use what the crosshair is on / pick it up / stop what you are sat doing |
| Left click | Eat, drink or smoke what you are holding |
| Right click | Put it down where you are looking |
| Q | Throw it |
| R | Pocket what you are holding, or take the next thing out |
| 1 to 8, mouse wheel | Take something out of a pocket |
| Alt (hold) | Free the mouse pointer |
| Esc | Close / pause |

Mouse sensitivity, field of view, head bob, the pixel size (1 is a sharp
picture, 4 is the chunkiest) and the WHAT NOW line are in Settings.

## Difficulty

| | Bars fall | Faster each day | Calls on Monday | Time to answer |
| --- | --- | --- | --- | --- |
| Easy | a quarter slower | 6% | 1 | half as long again |
| Normal | as written | 12% | 2 | 30 game minutes (24 seconds) |
| Hard | a quarter faster | 12% | 3 | a quarter less |

There is one save. It is written every morning and when you quit, so a week
can be put down and picked up; it cannot be used to undo one. Losing (or
winning) deletes it. The menu remembers how far you have ever got.

The design is written up in [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md).

## Validate and test

```bash
tools/validate.sh      # headless: compile, boot the main scene, check every rule
tools/test.sh          # everything: the above plus full-week bot runs and the 3D world walk
```

- `tests/rules_test`: every rule, against the simulation with no scenes: each
  bar falls as written and ends the run at zero with its own ending; the
  clock; work and pay; the boss (when he rings, picking up, missing him); what
  every room does; eating, pockets and the microwave; every habit and what it
  does to you; all six characters (their numbers reach the rules they
  describe) and what only each of them does; the shops and their hours; the
  night; warnings; the WHAT NOW advice in every situation; winning; saving.
- `tests/run_test`: a bot plays whole weeks doing exactly what WHAT NOW tells
  it, with the walk to the shops costing what it costs a person, and
  invariants checked on every simulated minute. It fails if following the
  advice stops being enough to survive an Easy or a Normal week as anybody,
  if Hard stops being harder, if doing nothing survives Monday, or if
  neglecting any one bar stops being fatal.
- `tests/world_test`: builds the real flat and street and walks to every
  object with physics on; checks the crosshair finds what can be used and
  ignores what cannot, that sitting down to work, the TV and the bed puts you
  where it should, that the yellow point is where the advice says, and that
  things can be picked up, eaten, pocketed, thrown, binned and bought.
- `tools/shots.sh <scene>` renders scripted screenshots offscreen (needs
  `xvfb`): `menu`, `cast`, `play`, `ends`, `rooms`, `town`.
  `tools/shots.sh autoplay` has a bot play a week on foot through the real
  game (`EXTRA="--as=fintech --diff=hard"`).

While balancing:

```bash
.tools/godot --headless --path . res://tests/run_test.tscn -- --runs=24
.tools/godot --headless --path . res://tests/run_test.tscn -- --trace=cockpit/normal/121
```

The first prints, for every character and difficulty, how often the week is
survived, what ended it when it was not, and the lowest each bar ever got. The
second prints one week decision by decision.

## Project layout

```
scenes/              main.tscn, and one folder each for the menus, the flat, the player and the UI
scripts/core/        GameManager, TimeManager, PlayerStats (the bars), EconomyManager, SaveManager
scripts/simulation/  Home (what every object does), Needs (habits), Boss (calls), Coach (WHAT NOW), Activities
scripts/apartment/   World, Apartment, Interactable, Holdable, Kit, FoodKit
scripts/player/      Player (first person), Character (the body)
scripts/town/        Town (street, shops, park), TownPerson
scripts/data/        Resource classes for authored content
scripts/ui/          HUD, menus, the end screen
resources/           content as Godot Resources: characters, food, balancing, text
assets/              generated audio, fonts
tests/  tools/  docs/
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how the pieces fit
together and how to add a character, a food, a habit or a room.

## Building

`export_presets.cfg` has Linux and Windows presets. Install the Godot 4.7.2
export templates (Editor > Manage Export Templates), then:

```bash
godot --headless --path . --export-release "Linux" build/linux/RemoteWorkSimulator.x86_64
godot --headless --path . --export-release "Windows" build/windows/RemoteWorkSimulator.exe
```

## History

Until December 2026 this was a different game: a management sim about not
working without getting caught, with lies to keep straight, gadgets,
colleagues and a simulated work computer. It was redesigned from the ground
up as the survival game above because it was too complicated to pick up. The
flat, the street, the food and the cast are the same; the last commit of the
old game is `3b0b97f`.
