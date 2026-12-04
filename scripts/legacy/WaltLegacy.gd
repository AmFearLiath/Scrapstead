class_name WaltLegacy
extends RefCounted
## Walt's legacy (docs/walts-legacy.md): the ruin of the Everything-O-Matic
## 3000, the papers Walt left behind and the repair in five stages.
##
## Stages (each: pieces to build in, credits, papers read, Scrappy present):
##   0 tarp     pull the tarpaulin off - the warning sign is the first paper
##   1 frame    straighten the frame
##   2 drive    motor and belt
##   3 sensors  Walt's sensor eyes - only Scrappy knows which parts
##   4 safety   a proper guard and an emergency stop within reach
## Papers 2-5 turn up in stashes, wrecks, where Scrappy digs - or Scrappy
## remembers where Walt put them. The last page comes when it runs again.

## "discovered", "stage_done" {stage, id}, "paper" {doc}, "repaired".
signal legacy_event(event: String, data: Dictionary)

const FLAG_RUNNING := "walt_machine_running"
const DOCS: PackedStringArray = ["warning", "log", "note", "parts", "report", "last"]
const STAGES: Array[Dictionary] = [
	{"id": "tarp", "items": {}, "credits": 0, "docs": 0, "scrappy": false},
	{"id": "frame", "items": {"mat_shredded_steel": 6, "bale_steel": 2}, "credits": 250, "docs": 2, "scrappy": false},
	{"id": "drive", "items": {"car_battery": 2, "mat_copper_wire": 6}, "credits": 450, "docs": 3, "scrappy": false},
	{"id": "sensors", "items": {"mat_electronic_parts": 4, "device_broken_radio": 2}, "credits": 700, "docs": 4,
		"scrappy": true},
	{"id": "safety", "items": {"mat_bright_copper": 4, "bale_aluminium": 1}, "credits": 1000, "docs": 5,
		"scrappy": true},
]
## Seconds until Scrappy remembers where the next paper is (when none turned up).
const PAPER_FALLBACK := 360.0
## Chances that the next paper turns up there.
const PAPER_CHANCE: Dictionary = {"stash": 0.4, "wreck": 0.15, "dig": 1.0}
const DISCOVER_REACH := 7.0
const SCRAPPY_REACH := 5.0

var discovered: bool = false
## Stages finished (0..STAGES.size()).
var stage: int = 0
## Item ID -> pieces built in for the current stage.
var delivered: Dictionary = {}
## Papers read, in order (DOCS).
var docs: PackedStringArray = []
var paper_timer: float = PAPER_FALLBACK


func is_running() -> bool:
	return stage >= STAGES.size()


func get_stage() -> Dictionary:
	return STAGES[stage] if not is_running() else {}


func get_stage_id() -> String:
	return str(get_stage().get("id", ""))


## Pieces still missing for the current stage: item ID -> count.
func missing_items() -> Dictionary:
	var missing: Dictionary = {}
	var needs: Dictionary = get_stage().get("items", {})
	for item_id: String in needs:
		var left: int = int(needs[item_id]) - int(delivered.get(item_id, 0))
		if left > 0:
			missing[item_id] = left
	return missing


func wants_item(item_id: String) -> bool:
	return int(missing_items().get(item_id, 0)) > 0


## Builds one piece in; false when it is not needed.
func deliver(item_id: String) -> bool:
	if not wants_item(item_id):
		return false
	delivered[item_id] = int(delivered.get(item_id, 0)) + 1
	return true


func docs_needed() -> int:
	return int(get_stage().get("docs", 0))


func needs_scrappy() -> bool:
	return bool(get_stage().get("scrappy", false))


## What still stands between the player and the next stage:
## "" (ready), "items", "docs", "scrappy" or "credits".
func blocker(credits: int, scrappy_near: bool) -> String:
	if is_running():
		return "running"
	if not missing_items().is_empty():
		return "items"
	if docs.size() < docs_needed():
		return "docs"
	if needs_scrappy() and not scrappy_near:
		return "scrappy"
	if credits < int(get_stage().get("credits", 0)):
		return "credits"
	return ""


