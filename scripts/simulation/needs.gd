class_name Needs
extends GameSystem
## Needs — the habits a character has to keep fed (smoke, drink, weed, coke),
## and what a cigarette, a beer, a joint or a line does to anybody who has one.
##
## A habit is one more bar from 0 to 100. It falls every minute, and like any
## other bar it ends the run at zero. Whatever fills it comes from the item
## itself (FoodDef.smoke, .booze, .weed, .coke), so a new vice is a resource file.

signal changed()                   ## you got drunk, high or sober (the pills on screen)

const HABITS := {
	"smoke": {
		"name": "Smoke", "color": Color("c9c2b0"), "decay": 0.21, "fix": "a cigarette",
		"tip": "A habit. Falls all day. Cigarettes: your pocket, the Tabac next door, the QuickStop.",
		"low": "You want a cigarette.", "crit": "You NEED a cigarette. Now.",
		"lost": ["YOU WENT OUT FOR CIGARETTES", "You said you would be five minutes. That was the last anybody saw of you."],
		"next": "Next time: keep a pack on you. The Tabac is next door.",
	},
	"drink": {
		"name": "Drink", "color": Color("d9a441"), "decay": 0.16, "fix": "a drink",
		"tip": "A habit. Falls all day. Beer, wine and whisky: the Tabac next door, the QuickStop.",
		"low": "You could do with a drink.", "crit": "You NEED a drink. Now.",
		"lost": ["YOU DRIED OUT", "Sober for the first time since 2009, you saw your life clearly, and left it."],
		"next": "Next time: there is beer in the fridge door, and more at the Tabac next door.",
	},
	"weed": {
		"name": "Weed", "color": Color("7dbb86"), "decay": 0.13, "fix": "a joint",
		"tip": "A habit. Falls all day. Joints and brownies at the Tabac next door.",
		"low": "You are coming down.", "crit": "You are almost SOBER. Smoke something green. Now.",
		"lost": ["YOU SOBERED UP", "Stone cold sober, you read your own emails. Nobody should have to."],
		"next": "Next time: keep a joint on you. The Tabac is next door.",
	},
	"coke": {
		"name": "Coke", "color": Color("dfe6ee"), "decay": 0.17, "fix": "a line",
		"tip": "A habit. Falls all day. A man in a grey car across the road, from half past ten.",
		"low": "You are flagging.", "crit": "You NEED a line. Now.",
		"lost": ["YOU CRASHED", "The comedown arrived all at once, with interest. You are asleep on a pitch deck."],
		"next": "Next time: keep a bag on you. The grey car across the road, from half past ten.",
	},
}
const CROWD := 0.35              ## every habit after the first makes each of them fall this much slower
const DRINK_PER_UNIT := 36.0     ## how far one unit of alcohol fills the Drink bar
const WEED_PER_MINUTE := 0.67    ## how far a minute's worth of high fills the Weed bar
const COKE_PER_MINUTE := 1.1     ## how far a minute's worth of buzz fills the Coke bar
const FUN_PER_UNIT := 5.0        ## a drink is also a good time
const FUN_PER_HIGH := 0.08       ## and so is a joint, per minute of high
const SLEEP_PER_BUZZ := 0.12     ## a line keeps you up, per minute of buzz
const SOBER_UP := 0.012          ## units of alcohol lost per minute
const TIPSY := 0.9               ## units in you before it shows
const DRUNK := 2.6
const PLASTERED := 4.2
const TOLERANCE := 1.3           ## extra units a habitual drinker carries without showing it
const HIGH_MAX := 180            ## minutes
const BUZZ_MAX := 120            ## minutes
const COMEDOWN := 8.0            ## Sleep it takes back when the buzz wears off

const STATES := {
	"tipsy": {"name": "Tipsy", "desc": "Fun comes 10% easier.", "good": true},
	"drunk": {"name": "Drunk", "desc": "You walk like it, and work goes 30% slower.", "good": false},
	"plastered": {"name": "Plastered", "desc": "You can barely walk, and work goes 60% slower.", "good": false},
	"high": {"name": "High", "desc": "Fun comes 25% easier. You get hungry 35% faster.", "good": true},
	"buzzing": {"name": "Buzzing", "desc": "Faster on your feet, 25% faster at work, and hardly tired. It takes some Sleep back when it ends.", "good": true},
}

var levels: Dictionary = {}      ## habit id -> 0..100, only for the habits this character has
var drunk := 0.0                 ## units of alcohol in you
var high := 0                    ## minutes of high left
var buzz := 0                    ## minutes of cocaine left
var _state := ""                 ## what states() last added up to (to notice a change)


func setup_run() -> void:
	levels = {}
	for h in Game.character().get("habits", []):
		if HABITS.has(str(h)):
			levels[str(h)] = Cfg.HABIT_START
	drunk = 0.0
	high = 0
	buzz = 0
	_state = ""


func new_day() -> void:
	drunk = 0.0
	high = 0
	buzz = 0
	_note()


func save_state() -> Dictionary:
	return {"levels": levels, "drunk": drunk, "high": high, "buzz": buzz}


