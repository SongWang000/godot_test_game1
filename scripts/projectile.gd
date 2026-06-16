extends Node2D
class_name SurvivorProjectile

var radius := 5.5
var velocity := Vector2.ZERO
var damage := 8.0
var lifetime := 1.5
var pierce := 0
var hits := 0
var hit_ids := {}


func setup(start_position: Vector2, direction: Vector2, projectile_speed: float, hit_damage: float, pierce_count: int) -> void:
	position = start_position
	velocity = direction.normalized() * projectile_speed
	damage = hit_damage
	pierce = pierce_count
	hits = 0
	hit_ids.clear()
	rotation = velocity.angle()
	queue_redraw()


func tick(delta: float) -> bool:
	position += velocity * delta
	lifetime -= delta
	queue_redraw()
	return lifetime > 0.0


func can_hit(enemy_id: int) -> bool:
	return not hit_ids.has(enemy_id)


func register_hit(enemy_id: int) -> bool:
	hit_ids[enemy_id] = true
	hits += 1
	return hits >= pierce + 1


func _draw() -> void:
	draw_circle(Vector2(2, 2), radius + 1.0, Color(0, 0, 0, 0.22))
	draw_circle(Vector2.ZERO, radius, Color(0.92, 0.96, 1.0))
	draw_line(Vector2(-radius * 2.4, 0), Vector2(-radius * 0.5, 0), Color(0.48, 0.82, 1.0, 0.85), 4.0)
