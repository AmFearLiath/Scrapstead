class_name EverythingOMatic
extends ShredderMachine
## Walt's Everything-O-Matic 3000, repaired (docs/walts-legacy.md): it sorts,
## strips and shreds almost anything in one go - with Walt's quirks:
##   wood        "particularly stubborn dust": it simply vanishes
##   returned    now and then a piece comes back out untouched ("the return
##               feed works excellently - where to is under investigation")
##   amazing     now and then one piece more than expected ("Result: amazing")
## Everything else is the shredder: hopper, tray, ports, saving.

## A quirk happened: "dust", "returned" or "amazing".
signal quirk(kind: String)

const WOOD := "scrap_wood_offcut"
const RETURN_CHANCE := 0.06
const AMAZING_CHANCE := 0.08

## Spins the propeller on the chimney while it works (optional).
@export var propeller: Node3D
## Status lamps; their material glows while it works (optional).
@export var lamps: Node3D

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	# The model is shared with the ruin: no tarpaulin, no bent parts any more.
	for group_name: String in ["Tarp", "Bent"]:
		var group: Node3D = find_child(group_name, true, false) as Node3D
		if group != null:
			group.visible = false


## For tests: a fixed sequence of rolls.
func seed_quirks(value: int) -> void:
	_rng.seed = value


func shred_once() -> Array[ScrapItem]:
	var made: Array[ScrapItem] = []
	if not is_installed() or _hopper.is_empty() or not _room_for(_hopper[0]):
		return made
	var input_id: String = _hopper[0]
	if input_id == WOOD:
		_hopper.pop_front()
		_stats += 1
		quirk.emit("dust")
		shredded.emit(input_id, made)
		_update_status()
		return made
	var roll: float = _rng.randf()
	if roll < RETURN_CHANCE:
		_hopper.pop_front()
		_counter += 1
		var back: ScrapItem = _spawn("%s%d" % [_prefix, _counter], input_id, _free_slot())
		if back != null:
			back.reveal()
			made.append(back)
		quirk.emit("returned")
		shredded.emit(input_id, made)
		_update_status()
		return made
	made = super.shred_once()
	if roll > 1.0 - AMAZING_CHANCE and not made.is_empty() and get_tray_count() < profile.tray_capacity:
		_counter += 1
		var extra: ScrapItem = _spawn("%s%d" % [_prefix, _counter], made[0].get_item_id(), _free_slot())
		if extra != null:
			extra.reveal()
			made.append(extra)
			quirk.emit("amazing")
	return made


func _process(delta: float) -> void:
	super._process(delta)
	var working: bool = get_status() == STATUS_WORKING
	if propeller != null and working:
		propeller.rotation.y += delta * 9.0
	if lamps != null:
		lamps.visible = true
		var blink: bool = working and fmod(Time.get_ticks_msec() / 250.0, 2.0) < 1.0
		lamps.scale = Vector3.ONE * (1.15 if blink else 1.0)
