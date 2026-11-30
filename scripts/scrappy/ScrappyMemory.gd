class_name ScrappyMemory
extends Node
## Scrappy's memory (docs/scrappy-memory.md, scrappy-companion.md 8, 12, 13):
## event based, persistent, protected by importance. No language model - rules,
## counters and prepared lines.
##
## Layers:
##   short     everyday things (a sale, a full basket); forgotten after a while
##             unless they keep happening - then they become a habit (long)
##   long      firsts and milestones (first bale, Juri hired, level 2)
##   personal  his own things (bottle caps, the tower falling, new parts)
##   core      Walt and waking up; never forgotten
##
## Topics (data/scrappy/scrappy_topics.tres) are what he may want to tell the
## player: recalls of shared moments, running gags with real counts, the rest
## of a Walt story. `next_topic()` picks one whose memories are ripe.

signal remembered(memory_id: String, count: int)

const LAYERS: PackedStringArray = ["short", "long", "personal", "core"]
## Short-term entries fade after this many play seconds without repetition ...
const SHORT_SECONDS := 900.0
## ... unless they happened this often: then they stay (a habit, a running gag).
const HABIT_COUNT := 3
const SHORT_MAX := 20
const LONG_MAX := 60
## Ignoring him makes him more reserved (factor on the time between contacts).
const RESERVE_STEP := 0.5
const RESERVE_MAX := 3.0

@export var topics: ScrappyTopics

## Play seconds while Scrappy is awake (his own sense of time).
var clock: float = 0.0
## id -> {"layer", "count", "first", "last"}
var entries: Dictionary = {}
## topic id -> times told; topic id -> clock when it may come up again.
var told: Dictionary = {}
var _cooldowns: Dictionary = {}
## 1.0 = normal; grows when the player ignores him, shrinks when he listens.
var reserve: float = 1.0


func tick(delta: float) -> void:
	clock += delta


## Something happened. Repeats count up; a short-term entry that keeps
## happening moves to the long-term memory. Returns the new count.
func remember(memory_id: String, layer: String = "short") -> int:
	if memory_id.is_empty():
		return 0
	if not LAYERS.has(layer):
		layer = "short"
	var entry: Dictionary = entries.get(memory_id, {"layer": layer, "count": 0, "first": clock, "last": clock})
	entry["count"] = int(entry["count"]) + 1
	entry["last"] = clock
	# The more important layer wins (a habit never falls back to short).
	if LAYERS.find(layer) > LAYERS.find(str(entry["layer"])):
		entry["layer"] = layer
	if entry["layer"] == "short" and int(entry["count"]) >= HABIT_COUNT:
		entry["layer"] = "long"
	entries[memory_id] = entry
	_tidy()
	remembered.emit(memory_id, int(entry["count"]))
	return int(entry["count"])


func knows(memory_id: String) -> bool:
	return entries.has(memory_id)


func get_count(memory_id: String) -> int:
	return int(entries.get(memory_id, {}).get("count", 0))


## Play seconds since it first happened (-1 = never).
func get_age(memory_id: String) -> float:
	if not entries.has(memory_id):
		return -1.0
	return clock - float(entries[memory_id]["first"])


func get_layer(memory_id: String) -> String:
	return str(entries.get(memory_id, {}).get("layer", ""))


## Forgets faded short-term entries and keeps the layers within their limits.
## Core and personal memories are never removed.
func _tidy() -> void:
	var short_ids: Array = []
	var long_ids: Array = []
	for memory_id: String in entries.keys():
		var entry: Dictionary = entries[memory_id]
		match str(entry["layer"]):
			"short":
				if clock - float(entry["last"]) > SHORT_SECONDS:
					entries.erase(memory_id)
				else:
					short_ids.append(memory_id)
			"long":
				long_ids.append(memory_id)
	_trim(short_ids, SHORT_MAX)
	_trim(long_ids, LONG_MAX)


## Drops the least repeated, oldest entries beyond `limit`.
func _trim(ids: Array, limit: int) -> void:
	if ids.size() <= limit:
		return
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ea: Dictionary = entries[a]
		var eb: Dictionary = entries[b]
		if int(ea["count"]) != int(eb["count"]):
			return int(ea["count"]) < int(eb["count"])
		return float(ea["last"]) < float(eb["last"]))
	for index: int in ids.size() - limit:
		entries.erase(ids[index])


# --- Topics ------------------------------------------------------------------------

## The topic he would bring up now ({} = none). Ripe = its memory exists, is
## old enough and happened often enough; not yet told (once) or off cooldown.
func next_topic() -> Dictionary:
	if topics == null:
		return {}
	for topic: Dictionary in topics.topics:
		if is_ripe(topic):
			return topic
	return {}


