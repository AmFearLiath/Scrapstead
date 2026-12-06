class_name PaintJob
extends RefCounted
## The paint tool in build mode (docs/yard-decoration.md, Phase 6 T5): the
## containers get a new coat. Their models carry one baked texture, so a
## shader (assets/shaders/paint_swap.gdshader) swaps the hue of the walls and
## keeps rust, dirt and edges. Coat 0 is the colour they came in.

const SHADER := "res://assets/shaders/paint_swap.gdshader"
## Placeable id -> original wall colour (tools/blender palette, props_buildings.py).
const PAINTABLE: Dictionary = {
	"office_container": Color("e0a93b"),
	"break_container": Color("3e8a86"),
}
## The coats in the order the tool goes through them (localization paint.coat.<key>).
const COAT_KEYS: PackedStringArray = ["original", "teal", "mustard", "red", "green", "plum", "cream", "steel"]
const COATS: Array[Color] = [Color(0, 0, 0, 0), Color("3e8a86"), Color("e0a93b"), Color("b8402f"),
	Color("5c8a4e"), Color("6a5170"), Color("efe2c4"), Color("5e7c8c")]


static func can_paint(placeable_id: String) -> bool:
	return PAINTABLE.has(placeable_id)


static func next_coat(coat: int, step: int = 1) -> int:
	return posmod(coat + step, COATS.size())


static func coat_name_key(coat: int) -> String:
	return "paint.coat." + COAT_KEYS[clampi(coat, 0, COAT_KEYS.size() - 1)]


## Gives `node` (a placed building) the coat; 0 takes the paint off again.
static func apply(node: Node3D, placeable_id: String, coat: int) -> void:
	if node == null or not can_paint(placeable_id):
		return
	var shader: Shader = load(SHADER) as Shader
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh == null or mesh_instance.get_meta("paint_skip", false):
			continue
		for surface: int in mesh_instance.mesh.get_surface_count():
			var original := mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if original == null or original.albedo_texture == null:
				continue
			if coat <= 0 or coat >= COATS.size():
				mesh_instance.set_surface_override_material(surface, null)
				continue
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("albedo_texture", original.albedo_texture)
			material.set_shader_parameter("source", PAINTABLE[placeable_id])
			material.set_shader_parameter("paint", COATS[coat])
			material.set_shader_parameter("tint", original.albedo_color)
			material.set_shader_parameter("roughness_value", original.roughness)
			material.set_shader_parameter("metallic_value", original.metallic)
			mesh_instance.set_surface_override_material(surface, material)


## The coat a building shows now (0 = original), read from its materials.
static func shown_coat(node: Node3D) -> int:
	if node == null:
		return 0
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		for surface: int in mesh_instance.get_surface_override_material_count():
			var material := mesh_instance.get_surface_override_material(surface) as ShaderMaterial
			if material != null and material.shader != null and material.shader.resource_path == SHADER:
				return COATS.find(material.get_shader_parameter("paint"))
	return 0
