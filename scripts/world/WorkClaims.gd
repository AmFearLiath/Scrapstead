class_name WorkClaims
extends RefCounted
## Who is working on what (docs/second-employee.md). Shared by all yard
## workers so two of them never fetch the same piece, search the same stash or
## grab the same tool. Keys: "item:<object_id>", "stash:<stash_id>",
## "tool:<tool_id>". A claim belongs to one worker until released; a claim of a
## worker that left (freed) no longer counts.

var _claims: Dictionary = {}
var _workers: Array[Node] = []


func register(worker: Node) -> void:
	if not _workers.has(worker):
		_workers.append(worker)


## Workers currently hired (the team size decides the work preferences).
func hired_count() -> int:
	var count: int = 0
	for worker: Node in _workers:
		if is_instance_valid(worker) and worker.has_method("is_hired") and worker.is_hired():
			count += 1
	return count


func holder(key: String) -> Node:
	var owner: Variant = _claims.get(key)
	if owner == null or not is_instance_valid(owner):
		_claims.erase(key)
		return null
	return owner


## Free for this worker: unclaimed or claimed by the worker itself.
func is_free(key: String, worker: Node) -> bool:
	var owner: Node = holder(key)
	return owner == null or owner == worker


func claim(key: String, worker: Node) -> bool:
	if not is_free(key, worker):
		return false
	_claims[key] = worker
	return true


func release(key: String, worker: Node) -> void:
	if holder(key) == worker:
		_claims.erase(key)


## Releases every claim of the worker, or only those starting with `prefix`.
func release_all(worker: Node, prefix: String = "") -> void:
	for key: String in _claims.keys():
		if _claims[key] == worker and key.begins_with(prefix):
			_claims.erase(key)
