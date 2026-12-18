class_name Needs
extends GameSystem
## Needs — the habits a character has to keep fed (smoke, drink, weed, coke),
## and what a cigarette, a beer, a joint or a line does to anybody who has one.
##
## A habit is a bar from 0 to 100 that falls every minute you are awake.
## While it is low, lies land worse, you cannot relax properly and your
## energy leaks; once it is nearly empty your health goes too. Whatever fills it comes from the item itself
## (FoodDef.smoke, .booze, .weed, .coke), so a new vice is a resource file.

signal changed()                   ## a bar crossed a line, or you got drunk, high or sober

const HABITS := {
	"smoke": {
		"name": "Smoke", "color": Color("c9c2b0"), "decay": 0.28, "fix": "a cigarette",
		"low": "You want a cigarette. Until you have one, lies land worse, you cannot relax, and your energy leaks.",
		"out": "You NEED a cigarette. Your hands are shaking and it is costing you Health.",
	},
	"drink": {
		"name": "Drink", "color": Color("d9a441"), "decay": 0.2, "fix": "a drink",
		"low": "You could do with a drink. Until you have one, lies land worse, you cannot relax, and your energy leaks.",
		"out": "You NEED a drink. You are sweating through your shirt and it is costing you Health.",
	},
	"weed": {
		"name": "Weed", "color": Color("7dbb86"), "decay": 0.16, "fix": "a joint",
		"low": "You are coming down. Until you smoke something green, lies land worse, you cannot relax, and your energy leaks.",
		"out": "You are stone cold sober. It is unbearable, and it is costing you Health.",
	},
	"coke": {
		"name": "Coke", "color": Color("dfe6ee"), "decay": 0.24, "fix": "a line",
		"low": "You are flagging, and you have opinions nobody has heard yet. Until you have a line, lies land worse, you cannot relax, and your energy leaks.",
		"out": "You NEED a line. Your jaw is doing something by itself and it is costing you Health.",
	},
}
const START := 72.0              ## where a bar stands on Monday morning
const MORNING := 55.0            ## and every morning after: you slept through a few
const LOW := 40.0                ## under this it starts to cost you
const OUT := 12.0                ## under this it is properly bad
const LOW_BLUFF := -8.0
const OUT_BLUFF := -16.0
const LOW_ENERGY := 0.08         ## energy leaked per minute while a bar is low
const OUT_HEALTH := 0.12         ## health lost per minute while a bar is empty (once, however many are)
const LOW_LEISURE := 0.85        ## you cannot relax properly while you want one
const OUT_LEISURE := 0.55        ## and hardly at all while you need one
const DRINK_PER_UNIT := 36.0     ## how far one unit of alcohol fills the Drink bar
const WEED_PER_MINUTE := 0.67    ## how far a minute's worth of high fills the Weed bar
const SOBER_UP := 0.012          ## units of alcohol lost per minute
const TIPSY := 0.9               ## units in you before it shows
const DRUNK := 2.6
const PLASTERED := 4.2
const TOLERANCE := 1.3           ## extra units a habitual drinker carries without showing it
const HIGH_MAX := 180            ## minutes
const SMOKE_HEALTH := 0.6        ## health a cigarette costs anybody
const COKE_PER_MINUTE := 1.1     ## how far a minute's worth of buzz fills the Coke bar
const BUZZ_MAX := 120            ## minutes
const COMEDOWN := 9.0            ## energy it takes back when it wears off
const SMOKE_BREAK := 5           ## minutes of cover a cigarette buys somebody for whom it is a meeting

