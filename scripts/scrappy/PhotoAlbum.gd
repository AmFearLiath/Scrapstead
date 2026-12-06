class_name PhotoAlbum
extends RefCounted
## Scrappy's photo album (docs/photo-album.md): at special moments he takes a
## real picture of the yard. Each moment happens once per game; the picture is
## stored as a PNG next to the save (user://album/<moment>.png), the album
## itself (which moment, which day, which file) inside the save.
## Without a picture (headless, a failed save) the entry stays, the album shows
## an empty polaroid instead.
## Pictures from photo mode (docs/photo-mode.md) are glued in too: moments
## "own_<number>", at most OWN_MAX of them (the oldest leaves the album).

const MOMENTS: PackedStringArray = ["scrappy_awake", "first_sale", "first_bale", "first_worker", "first_record",
	"walt_machine", "storm", "trader", "corner", "gift", "expansion", "business_level", "story_krull", "story_pohl",
	"story_lotte", "project_town", "project_farm", "project_industry", "project_railway", "rail",
	"cabinet_set", "cabinet_full", "restored", "quarry", "finale"]
const DIR := "user://album"
## Size of the pictures in pixels.
const SIZE := Vector2i(640, 400)
const OWN_PREFIX := "own_"
const OWN_MAX := 40

## [{moment, day, file}] in the order they were taken.
var entries: Array = []
var directory: String = DIR


func has(moment: String) -> bool:
	return not get_entry(moment).is_empty()


func get_entry(moment: String) -> Dictionary:
	for entry: Dictionary in entries:
		if str(entry["moment"]) == moment:
			return entry
	return {}


func size() -> int:
	return entries.size()


## Adds a moment with its picture; returns the entry ({} = unknown or taken).
func add(moment: String, day: int, image: Image) -> Dictionary:
	if not MOMENTS.has(moment) or has(moment):
		return {}
	var file: String = ""
	if image != null and not image.is_empty():
		DirAccess.make_dir_recursive_absolute(directory)
		var path: String = directory.path_join(moment + ".png")
		if image.save_png(path) == OK:
			file = path
	var entry: Dictionary = {"moment": moment, "day": maxi(1, day), "file": file}
	entries.append(entry)
	return entry


## Adds a picture from photo mode; returns the entry ({} without a picture).
## The oldest own picture leaves the album when there are more than OWN_MAX;
## its file goes with the next clear_orphans().
func add_own(day: int, image: Image) -> Dictionary:
	if image == null or image.is_empty():
		return {}
	var number: int = 1
	for entry: Dictionary in entries:
		var moment: String = str(entry["moment"])
		if is_own(moment):
			number = maxi(number, int(moment.substr(OWN_PREFIX.length())) + 1)
	var moment: String = OWN_PREFIX + str(number)
	DirAccess.make_dir_recursive_absolute(directory)
	var path: String = directory.path_join(moment + ".png")
	if image.save_png(path) != OK:
		return {}
	var entry: Dictionary = {"moment": moment, "day": maxi(1, day), "file": path}
	entries.append(entry)
	var own: Array = entries.filter(func(value: Dictionary) -> bool: return is_own(str(value["moment"])))
	while own.size() > OWN_MAX:
		entries.erase(own.pop_front())
	return entry


static func is_own(moment: String) -> bool:
	return moment.begins_with(OWN_PREFIX) and moment.substr(OWN_PREFIX.length()).is_valid_int()


static func is_known(moment: String) -> bool:
	return MOMENTS.has(moment) or is_own(moment)


static func get_caption_key(moment: String) -> String:
	return "album.caption.own" if is_own(moment) else "album.caption." + moment


## The picture of an entry, null when there is none.
static func load_texture(entry: Dictionary) -> Texture2D:
	var file: String = str(entry.get("file", ""))
	if file.is_empty() or not FileAccess.file_exists(file):
		return null
	var image: Image = Image.load_from_file(file)
	if image == null or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)


## Removes pictures of an earlier game that this album does not know.
func clear_orphans() -> int:
	var folder: DirAccess = DirAccess.open(directory)
	if folder == null:
		return 0
	var known: Dictionary = {}
	for entry: Dictionary in entries:
		known[str(entry["file"]).get_file()] = true
	var removed: int = 0
	for file: String in folder.get_files():
		if file.ends_with(".png") and is_known(file.get_basename()) and not known.has(file):
			if folder.remove(file) == OK:
				removed += 1
	return removed


func get_save_state() -> Dictionary:
	return {"entries": entries.duplicate(true)}


func apply_save_state(state: Dictionary) -> void:
	entries = []
	var saved: Variant = state.get("entries", [])
	if typeof(saved) != TYPE_ARRAY:
		return
	for value: Variant in saved:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var moment: String = str(value.get("moment", ""))
		if not is_known(moment) or has(moment):
			continue
		var file: String = str(value.get("file", ""))
		if not file.begins_with(directory + "/") or file.contains(".."):
			file = ""
		entries.append({"moment": moment, "day": maxi(1, int(value.get("day", 1))), "file": file})
