class_name Home
extends GameSystem
## Home — what every object in the flat and the street does, and the loose
## things you can carry (food, drink, cigarettes, toys).
##
## The 3D world only knows object ids. It asks `options(id)` what can be done
## and calls `use(id, option)`. All rules, stock and side effects live here,
## so headless tests and bots can use the flat without any scene.
##
## One room for each bar: the office (Job), the living room (Fun), the
## kitchen (Food), the bedroom (Sleep).

const THINGS := {
	"workstation": {"name": "Work Computer", "room": "Office", "bar": "job"},
	"keyboard": {"name": "Work Computer", "room": "Office", "bar": "job"},
	"chair": {"name": "Work Computer", "room": "Office", "bar": "job"},
	"gaming_pc": {"name": "Gaming PC", "room": "Office", "bar": "fun"},
	"sofa": {"name": "Sofa", "room": "Living room", "bar": "fun"},
	"tv": {"name": "Television", "room": "Living room", "bar": "fun"},
	"console": {"name": "Gaming Console", "room": "Living room", "bar": "fun"},
	"bookshelf": {"name": "Bookshelf", "room": "Living room", "bar": "fun"},
	"exercise": {"name": "Exercise Bike", "room": "Living room", "bar": "fun"},
	"fridge": {"name": "Refrigerator", "room": "Kitchen", "bar": "food"},
	"coffee": {"name": "Coffee Machine", "room": "Kitchen", "bar": "sleep"},
	"microwave": {"name": "Microwave", "room": "Kitchen", "bar": "food"},
	"bin": {"name": "Kitchen Bin", "room": "Kitchen", "bar": ""},
	"bed": {"name": "Bed", "room": "Bedroom", "bar": "sleep"},
	# --- out in town ---
	"mart": {"name": "QuickStop", "room": "Town", "bar": "food"},
	"diner": {"name": "Patty's Take-Away", "room": "Town", "bar": "food"},
	"odds": {"name": "Odds & Ends", "room": "Town", "bar": ""},
	"cart": {"name": "Coffee Cart", "room": "Town", "bar": "sleep"},
	"vending": {"name": "Vending Machine", "room": "Town", "bar": "food"},
	"tabac": {"name": "Corner Tabac", "room": "Town", "bar": ""},
	"dealer": {"name": "A Guy You Know", "room": "Town", "bar": ""},
	"news_box": {"name": "Newspaper Box", "room": "Town", "bar": ""},
	"bench": {"name": "Park Bench", "room": "Town", "bar": "fun"},
	"hoop": {"name": "Basketball Hoop", "room": "Town", "bar": "fun"},
}

## Things you sit down to. `per` is added every game minute while it runs
## (through the same door as everything else, so traits apply). `open` runs
## until you stop it.
const TIMED := {
	"work": {"thing": "workstation", "label": "Working", "mins": 480, "speed": 3.0, "anim": "type", "per": {}, "open": true},
	"pc": {"thing": "gaming_pc", "label": "Playing on the PC", "mins": 60, "speed": 4.0, "anim": "game", "per": {"fun": 0.85}},
	"lounge": {"thing": "sofa", "label": "Lying on the sofa", "mins": 60, "speed": 4.0, "anim": "lounge", "per": {"fun": 0.4, "sleep": 0.1}},
	"tv": {"thing": "tv", "label": "Watching TV", "mins": 60, "speed": 4.0, "anim": "lounge", "per": {"fun": 0.75}},
	"console": {"thing": "console", "label": "Playing the console", "mins": 60, "speed": 4.0, "anim": "game", "per": {"fun": 1.0, "sleep": -0.05}},
	"read": {"thing": "bookshelf", "label": "Reading", "mins": 40, "speed": 4.0, "anim": "read", "per": {"fun": 0.55}},
	"workout": {"thing": "exercise", "label": "On the exercise bike", "mins": 20, "speed": 4.0, "anim": "workout", "per": {"fun": 1.3, "food": -0.3}},
	"brew": {"thing": "coffee", "label": "Making a coffee", "mins": 4, "speed": 2.0, "anim": "drink", "per": {}},
	"heat": {"thing": "microwave", "label": "Heating it up", "mins": 2, "speed": 1.5, "anim": "use", "per": {}},
	"nap": {"thing": "bed", "label": "Napping", "mins": 90, "speed": 6.0, "anim": "sleep", "per": {"sleep": 0.32}},
	"bench": {"thing": "bench", "label": "Sitting in the park", "mins": 30, "speed": 4.0, "anim": "lounge", "per": {"fun": 0.6}},
}

## Junk food. Where it turns up every morning (the flat knows where each
## named spot is), and what the fridge hands out.
const MORNING_SPOTS := ["desk", "coffee_table", "counter_a", "counter_b", "kitchen_table", "nightstand", "sofa", "tv_stand"]
const MORNING_ITEMS := 4             ## lying about on Monday
const MORNING_LATER := 1             ## and on every morning after
const FRIDGE_GROUPS := ["drink", "frozen"]
const FRIDGE_MONDAY := 3            ## things to eat in the fridge on Monday
const FRIDGE_STOCK := 2             ## and how many more turn up every morning after
const FRIDGE_MAX := 4
const FRIDGE_BEERS := 1           ## cans in the fridge door every morning
const HOT_BONUS := 1.4            ## a heated item fills this much more
const COFFEE := 14.0              ## Sleep from the first coffee of the day
const COFFEE_FADE := 0.7          ## and each one after it does this much of the last
const PIZZA_PRICE := 18
const PIZZA_MINUTES := 20
const MAX_ITEMS := 44
const SQUEEZES := 6               ## squeezes of the stress ball a day that still help
const POCKETS := 8                ## how many things fit in your pockets
const RUBBISH_FOOD := 3.0         ## what a wrapper is worth to somebody who will eat it
const TIDY_FUN := 1.0             ## Fun for putting rubbish in a bin
const TIDY_JOY := 4.0             ## times that much for somebody who loves a bin
## What turns up in the pocket of somebody who cannot account for their pockets.
const POCKET_FINDS := ["scratch_card", "rubber_duck", "cactus", "snow_globe", "teddy", "newspaper", "trophy", "flowers"]

