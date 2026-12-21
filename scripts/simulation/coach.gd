class_name Coach
extends GameSystem
## Coach — the one line under your bars that says what to do next, and the
## opening card that says what the game is.
##
## advice() looks at every bar and answers with the most useful thing to do
## right now: {text, at, urgent, do}. `at` is the object to walk to (the
## yellow point hangs over it); `do` is the same advice in a form a bot can
## carry out, which is how the tests prove that doing what you are told is
## enough to survive the week.

const WANT := 40.0               ## under this a bar is worth getting up for (on Monday: see want())
const WANT_MAX := 66.0
const MARGIN := 6.0              ## how much lower another bar must be before you drop the one you are filling
const TOP_UP := 62.0             ## under this it is worth topping up when nothing else is going on
const ENOUGH := 92.0             ## above this, stop filling it
const IDLE_FUN := 80.0           ## in free time, under this is worth sitting down for
const LATE := 1290               ## 21:30: bed, unless something needs doing first


func story() -> Array:
	## The opening: who you are, then the rules. Two cards.
	var who := Game.character()
	var cards: Array = []
	var lines: Array = who.get("story", [])
	if not lines.is_empty():
		cards.append({"title": str(who.name), "lines": lines})
	var rules: Array = [
		"Every bar on the right falls all day. If one hits zero, you lose and start again.",
		"Four rooms, four bars. Kitchen: Food. Bedroom: Sleep. Living room: Fun. Office: Job.",
	]
	var habits: Array = Game.needs.levels.keys()
	if not habits.is_empty():
		var names: Array = []
		for h in habits:
			names.append(str(Needs.HABITS[h].name))
		rules.append("You have %s more: %s. Same rule. The Tabac is next door." % ["one" if names.size() == 1 else str(names.size()), ", ".join(names)])
	rules.append("From 09:00 to 17:00 the boss rings. Get to your computer when he does.")
	rules.append("Not sure what to do? Read WHAT NOW under the bars and follow the yellow point. Get to Friday, 17:00.")
	cards.append({"title": "The rules", "lines": rules})
	return cards


# ---------------------------------------------------------------------------
# What now
# ---------------------------------------------------------------------------

func _tip(text: String, at: String, urgent: bool, action: Dictionary) -> Dictionary:
	return {"text": text, "at": at, "urgent": urgent, "do": action}


func _use(thing: String, opt: String) -> Dictionary:
	return {"k": "use", "thing": thing, "opt": opt}


func want() -> float:
	## Under this a bar is worth getting up for. The faster everything falls,
	## the sooner that is: by Friday you cannot leave it as late as on Monday.
	return clampf(WANT * Game.pressure(), WANT, WANT_MAX)


func pressing() -> String:
	## The bar most in need of you right now ("" if none is low enough to
	## bother with). Job only counts while it can move.
	var worst := ""
	var worst_v := want()
	for bar in Game.bars():
		if bar == "job" and not Game.time.in_work_hours():
			continue
		var v := Game.bar_value(str(bar))
		if v < worst_v:
			worst_v = v
			worst = str(bar)
	return worst


func advice() -> Dictionary:
	if not Game.active or not Game.time.running():
		return {}
	if Game.activities.busy():
		return _while_busy()
	if Game.boss.ringing():
		return _tip("%s is calling! Get to your computer: %d min left." % [Cfg.BOSS, int(ceil(Game.boss.minutes_left()))], "workstation", true, _use("workstation", "work"))
	var bar := pressing()
	if bar != "":
		return fix(bar, Game.bar_value(bar) < Cfg.LOW)
	if Game.time.in_work_hours():
		return _tip("Nothing is on fire. Work: Job goes up, and it pays.", "workstation", false, _use("workstation", "work"))
	return _free_time()


func target() -> String:
	## The object the yellow point hangs over ("" = none).
	return str(advice().get("at", ""))


