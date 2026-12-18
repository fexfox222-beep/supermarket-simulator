class_name UI
extends CanvasLayer
## الواجهة: شريط علوي، قايمة سفلية، ونوافذ منبثقة.

const NAVY := Color("1b2a49")
const TEAL := Color("14b88a")
const AMBER := Color("f59e0b")
const CORAL := Color("ef4444")
const BLUE := Color("3b82f6")
const PURPLE := Color("8b5cf6")
const CREAM := Color("fff8e7")
const INK := Color("22304d")
const GREY := Color("8793a8")
const LINE := Color("e4e8f0")

const DOCK := [
	["market", "السوق", "cart", Color("f97316")],
	["stock", "المخزن", "box", Color("8b5cf6")],
	["staff", "الموظفين", "people", Color("3b82f6")],
	["shop", "المحل", "store", Color("14b88a")],
	["branches", "الفروع", "branch", Color("ec4899")],
	["compete", "المنافسة", "chart", Color("eab308")],
	["more", "المزيد", "gear", Color("64748b")],
]
const TITLES := {"market": "سوق الجملة", "stock": "المخزن والأسعار", "staff": "الموظفين", "shop": "تطوير المحل",
	"branches": "فروعك", "compete": "المنافسة والإحصائيات", "more": "المزيد", "fixture": "الرف"}
const DEFAULT_SUB := {"market": "all", "stock": "stock", "shop": "expand", "compete": "rank", "more": "ach"}

var game
var sfx: Sfx
var root: Control

var money_label: Label
var day_label: Label
var event_label: Label
var clock_icon: Icon
var level_label: Label
var xp_bar: ProgressBar
var share_label: Label
var speed_button: Button
var shown_money := 0.0
var toast_box: PanelContainer
var toast_label: Label
var toast_tween: Tween
var banner_box: PanelContainer
var banner_title: Label
var banner_text: Label
var banner_tween: Tween
var serve_button: Button
var dock_buttons := {}

var modal: Control
var win: PanelContainer
var win_title: Label
var tab_scroll: ScrollContainer
var tab_row: HBoxContainer
var scroll: ScrollContainer
var list: VBoxContainer
var footer: VBoxContainer
var tab := ""
var sub := ""
var fixture := -1
var picking := -1
var buttons: Array = []
var cart_label: Label
var order_button: Button
var dialog_layer: Control
var dialog_box: VBoxContainer

# ---------- أدوات الشكل ----------
func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

func sbox(color: Color, radius := 20, border := Color(0, 0, 0, 0), bw := 0, shadow := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(12)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.28)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, 4)
	return s

func make_button(text: String, color: Color, height := 64, font := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.65))
	b.add_theme_color_override("font_outline_color", color.darkened(0.5))
	b.add_theme_constant_override("outline_size", 4)
	for state in ["normal", "hover"]:
		var n := sbox(color, 18)
		n.border_width_bottom = 6
		n.border_color = color.darkened(0.3)
		b.add_theme_stylebox_override(state, n)
	var pressed := sbox(color.darkened(0.15), 18)
	pressed.border_width_bottom = 2
	pressed.border_color = color.darkened(0.3)
	b.add_theme_stylebox_override("pressed", pressed)
	var off := sbox(Color("b8c0cf"), 18)
	off.border_width_bottom = 6
	off.border_color = Color("98a1b3")
	b.add_theme_stylebox_override("disabled", off)
	b.button_down.connect(func():
		sfx.play("click")
		b.pivot_offset = b.size / 2.0
		create_tween().tween_property(b, "scale", Vector2(0.94, 0.94), 0.06))
	b.button_up.connect(func():
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_BACK))
	return b

func make_label(parent: Node, text: String, size := 24, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if parent is VBoxContainer or parent is PanelContainer:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func make_bar(parent: Node, value: float, max_value: float, color: Color, height := 20) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = maxf(max_value, 0.001)
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.add_theme_stylebox_override("background", sbox(Color("dde3ee"), 10))
	bar.add_theme_stylebox_override("fill", sbox(color, 10))
	parent.add_child(bar)
	return bar

func card(parent: Node, color := Color.WHITE, border := LINE) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(color, 20, border, 2))
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return v

func section(text: String) -> void:
	var l := make_label(list, text, 26, PURPLE)
	l.add_theme_font_size_override("font_size", 26)

## سطر: أيقونة + عنوان + وصف + أزرار. بيرجع الصندوق اللي فيه الكلام.
func item_row(icon_kind: String, icon_color: Color, title: String, subtitle := "", actions: Array = []) -> VBoxContainer:
	var inner := card(list)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	inner.add_child(line)
	line.add_child(Icon.make(icon_kind, icon_color, 58))
	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 2)
	line.add_child(text_box)
	make_label(text_box, title, 25, INK)
	if subtitle != "":
		make_label(text_box, subtitle, 20, GREY)
	for a in actions:
		line.add_child(a)
	return inner

## زرار شراء: بيتقفل لو الفلوس مش كفاية.
func buy_button(text: String, price: int, color: Color, callback: Callable, width := 190) -> Button:
	var b := make_button(text, color, 66, 23)
	b.custom_minimum_size.x = width
	b.pressed.connect(func():
		callback.call()
		refresh())
	if price > 0:
		buttons.append([b, price])
	return b

