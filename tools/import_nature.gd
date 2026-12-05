extends SceneTree
## Imports the Stylized Nature MegaKit (Quaternius, CC0 - docs/asset-credits.md)
## as lean game assets (docs/graphics.md): every model becomes one mesh
## resource (node transforms baked in, surfaces merged per texture) under
## assets/nature/meshes/, the kit's 15 shared textures are copied once (scaled
## down) to assets/nature/textures/, and all surfaces use the materials in
## assets/nature/materials/ (wind shader assets/shaders/foliage.gdshader for
## everything that grows, plain materials for rocks).
##
## Needs the unpacked kit in _downloads/Assets/Stylized Nature MegaKit/
## (never committed). Run from the project folder, twice with an import in
## between (the first run only copies the textures):
##   Godot --headless --path . -s res://tools/import_nature.gd
##   Godot --headless --path . --import
##   Godot --headless --path . -s res://tools/import_nature.gd
##   Godot --headless --path . --import

const KIT := "res://_downloads/Assets/Stylized Nature MegaKit/"
const OUT := "res://assets/nature/"
const FOLIAGE_SHADER := "res://assets/shaders/foliage.gdshader"

## Texture file suffix in the kit -> [our texture name, size in pixels].
const TEXTURES := {
	"_Flowers.png": ["flowers", 512],
	"_Leaves_NormalTree_C.png": ["leaves_tree", 512],
	"_Leaves_TwistedTree_C.png": ["leaves_twisted", 512],
	"_Leaves.png": ["leaves_plants", 512],
	"_Grass.png": ["grass_strips", 128],
	"_Leaf_Pine_C.png": ["leaves_pine", 512],
	"_Bark_NormalTree.png": ["bark_tree", 512],
	"_Bark_NormalTree_Normal.png": ["bark_tree_normal", 512],
	"_Bark_TwistedTree.png": ["bark_twisted", 512],
	"_Bark_TwistedTree_Normal.png": ["bark_twisted_normal", 512],
	"_Bark_DeadTree.png": ["bark_dead", 512],
	"_Bark_DeadTree_Normal.png": ["bark_dead_normal", 512],
	"_Rocks_Diffuse.png": ["rocks", 512],
	"_PathRocks_Diffuse.png": ["path_rocks", 512],
	"_Mushrooms.png": ["mushrooms", 256],
}

