extends Node2D
class_name SurvivorPlayer

signal died

var radius := 16.0
var speed := 245.0
var max_health := 100.0
var health := 100.0
var magnet_radius := 115.0
var pickup_radius := 26.0
var regen := 0.0
var hurt_cooldown := 0.0
var facing := Vector2.RIGHT


func reset() -> void:
	position = Vector2.ZERO
	speed = 245.0
	max_health = 100.0
	health = max_health
	magnet_radius = 115.0
	pickup_radius = 26.0
	regen = 0.0
	hurt_cooldown = 0.0
	facing = Vector2.RIGHT
	queue_redraw()


func move_with_input(direction: Vector2, delta: float) -> void:
	if direction != Vector2.ZERO:
		facing = direction
		position += direction * speed * delta

	if regen > 0.0 and health < max_health:
		health = minf(max_health, health + regen * delta)

	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	queue_redraw()


func apply_damage(amount: float) -> bool:
	if hurt_cooldown > 0.0:
		return false

	health = maxf(0.0, health - amount)
	hurt_cooldown = 0.42
	queue_redraw()

	if health <= 0.0:
		died.emit()

	return true


func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
	queue_redraw()


func _draw() -> void:
	var body_color := Color(0.38, 0.83, 0.96)
	if hurt_cooldown > 0.0:
		body_color = Color(1.0, 0.58, 0.52)

	draw_circle(Vector2(3, 5), radius + 2.0, Color(0, 0, 0, 0.24))
	draw_circle(Vector2.ZERO, radius, body_color)
	draw_circle(Vector2.ZERO, radius * 0.58, Color(0.09, 0.16, 0.29))
	draw_line(Vector2.ZERO, facing.normalized() * (radius + 9.0), Color(1.0, 0.96, 0.72), 4.0)