func is_ripe(topic: Dictionary) -> bool:
	var topic_id: String = str(topic.get("id", ""))
	if bool(topic.get("once", true)) and int(told.get(topic_id, 0)) > 0:
		return false
	if clock < float(_cooldowns.get(topic_id, -1.0)):
		return false
	for requirement: String in topic.get("requires", []):
		if not knows(requirement):
			return false
	var main: String = str(topic.get("memory", ""))
	if not main.is_empty():
		if not knows(main):
			return false
		if get_count(main) < int(topic.get("min_count", 1)):
			return false
		if get_age(main) < float(topic.get("min_age", 0.0)):
			return false
	return true


## The player listened: the topic counts as told; he gets a bit bolder.
func mark_told(topic: Dictionary) -> void:
	var topic_id: String = str(topic.get("id", ""))
	told[topic_id] = int(told.get(topic_id, 0)) + 1
	_cooldowns[topic_id] = clock + float(topic.get("cooldown", 1800.0))
	reserve = maxf(1.0, reserve - RESERVE_STEP * 0.5)


## The player did not react: no penalty, the topic comes back later and he
## waits longer before trying again.
func mark_ignored(topic: Dictionary) -> void:
	var topic_id: String = str(topic.get("id", ""))
	_cooldowns[topic_id] = clock + 600.0
	reserve = minf(RESERVE_MAX, reserve + RESERVE_STEP)


## Line keys of a topic, with {count} filled in from its memory.
func topic_lines(topic: Dictionary) -> Array:
	var result: Array = []
	var count: int = get_count(str(topic.get("memory", "")))
	for index: int in int(topic.get("lines", 1)):
		result.append({"key": "scrappy.topic.%s.%d" % [topic.get("id", ""), index + 1], "args": {"count": count}})
	return result


# --- Journal (inspect) --------------------------------------------------------------

## What he remembers, for the inspect sheet: core first, then milestones and
## his own things, each as a localization key with arguments.
func get_journal() -> Array:
	var lines: Array = []
	for layer: String in ["core", "long", "personal"]:
		var ids: Array = []
		for memory_id: String in entries:
			if str(entries[memory_id]["layer"]) == layer \
					and TranslationServer.translate("scrappy.journal." + memory_id) != "scrappy.journal." + memory_id:
				ids.append(memory_id)
		ids.sort_custom(func(a: String, b: String) -> bool:
			return float(entries[a]["first"]) < float(entries[b]["first"]))
		for memory_id: String in ids:
			lines.append({"key": "scrappy.journal." + memory_id, "args": {"count": get_count(memory_id)}})
	return lines


# --- Save --------------------------------------------------------------------------

func get_save_state() -> Dictionary:
	var saved: Dictionary = {}
	for memory_id: String in entries:
		var entry: Dictionary = entries[memory_id]
		saved[memory_id] = {"layer": entry["layer"], "count": entry["count"],
			"first": snappedf(float(entry["first"]), 0.1), "last": snappedf(float(entry["last"]), 0.1)}
	return {"clock": snappedf(clock, 0.1), "entries": saved, "told": told.duplicate(),
		"cooldowns": _cooldowns.duplicate(), "reserve": snappedf(reserve, 0.01)}


func apply_save_state(state: Dictionary) -> void:
	clock = maxf(float(state.get("clock", 0.0)), 0.0)
	entries = {}
	var saved: Variant = state.get("entries", {})
	if typeof(saved) == TYPE_DICTIONARY:
		for memory_id: Variant in saved:
			var entry: Variant = saved[memory_id]
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var layer: String = str(entry.get("layer", "short"))
			entries[str(memory_id)] = {"layer": layer if LAYERS.has(layer) else "short",
				"count": maxi(int(entry.get("count", 1)), 1), "first": float(entry.get("first", 0.0)),
				"last": float(entry.get("last", 0.0))}
	told = {}
	var saved_told: Variant = state.get("told", {})
	if typeof(saved_told) == TYPE_DICTIONARY:
		for topic_id: Variant in saved_told:
			told[str(topic_id)] = int(saved_told[topic_id])
	_cooldowns = {}
	var saved_cooldowns: Variant = state.get("cooldowns", {})
	if typeof(saved_cooldowns) == TYPE_DICTIONARY:
		for topic_id: Variant in saved_cooldowns:
			_cooldowns[str(topic_id)] = float(saved_cooldowns[topic_id])
	reserve = clampf(float(state.get("reserve", 1.0)), 1.0, RESERVE_MAX)
