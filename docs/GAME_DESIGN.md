# Game design

Remote Work Simulator is a first-person survival game set in a flat and the
street outside it. This document describes the game as built. Every number
here is a constant in `scripts/core/config.gd` or a field of a resource under
`resources/`.

## The one rule

Every bar falls. A bar at zero ends the run. The run is won by being alive at
17:00 on Friday.

Everything else in the game is a way for a bar to fall faster, or a way to
fill one. There is no health bar standing between a need and the end: the
needs are the health.

## How you see it

First person, from inside the flat. The mouse looks, WASD walks, E uses what
the crosshair is on. Left click eats what is in your hand. The picture is
drawn small and blown up (the "pixel size" setting), over drab low-poly rooms
with haze, under an overcast sky.

The screen has three things on it that matter:

- **the bars**, top right, with a number each. Under 30 a bar pulses, turns
  red and shows how long it has left at the rate it is going. Under 14 the
  edge of the screen goes red.
- **WHAT NOW**, under the bars: one sentence saying the most useful thing to
  do. A yellow point hangs in the world over where to do it, and shows
  through walls.
- **the clock**, top left, with a line saying what the time means for the Job
  bar ("Work hours until 17:00", "Free until 09:00").

## The bars

Each starts the week part full (`Cfg.START`): Food 72, Sleep 82, Fun 72, Job
75. Rates are per game minute; a game minute is 0.8 real seconds.

| Bar | Falls | A full bar lasts | Filled by |
| --- | --- | --- | --- |
| Food | 0.15, always | 11 hours | eating: each food has a `fullness`, spread over its bites |
| Sleep | 0.075, awake | 22 hours | the bed at night (+10 an hour), a nap (+19 an hour), coffee (+14, then 70% of the last one each time that day) |
| Fun | 0.03, always; 0.43 while working | 4 hours of work | console (+60 an hour), PC (+51), TV (+45), bookshelf (+33), sofa (+24, and a little Sleep), exercise bike (+78, costs Food), park bench (+36) |
| Job | 0.30, from 09:00 to 17:00, away from the computer | 5.5 hours away | working: +0.42 a minute, and $0.13 |

So an hour of work buys 84 minutes away from the desk, and costs 26 Fun; an
hour on the console pays for 2 hours 20 of work. That exchange rate is the
game: Monday leaves most of the day free, and by Friday it barely closes.

Each room has one bar: the office is Job, the living room is Fun, the kitchen
is Food, the bedroom is Sleep. Objects that do nothing (the router, the
printer, the wardrobe) cannot be selected at all.

### Pressure

Every rate above is multiplied by `Game.pressure()`: the difficulty's `drain`,
times `1 + ramp * day`. On Normal that is 1.0 on Monday and 1.48 on Friday.
What fills a bar is never scaled, so the same hour of television is worth less
of a day each day.

### Low, critical, zero

- Under **30** (`Cfg.LOW`): one toast and a ping, and fast-forward stops.
- Under **14** (`Cfg.CRITICAL`): an alarm, the red edge, and whatever you were
  sat doing stops, unless it was filling that bar. Nobody loses in
  fast-forward.
- At **0**: the run ends, with that bar's ending ("YOU STARVED", "YOU'RE
  FIRED") and one line on what would have prevented it.

Job only counts between 09:00 and 17:00. Outside those hours it cannot move
and is not warned about.

## Work and the boss

Sitting at the work computer (or its chair, or its keyboard) between 09:00
and 17:00 starts **Working**, which runs until you stop it or the clock does.
Time runs at 3x. Job rises, money arrives a dollar at a time, Fun falls.

