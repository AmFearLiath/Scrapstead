class_name DayLighting
extends Node
## Light of the yard's day (docs/day-rhythm.md): the sun wanders and turns warm
## in the morning and evening, at night a blue moonlight with a darker sky.
## Lamps (floodlights, Scrappy's head lamp, the charger) are faint by day and
## shine properly at night. Reads the scene's YardClock; changes nothing else.

## Day values of the yard (assets/environment/yard_environment.tres, the Sun
## node). Kept here because the environment resource is shared and changed live.
const SUN_DAY := Color(1.0, 0.91, 0.78)
const SUN_LOW := Color(1.0, 0.74, 0.52)
const MOON := Color(0.56, 0.66, 1.0)
const SUN_ENERGY := 1.7
const SUN_LOW_ENERGY := 1.35
const MOON_ENERGY := 0.32
const AMBIENT_DAY := Color(0.86, 0.74, 0.66)
const AMBIENT_LOW := Color(0.92, 0.7, 0.6)
const AMBIENT_NIGHT := Color(0.36, 0.43, 0.68)
const AMBIENT_DAY_ENERGY := 0.55
const AMBIENT_NIGHT_ENERGY := 0.5
const SKY_TOP := [Color(0.52, 0.66, 0.78), Color(0.5, 0.45, 0.62), Color(0.07, 0.09, 0.2)]
const SKY_HORIZON := [Color(0.96, 0.84, 0.7), Color(1.0, 0.62, 0.42), Color(0.16, 0.17, 0.3)]
const FOG_DAY := Color(0.85, 0.8, 0.74)
const FOG_NIGHT := Color(0.3, 0.34, 0.5)
const EXPOSURE_DAY := 0.86
const EXPOSURE_NIGHT := 0.8
## Lamps: share of their full energy by day (at night 1.0).
const LAMP_DAY := 0.3
const LAMP_SCAN_SECONDS := 1.0
const META_BASE := "day_base_energy"

@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment

var clock: YardClock
## 0 = clear, 1 = a thunderstorm overhead (dimmer, greyer light).
var overcast: float = 0.0
## A lightning flash, decays by itself.
var flash: float = 0.0
var _sun_basis: Basis
var _lamp_timer: float = 0.0
var _lamps: Array[Light3D] = []


func _ready() -> void:
	if sun != null:
		_sun_basis = sun.global_basis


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
	var low: float = clock.get_sun_low() * clock.get_sun_low()
	var day_colour: Color = SUN_DAY.lerp(SUN_LOW, low)
	var day_energy: float = lerpf(SUN_ENERGY, SUN_LOW_ENERGY, low)
	if sun != null:
		sun.light_color = MOON.lerp(day_colour, daylight)
		sun.light_energy = lerpf(MOON_ENERGY, day_energy, daylight) + flash * 3.5
		# Morning sun from the east, evening sun from the west, a bit lower.
		var hour: float = clampf(clock.minute / 60.0, 6.0, 22.0)
		var turn: float = (hour - 14.0) / 8.0 * 0.55 * daylight
		var tilt: float = low * 0.22 * daylight
		sun.global_basis = Basis(Vector3.UP, turn) * _sun_basis * Basis(Vector3.RIGHT, tilt)
	var environment: Environment = world_environment.environment if world_environment != null else null
	if environment == null:
		return
	var day_ambient: Color = AMBIENT_DAY.lerp(AMBIENT_LOW, low)
	environment.ambient_light_color = AMBIENT_NIGHT.lerp(day_ambient, daylight).lerp(Color(0.62, 0.66, 0.72), overcast * 0.6)
	environment.ambient_light_energy = lerpf(AMBIENT_NIGHT_ENERGY, AMBIENT_DAY_ENERGY, daylight) \
		* lerpf(1.0, 0.8, overcast) + flash * 1.5
	environment.fog_light_color = FOG_NIGHT.lerp(FOG_DAY, daylight)
	environment.tonemap_exposure = lerpf(EXPOSURE_NIGHT, EXPOSURE_DAY, daylight) * lerpf(1.0, 0.88, overcast) \
		+ flash * 0.5
	var sky: ProceduralSkyMaterial = environment.sky.sky_material as ProceduralSkyMaterial \
		if environment.sky != null else null
	if sky != null:
		sky.sky_top_color = _three(SKY_TOP, daylight, low)
		sky.sky_horizon_color = _three(SKY_HORIZON, daylight, low)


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
