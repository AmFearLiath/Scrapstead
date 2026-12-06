class_name MachineFx
extends Node
## Working machines show it (docs/yard-life.md, Phase 6 T4): the shredder
## throws sparks at its hopper, the car press sparks and dusts, the presses let
## off steam from their hydraulics, the cable stripper sheds flecks of
## insulation and the sorter rattles a little dust. Pure presentation: it only
## reads get_status() and the port positions of the placed machines.

## Seconds between two effects of a working machine: [min, max].
const EVERY: Dictionary = {
	"shredder": [0.45, 1.0],
	"car_press": [0.5, 1.1],
	"scrap_press": [1.6, 2.8],
	"cable_stripper": [1.2, 2.2],
	"sorting_machine": [1.8, 3.2],
}

## WorldFx of the scene (dust, sparks, steam, flecks).
var fx: Node3D
## The yard's placed objects: machines are looked up once a second.
var placed: PlacedObjects
## {"node", "kind", "wait", "top"} per machine.
var _machines: Array[Dictionary] = []
var _scan: float = 0.0
var _bursts: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


## Effect kind of a machine node ("" for anything else).
static func kind_of(node: Node) -> String:
	if node is ShredderMachine:
		return "shredder"
	if node is CarPress:
		return "car_press"
	if node is ScrapPress:
		return "scrap_press"
	if node is CableStripper:
		return "cable_stripper"
	if node is SortingMachine:
		return "sorting_machine"
	return ""


## Follows a machine; the placed ones are found on their own.
func track(node: Node3D, kind: String) -> void:
	if not EVERY.has(kind):
		return
	for machine: Dictionary in _machines:
		if is_instance_valid(machine["node"]) and machine["node"] == node:
			return
	_machines.append({"node": node, "kind": kind, "wait": _rng.randf_range(0.2, 0.8), "top": _top_of(node)})


func get_tracked() -> int:
	return _machines.size()


## Effects shown so far (tests).
func get_bursts() -> int:
	return _bursts


func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_refresh()
	for index: int in range(_machines.size() - 1, -1, -1):
		var machine: Dictionary = _machines[index]
		var value: Variant = machine["node"]
		if not is_instance_valid(value) or not (value as Node3D).is_inside_tree():
			_machines.remove_at(index)
			continue
		var node: Node3D = value as Node3D
		if not node.has_method("get_status") or str(node.call("get_status")) != "working":
			continue
		machine["wait"] = float(machine["wait"]) - delta
		if float(machine["wait"]) > 0.0:
			continue
		var every: Array = EVERY[machine["kind"]]
		machine["wait"] = _rng.randf_range(float(every[0]), float(every[1]))
		_pulse(node, str(machine["kind"]), float(machine["top"]))


func _refresh() -> void:
	if placed == null:
		return
	for entry: Dictionary in placed.get_entries():
		var node: Node3D = entry["node"] as Node3D
		if node == null:
			continue
		var kind: String = kind_of(node)
		if not kind.is_empty():
			track(node, kind)


## One effect of a working machine.
func _pulse(node: Node3D, kind: String, top: float) -> void:
	if fx == null:
		return
	_bursts += 1
	var hopper: Vector3 = node.call("get_port_position", "in") if node.has_method("get_port_position") \
		else node.global_position + Vector3(0, 1, 0)
	var ground := Vector3(node.global_position.x, 0.0, node.global_position.z)
	match kind:
		"shredder":
			fx.call("sparks", hopper + Vector3(0, 0.12, 0), _rng.randi_range(5, 9))
			if _rng.randf() < 0.3:
				fx.call("dust", hopper, 3, 0.1)
		"car_press":
			fx.call("sparks", ground + Vector3(_rng.randf_range(-0.6, 0.6), 0.9, _rng.randf_range(-0.6, 0.6)),
				_rng.randi_range(6, 10))
			if _rng.randf() < 0.4:
				fx.call("dust", ground, 6, 0.2)
		"scrap_press":
			fx.call("steam", Vector3(ground.x, top + 0.05, ground.z), 3)
		"cable_stripper":
			var out: Vector3 = node.call("get_port_position", "out") if node.has_method("get_port_position") else hopper
			fx.call("flecks", out + Vector3(0, 0.25, 0), _rng.randi_range(4, 7))
		"sorting_machine":
			fx.call("dust", hopper, 3, 0.08)


## Height of the top of a machine's visuals (for steam), measured once.
static func _top_of(node: Node3D) -> float:
	var top: float = node.global_position.y + 1.0
	var found: bool = false
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var visual: MeshInstance3D = child as MeshInstance3D
		if not visual.visible:
			continue
		var box: AABB = visual.global_transform * visual.get_aabb()
		top = box.end.y if not found else maxf(top, box.end.y)
		found = true
	return clampf(top, node.global_position.y + 0.4, node.global_position.y + 4.0)
