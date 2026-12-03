class_name ScrappyPart
extends Resource
## One module for Scrappy (docs/scrappy-modules.md): which slot it fits, how it
## looks, where it gets its neighbours (sockets, in Scrappy's own space, Godot
## axes, +Z = front) and what it does. Personality never depends on parts.

const SLOT_DRIVE := "drive"
const SLOT_BODY := "body"
const SLOT_ARM := "arm"
const SLOT_ANTENNA := "antenna"
const SLOT_ACCESSORY := "accessory"
## A paint job: no model, tints head and body (docs/scrappy-modules.md, S4).
const SLOT_PAINT := "paint"

@export var id: String = ""
@export var name_key: String = ""
@export var description_key: String = ""
## drive, body, arm (fits both arm slots), antenna, accessory.
@export var slot: String = ""
@export var model: PackedScene
## When Scrappy finds it: "start", "level:<n>", a business counter
## ("searches:<n>", "orders:<n>", "bales:<n>"...) or flag:/owns:/placed:/hired:.
@export var unlock: String = "start"
## Scrappy's line when he finds it (optional localization key).
@export var found_line: String = ""

@export_group("Effect")
## Drive: factor on his speed.
@export var speed_factor: float = 1.0
## Body: pieces he can carry for the player.
@export var cargo: int = 0
## Antenna: metres in which he spots valuable things (0 = none).
@export var finder_radius: float = 0.0
## Arm: picks up small iron scrap near him into his cargo.
@export var magnet: bool = false
## Arm or body: helps the player - hold actions near him take less time.
@export var assist: bool = false
## Arm: now and then he digs a find out of the yard.
@export var dig: bool = false
## Body: tells about new order offers (the flag goes up).
@export var mail: bool = false
## Drive: how the ground matters - "wheels" (fast on paths, slower beside),
## "tracks" (always the same), "legs" (slow but steady), "hover" (floats).
@export var terrain: String = ""
## Paint: colour multiplied onto head and body (white = unchanged).
@export var tint: Color = Color.WHITE
## Battery: extra drain while fitted (1 = like the magnet arm).
@export var energy_use: float = 0.0

@export_group("Sockets")
## Drive: height of the body's bottom.
@export var body_height: float = 0.11
## Body: neck position (bottom of the head) and the right shoulder (left mirrored).
@export var head_socket: Vector3 = Vector3(0, 0.36, 0)
@export var arm_socket: Vector3 = Vector3(0.17, 0.24, 0)
## Body: where front and back accessories sit, and where carried pieces show.
@export var front_socket: Vector3 = Vector3(0, 0.27, 0.18)
@export var back_socket: Vector3 = Vector3(0, 0.25, -0.18)
@export var cargo_socket: Vector3 = Vector3(0, 0.3, 0)
## Accessory: "front", "back" or "head_top".
@export var mount: String = "front"


## The slots a part of this kind fits.
func fits(slot_name: String) -> bool:
	if slot == SLOT_ARM:
		return slot_name == "arm_left" or slot_name == "arm_right"
	return slot == slot_name