## Our model name -> kit file.
const MODELS := {
	"tree_a": "Tree.glb", "tree_b": "Tree-QVOop92WmG.glb", "tree_c": "Tree-aVOxaHRPWe.glb",
	"tree_d": "Tree-qZtx0AHhcy.glb", "tree_e": "Tree-t9KbsfYdXz.glb",
	"twisted_a": "Twisted Tree.glb", "twisted_b": "Twisted Tree-7PDBpElkQr.glb",
	"twisted_c": "Twisted Tree-8oraKn9m0x.glb", "twisted_d": "Twisted Tree-9aWlx82xUf.glb",
	"twisted_e": "Twisted Tree-GVTsMmuzv7.glb",
	"pine_a": "Pine.glb", "pine_b": "Pine-699sFuLCN2.glb", "pine_c": "Pine-79gmlLnweB.glb",
	"pine_d": "Pine-Zt62gceKXZ.glb", "pine_e": "Pine-rfnxJv0Rqa.glb",
	"dead_a": "Dead Tree.glb", "dead_b": "Dead Tree-CD4edbPSGm.glb", "dead_c": "Dead Tree-Mcd2zYqyww.glb",
	"bush": "Bush.glb", "bush_flowers": "Bush with Flowers.glb",
	"fern": "Fern.glb", "clover_a": "Clover.glb", "clover_b": "Clover-u5SOgBFiut.glb",
	"flowers_a": "Flower Group.glb", "flowers_b": "Flower Group-LqTljN6Wg2.glb",
	"flower_a": "Flower Single.glb", "flower_b": "Flower Single-GvfHo0roi3.glb",
	"petal_a": "Flower Petal.glb", "petal_b": "Flower Petal-LqvxG9OBOU.glb", "petal_c": "Flower Petal-eVE0j49ux9.glb",
	"petal_d": "Flower Petal-niuBUEJdvM.glb", "petal_e": "Flower Petal-tzG4JcqYWs.glb",
	"grass_short": "Grass.glb", "grass_tall": "Tall Grass.glb", "grass_wispy_a": "Grass Wispy.glb",
	"grass_wispy_b": "Grass Wispy-Msr9zx66VU.glb",
	"plant_a": "Plant.glb", "plant_b": "Plant-xH5gNlQxAZ.glb", "plant_big_a": "Plant Big.glb",
	"plant_big_b": "Plant Big-MbhbP7JrTI.glb",
	"mushroom": "Mushroom.glb", "mushroom_shelf": "Mushroom Laetiporus.glb",
	"rock_a": "Rock Medium.glb", "rock_b": "Rock Medium-JQxF95498B.glb", "rock_c": "Rock Medium-s1OJ3bBzqc.glb",
	"pebble_a": "Pebble Round.glb", "pebble_b": "Pebble Round-KYtJ6JNXh2.glb", "pebble_c": "Pebble Round-icVsN3lmVy.glb",
	"pebble_d": "Pebble Square.glb", "pebble_e": "Pebble Square-6juX57sLHe.glb", "pebble_f": "Pebble Square-Mm4RMgwNO8.glb",
	"stones_round": "Rock Path Round Small.glb", "stones_round_b": "Rock Path Round Small-GMttpOEFKT.glb",
	"stones_square": "Rock Path Square Smal.glb", "stones_wide": "Rock Path Round Wide.glb",
}

## Material name -> settings. "shader" materials sway in the wind.
const MATERIALS := {
	"leaves_tree": {"texture": "leaves_tree", "sway": 0.35, "sway_height": 8.0, "flutter": 1.0, "backlight": 0.45,
		"vertex_color": 0.75},
	"leaves_twisted": {"texture": "leaves_twisted", "sway": 0.3, "sway_height": 10.0, "flutter": 1.0, "backlight": 0.45,
		"recolor": Color(0.36, 0.5, 0.17, 1.0), "vertex_color": 0.75},
	# Same leaves, copper beech red: a few accent trees (tools/make_scenery.py).
	"leaves_copper": {"texture": "leaves_twisted", "sway": 0.3, "sway_height": 10.0, "flutter": 1.0, "backlight": 0.45,
		"recolor": Color(0.56, 0.2, 0.14, 1.0), "vertex_color": 0.75},
	"leaves_pine": {"texture": "leaves_pine", "sway": 0.25, "sway_height": 8.0, "flutter": 0.3, "backlight": 0.25,
		"vertex_color": 0.75},
	"bark_tree": {"texture": "bark_tree", "normal": "bark_tree_normal", "alpha": false, "sway": 0.35, "sway_height": 8.0,
		"backlight": 0.0, "roughness": 0.95},
	"bark_twisted": {"texture": "bark_twisted", "normal": "bark_twisted_normal", "alpha": false, "sway": 0.3,
		"sway_height": 10.0, "backlight": 0.0, "roughness": 0.95},
	"bark_dead": {"texture": "bark_dead", "normal": "bark_dead_normal", "alpha": false, "sway": 0.15, "sway_height": 8.0,
		"backlight": 0.0, "roughness": 0.95},
	"leaves_plants": {"texture": "leaves_plants", "sway": 1.2, "sway_height": 1.0, "flutter": 0.6, "backlight": 0.5,
		"bottom_shade": 0.35},
	"flowers": {"texture": "flowers", "sway": 1.2, "sway_height": 1.0, "flutter": 0.5, "backlight": 0.5},
	"grass_strips": {"texture": "grass_strips", "sway": 1.6, "sway_height": 0.8, "flutter": 0.3, "backlight": 0.5,
		"bottom_shade": 0.45, "alpha": false},
	"rocks": {"texture": "rocks", "plain": true},
	"path_rocks": {"texture": "path_rocks", "plain": true},
	"mushrooms": {"texture": "mushrooms", "plain": true},
}

