extends Node
## Headless full-week runs. A bot plays whole weeks through the same API the
## game uses, doing exactly what the "WHAT NOW" line tells it to (Coach.advice),
## with a walk between the flat and the shops that costs what it costs a
## person. Other bots neglect one thing on purpose.
##
## Verifies that following the advice is enough to reach Friday as anybody,
## that neglecting any single bar loses the run, that doing nothing loses it
## on Monday, that invariants hold on every simulated minute, and that the
## three difficulties are in the right order.
##
##   godot --headless --path . res://tests/run_test.tscn [-- --runs=24] [--trace=offermane/normal/3]

## Game minutes it takes a person to walk from the flat to each place (one way).
const WALK := {"tabac": 9, "dealer": 12, "mart": 15, "diner": 15, "vending": 15, "cart": 16, "odds": 16, "news_box": 12, "bench": 16, "hoop": 18}
const BETWEEN_SHOPS := 6
const ACROSS_FLAT := 3

var t := TestSuite.new()
var runs := 12
var trace := ""
var place := "flat"                ## where the bot is standing: "flat" or a place in town
var _at := ""                      ## the object in the flat it last used
var _minutes := 0
var _violations: Dictionary = {}
var _log := false
var _low: Dictionary = {}          ## bar -> lowest it got in the current run


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			runs = int(a.trim_prefix("--runs="))
		elif a.begins_with("--trace="):
			trace = a.trim_prefix("--trace=")
	Game.saves.enabled = false
	Prefs.persist = false
	Game.time.manual = true
	Game.time.minute_passed.connect(_invariants)
	if trace != "":
		_trace()
	else:
		_balance()
	Game.clear_run()
	print("")
	print("%d checks, %d failed" % [t.checks, t.fails])
	print("RESULT: %s" % ("FAIL" if t.fails > 0 else "PASS"))
	get_tree().quit(1 if t.fails > 0 else 0)


# ---------------------------------------------------------------------------
# Invariants, checked on every simulated minute of every run
# ---------------------------------------------------------------------------

func _violate(what: String) -> void:
	_violations[what] = int(_violations.get(what, 0)) + 1


func _invariants() -> void:
	_minutes += 1
	for id in Game.bars():
		var v := Game.bar_value(str(id))
		if v < 0.0 or v > 100.0 or is_nan(v):
			_violate("%s out of range" % str(id))
		_low[id] = minf(float(_low.get(id, 100.0)), v)
	if Game.time.minute < 0.0 or Game.time.minute >= 1440.0:
		_violate("clock out of range")
	if Game.economy.money < 0:
		_violate("negative money")
	if Game.home.pockets.size() > Home.POCKETS:
		_violate("too much in the pockets")
	if Game.home.held != "" and Game.home.item(Game.home.held).is_empty():
		_violate("holding something that does not exist")
	if Game.home.items.size() > Home.MAX_ITEMS:
		_violate("too many items")
	if Game.time.day > Cfg.LAST_DAY or (Game.time.day == Cfg.LAST_DAY and Game.time.minute > float(Cfg.WORK_END)):
		_violate("the week went on past Friday 17:00")


# ---------------------------------------------------------------------------
# The bot
# ---------------------------------------------------------------------------

func _walk(to: String) -> void:
	## Go somewhere. It takes time, and the bars do not wait.
	if to == place:
		return
	var mins := BETWEEN_SHOPS
	if place == "flat":
		mins = int(WALK.get(to, 15))
	elif to == "flat":
		mins = int(WALK.get(place, 15))
	Game.activities.stop()
	Game.home.outside = true
	Game.time.advance(mins)
	place = to
	Game.home.outside = to != "flat"
	_at = ""


func _where(thing: String) -> String:
	return thing if WALK.has(thing) else "flat"


func _reach(thing: String) -> void:
	_walk(_where(thing))
	if thing != _at and Game.time.running():
		Game.time.advance(ACROSS_FLAT if place == "flat" else 1)
		_at = thing


func _free_hand() -> void:
	## Whatever is in the hand goes in a pocket, a bin, or on the floor.
	var home := Game.home
	if home.held == "":
		return
	var it := home.item(home.held)
	if bool(it.get("trash", false)):
		if place == "flat":
			home.bin(home.held)
		else:
			home.remove_item(home.held)      # a litter bin
	elif home.fits_pocket(it) == "":
		home.stow(home.held)
	else:
		home.release()


func _eat(id: String, bar: String) -> void:
	## Take it out and have up to three goes at it.
	var home := Game.home
	if home.held != id:
		_free_hand()
		if not home.hold(id):
			return
	for i in 3:
		if not Game.time.running() or home.item(id).is_empty() or home.helps(home.item(id), bar) <= 0.0:
			break
		if Game.bar_value(bar) >= 96.0 or not bool(home.eat(id).ok):
			break
	if Game.time.running() and not home.item(id).is_empty() and bool(home.item(id).get("trash", false)):
		_free_hand()


