extends Node3D
## اللعبة: السوق والمخزن والرفوف والزباين والموظفين والمنافسين والفروع.

const SAVE := "user://save3.json"

var store: Store
var ui: UI
var sfx: Sfx
var camera: Camera3D
var sun: DirectionalLight3D
var env: Environment

var money := 3000
var xp := 0
var day := 1
var day_time := 0.0
var sold := 0
var served := 0
var lost := 0
var earned_total := 0
var rating := 0.8
var zones := [true, false, false, false, false, false]
var registers := 1
var cashiers: Array = []
var stockers: Array = []
var upgrades := {"ads": 0, "warehouse": 0, "shelves": 0, "decor": 0}
var fixtures := {}
var warehouse := {}
var orders: Array = []
var prices: Array = []
var market: Array = []
var market_cart := {}
var auto_order := {}
var supplier := 0
var branches := {}
var comps: Array = []
var history_me: Array = []
var campaign := false
var event_id := 0
var today := {"sales": 0, "goods": 0, "served": 0, "lost": 0, "wages": 0}
var achieved := {}
var settings := {"sound": true, "shadows": true}
var speed := 1

# الزباين بيدخلوا ويخرجوا من برا الخريطة، من أول الرصيف
const SPAWN_X := -34.0

var customers: Array = []
var queues: Array = [[], [], []]
var serve_time := [0.0, 0.0, 0.0]
var cashier_nodes: Array = []
var stocker_nodes: Array = []
var spawn_in := 3.0
var save_in := 8.0
var slow_in := 0.0
var power_cache := 1.0
var share_cache := 0.25

var focus := Vector3(3.5, 0, 4.0)
var distance := 15.0
var touches := {}
var moved := 0.0
var shooting := false

func _ready() -> void:
	randomize()
	shooting = "--shot" in OS.get_cmdline_user_args()
	sfx = Sfx.new()
	add_child(sfx)
	for p in Data.PRODUCTS:
		prices.append(p[4])
		market.append(p[3])
	for c in Data.COMPETITORS:
		comps.append({"name": c.name, "power": c.power, "growth": c.growth, "revenue": 0, "history": []})
	fixtures[1] = _new_fixture("shelf")
	fixtures[2] = _new_fixture("produce")
	if not shooting:
		load_game()
	sfx.enabled = settings.sound
	_scene()
	store = Store.new()
	store.game = self
	add_child(store)
	store.rebuild()
	ui = UI.new()
	ui.game = self
	ui.sfx = sfx
	add_child(ui)
	_staff()
	_camera()
	if shooting:
		_screenshots()
	elif day == 1 and warehouse.is_empty() and orders.is_empty():
		ui.toast("ابدأ من «السوق»: اشتري بضاعة، وبعدين دوس على الرف", 8.0)

func _scene() -> void:
	env = Environment.new()
	# سما نهار حقيقية، وإضاءة من السما نفسها، وضباب خفيف يدي عمق للمنظر
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.9, 0.96)
	env.fog_density = 0.0035
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -32, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.1
	sun.shadow_enabled = settings.shadows
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(90, 90)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.74, 0.46)
	mesh.material = mat
	ground.mesh = mesh
	ground.position.y = -0.05
	add_child(ground)
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 40
	add_child(camera)
	_daylight()

func _daylight() -> void:
	var t := day_time / Data.DAY_SECONDS
	var h := clampf(1.0 - absf(t - 0.4) * 1.9, 0.12, 1.0)
	sun.rotation_degrees = Vector3(-(14.0 + 48.0 * h), -40.0 + 55.0 * t, 0)
	sun.light_energy = 0.25 + 0.55 * h
	sun.light_color = Color(1.0, 0.72, 0.5).lerp(Color(1, 0.97, 0.9), clampf(h * 1.6, 0, 1))
	var dusk := Color(0.98, 0.6, 0.45)
	var c := Color(0.07, 0.1, 0.25).lerp(dusk, clampf(h * 3.0, 0, 1))
	c = c.lerp(Color(0.5, 0.78, 0.98), clampf(h * 1.6 - 0.45, 0, 1))
	env.background_color = c
	env.ambient_light_color = Color(0.45, 0.5, 0.75).lerp(Color(0.85, 0.87, 0.95), h)
	env.ambient_light_energy = 0.4 + 0.3 * h