func tabs(items: Array, current: String, setter: Callable) -> void:
	for child in tab_row.get_children():
		tab_row.remove_child(child)
		child.queue_free()
	tab_scroll.visible = items.size() > 0
	for item in items:
		var key: String = item[0]
		var b := make_button(item[1], TEAL if key == current else Color("94a3b8"), 54, 22)
		b.pressed.connect(func():
			setter.call(key)
			refresh())
		tab_row.add_child(b)

func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

# ---------- بناء الواجهة ----------
func _ready() -> void:
	modal = null
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = load("res://fonts/DejaVuSans-Bold.ttf")
	theme.default_font_size = 24
	root.theme = theme
	add_child(root)
	_hud()
	_bottom()
	_window()
	_overlays()

func _hud() -> void:
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 34
	top.offset_left = 12
	top.offset_right = -12
	top.add_theme_constant_override("separation", 8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	top.add_child(row)
	var money_box := PanelContainer.new()
	money_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money_box.add_theme_stylebox_override("panel", sbox(NAVY, 28, Color(1, 1, 1, 0.3), 2, 8))
	row.add_child(money_box)
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 10)
	money_box.add_child(mh)
	mh.add_child(Icon.make("coin", AMBER, 44))
	money_label = make_label(mh, "0", 32, Color.WHITE)
	money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var day_box := PanelContainer.new()
	day_box.add_theme_stylebox_override("panel", sbox(NAVY, 28, Color(1, 1, 1, 0.3), 2, 8))
	row.add_child(day_box)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", -4)
	day_box.add_child(dv)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	dv.add_child(dh)
	clock_icon = Icon.make("sun", AMBER, 34)
	dh.add_child(clock_icon)
	day_label = make_label(dh, "", 24, Color.WHITE)
	event_label = make_label(dv, "", 17, Color("ffd479"))
	speed_button = make_button("x1", AMBER, 58, 24)
	speed_button.custom_minimum_size.x = 84
	speed_button.pressed.connect(func():
		var next: int = game.speed % 3 + 1
		game.set_speed(next)
		speed_button.text = "x%d" % next)
	row.add_child(speed_button)
	var level_box := PanelContainer.new()
	level_box.add_theme_stylebox_override("panel", sbox(Color(0.1, 0.16, 0.29, 0.88), 22, Color(1, 1, 1, 0.2), 2, 4))
	top.add_child(level_box)
	var lh := HBoxContainer.new()
	lh.add_theme_constant_override("separation", 10)
	level_box.add_child(lh)
	lh.add_child(Icon.make("star", AMBER, 34))
	level_label = make_label(lh, "", 22, Color.WHITE)
	level_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	xp_bar = make_bar(lh, 0, 1, TEAL, 18)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	share_label = make_label(lh, "", 20, Color("9be7d0"))
	share_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func _bottom() -> void:
	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_left = 8
	bottom.offset_right = -8
	bottom.offset_bottom = -14
	bottom.offset_top = -14
	bottom.add_theme_constant_override("separation", 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	serve_button = make_button("", AMBER, 72, 26)
	serve_button.pressed.connect(func(): game.serve_manual())
	bottom.add_child(serve_button)
	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", sbox(Color(0.1, 0.16, 0.29, 0.94), 28, Color(1, 1, 1, 0.2), 2, 10))
	bottom.add_child(dock)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	dock.add_child(h)
	for item in DOCK:
		var key: String = item[0]
		var color: Color = item[3]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 106)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal", sbox(color, 20))
		b.add_theme_stylebox_override("hover", sbox(color, 20))
		b.add_theme_stylebox_override("pressed", sbox(color.darkened(0.25), 20))
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 2)
		var icon := Icon.make(item[2], Color.WHITE, 52)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(icon)
		var l := make_label(v, item[1], 18, Color.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		b.pressed.connect(func():
			sfx.play("pop")
			open("" if tab == key else key))
		h.add_child(b)
		dock_buttons[key] = b

func _window() -> void:
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.visible = false
	root.add_child(modal)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.04, 0.07, 0.15, 0.55)
	modal.add_child(backdrop)
	win = PanelContainer.new()
	win.set_anchors_preset(Control.PRESET_FULL_RECT)
	win.offset_left = 14
	win.offset_right = -14
	win.offset_top = 176
	win.offset_bottom = -158
	win.add_theme_stylebox_override("panel", sbox(Color("f4f6fb"), 30, Color.WHITE, 3, 14))
	modal.add_child(win)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	win.add_child(v)
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", sbox(NAVY, 22))
	v.add_child(head)
	var hh := HBoxContainer.new()
	head.add_child(hh)
	win_title = make_label(hh, "", 30, Color.WHITE)
	win_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_button := make_button("X", CORAL, 54, 26)
	close_button.custom_minimum_size.x = 70
	close_button.pressed.connect(func(): close())
	hh.add_child(close_button)
	tab_scroll = ScrollContainer.new()
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tab_scroll)
	tab_row = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	tab_scroll.add_child(tab_row)
	scroll = ScrollContainer.new()
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	footer = VBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	v.add_child(footer)

