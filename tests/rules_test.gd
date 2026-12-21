extends Node
## Headless rules tests: every rule of the survival game, run against the
## simulation core with no scenes and no rendering.
##
##   godot --headless --path . res://tests/rules_test.tscn [-- --verbose]

var t := TestSuite.new()


func _ready() -> void:
	t.verbose = "--verbose" in OS.get_cmdline_user_args()
	Game.saves.enabled = false
	Game.saves.dir = "user://test_saves"
	Prefs.persist = false
	Game.time.manual = true
	_content()
	_bars()
	_losing()
	_clock()
	_work()
	_boss()
	_rooms()
	_food()
	_habits()
	_characters()
	_quirks()
	_town()
	_night()
	_warnings()
	_coach()
	_winning()
	_save_load()
	Game.clear_run()
	print("")
	print("%d checks, %d failed" % [t.checks, t.fails])
	print("RESULT: %s" % ("FAIL" if t.fails > 0 else "PASS"))
	get_tree().quit(1 if t.fails > 0 else 0)


func _hold(what: String) -> Dictionary:
	## Something new, in your hand.
	var it := Game.home.add_item(what, "hand")
	Game.home.release()
	Game.home.hold(str(it.id))
	return it


# ---------------------------------------------------------------------------
# Static content
# ---------------------------------------------------------------------------

func _content() -> void:
	t.section("content")
	t.check(Db.errors.is_empty(), "every resource loads (%s)" % str(Db.errors))
	t.check(Cfg.DIFF_ORDER.size() == 3, "three difficulties")
	for id in Cfg.DIFF_ORDER:
		t.check(Db.difficulties.has(id), "difficulty '%s' exists" % id)
		var d: Dictionary = Db.difficulties.get(id, {})
		t.check(str(d.get("name", "")) != "" and str(d.get("desc", "")).length() > 20, "'%s' has a name and says what it means" % id)
		t.check(float(d.get("drain", 0.0)) > 0.3 and float(d.get("drain", 9.0)) < 2.0 and float(d.get("pay", 0.0)) > 0.3, "'%s' has sane numbers" % id)
	t.check(float(Db.difficulties.easy.drain) < float(Db.difficulties.normal.drain) and float(Db.difficulties.normal.drain) < float(Db.difficulties.hard.drain), "easy falls slower than normal, normal slower than hard")
	t.check(Db.foods.size() >= 40, "plenty to eat (%d)" % Db.foods.size())
	t.check(Db.characters.size() == 6, "six people to play as")
	for fid in Db.foods:
		var f: Dictionary = Db.foods[fid]
		t.check(str(f.name) != "" and int(f.bites) >= 1 and str(f.model) in FoodKit.MODELS, "food '%s' has a name, bites and a model" % fid)
		t.check(str(f.trash) == "" or str(f.trash) in FoodKit.TRASH, "food '%s' leaves rubbish that exists" % fid)
		t.check(float(f.fullness) > 0.0 or bool(f.caffeine) or float(f.smoke) + float(f.booze) + float(f.weed) + float(f.coke) > 0.0, "food '%s' does something for some bar" % fid)
	for id in PlayerStats.STATS:
		var info: Dictionary = PlayerStats.INFO[id]
		for key in ["name", "room", "tip", "low", "crit", "next"]:
			t.check(str(info.get(key, "")) != "", "bar '%s' has a %s" % [id, key])
		t.check((info.lost as Array).size() == 2, "bar '%s' has an ending" % id)
		t.check(UI.BAR_COLORS.has(id) and UI.BAR_ICONS.has(id), "bar '%s' has a colour and an icon" % id)
		t.check(Cfg.START.has(id), "bar '%s' has somewhere to start" % id)
	for id in Needs.HABITS:
		var info: Dictionary = Needs.HABITS[id]
		for key in ["name", "tip", "low", "crit", "fix", "next"]:
			t.check(str(info.get(key, "")) != "", "habit '%s' has a %s" % [id, key])
		t.check((info.lost as Array).size() == 2 and float(info.decay) > 0.0, "habit '%s' falls, and has an ending" % id)
	var rooms := {}
	for id in Home.THINGS:
		rooms[str(Home.THINGS[id].room)] = true
	for room in ["Office", "Living room", "Kitchen", "Bedroom", "Town"]:
		t.check(rooms.has(room), "there are things in the %s" % room.to_lower())
	for id in PlayerStats.STATS:
		var found := false
		for thing in Home.THINGS:
			if str(Home.THINGS[thing].bar) == id and str(Home.THINGS[thing].room) == str(PlayerStats.INFO[id].room):
				found = true
		t.check(found, "%s is filled in the %s" % [str(PlayerStats.INFO[id].name), str(PlayerStats.INFO[id].room).to_lower()])
	for key in Home.TIMED:
		var a: Dictionary = Home.TIMED[key]
		t.check(Home.THINGS.has(str(a.thing)) and int(a.mins) > 0 and float(a.speed) >= 1.0, "'%s' happens somewhere, for a while" % key)
		for stat in a.per:
			t.check(stat in PlayerStats.STATS, "'%s' moves a bar that exists (%s)" % [key, stat])
	for shop in Home.SHOPS:
		t.check(Home.THINGS.has(shop) and Home.DIRECTIONS.has(shop) and shop in Home.SUPPLIERS, "shop '%s' is a place, with directions" % shop)
		for what in Home.SHOPS[shop].extra:
			t.check(Db.foods.has(what) or Home.PROPS.has(what), "shop '%s' sells '%s', which exists" % [shop, what])


# ---------------------------------------------------------------------------
# The bars
# ---------------------------------------------------------------------------

func _bars() -> void:
	t.section("every bar falls")
	t.run()
	t.check(Game.bars() == ["food", "sleep", "fun", "job"], "somebody with no habits has four bars")
	for id in Game.bars():
		t.near(Game.bar_value(str(id)), float(Cfg.START[id]), "%s starts where it should" % str(id))
	t.check(int(Game.time.minute) == Cfg.WAKE and Game.time.day == 0, "Monday, 08:00")
	# An hour before work: Food, Sleep and Fun fall; Job waits.
	var before := {}
	for id in Game.bars():
		before[id] = Game.bar_value(str(id))
	Game.time.advance(59)
	t.near(Game.stats.get_value("food"), float(before.food) - 59.0 * Cfg.FOOD_DRAIN, "Food falls all the time", 0.05)
	t.near(Game.stats.get_value("sleep"), float(before.sleep) - 59.0 * Cfg.SLEEP_DRAIN, "Sleep falls while you are awake", 0.05)
	t.near(Game.stats.get_value("fun"), float(before.fun) - 59.0 * Cfg.FUN_DRAIN, "Fun falls slowly", 0.05)
	t.near(Game.stats.get_value("job"), float(before.job), "Job does not move before nine")
	t.check(is_inf(Game.minutes_left("job")) and Game.minutes_left("food") > 100.0, "and the game can say how long each one has left")
	# In work hours, away from the computer, Job falls too.
	t.at(600)
	var job := Game.stats.get_value("job")
	Game.time.advance(30)
	t.near(Game.stats.get_value("job"), job - 30.0 * Cfg.JOB_DRAIN, "from nine, Job falls while you are away from the computer", 0.05)
	t.near(Game.bar_rate("job"), -Cfg.JOB_DRAIN, "and the rate says so")
	# After five it stops.
	t.at(1030)
	job = Game.stats.get_value("job")
	Game.time.advance(60)
	t.near(Game.stats.get_value("job"), job, "after 17:00 Job is safe")
	# It gets worse every day.
	t.run()
	var monday := Game.pressure()
	t.at(600, 4)
	t.check(Game.pressure() > monday * 1.3, "everything falls faster by Friday (x%.2f)" % (Game.pressure() / monday))
	t.run("easy")
	var easy := Game.pressure()
	t.run("hard")
	t.check(easy < monday and monday < Game.pressure(), "and faster on a harder difficulty")
	t.run()
	t.near(Game.stats.add("food", 500.0), 100.0 - float(Cfg.START.food), "a bar cannot go over 100")
	t.near(Game.stats.add("nonsense", 5.0), 0.0, "and a bar that does not exist is not a bar")