const STATES := {
	"tipsy": {"name": "Tipsy", "desc": "Dutch courage: +5% on lies. Leisure does 10% more.", "good": true},
	"drunk": {"name": "Drunk", "desc": "-14% on lies, 20% less time to answer, and you walk like it.", "good": false},
	"plastered": {"name": "Plastered", "desc": "-28% on lies, a third less time to answer, and it is costing you Health.", "good": false},
	"high": {"name": "High", "desc": "Leisure and food do 20% more. -5% on lies and 15% less time to answer.", "good": true},
	"baked": {"name": "High", "desc": "Your natural state. Leisure and food do 20% more.", "good": true},
	"buzzing": {"name": "Buzzing", "desc": "+6% on lies, 12% faster, everything costs 15% less Energy. You cannot sit still: leisure does 15% less. It takes some Energy back when it ends.", "good": true},
}

var levels: Dictionary = {}      ## habit id -> 0..100, only for the habits this character has
var drunk := 0.0                 ## units of alcohol in you
var high := 0                    ## minutes of high left
var buzz := 0                    ## minutes of cocaine left
var _told: Dictionary = {}       ## habit id -> "low" | "out": the warning already given for this dip
var _state := ""                 ## what states() last added up to (to notice a change)


func _ready() -> void:
	Game.time.minute_passed.connect(_on_minute)


func setup_run() -> void:
	levels = {}
	for h in Game.character().get("habits", []):
		if HABITS.has(str(h)):
			levels[str(h)] = START
	drunk = 0.0
	high = 0
	buzz = 0
	_told = {}
	_state = ""
	if has("weed"):
		high = 90                # the day starts the way the last one ended


func new_day() -> void:
	if drunk >= DRUNK + _tolerance():
		Game.stats.add("health", -5.0, "Hangover")
		Game.stats.add("energy", -8.0, "Hangover")
		Bus.toast.emit("You wake up with a hangover. It was worth it. It was not worth it.", "warn")
	for h in levels:
		levels[h] = MORNING
	drunk = 0.0
	high = 60 if has("weed") else 0
	buzz = 0
	_told = {}
	_note()


func save_state() -> Dictionary:
	return {"levels": levels, "drunk": drunk, "high": high, "buzz": buzz, "told": _told}


func load_state(d: Dictionary) -> void:
	levels = d.get("levels", {})
	drunk = float(d.get("drunk", 0.0))
	high = int(d.get("high", 0))
	buzz = int(d.get("buzz", 0))
	_told = d.get("told", {})
	_state = _signature()


# --- Reading ---------------------------------------------------------------------

func has(habit: String) -> bool:
	return levels.has(habit)


func level(habit: String) -> float:
	return float(levels.get(habit, 100.0))


func low(habit: String) -> bool:
	return has(habit) and level(habit) < LOW


func out(habit: String) -> bool:
	return has(habit) and level(habit) < OUT


func lowest() -> String:
	## The habit that is hurting most right now ("" if none is low).
	var worst := ""
	for h in levels:
		if low(str(h)) and (worst == "" or level(str(h)) < level(worst)):
			worst = str(h)
	return worst


func _tolerance() -> float:
	return TOLERANCE if has("drink") else 0.0


func drunk_state() -> String:
	## "" | tipsy | drunk | plastered
	var d := drunk - _tolerance()
	if d >= PLASTERED:
		return "plastered"
	if d >= DRUNK:
		return "drunk"
	if d >= TIPSY:
		return "tipsy"
	return ""


func is_high() -> bool:
	return high > 0


func is_buzzing() -> bool:
	return buzz > 0


func wobble() -> float:
	## How much the room moves, for whoever draws it (0 = steady).
	var w := 0.0
	match drunk_state():
		"tipsy":
			w = 0.25
		"drunk":
			w = 0.7
		"plastered":
			w = 1.0
	if is_high():
		w = maxf(w, 0.3)
	return w


func shaking() -> bool:
	return lowest() != "" and out(lowest())