func _camera() -> void:
	var dir := Vector3(0, sin(deg_to_rad(55)), cos(deg_to_rad(55)))
	camera.position = focus + dir * distance
	camera.look_at(focus)

# ---------- المستوى والإحصائيات ----------
func level() -> int:
	return 1 + int(pow(xp / 120.0, 0.55))

func level_floor(l: int) -> float:
	return 120.0 * pow(float(l - 1), 1.0 / 0.55)

func add_xp(n: int) -> void:
	var before := level()
	xp += n
	if level() > before:
		var bonus := level() * 1500
		money += bonus
		sfx.play("levelup")
		ui.banner("مستوى جديد: %d" % level(), "مكافأة %s ج + بضاعة جديدة" % ui.fmt(bonus))

func stat(key: String) -> int:
	match key:
		"sold": return sold
		"served": return served
		"earned": return earned_total
		"day": return day
		"level": return level()
		"branches": return branches.size()
		"staff": return cashiers.size() + stockers.size()
		"zones": return zones.count(true)
		"fixtures": return fixtures.size()
	return 0

func check_achievements() -> void:
	for a in Data.ACHIEVEMENTS:
		if not achieved.has(a[0]) and stat(a[2]) >= a[3]:
			achieved[a[0]] = true
			money += a[4]
			sfx.play("levelup")
			ui.banner("إنجاز: " + a[0], "مكافأة %s ج" % ui.fmt(a[4]))

# ---------- المنافسة ----------
func compute_power() -> float:
	var ratios := 0.0
	var n := 0
	for p in prices.size():
		if not _where(p).is_empty():
			ratios += float(prices[p]) / Data.PRODUCTS[p][4]
			n += 1
	var ratio := ratios / n if n > 0 else 1.0
	var price_factor := clampf(1.5 - 0.5 * ratio, 0.6, 1.25)
	return (0.6 + 0.8 * rating) * (1.0 + 0.12 * upgrades.ads) * (1.0 + 0.08 * zones.count(true)) \
		* (1.0 + 0.06 * upgrades.decor) * (1.35 if campaign else 1.0) * price_factor

func flow() -> float:
	return clampf(share_cache * 4.0, 0.5, 2.4) * Data.EVENTS[event_id].flow

# ---------- البضاعة ----------
func _new_fixture(type: String) -> Dictionary:
	var levels: Array = []
	for n in Data.FIXTURES[type].levels:
		levels.append({"product": -1, "count": 0})
	return {"type": type, "levels": levels}

func fix_cap(type: String) -> int:
	return int(Data.FIXTURES[type].cap * (1.0 + 0.25 * upgrades.shelves))

func unlocked(p: int) -> bool:
	return Data.PRODUCTS[p][7] <= level()

func capacity() -> int:
	return 24 + 12 * upgrades.warehouse

func cartons() -> int:
	var total := 0
	for p in warehouse:
		total += ceili(float(warehouse[p]) / Data.PRODUCTS[p][2])
	for o in orders:
		for p in o.items:
			total += int(o.items[p])
	return total

func cart_count() -> int:
	var n := 0
	for p in market_cart:
		n += int(market_cart[p])
	return n

func unit_price(p: int) -> int:
	return int(round(market[p] * Data.SUPPLIERS[supplier].mult))

func cart_total() -> int:
	var total := 0
	for p in market_cart:
		total += unit_price(p) * int(market_cart[p])
	return total

func cart_change(p: int, delta: int) -> void:
	var n: int = maxi(0, int(market_cart.get(p, 0)) + delta)
	if n == 0:
		market_cart.erase(p)
	else:
		market_cart[p] = n

func place_order() -> void:
	if market_cart.is_empty():
		ui.toast("السلة فاضية")
		sfx.play("error")
		return
	if cartons() + cart_count() > capacity():
		ui.toast("المخزن مش هيشيل كل ده، كبّره من «المحل»")
		sfx.play("error")
		return
	var total := cart_total()
	if not pay(total):
		return
	today.goods += total
	var order := {"items": market_cart.duplicate(), "eta": Data.SUPPLIERS[supplier].time, "supplier": supplier}
	orders.append(order)
	market_cart.clear()
	sfx.play("buy")
	ui.toast("الطلب اتسجل، العربية جاية")
	ui.refresh()
	save_game()

