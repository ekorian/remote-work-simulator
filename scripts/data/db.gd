class_name Db
extends RefCounted
## Db — the static content database. Loads every DataDef under
## res://resources once and exposes it as dictionaries keyed by id.
## Content is authored as Resources; nothing here is mutable game state.

const ROOT := "res://resources"
const KINDS := {"difficulties": "balancing", "texts": "text", "foods": "food", "characters": "characters"}

static var difficulties: Dictionary = {}
static var texts: Dictionary = {}
static var foods: Dictionary = {}
static var characters: Dictionary = {}
static var errors: Array = []
static var _loaded := false


static func load_all(force: bool = false) -> void:
	if _loaded and not force:
		return
	_loaded = true
	errors = []
	difficulties = _load("difficulties")
	texts = _load("texts")
	foods = _load("foods")
	characters = _load("characters")


static func _load(kind: String) -> Dictionary:
	var out := {}
	var dir := "%s/%s" % [ROOT, KINDS[kind]]
	var names := ResourceLoader.list_directory(dir)
	if names.is_empty():
		errors.append("No resources found in %s" % dir)
	for file in names:
		if not (file.ends_with(".tres") or file.ends_with(".res")):
			continue
		var res: Resource = load("%s/%s" % [dir, file])
		var def := res as DataDef
		if def == null or def.id == "":
			errors.append("Not a valid DataDef: %s/%s" % [dir, file])
			continue
		if out.has(def.id):
			errors.append("Duplicate id '%s' in %s" % [def.id, dir])
		out[def.id] = def.to_dict()
	return out


static func lines(key: String) -> Array:
	## Flavour lines for a key, from any text bank.
	for bank in texts.values():
		if bank.lines.has(key):
			return bank.lines[key]
	return []


static func character_order() -> Array:
	## Character ids in the order the picker shows them.
	var ids: Array = characters.keys()
	ids.sort_custom(func(a, b): return int(characters[a].order) < int(characters[b].order))
	return ids