## Things that are not food. `use`: what a click does with it in your hand.
## `big`: does not fit in a pocket.
const PROPS := {
	"stress_ball": {"name": "Stress Ball", "use": "squeeze", "price": 4, "blurb": "It has seen things."},
	"rubber_duck": {"name": "Rubber Duck", "use": "squeak", "price": 5, "blurb": "It listens. It does not judge. It squeaks."},
	"paper_ball": {"name": "Ball of Paper", "use": "", "price": 0, "blurb": "A first draft."},
	"basketball": {"name": "Basketball", "use": "", "price": 12, "big": true, "blurb": "There is a hoop in the park."},
	"book": {"name": "Airport Business Book", "use": "read", "price": 9, "blurb": "'Synergise or Die'. You will read the back."},
	"gnome": {"name": "Garden Gnome", "use": "", "price": 14, "big": true, "blurb": "He guards the lawn. He is not good at it."},
	"cactus": {"name": "Small Cactus", "use": "", "price": 7, "blurb": "The only thing in the flat that thrives on neglect. Apart from you."},
	"trophy": {"name": "Employee of the Month Trophy", "use": "", "price": 15, "blurb": "March 2019. Somebody else's name. Nobody checks."},
	"teddy": {"name": "Teddy Bear", "use": "squeeze", "price": 10, "blurb": "Emotional support, ages 3 and up."},
	"snow_globe": {"name": "Snow Globe", "use": "shake", "price": 8, "blurb": "A tiny office in a blizzard. Relatable."},
	"traffic_cone": {"name": "Traffic Cone", "use": "", "price": 0, "big": true, "blurb": "Property of the council. Was."},
	"flowers": {"name": "Bunch of Flowers", "use": "", "price": 9, "blurb": "They brighten the place up. The place does not notice."},
	"newspaper": {"name": "Newspaper", "use": "read", "price": 2, "blurb": "Yesterday's news."},
	"scratch_card": {"name": "Scratch Card", "use": "scratch", "price": 3, "blurb": "Statistically, a donation."},
}

## Where things are sold in town. `groups`: food groups; `extra`: item ids outright.
const SHOPS := {
	"mart": {"name": "QuickStop", "open": 420, "close": 1410, "groups": ["sweet", "crunchy", "drink", "frozen"], "extra": ["scratch_card", "newspaper", "beer_can", "cig_pack"], "shelf": 9, "lines": "clerk_mart"},
	"diner": {"name": "Patty's Take-Away", "open": 630, "close": 1320, "groups": ["hot"], "extra": [], "shelf": 7, "lines": "clerk_diner"},
	"odds": {"name": "Odds & Ends", "open": 600, "close": 1140, "groups": [], "extra": ["gnome", "cactus", "trophy", "teddy", "snow_globe", "basketball", "book", "flowers", "rubber_duck"], "shelf": 9, "lines": "clerk_odds"},
	"cart": {"name": "Coffee Cart", "open": 450, "close": 990, "groups": [], "extra": ["coffee_cup", "donut", "pretzel"], "shelf": 3, "lines": "clerk_cart"},
	"vending": {"name": "Vending Machine", "open": 0, "close": 1440, "groups": [], "extra": ["soda_can", "energy_can", "candy_bar", "chips"], "shelf": 4, "lines": ""},
	"tabac": {"name": "Corner Tabac", "open": 450, "close": 1410, "groups": [], "extra": ["cig_pack", "joint", "brownie", "beer_can", "wine_bottle", "whisky_flask"], "shelf": 6, "lines": "clerk_tabac"},
	"dealer": {"name": "A Guy You Know", "open": 630, "close": 1410, "groups": [], "extra": ["coke_bag"], "shelf": 1, "lines": "dealer", "shut": "The car is empty"},
}
## Shops, nearest to your front door first, and how to say where each is.
const SUPPLIERS := ["tabac", "dealer", "mart", "diner", "cart", "vending", "odds"]
const DIRECTIONS := {
	"tabac": "the Tabac next door (turn right out of your front door)",
	"dealer": "the grey car across the road, outside the QuickStop",
	"mart": "the QuickStop across the road",
	"diner": "Patty's Take-Away across the road",
	"cart": "the coffee cart up the street",
	"vending": "the vending machine across the road",
	"odds": "Odds & Ends across the road",
}
const VENDING_EATS := 12.0        ## % chance the machine keeps your money
const TOWN_SPOTS := {"garden": "gnome", "roadworks": "traffic_cone", "park": "basketball", "bench": "teddy"}

