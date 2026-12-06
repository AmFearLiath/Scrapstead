class_name CoinBurst
extends Control
## A handful of coins that hop out of a spot on screen and fly into the
## credits display (docs/yard-life.md, Phase 6 T4). Drawn, no textures; frees
## itself when the last coin has arrived. Pure presentation.

const GOLD := Color(0.93, 0.72, 0.25)
const GOLD_DARK := Color(0.66, 0.45, 0.14)
const SHINE := Color(1.0, 0.93, 0.7)
const RADIUS := 9.0
const MAX_COINS := 8

signal arrived

var _coins: Array[Control] = []
var _left: int = 0


## Coins for `credits` (one per 15 Cr, 1..MAX_COINS) from `from` to `to`
## (both in this control's parent space). Returns the number of coins.
func launch(from: Vector2, to: Vector2, credits: int) -> int:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var count: int = clampi(ceili(credits / 15.0), 1, MAX_COINS)
	_left = count
	for index: int in count:
		var coin := Control.new()
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coin.size = Vector2(RADIUS * 2.0, RADIUS * 2.0)
		coin.pivot_offset = coin.size * 0.5
		coin.draw.connect(_draw_coin.bind(coin))
		coin.position = from - coin.size * 0.5
		coin.scale = Vector2(0.3, 0.3)
		add_child(coin)
		_coins.append(coin)
		var spread := Vector2(randf_range(-46.0, 46.0), randf_range(-70.0, -30.0))
		var tween: Tween = coin.create_tween()
		tween.tween_interval(index * 0.05)
		tween.tween_property(coin, "scale", Vector2.ONE, 0.12)
		tween.parallel().tween_property(coin, "position", from + spread - coin.size * 0.5, 0.22) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(coin, "position", to - coin.size * 0.5, 0.48 + index * 0.03) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(coin, "scale", Vector2(0.6, 0.6), 0.48)
		tween.tween_callback(_land.bind(coin))
	return count


func _land(coin: Control) -> void:
	coin.queue_free()
	_left -= 1
	if _left <= 0:
		arrived.emit()
		queue_free()


func get_coin_count() -> int:
	return _left


static func _draw_coin(coin: Control) -> void:
	var centre: Vector2 = coin.size * 0.5
	coin.draw_circle(centre + Vector2(0, 1.5), RADIUS, GOLD_DARK)
	coin.draw_circle(centre, RADIUS, GOLD)
	coin.draw_circle(centre, RADIUS * 0.62, GOLD_DARK.lerp(GOLD, 0.55))
	coin.draw_arc(centre, RADIUS * 0.8, -2.4, -1.2, 8, SHINE, 2.0)
