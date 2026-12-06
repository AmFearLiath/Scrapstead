class_name MusicPlayer
extends AudioStreamPlayer
## Scene-local looping music or ambience with a gentle fade-in. The yard's
## music changes with the time of day and the weather (`play_mood`,
## docs/yard-life.md): the old piece fades out, the new one fades in.

## Target volume after the fade-in.
@export var target_volume_db: float = -6.0
@export var fade_in_seconds: float = 2.0

## Resource path of the piece playing (or fading in).
var _current_path: String = ""
var _tween: Tween


func _ready() -> void:
	if stream == null:
		return
	_current_path = stream.resource_path
	stream = AudioLoop.looping(stream)
	volume_db = -40.0
	play()
	_tween = create_tween()
	_tween.tween_property(self, "volume_db", target_volume_db, fade_in_seconds)


## Changes to another piece: fades out over half of `fade` seconds, then the
## new piece fades in over the other half. Nothing happens if it already plays.
func play_mood(next: AudioStream, fade: float = 4.0) -> void:
	if next == null or next.resource_path == _current_path:
		return
	_current_path = next.resource_path
	if _tween != null:
		_tween.kill()
	var half: float = maxf(fade * 0.5, 0.01)
	_tween = create_tween()
	_tween.tween_property(self, "volume_db", -40.0, half)
	_tween.tween_callback(func() -> void:
		stream = AudioLoop.looping(next)
		play())
	_tween.tween_property(self, "volume_db", target_volume_db, half)


func get_current_path() -> String:
	return _current_path