func _losing() -> void:
	t.section("a bar at zero ends the run")
	for id in PlayerStats.STATS:
		t.run()
		t.at(600)
		Game.stats.set_value(id, 0.4)
		if id == "sleep" or id == "fun":
			Game.stats.add(id, -1.0)
		else:
			Game.time.advance(8)
		t.check(not Game.time.running() and str(Game.result.get("bar", "")) == id and not bool(Game.result.won), "%s at zero: the run is over, and it says why" % id)
		t.check(str(Game.result.title) == str(PlayerStats.INFO[id].lost[0]) and str(Game.result.text) != "", "with its own ending (%s)" % str(Game.result.get("title", "")))
		t.check(int(Game.result.survived) > 0 and Game.result.bars.has(id), "and how far you got")
		var minute := Game.time.minute
		Game.time.advance(30)
		t.near(Game.time.minute, minute, "nothing happens after the end")
		t.near(Game.stats.add("food", 10.0), 0.0, "and nothing can be changed")
	t.run_with(["smoke"], [])
	Game.needs.set_level("smoke", 0.1)
	Game.time.advance(3)
	t.check(not Game.time.running() and str(Game.result.bar) == "smoke" and str(Game.result.title) == str(Needs.HABITS.smoke.lost[0]), "a habit at zero ends it too")
	# Doing nothing at all: you do not see Tuesday.
	t.run("normal", 3, false)
	Game.time.advance(1440)
	t.check(not Game.time.running() and Game.time.day == 0, "do nothing and it is over on Monday (%s, %s)" % [str(Game.result.get("title", "")), Cfg.fmt_time(Game.time.minute)])
	t.check(str(Game.result.bar) == "job", "because nobody did any work")


func _clock() -> void:
	t.section("the clock")
	t.run()
	t.at(1438)
	t.fill()
	Game.time.advance(4)
	t.check(Game.time.day == 1 and int(Game.time.minute) == 2, "midnight turns Monday into Tuesday")
	t.check(Game.time.now() == 1442 and Game.time.survived() == 1442 - Cfg.WAKE, "and the game knows how long you have lasted")
	t.at(500)
	t.check(not Game.time.in_work_hours() and not Game.time.night(), "08:20 is not work, and not night")
	t.at(540)
	t.check(Game.time.in_work_hours(), "09:00 is work")
	t.at(1019)
	t.check(Game.time.in_work_hours(), "16:59 is work")
	t.at(1020)
	t.check(not Game.time.in_work_hours(), "17:00 is not")
	t.at(1200)
	t.check(Game.time.night(), "20:00 is bedtime")
	t.at(120)
	t.check(Game.time.night() and Game.time.dark(), "so is two in the morning")
	t.check(Cfg.fmt_survived(50) == "50 min" and Cfg.fmt_survived(200) == "3 h 20 min" and Cfg.fmt_survived(2 * 1440 + 310) == "2 days 5 h" and Cfg.fmt_survived(1440) == "1 day 0 h", "time survived reads like time")


# ---------------------------------------------------------------------------
# Work and the boss
# ---------------------------------------------------------------------------

func _work() -> void:
	t.section("work")
	t.run()
	t.check(not bool(Game.home.options("workstation")[0].ok), "nobody is watching before nine")
	t.check(not Game.home.use("workstation", "work") and not Game.activities.busy(), "so you cannot work yet")
	t.at(600)
	for thing in ["workstation", "keyboard", "chair"]:
		t.check(Game.home.options(thing).size() == 1 and str(Game.home.options(thing)[0].id) == "work", "the %s means work" % thing)
	t.check(Game.home.use("workstation", "work") and Game.activities.id() == "work", "at ten you can sit down and work")
	var job := Game.stats.get_value("job")
	var fun := Game.stats.get_value("fun")
	var money := Game.economy.money
	Game.time.advance(60)
	t.near(Game.stats.get_value("job"), minf(100.0, job + 60.0 * Cfg.JOB_GAIN), "an hour of work raises Job", 0.1)
	t.near(Game.stats.get_value("fun"), fun - 60.0 * (Cfg.FUN_DRAIN + Cfg.FUN_WORK), "and costs Fun", 0.1)
	t.check(Game.economy.money - money == int(floor(60.0 * Cfg.PAY_PER_MIN)), "and pays by the minute ($%d an hour)" % (Game.economy.money - money))
	t.check(Game.economy.hourly() == int(round(60.0 * Cfg.PAY_PER_MIN)) and Game.economy.earned == Game.economy.money - money, "the hourly rate is what it says")
	t.check(int(Game.week.worked_min) == 60, "worked minutes are counted")
	t.check(Game.activities.id() == "work", "work goes on until you stop it")
	Game.activities.stop()
	t.check(not Game.activities.busy(), "E stops it")
	# 17:00: the day's work is over whether you like it or not.
	t.at(1010)
	t.fill()
	Game.home.use("workstation", "work")
	Game.time.advance(15)
	t.check(not Game.activities.busy() and not bool(Game.home.options("workstation")[0].ok), "at 17:00 you are stood up, and the computer has nothing more for you")
	t.run("hard")
	t.at(600)
	var hard := Game.economy.hourly()
	t.run("easy")
	t.check(Game.economy.hourly() >= hard, "an easy week does not pay worse than a hard one")


func _boss() -> void:
	t.section("the boss")
	for day in 5:
		t.run("normal", 11 + day, false)
		t.at(Cfg.WAKE, day)
		Game.boss.plan_day()
		var plan: Array = Game.boss.plan
		t.check(plan.size() == Cfg.CALLS_BASE + int(day / 2.0), "%s: %d calls planned" % [Cfg.DAYS[day], plan.size()])
		var ok := true
		for i in plan.size():
			var at := int(plan[i])
			if at < Boss.FIRST or at > Boss.LAST or (at >= int(Boss.LUNCH[0]) - 10 and at < int(Boss.LUNCH[1])):
				ok = false
			if i > 0 and at - int(plan[i - 1]) < Boss.SPACING:
				ok = false
		t.check(ok, "all in work hours, none over lunch, none on top of another %s" % str(plan))
	t.run("normal", 5, false)
	var first := Game.boss.plan.duplicate()
	t.run("normal", 5, false)
	t.check(Game.boss.plan == first, "the same week has the same calls")
	t.run("easy", 5, false)
	var easy_n := Game.boss.plan.size()
	var easy_w := Game.boss.window()
	t.run("hard", 5, false)
	t.check(easy_n < Game.boss.plan.size() and easy_w > Game.boss.window(), "fewer calls and longer to answer on easy than on hard")
	# A call you do not answer.
	t.run()
	t.at(600)
	Game.boss.ring()
	t.check(Game.boss.ringing() and is_equal_approx(Game.boss.minutes_left(), float(Game.boss.window())), "he rings, and you have %d minutes" % Game.boss.window())
	var job := Game.stats.get_value("job")
	Game.time.advance(Game.boss.window() - 1)
	t.check(Game.boss.ringing(), "it rings for the whole time")
	job = Game.stats.get_value("job")
	Game.time.advance(1)
	t.check(not Game.boss.ringing() and int(Game.week.calls_missed) == 1, "then he gives up")
	t.near(Game.stats.get_value("job"), job - Cfg.CALL_MISS - Cfg.JOB_DRAIN, "a missed call takes a large piece of Job", 0.1)
	# A call you answer by sitting down.
	t.at(700)
	Game.boss.ring()
	job = Game.stats.get_value("job")
	t.check(str(Game.home.options("workstation")[0].hint).contains(Cfg.BOSS), "the computer says it would pick up")
	Game.home.use("workstation", "work")
	t.check(not Game.boss.ringing() and int(Game.week.calls_answered) == 1, "sitting down at the computer picks up")
	t.near(Game.stats.get_value("job"), job + Cfg.CALL_ANSWER, "and that is worth some Job")
	# A call while you are already there.
	Game.boss.ring()
	t.check(not Game.boss.ringing() and int(Game.week.calls_answered) == 2, "if you are already working you pick up at once")
	# A call while you are in front of the television.
	Game.activities.stop()
	Game.home.use("tv", "tv")
	Game.boss.ring()
	t.check(Game.boss.ringing() and not Game.activities.busy(), "a call gets you up off the sofa")
	Game.boss.answer()
	# Losing your job to the phone.
	t.run()
	t.at(600)
	Game.stats.set_value("job", 20.0)
	Game.boss.ring()
	Game.time.advance(Game.boss.window() + 1)
	t.check(not Game.time.running() and str(Game.result.bar) == "job", "miss a call with Job low and you are fired")
	# The plan is followed.
	t.run("normal", 8, false)
	t.fill()
	var due := int(Game.boss.plan[0])
	t.at(due - 2)
	Game.time.advance(1)
	t.check(not Game.boss.ringing(), "not before he is due")
	Game.time.advance(1)
	t.check(Game.boss.ringing(), "at the minute he is due, he rings")
	t.run("normal", 8, false)
	t.fill()
	t.at(Cfg.WORK_END + 5)
	Game.time.advance(200)
	t.check(not Game.boss.ringing() and int(Game.week.calls_missed) == 0, "he never rings after five")


