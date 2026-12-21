class_name Boss
extends GameSystem
## Boss — the one person who checks on you. A few times a day, between 09:00
## and 17:00, he rings: get to the computer before he gives up, or it costs
## a large piece of the Job bar. He never rings over lunch (12:00 to 13:00).

const FIRST := 560               ## earliest call (09:20)
const LAST := 1000               ## latest (16:40)
const LUNCH := [720, 780]        ## he is eating: no calls, and the shops are safe
const SPACING := 50              ## minutes between two calls, at least
const SMOKE_BREAK := 20          ## minutes Job stops falling for somebody whose cigarette is a meeting
const ASKS := [
	"Quick sync?", "Are you there?", "Can you see my screen?", "Got a minute? It will be twenty.",
	"Just checking in.", "Where are we on the thing?", "Is your camera broken again?", "Can you hear me? You're on mute.",
	"I need a number. Any number.", "Did you get my email about my email?",
]

var plan: Array = []             ## minutes of today at which he will ring, soonest first
var call: Dictionary = {}        ## the call ringing now: {start, due} in absolute minutes
var cover_until := -1            ## absolute minute until which nobody wonders where you are


func setup_run() -> void:
	call = {}
	cover_until = -1
	plan_day()


func new_day() -> void:
	call = {}
	cover_until = -1
	plan_day()


func save_state() -> Dictionary:
	return {"plan": plan, "call": call, "cover": cover_until}


func load_state(d: Dictionary) -> void:
	plan = d.get("plan", [])
	call = d.get("call", {})
	cover_until = int(d.get("cover", -1))


func calls_today() -> int:
	return maxi(0, Cfg.CALLS_BASE + int(Game.time.day / 2.0) + int(Game.diff().get("calls", 0)))


func plan_day() -> void:
	## Decide when he rings today. Its own dice, seeded from the run and the
	## day, so nothing else that happens moves the calls.
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([Game.rng.seed, Game.time.day, "calls"])
	plan = []
	var guard := 0
	while plan.size() < calls_today() and guard < 400:
		guard += 1
		var at := dice.randi_range(FIRST, LAST)
		if at >= int(LUNCH[0]) - 10 and at < int(LUNCH[1]):
			continue
		var clash := false
		for other in plan:
			if absi(int(other) - at) < SPACING:
				clash = true
				break
		if not clash:
			plan.append(at)
	plan.sort()


func window() -> int:
	## Game minutes you get to pick up.
	return maxi(8, int(round(float(Cfg.CALL_WINDOW) * float(Game.diff().get("window", 1.0)) * Game.factor("call"))))


func ringing() -> bool:
	return not call.is_empty()


func minutes_left() -> float:
	return maxf(0.0, float(int(call.get("due", 0)) - Game.time.now())) if ringing() else 0.0


func covered() -> bool:
	## Somebody is on a smoke break, and that is a meeting as far as anybody can prove.
	return Game.time.now() < cover_until


func smoke_break() -> void:
	if not Game.time.in_work_hours():
		return
	cover_until = Game.time.now() + SMOKE_BREAK
	if not Game.flag("smoke_break_told"):
		Game.set_flag("smoke_break_told")
		Bus.toast.emit("A cigarette is a meeting, as far as anybody can prove. Job stops falling for %d minutes." % SMOKE_BREAK, "good")


func tick() -> void:
	## One game minute.
	if ringing():
		if Game.activities.id() == "work":
			answer()
		elif Game.time.now() >= int(call.due):
			miss()
		return
	if plan.is_empty() or not Game.time.in_work_hours() or int(Game.time.minute) < int(plan[0]):
		return
	plan.pop_front()
	ring()


func ring() -> void:
	## He rings now.
	if ringing() or not Game.time.running():
		return
	call = {"start": Game.time.now(), "due": Game.time.now() + window(), "ask": str(ASKS[absi(hash([Game.rng.seed, Game.time.now()])) % ASKS.size()])}
	if Game.activities.id() == "work":
		answer()                 # you were sat right there
		return
	Game.activities.stop()       # whatever you were doing, you have heard it
	Game.time.alert()
	Bus.sfx.emit("ring")
	Bus.toast.emit("%s is calling. Get to your computer." % Cfg.BOSS, "bad")
	Bus.call_changed.emit()


func answer() -> bool:
	## Pick up. Only the computer can do this.
	if not ringing():
		return false
	var ask := str(call.get("ask", ASKS[0]))
	call = {}
	Game.bump("calls_answered")
	Game.stats.add("job", Cfg.CALL_ANSWER, "Picked up")
	var reply := str(Game.character().get("answer", ""))
	if reply == "":
		reply = "Yes. Absolutely. On it."
	Bus.sfx.emit("join")
	Bus.toast.emit("%s: \"%s\"   You: \"%s\"" % [Cfg.BOSS, ask, reply], "good")
	Bus.call_changed.emit()
	return true


func miss() -> void:
	if not ringing():
		return
	call = {}
	Game.bump("calls_missed")
	Bus.sfx.emit("alarm")
	Bus.toast.emit("You missed %s's call. He noticed." % Cfg.BOSS, "bad")
	Bus.call_changed.emit()
	Game.stats.add("job", -Cfg.CALL_MISS, "Missed call")
