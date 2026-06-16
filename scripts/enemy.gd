extends Node2D
class_name SurvivorEnemy

var radius := 13.0
var max_health := 20.0
var health := 20.0
var speed := 84.0
var damage := 10.0
var xp_value := 1
var elite := false
var body_color := Color(0.95, 0.29, 0.38)
var wobble_seed := 0.0


func setup(stage: int, is_elite: bool, seed_value: float) -> void:
	elite = is_elite
	wobble_seed = seed_value

	var stage_scale := float(stage)
	radius = 12.0 + minf(stage_scale * 0.35, 7.0)
	max_health = 15.0 + stage_scale * 5.2
	speed = 76.0 + minf(stage_scale * 3.1, 48.0)
	damage = 8.0 + stage_scale * 0.9
	xp_value = 1 + int(stage / 4)
	body_color = Color(0.95, 0.29, 0.38).lerp(Color(0.74, 0.22, 0.92), minf(stage_scale / 12.0, 0.75))

	if elite:
		radius *= 1.45
		max_health *= 3.6
		speed *= 0.84
		damage *= 1.45
		xp_value *= 5
		body_color = Color(1.0, 0.72, 0.24)

	health = max_health
	queue_redraw()


func tick(player_position: Vector2, delta: float) -> void:
	var direction := player_position - position
	if direction.length_squared() > 0.001:
		position += direction.normalized() * speed * delta
	queue_redraw()


func take_damage(amount: float) -> bool:
	health -= amount
	queue_redraw()
	return health <= 0.0


func _draw() -> void:
	var squish := sin(Time.get_ticks_msec() * 0.006 + wobble_seed) * 1.5
	draw_circle(Vector2(3, 5), radius + 1.5, Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, radius + squish, body_color)
	draw_circle(Vector2(-radius * 0.34, -radius * 0.18), radius * 0.16, Color(0.13, 0.03, 0.08))
	draw_circle(Vector2(radius * 0.34, -radius * 0.18), radius * 0.16, Color(0.13, 0.03, 0.08))

	if health < max_health:
		var width := radius * 2.2
		var y := -radius - 10.0
		draw_rect(Rect2(Vector2(-width * 0.5, y), Vector2(width, 4.0)), Color(0.08, 0.09, 0.13, 0.9))
		draw_rect(Rect2(Vector2(-width * 0.5, y), Vector2(width * maxf(health / max_health, 0.0), 4.0)), Color(0.35, 1.0, 0.51))
