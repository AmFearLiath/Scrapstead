class_name ScrappyTopics
extends Resource
## What Scrappy may want to tell the player (docs/scrappy-memory.md): recalls of
## shared moments, running gags, the rest of a Walt story, his own ideas.
## Lines are `scrappy.topic.<id>.<n>`; {count} is the count of the memory.
##
## Topic: {"id", "kind" ("recall", "gag", "walt", "idea", "moment"), "memory"
## (main memory id), "min_count", "min_age" (play seconds since it first
## happened), "requires" (further memory ids), "lines", "once", "cooldown"}.
## Order matters: the first ripe topic is told.

@export var topics: Array[Dictionary] = []


func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	var ids: Dictionary = {}
	for topic: Dictionary in topics:
		var topic_id: String = str(topic.get("id", ""))
		if topic_id.is_empty() or ids.has(topic_id):
			problems.append("topic id missing or twice: %s" % topic_id)
		ids[topic_id] = true
		if int(topic.get("lines", 0)) <= 0:
			problems.append("%s: no lines" % topic_id)
		if str(topic.get("memory", "")).is_empty() and (topic.get("requires", []) as Array).is_empty():
			problems.append("%s: no memory" % topic_id)
	return problems
