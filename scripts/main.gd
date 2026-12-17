extends Node3D
## اللعبة نفسها: الزباين والموظفين والفلوس والكاميرا.

const SAVE := "user://save.json"

var store: Store
var ui: UI
var camera: Camera3D
var money := 100
var served := 0
var lost := 0
var earned := 0
var cashiers := 0
var stockers := 0
var upgrades := {"register": 0, "ads": 0, "capacity": 0, "staff": 0}

var customers: Array = []
var queues: Array = [[], [], []]
var serve_time := [0.0, 0.0, 0.0]
var cashier_nodes: Array = []
var stocker_nodes: Array = []
var spawn_in := 2.0
var save_in := 5.0

var focus := Vector3(4, 0, 4.0)
var distance := 13.5
var touches := {}
var moved := 0.0
var shooting := false

func _ready() -> void:
	randomize()
	shooting = "--shot" in OS.get_cmdline_user_args()
	_scene()
	store = Store.new()
	add_child(store)
	if not shooting:
		load_game()
	store.rebuild()
	ui = UI.new()
	ui.game = self
	add_child(ui)
	_staff()
	_camera()
	if shooting:
		_screenshots()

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

func _stockers(delta: float) -> void:
	for worker in stocker_nodes:
		var actor: Actor = worker.actor
		actor.speed = 1.6 + 0.3 * upgrades.staff
		if worker.target < 0:
			var best := -1
			var ratio := 0.6
			for i in store.sections_owned:
				var r: float = float(store.stock.get(i, 0)) / store.cap(i)
				var taken := stocker_nodes.any(func(w): return w.target == i)
				if r < ratio and not taken and money >= Data.SECTIONS[i].cost:
					ratio = r
					best = i
			if best >= 0:
				worker.target = best
				worker.wait = 2.5 - 0.3 * upgrades.staff
				actor.path = store.route(actor.position, Data.SECTIONS[best].cell + Vector2i(0, 1))
		elif actor.arrived():
			actor.face(Vector3(0, 0, -1))
			actor.play("pick-up")
			worker.wait -= delta
			if worker.wait <= 0:
				restock(worker.target)
				worker.target = -1
				actor.play("idle")

# ---------- الزباين ----------
func max_customers() -> int:
	return 4 + 2 * store.zones_owned.count(true) + 2 * upgrades.ads

func _spawn() -> void:
	var wanted: Array = store.sections_owned.keys()
	wanted.shuffle()
	wanted = wanted.slice(0, randi_range(1, mini(4, wanted.size())))
	var actor := Actor.new()
	actor.setup(Color.from_hsv(randf(), 0.45, 1.0))
	actor.position = Vector3(Data.DOOR.x, 0, 9.5)
	actor.speed = randf_range(1.4, 1.9)
	actor.path = [Store.world(Data.DOOR)]
	add_child(actor)
	customers.append({"actor": actor, "list": wanted, "bill": 0, "state": "shop", "wait": 0.0, "patience": 45.0, "register": -1})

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
				lost += 1
				_say(actor.position, "اتأخرتوا!", Color(1, 0.4, 0.4))
				_leave(c)
		elif actor.arrived():
			if c.list.is_empty():
				if c.bill > 0:
					_join_queue(c)
				else:
					lost += 1
					_say(actor.position, "مفيش حاجة!", Color(1, 0.4, 0.4))
					_leave(c)
				continue
			var i: int = c.list[0]
			var spot: Vector2i = Data.SECTIONS[i].cell + Vector2i(0, 1)
			if store.cell_of(actor.position) != spot:
				actor.path = store.route(actor.position, spot)
				c.wait = 1.2
				continue
			actor.face(Vector3(0, 0, -1))
			actor.play("pick-up")
			c.wait -= delta
			if c.wait <= 0:
				var count: int = store.stock.get(i, 0)
				var take := mini(count, randi_range(1, 3))
				if take > 0:
					store.stock[i] = count - take
					c.bill += take * Data.SECTIONS[i].sell
					store.refresh(i)
				else:
					_say(actor.position, "خلصان!", Color(1, 0.7, 0.3))
				c.list.pop_front()
				c.wait = 1.2
				actor.play("idle")

func _join_queue(c: Dictionary) -> void:
	var best := 0
	for r in store.registers:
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
	for r in store.registers:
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
	earned += c.bill
	served += 1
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

func restock(i: int) -> void:
	var s: Dictionary = Data.SECTIONS[i]
	var have: int = store.stock.get(i, 0)
	var count := mini(store.cap(i) - have, money / int(s.cost))
	if count <= 0:
		ui.toast("الرف مليان" if have >= store.cap(i) else "مفيش فلوس للبضاعة")
		return
	money -= count * s.cost
	store.stock[i] = have + count
	store.refresh(i)

func restock_all() -> void:
	for i in store.sections_owned:
		if store.stock.get(i, 0) < store.cap(i):
			restock(i)

