extends CanvasLayer
class_name SurvivorHud

signal restart_requested

var time_label: Label
var health_label: Label
var health_bar: ProgressBar
var stats_label: Label
var weapon_label: Label
var xp_bar: ProgressBar
var xp_label: Label
var game_over_panel: PanelContainer
var game_over_stats: Label


func _ready() -> void:
	layer = 10

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(300, 150)
	root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	margin.add_child(stack)

	time_label = Label.new()
	time_label.text = "00:00"
	time_label.add_theme_font_size_override("font_size", 24)
	stack.add_child(time_label)

	health_label = Label.new()
	health_label.text = "HP"
	stack.add_child(health_label)

	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(270, 18)
	health_bar.show_percentage = false
	stack.add_child(health_bar)

	stats_label = Label.new()
	stats_label.text = "Lv 1  Kills 0"
	stack.add_child(stats_label)

	weapon_label = Label.new()
	weapon_label.text = "Bolt"
	stack.add_child(weapon_label)

	xp_bar = ProgressBar.new()
	xp_bar.anchor_left = 0.5
	xp_bar.anchor_right = 0.5
	xp_bar.offset_left = -290
	xp_bar.offset_right = 290
	xp_bar.offset_top = 18
	xp_bar.offset_bottom = 38
	xp_bar.show_percentage = false
	root.add_child(xp_bar)

	xp_label = Label.new()
	xp_label.anchor_left = 0.5
	xp_label.anchor_right = 0.5
	xp_label.offset_left = -290
	xp_label.offset_right = 290
	xp_label.offset_top = 39
	xp_label.offset_bottom = 63
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(xp_label)

	game_over_panel = PanelContainer.new()
	game_over_panel.anchor_left = 0.5
	game_over_panel.anchor_right = 0.5
	game_over_panel.anchor_top = 0.5
	game_over_panel.anchor_bottom = 0.5
	game_over_panel.offset_left = -190
	game_over_panel.offset_right = 190
	game_over_panel.offset_top = -118
	game_over_panel.offset_bottom = 118
	game_over_panel.visible = false
	root.add_child(game_over_panel)

	var over_margin := MarginContainer.new()
	over_margin.add_theme_constant_override("margin_left", 18)
	over_margin.add_theme_constant_override("margin_top", 16)
	over_margin.add_theme_constant_override("margin_right", 18)
	over_margin.add_theme_constant_override("margin_bottom", 16)
	game_over_panel.add_child(over_margin)

	var over_stack := VBoxContainer.new()
	over_stack.add_theme_constant_override("separation", 10)
	over_margin.add_child(over_stack)

	var title := Label.new()
	title.text = "Run Ended"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	over_stack.add_child(title)

	game_over_stats = Label.new()
	game_over_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_stack.add_child(game_over_stats)

	var restart_button := Button.new()
	restart_button.text = "Restart"
	restart_button.custom_minimum_size = Vector2(220, 42)
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	over_stack.add_child(restart_button)


func update_state(data: Dictionary) -> void:
	time_label.text = format_time(float(data["time"]))
	health_label.text = "HP %d / %d" % [int(ceil(float(data["health"]))), int(data["max_health"])]
	health_bar.max_value = float(data["max_health"])
	health_bar.value = maxf(float(data["health"]), 0.0)
	stats_label.text = "Lv %d  Kills %d  Score %d  Enemies %d" % [
		data["level"],
		data["kills"],
		data["score"],
		data["enemy_count"]
	]
	weapon_label.text = "Bolts x%d  Damage %d  Pierce %d" % [
		data["projectile_count"],
		data["projectile_damage"],
		data["projectile_pierce"]
	]
	xp_bar.max_value = float(data["xp_to_next"])
	xp_bar.value = float(data["xp"])
	xp_label.text = "XP %d / %d" % [data["xp"], data["xp_to_next"]]


func show_game_over(data: Dictionary) -> void:
	game_over_panel.visible = true
	game_over_stats.text = "%s\nLevel %d\nKills %d\nScore %d" % [
		format_time(float(data["time"])),
		data["level"],
		data["kills"],
		data["score"]
	]


func hide_game_over() -> void:
	game_over_panel.visible = false


func format_time(seconds: float) -> String:
	var total := int(seconds)
	var minutes := int(total / 60)
	var secs := total % 60
	return "%02d:%02d" % [minutes, secs]