var things: Dictionary = {}      ## state of the objects in the flat
var outfit := "casual"           ## what you are wearing (always this, now)
var items: Array = []            ## loose things you can pick up: [{id, food, bites, hot, trash, spot, at}]
var held := ""                   ## id of the item in your hand ("" = empty-handed)
var pockets: Array = []          ## ids of the items in your pockets, in order
var outside := false             ## out in town (set by the 3D world)


func _ready() -> void:
	Bus.activity_ended.connect(_on_activity_ended)


func save_state() -> Dictionary:
	return {"things": things, "items": items, "held": held, "pockets": pockets}


func load_state(d: Dictionary) -> void:
	setup_run()
	for k in d.get("things", {}):
		things[k] = d.things[k]
	items = d.get("items", [])
	held = str(d.get("held", ""))
	if item(held).is_empty():
		held = ""
	pockets = []
	for pid in d.get("pockets", []):
		if not item(str(pid)).is_empty():
			pockets.append(str(pid))
	Bus.items_changed.emit()


func setup_run() -> void:
	things = {
		"snacks": FRIDGE_MONDAY, "beers": FRIDGE_BEERS + 1, "coffees": 0,
		"pizza_at": -1, "pizza_today": false, "squeezes": 0, "read": false, "hoops": 0,
	}
	items = []
	held = ""
	pockets = []
	outside = false
	add_item("stress_ball", "desk_left")
	add_item("rubber_duck", "desk_right")
	# What this character never leaves the house without: it starts in a pocket.
	for what in Game.character().get("kit", []):
		if Db.foods.has(str(what)) or PROPS.has(str(what)):
			pockets.append(str(add_item(str(what), "").id))
	_pocket_find()
	for spot in TOWN_SPOTS:
		add_item(str(TOWN_SPOTS[spot]), str(spot))
	_restock()


func new_day() -> void:
	var th: Dictionary = things
	th.snacks = mini(FRIDGE_MAX, int(th.snacks) + FRIDGE_STOCK)      # what you did not eat is still there
	th.beers = mini(FRIDGE_MAX, int(th.get("beers", 0)) + FRIDGE_BEERS)
	th.coffees = 0
	th.pizza_today = false
	th.squeezes = 0
	th.read = false
	th.hoops = 0
	_restock()
	_pocket_find()


# --- Options ----------------------------------------------------------------

func _opt(id: String, label: String, hint: String = "", ok: bool = true, why: String = "") -> Dictionary:
	return {"id": id, "label": label, "hint": hint, "ok": ok, "why": why}


func per_hour(key: String) -> Dictionary:
	## What an hour of a sit-down thing does to each bar, traits included.
	var out := {}
	for stat in TIMED[key].per:
		var v := float(TIMED[key].per[stat]) * 60.0
		if v > 0.0 and Game.active:
			v *= Game.factor(str(PlayerStats.GAIN_TRAIT[stat]))
		out[stat] = v
	return out


func _timed_hint(key: String) -> String:
	var parts: Array = []
	var rates := per_hour(key)
	for stat in rates:
		parts.append("%+d %s" % [int(round(float(rates[stat]))), str(PlayerStats.INFO[stat].name)])
	return ", ".join(parts) + " an hour" if not parts.is_empty() else ""


func _timed(key: String, label: String, ok: bool = true, why: String = "") -> Dictionary:
	return _opt(key, label, _timed_hint(key), ok, why)


func coffee_gain() -> float:
	return COFFEE * pow(COFFEE_FADE, float(int(things.get("coffees", 0))))


func options(thing: String) -> Array:
	if not Game.active:
		return []
	var th: Dictionary = things
	var out: Array = []
	match thing:
		"workstation", "keyboard", "chair":
			var open := Game.time.in_work_hours()
			var why := "Work starts at 09:00. Nobody is watching yet." if Game.time.minute < Cfg.WORK_START else "It is after 17:00. Nobody is watching."
			var hint := "Job goes up and you earn $%d an hour. It costs Fun." % Game.economy.hourly()
			if Game.boss.ringing():
				hint = "Pick up %s's call." % Cfg.BOSS
			out.append(_opt("work", "Work", hint, open, why))
		"gaming_pc":
			out.append(_timed("pc", "Play a game"))
			var waiting := int(th.get("pizza_at", -1)) >= 0
			var broke := not Game.economy.can_afford(PIZZA_PRICE)
			var why := "It is on its way." if waiting else ("One pizza a day. Have some dignity." if bool(th.get("pizza_today", false)) else "You cannot afford a pizza.")
			out.append(_opt("pizza", "Order a pizza  -  $%d" % PIZZA_PRICE, "%s. At your front door in %d minutes." % [gives(Db.foods["pizza_box"]), PIZZA_MINUTES], not waiting and not bool(th.get("pizza_today", false)) and not broke, why))
		"sofa":
			out.append(_timed("lounge", "Lie down"))
		"tv":
			out.append(_timed("tv", "Watch TV"))
		"console":
			out.append(_timed("console", "Play video games"))
		"bookshelf":
			out.append(_timed("read", "Read a book"))
		"exercise":
			out.append(_timed("workout", "Ride the bike"))
		"fridge":
			var hands := held != "" and fits_pocket(item(held)) != ""
			var n := int(th.snacks)
			out.append(_opt("take", "Take something to eat", "Free. %d left." % n, n > 0 and not hands, "Your hands are full." if hands else "The fridge is empty until tomorrow."))
			var cans := int(th.get("beers", 0))
			out.append(_opt("beer", "Take a beer", "Free. %d left." % cans, cans > 0 and not hands, "Your hands are full." if hands else "No beer left until tomorrow."))
		"coffee":
			out.append(_opt("brew", "Make a coffee", "+%d Sleep. Each one today does less." % int(round(coffee_gain() * Game.factor("rest")))))
		"microwave":
			var mine := item(held)
			if not mine.is_empty() and not bool(mine.trash) and str(food(mine).get("group", "")) == "hot":
				out.append(_opt("heat", "Heat up the %s" % item_name(mine).to_lower(), "It fills you %d%% more." % int(round((HOT_BONUS - 1.0) * 100.0)), not bool(mine.hot), "It is already hot."))
		"bed":
			if Game.time.night():
				out.append(_opt("sleep", "Sleep until 08:00", "+%d Sleep. Food and habits fall a little overnight." % int(round(minf(100.0, sleep_hours() * Cfg.SLEEP_PER_HOUR * Game.factor("rest"))))))
			else:
				out.append(_timed("nap", "Take a nap"))
		"bench":
			out.append(_timed("bench", "Sit down"))
		"hoop":
			out.append(_opt("look", "Look at the hoop", "Throw a basketball through it (Q)."))
		"news_box":
			out.append(_buy_opt("news_box", "newspaper"))
		"mart", "diner", "odds", "cart", "vending", "tabac", "dealer":
			if not shop_open(thing):
				out.append(_opt("closed", str(SHOPS[thing].get("shut", "%s is closed" % str(SHOPS[thing].name))), "", false, "Open %s to %s." % [Cfg.fmt_time(float(SHOPS[thing].open)), Cfg.fmt_time(float(SHOPS[thing].close))]))
			else:
				for what in shop_stock(thing):
					out.append(_buy_opt(thing, str(what)))
		"bin":
			var junk := item(held)
			if not junk.is_empty():
				out.append(_opt("bin", "Bin the %s" % item_name(junk).to_lower(), "A tidy flat is a small pleasure." if bool(junk.trash) else "It is still good. Mostly."))
	return out


