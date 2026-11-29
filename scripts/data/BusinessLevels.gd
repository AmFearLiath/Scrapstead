class_name BusinessLevels
extends Resource
## The business levels (docs/business-levels.md): from Walt's scrapyard to a
## recycling business. Level 0 is the start; every further entry says what it
## takes to get there and what it brings.
##
## Entry: {"name": String key, "fee": int, "goals": [{"condition": String,
##         "title": String key}], "unlocks": [String key]}
## Conditions: "flag:<story flag>", "owns:<ware>", "placed:<placeable>",
##             "hired:<employee id>", "earned:<Cr>", "bales:<n>", "orders:<n>",
##             "intake:<n>" (loads bought), "searches:<n>" (stashes searched),
##             "dismantled:<n>" (devices taken apart).

const COUNTERS: PackedStringArray = ["earned", "bales", "orders", "intake", "searches", "dismantled"]
const STATES: PackedStringArray = ["flag", "owns", "placed", "hired"]

@export var levels: Array[Dictionary] = []


func get_level(index: int) -> Dictionary:
	return levels[index] if index >= 0 and index < levels.size() else {}


func get_max_level() -> int:
	return levels.size() - 1


func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	if levels.is_empty():
		problems.append("no levels")
	for index: int in levels.size():
		var level: Dictionary = levels[index]
		if str(level.get("name", "")).is_empty():
			problems.append("level %d: no name" % index)
		if index == 0:
			continue
		if int(level.get("fee", -1)) < 0:
			problems.append("level %d: no fee" % index)
		var goals: Array = level.get("goals", [])
		if goals.is_empty():
			problems.append("level %d: no goals" % index)
		for goal: Variant in goals:
			var condition: String = str((goal as Dictionary).get("condition", "")) if goal is Dictionary else ""
			var kind: String = condition.get_slice(":", 0)
			if not (kind in COUNTERS or kind in STATES) or condition.get_slice(":", 1).is_empty():
				problems.append("level %d: unknown condition '%s'" % [index, condition])
			elif kind in COUNTERS and not condition.get_slice(":", 1).is_valid_int():
				problems.append("level %d: counter needs a number '%s'" % [index, condition])
			if goal is Dictionary and str(goal.get("title", "")).is_empty():
				problems.append("level %d: goal without title" % index)
	return problems
