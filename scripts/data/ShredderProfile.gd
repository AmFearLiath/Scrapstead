class_name ShredderProfile
extends Resource
## The shredder (docs/shredder.md): what goes in and what comes out.
## `recipes`: [{"input": item id, "outputs": PackedStringArray}] - one input
## becomes all its outputs at once (they must fit on the tray first).

@export var id: String = "shredder"
@export var name_key: String = ""
@export var description_key: String = ""
@export var recipes: Array[Dictionary] = []
@export_range(1.0, 60.0) var cycle_seconds: float = 8.0
@export_range(1, 20) var hopper_capacity: int = 4
@export_range(1, 30) var tray_capacity: int = 14


func accepts(item_id: String) -> bool:
	return not outputs_for(item_id).is_empty()


func outputs_for(item_id: String) -> PackedStringArray:
	for recipe: Dictionary in recipes:
		if str(recipe.get("input", "")) == item_id:
			return recipe.get("outputs", PackedStringArray())
	return PackedStringArray()


func get_output_ids() -> PackedStringArray:
	var ids: PackedStringArray = []
	for recipe: Dictionary in recipes:
		for item_id: String in recipe.get("outputs", PackedStringArray()):
			if not ids.has(item_id):
				ids.append(item_id)
	return ids


func validate(catalog: ItemCatalog) -> PackedStringArray:
	var problems: PackedStringArray = []
	if recipes.is_empty():
		problems.append("shredder: no recipes")
	for recipe: Dictionary in recipes:
		var input: String = str(recipe.get("input", ""))
		if catalog != null and catalog.get_definition(input) == null:
			problems.append("shredder: unknown input %s" % input)
		var outputs: PackedStringArray = recipe.get("outputs", PackedStringArray())
		if outputs.is_empty() or outputs.size() > tray_capacity:
			problems.append("shredder: %s has a bad output count" % input)
		for item_id: String in outputs:
			if catalog != null and catalog.get_definition(item_id) == null:
				problems.append("shredder: unknown output %s" % item_id)
	return problems
