class_name OrderDefinition
extends Resource
## Recurring or one-off neighbor order (F1, docs/quest-mission-event-system.md
## sections 3.3, 6, 7 and 8): "Deliver 3 copper bales by day X", "Bring 5 wood
## offcuts".
##
## Each target entry in `targets` is a Dictionary:
##   {"item": String (ItemDefinition ID), "count": int (> 0)}
##
## Unlock conditions in `unlock_conditions` use the same syntax as TaskList:
##   "flag:<story_flag>", "owns:<upgrade_id>", "placed:<placeable_id>"

@export var id: String = ""
@export var client_key: String = ""
@export var title_key: String = ""
@export var description_key: String = ""
@export var targets: Array[Dictionary] = []
@export_range(1, 10000) var reward_credits: int = 10
## Play minutes until the order expires; 0.0 means no deadline.
@export_range(0.0, 1440.0) var time_limit_minutes: float = 0.0
@export var repeatable: bool = true
## Play minutes before a repeatable order can be offered again after completion or expiry.
@export_range(0.0, 1440.0) var cooldown_minutes: float = 2.0
@export var unlock_conditions: PackedStringArray = []
## Big order from the industrial estate (docs/freight-truck.md): only the
## company truck delivers it, never the counter.
@export var freight: bool = false


## Whether all unlock conditions hold for the current game state.
func is_unlocked(story: StoryState, upgrades: UpgradeProgress, placed: PlacedObjects = null) -> bool:
	for condition: String in unlock_conditions:
		if condition.begins_with("flag:"):
			if story == null or not story.has_flag(condition.trim_prefix("flag:")):
				return false
		elif condition.begins_with("owns:"):
			if upgrades == null or not upgrades.is_owned(condition.trim_prefix("owns:")):
				return false
		elif condition.begins_with("placed:"):
			if placed == null or placed.count_placed(condition.trim_prefix("placed:")) <= 0:
				return false
		elif not condition.is_empty():
			return false
	return true


## Returns a normalized item_id -> required_count map.
func get_target_counts() -> Dictionary:
	var counts: Dictionary = {}
	for entry: Dictionary in targets:
		var item_id: String = str(entry.get("item", ""))
		var count: int = int(entry.get("count", 0))
		if not item_id.is_empty() and count > 0:
			counts[item_id] = int(counts.get(item_id, 0)) + count
	return counts


## Problems with this order definition (empty = valid).
func validate(catalog: ItemCatalog) -> PackedStringArray:
	var problems: PackedStringArray = []
	if id.is_empty():
		problems.append("order without id")
	if client_key.is_empty():
		problems.append("%s: missing client_key" % id)
	if title_key.is_empty():
		problems.append("%s: missing title_key" % id)
	if reward_credits <= 0:
		problems.append("%s: reward_credits must be > 0" % id)
	if time_limit_minutes < 0.0:
		problems.append("%s: time_limit_minutes must be >= 0" % id)
	if cooldown_minutes < 0.0:
		problems.append("%s: cooldown_minutes must be >= 0" % id)
	if targets.is_empty():
		problems.append("%s: targets must not be empty" % id)
	for entry: Dictionary in targets:
		var item_id: String = str(entry.get("item", ""))
		var count: int = int(entry.get("count", 0))
		if item_id.is_empty() or count <= 0:
			problems.append("%s: invalid target entry %s" % [id, str(entry)])
		elif catalog != null and catalog.get_definition(item_id) == null:
			problems.append("%s: unknown target item '%s'" % [id, item_id])
	for condition: String in unlock_conditions:
		if not (condition.begins_with("flag:") or condition.begins_with("owns:") or condition.begins_with("placed:")):
			problems.append("%s: unknown unlock condition '%s'" % [id, condition])
	return problems