func usable(thing: String) -> bool:
	## Is there anything at all to do with this object right now?
	return not options(thing).is_empty()


func use(thing: String, opt_id: String) -> bool:
	## Perform an option. Returns true if something happened.
	var found: Dictionary = {}
	for o in options(thing):
		if o.id == opt_id:
			found = o
			break
	if found.is_empty():
		return false
	if not found.ok:
		Bus.toast.emit(str(found.why), "warn")
		return false
	var th: Dictionary = things
	if TIMED.has(opt_id):
		_start_timed(opt_id)
		return true
	match opt_id:
		"sleep":
			Game.sleep()
		"take":
			th.snacks = int(th.snacks) - 1
			var choice: Array = []
			for fid in Db.foods:
				if str(Db.foods[fid].group) in FRIDGE_GROUPS and not bool(Db.foods[fid].caffeine):
					choice.append(fid)
			choice.sort()
			var got := add_item(str(Game.pick(choice)), "hand")
			hold(str(got.id))
			Bus.sfx.emit("pickup")
			Bus.toast.emit("You took: %s." % item_name(got), "info")
		"beer":
			th.beers = int(th.get("beers", 0)) - 1
			var can := add_item("beer_can", "hand")
			hold(str(can.id))
			Bus.sfx.emit("pickup")
		"pizza":
			Game.economy.add_money(-PIZZA_PRICE, "Pizza")
			th.pizza_today = true
			th.pizza_at = Game.time.now() + PIZZA_MINUTES
			Bus.sfx.emit("buy")
			Bus.toast.emit("Pizza ordered. It will be at the front door in %d minutes." % PIZZA_MINUTES, "good")
		"bin":
			bin(held)
		"look", "closed":
			pass
		_:
			if opt_id.begins_with("buy_"):
				buy(thing, opt_id.trim_prefix("buy_"))
	Bus.thing_changed.emit(thing)
	return true


func _start_timed(key: String) -> void:
	var a: Dictionary = TIMED[key].duplicate(true)
	a["id"] = key
	match key:
		"work":
			a.mins = maxi(1, Cfg.WORK_END - int(Game.time.minute))
		"heat":
			a["item"] = held
	Game.activities.start(a)
	if key == "work":
		Game.boss.answer()           # if he was ringing, you have just picked up
	Bus.thing_changed.emit(str(a.thing))


func _on_activity_ended(a: Dictionary, completed: bool) -> void:
	if not completed or not Game.active:
		return
	match str(a.get("id", "")):
		"brew":
			var gain := coffee_gain()
			things.coffees = int(things.get("coffees", 0)) + 1
			Game.stats.add("sleep", gain, "Coffee")
			Bus.sfx.emit("sip")
			if int(things.coffees) == 4:
				Bus.toast.emit("That is a lot of coffee. It has stopped working and started vibrating.", "warn")
		"heat":
			var warmed := item(str(a.get("item", "")))
			if not warmed.is_empty():
				warmed.hot = true
				Bus.sfx.emit("good")
				Bus.toast.emit("Your %s is now dangerously hot in the middle and cold at the edges." % item_name(warmed).to_lower(), "good")
				Bus.items_changed.emit()
	Bus.thing_changed.emit(str(a.get("thing", "")))


func tick() -> void:
	## One game minute: the pizza you ordered.
	if not Game.time.running():
		return
	if outside:
		Game.bump("outside_min")
	if int(things.get("pizza_at", -1)) >= 0 and Game.time.now() >= int(things.pizza_at):
		things.pizza_at = -1
		add_item("pizza_box", "doormat")
		Bus.sfx.emit("ring")
		Bus.toast.emit("Knock knock. Your pizza is on the doormat.", "good")


