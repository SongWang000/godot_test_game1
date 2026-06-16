extends Node2D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const XPGemScript = preload("res://scripts/xp_gem.gd")
const HudScript = preload("res://scripts/hud.gd")
const UpgradePanelScript = preload("res://scripts/upgrade_panel.gd")

var rng := RandomNumberGenerator.new()
var player = null
var camera: Camera2D
var hud = null
var upgrade_panel = null

var enemies: Array = []
var projectiles: Array = []
var gems: Array = []

var survival_time := 0.0
var enemy_spawn_timer := 0.0
var weapon_timer := 0.0
var aura_timer := 0.0
var aura_flash := 0.0
var level := 1
var xp := 0
var xp_to_next := 12
var kills := 0
var score := 0
var pending_level_ups := 0
var choosing_upgrade := false
var game_over := false

var stats: Dictionary = {
	"projectile_damage": 9.0,
	"projectile_speed": 560.0,
	"projectile_count": 1,
	"projectile_pierce": 0,
	"fire_interval": 0.58,
	"attack_range": 540.0,
	"aura_damage": 0.0,
	"aura_radius": 100.0,
	"aura_interval": 2.3
}

var upgrade_ranks := {}


func _ready() -> void:
	rng.randomize()
	create_runtime_nodes()
	restart_game()


func create_runtime_nodes() -> void:
	player = PlayerScript.new()
	player.name = "Player"
	player.z_index = 10
	player.died.connect(end_game)
	add_child(player)

	camera = Camera2D.new()
	camera.name = "Camera2D"
	camera.enabled = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)

	hud = HudScript.new()
	hud.restart_requested.connect(restart_game)
	add_child(hud)

	upgrade_panel = UpgradePanelScript.new()
	upgrade_panel.upgrade_selected.connect(apply_upgrade)
	add_child(upgrade_panel)


func restart_game() -> void:
	for node in enemies:
		node.queue_free()
	for node in projectiles:
		node.queue_free()
	for node in gems:
		node.queue_free()

	enemies.clear()
	projectiles.clear()
	gems.clear()
	upgrade_ranks.clear()

	survival_time = 0.0
	enemy_spawn_timer = 0.2
	weapon_timer = 0.25
	aura_timer = 1.0
	aura_flash = 0.0
	level = 1
	xp = 0
	xp_to_next = 12
	kills = 0
	score = 0
	pending_level_ups = 0
	choosing_upgrade = false
	game_over = false

	stats = {
		"projectile_damage": 9.0,
		"projectile_speed": 560.0,
		"projectile_count": 1,
		"projectile_pierce": 0,
		"fire_interval": 0.58,
		"attack_range": 540.0,
		"aura_damage": 0.0,
		"aura_radius": 100.0,
		"aura_interval": 2.3
	}

	player.reset()
	camera.position = player.position
	hud.hide_game_over()
	upgrade_panel.hide_panel()
	update_hud()


func _process(delta: float) -> void:
	if game_over:
		if Input.is_key_pressed(KEY_R):
			restart_game()
		return

	if choosing_upgrade:
		return

	survival_time += delta
	aura_flash = max(0.0, aura_flash - delta)

	var direction := read_move_vector()
	player.move_with_input(direction, delta)
	camera.position = player.position

	enemy_spawn_timer -= delta
	weapon_timer -= delta
	aura_timer -= delta

	if enemy_spawn_timer <= 0.0:
		spawn_wave()
		enemy_spawn_timer = max(0.23, 1.08 - survival_time / 210.0)

	if weapon_timer <= 0.0:
		fire_weapon()
		weapon_timer = stat_float("fire_interval")

	if stat_float("aura_damage") > 0.0 and aura_timer <= 0.0:
		pulse_aura()
		aura_timer = stat_float("aura_interval")

	update_enemies(delta)
	update_projectiles(delta)
	update_gems(delta)
	update_hud()
	queue_redraw()