func load_state(d: Dictionary) -> void:
	levels = d.get("levels", {})
	drunk = float(d.get("drunk", 0.0))
	high = int(d.get("high", 0))
	buzz = int(d.get("buzz", 0))
	_state = _signature()


# --- Reading ---------------------------------------------------------------------

func has(habit: String) -> bool:
	return levels.has(habit)


func level(habit: String) -> float:
	return float(levels.get(habit, 100.0))


func crowd() -> float:
	## Somebody with four habits is not four times as doomed: each bar falls slower.
	return 1.0 / (1.0 + CROWD * float(maxi(0, levels.size() - 1)))


func decay(habit: String) -> float:
	## What this bar loses a minute.
	return float(HABITS[habit].decay) * crowd() * Game.pressure()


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
	## Hands that will not keep still: a habit is nearly out.
	for h in levels:
		if level(str(h)) < Cfg.CRITICAL:
			return true
	return false


func states() -> Array:
	## What you are on: [{name, desc, good}].
	var list: Array = []
	var ds := drunk_state()
	if ds != "":
		list.append(STATES[ds])
	if is_high():
		list.append(STATES["high"])
	if is_buzzing():
		list.append(STATES["buzzing"])
	return list


func mod(key: String) -> float:
	## What the state you are in multiplies a trait by. 1 is "nothing".
	var ds := drunk_state()
	match key:
		"speed":
			var pace := 1.12 if is_buzzing() else 1.0
			if ds == "plastered":
				return 0.7 * pace
			return (0.86 if ds == "drunk" else 1.0) * pace
		"work":
			var w := 1.25 if is_buzzing() else 1.0
			if ds == "plastered":
				return 0.4 * w
			return (0.7 if ds == "drunk" else 1.0) * w
		"fun":
			return (1.25 if is_high() else 1.0) * (1.1 if ds == "tipsy" else 1.0)
		"hunger":
			return 1.35 if is_high() else 1.0
		"tired":
			return 0.4 if is_buzzing() else 1.0
	return 1.0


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


func fills(def: Dictionary) -> Dictionary:
	## How far a whole one of these fills each habit bar: {habit: amount}.
	var out := {}
	if float(def.get("smoke", 0.0)) > 0.0:
		out["smoke"] = float(def.smoke)
	if float(def.get("booze", 0.0)) > 0.0:
		out["drink"] = float(def.booze) * DRINK_PER_UNIT
	if float(def.get("weed", 0.0)) > 0.0:
		out["weed"] = float(def.weed) * WEED_PER_MINUTE
	if float(def.get("coke", 0.0)) > 0.0:
		out["coke"] = float(def.coke) * COKE_PER_MINUTE
	return out


func feeds(def: Dictionary) -> Array:
	## The habits this item does something for.
	return fills(def).keys()


func take(def: Dictionary, share: float) -> void:
	## One drag, gulp or line: `share` of everything the item holds.
	var booze := float(def.get("booze", 0.0)) * share
	var weed := float(def.get("weed", 0.0)) * share
	var coke := float(def.get("coke", 0.0)) * share
	var got := fills(def)
	for habit in got:
		_fill(str(habit), float(got[habit]) * share)
	if got.has("smoke"):
		Game.bump("smoked")
		if float(got.smoke) * share >= 30.0 and Game.quirk("smoke_break"):
			Game.boss.smoke_break()      # a whole cigarette, smoked by somebody for whom it is a meeting
	if booze > 0.0:
		drunk += booze
		Game.stats.add("fun", booze * FUN_PER_UNIT, "A drink")
		Game.bump("drunk")
	if weed > 0.0:
		high = mini(HIGH_MAX, high + int(round(weed)))
		Game.stats.add("fun", weed * FUN_PER_HIGH, "A smoke")
		Game.bump("toked")
	if coke > 0.0:
		buzz = mini(BUZZ_MAX, buzz + int(round(coke)))
		Game.stats.add("sleep", coke * SLEEP_PER_BUZZ, "A line")
		Game.bump("snorted")
	_note()


func _fill(habit: String, amount: float) -> void:
	if has(habit):
		levels[habit] = clampf(level(habit) + amount, 0.0, 100.0)


func set_level(habit: String, v: float) -> void:
	if has(habit):
		levels[habit] = clampf(v, 0.0, 100.0)


# --- The clock --------------------------------------------------------------------

func tick() -> void:
	## One game minute: everything wears off, and every habit bar falls.
	if drunk > 0.0:
		drunk = maxf(0.0, drunk - SOBER_UP)
	if high > 0:
		high -= 1
	if buzz > 0:
		buzz -= 1
		if buzz == 0:
			Game.stats.add("sleep", -COMEDOWN, "Comedown")
			Bus.toast.emit("It has worn off. Everything you said in the last half hour comes back to you.", "warn")
			if not Game.time.running():
				return
	for h in levels:
		var id := str(h)
		levels[id] = maxf(0.0, level(id) - decay(id))
		if level(id) <= 0.0:
			Game.lose(id)
			return
	_note()


func _signature() -> String:
	return ",".join([drunk_state(), "high" if is_high() else "", "buzz" if is_buzzing() else ""])


func _note() -> void:
	var sig := _signature()
	if sig != _state:
		_state = sig
		changed.emit()