# ---------------------------------------------------------------------------
# The rooms
# ---------------------------------------------------------------------------

func _rooms() -> void:
	t.section("the rooms")
	t.run()
	t.at(1080)
	for pair in [["tv", "tv"], ["console", "console"], ["sofa", "lounge"], ["bookshelf", "read"], ["gaming_pc", "pc"], ["bench", "bench"]]:
		Game.stats.set_value("fun", 30.0)
		t.check(Game.home.use(str(pair[0]), str(pair[1])) and Game.activities.id() == str(pair[1]), "you can sit down at the %s" % str(pair[0]))
		Game.time.advance(20)
		t.check(Game.stats.get_value("fun") > 30.0 + 20.0 * 0.3, "and Fun goes up (%.0f)" % Game.stats.get_value("fun"))
		t.check(str(Game.home.options(str(pair[0]))[0].hint).contains("Fun"), "and it says so beforehand (%s)" % str(Game.home.options(str(pair[0]))[0].hint))
		Game.activities.stop()
	Game.stats.set_value("fun", 96.0)
	Game.home.use("tv", "tv")
	Game.time.advance(30)
	t.check(Game.activities.busy(), "the TV stays on until you turn away, even with Fun full")
	Game.time.advance(40)
	t.check(not Game.activities.busy(), "but not for ever")
	t.check(float(Home.TIMED.console.per.fun) > float(Home.TIMED.tv.per.fun) and float(Home.TIMED.tv.per.fun) > float(Home.TIMED.lounge.per.fun), "the console is more fun than the TV, the TV than the sofa")
	t.check(Cfg.JOB_GAIN / Cfg.JOB_DRAIN > 1.0 and float(Home.TIMED.console.per.fun) > Cfg.FUN_WORK, "an hour of work buys more than an hour away, and an hour of play pays for more than an hour of work")
	# The bed by day is a nap.
	t.at(840)
	Game.stats.set_value("sleep", 30.0)
	t.check(str(Game.home.options("bed")[0].id) == "nap", "the bed by day is a nap")
	Game.home.use("bed", "nap")
	var food := Game.stats.get_value("food")
	Game.time.advance(60)
	t.near(Game.stats.get_value("sleep"), 30.0 + 60.0 * float(Home.TIMED.nap.per.sleep), "a nap fills Sleep, and you are not getting more tired meanwhile", 0.1)
	t.check(Game.stats.get_value("food") < food, "you still get hungry")
	Game.activities.stop()
	# Coffee.
	Game.stats.set_value("sleep", 30.0)
	Game.home.use("coffee", "brew")
	Game.time.advance(int(Home.TIMED.brew.mins))
	var first := Game.stats.get_value("sleep") - 30.0
	t.check(first > Home.COFFEE - 1.5 and not Game.activities.busy(), "a coffee wakes you up (+%.0f)" % first)
	var cup := Game.stats.get_value("sleep")
	Game.home.use("coffee", "brew")
	Game.time.advance(int(Home.TIMED.brew.mins))
	t.check(Game.stats.get_value("sleep") - cup < first, "the second one does less")
	# The fridge.
	t.run()
	t.check(Game.home.options("fridge").size() == 2, "the fridge has food and beer")
	var n := int(Game.home.things.snacks)
	t.check(Game.home.use("fridge", "take") and Game.home.held != "" and int(Game.home.things.snacks) == n - 1, "taking something puts it in your hand")
	t.check(Game.home.helps(Game.home.item(Game.home.held), "food") > 0.0, "and it is food")
	for i in 10:
		Game.home.release()
		Game.home.use("fridge", "take")
	t.check(int(Game.home.things.snacks) == 0 and not bool(Game.home.options("fridge")[0].ok), "the fridge runs out")
	Game.home.release()
	t.check(Game.home.use("fridge", "beer") and str(Game.home.item(Game.home.held).food) == "beer_can", "there is beer in the door")
	# Pizza.
	t.run()
	Game.economy.money = 50
	t.check(Game.home.pizza_ok() and Game.home.use("gaming_pc", "pizza") and Game.economy.money == 50 - Home.PIZZA_PRICE, "a pizza can be ordered, and paid for")
	t.check(not Game.home.pizza_ok() and not bool(Game.home.options("gaming_pc")[1].ok), "one at a time")
	t.fill()
	Game.time.advance(Home.PIZZA_MINUTES + 1)
	var box: Dictionary = {}
	for it in Game.home.items:
		if str(it.food) == "pizza_box":
			box = it
	t.check(not box.is_empty() and str(box.spot) == "doormat", "twenty minutes later it is on the doormat")
	t.check(Game.home.helps(box, "food") >= 100.0, "and it is a lot of food")
	t.check(not Game.home.pizza_ok(), "one a day")
	Game.economy.money = 3
	t.run()
	Game.economy.money = 3
	t.check(not Game.home.pizza_ok() and not Game.home.use("gaming_pc", "pizza"), "no money, no pizza")
	# Things that do nothing are not things.
	for thing in ["router", "printer", "laptop", "mug", "charger", "wardrobe", "table", "nonsense"]:
		t.check(not Game.home.usable(thing), "the %s does nothing, so it offers nothing" % thing)
	t.check(not Game.home.usable("microwave") and not Game.home.usable("bin"), "the microwave and the bin want something in your hand")
	_hold("burger")
	t.check(Game.home.usable("microwave") and Game.home.usable("bin"), "and with a burger in it, they have something to say")
	Game.home.use("microwave", "heat")
	Game.time.advance(int(Home.TIMED.heat.mins))
	t.check(bool(Game.home.item(Game.home.held).hot), "the microwave heats it")
	var hot := float(Game.home.bite_view(Game.home.item(Game.home.held)).fills.food)
	t.near(hot, float(Db.foods.burger.fullness) / float(Db.foods.burger.bites) * Home.HOT_BONUS, "and hot food fills you more")


# ---------------------------------------------------------------------------
# Eating
# ---------------------------------------------------------------------------

