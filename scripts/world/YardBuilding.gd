class_name YardBuilding
extends Node3D
## Business buildings with a reach (docs/yard-buildings.md): where they stand
## matters, so the yard becomes a small layout puzzle.
##   BREAK_ROOM  Juri and Hanna work quicker within `radius` (coffee is close).
##   WORKSHOP    machines whose middle lies within `radius` run quicker.
##   OFFICE      one more order at a time, new offers sooner (no reach).
## The scene controller applies the effects whenever the yard changes.

enum Kind { BREAK_ROOM, WORKSHOP, OFFICE }

@export var kind: Kind = Kind.BREAK_ROOM
## Metres from the building's middle (0 = no reach, e.g. the office).
@export var radius: float = 8.0
## Time factor for work in reach (0.8 = a fifth less time).
@export var time_factor: float = 0.8
## OFFICE: extra active orders and the factor on the time between offers.
@export var extra_orders: int = 1
@export var offer_factor: float = 0.7

## Placed objects of the yard; set by the scene.
var placed: PlacedObjects


## Machines a workshop speeds up: everything that runs in cycles.
static func is_workshop_machine(node: Node) -> bool:
	return node is ScrapPress or node is SortingMachine or node is CableStripper or node is CarPress 		or node is ShredderMachine


## Machines whose middle lies within `reach` of `at` (also for the build preview).
static func machines_near(placed_objects: PlacedObjects, at: Vector3, reach: float) -> Array[Node3D]:
	var machines: Array[Node3D] = []
	if placed_objects == null:
		return machines
	for entry: Dictionary in placed_objects.get_entries():
		var node: Node3D = entry["node"]
		if not is_workshop_machine(node):
			continue
		var offset: Vector3 = node.global_position - at
		offset.y = 0.0
		if offset.length() <= reach:
			machines.append(node)
	return machines


func covers(point: Vector3) -> bool:
	var offset: Vector3 = point - global_position
	offset.y = 0.0
	return radius > 0.0 and offset.length() <= radius


func get_machines_in_reach() -> Array[Node3D]:
	if kind != Kind.WORKSHOP:
		var none: Array[Node3D] = []
		return none
	return machines_near(placed, global_position, radius)


## One line for the prompt and the build preview.
static func effect_line(building_kind: Kind, machines: Array[Node3D], reach: float, factor: float) -> String:
	var percent: int = roundi((1.0 / factor - 1.0) * 100.0)
	match building_kind:
		Kind.WORKSHOP:
			if machines.is_empty():
				return TranslationServer.translate("ui.building.workshop_none").format(
					{"m": NumberFormat.decimal(reach, 0)})
			var names: PackedStringArray = []
			for machine: Node3D in machines:
				var name_key: String = machine_name_key(machine)
				var label: String = TranslationServer.translate(name_key)
				if not names.has(label):
					names.append(label)
			return TranslationServer.translate("ui.building.workshop_speeds").format(
				{"machines": ", ".join(names), "percent": percent})
		Kind.BREAK_ROOM:
			return TranslationServer.translate("ui.building.break_effect").format(
				{"m": NumberFormat.decimal(reach, 0), "percent": percent})
	return TranslationServer.translate("ui.building.office_effect")


func get_effect_line() -> String:
	return effect_line(kind, get_machines_in_reach(), radius, time_factor)


static func machine_name_key(machine: Node3D) -> String:
	if machine is ScrapPress:
		return (machine as ScrapPress).profile.name_key
	if machine is SortingMachine:
		return (machine as SortingMachine).profile.name_key
	if machine is CableStripper:
		return (machine as CableStripper).profile.name_key
	if machine is CarPress:
		return "machine.car_press.name"
	if machine is ShredderMachine:
		return (machine as ShredderMachine).profile.name_key
	return ""