var _textures: Dictionary = {}
var _materials: Dictionary = {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "meshes"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "textures"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "materials"))
	_copy_textures()
	for path: String in _textures.values():
		if not ResourceLoader.exists(path):
			print("textures copied - run --import, then this tool again")
			quit()
			return
	_make_materials()
	var total: int = 0
	for model: String in MODELS:
		total += _convert(model, KIT + str(MODELS[model]))
	print("nature import: %d models, %d triangles" % [MODELS.size(), total])
	quit()


func _copy_textures() -> void:
	var done: Dictionary = {}
	for file: String in DirAccess.get_files_at(KIT):
		for suffix: String in TEXTURES:
			if not file.ends_with(suffix):
				continue
			# "_Leaves.png" also matches "..._Leaves_NormalTree_C.png"? No: suffix must end the name.
			var entry: Array = TEXTURES[suffix]
			var name: String = entry[0]
			if done.has(name):
				continue
			var image := Image.load_from_file(ProjectSettings.globalize_path(KIT + file))
			var size: int = entry[1]
			if image.get_width() > size:
				image.resize(size, int(round(float(size) * image.get_height() / image.get_width())), Image.INTERPOLATE_LANCZOS)
			var path: String = OUT + "textures/" + name + ".png"
			image.save_png(ProjectSettings.globalize_path(path))
			_write_import(path, name.ends_with("_normal"))
			done[name] = path
	_textures = done
	print("textures: ", done.keys())


## Import settings: lossless with mipmaps (leaves shimmer without them).
func _write_import(path: String, normal_map: bool) -> void:
	var import_path: String = ProjectSettings.globalize_path(path + ".import")
	if FileAccess.file_exists(import_path):
		return
	var file := FileAccess.open(import_path, FileAccess.WRITE)
	file.store_string("[remap]

importer=\"texture\"
type=\"CompressedTexture2D\"

[params]

" +
		"compress/mode=0
compress/normal_map=%d
mipmaps/generate=true
process/fix_alpha_border=true
" % (1 if normal_map else 2) +
		"detect_3d/compress_to=0
")
	file.close()


func _texture_name_for(resource_path: String) -> String:
	var best: String = ""
	for suffix: String in TEXTURES:
		if resource_path.ends_with(suffix) and suffix.length() > best.length():
			best = suffix
	return "" if best.is_empty() else str(TEXTURES[best][0])


func _make_materials() -> void:
	var shader: Shader = load(FOLIAGE_SHADER)
	for name: String in MATERIALS:
		var settings: Dictionary = MATERIALS[name]
		var path: String = OUT + "materials/" + name + ".tres"
		var texture_path: String = _textures.get(settings["texture"], "")
		if settings.get("plain", false):
			var plain := StandardMaterial3D.new()
			plain.resource_path = ""
			plain.set_meta("texture_path", texture_path)
			plain.roughness = 0.9
			_save_with_texture(plain, path, texture_path, "")
		else:
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("use_alpha", settings.get("alpha", true))
			material.set_shader_parameter("sway", settings.get("sway", 1.0))
			material.set_shader_parameter("sway_height", settings.get("sway_height", 1.0))
			material.set_shader_parameter("flutter", settings.get("flutter", 0.0))
			material.set_shader_parameter("backlight", settings.get("backlight", 0.4))
			material.set_shader_parameter("bottom_shade", settings.get("bottom_shade", 0.0))
			material.set_shader_parameter("roughness_value", settings.get("roughness", 0.85))
			material.set_shader_parameter("vertex_color_amount", settings.get("vertex_color", 0.0))
			if settings.has("recolor"):
				material.set_shader_parameter("recolor", settings["recolor"])
			_save_with_texture(material, path, texture_path, _textures.get(settings.get("normal", ""), ""))
		_materials[name] = load(path)


## Saves a material that references the copied PNGs (imported later) by path.
func _save_with_texture(material: Material, path: String, texture_path: String, normal_path: String) -> void:
	# The PNGs are not imported yet, so the resource is written as text with
	# ext_resource links that Godot resolves after the next import.
	var lines: PackedStringArray = []
	var is_shader: bool = material is ShaderMaterial
	var steps: int = 2 + (1 if is_shader else 0) + (1 if not normal_path.is_empty() else 0)
	lines.append('[gd_resource type="%s" load_steps=%d format=3]' % ["ShaderMaterial" if is_shader else "StandardMaterial3D", steps])
	lines.append("")
	if is_shader:
		lines.append('[ext_resource type="Shader" path="%s" id="1_shader"]' % FOLIAGE_SHADER)
	lines.append('[ext_resource type="Texture2D" path="%s" id="2_albedo"]' % texture_path)
	if not normal_path.is_empty():
		lines.append('[ext_resource type="Texture2D" path="%s" id="3_normal"]' % normal_path)
	lines.append("")
	lines.append("[resource]")
	if is_shader:
		var shader_material := material as ShaderMaterial
		lines.append('shader = ExtResource("1_shader")')
		lines.append('shader_parameter/albedo_texture = ExtResource("2_albedo")')
		if not normal_path.is_empty():
			lines.append('shader_parameter/normal_texture = ExtResource("3_normal")')
			lines.append("shader_parameter/use_normal_map = true")
		for parameter: String in ["use_alpha", "sway", "sway_height", "flutter", "backlight", "bottom_shade",
				"roughness_value", "vertex_color_amount", "recolor"]:
			var value: Variant = shader_material.get_shader_parameter(parameter)
			if value != null:
				lines.append("shader_parameter/%s = %s" % [parameter, var_to_str(value)])
	else:
		lines.append('albedo_texture = ExtResource("2_albedo")')
		lines.append("roughness = 0.9")
	lines.append("")
	var file := FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.WRITE)
	file.store_string("\n".join(lines))
	file.close()