func _deliver(order: Dictionary) -> void:
	for p in order.items:
		warehouse[int(p)] = warehouse.get(int(p), 0) + int(order.items[p]) * Data.PRODUCTS[int(p)][2]
	orders.erase(order)
	store.truck()
	store.refresh_warehouse()
	sfx.play("truck")
	ui.toast("البضاعة وصلت المخزن")
	ui.refresh()

func assign(s: int, level_index: int, p: int) -> void:
	empty_level(s, level_index)
	fixtures[s].levels[level_index] = {"product": p, "count": 0}
	fill(s, level_index)

func fill(s: int, level_index: int) -> void:
	var slot: Dictionary = fixtures[s].levels[level_index]
	var p: int = slot.product
	if p < 0:
		return
	var room: int = fix_cap(fixtures[s].type) - int(slot.count)
	var amount := mini(room, int(warehouse.get(p, 0)))
	if amount > 0:
		slot.count += amount
		warehouse[p] -= amount
		if warehouse[p] <= 0:
			warehouse.erase(p)
		store.refresh_warehouse()
		sfx.play("pick")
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
		warehouse[slot.product] = warehouse.get(slot.product, 0) + int(slot.count)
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
	ui.close()
	_changed("بعت الرف")

func change_price(p: int, direction: int) -> void:
	var step := maxi(1, int(Data.PRODUCTS[p][4] / 20))
	prices[p] = clampi(prices[p] + direction * step, 1, Data.PRODUCTS[p][4] * 3)
	sfx.play("click")

# ---------- الموظفين ----------
func staff_name() -> String:
	return Data.STAFF_NAMES.pick_random()

func _staff() -> void:
	while cashier_nodes.size() < cashiers.size():
		var c := Actor.new()
		c.setup("", false, true)
		c.position = Store.world(Data.REGISTERS[cashier_nodes.size()] + Vector2i(0, -1))
		add_child(c)
		cashier_nodes.append(c)
	while stocker_nodes.size() < stockers.size():
		var s := Actor.new()
		s.setup("worker")
		s.position = Store.world(Vector2i(stocker_nodes.size(), 5))
		add_child(s)
		stocker_nodes.append({"actor": s, "target": [], "wait": 0.0})

func _needy() -> Array:
	var best: Array = []
	var ratio := 0.6
	for s in fixtures:
		var cap := fix_cap(fixtures[s].type)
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
	for i in stocker_nodes.size():
		var worker: Dictionary = stocker_nodes[i]
		var actor: Actor = worker.actor
		var lvl: int = stockers[i].level
		actor.speed = 1.6 + 0.3 * lvl
		if worker.target.is_empty():
			var target := _needy()
			if not target.is_empty():
				worker.target = target
				worker.wait = 2.6 - 0.35 * lvl
				actor.path = store.route(actor.position, slots[target[0]][1] + Vector2i(0, 1))
		elif actor.arrived():
			actor.face(Vector3(0, 0, -1))
			actor.play("interact-right")
			worker.wait -= delta
			if worker.wait <= 0:
				if fixtures.has(worker.target[0]):
					fill(worker.target[0], worker.target[1])
				worker.target = []
				actor.play("idle")

func hire(kind: String) -> void:
	var list: Array = cashiers if kind == "cashier" else stockers
	if list.size() >= 3:
		return
	if kind == "cashier" and cashiers.size() >= registers:
		ui.toast("اشتري ماكينة كاشير الأول")
		sfx.play("error")
		return
	var price: int = Data.CASHIER_PRICES[list.size()] if kind == "cashier" else Data.STOCKER_PRICES[list.size()]
	if pay(price):
		list.append({"name": staff_name(), "level": 0})
		_staff()
		_changed("عيّنت موظف جديد")

func train_cost(level_now: int) -> int:
	return 700 * (level_now + 1) * (level_now + 1)

