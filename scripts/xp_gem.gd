extends Node2D
class_name SurvivorGem

var value := 1
var radius := 6.0
var velocity := Vector2.ZERO


func setup(start_position: Vector2, gem_value: int) -> void:
	position = start_position
	value = gem_value
	radius = 5.0 + minf(float(value), 8.0) * 0.75
	velocity = Vector2.ZERO
	queue_redraw()


func tick(delta: float, player_position: Vector2, magnet_radius: float) -> void:
	var offset := player_position - position
	var distance := offset.length()

	if distance < magnet_radius and distance > 0.001:
		var pull_speed: float = clampf(700.0 - distance * 1.2, 230.0, 720.0)
		velocity = velocity.move_toward(offset.normalized() * pull_speed, 1100.0 * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 280.0 * delta)

	position += velocity * delta
	queue_redraw()


func _draw() -> void:
	var gem_color := Color(0.34, 0.86, 1.0)
	if value >= 5:
		gem_color = Color(0.74, 0.57, 1.0)
	if value >= 10:
		gem_color = Color(1.0, 0.82, 0.28)

	var points := PackedVector2Array([
		Vector2(0, -radius),
		Vector2(radius, 0),
		Vector2(0, radius),
		Vector2(-radius, 0)
	])
	draw_polygon(points, PackedColorArray([gem_color, gem_color, gem_color, gem_color]))

	var outline := PackedVector2Array(points)
	outline.append(points[0])
	draw_polyline(outline, Color(1.0, 1.0, 1.0, 0.42), 1.5)
