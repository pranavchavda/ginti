class_name StoryUI
extends CanvasLayer
## Subtitles, choices, objectives, title cards and the notebook page.

signal tapped
signal picked(index: int)

var font: Font
var bars: Array[ColorRect] = []
var fade: ColorRect
var speaker: Label
var hindi: Label
var english: Label
var choices: VBoxContainer
var objective: Label
var note: Label
var cash: Label
var meter: ProgressBar
var big: Label
var small: Label
var page: Control
var count := 0

func _init(f: Font) -> void:
	font = f
	layer = 5

func _ready() -> void:
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.anchor_right = 1.0
		b.anchor_top = 0.0 if top else 1.0
		b.anchor_bottom = b.anchor_top
		add_child(b)
		bars.append(b)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_left = 260
	box.offset_right = -260
	box.offset_bottom = -90
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	speaker = _label(box, 17, Color("e8b23a"))
	english = _label(box, 27, Color("fbf6ea"))
	hindi = _label(box, 18, Color("cfc4ac"))
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 6)
	box.add_child(choices)
	var left := VBoxContainer.new()
	left.position = Vector2(28, 24)
	add_child(left)
	objective = _label(left, 22, Color("fbf6ea"), false)
	note = _label(left, 17, Color("e8b23a"), false)
	meter = ProgressBar.new()
	meter.custom_minimum_size = Vector2(220, 8)
	meter.show_percentage = false
	meter.max_value = 1.0
	for s in [["background", Color(0, 0, 0, 0.45)], ["fill", Color("d2432c")]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = s[1]
		meter.add_theme_stylebox_override(s[0], sb)
	left.add_child(meter)
	meter.visible = false
	cash = _label(self, 26, Color("f0d48a"), false)
	cash.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 26)
	cash.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	page = NotebookPage.new()
	page.font = font
	page.visible = false
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(page)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	var mid := VBoxContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	mid.offset_top = 120
	mid.custom_minimum_size.x = 1100
	mid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(mid)
	big = _label(mid, 92, Color("e8b23a"))
	small = _label(mid, 24, Color("fbf6ea"))

func _label(parent: Node, size: int, col: Color, centred := true) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", maxi(5, size / 5))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	if centred:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if size < 40 else TextServer.AUTOWRAP_OFF
	parent.add_child(l)
	return l

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var n: int = e.physical_keycode - KEY_1
		if n >= 0 and n < count:
			picked.emit(n)
		elif e.physical_keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
			tapped.emit()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()

func letterbox(on: bool) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(bars[0], "offset_bottom", 74.0 if on else 0.0, 0.35)
	t.tween_property(bars[1], "offset_top", -74.0 if on else 0.0, 0.35)

func line(who: String, text: String, original := "") -> void:
	speaker.text = who
	english.text = text
	hindi.text = original

func clear() -> void:
	line("", "")
	count = 0
	for c in choices.get_children():
		c.queue_free()

func offer(options: Array) -> void:
	count = options.size()
	for i in options.size():
		_label(choices, 23, Color("fbf6ea")).text = "%d    %s" % [i + 1, options[i]]

func title(a: String, b: String) -> void:
	big.text = a
	small.text = b
	big.modulate.a = 0.0
	small.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(big, "modulate:a", 1.0, 0.7)
	t.tween_property(small, "modulate:a", 1.0, 1.1)

func untitle() -> void:
	var t := create_tween().set_parallel()
	t.tween_property(big, "modulate:a", 0.0, 0.7)
	t.tween_property(small, "modulate:a", 0.0, 0.7)

func dark(to: float, seconds := 0.6) -> void:
	await create_tween().tween_property(fade, "color:a", to, seconds).finished

class NotebookPage extends Control:
	var font: Font
	var rows := []          # [name, amount]

	func _draw() -> void:
		var s := Vector2(560, 470)
		var o := -s * 0.5 - Vector2(0, 60)
		draw_rect(Rect2(o - Vector2(26, 14), s + Vector2(40, 28)), Color("6e1512"))
		draw_rect(Rect2(o, s), Color("efe4c4"))
		for i in 12:
			draw_line(o + Vector2(0, 62 + i * 34), o + Vector2(s.x, 62 + i * 34), Color("9fb2c4"), 1.0)
		for x in [70.0, 400.0]:
			draw_line(o + Vector2(x, 0), o + Vector2(x, s.y), Color("c4685c"), 1.5)
		var total := 0
		for i in rows.size():
			var y := 90.0 + i * 68.0
			_ink(str(i + 1), o + Vector2(32, y))
			_ink(rows[i][0], o + Vector2(88, y))
			_ink(str(rows[i][1]), o + Vector2(440, y))
			total += rows[i][1]
		_ink(str(total), o + Vector2(440, 90 + rows.size() * 68))

	## Numbers are written digit by digit so each 7 can carry its bar.
	func _ink(text: String, at: Vector2) -> void:
		var x := at.x
		for c in text:
			draw_string(font, Vector2(x, at.y), c, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("1c2c6b"))
			var w := font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			if c == "7":
				draw_line(Vector2(x + 1, at.y - 11), Vector2(x + w - 1, at.y - 13), Color("1c2c6b"), 2.6, true)
			x += w