func buy_section(i: int) -> void:
	if store.sections_owned.has(i) or not store.zones_owned[Data.SECTIONS[i].zone]:
		return
	if pay(Data.SECTIONS[i].buy):
		store.sections_owned[i] = true
		store.stock[i] = 6
		_changed("اشتريت قسم " + Data.SECTIONS[i].name)

func buy_zone(i: int) -> void:
	if not store.zones_owned[i] and pay(Data.ZONES[i].price):
		store.zones_owned[i] = true
		_changed("مبروك التوسعة: " + Data.ZONES[i].name)

func buy_register() -> void:
	if store.registers < 3 and pay(Data.REGISTER_PRICES[store.registers]):
		store.registers += 1
		_changed("كاشير جديد")

func hire_cashier() -> void:
	if cashiers >= store.registers:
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
		store.capacity_level = upgrades.capacity
		_changed("تم التطوير")

func _changed(message: String) -> void:
	store.rebuild()
	ui.toast(message)
	ui.refresh_panel()
	save_game()

# ---------- الحلقة ----------
func _process(delta: float) -> void:
	spawn_in -= delta
	if spawn_in <= 0 and customers.size() < max_customers():
		_spawn()
		spawn_in = randf_range(3.0, 6.0) / (1.0 + 0.25 * upgrades.ads)
	_customers(delta)
	_registers(delta)
	_stockers(delta)
	var waiting := 0
	for r in store.registers:
		if r >= cashiers:
			waiting += queues[r].size()
	ui.update_top(waiting)
	save_in -= delta
	if save_in <= 0:
		save_in = 5.0
		save_game()

func serve_manual() -> void:
	for r in range(cashiers, store.registers):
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
			focus.x = clampf(focus.x - event.relative.x * k, -1.0, 15.0)
			focus.z = clampf(focus.z - event.relative.y * k, -7.0, 8.0)
		_camera()

func _tap(screen: Vector2) -> void:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var hit = Plane(Vector3.UP, 0.4).intersects_ray(from, dir)
	if hit == null:
		return
	var at := Vector2(hit.x, hit.z)
	for r in store.registers:
		if at.distance_to(Vector2(Data.REGISTERS[r]) + Vector2(0, 0.5)) < 1.0:
			checkout(r)
			return
	for i in Data.SECTIONS.size():
		var s: Dictionary = Data.SECTIONS[i]
		if store.zones_owned[s.zone] and at.distance_to(Vector2(s.cell)) < 0.75:
			if store.sections_owned.has(i):
				restock(i)
			else:
				buy_section(i)
			return
	for i in Data.ZONES.size():
		if not store.zones_owned[i] and Data.ZONES[i].rect.has_point(Vector2i(roundi(at.x), roundi(at.y))):
			ui.open("expand")
			return

# ---------- الحفظ ----------
func save_game() -> void:
	if shooting:
		return
	var data := {"money": money, "served": served, "lost": lost, "earned": earned, "cashiers": cashiers,
		"stockers": stockers, "upgrades": upgrades, "zones": store.zones_owned, "registers": store.registers,
		"sections": store.sections_owned.keys(), "stock": store.stock}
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
	served = int(data.served)
	lost = int(data.lost)
	earned = int(data.earned)
	cashiers = int(data.cashiers)
	stockers = int(data.stockers)
	for key in upgrades:
		upgrades[key] = int(data.upgrades.get(key, 0))
	store.capacity_level = upgrades.capacity
	store.registers = int(data.registers)
	for i in store.zones_owned.size():
		store.zones_owned[i] = bool(data.zones[i])
	store.sections_owned.clear()
	for i in data.sections:
		store.sections_owned[int(i)] = true
	store.stock.clear()
	for key in data.stock:
		store.stock[int(key)] = int(data.stock[key])

func _notification(what: int) -> void:
	if store and (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST):
		save_game()

# ---------- تصوير تلقائي للمراجعة على GitHub ----------
func _screenshots() -> void:
	var dir := OS.get_environment("SHOT_DIR")
	Engine.time_scale = 4.0
	await get_tree().create_timer(30.0).timeout
	await _shot(dir + "/1-start.png")
	money = 100000
	for i in range(1, 4):
		buy_zone(i)
	for i in Data.SECTIONS.size():
		buy_section(i)
	buy_register()
	buy_register()
	for n in 3:
		hire_cashier()
		hire_stocker()
	upgrade("ads")
	upgrade("ads")
	focus = Vector3(7, 0, 1)
	distance = 24.0
	_camera()
	await get_tree().create_timer(60.0).timeout
	await _shot(dir + "/2-full.png")
	ui.open("sections")
	await get_tree().create_timer(2.0).timeout
	await _shot(dir + "/3-menu.png")
	print("SHOTS DONE served=%d lost=%d" % [served, lost])
	get_tree().quit()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