func states() -> Array:
	## What you are on, and what you are missing: [{name, desc, good}].
	var list: Array = []
	var ds := drunk_state()
	if ds != "":
		list.append(STATES[ds])
	if is_high():
		list.append(STATES["baked" if has("weed") else "high"])
	if is_buzzing():
		list.append(STATES["buzzing"])
	for h in levels:
		var info: Dictionary = HABITS[h]
		if out(str(h)):
			list.append({"name": "Needs %s" % str(info.fix), "desc": "%d%% on lies, leisure does barely half, energy leaks, and it costs Health every minute." % int(OUT_BLUFF), "good": false})
		elif low(str(h)):
			list.append({"name": "Wants %s" % str(info.fix), "desc": "%d%% on lies, leisure does less, and your energy leaks." % int(LOW_BLUFF), "good": false})
	return list


func mod(key: String) -> float:
	## What your current state adds to (bluff) or multiplies (everything else)
	## a trait by. Neutral is 0 for the flat ones and 1 for the rest.
	var ds := drunk_state()
	var stoned := is_high()
	match key:
		"bluff":
			var wants: Array = []
			for h in levels:
				if out(str(h)):
					wants.append(OUT_BLUFF)
				elif low(str(h)):
					wants.append(LOW_BLUFF)
			var v := _stacked(wants)
			match ds:
				"tipsy":
					v += 5.0
				"drunk":
					v -= 14.0
				"plastered":
					v -= 28.0
			if stoned and not has("weed"):
				v -= 5.0
			if is_buzzing():
				v += 6.0
			return v
		"call_bluff", "chat_bluff":
			return 0.0
		"leisure":
			var rest := 1.0
			for h in levels:
				rest = minf(rest, OUT_LEISURE if out(str(h)) else (LOW_LEISURE if low(str(h)) else 1.0))
			return rest * (1.2 if stoned else 1.0) * (1.1 if ds == "tipsy" else 1.0) * (0.85 if is_buzzing() else 1.0)
		"food":
			return 1.2 if stoned else 1.0
		"window":
			var w := 1.0
			if stoned and not has("weed"):
				w *= 0.85
			if ds == "drunk":
				w *= 0.8
			elif ds == "plastered":
				w *= 0.67
			return w
		"speed":
			var pace := 1.12 if is_buzzing() else 1.0
			if ds == "plastered":
				return 0.7 * pace
			return (0.86 if ds == "drunk" else 1.0) * pace
		"energy_cost":
			return 0.85 if is_buzzing() else 1.0
	return 1.0


func _stacked(costs: Array) -> float:
	## Several things going wrong at once: the worst counts in full, every
	## other one by half. Somebody with four habits is not four times as doomed.
	if costs.is_empty():
		return 0.0
	costs.sort()                     # these are negative: the worst comes first
	var total := float(costs[0])
	for i in range(1, costs.size()):
		total += float(costs[i]) * 0.5
	return total


# --- Taking things --------------------------------------------------------------

func is_vice(def: Dictionary) -> bool:
	return float(def.get("smoke", 0.0)) > 0.0 or float(def.get("booze", 0.0)) > 0.0 or float(def.get("weed", 0.0)) > 0.0 or float(def.get("coke", 0.0)) > 0.0


func verb(def: Dictionary) -> String:
	## What you do with it: "Smoke", "Snort", "Drink" or "Eat".
	if float(def.get("coke", 0.0)) > 0.0:
		return "Snort"
	if float(def.get("smoke", 0.0)) > 0.0:
		return "Smoke"
	if float(def.get("booze", 0.0)) > 0.0 or str(def.get("group", "")) == "drink":
		return "Drink"
	return "Eat"


func feeds(def: Dictionary) -> Array:
	## The habits this item does something for.
	var out_list: Array = []
	if float(def.get("smoke", 0.0)) > 0.0:
		out_list.append("smoke")
	if float(def.get("booze", 0.0)) > 0.0:
		out_list.append("drink")
	if float(def.get("weed", 0.0)) > 0.0:
		out_list.append("weed")
	if float(def.get("coke", 0.0)) > 0.0:
		out_list.append("coke")
	return out_list