func _overlays() -> void:
	toast_box = PanelContainer.new()
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast_box.offset_top = 196
	toast_box.offset_left = 40
	toast_box.offset_right = -40
	toast_box.add_theme_stylebox_override("panel", sbox(Color(0.08, 0.12, 0.24, 0.94), 30, Color(1, 1, 1, 0.3), 2, 8))
	toast_box.modulate.a = 0.0
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)
	toast_label = make_label(toast_box, "", 24, Color.WHITE)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_box = PanelContainer.new()
	banner_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	banner_box.offset_top = -300
	banner_box.offset_left = 30
	banner_box.offset_right = -30
	banner_box.add_theme_stylebox_override("panel", sbox(Color("f59e0b"), 28, Color.WHITE, 4, 14))
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_box)
	var bv := VBoxContainer.new()
	banner_box.add_child(bv)
	banner_title = make_label(bv, "", 36, Color.WHITE)
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_title.add_theme_color_override("font_outline_color", Color("8a4b00"))
	banner_title.add_theme_constant_override("outline_size", 8)
	banner_text = make_label(bv, "", 24, Color("5b3200"))
	banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialog_layer = Control.new()
	dialog_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialog_layer.visible = false
	root.add_child(dialog_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.12, 0.7)
	dialog_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialog_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 0)
	panel.add_theme_stylebox_override("panel", sbox(Color("f4f6fb"), 30, Color.WHITE, 3, 16))
	center.add_child(panel)
	dialog_box = VBoxContainer.new()
	dialog_box.add_theme_constant_override("separation", 10)
	panel.add_child(dialog_box)

# ---------- الشريط العلوي ----------
func update_top(waiting: int) -> void:
	shown_money = lerpf(shown_money, float(game.money), 0.2)
	if absf(shown_money - game.money) < 1.0:
		shown_money = float(game.money)
	money_label.text = fmt(int(shown_money)) + " ج"
	var t: float = game.day_time / Data.DAY_SECONDS
	var minutes := int((8.0 + 14.0 * t) * 60.0)
	day_label.text = "يوم %d   %02d:%02d" % [game.day, minutes / 60, minutes % 60]
	clock_icon.kind = "moon" if (minutes / 60) >= 19 else "sun"
	clock_icon.queue_redraw()
	var ev: Dictionary = Data.EVENTS[game.event_id]
	event_label.text = ev.name + ("  (حملة إعلانية)" if game.campaign else "")
	var lvl: int = game.level()
	var floor_xp: float = game.level_floor(lvl)
	level_label.text = "مستوى %d" % lvl
	xp_bar.max_value = game.level_floor(lvl + 1) - floor_xp
	xp_bar.value = game.xp - floor_xp
	share_label.text = "حصتك %d%%" % int(game.share_cache * 100.0)
	serve_button.visible = waiting > 0 and tab == ""
	serve_button.text = "حاسب الزبون (%d مستني)" % waiting
	for entry in buttons:
		if is_instance_valid(entry[0]):
			entry[0].disabled = game.money < entry[1]

func toast(text: String, time := 2.6) -> void:
	toast_label.text = text
	if toast_tween:
		toast_tween.kill()
	toast_box.modulate.a = 0.0
	toast_tween = create_tween()
	toast_tween.tween_property(toast_box, "modulate:a", 1.0, 0.18)
	toast_tween.tween_interval(time)
	toast_tween.tween_property(toast_box, "modulate:a", 0.0, 0.35)