func train(kind: String, i: int) -> void:
	var list: Array = cashiers if kind == "cashier" else stockers
	if list[i].level >= 5:
		return
	if pay(train_cost(list[i].level)):
		list[i].level += 1
		_changed("اتدرّب وبقى أسرع")

func wages() -> int:
	var total := 0
	for c in cashiers:
		total += 60 + 20 * int(c.level)
	for s in stockers:
		total += 50 + 15 * int(s.level)
	return total

func rent() -> int:
	return 150 * zones.count(true) + 40 * branches.size()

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
	var wanted: Array = shown.slice(0, randi_range(1, mini(6, shown.size())))
	if not others.is_empty() and randf() < 0.2:
		wanted.append(others.pick_random())
	var actor := Actor.new()
	# الزبون بياخد عربية من الرصة اللي قدام المحل، ولو مفيش عربيات بيدخل من غيرها
	var took_cart := store.take_cart()
	actor.setup(Actor.CIVILIANS.pick_random(), took_cart)
	actor.position = Vector3(SPAWN_X, 0, 9.3)
	actor.speed = randf_range(1.3, 1.9)
	actor.path = [store.cart_stop(), Vector3(Data.DOOR.x, 0, 9.3), Store.world(Data.DOOR)]
	if not took_cart:
		actor.path = [Vector3(Data.DOOR.x, 0, 9.3), Store.world(Data.DOOR)]
	add_child(actor)
	actor.scale *= randf_range(0.9, 1.08)
	customers.append({"actor": actor, "list": wanted, "bill": 0, "state": "shop", "wait": 1.0,
		"patience": 45.0 + 7.0 * upgrades.decor, "register": -1})

func _say(at: Vector3, text: String, color: Color) -> void:
	var label := store.text3d(text, at + Vector3(0, 1.4, 0), 54, color)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y + 0.9, 1.2)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.2).set_delay(0.5)
	tween.tween_callback(label.queue_free)

func _coins(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 12
	p.lifetime = 0.9
	p.explosiveness = 1.0
	var m := BoxMesh.new()
	m.size = Vector3(0.14, 0.14, 0.04)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.8, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(1, 0.7, 0.1)
	m.material = mat
	p.mesh = m
	p.direction = Vector3.UP
	p.spread = 45.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0, -9, 0)
	p.position = at + Vector3(0, 1.0, 0)
	add_child(p)
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)

func _leave(c: Dictionary) -> void:
	c.state = "leave"
	var actor: Actor = c.actor
	actor.path = store.route(actor.position, Data.DOOR)
	actor.path.append(Vector3(Data.DOOR.x, 0, 9.8))
	actor.path.append(Vector3(SPAWN_X, 0, 9.8))

func _unhappy(c: Dictionary, text: String) -> void:
	lost += 1
	today.lost += 1
	rating = lerpf(rating, 0.0, 0.05)
	_say(c.actor.position, text, Color(1, 0.4, 0.4))
	c.actor.emote("emote-no", 1.0)
	_leave(c)

func _customers(delta: float) -> void:
	var slots := Data.slots()
	for c in customers.duplicate():
		var actor: Actor = c.actor
		if c.state == "leave":
			if actor.arrived():
				# الزبون بيرجع العربية مكانها قبل ما يمشي
				customers.erase(c)
				actor.queue_free()
		elif c.state == "queue":
			c.patience -= delta
			if c.patience <= 0:
				queues[c.register].erase(c)
				_unhappy(c, "اتأخرتوا عليا!")
				_line_up(c.register)
		elif actor.arrived() and actor.busy <= 0.0:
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
			actor.play("interact-right")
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
					add_xp(take)
					store.refresh_fixture(found[0])
					sfx.play("pick")
				c.list.pop_front()
				c.wait = 1.4
				actor.play("idle")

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
		var spot := Store.world(front) + Vector3(0, 0, 0.7 * n)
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
		if r < cashiers.size():
			serve_time[r] += delta
			if serve_time[r] >= maxf(0.9, 3.2 - 0.45 * cashiers[r].level):
				checkout(r)