func sleep_hours() -> float:
	## How long a night in bed would be if you got in now.
	var m := Game.time.minute
	return (float(Cfg.WAKE) - m if m < float(Cfg.WAKE) else 1440.0 - m + float(Cfg.WAKE)) / 60.0


# ---------------------------------------------------------------------------
# Loose items: junk food, what is left of it, and things to fidget with
# ---------------------------------------------------------------------------

func item(id: String) -> Dictionary:
	if id == "":
		return {}
	for it in items:
		if str(it.id) == id:
			return it
	return {}


func food(it: Dictionary) -> Dictionary:
	return Db.foods.get(str(it.get("food", "")), {})


func item_name(it: Dictionary) -> String:
	var def := food(it)
	if def.is_empty():
		return str(PROPS.get(str(it.get("food", "")), {}).get("name", "Thing"))
	if bool(it.get("trash", false)):
		return str(def.trash_name) if str(def.trash_name) != "" else "Rubbish"
	return str(def.display_name)


func item_model(it: Dictionary) -> String:
	## Which FoodKit model shows this item right now.
	var def := food(it)
	if def.is_empty():
		return str(it.get("food", ""))          # a toy: the id is the model
	return str(def.trash) if bool(it.get("trash", false)) else str(def.model)


func add_item(food_id: String, spot: String = "", trash: bool = false) -> Dictionary:
	## Put something in the flat. `spot` names a place the apartment knows
	## ("desk", "doormat", "hand"...); the 3D world moves it from there.
	var def: Dictionary = Db.foods.get(food_id, {})
	var it := {
		"id": Game.next_id("i"), "food": food_id, "bites": int(def.get("bites", 0)),
		"hot": false, "trash": trash, "spot": spot, "at": [],
	}
	items.append(it)
	while items.size() > MAX_ITEMS:
		# Too much stuff: the oldest rubbish goes first, then the oldest food.
		# Never what you are carrying, and never an ornament.
		var drop: Dictionary = {}
		for pass_n in 2:
			for old in items:
				if str(old.id) == held or str(old.id) in pockets or old == it or is_prop(old):
					continue
				if bool(old.trash) or pass_n == 1:
					drop = old
					break
			if not drop.is_empty():
				break
		if drop.is_empty():
			break
		items.erase(drop)
	Bus.items_changed.emit()
	return it


func remove_item(id: String) -> void:
	var it := item(id)
	if it.is_empty():
		return
	items.erase(it)
	if held == id:
		held = ""
	pockets.erase(id)
	Bus.items_changed.emit()


func hold(id: String) -> bool:
	## Take something in your hand. What was there goes in a pocket if it fits.
	if item(id).is_empty():
		return false
	if held != "" and held != id:
		if not stow(held):
			return false
	pockets.erase(id)
	held = id
	item(id).spot = ""
	Bus.items_changed.emit()
	return true


# --- Pockets ---------------------------------------------------------------------

func fits_pocket(it: Dictionary) -> String:
	## "" if this would go in a pocket, otherwise why not.
	if it.is_empty():
		return "Nothing to put away"
	if bool(PROPS.get(str(it.food), {}).get("big", false)) or item_model(it) in ["pizza_box", "trash_pizza_box", "drumsticks", "popcorn", "wine_bottle", "trash_bottle"]:
		return "%s does not fit in a pocket" % item_name(it)
	if pockets.size() >= POCKETS:
		return "Your pockets are full"
	return ""


func stow(id: String) -> bool:
	## Put an item (in your hand, or lying in front of you) in your pockets.
	var it := item(id)
	if str(id) in pockets:
		return true
	var why := fits_pocket(it)
	if why != "":
		Bus.toast.emit(why + ".", "warn")
		return false
	pockets.append(id)
	it.spot = ""
	if held == id:
		held = ""
	Bus.sfx.emit("pickup")
	Bus.items_changed.emit()
	return true


func draw(id: String) -> bool:
	## Take something out of a pocket.
	return str(id) in pockets and hold(id)


func draw_slot(i: int) -> bool:
	return i >= 0 and i < pockets.size() and draw(str(pockets[i]))


func cycle(dir: int) -> bool:
	## Swap what is in your hand for the next thing in your pockets.
	if pockets.is_empty():
		return false
	return draw(str(pockets[0] if dir > 0 else pockets[pockets.size() - 1]))


func carried() -> Array:
	## Everything on you: the hand first, then the pockets.
	var out: Array = []
	if held != "":
		out.append(item(held))
	for pid in pockets:
		out.append(item(str(pid)))
	return out


# --- Shops -------------------------------------------------------------------------

func shop_open(shop: String) -> bool:
	var s: Dictionary = SHOPS.get(shop, {})
	if s.is_empty():
		return true
	var m := fposmod(Game.time.minute, 1440.0)
	return m >= float(s.open) and m < float(s.close)


func price_of(what: String) -> int:
	if Db.foods.has(what):
		return int(Db.foods[what].price)
	return int(PROPS.get(what, {}).get("price", 0))


func a(it_name: String) -> String:
	## "a cheeseburger", "an ice lolly", "some fries": an item's name as it reads in a sentence.
	var n := it_name.to_lower()
	if n in ["popcorn", "dry cereal", "leftover pizza"] or (n.ends_with("s") and not n.ends_with("ss") and not n.contains(" of ")):
		return "some " + n
	return ("an " if n.left(1) in ["a", "e", "i", "o", "u"] else "a ") + n


