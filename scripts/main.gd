extends Node3D
## اللعبة: السوق والمخزن والرفوف والزباين والموظفين والأيام.

const SAVE := "user://save2.json"

var store: Store
var ui: UI
var camera: Camera3D

var money := 4000
var day := 1
var day_time := 0.0
var sold := 0
var served := 0
var lost := 0
var zones := [true, false, false, false]
var registers := 1
var cashiers := 0
var stockers := 0
var upgrades := {"register": 0, "ads": 0, "warehouse": 0, "staff": 0}
var fixtures := {}
var warehouse := {}
var order := {}
var delivery := -1.0
var prices: Array = []
var market: Array = []
var today := {"sales": 0, "goods": 0, "served": 0, "lost": 0}

var customers: Array = []
var queues: Array = [[], [], []]
var serve_time := [0.0, 0.0, 0.0]
var cashier_nodes: Array = []
var stocker_nodes: Array = []
var spawn_in := 3.0
var save_in := 5.0

var focus := Vector3(3.5, 0, 4.0)
var distance := 15.0
var touches := {}
var moved := 0.0
var shooting := false

func _ready() -> void:
	randomize()
	shooting = "--shot" in OS.get_cmdline_user_args()
	for p in Data.PRODUCTS:
		prices.append(p[4])
		market.append(p[3])
	fixtures[1] = _new_fixture("shelf")
	fixtures[2] = _new_fixture("produce")
	if not shooting:
		load_game()
	_scene()
	store = Store.new()
	store.game = self
	add_child(store)
	store.rebuild()
	ui = UI.new()
	ui.game = self
	add_child(ui)
	_staff()
	_camera()
	if shooting:
		_screenshots()
	elif day == 1 and warehouse.is_empty():
		ui.toast("ابدأ من «السوق»: اشتري بضاعة، وبعدين دوس على الرف", 8.0)

func _scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.53, 0.79, 0.93)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.77, 0.85)
	env.ambient_light_energy = 0.5
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(80, 80)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.48, 0.72, 0.45)
	mesh.material = mat
	ground.mesh = mesh
	ground.position.y = -0.05
	add_child(ground)
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 40
	add_child(camera)

func _camera() -> void:
	var dir := Vector3(0, sin(deg_to_rad(55)), cos(deg_to_rad(55)))
	camera.position = focus + dir * distance
	camera.look_at(focus)

# ---------- البضاعة والسوق ----------
func _new_fixture(type: String) -> Dictionary:
	var levels: Array = []
	for n in Data.FIXTURES[type].levels:
		levels.append({"product": -1, "count": 0})
	return {"type": type, "levels": levels}

func level() -> int:
	return 1 + int(sqrt(sold / 25.0))

func unlocked(p: int) -> bool:
	return Data.PRODUCTS[p][7] <= level()

func capacity() -> int:
	return 24 + 12 * upgrades.warehouse

func cartons() -> int:
	var total := 0
	for p in warehouse:
		total += ceili(float(warehouse[p]) / Data.PRODUCTS[p][2])
	for p in order:
		total += order[p]
	return total

func buy_carton(p: int) -> void:
	if cartons() >= capacity():
		ui.toast("المخزن مليان، كبّره من «المحل»")
		return
	if not pay(market[p]):
		return
	today.goods += market[p]
	order[p] = order.get(p, 0) + 1
	if delivery < 0:
		delivery = 12.0
		ui.toast("الطلب اتسجل، العربية جاية")

func _deliver() -> void:
	for p in order:
		warehouse[p] = warehouse.get(p, 0) + order[p] * Data.PRODUCTS[p][2]
	order.clear()
	delivery = -1.0
	store.truck()
	store.refresh_warehouse()
	ui.toast("البضاعة وصلت المخزن")
	ui.refresh_panel()

func assign(s: int, level_index: int, p: int) -> void:
	empty_level(s, level_index)
	fixtures[s].levels[level_index] = {"product": p, "count": 0}
	fill(s, level_index)

func fill(s: int, level_index: int) -> void:
	var slot: Dictionary = fixtures[s].levels[level_index]
	var p: int = slot.product
	if p < 0:
		return
	var room: int = Data.FIXTURES[fixtures[s].type].cap - slot.count
	var amount := mini(room, int(warehouse.get(p, 0)))
	if amount <= 0:
		if room > 0:
			ui.toast("مفيش %s في المخزن، اشتري من السوق" % Data.PRODUCTS[p][0])
	else:
		slot.count += amount
		warehouse[p] -= amount
		if warehouse[p] <= 0:
			warehouse.erase(p)
		store.refresh_warehouse()
	store.refresh_fixture(s)

