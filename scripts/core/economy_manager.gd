class_name EconomyManager
extends GameSystem
## EconomyManager — cash. Working pays by the minute; everything you put in
## your mouth costs.

signal money_changed(value: int, delta: int, reason: String)

var money := Cfg.START_MONEY
var earned := 0              ## total pay this week
var _cents := 0.0            ## pay not yet a whole dollar


func setup_run() -> void:
	# Some people arrive with money, and an easy week starts with more.
	money = Cfg.START_MONEY + int(Game.character().get("traits", {}).get("cash", 0)) + int(Game.diff().get("money", 0))
	earned = 0
	_cents = 0.0


func save_state() -> Dictionary:
	return {"money": money, "earned": earned, "cents": _cents}


func load_state(d: Dictionary) -> void:
	money = int(d.get("money", Cfg.START_MONEY))
	earned = int(d.get("earned", 0))
	_cents = float(d.get("cents", 0.0))


func add_money(delta: int, reason: String = "") -> void:
	money += delta
	if delta < 0:
		Game.bump("spent", -delta)
	money_changed.emit(money, delta, reason)


func can_afford(cost: int) -> bool:
	return money >= cost


func earn(amount: float) -> void:
	## Pay for a minute of work. It lands a dollar at a time, without a fuss.
	_cents += amount
	var whole := int(floor(_cents))
	if whole <= 0:
		return
	_cents -= float(whole)
	earned += whole
	Game.bump("salary", whole)
	add_money(whole, "")


func hourly() -> int:
	## What an hour at the computer pays you right now.
	return int(round(60.0 * Cfg.PAY_PER_MIN * float(Game.diff().pay) * Game.factor("pay")))


func portfolio() -> int:
	## For somebody with "investments": at five every day the money moves by
	## itself, between a fifth down and a quarter up. Returns the change.
	if not Game.quirk("portfolio") or money <= 0:
		return 0
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([Game.rng.seed, Game.time.day, "portfolio"])
	var move := int(round(float(money) * dice.randf_range(-0.2, 0.25)))
	if move == 0:
		return 0
	add_money(move, "The portfolio")
	var pct := absi(int(round(100.0 * float(move) / float(money - move))))
	if move > 0:
		Bus.toast.emit("Your portfolio is up %d%% today. You will be telling people." % pct, "money")
	else:
		Bus.toast.emit("Your portfolio is down %d%% today. You will not be telling people." % pct, "warn")
	return move