func read_move_vector() -> Vector2:
	var x := 0.0
	var y := 0.0

	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		y += 1.0

	var joy := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	)
	if joy.length() > 0.25:
		x += joy.x
		y += joy.y

	var direction := Vector2(x, y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	return direction


func spawn_wave() -> void:
	if enemies.size() >= 260:
		return

	var stage := get_stage()
	var amount: int = mini(2 + mini(stage, 8) + int(survival_time / 55.0), 260 - enemies.size())

	for i in range(amount):
		var elite_chance: float = minf(0.02 + survival_time / 900.0, 0.16)
		spawn_enemy(stage, rng.randf() < elite_chance)


func spawn_enemy(stage: int, elite: bool) -> void:
	var enemy = EnemyScript.new()
	enemy.z_index = 5
	enemy.setup(stage, elite, rng.randf_range(0.0, TAU))

	var view_size := get_viewport_rect().size
	var distance: float = maxf(view_size.x, view_size.y) * 0.62 + rng.randf_range(80.0, 210.0)
	var angle := rng.randf_range(0.0, TAU)
	enemy.position = player.position + Vector2.from_angle(angle) * distance

	enemies.append(enemy)
	add_child(enemy)


func fire_weapon() -> void:
	var target = get_closest_enemy()
	if target == null:
		return

	var base_direction: Vector2 = target.position - player.position
	if base_direction.length_squared() < 0.001:
		base_direction = Vector2.RIGHT
	base_direction = base_direction.normalized()

	var count: int = stat_int("projectile_count")
	for i in range(count):
		var spread := (float(i) - (float(count) - 1.0) * 0.5) * 0.18
		spawn_projectile(base_direction.rotated(spread))


func spawn_projectile(direction: Vector2) -> void:
	var projectile = ProjectileScript.new()
	projectile.z_index = 7
	projectile.setup(
		player.position + direction * 18.0,
		direction,
		stat_float("projectile_speed"),
		stat_float("projectile_damage"),
		stat_int("projectile_pierce")
	)
	projectile.lifetime = maxf(1.1, stat_float("attack_range") / stat_float("projectile_speed") + 0.25)
	projectiles.append(projectile)
	add_child(projectile)


func get_closest_enemy():
	var best_enemy = null
	var attack_range := stat_float("attack_range")
	var best_distance: float = attack_range * attack_range

	for enemy in enemies:
		var distance: float = player.position.distance_squared_to(enemy.position)
		if distance < best_distance:
			best_distance = distance
			best_enemy = enemy

	return best_enemy


func pulse_aura() -> void:
	aura_flash = 0.28
	for enemy in enemies.duplicate():
		var radius_sum: float = stat_float("aura_radius") + enemy.radius
		if player.position.distance_squared_to(enemy.position) <= radius_sum * radius_sum:
			if enemy.take_damage(stat_float("aura_damage")):
				kill_enemy(enemy)


func update_enemies(delta: float) -> void:
	for enemy in enemies.duplicate():
		enemy.tick(player.position, delta)
		var touch_radius: float = enemy.radius + player.radius
		if player.position.distance_squared_to(enemy.position) <= touch_radius * touch_radius:
			player.apply_damage(enemy.damage)


func update_projectiles(delta: float) -> void:
	for projectile in projectiles.duplicate():
		var alive: bool = projectile.tick(delta)

		if alive:
			for enemy in enemies.duplicate():
				if not is_instance_valid(enemy):
					continue

				var enemy_id: int = int(enemy.get_instance_id())
				if not projectile.can_hit(enemy_id):
					continue

				var hit_radius: float = projectile.radius + enemy.radius
				if projectile.position.distance_squared_to(enemy.position) <= hit_radius * hit_radius:
					if enemy.take_damage(projectile.damage):
						kill_enemy(enemy)

					if projectile.register_hit(enemy_id):
						alive = false
						break

		if not alive:
			projectiles.erase(projectile)
			projectile.queue_free()


func update_gems(delta: float) -> void:
	for gem in gems.duplicate():
		gem.tick(delta, player.position, player.magnet_radius)
		var collect_radius: float = player.pickup_radius + gem.radius
		if player.position.distance_squared_to(gem.position) <= collect_radius * collect_radius:
			add_xp(gem.value)
			gems.erase(gem)
			gem.queue_free()


func kill_enemy(enemy) -> void:
	if not enemies.has(enemy):
		return

	enemies.erase(enemy)
	kills += 1
	score += enemy.xp_value * 10
	spawn_xp(enemy.position, enemy.xp_value)
	enemy.queue_free()


func spawn_xp(drop_position: Vector2, value: int) -> void:
	var gem = XPGemScript.new()
	gem.z_index = 3
	gem.setup(drop_position, value)
	gems.append(gem)
	add_child(gem)


func add_xp(amount: int) -> void:
	xp += amount
	score += amount

	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = int(round(float(xp_to_next) * 1.22 + 6.0))
		pending_level_ups += 1

	if pending_level_ups > 0 and not choosing_upgrade:
		show_upgrade_choices()


func show_upgrade_choices() -> void:
	choosing_upgrade = true
	upgrade_panel.show_choices(make_upgrade_choices(), level)


func make_upgrade_choices() -> Array:
	var pool := []
	add_upgrade_option(pool, "damage", "Sharper Bolts", "+4 projectile damage.", 8)
	add_upgrade_option(pool, "rate", "Quick Casting", "Fire bolts faster.", 8)
	add_upgrade_option(pool, "speed", "Fleet Step", "+22 movement speed.", 5)
	add_upgrade_option(pool, "spread", "Split Shot", "Fire one extra bolt.", 5)
	add_upgrade_option(pool, "pierce", "Piercing Sigil", "Bolts pass through one more enemy.", 4)
	add_upgrade_option(pool, "range", "Long Aim", "+70 targeting range.", 5)
	add_upgrade_option(pool, "magnet", "Gem Magnet", "Pull experience gems from farther away.", 5)
	add_upgrade_option(pool, "health", "Iron Heart", "+24 max health and heal.", 5)
	add_upgrade_option(pool, "regen", "Moonwell", "Slowly regenerate health.", 4)
	add_upgrade_option(pool, "aura", "Dawn Ring", "Unlock or improve a periodic damage aura.", 6)

	pool.shuffle()
	return pool.slice(0, min(3, pool.size()))


func add_upgrade_option(pool: Array, id: String, title: String, description: String, max_rank: int) -> void:
	var current_rank := int(upgrade_ranks.get(id, 0))
	if current_rank >= max_rank:
		return

	pool.append({
		"id": id,
		"title": title,
		"description": description,
		"next_rank": current_rank + 1,
		"max_rank": max_rank
	})


func apply_upgrade(upgrade: Dictionary) -> void:
	var id := String(upgrade["id"])
	upgrade_ranks[id] = int(upgrade_ranks.get(id, 0)) + 1

	match id:
		"damage":
			stats["projectile_damage"] = stat_float("projectile_damage") + 4.0
		"rate":
			stats["fire_interval"] = maxf(0.16, stat_float("fire_interval") * 0.86)
		"speed":
			player.speed += 22.0
		"spread":
			stats["projectile_count"] = mini(stat_int("projectile_count") + 1, 6)
		"pierce":
			stats["projectile_pierce"] = mini(stat_int("projectile_pierce") + 1, 5)
		"range":
			stats["attack_range"] = stat_float("attack_range") + 70.0
		"magnet":
			player.magnet_radius += 75.0
		"health":
			player.max_health += 24.0
			player.heal(24.0)
		"regen":
			player.regen += 0.32
		"aura":
			if stat_float("aura_damage") <= 0.0:
				stats["aura_damage"] = 7.0
			else:
				stats["aura_damage"] = stat_float("aura_damage") + 4.0
			stats["aura_radius"] = stat_float("aura_radius") + 20.0
			stats["aura_interval"] = maxf(1.15, stat_float("aura_interval") * 0.9)

	pending_level_ups -= 1
	if pending_level_ups > 0:
		upgrade_panel.show_choices(make_upgrade_choices(), level)
	else:
		choosing_upgrade = false
		upgrade_panel.hide_panel()

	update_hud()


func get_stage() -> int:
	return 1 + int(survival_time / 30.0)


func end_game() -> void:
	if game_over:
		return
	game_over = true
	hud.show_game_over({
		"time": survival_time,
		"level": level,
		"kills": kills,
		"score": score
	})


func update_hud() -> void:
	hud.update_state({
		"time": survival_time,
		"health": player.health,
		"max_health": player.max_health,
		"level": level,
		"xp": xp,
		"xp_to_next": xp_to_next,
		"kills": kills,
		"score": score,
		"enemy_count": enemies.size(),
		"projectile_count": stat_int("projectile_count"),
		"projectile_damage": int(stat_float("projectile_damage")),
		"projectile_pierce": stat_int("projectile_pierce")
	})


func stat_float(key: String) -> float:
	return float(stats.get(key, 0.0))


func stat_int(key: String) -> int:
	return int(stats.get(key, 0))


func _draw() -> void:
	if player == null:
		return

	var view := get_viewport_rect().size
	var top_left: Vector2 = player.position - view * 0.75
	draw_rect(Rect2(top_left, view * 1.5), Color(0.06, 0.07, 0.11))

	var grid_size := 96.0
	var start_x: float = floor(top_left.x / grid_size) * grid_size
	var start_y: float = floor(top_left.y / grid_size) * grid_size
	var end_x: float = top_left.x + view.x * 1.5
	var end_y: float = top_left.y + view.y * 1.5
	var grid_color := Color(0.18, 0.22, 0.32, 0.32)

	var x: float = start_x
	while x <= end_x:
		draw_line(Vector2(x, start_y), Vector2(x, end_y), grid_color, 1.0)
		x += grid_size

	var y: float = start_y
	while y <= end_y:
		draw_line(Vector2(start_x, y), Vector2(end_x, y), grid_color, 1.0)
		y += grid_size

	if stat_float("aura_damage") > 0.0:
		var aura_alpha := 0.08 + aura_flash * 0.45
		draw_circle(player.position, stat_float("aura_radius"), Color(0.45, 0.82, 1.0, aura_alpha))
		draw_arc(player.position, stat_float("aura_radius"), 0.0, TAU, 96, Color(0.65, 0.92, 1.0, 0.38), 2.0)