func checkout(r: int) -> void:
	if queues[r].is_empty() or not queues[r][0].actor.arrived():
		return
	var c: Dictionary = queues[r].pop_front()
	money += c.bill
	earned_total += c.bill
	served += 1
	today.served += 1
	today.sales += c.bill
	rating = lerpf(rating, 1.0, 0.04)
	serve_time[r] = 0.0
	add_xp(3)
	sfx.play("coin")
	_coins(c.actor.position)
	_say(c.actor.position, "+%d ج" % c.bill, Color(0.4, 1, 0.5))
	c.actor.emote("emote-yes", 1.0)
	if r < cashier_nodes.size():
		(cashier_nodes[r] as Actor).emote("interact-left", 0.8)
	_leave(c)
	_line_up(r)

# ---------- الشراء ----------
func pay(price: int) -> bool:
	if money < price:
		ui.toast("الفلوس مش كفاية، محتاج %s ج" % ui.fmt(price))
		sfx.play("error")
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

func upgrade_price(key: String) -> int:
	return Data.UPGRADES[key].base * (upgrades[key] + 1) * (upgrades[key] + 1)

func upgrade(key: String) -> void:
	if upgrades[key] < Data.UPGRADES[key].max and pay(upgrade_price(key)):
		upgrades[key] += 1
		_changed("تم التطوير")

func campaign_cost() -> int:
	return 1500 + 250 * mini(day, 40)

func buy_campaign() -> void:
	if campaign:
		return
	if pay(campaign_cost()):
		campaign = true
		_changed("بدأت الحملة الإعلانية لباقي اليوم")

func buy_branch(i: int) -> void:
	if branches.has(i) or level() < Data.BRANCHES[i].level:
		return
	if pay(Data.BRANCHES[i].price):
		branches[i] = {"level": 0, "manager": false}
		_changed("فتحت فرع: " + Data.BRANCHES[i].name)

func branch_upgrade_cost(i: int) -> int:
	return int(Data.BRANCHES[i].price * 0.4 * (branches[i].level + 1))

func upgrade_branch(i: int) -> void:
	if branches[i].level < 5 and pay(branch_upgrade_cost(i)):
		branches[i].level += 1
		_changed("الفرع اتطوّر")

func hire_manager(i: int) -> void:
	if not branches[i].manager and pay(int(Data.BRANCHES[i].price * 0.25)):
		branches[i].manager = true
		_changed("عيّنت مدير للفرع")

func branch_income(i: int) -> int:
	var b: Dictionary = branches[i]
	return int(Data.BRANCHES[i].income * (1.0 + 0.5 * b.level) * (1.5 if b.manager else 0.7))

func _changed(message: String) -> void:
	store.rebuild()
	ui.toast(message)
	sfx.play("buy")
	ui.refresh()
	check_achievements()
	save_game()

# ---------- اليوم ----------
func toggle_auto(p: int) -> void:
	if auto_order.has(p):
		auto_order.erase(p)
	else:
		auto_order[p] = true
	sfx.play("click")
	save_game()

## الطلب التلقائي: آخر اليوم، لو مخزن منتج اتعلّم عليه أقل من كرتونة، بيطلب كرتونتين من المورد المختار.
func _auto_restock() -> void:
	var items := {}
	for p in auto_order:
		if unlocked(int(p)) and warehouse.get(int(p), 0) < Data.PRODUCTS[int(p)][2]:
			items[int(p)] = 2
	if items.is_empty():
		return
	var total := 0
	var count := 0
	for p in items:
		total += unit_price(p) * items[p]
		count += items[p]
	if cartons() + count > capacity():
		ui.toast("الطلب التلقائي اتلغى، المخزن مش هيشيل")
		return
	if money < total:
		ui.toast("الطلب التلقائي اتلغى، الفلوس مش كفاية")
		return
	pay(total)
	today.goods += total
	orders.append({"items": items, "eta": Data.SUPPLIERS[supplier].time, "supplier": supplier})
	ui.toast("طلب تلقائي اتسجل بـ %s ج" % ui.fmt(total))