func fill_all() -> void:
	for s in fixtures:
		for n in fixtures[s].levels.size():
			var slot: Dictionary = fixtures[s].levels[n]
			if slot.product >= 0 and warehouse.get(slot.product, 0) > 0:
				fill(s, n)

func empty_level(s: int, level_index: int) -> void:
	var slot: Dictionary = fixtures[s].levels[level_index]
	if slot.product >= 0 and slot.count > 0:
		warehouse[slot.product] = warehouse.get(slot.product, 0) + slot.count
	fixtures[s].levels[level_index] = {"product": -1, "count": 0}
	store.refresh_fixture(s)
	store.refresh_warehouse()

func buy_fixture(s: int, type: String) -> void:
	if fixtures.has(s) or not pay(Data.FIXTURES[type].price):
		return
	fixtures[s] = _new_fixture(type)
	_changed("اتركّب " + Data.FIXTURES[type].name)

func sell_fixture(s: int) -> void:
	for n in fixtures[s].levels.size():
		empty_level(s, n)
	money += int(Data.FIXTURES[fixtures[s].type].price / 2)
	fixtures.erase(s)
	ui.open("")
	_changed("بعت الرف")

func change_price(p: int, direction: int) -> void:
	var step := maxi(1, int(Data.PRODUCTS[p][4] / 20))
	prices[p] = clampi(prices[p] + direction * step, 1, Data.PRODUCTS[p][4] * 3)

# ---------- الموظفين ----------
func _staff() -> void:
	while cashier_nodes.size() < cashiers:
		var c := Actor.new()
		c.setup(Color.WHITE)
		c.position = Store.world(Data.REGISTERS[cashier_nodes.size()] + Vector2i(0, -1))
		add_child(c)
		cashier_nodes.append(c)
	while stocker_nodes.size() < stockers:
		var s := Actor.new()
		s.setup(Color(0.7, 1.0, 0.75))
		s.position = Store.world(Vector2i(stocker_nodes.size(), 5))
		add_child(s)
		stocker_nodes.append({"actor": s, "target": -1, "wait": 0.0})

func _needy() -> Array:
	var best: Array = []
	var ratio := 0.6
	for s in fixtures:
		var cap: int = Data.FIXTURES[fixtures[s].type].cap
		for n in fixtures[s].levels.size():
			var slot: Dictionary = fixtures[s].levels[n]
			if slot.product < 0 or warehouse.get(slot.product, 0) <= 0:
				continue
			var r := float(slot.count) / cap
			if r < ratio and not stocker_nodes.any(func(w): return w.target == [s, n]):
				ratio = r
				best = [s, n]
	return best

func _stockers(delta: float) -> void:
	var slots := Data.slots()
	for worker in stocker_nodes:
		var actor: Actor = worker.actor
		actor.speed = 1.6 + 0.3 * upgrades.staff
		if worker.target.is_empty():
			var target := _needy()
			if not target.is_empty():
				worker.target = target
				worker.wait = 2.5 - 0.3 * upgrades.staff
				actor.path = store.route(actor.position, slots[target[0]][1] + Vector2i(0, 1))
		elif actor.arrived():
			actor.face(Vector3(0, 0, -1))
			actor.play("pick-up")
			worker.wait -= delta
			if worker.wait <= 0:
				if fixtures.has(worker.target[0]):
					fill(worker.target[0], worker.target[1])
				worker.target = []
				actor.play("idle")

# ---------- الزباين ----------
func max_customers() -> int:
	return 3 + 2 * zones.count(true) + 2 * upgrades.ads

func _where(p: int) -> Array:
	for s in fixtures:
		for n in fixtures[s].levels.size():
			var slot: Dictionary = fixtures[s].levels[n]
			if slot.product == p and slot.count > 0:
				return [s, n]
	return []

func _spawn() -> void:
	var shown: Array = []
	var others: Array = []
	for p in Data.PRODUCTS.size():
		if not _where(p).is_empty():
			shown.append(p)
		elif unlocked(p):
			others.append(p)
	if shown.is_empty():
		return
	shown.shuffle()
	var wanted: Array = shown.slice(0, randi_range(1, mini(5, shown.size())))
	if not others.is_empty() and randf() < 0.2:
		wanted.append(others.pick_random())
	var actor := Actor.new()
	actor.setup(Color.from_hsv(randf(), randf_range(0.2, 0.55), randf_range(0.8, 1.0)))
	actor.position = Vector3(Data.DOOR.x, 0, 9.3)
	actor.speed = randf_range(1.4, 1.9)
	actor.path = [Store.world(Data.DOOR)]
	add_child(actor)
	actor.scale *= randf_range(0.88, 1.08)
	customers.append({"actor": actor, "list": wanted, "bill": 0, "state": "shop", "wait": 1.0, "patience": 50.0, "register": -1})

