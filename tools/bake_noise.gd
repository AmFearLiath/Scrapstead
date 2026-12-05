extends SceneTree
## Bakes the shared, seamless noise textures of the ground, water, grass and
## cloud shaders (docs/graphics.md) into assets/environment/noise_*.png, so
## scenes load them instead of generating noise at every start.
##   Godot --headless --path . -s res://tools/bake_noise.gd   (then --import)

const OUT := "res://assets/environment/"


func _initialize() -> void:
	# The same noise the art style 2 ground used (large drifts, fine detail).
	_bake("noise_large", FastNoiseLite.TYPE_PERLIN, 17, 0.012, 4)
	_bake("noise_detail", FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 5, 0.05, 3)
	# Soft, big shapes for drifting cloud shadows.
	_bake("noise_clouds", FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 23, 0.007, 5)
	quit()


func _bake(name: String, type: FastNoiseLite.NoiseType, seed_value: int, frequency: float, octaves: int) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = type
	noise.seed = seed_value
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var image: Image = noise.get_seamless_image(512, 512)
	image.convert(Image.FORMAT_L8)
	var path: String = OUT + name + ".png"
	image.save_png(ProjectSettings.globalize_path(path))
	var import_path: String = ProjectSettings.globalize_path(path + ".import")
	if not FileAccess.file_exists(import_path):
		var file := FileAccess.open(import_path, FileAccess.WRITE)
		file.store_string("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\n" +
			"compress/mode=0\nmipmaps/generate=true\ndetect_3d/compress_to=0\n")
		file.close()
	print("baked ", path)
