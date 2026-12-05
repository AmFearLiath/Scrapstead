class_name ValleyLayout
extends RefCounted
## Walt's valley map (docs/region.md, Talkarte): where the yard, the places,
## the roads and the overlay pieces sit on the picture. The same layout file
## builds the picture in Blender (tools/blender/valley_map.py), so pins and
## routes match it. Map units are 0..1 (u to the right, v down).

const LAYOUT_PATH := "res://data/region/valley_layout.json"
const OVERLAYS_PATH := "res://data/region/valley_overlays.json"
const MAP_TEXTURE := "res://assets/ui/map/valley_base.png"
const OVERLAY_DIR := "res://assets/ui/map/overlays/"

static var _layout: Dictionary = {}
static var _overlays: Dictionary = {}


static func _data(path: String) -> Dictionary:
	var resource: Resource = load(path)
	if resource is JSON and typeof((resource as JSON).data) == TYPE_DICTIONARY:
		return (resource as JSON).data
	push_warning("ValleyLayout: could not read %s" % path)
	return {}


static func layout() -> Dictionary:
	if _layout.is_empty():
		_layout = _data(LAYOUT_PATH)
	return _layout


static func _point(value: Variant, fallback: Vector2 = Vector2(0.5, 0.5)) -> Vector2:
	if typeof(value) == TYPE_ARRAY and (value as Array).size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return fallback


## The yard on the map (0..1).
static func yard() -> Vector2:
	return _point(layout().get("yard"), Vector2(0.48, 0.62))


## A place on the map (0..1).
static func place(id: String) -> Vector2:
	return _point(layout().get("places", {}).get(id), yard())


## The road from the yard to a place (0..1 points, yard first).
static func route(id: String) -> PackedVector2Array:
	var points := PackedVector2Array()
	var saved: Variant = layout().get("routes", {}).get(id, [])
	if typeof(saved) == TYPE_ARRAY:
		for value: Variant in saved:
			points.append(_point(value))
	if points.size() < 2:
		points = PackedVector2Array([yard(), place(id)])
	return points


## A point `t` (0..1) along a route, measured by length.
static func along(points: PackedVector2Array, t: float) -> Vector2:
	if points.is_empty():
		return yard()
	var total: float = 0.0
	for index: int in points.size() - 1:
		total += points[index].distance_to(points[index + 1])
	var wanted: float = clampf(t, 0.0, 1.0) * total
	for index: int in points.size() - 1:
		var length: float = points[index].distance_to(points[index + 1])
		if wanted <= length or index == points.size() - 2:
			return points[index].lerp(points[index + 1], clampf(wanted / maxf(length, 0.0001), 0.0, 1.0))
		wanted -= length
	return points[points.size() - 1]


static func overlays() -> Dictionary:
	if _overlays.is_empty():
		_overlays = _data(OVERLAYS_PATH)
	return _overlays


## Size of the map picture in pixels.
static func map_size() -> Vector2:
	var size_value: Variant = overlays().get("size", [1800, 1200])
	return Vector2(float(size_value[0]), float(size_value[1]))


## Where an overlay piece goes, in map pixels (empty rect if unknown).
static func overlay_rect(name: String) -> Rect2:
	var rect: Variant = overlays().get("overlays", {}).get(name)
	if typeof(rect) != TYPE_ARRAY or (rect as Array).size() < 4:
		return Rect2()
	return Rect2(float(rect[0]), float(rect[1]), float(rect[2]), float(rect[3]))


static func overlay_texture(name: String) -> Texture2D:
	var path: String = OVERLAY_DIR + name + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null