func banner(title: String, text: String) -> void:
	banner_title.text = title
	banner_text.text = text
	if banner_tween:
		banner_tween.kill()
	banner_box.offset_top = -300
	banner_tween = create_tween()
	banner_tween.tween_property(banner_box, "offset_top", 200.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banner_tween.tween_interval(3.0)
	banner_tween.tween_property(banner_box, "offset_top", -300.0, 0.4)

func report(title: String, rows: Array) -> void:
	clear(dialog_box)
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", sbox(NAVY, 22))
	dialog_box.add_child(head)
	var t := make_label(head, title, 32, Color.WHITE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for r in rows:
		var line := HBoxContainer.new()
		dialog_box.add_child(line)
		var a := make_label(line, r[0], 24, INK)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		make_label(line, r[1], 26, r[2])
	var ok := make_button("تمام", TEAL, 66, 28)
	ok.pressed.connect(func(): dialog_layer.visible = false)
	dialog_box.add_child(ok)
	dialog_layer.visible = true
	sfx.play("pop")

func confirm(title: String, text: String, callback: Callable) -> void:
	clear(dialog_box)
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", sbox(CORAL, 22))
	dialog_box.add_child(head)
	var t := make_label(head, title, 32, Color.WHITE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	make_label(dialog_box, text, 24, INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	dialog_box.add_child(line)
	var yes := make_button("أيوه", CORAL, 66, 26)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(func():
		dialog_layer.visible = false
		callback.call())
	var no := make_button("لأ", TEAL, 66, 26)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(func(): dialog_layer.visible = false)
	line.add_child(yes)
	line.add_child(no)
	dialog_layer.visible = true

# ---------- فتح وقفل النوافذ ----------
func open(key: String, sub_tab := "") -> void:
	if key == "":
		close()
		return
	var changed := key != tab
	tab = key
	if sub_tab != "":
		sub = sub_tab
	elif changed:
		sub = DEFAULT_SUB.get(key, "")
	if changed and key != "fixture":
		picking = -1
	if changed:
		scroll.scroll_vertical = 0
	modal.visible = true
	win.modulate.a = 0.0
	win.pivot_offset = (root.size - Vector2(28, 334)) / 2.0
	win.scale = Vector2(0.94, 0.94)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(win, "modulate:a", 1.0, 0.15)
	tween.tween_property(win, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in dock_buttons:
		dock_buttons[k].modulate = Color.WHITE if (k == key or tab == "fixture" or k == "") else Color(1, 1, 1, 0.55)
	refresh()

func close() -> void:
	tab = ""
	modal.visible = false
	for k in dock_buttons:
		dock_buttons[k].modulate = Color.WHITE

var drag_index := -1
var drag_zone := 0
var drag_total := 0.0

## سحب الشاشة بإيدك: بيتحسب هنا عشان الزراير ما تبلعش السحب.
func _input(event: InputEvent) -> void:
	if not modal.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			drag_index = event.index
			drag_total = 0.0
			drag_zone = 0
			if tab_scroll.get_global_rect().has_point(event.position):
				drag_zone = 1
			elif scroll.get_global_rect().has_point(event.position):
				drag_zone = 2
		elif event.index == drag_index:
			drag_index = -1
	elif event is InputEventScreenDrag and event.index == drag_index:
		drag_total += event.relative.length()
		if drag_total < 6.0:
			return
		if drag_zone == 2:
			var bar := scroll.get_v_scroll_bar()
			scroll.scroll_vertical = clampi(scroll.scroll_vertical - roundi(event.relative.y), 0, maxi(0, roundi(bar.max_value - scroll.size.y)))
		elif drag_zone == 1:
			var hbar := tab_scroll.get_h_scroll_bar()
			tab_scroll.scroll_horizontal = clampi(tab_scroll.scroll_horizontal - roundi(event.relative.x), 0, maxi(0, roundi(hbar.max_value - tab_scroll.size.x)))

func is_open() -> bool:
	return modal.visible or dialog_layer.visible

func open_fixture(s: int) -> void:
	fixture = s
	picking = -1
	open("fixture")

func refresh() -> void:
	if tab == "":
		return
	var keep := scroll.scroll_vertical
	buttons.clear()
	clear(list)
	clear(footer)
	win_title.text = TITLES[tab]
	tabs([], "", func(k): pass)
	match tab:
		"market": _market()
		"stock": _stock()
		"staff": _staff()
		"shop": _shop()
		"branches": _branches()
		"compete": _compete()
		"more": _more()
		"fixture": _fixture()
	update_top(0)
	if keep > 0:
		await get_tree().process_frame
		scroll.scroll_vertical = keep

func _set_sub(k: String) -> void:
	sub = k

# ---------- السوق ----------
func _market() -> void:
	var items: Array = []
	for k in Data.CATEGORIES:
		items.append([k, Data.CATEGORIES[k]])
	tabs(items, sub, _set_sub)
	var info := card(list, Color("eef6ff"), Color("bcd7f5"))
	var h := HBoxContainer.new()
	info.add_child(h)
	h.add_child(Icon.make("truck", BLUE, 44))
	var store_info := make_label(h, "المخزن: %d / %d كرتونة    طلبات جاية: %d" % [game.cartons(), game.capacity(), game.orders.size()], 22, INK)
	store_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	store_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section("اختار المورد")
	for i in Data.SUPPLIERS.size():
		var s: Dictionary = Data.SUPPLIERS[i]
		var chosen: bool = game.supplier == i
		var locked: bool = game.level() < s.level
		var box := card(list, Color("e3fbf2") if chosen else Color.WHITE, TEAL if chosen else LINE)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		box.add_child(line)
		line.add_child(Icon.make("lock" if locked else ("check" if chosen else "truck"), GREY if locked else TEAL, 44))
		var tb := VBoxContainer.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(tb)
		make_label(tb, s.name, 24, INK)
		make_label(tb, ("يفتح من مستوى %d" % s.level) if locked else "%s • توصيل %d ثانية" % [s.desc, int(s.time)], 18, GREY)
		if not locked and not chosen:
			var pick := make_button("اختار", BLUE, 56, 22)
			pick.custom_minimum_size.x = 120
			pick.pressed.connect(func():
				game.supplier = i
				refresh())
			line.add_child(pick)
	section("البضاعة")
	for p in Data.PRODUCTS.size():
		var info_p: Array = Data.PRODUCTS[p]
		if not game.unlocked(p) or (sub != "all" and info_p[1] != sub):
			continue
		var trend: float = float(game.market[p]) / float(info_p[3])
		var inner := item_row("box", Color.from_string(info_p[6], Color.WHITE).darkened(0.1), "%s  (%d قطعة)" % [info_p[0], info_p[2]], "")
		var line: HBoxContainer = inner.get_child(0)
		var text_box: VBoxContainer = line.get_child(1)
		clear_children_from(text_box, 1)
		var price_line := HBoxContainer.new()
		text_box.add_child(price_line)
		if absf(trend - 1.0) > 0.04:
			price_line.add_child(Icon.make("up" if trend > 1.0 else "down", CORAL if trend > 1.0 else TEAL, 22))
		var price_label := make_label(price_line, "", 20, GREY)
		price_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		price_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var qty_label := Label.new()
		var update := func():
			var n: int = int(game.market_cart.get(p, 0))
			price_label.text = "%s ج للكرتونة • عندك %d" % [fmt(game.unit_price(p)), game.warehouse.get(p, 0)]
			qty_label.text = str(n)
			qty_label.add_theme_color_override("font_color", TEAL if n > 0 else GREY)
		qty_label.add_theme_font_size_override("font_size", 28)
		qty_label.custom_minimum_size.x = 46
		qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var plus := make_button("+", TEAL, 60, 30)
		plus.custom_minimum_size.x = 64
		var minus := make_button("-", CORAL, 60, 30)
		minus.custom_minimum_size.x = 64
		var auto_btn := make_button("تلقائي", TEAL if game.auto_order.has(p) else GREY, 56, 15)
		auto_btn.custom_minimum_size.x = 92
		auto_btn.pressed.connect(func():
			game.toggle_auto(p)
			refresh())
		line.add_child(auto_btn)
		plus.pressed.connect(func():
			game.cart_change(p, 1)
			update.call()
			_cart_footer())
		minus.pressed.connect(func():
			game.cart_change(p, -1)
			update.call()
			_cart_footer())
		line.add_child(plus)
		line.add_child(qty_label)
		line.add_child(minus)
		update.call()
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", sbox(NAVY, 22))
	footer.add_child(bar)
	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 10)
	bar.add_child(fh)
	cart_label = make_label(fh, "", 22, Color.WHITE)
	cart_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_button = make_button("اطلب", TEAL, 62, 26)
	order_button.custom_minimum_size.x = 150
	order_button.pressed.connect(func(): game.place_order())
	fh.add_child(order_button)
	var clear_button := make_button("فضّي", CORAL, 62, 22)
	clear_button.custom_minimum_size.x = 100
	clear_button.pressed.connect(func():
		game.market_cart.clear()
		refresh())
	fh.add_child(clear_button)
	_cart_footer()

func clear_children_from(node: Node, from: int) -> void:
	var kids := node.get_children()
	for i in range(from, kids.size()):
		node.remove_child(kids[i])
		kids[i].queue_free()

func _cart_footer() -> void:
	if cart_label == null or not is_instance_valid(cart_label):
		return
	cart_label.text = "السلة: %d كرتونة\n%s ج" % [game.cart_count(), fmt(game.cart_total())]
	order_button.disabled = game.cart_count() == 0 or game.money < game.cart_total()

# ---------- المخزن والأسعار ----------
func _stock() -> void:
	tabs([["stock", "البضاعة"], ["prices", "الأسعار"], ["orders", "الطلبات"]], sub, _set_sub)
	if sub == "stock":
		var box := card(list, Color("f3efff"), Color("d4c6fb"))
		make_label(box, "سعة المخزن: %d / %d كرتونة" % [game.cartons(), game.capacity()], 24, INK)
		make_bar(box, game.cartons(), game.capacity(), PURPLE)
		var fill_button := make_button("رص كل الرفوف من المخزن", PURPLE, 64, 24)
		fill_button.pressed.connect(func():
			game.fill_all()
			refresh())
		box.add_child(fill_button)
		if game.warehouse.is_empty():
			make_label(list, "المخزن فاضي. اشتري بضاعة من السوق.", 24, GREY)
		for p in game.warehouse:
			var info: Array = Data.PRODUCTS[p]
			item_row("box", Color.from_string(info[6], Color.WHITE).darkened(0.1), info[0],
				"%d قطعة  (%d كرتونة)" % [game.warehouse[p], ceili(float(game.warehouse[p]) / info[2])])
	elif sub == "prices":
		make_label(list, "لو غلّيت زيادة الزباين ممكن يمشوا من غير ما يشتروا، ولو رخّصت هتجذب زباين أكتر.", 20, GREY)
		for p in Data.PRODUCTS.size():
			if not game.unlocked(p):
				continue
			var info: Array = Data.PRODUCTS[p]
			var inner := item_row("bag", Color.from_string(info[6], Color.WHITE).darkened(0.1), info[0], "")
			var line: HBoxContainer = inner.get_child(0)
			var text_box: VBoxContainer = line.get_child(1)
			clear_children_from(text_box, 1)
			var sub_label := make_label(text_box, "", 19, GREY)
			var update := func():
				var cost: float = float(info[3]) / info[2]
				var margin := int(100.0 * (game.prices[p] - cost) / game.prices[p])
				sub_label.text = "سعرك %d ج • المعتاد %d ج • ربح %d%%" % [game.prices[p], info[4], margin]
				sub_label.add_theme_color_override("font_color", TEAL if margin > 15 else (AMBER if margin > 0 else CORAL))
			var up := make_button("+", TEAL, 60, 30)
			up.custom_minimum_size.x = 64
			var down := make_button("-", CORAL, 60, 30)
			down.custom_minimum_size.x = 64
			up.pressed.connect(func():
				game.change_price(p, 1)
				update.call())
			down.pressed.connect(func():
				game.change_price(p, -1)
				update.call())
			line.add_child(up)
			line.add_child(down)
			update.call()
	else:
		if game.orders.is_empty():
			make_label(list, "مفيش طلبات في الطريق.", 24, GREY)
		for o in game.orders:
			var count := 0
			for p in o.items:
				count += int(o.items[p])
			item_row("truck", BLUE, "طلب من %s" % Data.SUPPLIERS[o.supplier].name, "%d كرتونة • يوصل بعد %d ثانية" % [count, int(o.eta)])

# ---------- الموظفين ----------
func _staff() -> void:
	var box := card(list, Color("eef6ff"), Color("bcd7f5"))
	make_label(box, "مرتبات اليوم: %s ج    إيجار: %s ج" % [fmt(game.wages()), fmt(game.rent())], 22, INK)
	make_label(box, "الموظف الأسرع بيخدّم ويرص أسرع. دربه عشان يبقى أحسن.", 19, GREY)
	section("ماكينات الكاشير")
	for r in 3:
		if r < game.registers:
			item_row("store", TEAL, "ماكينة كاشير %d" % (r + 1), "شغالة")
		elif r == game.registers:
			var price: int = Data.REGISTER_PRICES[r]
			item_row("store", GREY, "ماكينة كاشير %d" % (r + 1), "زباين أكتر يحاسبوا في نفس الوقت",
				[buy_button("%s ج" % fmt(price), price, BLUE, func(): game.buy_register())])
		else:
			item_row("lock", GREY, "ماكينة كاشير %d" % (r + 1), "اشتري اللي قبلها الأول")
	_staff_section("الكاشير", "cashier", game.cashiers, Data.CASHIER_PRICES, 60)
	_staff_section("عمال الرفوف", "stocker", game.stockers, Data.STOCKER_PRICES, 50)

func _staff_section(title: String, kind: String, staff: Array, hire_prices: Array, base_wage: int) -> void:
	section(title)
	for i in 3:
		if i < staff.size():
			var e: Dictionary = staff[i]
			var actions: Array = []
			if e.level < 5:
				var cost: int = game.train_cost(e.level)
				actions.append(buy_button("تدريب %s" % fmt(cost), cost, PURPLE, func(): game.train(kind, i)))
			var inner := item_row("people", BLUE, e.name, "مستوى %d من 5 • مرتبه %d ج/يوم" % [e.level, base_wage + (20 if kind == "cashier" else 15) * e.level], actions)
			make_bar(inner, e.level, 5, PURPLE, 12)
		else:
			var price: int = hire_prices[i]
			item_row("people", GREY, "وظيفة شاغرة", "مرتب %d ج/يوم" % base_wage,
				[buy_button("عيّن %s" % fmt(price), price, TEAL, func(): game.hire(kind))])

# ---------- المحل ----------
func _shop() -> void:
	tabs([["expand", "التوسعة"], ["equip", "التطوير"], ["market", "التسويق"]], sub, _set_sub)
	if sub == "expand":
		make_label(list, "اشتري أجنحة جديدة للمحل، وبعدها دوس على أي مكان فاضي فيها عشان تركّب رف.", 20, GREY)
		for i in Data.ZONES.size():
			var z: Dictionary = Data.ZONES[i]
			if game.zones[i]:
				item_row("check", TEAL, z.name, "مفتوح")
			else:
				item_row("store", AMBER, z.name, "جناح جديد فيه أماكن لرفوف أكتر",
					[buy_button("%s ج" % fmt(z.price), z.price, TEAL, func(): game.buy_zone(i), 210)])
	elif sub == "equip":
		for key in Data.UPGRADES:
			var u: Dictionary = Data.UPGRADES[key]
			var level: int = game.upgrades[key]
			var actions: Array = []
			if level < u.max:
				var price: int = game.upgrade_price(key)
				actions.append(buy_button("%s ج" % fmt(price), price, BLUE, func(): game.upgrade(key), 210))
			var inner := item_row("gear", PURPLE, "%s (مستوى %d/%d)" % [u.name, level, u.max], u.desc, actions)
			make_bar(inner, level, u.max, PURPLE, 12)
	else:
		var ev: Dictionary = Data.EVENTS[game.event_id]
		var box := card(list, Color("fff7e0"), Color("f6d98a"))
		make_label(box, "النهارده: %s" % ev.name, 26, INK)
		make_label(box, "حصتك في السوق %d%% • الزباين %d%% من المعتاد" % [int(game.share_cache * 100.0), int(game.flow() * 100.0)], 22, GREY)
		if game.campaign:
			item_row("check", TEAL, "الحملة شغالة", "زباين أكتر لحد نهاية اليوم")
		else:
			var price: int = game.campaign_cost()
			item_row("star", AMBER, "حملة إعلانية", "+35% جذب زباين لباقي اليوم",
				[buy_button("%s ج" % fmt(price), price, AMBER, func(): game.buy_campaign(), 210)])

# ---------- الفروع ----------
func _branches() -> void:
	var total := 0
	for i in game.branches:
		total += game.branch_income(i)
	var box := card(list, Color("fdf0f7"), Color("f5bdd8"))
	make_label(box, "دخل الفروع التقريبي: %s ج في اليوم" % fmt(total), 24, INK)
	make_label(box, "الفرع بيشتغل لوحده. المدير والتطوير بيزودوا الدخل.", 19, GREY)
	for i in Data.BRANCHES.size():
		var b: Dictionary = Data.BRANCHES[i]
		if not game.branches.has(i):
			if game.level() < b.level:
				item_row("lock", GREY, b.name, "يفتح من مستوى %d • دخل %s ج/يوم" % [b.level, fmt(b.income)])
			else:
				item_row("branch", Color("ec4899"), b.name, "دخل أساسي %s ج/يوم" % fmt(b.income),
					[buy_button("%s ج" % fmt(b.price), b.price, TEAL, func(): game.buy_branch(i), 230)])
		else:
			var state: Dictionary = game.branches[i]
			var actions: Array = []
			if state.level < 5:
				var cost: int = game.branch_upgrade_cost(i)
				actions.append(buy_button("طوّر %s" % fmt(cost), cost, BLUE, func(): game.upgrade_branch(i), 230))
			var inner := item_row("branch", Color("ec4899"), b.name, "مستوى %d/5 • دخل %s ج/يوم" % [state.level, fmt(game.branch_income(i))], actions)
			make_bar(inner, state.level, 5, Color("ec4899"), 12)
			if state.manager:
				make_label(inner, "فيه مدير", 20, TEAL)
			else:
				var cost: int = int(b.price * 0.25)
				var row := HBoxContainer.new()
				inner.add_child(row)
				make_label(row, "من غير مدير الدخل أقل 50%", 20, CORAL).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(buy_button("عيّن مدير %s" % fmt(cost), cost, PURPLE, func(): game.hire_manager(i), 260))

# ---------- المنافسة ----------
func _compete() -> void:
	tabs([["rank", "الترتيب"], ["graph", "الرسم"], ["today", "اليوم"]], sub, _set_sub)
	if sub == "rank":
		var box := card(list, Color("fff7e0"), Color("f6d98a"))
		make_label(box, "حصتك في السوق: %d%%" % int(game.share_cache * 100.0), 28, INK)
		make_bar(box, game.share_cache, 1.0, AMBER, 24)
		make_label(box, "بتزيد بالأسعار المناسبة والرضا والإعلانات والتوسعة.", 19, GREY)
		var board: Array = []
		var mine: int = game.history_me.back() if not game.history_me.is_empty() else game.today.sales
		board.append(["متجرك", mine, TEAL, true])
		for i in game.comps.size():
			var c: Dictionary = game.comps[i]
			board.append([c.name, c.revenue, Data.COMPETITORS[i].color, false])
		board.sort_custom(func(a, b): return a[1] > b[1])
		section("ترتيب آخر يوم")
		for n in board.size():
			var inner := item_row("trophy" if n == 0 else "star", AMBER if n == 0 else board[n][2], "%d. %s" % [n + 1, board[n][0]],
				"إيراد: %s ج" % fmt(board[n][1]))
			if board[n][3]:
				inner.get_parent().add_theme_stylebox_override("panel", sbox(Color("e3fbf2"), 20, TEAL, 3))
	elif sub == "graph":
		section("إيراد آخر الأيام")
		var chart := LineChart.new()
		chart.custom_minimum_size = Vector2(0, 430)
		chart.series = [[TEAL, game.history_me]]
		chart.names = ["متجرك"]
		for i in game.comps.size():
			chart.series.append([Data.COMPETITORS[i].color, game.comps[i].history])
			chart.names.append(game.comps[i].name)
		list.add_child(chart)
	else:
		var box := card(list)
		var total: int = game.served + game.lost
		var lines := [
			["الرضا العام", "%d%%" % int(game.rating * 100.0)],
			["قطع اتباعت", fmt(game.sold)],
			["زباين اتخدموا", fmt(game.served)],
			["زباين مشيوا زعلانين", fmt(game.lost)],
			["إجمالي المبيعات", fmt(game.earned_total) + " ج"],
			["مبيعات النهارده", fmt(game.today.sales) + " ج"],
			["مشتريات النهارده", fmt(game.today.goods) + " ج"],
			["عدد الرفوف", str(game.fixtures.size())],
			["نسبة الإقبال", "%d%%" % int(game.flow() * 100.0)],
		]
		for l in lines:
			var row := HBoxContainer.new()
			box.add_child(row)
			make_label(row, l[0], 24, INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			make_label(row, l[1], 24, TEAL)

# ---------- المزيد ----------
func _more() -> void:
	tabs([["ach", "الإنجازات"], ["settings", "الإعدادات"]], sub, _set_sub)
	if sub == "ach":
		var done := 0
		for a in Data.ACHIEVEMENTS:
			if game.achieved.has(a[0]):
				done += 1
		var box := card(list, Color("fff7e0"), Color("f6d98a"))
		make_label(box, "خلّصت %d من %d إنجاز" % [done, Data.ACHIEVEMENTS.size()], 26, INK)
		make_bar(box, done, Data.ACHIEVEMENTS.size(), AMBER, 20)
		for a in Data.ACHIEVEMENTS:
			var got: bool = game.achieved.has(a[0])
			var have: int = mini(game.stat(a[2]), a[3])
			var inner := item_row("trophy" if got else "lock", AMBER if got else GREY, a[0], "%s • المكافأة %s ج" % [a[1], fmt(a[4])])
			make_bar(inner, have, a[3], TEAL if got else BLUE, 12)
	else:
		_toggle("الصوت", game.settings.sound, func():
			game.settings.sound = not game.settings.sound
			sfx.enabled = game.settings.sound
			game.save_game())
		_toggle("الظلال (بتتقل على الأجهزة الضعيفة)", game.settings.shadows, func():
			game.settings.shadows = not game.settings.shadows
			game.sun.shadow_enabled = game.settings.shadows
			game.save_game())
		var reset := make_button("ابدأ لعبة جديدة من الصفر", CORAL, 70, 24)
		reset.pressed.connect(func():
			confirm("متأكد؟", "كل التقدم هيتمسح ومش هيرجع.", func(): game.reset_game()))
		list.add_child(reset)
		var box := card(list)
		make_label(box, "تطوير: أحمد الشعراوي", 26, INK)
		make_label(box, "المجسمات والشخصيات: Kenney (kenney.nl) - رخصة CC0", 20, GREY)
		make_label(box, "الخط: DejaVu Sans", 20, GREY)

func _toggle(text: String, on: bool, callback: Callable) -> void:
	var inner := item_row("gear", TEAL if on else GREY, text, "شغال" if on else "مقفول")
	var line: HBoxContainer = inner.get_child(0)
	var b := make_button("قفل" if on else "شغّل", CORAL if on else TEAL, 60, 22)
	b.custom_minimum_size.x = 120
	b.pressed.connect(func():
		callback.call()
		refresh())
	line.add_child(b)

# ---------- الرف ----------
func _fixture() -> void:
	var s := fixture
	if not game.fixtures.has(s):
		win_title.text = "مكان فاضي"
		make_label(list, "ركّب إيه هنا؟", 26, PURPLE)
		for type in Data.FIXTURES:
			var kind: Dictionary = Data.FIXTURES[type]
			item_row("box", kind.color.darkened(0.2), kind.name, "%d أرفف • بضاعة: %s" % [kind.levels, Data.CATEGORIES[type]],
				[buy_button("%s ج" % fmt(kind.price), kind.price, TEAL, func(): game.buy_fixture(s, type))])
		return
	var data: Dictionary = game.fixtures[s]
	var kind: Dictionary = Data.FIXTURES[data.type]
	var cap: int = game.fix_cap(data.type)
	if picking >= 0:
		win_title.text = "تحط إيه على الرف %d؟" % (picking + 1)
		var chosen := picking
		var locked := 0
		for p in Data.PRODUCTS.size():
			var info: Array = Data.PRODUCTS[p]
			if info[1] != data.type:
				continue
			if not game.unlocked(p):
				locked += 1
				continue
			var color: Color = Color.from_string(info[6], Color.WHITE).darkened(0.1)
			var have: int = game.warehouse.get(p, 0)
			var pick := make_button("اختار", TEAL if have > 0 else BLUE, 62, 24)
			pick.custom_minimum_size.x = 140
			pick.pressed.connect(func():
				game.assign(s, chosen, p)
				picking = -1
				refresh())
			var hint := "في المخزن: %d قطعة" % have if have > 0 else "مش في المخزن دلوقتي، اشتري من السوق"
			item_row("box", color, info[0], hint, [pick])
		if locked > 0:
			make_label(list, "فيه %d منتج تاني على الرف ده هيفتح مع المستويات الجاية (أول بضاعة من مستوى %d)" % [locked, _type_level(data.type)], 20, GREY)
		var back := make_button("رجوع", GREY, 62, 24)
		back.pressed.connect(func():
			picking = -1
			refresh())
		list.add_child(back)
		return
	win_title.text = kind.name
	for n in data.levels.size():
		var slot: Dictionary = data.levels[n]
		if slot.product < 0:
			var choose := make_button("اختار بضاعة", BLUE, 62, 22)
			choose.custom_minimum_size.x = 200
			choose.pressed.connect(func():
				picking = n
				refresh())
			item_row("box", GREY, "الرف %d: فاضي" % (n + 1), "", [choose])
		else:
			var info: Array = Data.PRODUCTS[slot.product]
			var inner := item_row("box", Color.from_string(info[6], Color.WHITE).darkened(0.1), "الرف %d: %s" % [n + 1, info[0]],
				"%d / %d%s" % [slot.count, cap, "  •  المخزن خلص من ده، اشتري من السوق" if game.warehouse.get(slot.product, 0) == 0 else ""])
			make_bar(inner, slot.count, cap, TEAL if slot.count > cap * 0.3 else CORAL, 14)
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 6)
			inner.add_child(line)
			var fill := make_button("املى", TEAL, 56, 22)
			fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fill.pressed.connect(func():
				if game.warehouse.get(slot.product, 0) == 0:
					toast("المخزن خلص من %s، اشتري من السوق" % Data.PRODUCTS[slot.product][0])
				game.fill(s, n)
				refresh())
			var change := make_button("غيّر", BLUE, 56, 22)
			change.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			change.pressed.connect(func():
				picking = n
				refresh())
			var remove := make_button("شيل", CORAL, 56, 22)
			remove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			remove.pressed.connect(func():
				game.empty_level(s, n)
				refresh())
			line.add_child(fill)
			line.add_child(change)
			line.add_child(remove)
	var sell := make_button("بيع الرف بنص تمنه", CORAL, 62, 22)
	sell.pressed.connect(func(): game.sell_fixture(s))
	list.add_child(sell)


func _type_level(type: String) -> int:
	var lowest := 99
	for p in Data.PRODUCTS.size():
		if Data.PRODUCTS[p][1] == type:
			lowest = mini(lowest, int(Data.PRODUCTS[p][7]))
	return lowest