func _end_day() -> void:
	_auto_restock()
	var cost := rent() + wages()
	var branch_total := 0
	for i in branches:
		branch_total += int(branch_income(i) * randf_range(0.85, 1.15))
	money += branch_total - cost
	if money < 0:
		money = 0
	earned_total += branch_total
	today.wages = cost
	history_me.append(today.sales + branch_total)
	if history_me.size() > 14:
		history_me.pop_front()
	var board: Array = [[ "متجرك", today.sales + branch_total, true ]]
	for c in comps:
		c.power *= 1.0 + c.growth * randf_range(0.4, 1.6)
		if randf() < 0.12:
			c.power *= 1.25
		c.revenue = int(c.power * (2200.0 + 110.0 * day) * randf_range(0.9, 1.1))
		c.history.append(c.revenue)
		if c.history.size() > 14:
			c.history.pop_front()
		board.append([c.name, c.revenue, false])
	board.sort_custom(func(a, b): return a[1] > b[1])
	var place := 1
	for n in board.size():
		if board[n][2]:
			place = n + 1
	var rows: Array = [
		["مبيعات المتجر", ui.fmt(today.sales) + " ج", Color("14b88a")],
		["دخل الفروع", ui.fmt(branch_total) + " ج", Color("14b88a")],
		["مشتريات السوق", ui.fmt(today.goods) + " ج", Color("ef4444")],
		["إيجار ومرتبات", ui.fmt(cost) + " ج", Color("ef4444")],
		["زباين مبسوطين", str(today.served), Color("22304d")],
		["زباين زعلانين", str(today.lost), Color("22304d")],
		["ترتيبك بين المنافسين", "المركز %d من %d" % [place, board.size()], Color("f59e0b")],
	]
	ui.report("تقرير يوم %d" % day, rows)
	day += 1
	day_time = 0.0
	campaign = false
	today = {"sales": 0, "goods": 0, "served": 0, "lost": 0, "wages": 0}
	for p in Data.PRODUCTS.size():
		market[p] = int(round(Data.PRODUCTS[p][3] * randf_range(0.88, 1.15)))
	event_id = _pick_event()
	check_achievements()
	ui.refresh()
	save_game()

func _pick_event() -> int:
	var total := 0
	for e in Data.EVENTS:
		total += e.weight
	var roll := randi() % total
	for i in Data.EVENTS.size():
		roll -= Data.EVENTS[i].weight
		if roll < 0:
			return i
	return 0

# ---------- الحلقة ----------
func _process(delta: float) -> void:
	day_time += delta
	if day_time >= Data.DAY_SECONDS:
		_end_day()
	_daylight()
	for o in orders.duplicate():
		o.eta -= delta
		if o.eta <= 0:
			_deliver(o)
	slow_in -= delta
	if slow_in <= 0:
		slow_in = 1.0
		power_cache = compute_power()
		var total := power_cache
		for c in comps:
			total += c.power
		share_cache = power_cache / total
		check_achievements()
	spawn_in -= delta
	if spawn_in <= 0 and customers.size() < max_customers():
		_spawn()
		spawn_in = randf_range(3.5, 7.0) / flow()
	_customers(delta)
	_registers(delta)
	_stockers(delta)
	var waiting := 0
	for r in registers:
		if r >= cashiers.size():
			waiting += queues[r].size()
	ui.update_top(waiting)
	save_in -= delta
	if save_in <= 0:
		save_in = 8.0
		save_game()

func serve_manual() -> void:
	for r in range(cashiers.size(), registers):
		if not queues[r].is_empty() and queues[r][0].actor.arrived():
			checkout(r)
			return
	ui.toast("الزبون لسه ما وصلش")

func set_speed(value: int) -> void:
	speed = value
	if not shooting:
		Engine.time_scale = float(value)

# ---------- اللمس ----------
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			moved = 0.0 if touches.size() == 1 else 100.0
		elif touches.has(event.index):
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
			focus.x = clampf(focus.x - event.relative.x * k, -3.0, 24.0)
			focus.z = clampf(focus.z - event.relative.y * k, -7.0, 8.0)
		_camera()