func _food() -> void:
	t.section("eating")
	t.run()
	Game.stats.set_value("food", 20.0)
	var it := _hold("burger")
	var def: Dictionary = Db.foods.burger
	var view := Game.home.bite_view(it)
	t.check(bool(view.ok) and str(view.verb) == "Eat" and view.fills.has("food"), "a burger is food")
	t.near(float(view.fills.food), float(def.fullness) / float(def.bites), "a bite is its share of the whole")
	var res := Game.home.eat(str(it.id))
	t.check(bool(res.ok) and not bool(res.done) and int(it.bites) == int(def.bites) - 1, "a bite is a bite")
	t.near(Game.stats.get_value("food"), 20.0 + float(def.fullness) / float(def.bites), "and Food goes up by that much")
	for i in int(def.bites) - 1:
		res = Game.home.eat(str(it.id))
	t.check(bool(res.done) and bool(it.trash) and Game.home.item_name(it) != str(def.name), "the last bite leaves the wrapper")
	t.near(Game.stats.get_value("food"), 20.0 + float(def.fullness), "the whole burger is the whole burger", 0.01)
	t.check(not bool(Game.home.eat(str(it.id)).ok), "you cannot eat the wrapper")
	t.check(int(Game.week.bites) == int(def.bites), "bites are counted")
	Game.home.bin(str(it.id))
	t.check(Game.home.item(str(it.id)).is_empty() and int(Game.week.binned) == 1, "the wrapper goes in the bin")
	# Full is full.
	Game.stats.set_value("food", 100.0)
	it = _hold("donut")
	t.check(not bool(Game.home.eat(str(it.id)).ok) and int(it.bites) == int(Db.foods.donut.bites), "you cannot eat when you are full")
	# Coffee in a cup is Sleep, not lunch.
	Game.stats.set_value("sleep", 30.0)
	it = _hold("coffee_cup")
	t.check(Game.home.bite_view(it).fills.has("sleep") and bool(Game.home.eat(str(it.id)).ok), "a take-away coffee can be drunk even when you are full")
	t.check(Game.stats.get_value("sleep") > 30.0, "and it fills Sleep")
	t.check(str(Game.home.bite_view(it).verb) == "Drink", "you drink a drink")
	for fid in ["burger", "pizza_box", "coffee_cup", "cig_pack", "beer_can", "joint", "coke_bag"]:
		t.check(Game.home.gives(Db.foods[fid]) != "Does nothing for you" and Game.home.gives(Db.foods[fid]).contains("+"), "the shelf says what a %s does (%s)" % [fid, Game.home.gives(Db.foods[fid])])
	# What you have, and what would help.
	t.run()
	for other in Game.home.items.duplicate():
		if not Game.home.is_prop(other):
			Game.home.remove_item(str(other.id))
	t.check(Game.home.carried_for("food").is_empty() and Game.home.loose_for("food").is_empty(), "with nothing about, nothing helps")
	Game.home.add_item("candy_bar", "desk")
	t.check(str(Game.home.loose_for("food").food) == "candy_bar", "something on the desk would")
	it = _hold("burger")
	Game.home.stow(str(it.id))
	t.check(str(Game.home.carried_for("food").id) == str(it.id), "something in your pocket would, more")
	_hold("beer_can")
	t.check(str(Game.home.carried_for("food").id) == str(it.id), "a beer is not lunch")
	t.check(Game.home.carried_for("sleep").is_empty() and Game.home.carried_for("smoke").is_empty(), "and none of it is coffee or cigarettes")
	# Pockets.
	t.run()
	var ball := Game.home.add_item("basketball", "")
	t.check(Game.home.fits_pocket(ball) != "", "a basketball does not go in a pocket")
	for i in Home.POCKETS + 2:
		var c := Game.home.add_item("cookie", "")
		Game.home.hold(str(c.id))
		Game.home.stow(str(c.id))
	t.check(Game.home.pockets.size() == Home.POCKETS, "pockets hold %d things and no more" % Home.POCKETS)
	t.check(not Game.home.draw_slot(0), "with your hands and pockets full there is nowhere to put what you are holding")
	Game.home.release()
	t.check(Game.home.draw_slot(0) and Game.home.held != "" and Game.home.pockets.size() == Home.POCKETS - 1, "with a free hand, a number takes one out")


# ---------------------------------------------------------------------------
# Habits
# ---------------------------------------------------------------------------

func _habits() -> void:
	t.section("habits")
	t.run_with(["smoke"], ["cig_pack"])
	t.check(Game.bars() == ["food", "sleep", "fun", "job", "smoke"], "a smoker has five bars")
	t.near(Game.needs.level("smoke"), Cfg.HABIT_START, "the habit starts part full")
	t.check(Game.home.pockets.size() == 1 and str(Game.home.item(str(Game.home.pockets[0])).food) == "cig_pack", "and there is a pack in a pocket")
	Game.time.advance(60)
	t.near(Game.needs.level("smoke"), Cfg.HABIT_START - 60.0 * float(Needs.HABITS.smoke.decay), "it falls all day", 0.05)
	var pack := Game.home.item(str(Game.home.pockets[0]))
	Game.home.hold(str(pack.id))
	var view := Game.home.bite_view(pack)
	t.check(str(view.verb) == "Smoke" and float(view.fills.smoke) > 25.0, "a cigarette is a good piece of the bar")
	var lvl := Game.needs.level("smoke")
	Game.home.eat(str(pack.id))
	t.near(Game.needs.level("smoke"), minf(100.0, lvl + float(Db.foods.cig_pack.smoke) / float(Db.foods.cig_pack.bites)), "smoking one fills it")
	t.check(int(Game.week.smoked) == 1 and int(pack.bites) == int(Db.foods.cig_pack.bites) - 1, "and the pack is one lighter")
	# Several habits each fall slower.
	t.run_with(["smoke"], [])
	var alone := Game.needs.decay("smoke")
	t.run_with(["smoke", "drink", "weed", "coke"], [])
	t.check(Game.bars().size() == 8, "four habits is eight bars")
	t.check(Game.needs.decay("smoke") < alone * 0.6 and Game.needs.decay("smoke") > alone * 0.3, "but each falls about half as fast (%.2f of one alone)" % (Game.needs.decay("smoke") / alone))
	# Each vice fills its own bar, and does something else besides.
	for h in Needs.HABITS:
		Game.needs.set_level(str(h), 30.0)
	Game.stats.set_value("fun", 40.0)
	Game.stats.set_value("sleep", 40.0)
	var beer := _hold("beer_can")
	for i in int(Db.foods.beer_can.bites):
		Game.home.eat(str(beer.id))
	t.near(Game.needs.level("drink"), 30.0 + float(Db.foods.beer_can.booze) * Needs.DRINK_PER_UNIT, "a can of beer fills Drink", 0.05)
	t.check(Game.stats.get_value("fun") > 40.0 and Game.needs.drunk > 0.9, "and is a good time, and is in you")
	var joint := _hold("joint")
	Game.home.eat(str(joint.id))
	t.check(Game.needs.level("weed") > 30.0 and Game.needs.level("smoke") > 30.0 and Game.needs.is_high(), "a joint fills Weed and Smoke, and you are high")
	t.check(Game.factor("fun") > 1.2 and Game.factor("hunger") > 1.3, "high: more Fun from everything, and hungrier")
	var bag := _hold("coke_bag")
	var sleep := Game.stats.get_value("sleep")
	Game.home.eat(str(bag.id))
	t.check(Game.needs.level("coke") > 30.0 and Game.needs.is_buzzing() and Game.stats.get_value("sleep") > sleep, "a line fills Coke and keeps you up")
	t.check(Game.factor("work") > 1.2 and Game.factor("tired") < 0.5 and Game.factor("speed") > 1.1, "buzzing: faster at everything, and hardly tired")
	t.check(str(Game.home.bite_view(bag).verb) == "Snort", "and you do not eat it")
	var names: Array = []
	for st in Game.needs.states():
		names.append(str(st.name))
	t.check("High" in names and "Buzzing" in names, "what you are on is listed (%s)" % ", ".join(names))
	t.fill()
	sleep = Game.stats.get_value("sleep")
	Game.time.advance(Game.needs.buzz + 1)
	t.check(not Game.needs.is_buzzing() and not Game.needs.is_high(), "it all wears off")
	# Drink too much and it shows.
	t.run_with([], [])
	t.check(Game.needs.drunk_state() == "" and is_zero_approx(Game.needs.wobble()), "sober is steady")
	var flask := _hold("whisky_flask")
	for i in 3:
		Game.home.eat(str(flask.id))
	t.check(Game.needs.drunk_state() == "tipsy" and Game.factor("fun") > 1.05, "a flask of whisky and a non-drinker is tipsy")
	flask = _hold("whisky_flask")
	for i in 3:
		Game.home.eat(str(flask.id))
	t.check(Game.needs.drunk_state() == "plastered" and Game.factor("speed") < 0.8 and Game.factor("work") < 0.5 and Game.needs.wobble() > 0.9, "two, and he can barely walk or work")
	t.run_with(["drink"], [])
	flask = _hold("whisky_flask")
	for i in 3:
		Game.home.eat(str(flask.id))
	t.check(Game.needs.drunk_state() == "tipsy" or Game.needs.drunk_state() == "", "a drinker carries it better")
	t.check(not Game.needs.shaking(), "steady hands while the bars are up")
	Game.needs.set_level("drink", 5.0)
	t.check(Game.needs.shaking(), "shaking ones when one is nearly out")
	# Anybody can have one; it just is not a bar for them.
	t.run_with([], [])
	var cig := _hold("cig_pack")
	t.check(bool(Game.home.eat(str(cig.id)).ok) and Game.bars().size() == 4 and Game.flag("tried_smoke"), "a non-smoker can smoke; it fills nothing")


