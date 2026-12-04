class_name NeighborStories
extends RefCounted
## The neighbours' stories (docs/neighbors.md, Etappe 2): each tells one in
## three chapters. A chapter is a visit with a request (an ordinary order
## without a deadline); the next visit after it is done they say thank you,
## and the chapter after that is ready from the following day. The end of a
## story changes the yard for good (a story flag) and gets a photo.

## id -> chapters; each {order, gift (optional item ids that arrive when told)}.
const CHAPTERS: Dictionary = {
	"krull": [
		{"order": "story_krull_1"},
		{"order": "story_krull_2"},
		{"order": "story_krull_3"},
	],
	"pohl": [
		{"order": "story_pohl_1"},
		{"order": "story_pohl_2", "gift": ["scrap_copper_pipe", "scrap_copper_pipe", "scrap_copper_pipe",
			"scrap_copper_pipe", "scrap_wire_coil", "scrap_wire_coil"]},
		{"order": "story_pohl_3"},
	],
	"lotte": [
		{"order": "story_lotte_1"},
		{"order": "story_lotte_2"},
		{"order": "story_lotte_3"},
	],
}
## A story starts once you know them (acquaintance level 1).
const START_LEVEL := 1
## Story flag set when someone's story is over ("neighbor_story_krull").
const FLAG_PREFIX := "neighbor_story_"

## id -> index of the current chapter (== chapter count: story over).
var chapter: Dictionary = {}
## id -> true while the current chapter's request is out.
var told: Dictionary = {}
## id -> first day the current chapter may be told.
var ready_day: Dictionary = {}
## id -> number (1-based) of the chapter they still have to thank you for, 0 none.
var thanks: Dictionary = {}


func _init() -> void:
	for id: String in CHAPTERS:
		chapter[id] = 0
		told[id] = false
		ready_day[id] = 0
		thanks[id] = 0


static func get_flag(id: String) -> String:
	return FLAG_PREFIX + id


static func chapter_count(id: String) -> int:
	return (CHAPTERS.get(id, []) as Array).size()


## The neighbour id whose story an order belongs to, "" if none.
static func owner_of(order_id: String) -> String:
	for id: String in CHAPTERS:
		for entry: Dictionary in CHAPTERS[id]:
			if str(entry["order"]) == order_id:
				return id
	return ""


func get_chapter(id: String) -> int:
	return int(chapter.get(id, 0))


func is_finished(id: String) -> bool:
	return CHAPTERS.has(id) and get_chapter(id) >= chapter_count(id)


## The current chapter's order id ("" when the story is over).
func current_order(id: String) -> String:
	if not CHAPTERS.has(id) or is_finished(id):
		return ""
	return str(CHAPTERS[id][get_chapter(id)]["order"])


## Whether they have a chapter to tell today (`level`: how well you know them).
func can_tell(id: String, day: int, level: int) -> bool:
	if not CHAPTERS.has(id) or is_finished(id) or bool(told.get(id, false)):
		return false
	if get_chapter(id) == 0 and level < START_LEVEL:
		return false
	return day >= int(ready_day.get(id, 0))


func is_told(id: String) -> bool:
	return bool(told.get(id, false))


## Whether a visit of theirs would move the story on (tell or thank).
func wants_visit(id: String, day: int, level: int) -> bool:
	return can_tell(id, day, level) or int(thanks.get(id, 0)) > 0


## The current chapter is told: returns it ({order, gift}).
func tell(id: String) -> Dictionary:
	if is_finished(id):
		return {}
	told[id] = true
	return CHAPTERS[id][get_chapter(id)]


## The order of a chapter is done. Returns {"id", "chapter" (1-based),
## "finished"} or {} when it was no story order.
func complete_order(order_id: String, day: int) -> Dictionary:
	var id: String = owner_of(order_id)
	if id.is_empty() or current_order(id) != order_id:
		return {}
	var number: int = get_chapter(id) + 1
	chapter[id] = number
	told[id] = false
	ready_day[id] = day + 1
	thanks[id] = number
	return {"id": id, "chapter": number, "finished": is_finished(id)}


## Their thanks for the chapter just done (once); 0 if nothing to thank for.
func take_thanks(id: String) -> int:
	var number: int = int(thanks.get(id, 0))
	thanks[id] = 0
	return number


## Orders that should be active (told, not done yet) - to repair a save.
func open_orders() -> PackedStringArray:
	var result: PackedStringArray = []
	for id: String in CHAPTERS:
		if is_told(id) and not is_finished(id):
			result.append(current_order(id))
	return result


func get_save_state() -> Dictionary:
	return {"chapter": chapter.duplicate(), "told": told.duplicate(), "ready_day": ready_day.duplicate(),
		"thanks": thanks.duplicate()}


func apply_save_state(state: Dictionary) -> void:
	_init()
	for id: String in CHAPTERS:
		var count: int = chapter_count(id)
		chapter[id] = clampi(int(_read(state, "chapter", id, 0)), 0, count)
		told[id] = bool(_read(state, "told", id, false)) and not is_finished(id)
		ready_day[id] = maxi(0, int(_read(state, "ready_day", id, 0)))
		thanks[id] = clampi(int(_read(state, "thanks", id, 0)), 0, get_chapter(id))


static func _read(state: Dictionary, key: String, id: String, fallback: Variant) -> Variant:
	var values: Variant = state.get(key, {})
	if typeof(values) != TYPE_DICTIONARY:
		return fallback
	return values.get(id, fallback)