func name_of(what: String) -> String:
	if Db.foods.has(what):
		return str(Db.foods[what].display_name)
	return str(PROPS.get(what, {}).get("name", what))


func shop_stock(shop: String) -> Array:
	## What a shop has on the shelf today: the same all day, different tomorrow.
	var s: Dictionary = SHOPS.get(shop, {})
	var pool: Array = []
	for fid in Db.foods:
		if str(Db.foods[fid].group) in s.get("groups", []) and int(Db.foods[fid].price) > 0 and not fid in s.get("extra", []):
			pool.append(fid)
	pool.sort()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([Game.rng.seed, Game.time.day, shop])
	var out: Array = []
	var extras: Array = s.get("extra", [])
	var room: int = int(s.get("shelf", 8)) - extras.size()
	if s.get("groups", []).is_empty():
		room = 0
		pool = []
	while out.size() < room and not pool.is_empty():
		var pick: String = pool[dice.randi() % pool.size()]
		pool.erase(pick)
		out.append(pick)
	out.sort()
	if s.get("groups", []).is_empty():
		var extra: Array = s.get("extra", []).duplicate()
		while extra.size() > int(s.get("shelf", 8)):
			extra.remove_at(dice.randi() % extra.size())
		return extra
	return out + s.get("extra", [])


func _buy_opt(shop: String, what: String) -> Dictionary:
	var cost := price_of(what)
	var hint := str(Db.foods[what].blurb) if Db.foods.has(what) else str(PROPS.get(what, {}).get("blurb", ""))
	if Db.foods.has(what):
		hint = "%s. %s" % [gives(Db.foods[what]), hint]
	var room: bool = held == "" or fits_pocket(item(held)) == ""
	var ok: bool = Game.economy.can_afford(cost) and room
	var why := "You can't afford it." if not Game.economy.can_afford(cost) else "Your hands and pockets are full."
	return _opt("buy_" + what, "%s  -  $%d" % [name_of(what), cost], hint, ok, why)


func buy(shop: String, what: String) -> Dictionary:
	## Pay for something and walk away with it in your hand. Returns the item ({} if not).
	var cost := price_of(what)
	if not shop_open(shop) or not (what in shop_stock(shop) or shop == "news_box") or not Game.economy.can_afford(cost):
		return {}
	if held != "" and not stow(held):
		return {}
	Game.economy.add_money(-cost, name_of(what))
	Game.bump("bought")
	if shop == "vending" and Game.chance(VENDING_EATS):
		Bus.sfx.emit("bad")
		Bus.toast.emit("The machine took your $%d and gave you a noise." % cost, "bad")
		return {}
	var it := add_item(what, "hand")
	hold(str(it.id))
	Bus.sfx.emit("coin")
	var lines := Db.lines(str(SHOPS.get(shop, {}).get("lines", "")))
	if not lines.is_empty() and Game.chance(45.0):
		Bus.toast.emit("\"%s\"" % str(Game.pick(lines)), "info")
	return it


func release() -> void:
	if held != "":
		held = ""
		Bus.items_changed.emit()


# --- Eating, drinking, smoking --------------------------------------------------------

func fills(def: Dictionary) -> Dictionary:
	## How far a whole one of these fills each bar, before traits: {bar: amount}.
	var out := {}
	if def.is_empty():
		return out
	if float(def.fullness) > 0.0:
		out["food"] = float(def.fullness)
	if bool(def.caffeine) and float(def.energy) > 0.0:
		out["sleep"] = float(def.energy)
	var habits := Game.needs.fills(def)
	for h in habits:
		out[h] = float(habits[h])
	return out


func bite_view(it: Dictionary) -> Dictionary:
	## What the next go at this would do: {ok, why, verb, fills: {bar: amount}}.
	var def := food(it)
	var v := {"ok": false, "why": "", "verb": "Eat", "fills": {}}
	if not def.is_empty() and bool(it.get("trash", false)) and Game.quirk("eats_rubbish"):
		# Not food. That has never stopped him.
		v["rubbish"] = true
		v.fills = {"food": RUBBISH_FOOD * Game.factor("food")}
		if Game.stats.get_value("food") >= 99.5:
			v.why = "You are full. Even for this."
			return v
		v.ok = true
		return v
	if def.is_empty() or bool(it.get("trash", false)) or int(it.get("bites", 0)) <= 0:
		v.why = "Not food"
		return v
	var n := float(maxi(1, int(def.bites)))
	var whole := fills(def)
	for bar in whole:
		var amount := float(whole[bar]) / n
		if bar == "food":
			amount *= (HOT_BONUS if bool(it.get("hot", false)) else 1.0) * Game.factor("food")
		elif bar == "sleep":
			amount *= Game.factor("rest")
		v.fills[bar] = amount
	v.verb = Game.needs.verb(def)
	if not Game.needs.is_vice(def) and not whole.has("sleep") and Game.stats.get_value("food") >= 99.5:
		v.why = "You are full."
		return v
	v.ok = true
	return v


