class_name Cfg
extends RefCounted
## Cfg — static tuning tables and helpers. No state lives here.
##
## The whole game is on this page. Every bar falls. Each one has a room that
## fills it: the kitchen (Food), the bedroom (Sleep), the living room (Fun),
## the office (Job). A bar that reaches zero ends the run.

const VERSION := "0.2.0"

# --- Clock -----------------------------------------------------------------
const WAKE := 480               # 08:00: when every day starts
const WORK_START := 540         # 09:00
const WORK_END := 1020          # 17:00
const BEDTIME := 1200           # 20:00: from here the bed means "until morning"
const MIN_PER_SEC := 1.25       # game minutes per real second at 1x (workday = 6.4 real minutes)
const LAST_DAY := 4             # Friday: get to 17:00 and you have won
const DAYS := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
const DAYS_SHORT := ["MON", "TUE", "WED", "THU", "FRI"]

# --- The bars (0..100) --------------------------------------------------------
const START := {"food": 72.0, "sleep": 82.0, "fun": 72.0, "job": 75.0}
const HABIT_START := 72.0
const LOW := 30.0               # under this a bar is a problem: it pulses and you are told
const CRITICAL := 14.0          # under this it is THE problem: whatever you were doing stops

# Per game minute, before the difficulty and the day make it worse.
const FOOD_DRAIN := 0.15        # always (100 lasts about 11 hours)
const SLEEP_DRAIN := 0.075      # awake (100 lasts about 22 hours)
const FUN_DRAIN := 0.03         # always, slowly
const FUN_WORK := 0.40          # while working: this is what work costs
const JOB_DRAIN := 0.30         # work hours, not at the computer
const JOB_GAIN := 0.42          # work hours, at the computer
const PAY_PER_MIN := 0.13       # dollars per minute worked

# --- Sleeping until morning ---------------------------------------------------
const SLEEP_PER_HOUR := 10.0    # Sleep gained per hour in bed
const NIGHT_FOOD := 2.5         # Food lost per hour asleep
const NIGHT_HABIT := 2.0        # and every habit
const NIGHT_FLOOR := 14.0       # ...but nothing falls below this in your sleep: nobody loses in bed

# --- The boss -------------------------------------------------------------------
const BOSS := "Martin"
const CALL_WINDOW := 30         # game minutes to get to the computer (24 real seconds)
const CALL_ANSWER := 6.0        # Job gained by picking up
const CALL_MISS := 28.0         # Job lost by not
const CALLS_BASE := 2           # calls on Monday; one more every second day

# --- Economy ----------------------------------------------------------------
const START_MONEY := 80

const DIFF_ORDER := ["easy", "normal", "hard"]   ## definitions: resources/balancing


# --- Input -------------------------------------------------------------------
const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_E, KEY_F],
	"throw": [KEY_Q],
	"stow": [KEY_R],
	"sprint": [KEY_SHIFT],
	"pause": [KEY_ESCAPE],
}


static func fmt_time(t: float) -> String:
	var m := int(floor(t))
	return "%02d:%02d" % [int(m / 60.0), m % 60]


static func fmt_dur(mins: float) -> String:
	var m := int(round(mins))
	if m < 60:
		return "%d min" % m
	if m % 60 == 0:
		return "%dh" % int(m / 60.0)
	return "%dh %02dm" % [int(m / 60.0), m % 60]


static func fmt_survived(mins: int) -> String:
	## How long a run lasted, counted from Monday 08:00: "2 days 5 h", "3 h 20 min".
	var m := maxi(0, mins)
	var d := int(m / 1440.0)
	var h := int((m % 1440) / 60.0)
	if d > 0:
		return "%d day%s %d h" % [d, "" if d == 1 else "s", h]
	if h > 0:
		return "%d h %02d min" % [h, m % 60]
	return "%d min" % m


static func diff(id: String) -> Dictionary:
	Db.load_all()
	return Db.difficulties.get(id, Db.difficulties.get("normal", {}))
