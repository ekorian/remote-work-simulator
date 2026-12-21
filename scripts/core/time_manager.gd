class_name TimeManager
extends GameSystem
## TimeManager — the simulated clock. It runs round the clock: `day` is the
## day of the week (0 = Monday) and `minute` the minute of that day.
##
## One call to tick() is one game minute. In play, _process calls it at
## Cfg.MIN_PER_SEC x speed; tests set `manual` and call advance().

signal minute_passed()
signal speed_changed(speed: float)

var day := 0                 ## 0 = Monday
var minute := float(Cfg.WAKE)
var phase := "over"          ## play | over
var speed := 1.0
var manual := false          ## tests and bots drive the clock themselves
var _acc := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup_run() -> void:
	day = 0
	minute = float(Cfg.WAKE)
	phase = "play"
	speed = 1.0
	_acc = 0.0


func save_state() -> Dictionary:
	return {"day": day, "minute": minute, "phase": phase}


func load_state(d: Dictionary) -> void:
	day = int(d.get("day", 0))
	minute = float(d.get("minute", Cfg.WAKE))
	phase = str(d.get("phase", "play"))
	speed = 1.0
	_acc = 0.0


# --- Reading the clock -------------------------------------------------------

func now() -> int:
	## Absolute minute since Monday 00:00.
	return day * 1440 + int(minute)


func survived() -> int:
	## Minutes since the run started (Monday 08:00).
	return now() - Cfg.WAKE


func clock() -> float:
	## Minute of the day including the sub-minute fraction (for smooth UI).
	return minute + _acc


func in_work_hours() -> bool:
	return running() and minute >= Cfg.WORK_START and minute < Cfg.WORK_END


func night() -> bool:
	## Late enough that the bed means "until morning".
	return minute >= Cfg.BEDTIME or minute < Cfg.WAKE


func dark() -> bool:
	return minute >= 1140.0 or minute < 390.0


func day_name() -> String:
	return Cfg.DAYS[clampi(day, 0, Cfg.LAST_DAY)]


func running() -> bool:
	return Game.active and phase != "over"


func set_phase(p: String) -> void:
	phase = p


# --- Advancing ---------------------------------------------------------------

func _process(delta: float) -> void:
	if not running() or Game.paused or manual:
		return
	_acc += delta * Cfg.MIN_PER_SEC * speed
	var guard := 0
	while _acc >= 1.0 and guard < 60:
		_acc -= 1.0
		guard += 1
		tick()
		if Game.paused or not running():
			_acc = 0.0
			break


func advance(minutes: int) -> void:
	## Step the simulation synchronously (tests and bots).
	for i in minutes:
		if not running():
			return
		tick()


func tick() -> void:
	## One game minute.
	minute += 1.0
	if minute >= 1440.0:
		minute -= 1440.0
		day += 1
	Game.activities.tick()
	if not running():
		return
	minute_passed.emit()
	if not running():
		return
	Game.after_minute()


func jump(to_day: int, to_minute: int) -> void:
	## Move the clock without living through the minutes (a night's sleep).
	day = to_day
	minute = float(to_minute)
	_acc = 0.0


func set_speed(v: float) -> void:
	if is_equal_approx(speed, v):
		return
	speed = v
	speed_changed.emit(speed)


func alert() -> void:
	## Something wants the player's attention: drop out of fast-forward.
	if speed > 1.0:
		set_speed(1.0)