func _say(at: Vector3, text: String, color: Color) -> void:
	var label := store.text3d(text, at + Vector3(0, 1.3, 0), 52, color)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y + 0.8, 1.2)
	tween.tween_callback(label.queue_free)

func _leave(c: Dictionary) -> void:
	c.state = "leave"
	var actor: Actor = c.actor
	actor.path = store.route(actor.position, Data.DOOR)
	actor.path.append(Vector3(Data.DOOR.x, 0, 9.8))

func _customers(delta: float) -> void:
	var slots := Data.slots()
	for c in customers.duplicate():
		var actor: Actor = c.actor
		if c.state == "leave":
			if actor.arrived():
				customers.erase(c)
				actor.queue_free()
		elif c.state == "queue":
			c.patience -= delta
			if c.patience <= 0:
				queues[c.register].erase(c)
				_unhappy(c, "اتأخرتوا عليا!")
				_line_up(c.register)
		elif actor.arrived():
			if c.list.is_empty():
				if c.bill > 0:
					_join_queue(c)
				else:
					_unhappy(c, "هشتري من حتة تانية")
				continue
			var p: int = c.list[0]
			var found := _where(p)
			if found.is_empty():
				_say(actor.position, "مفيش %s؟" % Data.PRODUCTS[p][0], Color(1, 0.7, 0.3))
				c.list.pop_front()
				continue
			var spot: Vector2i = slots[found[0]][1] + Vector2i(0, 1)
			if store.cell_of(actor.position) != spot:
				actor.path = store.route(actor.position, spot)
				c.wait = 1.4
				continue
			actor.face(Vector3(0, 0, -1))
			actor.play("pick-up")
			c.wait -= delta
			if c.wait <= 0:
				if prices[p] > Data.PRODUCTS[p][4] * randf_range(1.08, 1.45):
					_say(actor.position, "%s غالي!" % Data.PRODUCTS[p][0], Color(1, 0.4, 0.4))
				else:
					var slot: Dictionary = fixtures[found[0]].levels[found[1]]
					var take := mini(int(slot.count), randi_range(1, 3))
					slot.count -= take
					c.bill += take * prices[p]
					sold += take
					store.refresh_fixture(found[0])
				c.list.pop_front()
				c.wait = 1.4
				actor.play("idle")

func _unhappy(c: Dictionary, text: String) -> void:
	lost += 1
	today.lost += 1
	_say(c.actor.position, text, Color(1, 0.4, 0.4))
	_leave(c)

func _join_queue(c: Dictionary) -> void:
	var best := 0
	for r in registers:
		if queues[r].size() < queues[best].size():
			best = r
	c.register = best
	c.state = "queue"
	queues[best].append(c)
	_line_up(best)

func _line_up(r: int) -> void:
	var front: Vector2i = Data.REGISTERS[r] + Vector2i(0, 1)
	for n in queues[r].size():
		var actor: Actor = queues[r][n].actor
		var spot := Store.world(front) + Vector3(0, 0, 0.55 * n)
		if n == 0 or actor.position.z < front.y - 0.5:
			actor.path = store.route(actor.position, front)
			actor.path.append(spot)
		else:
			actor.path = [spot]

func _registers(delta: float) -> void:
	for r in registers:
		if queues[r].is_empty() or not queues[r][0].actor.arrived():
			serve_time[r] = 0.0
			continue
		queues[r][0].actor.face(Vector3(0, 0, -1))
		if r < cashiers:
			serve_time[r] += delta
			if serve_time[r] >= 3.0 - 0.45 * upgrades.register:
				checkout(r)

func checkout(r: int) -> void:
	if queues[r].is_empty() or not queues[r][0].actor.arrived():
		return
	var c: Dictionary = queues[r].pop_front()
	money += c.bill
	served += 1
	today.served += 1
	today.sales += c.bill
	serve_time[r] = 0.0
	_say(c.actor.position, "+%d ج" % c.bill, Color(0.4, 1, 0.5))
	_leave(c)
	_line_up(r)

# ---------- الشراء ----------
func pay(price: int) -> bool:
	if money < price:
		ui.toast("الفلوس مش كفاية، محتاج %d ج" % price)
		return false
	money -= price
	return true

