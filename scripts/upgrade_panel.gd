extends CanvasLayer
class_name SurvivorUpgradePanel

signal upgrade_selected(upgrade: Dictionary)

var buttons: Array[Button] = []
var title_label: Label


func _ready() -> void:
	layer = 20
	visible = false

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -210
	panel.offset_bottom = 210
	root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	margin.add_child(stack)

	title_label = Label.new()
	title_label.text = "Choose an Upgrade"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 28)
	stack.add_child(title_label)

	for i in range(3):
		var button := Button.new()
		button.custom_minimum_size = Vector2(600, 86)
		button.text = ""
		button.pressed.connect(_on_button_pressed.bind(button))
		buttons.append(button)
		stack.add_child(button)


func show_choices(choices: Array, level: int) -> void:
	title_label.text = "Level %d - Choose an Upgrade" % level
	visible = true

	for i in range(buttons.size()):
		var button := buttons[i]
		if i < choices.size():
			var choice: Dictionary = choices[i]
			button.visible = true
			button.disabled = false
			button.set_meta("upgrade", choice)
			button.text = "%s\n%s\nRank %d / %d" % [
				choice["title"],
				choice["description"],
				choice["next_rank"],
				choice["max_rank"]
			]
		else:
			button.visible = false


func hide_panel() -> void:
	visible = false


func _on_button_pressed(button: Button) -> void:
	if button.has_meta("upgrade"):
		upgrade_selected.emit(button.get_meta("upgrade"))
