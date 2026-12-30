class_name Hud
extends CanvasLayer
## All on-screen text and menus, built in code.

signal menu_chosen(action: String, value: int)

const GOLD := Color("e8c26a")
const IVORY := Color("f6eedc")
const INK := Color(0.05, 0.045, 0.09, 0.82)

var _root := Control.new()
var _subtitle: PanelContainer
var _speaker: Label
var _text: Label
var _citation: Label
var _objective: Label
var _prompt: Label
var _hold: ProgressBar
var _health: ProgressBar
var _weapons: Label
var _bosses: VBoxContainer
var _clock: Label
var _crosshair: Label
var _fade: ColorRect
var _card: VBoxContainer
var _card_kanda: Label
var _card_title: Label
var _card_source: Label
var _menu: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _make_theme()
	add_child(_root)
	_build_play_ui()
	_build_cards()


func _make_theme() -> Theme:
	var theme := Theme.new()
	var font: FontFile = load("res://assets/fonts/NotoSerif-Regular.ttf")
	font.fallbacks = [load("res://assets/fonts/NotoSerifDevanagari-Regular.ttf")]
	theme.default_font = font
	theme.default_font_size = 28
	theme.set_color("font_color", "Label", IVORY)
	var panel := _box(INK, 10)
	panel.content_margin_left = 36
	panel.content_margin_right = 36
	panel.content_margin_top = 20
	panel.content_margin_bottom = 20
	theme.set_stylebox("panel", "PanelContainer", panel)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := _box(Color(1, 1, 1, 0.0 if state in ["normal", "disabled"] else 0.1), 6)
		if state in ["hover", "focus"]:
			box.border_width_left = 4
			box.border_color = GOLD
		box.content_margin_left = 24
		box.content_margin_right = 24
		box.content_margin_top = 10
		box.content_margin_bottom = 10
		theme.set_stylebox(state, "Button", box)
	theme.set_color("font_color", "Button", IVORY)
	for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		theme.set_color(state, "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", Color(IVORY, 0.35))
	theme.set_stylebox("background", "ProgressBar", _box(Color(0, 0, 0, 0.6), 4))
	theme.set_stylebox("fill", "ProgressBar", _box(GOLD, 4))
	return theme


