class_name UI
extends CanvasLayer
## الواجهة: الفلوس فوق، والقوائم تحت.

var game
var root: Control
var top: Label
var serve: Button
var sheet: PanelContainer
var list: VBoxContainer
var title: Label
var message: Label
var tab := ""
var buttons: Array = []
var message_time := 0.0

func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = load("res://fonts/DejaVuSans-Bold.ttf")
	theme.default_font_size = 26
	root.theme = theme
	add_child(root)

	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_top = 40
	bar.offset_left = 16
	bar.offset_right = -16
	bar.add_theme_stylebox_override("panel", box(Color(0.1, 0.16, 0.27, 0.92)))
	root.add_child(bar)
	top = Label.new()
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(top)

	message = Label.new()
	message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	message.offset_top = 170
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_color_override("font_color", Color(1, 0.95, 0.5))
	message.add_theme_color_override("font_outline_color", Color.BLACK)
	message.add_theme_constant_override("outline_size", 10)
	root.add_child(message)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_left = 12
	bottom.offset_right = -12
	bottom.offset_bottom = -24
	bottom.offset_top = -24
	bottom.add_theme_constant_override("separation", 10)
	root.add_child(bottom)

	serve = button("", Color(0.95, 0.55, 0.15))
	serve.pressed.connect(func(): game.serve_manual())
	bottom.add_child(serve)

	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", box(Color(0.97, 0.96, 0.92)))
	sheet.visible = false
	bottom.add_child(sheet)
	var column := VBoxContainer.new()
	sheet.add_child(column)
	title = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.1, 0.16, 0.27))
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	bottom.add_child(tabs)
	for item in [["sections", "الأقسام"], ["staff", "الموظفين"], ["upgrades", "التطوير"], ["expand", "التوسعة"]]:
		var b := button(item[1], Color(0.17, 0.6, 0.45))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = item[0]
		b.pressed.connect(func(): open("" if tab == key else key))
		tabs.add_child(b)

func box(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(22)
	style.set_content_margin_all(16)
	return style

func button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 78)
	b.focus_mode = Control.FOCUS_NONE
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(state, Color.WHITE)
	b.add_theme_stylebox_override("normal", box(color))
	b.add_theme_stylebox_override("hover", box(color))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.25)))
	b.add_theme_stylebox_override("disabled", box(Color(0.6, 0.63, 0.68)))
	return b

func update_top(waiting: int) -> void:
	var total: int = game.served + game.lost
	var rating := 100 if total == 0 else int(100.0 * game.served / total)
	top.text = "الفلوس: %d ج\nالزباين: %d   رضا الزباين: %d%%" % [game.money, game.customers.size(), rating]
	serve.visible = waiting > 0 and tab == ""
	serve.text = "حاسب الزبون (%d مستني)" % waiting
	if message_time > 0:
		message_time -= get_process_delta_time()
		if message_time <= 0:
			message.text = ""
	for entry in buttons:
		entry[0].disabled = game.money < entry[1]

func toast(text: String) -> void:
	message.text = text
	message_time = 2.5

func open(key: String) -> void:
	tab = key
	sheet.visible = key != ""
	refresh_panel()

func row(text: String, action: String, price: int, callback: Callable) -> void:
	var line := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color(0.1, 0.16, 0.27))
	line.add_child(label)
	if action != "":
		var b := button(action, Color(0.2, 0.48, 0.85))
		b.custom_minimum_size = Vector2(230, 70)
		b.pressed.connect(callback)
		line.add_child(b)
		buttons.append([b, price])
	list.add_child(line)

func refresh_panel() -> void:
	buttons.clear()
	for child in list.get_children():
		child.queue_free()
	var store: Store = game.store
	if tab == "sections":
		title.text = "الأقسام والبضاعة"
		row("املى كل الرفوف", "املى الكل", 0, func():
			game.restock_all()
			refresh_panel())
		for i in Data.SECTIONS.size():
			var s: Dictionary = Data.SECTIONS[i]
			if not store.zones_owned[s.zone]:
				continue
			if store.sections_owned.has(i):
				row("%s (%d/%d)\nبيع %d ج / شرا %d ج" % [s.name, store.stock.get(i, 0), store.cap(i), s.sell, s.cost],
					"املى", 0, func():
						game.restock(i)
						refresh_panel())
			else:
				row("%s\nقسم جديد" % s.name, "%d ج" % s.buy, s.buy, func(): game.buy_section(i))
	elif tab == "staff":
		title.text = "الموظفين والكاشير"
		if store.registers < 3:
			var price: int = Data.REGISTER_PRICES[store.registers]
			row("ماكينة كاشير جديدة (%d/3)" % store.registers, "%d ج" % price, price, func(): game.buy_register())
		if game.cashiers < 3:
			var price: int = Data.CASHIER_PRICES[game.cashiers]
			row("كاشير يحاسب لوحده (%d/3)" % game.cashiers, "%d ج" % price, price, func(): game.hire_cashier())
		if game.stockers < 3:
			var price: int = Data.STOCKER_PRICES[game.stockers]
			row("عامل يرص الرفوف (%d/3)" % game.stockers, "%d ج" % price, price, func(): game.hire_stocker())
		row("إجمالي المبيعات: %d ج\nزباين اتحاسبوا: %d" % [game.earned, game.served], "", 0, Callable())
	elif tab == "upgrades":
		title.text = "التطوير"
		for key in Data.UPGRADES:
			var u: Dictionary = Data.UPGRADES[key]
			var level: int = game.upgrades[key]
			if level >= u.max:
				row("%s: أقصى مستوى" % u.name, "", 0, Callable())
			else:
				var price: int = game.upgrade_price(key)
				row("%s (مستوى %d)" % [u.name, level], "%d ج" % price, price, func(): game.upgrade(key))
	elif tab == "expand":
		title.text = "توسعة المحل"
		for i in range(1, Data.ZONES.size()):
			if store.zones_owned[i]:
				row("%s: مفتوح" % Data.ZONES[i].name, "", 0, Callable())
			else:
				var price: int = Data.ZONES[i].price
				row(Data.ZONES[i].name, "%d ج" % price, price, func(): game.buy_zone(i))
		row("تطوير: أحمد الشعراوي\nالمجسمات: Kenney (CC0)", "", 0, Callable())
