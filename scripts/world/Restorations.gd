class_name Restorations
extends RefCounted
## Restoring rare finds (Phase 6, T6; docs/restoration.md): an old tube radio,
## a moped and a jukebox turn up worn out once Scrappy is back. On the
## restoration stand next to the workbench each takes three steps with
## materials from the basket (paint and bulbs cost a little money). A finished
## piece is kept as decor for the yard or sold to a collector at today's
## collectibles price. Each piece is restored once; one is in play at a time.
## This is the bookkeeping; the stand and the scene do the rest.

## Piece -> worn find (item), decor it becomes (placeable), where it turns up,
## collector's value at 100 % and its three steps. A step needs materials
## (kind -> count, see kind_of) and/or credits.
const PIECES: Dictionary = {
	"tube_radio": {
		"item": "restore_tube_radio", "decor": "decor_tube_radio", "sources": ["stash", "trip_town"], "value": 180,
		"steps": [
			{"key": "restore.step.tube_radio.0", "needs": {"wood": 1}, "credits": 0},
			{"key": "restore.step.tube_radio.1", "needs": {"electronics": 1, "copper": 1}, "credits": 0},
			{"key": "restore.step.tube_radio.2", "needs": {}, "credits": 0},
		],
	},
	"moped": {
		"item": "restore_moped", "decor": "decor_moped", "sources": ["wreck", "trip_farm"], "value": 420,
		"steps": [
			{"key": "restore.step.moped.0", "needs": {"steel": 2}, "credits": 0},
			{"key": "restore.step.moped.1", "needs": {"aluminium": 1, "copper": 1}, "credits": 0},
			{"key": "restore.step.moped.2", "needs": {}, "credits": 25},
		],
	},
	"jukebox": {
		"item": "restore_jukebox", "decor": "decor_jukebox", "sources": ["rail", "trip_railway"], "value": 650,
		"steps": [
			{"key": "restore.step.jukebox.0", "needs": {"aluminium": 1, "wood": 1}, "credits": 0},
			{"key": "restore.step.jukebox.1", "needs": {"electronics": 2, "copper": 1}, "credits": 0},
			{"key": "restore.step.jukebox.2", "needs": {}, "credits": 40},
		],
	},
}
const PIECE_ORDER: PackedStringArray = ["tube_radio", "moped", "jukebox"]
## Material kinds a step can ask for (wood by name, the rest by price group).
const KINDS: PackedStringArray = ["wood", "steel", "copper", "aluminium", "electronics"]
## Source -> [base chance, plus per miss]. Stashes are searched often, so
## their chance starts low.
const CHANCES: Dictionary = {
	"stash": [0.03, 0.02], "wreck": [0.08, 0.05], "rail": [0.12, 0.08],
	"trip_town": [0.12, 0.08], "trip_farm": [0.12, 0.08], "trip_railway": [0.12, 0.08],
}
## Seconds E is held for one step.
const STEP_SECONDS := 2.5
const CHOICE_KEPT := "kept"
const CHOICE_SOLD := "sold"

signal finished(piece: String)

## Piece -> "kept" or "sold".
var done: Dictionary = {}
## Piece on the stand ("" = none) and how many of its steps are done.
var stand_piece: String = ""
var stand_step: int = 0
## Source -> misses since its last find.
var misses: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


static func is_restorable(item_id: String) -> bool:
	return not piece_of_item(item_id).is_empty()


## "moped" for "restore_moped", else "".
static func piece_of_item(item_id: String) -> String:
	for piece: String in PIECE_ORDER:
		if str(PIECES[piece]["item"]) == item_id:
			return piece
	return ""


static func item_of(piece: String) -> String:
	return str(PIECES[piece]["item"]) if PIECES.has(piece) else ""


static func decor_of(piece: String) -> String:
	return str(PIECES[piece]["decor"]) if PIECES.has(piece) else ""


static func steps_of(piece: String) -> Array:
	return PIECES[piece]["steps"] if PIECES.has(piece) else []


static func sources_of(piece: String) -> PackedStringArray:
	return PackedStringArray(PIECES[piece]["sources"]) if PIECES.has(piece) else PackedStringArray()