# ---------------------------------------------------------------------------
# Who you are
# ---------------------------------------------------------------------------

const TRAITS := ["speed", "hunger", "tired", "rest", "slack", "work", "pay", "food", "fun", "call", "grind", "cash"]
const QUIRKS := ["eats_rubbish", "smoke_break", "pocket_luck", "portfolio", "tidy"]

func _characters() -> void:
	t.section("the cast")
	t.check(Db.characters.has(GameManager.DEFAULT_CHARACTER), "the default character exists")
	var order := Db.character_order()
	t.check(order.size() == 6 and str(order[0]) == "offermane", "six of them, Offermane first")
	var seen := {}
	for id in order:
		var c: Dictionary = Db.characters[id]
		t.check(str(c.name) != "" and str(c.tagline) != "" and str(c.blurb).length() > 30, "%s has a name, a line and a description" % id)
		t.check(not c.perks.is_empty() and not c.flaws.is_empty(), "%s has something good and something bad" % id)
		t.check((c.story as Array).size() >= 2 and (c.mutters as Array).size() >= 4 and str(c.answer) != "", "%s has a story, things to mutter and a way of answering the phone" % id)
		t.check(not seen.has(str(c.answer)), "%s answers the phone like nobody else" % id)
		seen[str(c.answer)] = true
		for key in c.traits:
			t.check(key in TRAITS, "%s: trait '%s' is one the game reads" % [id, key])
			t.check(key == "cash" or (float(c.traits[key]) >= 0.5 and float(c.traits[key]) <= 1.6), "%s: trait '%s' is a sane multiplier" % [id, key])
		for q in c.quirks:
			t.check(q in QUIRKS, "%s: quirk '%s' is one the game knows" % [id, q])
		for h in c.habits:
			t.check(Needs.HABITS.has(h), "%s: habit '%s' exists" % [id, h])
			var has_kit := false
			for what in c.kit:
				if Db.foods.has(what) and h in Game.needs.feeds(Db.foods[what]):
					has_kit = true
			t.check(has_kit, "%s starts with something for %s in a pocket" % [id, h])
		for what in c.kit:
			t.check(Db.foods.has(what) or Home.PROPS.has(what), "%s: '%s' exists" % [id, what])
		t.check(Sfx.has_voice(str(c.voice)), "%s has a voice" % id)
		for text in c.perks + c.flaws:
			for word in ["Suspicion", "Illusion", "Health", "Energy", "lie", "bluff"]:
				t.check(not str(text).contains(word), "%s: '%s' is about this game, not the last one" % [id, str(text).left(40)])
		t.run_as(str(id))
		t.check(Game.bars().size() == 4 + (c.habits as Array).size(), "%s has %d bars" % [id, 4 + (c.habits as Array).size()])
		t.check(Game.home.pockets.size() >= (c.kit as Array).size(), "%s's things are in their pockets" % id)
		t.check(not Game.coach.story().is_empty() and str(Game.coach.story()[0].title) == str(c.name), "%s's story opens the week" % id)
		for h in c.habits:
			t.check(not Game.coach.fix(str(h)).is_empty() and str(Game.coach.fix(str(h)).do.k) == "eat", "%s is told to use what is in their pocket for %s" % [id, h])
	# What the traits do.
	t.run_as("offermane")
	var bite := float(Game.home.bite_view(_hold("burger")).fills.food)
	t.run_as("nass")
	t.check(bite > float(Game.home.bite_view(_hold("burger")).fills.food) * 1.3, "food does more for Offermane than for Nass")
	t.check(Game.economy.hourly() < int(round(60.0 * Cfg.PAY_PER_MIN)), "Nass is paid less")
	var fast := Game.factor("speed")
	t.run_as("offermane")
	t.check(Game.factor("speed") < 1.0 and fast > 1.0, "Offermane is slow and Nass is quick")
	t.check(float(Game.stats.rates().food) < -Cfg.FOOD_DRAIN, "and Offermane gets hungry faster")
	t.run_as("moritz")
	t.at(600)
	Game.home.use("workstation", "work")
	var job := Game.stats.get_value("job")
	Game.time.advance(10)
	t.near(Game.stats.get_value("job"), job + 10.0 * Cfg.JOB_GAIN * 1.3, "Moritz's Job rises faster", 0.05)
	t.check(Game.boss.window() > Cfg.CALL_WINDOW, "and he has longer to pick up")
	t.run_as("cockpit")
	t.check(Game.boss.window() < Cfg.CALL_WINDOW and float(Game.stats.rates().sleep) > -Cfg.SLEEP_DRAIN, "Cockpit is slow to pick up, and slow to tire")
	t.run_as("manager")
	t.at(600)
	t.check(float(Game.stats.rates().job) > -Cfg.JOB_DRAIN, "The Manager's Job falls slower while he is away")
	t.run_as("fintech")
	var rich := Game.economy.money
	t.run()
	t.check(rich > Game.economy.money + 100, "The Fintech Bro starts with more money")
	t.check(is_equal_approx(Game.factor("speed"), 1.0) and is_equal_approx(Game.factor("work"), 1.0) and Game.character().traits.is_empty(), "a character of your own has no traits")
	t.run_with(["smoke", "weed"], ["cig_pack", "joint"])
	t.check(Game.bars().size() == 6 and Game.home.pockets.size() == 2, "but can have habits, and something for them")
	# Things said to nobody.
	t.run_as("offermane", "normal", 4)
	var said := 0
	for m in range(480, 480 + 2000):
		if Game.mutter_line(m) != "":
			said += 1
			t.check(Game.mutter_line(m) in Db.characters.offermane.mutters, "what he mutters is his")
	t.check(said >= 8 and said <= 50, "he mutters now and then (%d times in 2000 minutes)" % said)
	t.run()
	t.check(Game.mutter_line(600) == "" and Game.mutter_line(601) == "", "nobody in particular says nothing")


func _quirks() -> void:
	t.section("quirks")
	# Offermane eats the wrapper.
	t.run_as("offermane")
	Game.stats.set_value("food", 30.0)
	var it := _hold("candy_bar")
	for i in int(Db.foods.candy_bar.bites):
		Game.home.eat(str(it.id))
	t.check(bool(it.trash), "a wrapper")
	var food := Game.stats.get_value("food")
	t.check(bool(Game.home.bite_view(it).get("rubbish", false)) and bool(Game.home.eat(str(it.id)).ok), "Offermane can eat it")
	t.check(Game.stats.get_value("food") > food and Game.home.item(str(it.id)).is_empty() and int(Game.week.rubbish_eaten) == 1, "it is a little Food, and it is gone")
	t.run_as("nass")
	it = _hold("candy_bar")
	for i in int(Db.foods.candy_bar.bites):
		Game.home.eat(str(it.id))
	t.check(not bool(Game.home.eat(str(it.id)).ok), "nobody else can")
	# The Manager's cigarette is a meeting.
	t.run_as("manager")
	t.at(600)
	var pack := _hold("cig_pack")
	Game.needs.set_level("smoke", 20.0)
	Game.home.eat(str(pack.id))
	t.check(Game.boss.covered(), "The Manager smokes a cigarette in work hours: nobody wonders where he is")
	var job := Game.stats.get_value("job")
	Game.time.advance(Boss.SMOKE_BREAK - 2)
	t.near(Game.stats.get_value("job"), job, "Job does not fall for those minutes")
	Game.time.advance(10)
	t.check(not Game.boss.covered() and Game.stats.get_value("job") < job, "then it does again")
	t.at(1100)
	Game.needs.set_level("smoke", 20.0)
	Game.home.eat(str(pack.id))
	t.check(not Game.boss.covered(), "after five it is just a cigarette")
	t.run_as("cockpit")
	t.at(600)
	pack = _hold("cig_pack")
	Game.home.eat(str(pack.id))
	t.check(not Game.boss.covered(), "and for anybody else it always is")
	# Cockpit's pockets.
	t.run_as("cockpit", "normal", 9)
	var kit: int = (Db.characters.cockpit.kit as Array).size()
	t.check(Game.home.pockets.size() == kit + 1, "Cockpit starts with one thing more than he packed")
	t.at(1300)
	t.fill()
	Game.sleep()
	t.check(Game.home.pockets.size() == kit + 2, "and wakes up with another")
	t.run_as("nass")
	t.check(Game.home.pockets.size() == (Db.characters.nass.kit as Array).size(), "nobody else does")
	# The Fintech Bro's portfolio.
	var moves := {}
	for seed_v in range(1, 9):
		t.run_as("fintech", "normal", seed_v)
		t.fill()
		t.at(1019)
		var money := Game.economy.money
		Game.time.advance(1)
		var move := Game.economy.money - money
		moves[move] = true
		t.check(move != 0 and float(move) >= -0.21 * money and float(move) <= 0.26 * money, "at 17:00 the portfolio moves by itself, within reason (%+d)" % move)
	t.check(moves.size() >= 5, "differently every week")
	t.run_as("moritz")
	t.fill()
	t.at(1019)
	var before := Game.economy.money
	Game.time.advance(1)
	t.check(Game.economy.money == before, "nobody else has one")
	# Moritz and the bin.
	t.run_as("moritz")
	Game.stats.set_value("fun", 40.0)
	var junk := Game.home.add_item("candy_bar", "", true)
	Game.home.bin(str(junk.id))
	var joy := Game.stats.get_value("fun") - 40.0
	t.run_as("nass")
	Game.stats.set_value("fun", 40.0)
	junk = Game.home.add_item("candy_bar", "", true)
	Game.home.bin(str(junk.id))
	var meh := Game.stats.get_value("fun") - 40.0
	t.check(meh > 0.0 and joy > meh * 3.0, "putting rubbish in a bin is a little Fun, and for Moritz a lot (%.1f against %.1f)" % [joy, meh])


