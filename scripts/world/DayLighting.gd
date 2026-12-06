class_name DayLighting
extends Node
## Light of the yard's day (docs/day-rhythm.md): the sun wanders and turns warm
## in the morning and evening, at night a blue moonlight with a darker sky.
## Lamps (floodlights, Scrappy's head lamp, the charger) are faint by day and
## shine properly at night. Reads the scene's YardClock; changes nothing else.

## Group of the scene's DayLighting (light beams and night effects ask it).
const GROUP := "day_lighting"
## Day values of the yard (assets/environment/yard_environment.tres, the Sun
## node). Kept here because the environment resource is shared and changed live.
const SUN_DAY := Color(1.0, 0.93, 0.82)
const SUN_LOW := Color(1.0, 0.7, 0.45)
const MOON := Color(0.55, 0.66, 1.0)
const SUN_ENERGY := 2.15
const SUN_LOW_ENERGY := 2.5
const MOON_ENERGY := 0.36
## The sun's path: it turns by up to SUN_SWING (radians) from the noon
## direction, so morning shadows fall to the right and evening shadows to the
## upper left (never only straight away from the camera, where objects hide
## them), and sinks by up to SUN_SINK for long shadows.
const SUN_SWING := 1.25
const SUN_SINK := 0.55
## Ambient light: cool sky fill against the warm sun (colour contrast in the shadows).
const AMBIENT_DAY := Color(0.56, 0.66, 0.84)
const AMBIENT_LOW := Color(0.5, 0.56, 0.8)
const AMBIENT_NIGHT := Color(0.24, 0.31, 0.62)
const AMBIENT_DAY_ENERGY := 0.62
const AMBIENT_NIGHT_ENERGY := 0.5
const SKY_TOP := [Color(0.34, 0.54, 0.84), Color(0.4, 0.42, 0.66), Color(0.04, 0.07, 0.18)]
const SKY_HORIZON := [Color(0.82, 0.86, 0.88), Color(1.0, 0.7, 0.5), Color(0.12, 0.14, 0.3)]
const FOG_DAY := Color(0.78, 0.82, 0.86)
const FOG_LOW := Color(0.88, 0.78, 0.7)
const FOG_NIGHT := Color(0.16, 0.2, 0.34)
const OVERCAST_SKY := Color(0.55, 0.59, 0.65)
const EXPOSURE_DAY := 0.95
const EXPOSURE_NIGHT := 1.0
## Lamps: share of their full energy by day (at night 1.0).
const LAMP_DAY := 0.3
const LAMP_SCAN_SECONDS := 1.0
const META_BASE := "day_base_energy"
## Ground and water materials that mirror the sky (puddles, the creek).
const REFLECTING: Array[String] = ["res://assets/materials/ground_sand.tres", "res://assets/materials/ground_outer.tres",
	"res://assets/materials/ground_terrain.tres", "res://assets/materials/ground_path.tres",
	"res://assets/materials/ground_concrete.tres", "res://assets/materials/water.tres"]
## Cloud shadows and ground mist (assets/shaders/atmosphere.gdshader).
const ATMOSPHERE := "res://assets/materials/atmosphere.tres"
const CLOUD_COVER := 0.42
const CLOUD_SHADOW := 0.45

@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment

var clock: YardClock
## 0 = clear, 1 = a thunderstorm overhead (dimmer, greyer light).
var overcast: float = 0.0
## Morning fog of the weather (docs/weather.md): 0 = none, 1 = thick. It lies
## as a deep mist layer over the yard and the valley.
var fog: float = 0.0
## A lightning flash, decays by itself.
var flash: float = 0.0
var _sun_basis: Basis
var _lamp_timer: float = 0.0
var _lamps: Array[Light3D] = []
var _reflecting: Array[ShaderMaterial] = []
var _atmosphere: ShaderMaterial


func _ready() -> void:
	add_to_group(GROUP)
	if sun != null:
		_sun_basis = sun.global_basis
	for path: String in REFLECTING:
		var material := load(path) as ShaderMaterial
		if material != null:
			_reflecting.append(material)
	_atmosphere = load(ATMOSPHERE) as ShaderMaterial


## How dark it is: 0 by day, 1 at night.
func get_night() -> float:
	return 1.0 - clock.get_daylight() if clock != null else 0.0


func _process(delta: float) -> void:
	if clock == null:
		return
	flash = maxf(0.0, flash - delta * 5.0)
	apply()
	_lamp_timer -= delta
	if _lamp_timer <= 0.0:
		_lamp_timer = LAMP_SCAN_SECONDS
		_scan_lamps()
	_apply_lamps()


