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
var fixture := -1
var picking := -1
var popup: PanelContainer
var popup_text: Label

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
	popup = PanelContainer.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	popup.grow_horizontal = Control.GROW_DIRECTION_BOTH
	popup.grow_vertical = Control.GROW_DIRECTION_BOTH
	popup.custom_minimum_size = Vector2(560, 0)
	popup.add_theme_stylebox_override("panel", box(Color(0.1, 0.16, 0.27, 0.97)))
	popup.visible = false
	var inside := VBoxContainer.new()
	popup.add_child(inside)
	popup_text = Label.new()
	popup_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(popup_text)
	var ok := button("تمام", Color(0.17, 0.6, 0.45))
	ok.pressed.connect(func(): popup.visible = false)
	inside.add_child(ok)
	root.add_child(popup)

	for item in [["market", "السوق"], ["stock", "المخزن"], ["prices", "الأسعار"], ["staff", "الموظفين"], ["shop", "المحل"]]:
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
	var clock: float = 8.0 + 14.0 * game.day_time / Data.DAY_SECONDS
	top.text = "الفلوس: %d ج   المستوى %d\nيوم %d - الساعة %02d:00   الرضا %d%%" % [game.money, game.level(), game.day, int(clock), rating]
	serve.visible = waiting > 0 and tab == ""
	serve.text = "حاسب الزبون (%d مستني)" % waiting
	if message_time > 0:
		message_time -= get_process_delta_time()
		if message_time <= 0:
			message.text = ""
	for entry in buttons:
		entry[0].disabled = game.money < entry[1]

func toast(text: String, time := 2.5) -> void:
	message.text = text
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_time = time

func report(heading: String, body: String) -> void:
	popup_text.text = heading + "\n\n" + body + "\n"
	popup.visible = true

func open(key: String) -> void:
	tab = key
	picking = -1
	sheet.visible = key != ""
	refresh_panel()
	(list.get_parent() as ScrollContainer).scroll_vertical = 0

func open_fixture(s: int) -> void:
	fixture = s
	open("fixture")

## سطر فيه كلام وزرار أو أكتر. كل زرار: [الكلام، السعر، الأمر]
func row(text: String, actions: Array = []) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color(0.1, 0.16, 0.27))
	line.add_child(label)
	for action in actions:
		var b := button(action[0], Color(0.2, 0.48, 0.85))
		b.custom_minimum_size = Vector2(200 if actions.size() == 1 else 110, 70)
		var callback: Callable = action[2]
		b.pressed.connect(func():
			callback.call()
			refresh_panel.call_deferred())
		line.add_child(b)
		buttons.append([b, action[1]])
	list.add_child(line)

func refresh_panel() -> void:
	buttons.clear()
	for child in list.get_children():
		child.queue_free()
	if tab == "market":
		title.text = "سوق الجملة - المخزن %d/%d كرتونة" % [game.cartons(), game.capacity()]
		for p in Data.PRODUCTS.size():
			var info: Array = Data.PRODUCTS[p]
			if not game.unlocked(p):
				continue
			var coming: int = game.order.get(p, 0)
			row("%s (%d قطعة)\nعندك %d%s" % [info[0], info[2], game.warehouse.get(p, 0), "  جاي %d" % coming if coming > 0 else ""],
				[["%d ج" % game.market[p], game.market[p], func(): game.buy_carton(p)]])
		if game.level() < 7:
			row("بضاعة جديدة بتتفتح مع المستوى الجاي")
	elif tab == "stock":
		title.text = "المخزن"
		row("املى كل الرفوف من المخزن", [["املى", 0, func(): game.fill_all()]])
		if game.warehouse.is_empty():
			row("المخزن فاضي، اشتري من السوق")
		for p in game.warehouse:
			row("%s: %d قطعة" % [Data.PRODUCTS[p][0], game.warehouse[p]])
	elif tab == "prices":
		title.text = "أسعار البيع"
		for p in Data.PRODUCTS.size():
			if not game.unlocked(p):
				continue
			var info: Array = Data.PRODUCTS[p]
			row("%s: %d ج\nالسوق %d ج" % [info[0], game.prices[p], info[4]], [
				["+", 0, func(): game.change_price(p, 1)],
				["-", 0, func(): game.change_price(p, -1)]])
	elif tab == "fixture":
		_fixture_panel()
	elif tab == "staff":
		title.text = "الموظفين والكاشير"
		if game.registers < 3:
			var price: int = Data.REGISTER_PRICES[game.registers]
			row("ماكينة كاشير (%d/3)" % game.registers, [["%d ج" % price, price, func(): game.buy_register()]])
		if game.cashiers < 3:
			var price: int = Data.CASHIER_PRICES[game.cashiers]
			row("كاشير (%d/3)\nمرتبه %d ج في اليوم" % [game.cashiers, Data.CASHIER_WAGE], [["%d ج" % price, price, func(): game.hire_cashier()]])
		if game.stockers < 3:
			var price: int = Data.STOCKER_PRICES[game.stockers]
			row("عامل رفوف (%d/3)\nمرتبه %d ج في اليوم" % [game.stockers, Data.STOCKER_WAGE], [["%d ج" % price, price, func(): game.hire_stocker()]])
		row("مصاريف اليوم: إيجار %d ج ومرتبات %d ج" % [game.rent(), game.wages()])
	elif tab == "shop":
		title.text = "المحل"
		for i in range(1, Data.ZONES.size()):
			if not game.zones[i]:
				var price: int = Data.ZONES[i].price
				row(Data.ZONES[i].name, [["%d ج" % price, price, func(): game.buy_zone(i)]])
		for key in Data.UPGRADES:
			var u: Dictionary = Data.UPGRADES[key]
			var level: int = game.upgrades[key]
			if level < u.max:
				var price: int = game.upgrade_price(key)
				row("%s (%d)" % [u.name, level], [["%d ج" % price, price, func(): game.upgrade(key)]])
		row("تطوير: أحمد الشعراوي\nالمجسمات: Kenney (CC0)")

func _fixture_panel() -> void:
	var s := fixture
	if not game.fixtures.has(s):
		title.text = "مكان فاضي: ركّب إيه؟"
		for type in Data.FIXTURES:
			var kind: Dictionary = Data.FIXTURES[type]
			row(kind.name, [["%d ج" % kind.price, kind.price, func():
				game.buy_fixture(s, type)]])
		return
	var data: Dictionary = game.fixtures[s]
	var kind: Dictionary = Data.FIXTURES[data.type]
	if picking >= 0:
		title.text = "تحط إيه على الرف %d؟" % (picking + 1)
		var chosen := picking
		for p in Data.PRODUCTS.size():
			if Data.PRODUCTS[p][1] == data.type and game.unlocked(p):
				row("%s\nفي المخزن %d" % [Data.PRODUCTS[p][0], game.warehouse.get(p, 0)], [["اختار", 0, func():
					game.assign(s, chosen, p)
					picking = -1]])
		row("", [["رجوع", 0, func(): picking = -1]])
		return
	title.text = kind.name
	for n in data.levels.size():
		var slot: Dictionary = data.levels[n]
		if slot.product < 0:
			row("الرف %d: فاضي" % (n + 1), [["اختار بضاعة", 0, func(): picking = n]])
		else:
			row("%s %d/%d" % [Data.PRODUCTS[slot.product][0], slot.count, kind.cap], [
				["املى", 0, func(): game.fill(s, n)],
				["غيّر", 0, func(): picking = n],
				["شيل", 0, func(): game.empty_level(s, n)]])
	row("بيع القطعة دي بنص تمنها", [["بيع", 0, func(): game.sell_fixture(s)]])
