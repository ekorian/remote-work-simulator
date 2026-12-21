class_name SaveManager
extends Node
## SaveManager — one save, written by itself: every morning and when you
## quit. It lets you put a run down and pick it up again; it does not let you
## undo one. A run that ends (either way) deletes it.
##
## Every system serialises its own state through Game.save_state(); the result
## is written with Godot's binary Variant format (objects disabled), so types
## survive the round trip. Saves carry a version and anything else is
## rejected rather than half-loaded.

signal saved(slot: String)
signal about_to_save()          ## the world writes the player's position into Game.player_pos

const SLOTS := ["auto"]
const FORMAT := 3

var enabled := true             ## tests switch this off so they never touch real saves
var dir := "user://saves"       ## tests point this at a scratch folder


func _path(slot: String) -> String:
	return "%s/%s.sav" % [dir, slot]


func can_save() -> bool:
	return Game.time.running()


func autosave() -> void:
	if enabled and can_save():
		save("auto")


func save(slot: String) -> bool:
	if not enabled or not can_save() or not slot in SLOTS:
		return false
	about_to_save.emit()
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(_path(slot), FileAccess.WRITE)
	if f == null:
		push_warning("SaveSys: cannot write %s (%s)" % [_path(slot), error_string(FileAccess.get_open_error())])
		return false
	var data := {
		"format": FORMAT,
		"version": Cfg.VERSION,
		"meta": {
			"name": str(Game.character().get("name", Game.player_name())), "diff": Game.difficulty_id, "day": Game.time.day,
			"t": int(Game.time.minute), "money": Game.economy.money, "stamp": int(Time.get_unix_time_from_system()),
		},
		"state": Game.save_state(),
	}
	f.store_var(data, false)
	f.close()
	saved.emit(slot)
	return true


func _read(slot: String) -> Dictionary:
	if not FileAccess.file_exists(_path(slot)):
		return {}
	var f := FileAccess.open(_path(slot), FileAccess.READ)
	if f == null:
		return {}
	var data: Variant = f.get_var(false)
	f.close()
	if typeof(data) != TYPE_DICTIONARY or int(data.get("format", -1)) != FORMAT:
		return {}
	if typeof(data.get("state")) != TYPE_DICTIONARY or typeof(data.get("meta")) != TYPE_DICTIONARY:
		return {}
	if int(data.state.get("version", -1)) != GameManager.SAVE_VERSION:
		return {}
	return data


func meta(slot: String) -> Dictionary:
	return _read(slot).get("meta", {})


func latest() -> String:
	## The save to continue from ("" if there is none).
	return "auto" if not meta("auto").is_empty() else ""


func load_game(slot: String) -> bool:
	var data := _read(slot)
	if data.is_empty():
		return false
	return Game.load_state(data.state)


func delete(slot: String) -> void:
	if enabled and FileAccess.file_exists(_path(slot)):
		DirAccess.remove_absolute(_path(slot))


func describe(m: Dictionary) -> String:
	if m.is_empty():
		return "Empty"
	return "%s - %s, %s %s - $%d" % [
		str(m.name), str(Cfg.diff(str(m.diff)).name), Cfg.DAYS[clampi(int(m.day), 0, Cfg.LAST_DAY)], Cfg.fmt_time(float(m.t)), int(m.money),
	]


# --- The record: how far you have ever got ------------------------------------------

func _best_path() -> String:
	return "%s/best.cfg" % dir


func best() -> Dictionary:
	## {survived, won, who, diff} for the longest run so far ({} if there is none).
	var cf := ConfigFile.new()
	if cf.load(_best_path()) != OK:
		return {}
	return {
		"survived": int(cf.get_value("best", "survived", 0)), "won": bool(cf.get_value("best", "won", false)),
		"who": str(cf.get_value("best", "who", "")), "diff": str(cf.get_value("best", "diff", "normal")),
		"wins": int(cf.get_value("best", "wins", 0)),
	}


func record(res: Dictionary) -> bool:
	## Remember a finished run if it is the longest yet. Returns true if it is.
	if not enabled:
		return false
	var old := best()
	var wins := int(old.get("wins", 0)) + (1 if bool(res.won) else 0)
	var better := int(res.survived) > int(old.get("survived", 0))
	var cf := ConfigFile.new()
	var keep: Dictionary = res if better else old
	cf.set_value("best", "survived", int(keep.get("survived", 0)))
	cf.set_value("best", "won", bool(keep.get("won", false)))
	cf.set_value("best", "who", str(keep.get("who", "")))
	cf.set_value("best", "diff", str(keep.get("diff", "normal")))
	cf.set_value("best", "wins", wins)
	DirAccess.make_dir_recursive_absolute(dir)
	cf.save(_best_path())
	return better