# ---------------------------------------------------------------------------
# The town
# ---------------------------------------------------------------------------

func _town() -> void:
	t.section("the town")
	t.run()
	t.at(700)
	Game.economy.money = 200
	for shop in Home.SHOPS:
		var stock := Game.home.shop_stock(str(shop))
		t.check(stock.size() >= mini(3, int(Home.SHOPS[shop].shelf)) and stock.size() <= int(Home.SHOPS[shop].shelf), "%s has things on the shelf (%d)" % [shop, stock.size()])
		t.check(stock == Game.home.shop_stock(str(shop)), "%s has the same things all day" % shop)
		for what in stock:
			t.check(Game.home.price_of(str(what)) > 0, "%s: '%s' has a price" % [shop, what])
		t.check(Game.home.options(str(shop)).size() == stock.size(), "%s offers what it stocks" % shop)
	var money := Game.economy.money
	var got := Game.home.buy("tabac", "cig_pack")
	t.check(not got.is_empty() and Game.home.held == str(got.id) and Game.economy.money == money - int(Db.foods.cig_pack.price), "buying something puts it in your hand and takes the money")
	t.check(int(Game.week.spent) == int(Db.foods.cig_pack.price) and int(Game.week.bought) == 1, "and it is counted")
	Game.economy.money = 2
	t.check(Game.home.buy("tabac", "wine_bottle").is_empty() and Game.economy.money == 2, "no money, no wine")
	t.check(not bool(Game.home.options("tabac")[0].ok), "and the shelf says so")
	Game.economy.money = 200
	t.check(Game.home.buy("tabac", "burger").is_empty(), "the Tabac does not sell burgers")
	t.at(200)
	t.check(not Game.home.shop_open("tabac") and Game.home.buy("tabac", "cig_pack").is_empty(), "nor anything at all at three in the morning")
	t.check(str(Game.home.options("tabac")[0].id) == "closed", "it says it is closed, and when it opens")
	t.check(Game.home.shop_open("vending"), "the vending machine never closes")
	t.at(600)
	t.check(not Game.home.shop_open("dealer") and Game.home.shop_open("tabac"), "at ten the Tabac is open and your guy is not there yet")
	# Where to go for what.
	t.at(700)
	t.check(str(Game.home.supplier("smoke").shop) == "tabac" and str(Game.home.supplier("weed").shop) == "tabac" and str(Game.home.supplier("drink").shop) == "tabac", "cigarettes, drink and weed: the Tabac next door")
	t.check(str(Game.home.supplier("coke").shop) == "dealer", "cocaine: the grey car")
	var food := Game.home.supplier("food")
	t.check(str(food.shop) in ["mart", "diner"] and not Game.needs.is_vice(Db.foods[str(food.what)]), "food: across the road (%s at %s)" % [str(food.get("what", "")), str(food.get("shop", ""))])
	Game.economy.money = 0
	t.check(Game.home.supplier("food").is_empty() and Game.home.supplier("smoke").is_empty(), "and nowhere at all with no money")
	Game.economy.money = 200
	t.at(180)
	t.check(Game.home.supplier("smoke").is_empty() and str(Game.home.supplier("food").shop) == "vending", "at night: no cigarettes, and food only from the machine")
	# Toys.
	t.run()
	t.at(700)
	Game.stats.set_value("fun", 40.0)
	var ball: Dictionary = {}
	for it in Game.home.items:
		if str(it.food) == "stress_ball":
			ball = it
	t.check(not ball.is_empty(), "there is a stress ball on the desk")
	Game.home.hold(str(ball.id))
	for i in Home.SQUEEZES + 4:
		Game.home.fidget(str(ball.id))
	t.near(Game.stats.get_value("fun"), 40.0 + float(Home.SQUEEZES), "squeezing it is a little Fun, up to a point", 0.3)
	t.check(not Game.home.bin(str(ball.id)), "and you would not throw it away")
	Game.home.hoop()
	t.check(Game.stats.get_value("fun") > 40.0 + float(Home.SQUEEZES) + 2.0, "a basket in the park is Fun")


# ---------------------------------------------------------------------------
# The night
# ---------------------------------------------------------------------------

func _night() -> void:
	t.section("the night")
	t.run_with(["smoke"], [])
	t.at(900)
	Game.sleep()
	t.check(Game.time.day == 0 and int(Game.time.minute) == 900, "you cannot sleep through the afternoon")
	t.check(str(Game.home.options("bed")[0].id) == "nap", "the bed says nap")
	t.at(1320)
	t.check(str(Game.home.options("bed")[0].id) == "sleep", "at ten at night it says sleep")
	Game.stats.set_value("sleep", 20.0)
	Game.stats.set_value("food", 80.0)
	Game.needs.set_level("smoke", 80.0)
	t.near(Game.home.sleep_hours(), 10.0, "ten o'clock to eight is ten hours")
	var fired := [0]
	var on_day := func(_d): fired[0] += 1
	Game.day_started.connect(on_day)
	Game.home.use("bed", "sleep")
	Game.day_started.disconnect(on_day)
	t.check(Game.time.day == 1 and int(Game.time.minute) == Cfg.WAKE and fired[0] == 1, "it is Tuesday, 08:00, and a new day has started")
	t.near(Game.stats.get_value("sleep"), 100.0, "ten hours in bed fills Sleep")
	t.near(Game.stats.get_value("food"), 80.0 - 10.0 * Cfg.NIGHT_FOOD, "you wake up hungrier")
	t.near(Game.needs.level("smoke"), 80.0 - 10.0 * Cfg.NIGHT_HABIT, "and wanting a cigarette")
	t.check(int(Game.week.nights) == 1, "nights are counted")
	# Late to bed is less sleep.
	t.at(180, 2)
	Game.stats.set_value("sleep", 20.0)
	Game.sleep()
	t.check(Game.time.day == 2 and int(Game.time.minute) == Cfg.WAKE, "to bed at three in the morning: up at eight the same day")
	t.near(Game.stats.get_value("sleep"), 20.0 + 5.0 * Cfg.SLEEP_PER_HOUR, "on five hours' sleep")
	# Nobody loses in bed.
	t.at(1320)
	Game.stats.set_value("food", 16.0)
	Game.needs.set_level("smoke", 5.0)
	Game.sleep()
	t.check(Game.time.running(), "you do not lose in your sleep")
	t.near(Game.stats.get_value("food"), Cfg.NIGHT_FLOOR, "the night stops short of the floor")
	t.near(Game.needs.level("smoke"), 5.0, "and what was already under it stays where it was")
	# The fridge, the boss and the shops start over.
	t.run("normal", 6, false)
	Game.home.use("fridge", "take")
	Game.home.release()
	Game.home.use("fridge", "take")
	Game.home.release()
	Game.home.use("fridge", "take")
	var stock := Game.home.shop_stock("mart")
	var loose := Game.home.items.size()
	t.at(1320)
	Game.sleep()
	t.check(int(Game.home.things.snacks) == Home.FRIDGE_STOCK, "there is food in the fridge again")
	t.check(Game.boss.plan.size() == Game.boss.calls_today(), "the boss has a new day planned")
	t.check(Game.home.shop_stock("mart") != stock, "the QuickStop has different things")
	t.check(Game.home.items.size() == loose + Home.MORNING_LATER, "and something new is lying about the flat")
	# Stay up for ever and Sleep runs out.
	t.run()
	t.fill()
	var awake := 0
	while Game.time.running() and awake < 3000:
		for id in ["food", "fun", "job"]:
			Game.stats.set_value(id, 100.0)
		Game.time.advance(1)
		awake += 1
	t.check(not Game.time.running() and str(Game.result.bar) == "sleep" and awake > 1000 and awake < 1500, "never go to bed and you collapse after about %d hours" % int(awake / 60.0))