func buy_zone(i: int) -> void:
	if not zones[i] and pay(Data.ZONES[i].price):
		zones[i] = true
		_changed("مبروك التوسعة: " + Data.ZONES[i].name)

func buy_register() -> void:
	if registers < 3 and pay(Data.REGISTER_PRICES[registers]):
		registers += 1
		_changed("كاشير جديد")

func hire_cashier() -> void:
	if cashiers >= registers:
		ui.toast("اشتري ماكينة كاشير الأول")
	elif pay(Data.CASHIER_PRICES[cashiers]):
		cashiers += 1
		_staff()
		_changed("عيّنت كاشير")

func hire_stocker() -> void:
	if stockers < 3 and pay(Data.STOCKER_PRICES[stockers]):
		stockers += 1
		_staff()
		_changed("عيّنت عامل رفوف")

func upgrade_price(key: String) -> int:
	return Data.UPGRADES[key].base * (upgrades[key] + 1) * (upgrades[key] + 1)

func upgrade(key: String) -> void:
	if upgrades[key] < Data.UPGRADES[key].max and pay(upgrade_price(key)):
		upgrades[key] += 1
		_changed("تم التطوير")

func _changed(message: String) -> void:
	store.rebuild()
	ui.toast(message)
	ui.refresh_panel()
	save_game()

# ---------- اليوم ----------
func rent() -> int:
	return 100 * zones.count(true)

func wages() -> int:
	return cashiers * Data.CASHIER_WAGE + stockers * Data.STOCKER_WAGE

func _end_day() -> void:
	var cost := rent() + wages()
	money = maxi(0, money - cost)
	var report := "المبيعات: %d ج\nمشتريات السوق: %d ج\nإيجار ومرتبات: %d ج\nزباين مبسوطين: %d\nزباين زعلانين: %d" % [today.sales, today.goods, cost, today.served, today.lost]
	ui.report("تقرير يوم %d" % day, report)
	day += 1
	day_time = 0.0
	today = {"sales": 0, "goods": 0, "served": 0, "lost": 0}
	for p in Data.PRODUCTS.size():
		market[p] = int(round(Data.PRODUCTS[p][3] * randf_range(0.9, 1.12)))
	ui.refresh_panel()
	save_game()

# ---------- الحلقة ----------
func _process(delta: float) -> void:
	day_time += delta
	if day_time >= Data.DAY_SECONDS:
		_end_day()
	if delivery >= 0:
		delivery -= delta
		if delivery < 0:
			delivery = 0.0
			_deliver()
	spawn_in -= delta
	if spawn_in <= 0 and customers.size() < max_customers():
		_spawn()
		spawn_in = randf_range(3.5, 7.0) / (1.0 + 0.25 * upgrades.ads)
	_customers(delta)
	_registers(delta)
	_stockers(delta)
	var waiting := 0
	for r in registers:
		if r >= cashiers:
			waiting += queues[r].size()
	ui.update_top(waiting)
	save_in -= delta
	if save_in <= 0:
		save_in = 5.0
		save_game()

func serve_manual() -> void:
	for r in range(cashiers, registers):
		if not queues[r].is_empty() and queues[r][0].actor.arrived():
			checkout(r)
			return
	ui.toast("الزبون لسه ما وصلش")

# ---------- اللمس ----------
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			if touches.size() == 1:
				moved = 0.0
			else:
				moved = 100.0
		else:
			touches.erase(event.index)
			if touches.is_empty() and moved < 25.0:
				_tap(event.position)
	elif event is InputEventScreenDrag and touches.has(event.index):
		moved += event.relative.length()
		if touches.size() >= 2:
			var points: Array = touches.values()
			var before: float = points[0].distance_to(points[1])
			touches[event.index] = event.position
			points = touches.values()
			var after: float = points[0].distance_to(points[1])
			if after > 1.0:
				distance = clampf(distance * before / after, 8.0, 30.0)
		else:
			touches[event.index] = event.position
			var k := distance * 0.0011
			focus.x = clampf(focus.x - event.relative.x * k, -3.0, 15.0)
			focus.z = clampf(focus.z - event.relative.y * k, -7.0, 8.0)
		_camera()