func gives(def: Dictionary) -> String:
	## What a whole one of these does, in a few words (shop shelves, tills).
	var parts: Array = []
	var whole := fills(def)
	for bar in whole:
		var amount := int(round(minf(100.0, float(whole[bar]))))
		if bar in ["smoke", "coke"] and int(def.bites) > 1 and float(def.weed) <= 0.0:
			parts.append("+%d %s a go, %d goes" % [int(round(float(whole[bar]) / float(def.bites))), Game.bar_name(str(bar)), int(def.bites)])
		else:
			parts.append("+%d %s" % [amount, Game.bar_name(str(bar))])
	return ", ".join(parts) if not parts.is_empty() else "Does nothing for you"


func eat(id: String) -> Dictionary:
	## One bite (or gulp, or drag). Returns {ok, done, why}: `done` when that was the last of it.
	var it := item(id)
	var view := bite_view(it)
	if not bool(view.ok):
		if str(view.why) != "":
			Bus.toast.emit(str(view.why), "warn")
		return {"ok": false, "done": false, "why": str(view.why)}
	var def := food(it)
	var label := item_name(it)
	if bool(view.get("rubbish", false)):
		return _eat_rubbish(it, label)
	var share := 1.0 / float(maxi(1, int(def.bites)))
	it.bites = int(it.bites) - 1
	# The bars take the trait themselves (add() multiplies what fills them).
	Game.stats.add("food", float(def.fullness) * share * (HOT_BONUS if bool(it.get("hot", false)) else 1.0), label)
	if bool(def.caffeine):
		Game.stats.add("sleep", float(def.energy) * share, label)
	if Game.needs.is_vice(def):
		_indulge(def, share)
	else:
		Game.bump("bites")
	if not Game.time.running():
		return {"ok": true, "done": false, "why": ""}
	Bus.item_bitten.emit(it, int(it.bites))
	var done := int(it.bites) <= 0
	if done:
		if str(def.trash) != "":
			it.trash = true
			it.hot = false
		else:
			remove_item(id)
	Bus.items_changed.emit()
	return {"ok": true, "done": done, "why": ""}


func _eat_rubbish(it: Dictionary, label: String) -> Dictionary:
	## The wrapper, the can, the box: gone, and no bin involved.
	Game.stats.add("food", RUBBISH_FOOD, label)
	Game.bump("rubbish_eaten")
	remove_item(str(it.id))
	if not Game.flag("ate_rubbish"):
		Game.set_flag("ate_rubbish")
		Bus.toast.emit("You ate the %s. Nobody saw. You saw." % label.to_lower(), "info")
	return {"ok": true, "done": true, "why": ""}


func _pocket_find() -> void:
	## Somebody who wakes up with something in a pocket and no idea how.
	if not Game.quirk("pocket_luck") or pockets.size() >= POCKETS:
		return
	var pool: Array = POCKET_FINDS.duplicate()
	for fid in Db.foods:
		if not Game.needs.is_vice(Db.foods[fid]) and int(Db.foods[fid].price) > 0 and not str(Db.foods[fid].model) in ["pizza_box", "drumsticks", "popcorn"]:
			pool.append(fid)
	pool.sort()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([Game.rng.seed, Game.time.day, "pocket"])
	var found := add_item(str(pool[dice.randi() % pool.size()]), "")
	pockets.append(str(found.id))
	Bus.items_changed.emit()
	if Game.time.day > 0:
		Bus.toast.emit("There is a %s in your pocket. You have no memory of this." % item_name(found).to_lower(), "info")


func _indulge(def: Dictionary, share: float) -> void:
	## A cigarette, a drink, a joint: what it does is the Needs system's business.
	var before := Game.needs.drunk_state()
	Game.needs.take(def, share)
	for habit in Game.needs.feeds(def):
		if not Game.needs.has(str(habit)) and not Game.flag("tried_" + str(habit)):
			Game.set_flag("tried_" + str(habit))
			Bus.toast.emit({
				"smoke": "You do not smoke. Your lungs would like that on record.",
				"drink": "You are not a drinker. This will not take much.",
				"weed": "You do not usually. The afternoon is about to get longer.",
				"coke": "You do not usually. You are about to be very good company, in your own opinion.",
			}[str(habit)], "info")
	var now := Game.needs.drunk_state()
	if now != before and now != "":
		Bus.toast.emit({
			"tipsy": "A pleasant glow. You are tipsy.",
			"drunk": "You are drunk. Work will go slower, and so will you.",
			"plastered": "You are plastered. The floor has opinions.",
		}[now], "good" if now == "tipsy" else "bad")


func bin(id: String) -> bool:
	## Throw an item away. Rubbish in a bin is a small pleasure; for some, a large one.
	var it := item(id)
	if it.is_empty():
		return false
	if is_prop(it) and str(it.food) != "paper_ball":
		Bus.toast.emit("You would miss it by Thursday.", "info")
		return false
	var was_trash := bool(it.trash)
	var label := item_name(it)
	remove_item(id)
	Game.bump("binned")
	Bus.sfx.emit("pop")
	if was_trash:
		Game.stats.add("fun", TIDY_FUN * (TIDY_JOY if Game.quirk("tidy") else 1.0), "Tidied up")
	else:
		Bus.toast.emit("You threw away a perfectly good %s." % label.to_lower(), "info")
	return true


func is_prop(it: Dictionary) -> bool:
	return PROPS.has(str(it.get("food", "")))


func is_toy(it: Dictionary) -> bool:
	return is_prop(it)


func prop(it: Dictionary) -> Dictionary:
	return PROPS.get(str(it.get("food", "")), {})


func prop_verb(it: Dictionary) -> String:
	return str(prop(it).get("use", ""))