## Finishes the current stage (the scene checked blocker() and took the money).
func finish_stage() -> void:
	if is_running():
		return
	var id: String = get_stage_id()
	stage += 1
	delivered = {}
	paper_timer = PAPER_FALLBACK
	legacy_event.emit("stage_done", {"stage": stage, "id": id})
	if id == "tarp":
		add_doc()
	if is_running():
		add_doc()
		legacy_event.emit("repaired", {})


func discover() -> void:
	if discovered:
		return
	discovered = true
	paper_timer = PAPER_FALLBACK
	legacy_event.emit("discovered", {})


# --- Papers ------------------------------------------------------------------------

## The next paper still to be found in the yard ("" = none right now). The
## warning sign and the last page are not lying around.
func next_paper() -> String:
	if not discovered or stage < 1 or docs.size() < 1 or docs.size() >= DOCS.size() - 1:
		return ""
	return DOCS[docs.size()]


func wants_paper() -> bool:
	return not next_paper().is_empty()


## Does a paper turn up from this source? (roll in 0..1)
func paper_from(source: String, roll: float) -> bool:
	return wants_paper() and roll < float(PAPER_CHANCE.get(source, 0.0))


## Counts down while a paper is wanted; true when Scrappy should remember one.
func tick(delta: float) -> bool:
	if not wants_paper():
		return false
	paper_timer -= delta
	if paper_timer <= 0.0:
		paper_timer = PAPER_FALLBACK
		return true
	return false


## The next paper was read; returns its ID ("" when all are known).
func add_doc() -> String:
	if docs.size() >= DOCS.size():
		return ""
	var doc: String = DOCS[docs.size()]
	docs.append(doc)
	paper_timer = PAPER_FALLBACK
	legacy_event.emit("paper", {"doc": doc})
	return doc


# --- Notes and save ------------------------------------------------------------------

## Localized line for the pinned note ("" = nothing to say).
func get_note_line(credits: int, scrappy_near: bool) -> String:
	if not discovered or is_running():
		return ""
	var stage_name: String = TranslationServer.translate("legacy.stage." + get_stage_id())
	match blocker(credits, scrappy_near):
		"items":
			var parts: PackedStringArray = []
			var missing: Dictionary = missing_items()
			for item_id: String in missing:
				parts.append("%d× %s" % [int(missing[item_id]), TranslationServer.translate("item.%s.name" % item_id)])
			return TranslationServer.translate("legacy.note.items").format({"stage": stage_name, "parts": ", ".join(parts)})
		"docs":
			return TranslationServer.translate("legacy.note.docs").format({"found": docs.size(), "needed": docs_needed()})
		"scrappy":
			return TranslationServer.translate("legacy.note.scrappy")
		"credits":
			return TranslationServer.translate("legacy.note.credits").format({"stage": stage_name,
				"credits": int(get_stage().get("credits", 0))})
	return TranslationServer.translate("legacy.note.ready").format({"stage": stage_name})


func get_save_state() -> Dictionary:
	return {"discovered": discovered, "stage": stage, "delivered": delivered.duplicate(), "docs": Array(docs),
		"paper_timer": snappedf(paper_timer, 0.1)}


func apply_save_state(state: Dictionary) -> void:
	discovered = bool(state.get("discovered", false))
	stage = clampi(int(state.get("stage", 0)), 0, STAGES.size())
	delivered = {}
	var saved: Variant = state.get("delivered", {})
	if typeof(saved) == TYPE_DICTIONARY and not is_running():
		var needs: Dictionary = get_stage()["items"]
		for item_id: Variant in saved:
			if needs.has(str(item_id)):
				delivered[str(item_id)] = clampi(int(saved[item_id]), 0, int(needs[str(item_id)]))
	docs = PackedStringArray()
	var saved_docs: Variant = state.get("docs", [])
	if typeof(saved_docs) == TYPE_ARRAY:
		for index: int in mini(saved_docs.size(), DOCS.size()):
			docs.append(DOCS[index])
	paper_timer = clampf(float(state.get("paper_timer", PAPER_FALLBACK)), 0.0, PAPER_FALLBACK)