# ---------------------------------------------------------------------------
# Warnings
# ---------------------------------------------------------------------------

func _warnings() -> void:
	t.section("warnings")
	t.run()
	var toasts: Array = []
	var on_toast := func(text: String, _kind: String): toasts.append(text)
	Bus.toast.connect(on_toast)
	t.at(1100)
	Game.stats.set_value("food", Cfg.LOW + 0.2)
	Game.home.use("tv", "tv")
	t.check(Game.time.speed > 1.0, "the TV is fast-forward")
	Game.time.advance(3)
	t.check(str(PlayerStats.INFO.food.low) in toasts, "you are told when a bar gets low")
	t.check(is_equal_approx(Game.time.speed, 1.0) and Game.activities.busy(), "and time slows down, but you stay where you are")
	var n := toasts.size()
	Game.time.advance(5)
	t.check(toasts.count(str(PlayerStats.INFO.food.low)) == 1, "you are told once")
	Game.stats.set_value("food", Cfg.CRITICAL + 0.2)
	Game.time.advance(3)
	t.check(str(PlayerStats.INFO.food.crit) in toasts and toasts.size() > n, "and again, louder, when it is nearly gone")
	t.check(not Game.activities.busy(), "that stops whatever you were sat doing")
	# Not for the bar the thing you are doing is filling.
	Game.stats.set_value("food", 90.0)
	Game.stats.set_value("fun", Cfg.CRITICAL + 0.01)
	Game.time.advance(1)
	Game.stats.set_value("fun", Cfg.CRITICAL - 1.0)
	Game.home.use("tv", "tv")
	Game.stats.set_value("fun", Cfg.CRITICAL - 2.0)
	Game.time.advance(1)
	t.check(Game.activities.id() == "tv", "the TV is not switched off for you when Fun is what is low")
	# Job only matters while it can move.
	Game.activities.stop()
	Game.stats.set_value("fun", 90.0)
	toasts.clear()
	Game.stats.set_value("job", 10.0)
	Game.time.advance(3)
	t.check(not (str(PlayerStats.INFO.job.crit) in toasts), "a low Job bar after five is nobody's problem")
	t.check(Game.worst_bar() != "job", "and is not the worst bar")
	Bus.toast.disconnect(on_toast)


# ---------------------------------------------------------------------------
# What now
# ---------------------------------------------------------------------------

func _do(tip: Dictionary) -> String:
	var d: Dictionary = tip.get("do", {})
	return "%s:%s:%s" % [str(d.get("k", "")), str(d.get("thing", d.get("shop", ""))), str(d.get("opt", d.get("what", "")))]


func _coach() -> void:
	t.section("what now")
	t.run()
	var cards := Game.coach.story()
	t.check(cards.size() == 1 and str(cards[0].title) == "The rules" and (cards[0].lines as Array).size() >= 3, "somebody of your own gets the rules, on one card")
	t.run_as("fintech")
	cards = Game.coach.story()
	t.check(cards.size() == 2 and str(cards[1].title) == "The rules", "an authored character gets their story, then the rules")
	var rules := " ".join(cards[1].lines)
	t.check(rules.contains("zero") and rules.contains("Smoke") and rules.contains("Coke") and rules.contains("Friday"), "the rules say what loses, what he has to feed, and what wins")
	Game.clear_run()
	t.check(Game.coach.advice().is_empty(), "no advice without a run")
	# Work hours, all well: work.
	t.run()
	t.fill()
	t.at(600)
	var tip := Game.coach.advice()
	t.check(_do(tip) == "use:workstation:work" and str(tip.at) == "workstation" and not bool(tip.urgent), "all well in work hours: work")
	t.check(Game.coach.target() == "workstation", "and the yellow point is on the computer")
	# Each bar, when low, has its own answer.
	Game.stats.set_value("fun", 25.0)
	tip = Game.coach.advice()
	t.check(_do(tip).begins_with("use:console") and bool(tip.urgent) and str(tip.text).begins_with("Fun"), "Fun low: the living room (%s)" % str(tip.text))
	t.fill()
	Game.stats.set_value("sleep", 25.0)
	t.check(_do(Game.coach.advice()) == "use:coffee:brew", "Sleep low by day: a coffee")
	Game.home.things.coffees = 5
	t.check(_do(Game.coach.advice()) == "use:bed:nap", "when coffee has stopped working: a nap")
	t.at(1300)
	t.check(_do(Game.coach.advice()) == "use:bed:sleep", "Sleep low at night: bed")
	t.at(600)
	t.fill()
	Game.stats.set_value("job", 25.0)
	t.check(_do(Game.coach.advice()) == "use:workstation:work" and bool(Game.coach.advice().urgent), "Job low: the computer, and it is urgent")
	# Food: the nearest of what there is.
	t.fill()
	Game.stats.set_value("food", 25.0)
	for other in Game.home.items.duplicate():
		if not Game.home.is_prop(other):
			Game.home.remove_item(str(other.id))
	t.check(_do(Game.coach.advice()) == "use:fridge:take", "Food low, nothing about: the fridge")
	Game.home.things.snacks = 0
	Game.economy.money = 100
	t.check(_do(Game.coach.advice()) == "use:gaming_pc:pizza", "the fridge is empty: order a pizza")
	Game.home.things.pizza_today = true
	tip = Game.coach.advice()
	t.check(str(tip.do.k) == "buy" and str(tip.at) == str(tip.do.shop) and str(tip.do.shop) in ["mart", "diner"], "had one today: the shop across the road (%s)" % str(tip.text))
	Game.economy.money = 0
	tip = Game.coach.advice()
	t.check(_do(tip) == "use:workstation:work" and str(tip.text).contains("pays"), "no money either: work for it (%s)" % str(tip.text))
	var loose := Game.home.add_item("burger", "desk")
	tip = Game.coach.advice()
	t.check(str(tip.do.k) == "pick" and str(tip.at) == "item:" + str(loose.id), "a burger on the desk: the point is on the burger")
	Game.home.hold(str(loose.id))
	tip = Game.coach.advice()
	t.check(str(tip.do.k) == "eat" and str(tip.do.item) == str(loose.id) and str(tip.text).contains("Left click"), "a burger in your hand: left click (%s)" % str(tip.text))
	Game.home.stow(str(loose.id))
	t.check(str(Game.coach.advice().text).contains("pocket"), "in your pocket: take it out")
	# The lowest bar wins.
	Game.stats.set_value("fun", 10.0)
	t.check(str(Game.coach.advice().text).begins_with("Fun"), "the lowest bar is the one you are told about")
	# The boss beats everything that is not on fire.
	t.fill()
	Game.boss.ring()
	tip = Game.coach.advice()
	t.check(_do(tip) == "use:workstation:work" and bool(tip.urgent) and str(tip.text).contains(Cfg.BOSS), "the boss rings: get to the computer")
	Game.boss.answer()
	# While you are sat at something.
	t.at(600)
	t.fill()
	Game.home.use("workstation", "work")
	t.check(str(Game.coach.advice().do.k) == "wait", "working, all well: carry on")
	Game.stats.set_value("food", 20.0)
	tip = Game.coach.advice()
	t.check(str(tip.do.k) == "stop" and str(tip.text).contains("Food"), "working, Food low: stop and see to it")
	Game.activities.stop()
	t.fill()
	t.at(1100)
	Game.stats.set_value("fun", 50.0)
	Game.home.use("tv", "tv")
	t.check(str(Game.coach.advice().do.k) == "wait", "watching TV with Fun half full: carry on")
	Game.stats.set_value("fun", 96.0)
	t.check(str(Game.coach.advice().do.k) == "stop", "with Fun full: that is enough")
	Game.activities.stop()
	Game.home.use("coffee", "brew")
	Game.stats.set_value("food", 20.0)
	t.check(str(Game.coach.advice().do.k) == "wait", "a coffee takes as long as it takes")
	Game.activities.stop()
	# Free time.
	t.run_with(["smoke"], [])
	t.fill()
	t.at(1100)
	Game.economy.money = 100
	tip = Game.coach.advice()
	t.check(str(tip.do.k) == "buy" and str(tip.do.what) == "cig_pack" and str(tip.text).contains("tomorrow"), "evening, nothing to smoke in the morning: buy some now (%s)" % str(tip.text))
	_hold("cig_pack")
	Game.stats.set_value("fun", 60.0)
	t.check(_do(Game.coach.advice()).begins_with("use:console"), "evening, stocked up: have some fun")
	t.fill()
	t.at(1300)
	t.check(_do(Game.coach.advice()) == "use:bed:sleep", "late, all well: bed")
	Game.stats.set_value("food", 50.0)
	Game.home.add_item("burger", "desk")
	t.check(str(Game.coach.advice().do.k) == "pick", "but eat first if there is something to eat")
	t.run()
	t.fill()
	t.check(str(Game.coach.advice().do.k) == "wait" and str(Game.coach.advice().text).contains("09:00"), "before nine, all well: wait for nine")
	# It acts sooner as the week gets harder.
	t.run()
	var monday := Game.coach.want()
	t.at(600, 4)
	t.check(Game.coach.want() > monday, "by Friday you are told sooner (under %d, not %d)" % [int(Game.coach.want()), int(monday)])
	# Every piece of advice can be carried out.
	for who in Db.character_order():
		t.run_as(str(who))
		t.at(700)
		for bar in Game.bars():
			tip = Game.coach.fix(str(bar), true)
			t.check(str(tip.get("text", "")) != "" and tip.has("do") and tip.has("at"), "%s, %s low: there is something to say" % [who, bar])
			var at := str(tip.at)
			t.check(at == "" or at == "front_door" or at.begins_with("item:") or Home.THINGS.has(at), "%s, %s: it points at something real (%s)" % [who, bar, at])
			if str(tip.do.k) == "use":
				var found := false
				for o in Game.home.options(str(tip.do.thing)):
					if str(o.id) == str(tip.do.opt) and bool(o.ok):
						found = true
				t.check(found, "%s, %s: what it says to do can be done (%s)" % [who, bar, _do(tip)])