func fix(bar: String, urgent: bool = false) -> Dictionary:
	## How to fill one bar, the quickest way there is from where things stand.
	var label := Game.bar_name(bar)
	var lead := "%s is %s. " % [label, "LOW" if urgent else "getting low"]
	match bar:
		"job":
			return _tip(lead + "Sit at your computer and work.", "workstation", urgent, _use("workstation", "work"))
		"fun":
			return _tip(lead + "Play the console, watch TV or lie on the sofa.", "console", urgent, _use("console", "console"))
		"sleep":
			if Game.time.night():
				return _tip(lead + "Go to bed.", "bed", urgent, _use("bed", "sleep"))
			var cup := Game.home.carried_for("sleep")
			if not cup.is_empty():
				return _in_hand(cup, lead, urgent)
			if Game.home.coffee_gain() >= 6.0:
				return _tip(lead + "Make a coffee in the kitchen.", "coffee", urgent, _use("coffee", "brew"))
			return _tip(lead + "Coffee has stopped working: take a nap in the bed.", "bed", urgent, _use("bed", "nap"))
	return _consume(bar, lead, urgent)


func _in_hand(it: Dictionary, lead: String, urgent: bool) -> Dictionary:
	var verb := Game.needs.verb(Game.home.food(it)).to_lower()
	var what := Game.home.item_name(it).to_lower()
	if str(it.id) == Game.home.held:
		return _tip("%sLeft click to %s the %s in your hand." % [lead, verb, what], "", urgent, {"k": "eat", "item": str(it.id)})
	return _tip("%sTake the %s out of your pocket (R, or its number) and left click." % [lead, what], "", urgent, {"k": "eat", "item": str(it.id)})


func _consume(bar: String, lead: String, urgent: bool) -> Dictionary:
	## Food and habits: something goes in your mouth. Find the nearest one.
	var home := Game.home
	var mine := home.carried_for(bar)
	if not mine.is_empty():
		return _in_hand(mine, lead, urgent)
	var loose := home.loose_for(bar)
	if not loose.is_empty():
		return _tip("%sThere is %s lying about: pick it up (E), then left click." % [lead, home.a(home.item_name(loose))], "item:" + str(loose.id), urgent, {"k": "pick", "item": str(loose.id)})
	if bar == "food" and int(home.things.get("snacks", 0)) > 0:
		return _tip(lead + "Take something from the fridge.", "fridge", urgent, _use("fridge", "take"))
	if bar == "drink" and int(home.things.get("beers", 0)) > 0:
		return _tip(lead + "There is beer in the fridge door.", "fridge", urgent, _use("fridge", "beer"))
	if bar == "food" and home.pizza_ok():
		return _tip("%sOrder a pizza at the gaming PC ($%d)." % [lead, Home.PIZZA_PRICE], "gaming_pc", urgent, _use("gaming_pc", "pizza"))
	var shop := home.supplier(bar)
	if not shop.is_empty():
		return _tip("%sBuy %s at %s." % [lead, home.a(home.name_of(str(shop.what))), str(Home.DIRECTIONS[shop.shop])], str(shop.shop), urgent, {"k": "buy", "shop": str(shop.shop), "what": str(shop.what)})
	if bar == "food" and int(home.things.get("pizza_at", -1)) >= 0:
		return _tip(lead + "Your pizza is on its way.", "front_door", urgent, {"k": "wait"})
	# Nothing to be had: either the shops are shut or the money is gone.
	if Game.time.in_work_hours():
		return _tip("%sYou have nothing for it and cannot buy any. Work: it pays by the minute." % lead, "workstation", urgent, _use("workstation", "work"))
	return _tip("%sYou have nothing for it, and nowhere that sells it will serve you right now." % lead, "", urgent, {"k": "wait"})