func _tap(screen: Vector2) -> void:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var hit = Plane(Vector3.UP, 0.4).intersects_ray(from, dir)
	if hit == null:
		return
	var at := Vector2(hit.x, hit.z)
	for r in registers:
		if at.distance_to(Vector2(Data.REGISTERS[r]) + Vector2(0, 0.5)) < 1.0:
			checkout(r)
			return
	var slots := Data.slots()
	for s in slots.size():
		var cell: Vector2i = slots[s][1]
		if zones[slots[s][0]] and absf(at.x - cell.x) < 0.9 and absf(at.y - cell.y) < 0.75:
			ui.open_fixture(s)
			return
	if at.x < -0.8 and at.x > -4.2:
		ui.open("stock")
		return
	for i in Data.ZONES.size():
		if not zones[i] and Data.ZONES[i].rect.has_point(Vector2i(roundi(at.x), roundi(at.y))):
			ui.open("shop")
			return

# ---------- الحفظ ----------
func save_game() -> void:
	if shooting:
		return
	var data := {"money": money, "day": day, "day_time": day_time, "sold": sold, "served": served, "lost": lost,
		"zones": zones, "registers": registers, "cashiers": cashiers, "stockers": stockers, "upgrades": upgrades,
		"fixtures": fixtures, "warehouse": warehouse, "order": order, "prices": prices, "market": market, "today": today}
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not data is Dictionary:
		return
	money = int(data.money)
	day = int(data.day)
	day_time = data.day_time
	sold = int(data.sold)
	served = int(data.served)
	lost = int(data.lost)
	registers = int(data.registers)
	cashiers = int(data.cashiers)
	stockers = int(data.stockers)
	for i in zones.size():
		zones[i] = bool(data.zones[i])
	for key in upgrades:
		upgrades[key] = int(data.upgrades.get(key, 0))
	for key in today:
		today[key] = int(data.today.get(key, 0))
	for p in mini(prices.size(), data.prices.size()):
		prices[p] = int(data.prices[p])
		market[p] = int(data.market[p])
	fixtures.clear()
	for key in data.fixtures:
		var saved: Dictionary = data.fixtures[key]
		var levels: Array = []
		for slot in saved.levels:
			levels.append({"product": int(slot.product), "count": int(slot.count)})
		fixtures[int(key)] = {"type": saved.type, "levels": levels}
	for key in data.warehouse:
		warehouse[int(key)] = int(data.warehouse[key])
	for key in data.order:
		order[int(key)] = int(data.order[key])
	if not order.is_empty():
		delivery = 5.0

func _notification(what: int) -> void:
	if store and (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST):
		save_game()

# ---------- تصوير تلقائي للمراجعة على GitHub ----------
func _screenshots() -> void:
	var dir := OS.get_environment("SHOT_DIR")
	money = 200000
	sold = 3000
	for p in [0, 1, 3, 4]:
		buy_carton(p)
		buy_carton(p)
	await get_tree().create_timer(14.0).timeout
	for n in 3:
		assign(1, n, [0, 1, 2][n])
		assign(2, n, [3, 4, 3][n])
	Engine.time_scale = 4.0
	await get_tree().create_timer(30.0).timeout
	await _shot(dir + "/1-start.png")
	for i in range(1, 4):
		buy_zone(i)
	var types: Array = Data.FIXTURES.keys()
	var slots := Data.slots()
	for s in slots.size():
		if not fixtures.has(s):
			buy_fixture(s, types[s % types.size()])
	upgrades.warehouse = 40
	var by_type := {}
	for p in Data.PRODUCTS.size():
		var type: String = Data.PRODUCTS[p][1]
		if not by_type.has(type):
			by_type[type] = []
		by_type[type].append(p)
		for n in 5:
			buy_carton(p)
	_deliver()
	var used := {}
	for s in fixtures:
		var type: String = fixtures[s].type
		for n in fixtures[s].levels.size():
			var k: int = used.get(type, 0)
			assign(s, n, by_type[type][k % by_type[type].size()])
			used[type] = k + 1
	buy_register()
	buy_register()
	for n in 3:
		hire_cashier()
		hire_stocker()
	upgrade("ads")
	upgrade("ads")
	focus = Vector3(5.5, 0, 1)
	distance = 25.0
	_camera()
	await get_tree().create_timer(60.0).timeout
	await _shot(dir + "/2-full.png")
	focus = Vector3(3.5, 0, 3)
	distance = 11.0
	_camera()
	await get_tree().create_timer(3.0).timeout
	await _shot(dir + "/3-close.png")
	ui.open("market")
	await get_tree().create_timer(2.0).timeout
	await _shot(dir + "/4-market.png")
	ui.open_fixture(1)
	await get_tree().create_timer(2.0).timeout
	await _shot(dir + "/5-shelf.png")
	print("SHOTS DONE served=%d lost=%d" % [served, lost])
	get_tree().quit()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