func fidget(id: String) -> bool:
	## The thing you do with an object that is not food. False if there is nothing to do.
	var it := item(id)
	if not is_prop(it) or not Game.time.running():
		return false
	match prop_verb(it):
		"squeeze":
			things.squeezes = int(things.get("squeezes", 0)) + 1
			if int(things.squeezes) <= SQUEEZES:
				Game.stats.add("fun", 1.0, item_name(it))
			elif int(things.squeezes) == SQUEEZES + 1:
				Bus.toast.emit("That is all the comfort there is in it today.", "info")
			Bus.sfx.emit("pop")
		"squeak":
			Bus.sfx.emit("squeak")
		"shake":
			Bus.sfx.emit("whoosh")
			Bus.toast.emit("It snows on the tiny office. Nobody in there looks up.", "info")
		"read":
			if bool(things.get("read", false)):
				Bus.toast.emit("You have read enough for one day.", "info")
			else:
				things.read = true
				Game.stats.add("fun", 5.0, item_name(it))
				Bus.toast.emit("Page four: a man in Leeds has trained a pigeon to queue. You feel better.", "good")
		"scratch":
			var roll := Game.rng.randf() * 100.0
			var won := 60 if roll < 1.0 else (12 if roll < 8.0 else (3 if roll < 28.0 else 0))
			remove_item(id)
			if won > 0:
				Game.economy.add_money(won, "Scratch card")
				Bus.sfx.emit("payday" if won >= 12 else "coin")
				Bus.toast.emit("Three cherries. You won $%d." % won, "money")
			else:
				Bus.sfx.emit("bad")
				Bus.toast.emit("Two cherries and a lemon. Nothing.", "info")
		_:
			return false
	return true


func hoop() -> void:
	## A basketball went through the hoop in the park.
	things.hoops = int(things.get("hoops", 0)) + 1
	Bus.sfx.emit("good")
	if int(things.hoops) <= 5:
		Game.stats.add("fun", 3.0, "Nothing but net")
	Bus.toast.emit("Swish. That is %d today." % int(things.hoops), "good")


func rubbish() -> int:
	var n := 0
	for it in items:
		if bool(it.trash):
			n += 1
	return n


# --- What you have, and where to get more (the coach and the bots ask) -------------------

func helps(it: Dictionary, bar: String) -> float:
	## How far what is left of this item would fill a bar (0 if it does nothing for it).
	var def := food(it)
	if def.is_empty() or bool(it.get("trash", false)) or int(it.get("bites", 0)) <= 0:
		return 0.0
	if bar == "food" and Game.needs.is_vice(def):
		return 0.0               # a beer is not lunch
	return float(fills(def).get(bar, 0.0)) * float(it.bites) / float(maxi(1, int(def.bites)))


func carried_for(bar: String) -> Dictionary:
	## The thing on you that does the most for a bar ({} if nothing does).
	var best: Dictionary = {}
	for it in carried():
		if helps(it, bar) > helps(best, bar):
			best = it
	return best


func loose_for(bar: String) -> Dictionary:
	## Something lying about that would do for a bar ({} if nothing).
	var best: Dictionary = {}
	for it in items:
		if str(it.id) == held or str(it.id) in pockets:
			continue
		if helps(it, bar) > helps(best, bar):
			best = it
	return best


func supplier(bar: String) -> Dictionary:
	## Where to buy something for a bar right now: {shop, what}, the nearest
	## open place first, and there the most of it you can get for your money.
	## Empty if nowhere open sells it, or you cannot afford any of it.
	for shop in SUPPLIERS:
		if not shop_open(str(shop)):
			continue
		var best := ""
		var best_value := 0.0
		for what in shop_stock(str(shop)):
			var def: Dictionary = Db.foods.get(str(what), {})
			if def.is_empty() or not Game.economy.can_afford(int(def.price)):
				continue
			if bar == "food" and Game.needs.is_vice(def):
				continue
			var value := float(fills(def).get(bar, 0.0)) / float(maxi(1, int(def.price)))
			if value > best_value:
				best_value = value
				best = str(what)
		if best != "":
			return {"shop": str(shop), "what": best}
	return {}


func pizza_ok() -> bool:
	return int(things.get("pizza_at", -1)) < 0 and not bool(things.get("pizza_today", false)) and Game.economy.can_afford(PIZZA_PRICE)


func _restock() -> void:
	## Every morning there is junk food lying about. Nobody remembers buying it.
	if Db.foods.is_empty():
		return
	var taken := {}
	for it in items:
		if str(it.spot) in MORNING_SPOTS:
			taken[str(it.spot)] = true
	var spots: Array = []
	for s in MORNING_SPOTS:
		if not taken.has(s):
			spots.append(s)
	var pool: Array = []
	for fid in Db.foods:
		if fid != "pizza_box" and not Game.needs.is_vice(Db.foods[fid]) and float(Db.foods[fid].fullness) >= 10.0:
			pool.append(fid)           # nobody leaves cigarettes and beer lying about: you buy those
	pool.sort()
	# Its own dice, seeded from the run and the day: what is lying about
	# never changes what else happens in the week.
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([Game.rng.seed, Game.time.day, "junk"])
	for i in (MORNING_ITEMS if Game.time.day == 0 else MORNING_LATER):
		if spots.is_empty() or pool.is_empty():
			break
		var spot: String = spots[dice.randi() % spots.size()]
		spots.erase(spot)
		var fid: String = pool[dice.randi() % pool.size()]
		pool.erase(fid)
		add_item(fid, spot)