func _free_time() -> Dictionary:
	## Before nine and after five: fill up, stock up, go to bed.
	var home := Game.home
	# Top up whatever is not full with what is already to hand.
	for bar in Game.bars():
		if bar in ["job", "sleep", "fun"] or Game.bar_value(str(bar)) >= TOP_UP:
			continue
		var tip := _consume(str(bar), "", false)
		if str(tip.do.k) in ["eat", "pick", "use"]:
			tip.text = "Free time. Top up %s: %s" % [Game.bar_name(str(bar)), str(tip.text)]
			return tip
	# Something in your pocket for every habit before the shops shut.
	if Game.time.minute >= Cfg.WORK_END:
		for h in Game.needs.levels:
			if not home.carried_for(str(h)).is_empty() or not home.loose_for(str(h)).is_empty():
				continue
			var shop := home.supplier(str(h))
			if not shop.is_empty():
				return _tip("Nothing on you for %s tomorrow morning. Buy %s at %s." % [Game.bar_name(str(h)), home.a(home.name_of(str(shop.what))), str(Home.DIRECTIONS[shop.shop])], str(shop.shop), false, {"k": "buy", "shop": str(shop.shop), "what": str(shop.what)})
	var late := Game.time.minute >= LATE or Game.time.minute < Cfg.WAKE
	if Game.bar_value("fun") < IDLE_FUN and not late:
		return _tip("Free time. Fill up on Fun before tomorrow.", "console", false, _use("console", "console"))
	if Game.time.night():
		return _tip("Go to bed: it ends the day and fills Sleep.", "bed", false, _use("bed", "sleep"))
	if Game.time.minute < Cfg.WORK_START:
		if Game.time.day == 0:
			return _tip("Work starts at 09:00. Have a look round: kitchen for Food, bedroom for Sleep, living room for Fun, office for Job.", "", false, {"k": "wait"})
		return _tip("Work starts at 09:00. Until then, do what you like.", "", false, {"k": "wait"})
	return _tip("Free time. The bed ends the day from 20:00.", "", false, {"k": "wait"})


func _while_busy() -> Dictionary:
	## You are sat doing something. Say when it is time to stop.
	var act := Game.activities.current
	var id := str(act.get("id", ""))
	var per: Dictionary = act.get("per", {})
	var stop := {"k": "stop"}
	if Game.boss.ringing() and id != "work":
		return _tip("%s is calling! Stop (E) and get to your computer." % Cfg.BOSS, "workstation", true, stop)
	if per.is_empty() and id != "work":
		return _tip("%s." % str(act.get("label", "Busy")), "", false, {"k": "wait"})      # a coffee takes as long as it takes
	# What this is filling, and how far along that is.
	var mine := 100.0
	var filling: Array = []
	for bar in per:
		if float(per[bar]) > 0.0:
			filling.append(str(bar))
	if id == "work" and Game.time.in_work_hours():
		filling.append("job")
	for bar in filling:
		mine = minf(mine, Game.bar_value(str(bar)))
	# Something this is not helping needs you more: it is low, and either
	# what you are filling is fine by now or the other thing is clearly worse.
	var other := ""
	var other_v := want()
	for bar in Game.bars():
		if bar in filling or (bar == "job" and not Game.time.in_work_hours()):
			continue
		var v := Game.bar_value(str(bar))
		if v < other_v and (mine >= want() or v < mine - MARGIN):
			other_v = v
			other = str(bar)
	if other != "":
		return _tip("%s is getting low. Stop (E) and see to it." % Game.bar_name(other), "", other_v < Cfg.LOW, stop)
	if id == "work":
		return _tip("Working: Job goes up and you are paid. Stop (E) when something else gets low.", "", false, {"k": "wait"})
	# What this fills is full.
	var done := not per.is_empty()
	for bar in per:
		if float(per[bar]) > 0.0 and Game.bar_value(str(bar)) < ENOUGH:
			done = false
	if done:
		return _tip("That is enough of that. Stop (E).", "", false, stop)
	return _tip("%s. Stop (E) whenever you like." % str(act.get("label", "Busy")), "", false, {"k": "wait"})