func take(def: Dictionary, share: float) -> void:
	## One drag, gulp or bite: `share` of everything the item holds.
	var smoke := float(def.get("smoke", 0.0)) * share
	var booze := float(def.get("booze", 0.0)) * share
	var weed := float(def.get("weed", 0.0)) * share
	var coke := float(def.get("coke", 0.0)) * share
	var label := str(def.get("display_name", ""))
	if smoke > 0.0:
		_fill("smoke", smoke)
		Game.stats.add("health", -SMOKE_HEALTH * smoke / 34.0, label)
		Game.bump("smoked")
		if smoke >= 30.0 and Game.quirk("smoke_cover") and Game.time.in_work_hours():
			# A whole cigarette, smoked by somebody who can make it look like a meeting.
			Game.presence.grant_cover(SMOKE_BREAK, "smoke break")
			if not Game.flag("smoke_break_told"):
				Game.set_flag("smoke_break_told")
				Bus.toast.emit("A cigarette is a meeting, as far as anybody can prove. %d minutes in which nobody asks where you are." % SMOKE_BREAK, "good")
	if booze > 0.0:
		_fill("drink", booze * DRINK_PER_UNIT)
		drunk += booze
		Game.bump("drunk")
	if weed > 0.0:
		_fill("weed", weed * WEED_PER_MINUTE)
		high = mini(HIGH_MAX, high + int(round(weed)))
		Game.bump("toked")
	if coke > 0.0:
		_fill("coke", coke * COKE_PER_MINUTE)
		buzz = mini(BUZZ_MAX, buzz + int(round(coke)))
		Game.bump("snorted")
	_note()


func _fill(habit: String, amount: float) -> void:
	if not has(habit):
		return
	levels[habit] = clampf(level(habit) + amount, 0.0, 100.0)
	if not low(habit):
		_told.erase(habit)


# --- The clock --------------------------------------------------------------------

func _on_minute() -> void:
	if not Game.time.running():
		return
	if drunk > 0.0:
		drunk = maxf(0.0, drunk - SOBER_UP)
	if high > 0:
		high -= 1
	if buzz > 0:
		buzz -= 1
		if buzz == 0:
			Game.stats.add("energy", -COMEDOWN, "Comedown")
			Bus.toast.emit("It has worn off. Everything you said in the last half hour comes back to you.", "warn")
	if drunk_state() == "plastered":
		Game.stats.add("health", -0.06, "Plastered")
	var worst := ""
	var wanting := 0
	for h in levels:
		var id := str(h)
		var info: Dictionary = HABITS[id]
		levels[id] = maxf(0.0, level(id) - float(info.decay))
		if out(id):
			worst = id if worst == "" else worst
			wanting += 1
			_warn(id, "out", str(info.out), "bad")
		elif low(id):
			wanting += 1
			_warn(id, "low", str(info.low), "warn")
	if wanting > 0:
		Game.stats.add("energy", -LOW_ENERGY * (1.0 + 0.5 * float(wanting - 1)), "")
	# Going without costs health once, however many things you are going without.
	if worst != "":
		Game.stats.add("health", -OUT_HEALTH, "Needs %s" % str(HABITS[worst].fix))
	if Game.time.running():
		_note()


func _warn(habit: String, stage: String, text: String, kind: String) -> void:
	if str(_told.get(habit, "")) == stage or (stage == "low" and _told.has(habit)):
		return
	_told[habit] = stage
	Game.time.alert()
	Bus.toast.emit(text, kind)
	Game.tutor.hint("habit")


func _signature() -> String:
	var parts: Array = [drunk_state(), "high" if is_high() else "", "buzz" if is_buzzing() else ""]
	for h in levels:
		parts.append("out" if out(str(h)) else ("low" if low(str(h)) else "ok"))
	return ",".join(parts)


func _note() -> void:
	var sig := _signature()
	if sig != _state:
		_state = sig
		changed.emit()