**Martin rings** `2 + day/2` times a day (plus the difficulty's `calls`),
between 09:20 and 16:40, never from 11:50 to 13:00, at least 50 minutes
apart. The times are fixed by the run's seed and the day, so nothing else
that happens moves them. A call stops what you were doing and gives you 30
game minutes (24 seconds; scaled by difficulty and character) to sit down at
the computer. Sitting down is picking up: +6 Job, and your character says
their line. Not getting there: -28 Job. If you are already working when he
rings, you have picked up.

Thirty minutes is enough to get back from the Tabac, and only just enough
from the far side of the road.

At 17:00 work stops, and on Friday that is the end of the game.

## The night

From 20:00 the bed means "until 08:00": the clock jumps, Sleep gains 10 an
hour, Food loses 2.5 an hour and each habit 2. Nothing falls below 14 in your
sleep, so a night cannot end the run; it can leave you with a few minutes to
find breakfast. Going to bed at 02:00 is six hours' sleep, not ten.

Every morning: the fridge gets two more things to eat (it holds four) and a
beer, one more piece of junk food turns up in the flat (four on Monday), the
shops have different stock, the boss plans his calls, and the game saves.

Never going to bed runs Sleep out in about 22 hours, coffee included.

## Food and things

About forty kinds of junk food, each a model you can pick up, carry, put down
and throw. Eight things fit in your pockets. A bite is a left click, and fills
Food by the food's `fullness` divided by its bites. Hot food heated in the
microwave fills 40% more. You cannot eat when Food is at 100. What is left
(a wrapper, a can, a box) is rubbish: putting it in a bin is +1 Fun.

Free food: the fridge and what is lying about, roughly half of what a day
needs on Monday and a third after. The rest is bought:

| Where | Open | Sells |
| --- | --- | --- |
| Gaming PC | always | a pizza a day, $18, 150 Food, at the front door in 20 minutes |
| Corner Tabac (next door) | 07:30 to 23:30 | cigarettes, joints, brownies, beer, wine, whisky |
| QuickStop (across the road) | 07:00 to 23:30 | sweets, crisps, drinks, frozen things, beer, cigarettes |
| Patty's Take-Away | 10:30 to 22:00 | hot food |
| A Guy You Know (grey car) | 10:30 to 23:30 | a little bag |
| Coffee cart, vending machine, Odds & Ends | various | coffee, snacks, toys |

Money: you start with $80 (plus the character's and the difficulty's), and
work pays about $8 an hour. A no-habit week costs about $60; a four-habit
week about $300.

## Habits

A character may smoke, drink, smoke weed or take cocaine. Each is one more
bar with the same rule. They fall at 0.21, 0.16, 0.13 and 0.17 a minute, and
every habit after the first makes all of them fall slower (`Needs.CROWD`), so
four habits are about twice the work of one, not four times.

What fills them is an item like any other (`FoodDef.smoke`, `.booze`, `.weed`,
`.coke`), and each does one more thing:

| | Fills | Also |
| --- | --- | --- |
| Cigarette | Smoke +34 | |
| Beer, wine, whisky | Drink +36 a unit | +5 Fun a unit. Tipsy: Fun comes 10% easier. Drunk and plastered: you walk and work slower, and the room moves |
| Joint, brownie | Weed (and a joint, Smoke) | Fun; high for a while: 25% more Fun from everything, hungry 35% faster |
| A line | Coke +33 | Sleep; buzzing for a while: faster on foot and at work, hardly tired. When it ends, -8 Sleep |

Anybody can have any of them. For somebody without the habit it fills
nothing, and a non-drinker is tipsy on one flask of whisky.

## Who you are

Six authored characters, each a look, a few multipliers (`traits`), their
habits, what is in their pockets on Monday, a story for the opening card, a
line for answering the phone, and things they mutter to nobody. A character of
your own has no traits and whatever habits you tick.

The traits are multipliers on the rules above: `speed`, `hunger`, `tired`,
`rest`, `slack` (Job falling), `work` (Job rising), `pay`, `food`, `fun`,
`call` (time to answer) and `cash`. The numbers for each character are in
`resources/characters/*.tres` and in the README.

Five things only one of them does (`quirks`):

- **eats_rubbish** (Offermane): a wrapper in his hand can be eaten, for 3 Food.
- **smoke_break** (The Manager): a whole cigarette in work hours, and Job
  stops falling for 20 minutes.
- **pocket_luck** (Cockpit): a random item in a pocket every morning.
- **tidy** (Moritz): rubbish in a bin is four times the Fun.
- **portfolio** (The Fintech Bro): at 17:00 his money moves between 20% down
  and 25% up.

The number of bars is the character's difficulty: Nass Boulette has four, The
Fintech Bro has eight and the money to feed them.

## Knowing what to do

A new game opens with at most two cards: who you are, then the rules in five
sentences. After that the WHAT NOW line (`Coach.advice`) always has an answer:

1. If the boss is ringing: get to your computer.
2. Otherwise the lowest bar that is low enough to matter, and the nearest way
   to fill it: what is in your hand, then your pockets, then what is lying
   about, then the fridge, then a pizza, then the nearest open shop that sells
   it and that you can afford.
3. Otherwise, in work hours: work. In free time: top up, buy something for
   the morning for each habit, have fun, go to bed.

"Low enough to matter" starts at 40 and rises with the pressure, so on Friday
you are told sooner. While you are sat at something it says when to get up.

The advice is also returned in a form a program can carry out, and
`tests/run_test` has a bot that does nothing else. On Easy and Normal it
survives the week as every character; on Hard it depends who: Offermane and
Moritz nearly always, The Fintech Bro hardly ever. So a player who is lost can always do what the screen says, and a
player who is not can do better.

## Difficulty

| | `drain` | `ramp` | `pay` | `calls` | `window` | `money` |
| --- | --- | --- | --- | --- | --- | --- |
| Easy | 0.75 | 0.06 | 1.25 | -1 | 1.5 | +40 |
| Normal | 1.0 | 0.12 | 1.0 | 0 | 1.0 | 0 |
| Hard | 1.25 | 0.12 | 1.0 | +1 | 0.75 | 0 |

The picker shows only the three names; what each means is on its "?".

## Saving and losing

One save, written every morning and on quitting. It is deleted when the run
ends either way. The longest run ever, and whether it was a whole week, is
kept and shown on the menu and the end screen.

Losing offers one button: start again from Monday, as the same person.

## What was cut

Until December 2026 this was a management sim about avoiding work: four
resources (Health, Energy, Suspicion, Productivity Illusion), a simulated work
computer with five applications, a deception engine that remembered every lie,
gadgets, colleagues with friendship tiers and favours, scripted meetings and
calls, tickets and an end-of-day report. All of it was removed, because the
game could not be picked up without a manual. What survives from it is the
flat, the street and its shops, the food, the cast and their habits, and the
idea of a line that says what to do next. The old game is at commit `3b0b97f`.