# ---------------------------------------------------------------------------
# Winning
# ---------------------------------------------------------------------------

func _winning() -> void:
	t.section("Friday, 17:00")
	t.run()
	t.fill()
	t.at(1015, 4)
	Game.time.advance(4)
	t.check(Game.time.running(), "16:59 on Friday: not yet")
	var got := [{}]
	var on_end := func(res: Dictionary): got[0] = res
	Game.run_ended.connect(on_end)
	Game.time.advance(1)
	Game.run_ended.disconnect(on_end)
	t.check(not Game.time.running() and bool(Game.result.won) and str(Game.result.kind) == "win", "17:00 on Friday: you have made it")
	t.check(not got[0].is_empty() and bool(got[0].won), "and the game says so")
	t.check(int(Game.result.survived) == 4 * 1440 + (Cfg.WORK_END - Cfg.WAKE) and str(Game.result.title) != "", "four days and nine hours")
	t.check(ResultsScreen.when(Game.result) == "Friday, 17:00", "the screen says when")
	t.run()
	t.fill()
	t.at(1015, 3)
	Game.time.advance(10)
	t.check(Game.time.running(), "17:00 on Thursday is just 17:00")


# ---------------------------------------------------------------------------
# Saves
# ---------------------------------------------------------------------------

func _save_load() -> void:
	t.section("saving")
	Game.saves.enabled = true
	Game.saves.delete("auto")
	if FileAccess.file_exists(Game.saves._best_path()):
		DirAccess.remove_absolute(Game.saves._best_path())
	t.check(Game.saves.latest() == "" and Game.saves.best().is_empty(), "nothing saved yet")
	t.run_as("fintech", "hard", 21, false)
	t.at(700, 2)
	Game.stats.set_value("food", 33.0)
	Game.needs.set_level("coke", 44.0)
	Game.economy.money = 77
	Game.needs.drunk = 1.5
	Game.home.use("tv", "tv")
	var plan := Game.boss.plan.duplicate()
	var items := Game.home.items.size()
	var pockets := Game.home.pockets.duplicate()
	t.check(Game.saves.save("auto") and Game.saves.latest() == "auto", "a run can be saved")
	t.check(Game.saves.describe(Game.saves.meta("auto")).contains("Fintech") and Game.saves.describe(Game.saves.meta("auto")).contains("Wednesday"), "and the save says whose and when (%s)" % Game.saves.describe(Game.saves.meta("auto")))
	t.check(not Game.saves.save("slot1"), "there is one save, not several")
	t.run()
	t.check(Game.saves.load_game("auto"), "and loaded")
	t.check(Game.difficulty_id == "hard" and str(Game.character().id) == "fintech", "the same person, the same difficulty")
	t.check(Game.time.day == 2 and int(Game.time.minute) == 700, "the same minute")
	t.near(Game.stats.get_value("food"), 33.0, "the same Food")
	t.near(Game.needs.level("coke"), 44.0, "the same habit")
	t.check(Game.economy.money == 77 and is_equal_approx(Game.needs.drunk, 1.5), "the same money, the same state")
	t.check(Game.activities.id() == "tv" and Game.time.speed > 1.0, "still in front of the television")
	t.check(Game.boss.plan == plan and Game.home.items.size() == items and Game.home.pockets == pockets, "the same calls to come, the same things in the same pockets")
	t.check(Game.bars().size() == 8, "all eight bars")
	# A save from another version is not a save.
	var f := FileAccess.open(Game.saves._path("auto"), FileAccess.WRITE)
	f.store_var({"format": SaveManager.FORMAT, "meta": {"name": "Old", "diff": "normal", "day": 0, "t": 500, "money": 1, "stamp": 1}, "state": {"version": GameManager.SAVE_VERSION - 1}}, false)
	f.close()
	t.check(Game.saves.latest() == "" and not Game.saves.load_game("auto"), "a save from an older version is ignored, not half loaded")
	# Losing deletes the save, and is remembered.
	t.run_as("nass")
	t.at(600, 1)
	Game.saves.save("auto")
	Game.stats.set_value("fun", 0.5)
	Game.stats.add("fun", -1.0)
	t.check(not Game.time.running() and Game.saves.latest() == "", "a run that is over cannot be continued")
	var best := Game.saves.best()
	t.check(int(best.get("survived", 0)) == 1440 + 600 - Cfg.WAKE and str(best.who) == "Nass Boulette" and not bool(best.won), "but how far you got is remembered")
	t.run()
	t.at(600)
	Game.stats.set_value("fun", 0.5)
	Game.stats.add("fun", -1.0)
	t.check(int(Game.saves.best().survived) == int(best.survived), "a shorter run does not replace a longer one")
	t.run()
	t.fill()
	t.at(1019, 4)
	Game.time.advance(1)
	t.check(bool(Game.saves.best().won) and int(Game.saves.best().wins) == 1, "a whole week does, and is counted")
	t.check(not Game.saves.can_save(), "nothing to save once it is over")
	Game.saves.delete("auto")
	DirAccess.remove_absolute(Game.saves._best_path())
	Game.saves.enabled = false