func _step(skip: String) -> String:
	## One decision. Returns what it did (for the trace). `skip`: a bar this
	## bot refuses to do anything about ("" = follows every piece of advice;
	## "all" = does nothing at all).
	if skip == "all":
		Game.time.advance(1)
		return "nothing"
	var tip := Game.coach.advice()
	var act: Dictionary = tip.get("do", {"k": "wait"})
	var about := _about(tip, act)
	if skip != "" and about == skip:
		act = _instead(skip)
	var did := str(act.k)
	match str(act.k):
		"stop":
			Game.activities.stop()
		"use":
			did = "%s:%s" % [str(act.thing), str(act.opt)]
			_reach(str(act.thing))
			if Game.time.running():
				if Game.home.held != "" and str(act.opt) in ["take", "beer"]:
					_free_hand()
				Game.home.use(str(act.thing), str(act.opt))
		"eat":
			var it := Game.home.item(str(act.item))
			did = "eat %s" % Game.home.item_name(it)
			_eat(str(act.item), about)
		"pick":
			did = "pick %s" % Game.home.item_name(Game.home.item(str(act.item)))
			_walk("flat")
			if Game.time.running():
				Game.time.advance(ACROSS_FLAT)
				_at = ""
				_free_hand()
				Game.home.hold(str(act.item))
		"buy":
			did = "buy %s at %s" % [str(act.what), str(act.shop)]
			_reach(str(act.shop))
			if Game.time.running():
				_free_hand()
				Game.home.buy(str(act.shop), str(act.what))
	if Game.time.running():
		Game.time.advance(1)
	return did


func _about(tip: Dictionary, act: Dictionary) -> String:
	## Which bar a piece of advice is for.
	match str(act.get("k", "")):
		"use":
			if str(act.opt) == "work":
				return "job"
			if str(act.opt) in ["sleep", "nap", "brew"]:
				return "sleep"
			if str(act.opt) in ["take", "pizza"]:
				return "food"
			if str(act.opt) == "beer":
				return "drink"
			return "fun"
		"eat", "pick":
			var it := Game.home.item(str(act.item))
			var best := "food"
			for bar in Game.bars():
				if Game.home.helps(it, str(bar)) > 0.0 and Game.bar_value(str(bar)) < Game.bar_value(best) + (0.0 if Game.home.helps(it, best) > 0.0 else 200.0):
					best = str(bar)
			return best
		"buy":
			var def: Dictionary = Db.foods.get(str(act.what), {})
			var fills := Game.home.fills(def)
			for bar in fills:
				if bar != "food" or not Game.needs.is_vice(def):
					return str(bar)
	var text := str(tip.get("text", ""))
	for bar in Game.bars():
		if text.begins_with(Game.bar_name(str(bar))):
			return str(bar)
	return ""


func _instead(skip: String) -> Dictionary:
	## What a bot that will not look after `skip` does with its time instead.
	if Game.activities.busy():
		return {"k": "wait"}
	if Game.time.in_work_hours() and skip != "job":
		return {"k": "use", "thing": "workstation", "opt": "work"}
	if Game.time.night() and skip != "sleep":
		return {"k": "use", "thing": "bed", "opt": "sleep"}
	if skip != "fun":
		return {"k": "use", "thing": "console", "opt": "console"}
	return {"k": "wait"}


func _play(who: String, diff: String, seed_v: int, skip: String = "") -> Dictionary:
	if who == "":
		t.run(diff, seed_v, false)
	else:
		t.run_as(who, diff, seed_v, false)
	place = "flat"
	_at = ""
	_low = {}
	var guard := 0
	var last := ""
	while Game.time.running() and guard < 60000:
		guard += 1
		var did := _step(skip)
		if _log and did != last and did != "wait":
			var bars: Array = []
			for id in Game.bars():
				bars.append("%s %d" % [str(id).substr(0, 2), int(Game.bar_value(str(id)))])
			print("  %s %s  %-34s %s  $%d" % [Cfg.DAYS_SHORT[mini(Game.time.day, 4)], Cfg.fmt_time(Game.time.minute), did, "  ".join(bars), Game.economy.money])
		last = did
	if guard >= 60000:
		_violate("a run never ended")
	return Game.result


# ---------------------------------------------------------------------------

func _trace() -> void:
	## --trace=who/diff/seed[/skip]: one run, every decision.
	var parts := trace.split("/")
	_log = true
	var res := _play(parts[0] if parts[0] != "nobody" else "", parts[1] if parts.size() > 1 else "normal", int(parts[2]) if parts.size() > 2 else 1, parts[3] if parts.size() > 3 else "")
	print("-> %s  (%s, %s)  worked %d min, earned $%d, money $%d" % [str(res.get("title", "?")), ResultsScreen.when(res), Cfg.fmt_survived(int(res.survived)), int(res.week.worked_min), int(res.earned), int(res.money)])
	print("   lowest: ", _low)