func _box(color: Color, corner: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(corner)
	return box


func _label(size: int, color := IVORY, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## A dark plate that hugs the text, so it reads over any scenery.
func _back(label: Label) -> void:
	var box := _box(Color(0.03, 0.025, 0.07, 0.72), 6)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 6
	box.content_margin_bottom = 8
	label.add_theme_stylebox_override("normal", box)


func _place(node: Control, left: float, top: float, right: float, bottom: float) -> void:
	node.anchor_left = left
	node.anchor_top = top
	node.anchor_right = right
	node.anchor_bottom = bottom
	_root.add_child(node)


func _bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 14
	bar.add_theme_stylebox_override("fill", _box(color, 4))
	return bar


func _build_play_ui() -> void:
	_objective = _label(28, GOLD)
	_back(_objective)
	_place(_objective, 0.02, 0.035, 0.02, 0.035)
	_bosses = VBoxContainer.new()
	_place(_bosses, 0.32, 0.12, 0.68, 0.3)
	_clock = _label(34, IVORY, HORIZONTAL_ALIGNMENT_RIGHT)
	_place(_clock, 0.7, 0.04, 0.97, 0.1)
	_health = _bar(Color("b8433a"))
	_place(_health, 0.03, 0.94, 0.24, 0.955)
	_weapons = _label(24)
	_place(_weapons, 0.03, 0.885, 0.6, 0.93)
	_crosshair = _label(34, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_crosshair.text = "+"
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(_crosshair, 0.45, 0.45, 0.55, 0.55)
	_prompt = _label(30, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_back(_prompt)
	_prompt.visible = false
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_place(_prompt, 0.5, 0.67, 0.5, 0.67)
	_hold = _bar(GOLD)
	_place(_hold, 0.4, 0.735, 0.6, 0.75)

	_subtitle = PanelContainer.new()
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_place(_subtitle, 0.2, 0.93, 0.8, 0.93)
	var column := VBoxContainer.new()
	_subtitle.add_child(column)
	_speaker = _label(26, GOLD)
	_text = _label(32)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_citation = _label(21, Color(GOLD, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	for label: Label in [_speaker, _text, _citation]:
		column.add_child(label)
	clear_play()


func _build_cards() -> void:
	_fade = ColorRect.new()
	_fade.color = Color("08060f")
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_fade, 0, 0, 1, 1)
	_card = VBoxContainer.new()
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.modulate.a = 0.0
	_place(_card, 0.1, 0.3, 0.9, 0.7)
	_card_kanda = _label(30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_card_title = _label(68, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_source = _label(24, Color(IVORY, 0.65), HORIZONTAL_ALIGNMENT_CENTER)
	for label: Label in [_card_kanda, _card_title, _card_source]:
		_card.add_child(label)


func clear_play() -> void:
	hide_line()
	set_objective("")
	set_prompt("")
	set_hold(-1.0)
	fight_ui(false)


func show_line(speaker: String, text: String, citation: String) -> void:
	_speaker.text = speaker
	_speaker.visible = speaker != ""
	_text.text = text
	_citation.text = citation
	_subtitle.visible = true
	# Collapse first so that the panel shrinks back for a shorter line.
	_subtitle.offset_top = 0
	_subtitle.offset_bottom = 0


func hide_line() -> void:
	_subtitle.visible = false


func hide_line_if(text: String) -> void:
	if _text.text == text:
		hide_line()


func set_objective(text: String) -> void:
	_objective.text = text
	_objective.visible = text != ""
	_objective.size = Vector2.ZERO


func set_prompt(text: String) -> void:
	if _prompt.text == text:
		return
	_prompt.text = text
	_prompt.visible = text != ""
	# Shrink back round a shorter text, still centred.
	_prompt.offset_left = 0
	_prompt.offset_right = 0


func set_hold(ratio: float) -> void:
	_hold.visible = ratio >= 0.0
	_hold.value = ratio * 100.0


func fight_ui(on: bool) -> void:
	for node: CanvasItem in [_health, _weapons, _bosses, _clock, _crosshair]:
		node.visible = on


func set_health(ratio: float) -> void:
	_health.value = ratio * 100.0


func fight_status(data: Dictionary) -> void:
	var names: PackedStringArray = []
	for weapon: String in data.get("weapons", []):
		names.append("[ %s ]" % weapon.capitalize() if weapon == data.get("weapon", "") else weapon.capitalize())
	_weapons.text = "   ".join(names)
	var bosses: Array = data.get("bosses", [])
	while _bosses.get_child_count() < bosses.size():
		var column := VBoxContainer.new()
		column.add_child(_label(26, IVORY, HORIZONTAL_ALIGNMENT_CENTER))
		column.add_child(_bar(GOLD))
		_bosses.add_child(column)
	for i in _bosses.get_child_count():
		var column := _bosses.get_child(i)
		column.visible = i < bosses.size()
		if column.visible:
			(column.get_child(0) as Label).text = str(bosses[i]["name"])
			(column.get_child(1) as ProgressBar).value = 100.0 * float(bosses[i]["hp"]) / maxf(1.0, float(bosses[i]["max"]))
	var seconds := float(data.get("seconds_left", -1.0))
	var remaining := int(data.get("remaining", 0))
	_clock.text = "%d:%02d" % [int(seconds) / 60, int(seconds) % 60] if seconds >= 0.0 else ("%d remain" % remaining if remaining > 1 else "")


func fade(to: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", to, seconds)
	await tween.finished


func title_card(kanda: String, title: String, source: String, seconds: float) -> void:
	_card_kanda.text = kanda
	_card_title.text = title
	_card_source.text = source
	var tween := create_tween()
	tween.tween_property(_card, "modulate:a", 1.0, seconds * 0.25)
	tween.tween_interval(seconds * 0.5)
	tween.tween_property(_card, "modulate:a", 0.0, seconds * 0.25)
	await tween.finished


func close_menu() -> void:
	if _menu:
		_menu.queue_free()
		_menu = null


## entries: [{label, action, value, disabled}]
func open_menu(heading: String, subheading: String, entries: Array[Dictionary], dim := 0.55) -> void:
	close_menu()
	_menu = ColorRect.new()
	(_menu as ColorRect).color = Color(0.03, 0.025, 0.07, dim)
	_place(_menu, 0, 0, 1, 1)
	# A darker left side keeps the text readable over bright scenery.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.03, 0.025, 0.07, 0.9))
	gradient.set_color(1, Color(0.03, 0.025, 0.07, 0.0))
	var shade := TextureRect.new()
	shade.texture = GradientTexture2D.new()
	(shade.texture as GradientTexture2D).gradient = gradient
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.anchor_right = 0.75
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.anchor_left = 0.08
	column.anchor_top = 0.14
	column.anchor_right = 0.6
	column.anchor_bottom = 0.92
	column.add_theme_constant_override("separation", 12)
	_menu.add_child(column)
	var title := _label(76, GOLD)
	title.text = heading
	column.add_child(title)
	var under := _label(26, Color(IVORY, 0.8))
	under.text = subheading
	under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(under)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var focused := false
	for entry in entries:
		var button := Button.new()
		button.text = entry["label"]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = entry.get("disabled", false)
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		button.pressed.connect(func() -> void: menu_chosen.emit(entry["action"], int(entry.get("value", 0))))
		list.add_child(button)
		if not focused and not button.disabled:
			button.grab_focus()
			focused = true