func _tap(screen: Vector2) -> void:
	if ui.is_open():
		return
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
	var data := {"money": money, "xp": xp, "day": day, "day_time": day_time, "sold": sold, "served": served,
		"lost": lost, "earned": earned_total, "rating": rating, "zones": zones, "registers": registers,
		"cashiers": cashiers, "stockers": stockers, "upgrades": upgrades, "fixtures": fixtures,
		"warehouse": warehouse, "auto": auto_order, "orders": orders, "prices": prices, "market": market, "today": today,
		"branches": branches, "comps": comps, "history": history_me, "campaign": campaign, "event": event_id,
		"achieved": achieved, "settings": settings, "supplier": supplier}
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
	xp = int(data.xp)
	day = int(data.day)
	day_time = float(data.day_time)
	sold = int(data.sold)
	served = int(data.served)
	lost = int(data.lost)
	earned_total = int(data.earned)
	rating = float(data.rating)
	registers = int(data.registers)
	campaign = bool(data.campaign)
	event_id = int(data.event)
	supplier = int(data.supplier)
	for i in zones.size():
		zones[i] = i < data.zones.size() and bool(data.zones[i])
	for key in upgrades:
		upgrades[key] = int(data.upgrades.get(key, 0))
	for key in today:
		today[key] = int(data.today.get(key, 0))
	for list_name in ["cashiers", "stockers"]:
		var target: Array = cashiers if list_name == "cashiers" else stockers
		for e in data[list_name]:
			target.append({"name": e.name, "level": int(e.level)})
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
	auto_order.clear()
	for key in data.get("auto", {}):
		auto_order[int(key)] = true
	for o in data.orders:
		var items := {}
		for key in o.items:
			items[int(key)] = int(o.items[key])
		orders.append({"items": items, "eta": float(o.eta), "supplier": int(o.supplier)})
	for key in data.branches:
		branches[int(key)] = {"level": int(data.branches[key].level), "manager": bool(data.branches[key].manager)}
	for i in mini(comps.size(), data.comps.size()):
		comps[i].power = float(data.comps[i].power)
		comps[i].revenue = int(data.comps[i].revenue)
		comps[i].history = data.comps[i].history
	history_me = data.history
	achieved = data.achieved
	settings = data.settings

func reset_game() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	Engine.time_scale = 1.0
	shooting = true
	get_tree().reload_current_scene()

func _notification(what: int) -> void:
	if store and (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST):
		save_game()

# ---------- تصوير تلقائي للمراجعة على GitHub ----------
func _screenshots() -> void:
	var dir := OS.get_environment("SHOT_DIR")
	money = 500000
	xp = 20000
	market_cart = {0: 2, 1: 2, 3: 2, 4: 2}
	place_order()
	await get_tree().create_timer(14.0).timeout
	for n in 3:
		assign(1, n, [0, 1, 2][n])
		assign(2, n, [3, 4, 3][n])
	hire("cashier")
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
		market_cart[p] = 4
	place_order()
	for o in orders.duplicate():
		_deliver(o)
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
		hire("cashier")
		hire("stocker")
	upgrade("ads")
	upgrade("ads")
	buy_branch(0)
	buy_branch(1)
	for n in 6:
		_end_day_quiet()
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
	for entry in [["market", "4-market"], ["stock", "5-stock"], ["staff", "6-staff"], ["shop", "7-shop"],
			["branches", "8-branches"], ["compete", "9-compete"], ["more", "10-more"], ["fixture", "11-shelf"]]:
		if entry[0] == "fixture":
			ui.open_fixture(1)
		else:
			ui.open(entry[0])
		await get_tree().create_timer(1.2).timeout
		await _shot(dir + "/%s.png" % entry[1])
	ui.close()
	ui.report("تقرير يوم 7", [["مبيعات المتجر", "12,300 ج", Color("14b88a")], ["ترتيبك بين المنافسين", "المركز 1 من 4", Color("f59e0b")]])
	await get_tree().create_timer(1.2).timeout
	await _shot(dir + "/12-report.png")
	print("SHOTS DONE served=%d lost=%d day=%d" % [served, lost, day])
	get_tree().quit()

func _end_day_quiet() -> void:
	for c in comps:
		c.power *= 1.03
		c.revenue = int(c.power * 2500.0)
		c.history.append(c.revenue)
	history_me.append(randi_range(2000, 9000))
	day += 1

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