## Sets sun, sky and ambient light for the clock's time.
func apply() -> void:
	var daylight: float = clock.get_daylight() * lerpf(1.0, 0.42, overcast)
	var arc: float = sun_arc(clock.minute)
	var low: float = arc * arc
	var day_colour: Color = SUN_DAY.lerp(SUN_LOW, low)
	var day_energy: float = lerpf(SUN_ENERGY, SUN_LOW_ENERGY, low)
	if sun != null:
		sun.light_color = MOON.lerp(day_colour, daylight)
		sun.light_energy = lerpf(MOON_ENERGY, day_energy, daylight) + flash * 3.5
		# The moon keeps the noon direction; the sun swings and sinks with the arc.
		var turn: float = arc * SUN_SWING * sqrt(daylight)
		var tilt: float = low * SUN_SINK * daylight
		sun.global_basis = Basis(Vector3.UP, turn) * _sun_basis * Basis(Vector3.RIGHT, tilt)
		# Under a grey sky the light is diffuse: shadows fade.
		sun.shadow_opacity = lerpf(1.0, 0.3, overcast)
	var environment: Environment = world_environment.environment if world_environment != null else null
	if environment == null:
		return
	var day_ambient: Color = AMBIENT_DAY.lerp(AMBIENT_LOW, low)
	environment.ambient_light_color = AMBIENT_NIGHT.lerp(day_ambient, daylight).lerp(Color(0.62, 0.66, 0.72), overcast * 0.6)
	environment.ambient_light_energy = lerpf(AMBIENT_NIGHT_ENERGY, AMBIENT_DAY_ENERGY, daylight) \
		* lerpf(1.0, 0.8, overcast) + flash * 1.5
	environment.fog_light_color = FOG_NIGHT.lerp(FOG_DAY.lerp(FOG_LOW, low), daylight)
	environment.tonemap_exposure = lerpf(EXPOSURE_NIGHT, EXPOSURE_DAY, daylight) * lerpf(1.0, 0.88, overcast) \
		+ flash * 0.5
	var sky: ProceduralSkyMaterial = environment.sky.sky_material as ProceduralSkyMaterial \
		if environment.sky != null else null
	var top: Color = _three(SKY_TOP, daylight, low)
	var horizon: Color = _three(SKY_HORIZON, daylight, low)
	# Rain clouds: a grey sky (and grey reflections in the puddles).
	var grey: Color = OVERCAST_SKY.lerp(SKY_TOP[2], 1.0 - daylight)
	top = top.lerp(grey, overcast * 0.8)
	horizon = horizon.lerp(grey.lightened(0.1), overcast * 0.65)
	if sky != null:
		sky.sky_top_color = top
		sky.sky_horizon_color = horizon
	var mirrored: Color = top.lerp(horizon, 0.45).lerp(Color(0.6, 0.62, 0.66), overcast * 0.6)
	for material: ShaderMaterial in _reflecting:
		material.set_shader_parameter("sky_tint", Vector3(mirrored.r, mirrored.g, mirrored.b))
	_apply_atmosphere(daylight, environment)


## Cloud shadows follow the sun; mist lies in the valley in the early morning
## and late evening, and on grey days.
func _apply_atmosphere(daylight: float, environment: Environment) -> void:
	if _atmosphere == null or sun == null:
		return
	_atmosphere.set_shader_parameter("sun_direction", -sun.global_basis.z)
	_atmosphere.set_shader_parameter("cloud_cover", lerpf(CLOUD_COVER, 0.95, overcast))
	_atmosphere.set_shader_parameter("cloud_shadow", lerpf(CLOUD_SHADOW, 0.1, overcast) * daylight)
	_atmosphere.set_shader_parameter("mist", get_mist())
	# Fog days lift the mist layer from the ground up to head height.
	_atmosphere.set_shader_parameter("mist_height", lerpf(0.35, 1.4, fog))
	_atmosphere.set_shader_parameter("mist_density", lerpf(0.45, 0.55, fog))
	var lit: Color = sun.light_color * sun.light_energy * 0.14 \
		+ environment.ambient_light_color * environment.ambient_light_energy * 0.5
	_atmosphere.set_shader_parameter("mist_colour", Vector3(lit.r, lit.g, lit.b))


## How thick the ground mist is (0..1): dawn, dusk, grey weather and fog.
func get_mist() -> float:
	if clock == null:
		return 0.0
	var hour: float = fmod(clock.minute / 60.0, 24.0)
	var amount: float = smoothstep(19.5, 22.5, hour) * 0.3
	if hour < 12.0:
		amount = lerpf(0.3, 0.6, smoothstep(2.0, 5.5, hour)) * (1.0 - smoothstep(6.5, 9.5, hour))
	return clampf(maxf(maxf(amount, overcast * 0.35), fog * 0.8), 0.0, 1.0)


## Where the sun is on its way: -1 at sunrise (6:00), 0 at the yard's noon
## (14:00), +1 at sunset (20:00) and after.
static func sun_arc(minute: float) -> float:
	var hour: float = clampf(minute / 60.0, 6.0, 22.0)
	return clampf((hour - 14.0) / (8.0 if hour < 14.0 else 6.0), -1.0, 1.0)


static func _three(colours: Array, daylight: float, low: float) -> Color:
	var day: Color = (colours[0] as Color).lerp(colours[1], low)
	return (colours[2] as Color).lerp(day, daylight)


func _scan_lamps() -> void:
	_lamps.clear()
	var root: Node = get_parent()
	if root == null:
		return
	for node: Node in root.find_children("*", "Light3D", true, false):
		var lamp: Light3D = node as Light3D
		if lamp == null or lamp is DirectionalLight3D or lamp.has_meta("own_energy"):
			continue
		if not lamp.has_meta(META_BASE):
			lamp.set_meta(META_BASE, lamp.light_energy)
		_lamps.append(lamp)


func _apply_lamps() -> void:
	var share: float = lerpf(LAMP_DAY, 1.0, maxf(get_night(), overcast * 0.7))
	for lamp: Light3D in _lamps:
		if is_instance_valid(lamp):
			lamp.light_energy = float(lamp.get_meta(META_BASE, lamp.light_energy)) * share