## Material kind of a basket piece for the steps, "" if it is none: bales,
## finds, crates and papers never count.
static func kind_of(definition: ItemDefinition) -> String:
	if definition == null or definition.id.begins_with("bale_"):
		return ""
	if definition.category in ["collectible", "restorable", "sealed", "document"]:
		return ""
	if definition.id.contains("wood"):
		return "wood"
	return definition.market_group if KINDS.has(definition.market_group) else ""


## What the collector pays today (`factor` = collectibles price of the day).
static func value_of(piece: String, factor: float = 1.0) -> int:
	return int(round(float(PIECES[piece]["value"]) * factor)) if PIECES.has(piece) else 0


func is_done(piece: String) -> bool:
	return done.has(piece)


## Pieces of this source still to come: not finished, not on the stand and
## not lying around (`present`: pieces in the yard, basket or storage).
func get_missing(source: String, present: PackedStringArray = []) -> PackedStringArray:
	var missing: PackedStringArray = []
	for piece: String in PIECE_ORDER:
		if sources_of(piece).has(source) and not done.has(piece) and piece != stand_piece \
				and not present.has(piece):
			missing.append(piece)
	return missing


func get_chance(source: String) -> float:
	var entry: Array = CHANCES.get(source, [0.0, 0.0])
	return minf(1.0, float(entry[0]) + float(entry[1]) * int(misses.get(source, 0)))


## A try at this source: returns the worn find's item id or "". Nothing comes
## while a piece is in play (`present` or on the stand). `roll_value` < 0 rolls.
func roll(source: String, present: PackedStringArray = [], roll_value: float = -1.0) -> String:
	if not present.is_empty() or not stand_piece.is_empty():
		return ""
	var missing: PackedStringArray = get_missing(source, present)
	if missing.is_empty():
		return ""
	var value: float = roll_value if roll_value >= 0.0 else _rng.randf()
	if value >= get_chance(source):
		misses[source] = int(misses.get(source, 0)) + 1
		return ""
	misses.erase(source)
	return item_of(missing[_rng.randi_range(0, missing.size() - 1)])


func has_piece() -> bool:
	return not stand_piece.is_empty()


## Puts a worn find on the stand. False if the stand is taken or it is no piece.
func put_on(item_id: String) -> bool:
	var piece: String = piece_of_item(item_id)
	if piece.is_empty() or has_piece() or done.has(piece):
		return false
	stand_piece = piece
	stand_step = 0
	return true


## The next step of the piece on the stand, or {} when it is finished.
func get_step() -> Dictionary:
	var steps: Array = steps_of(stand_piece)
	return steps[stand_step] if stand_step < steps.size() else {}


func is_finished() -> bool:
	return has_piece() and stand_step >= steps_of(stand_piece).size()


## One step done. Returns true when the piece is finished.
func advance() -> bool:
	if not has_piece() or is_finished():
		return false
	stand_step += 1
	if is_finished():
		finished.emit(stand_piece)
		return true
	return false


## Takes the finished piece off the stand ("kept" or "sold"). Returns the piece.
func take_off(choice: String) -> String:
	if not is_finished() or not choice in [CHOICE_KEPT, CHOICE_SOLD]:
		return ""
	var piece: String = stand_piece
	done[piece] = choice
	stand_piece = ""
	stand_step = 0
	return piece


func get_save_state() -> Dictionary:
	return {"done": done.duplicate(), "piece": stand_piece, "step": stand_step, "misses": misses.duplicate()}


func apply_save_state(state: Dictionary) -> void:
	done = {}
	var saved_done: Variant = state.get("done", {})
	if typeof(saved_done) == TYPE_DICTIONARY:
		for piece: Variant in saved_done:
			if PIECES.has(str(piece)) and str(saved_done[piece]) in [CHOICE_KEPT, CHOICE_SOLD]:
				done[str(piece)] = str(saved_done[piece])
	stand_piece = str(state.get("piece", ""))
	if not PIECES.has(stand_piece) or done.has(stand_piece):
		stand_piece = ""
	stand_step = clampi(int(state.get("step", 0)), 0, steps_of(stand_piece).size()) if has_piece() else 0
	misses = {}
	var saved: Variant = state.get("misses", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for source: Variant in saved:
			if CHANCES.has(str(source)):
				misses[str(source)] = maxi(0, int(saved[source]))