func _batch(who: String, diff: String, skip: String = "") -> Dictionary:
	var wins := 0
	var survived := 0
	var causes := {}
	var low := {}
	var money := 0
	var worked := 0
	var spent := 0
	for i in runs:
		var res := _play(who, diff, 100 + i * 7, skip)
		if bool(res.get("won", false)):
			wins += 1
		else:
			var why := str(res.get("bar", "?"))
			causes[why] = int(causes.get(why, 0)) + 1
		survived += int(res.get("survived", 0))
		money += int(res.get("money", 0))
		worked += int(res.get("week", {}).get("worked_min", 0))
		spent += int(res.get("week", {}).get("spent", 0))
		for id in _low:
			low[id] = minf(float(low.get(id, 100.0)), float(_low[id]))
	return {"wins": wins, "rate": 100.0 * float(wins) / float(runs), "survived": survived / float(runs), "causes": causes, "low": low, "money": money / float(runs), "worked": worked / float(runs), "spent": spent / float(runs)}


func _row(label: String, b: Dictionary) -> void:
	var lows: Array = []
	for id in b.low:
		lows.append("%s %d" % [str(id).substr(0, 2), int(b.low[id])])
	print("  %-22s win %3d%%  lasts %-12s ends $%-4d spent $%-4d worked %3dm/day  lowest: %s  %s" % [label, int(b.rate), Cfg.fmt_survived(int(b.survived)), int(b.money), int(b.spent), int(b.worked / 5.0), " ".join(lows), str(b.causes) if not b.causes.is_empty() else ""])


func _balance() -> void:
	var cast: Array = Db.character_order()
	var table := {}
	for diff in Cfg.DIFF_ORDER:
		t.section("Doing what you are told, %s (%d weeks each)" % [str(Db.difficulties[diff].name), runs])
		for who in cast:
			var b := _batch(str(who), str(diff))
			table["%s/%s" % [who, diff]] = b
			_row(str(Db.characters[who].name), b)
	t.section("Following the advice is enough")
	var total := {"easy": 0.0, "normal": 0.0, "hard": 0.0}
	for who in cast:
		for diff in Cfg.DIFF_ORDER:
			total[diff] = float(total[diff]) + float(table["%s/%s" % [who, diff]].rate) / float(cast.size())
		t.check(float(table["%s/easy" % who].rate) >= 99.0, "%s always survives an easy week" % str(Db.characters[who].name))
		t.check(float(table["%s/normal" % who].rate) >= 80.0, "%s survives a normal week at least four times in five (%d%%)" % [str(Db.characters[who].name), int(table["%s/normal" % who].rate)])
	t.check(float(total.easy) >= float(total.normal) and float(total.normal) > float(total.hard), "easy >= normal > hard (%d%% / %d%% / %d%%)" % [int(total.easy), int(total.normal), int(total.hard)])
	t.check(float(total.hard) >= 15.0, "a hard week can be survived (%d%%)" % int(total.hard))
	t.check(float(total.hard) <= 80.0, "a hard week is hard (%d%%)" % int(total.hard))
	t.check(float(table["nass/normal"].rate) >= float(table["fintech/normal"].rate), "nobody has it easier than the man with no habits")

	t.section("Doing nothing loses on Monday")
	for diff in Cfg.DIFF_ORDER:
		var b := _batch("", str(diff), "all")
		_row("nobody, %s" % str(diff), b)
		t.check(int(b.wins) == 0, "nothing done, %s: never survives" % str(diff))
		t.check(float(b.survived) < 1440.0, "nothing done, %s: does not see Tuesday" % str(diff))

	t.section("Neglect one bar and it ends the run")
	for skip in PlayerStats.STATS:
		var b := _batch("", "normal", str(skip))
		_row("ignores %s" % str(skip), b)
		t.check(int(b.wins) == 0, "ignoring %s: never survives the week" % str(skip))
		t.check(int(b.causes.get(skip, 0)) >= int(ceil(runs * 0.75)), "ignoring %s: that is what gets you (%s)" % [str(skip), str(b.causes)])
	for pair in [["manager", "smoke"], ["offermane", "drink"], ["cockpit", "weed"], ["fintech", "coke"]]:
		var b := _batch(str(pair[0]), "normal", str(pair[1]))
		_row("%s, no %s" % [str(pair[0]), str(pair[1])], b)
		t.check(int(b.wins) == 0, "%s ignoring %s: never survives the week" % [str(pair[0]), str(pair[1])])

	t.section("Invariants on every simulated minute")
	t.check(_minutes > 100000, "simulated %d game minutes" % _minutes)
	t.check(_violations.is_empty(), "no invariant was ever broken %s" % str(_violations))