func _convert(model: String, source: String) -> int:
	var scene: Node = (load(source) as PackedScene).instantiate()
	var tools: Dictionary = {}
	var order: Array[String] = []
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		var transform: Transform3D = _transform_to_root(instance, scene)
		for surface: int in instance.mesh.get_surface_count():
			var material: Material = instance.get_active_material(surface)
			var key: String = ""
			if material is BaseMaterial3D and (material as BaseMaterial3D).albedo_texture != null:
				key = _texture_name_for((material as BaseMaterial3D).albedo_texture.resource_path)
			if not _materials.has(key):
				push_warning("%s: no material for surface %d (%s)" % [model, surface, key])
				continue
			if not tools.has(key):
				var tool := SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[key] = tool
				order.append(key)
			(tools[key] as SurfaceTool).append_from(instance.mesh, surface, transform)
	var mesh := ArrayMesh.new()
	var triangles: int = 0
	for key: String in order:
		var tool: SurfaceTool = tools[key]
		tool.index()
		var arrays: Array = tool.commit_to_arrays()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _materials[key])
		mesh.surface_set_name(mesh.get_surface_count() - 1, key)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		triangles += indices.size() / 3
	mesh.resource_name = model
	var error: Error = ResourceSaver.save(mesh, OUT + "meshes/" + model + ".res", ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("could not save %s: %d" % [model, error])
	var box: AABB = mesh.get_aabb()
	print("%s: %d tris, size %s, surfaces %s" % [model, triangles, str(box.size.snapped(Vector3.ONE * 0.01)), str(order)])
	scene.free()
	return triangles


func _transform_to_root(node: Node3D, root: Node) -> Transform3D:
	var transform: Transform3D = node.transform
	var parent: Node = node.get_parent()
	while parent != null and parent != root:
		if parent is Node3D:
			transform = (parent as Node3D).transform * transform
		parent = parent.get_parent()
	return transform
