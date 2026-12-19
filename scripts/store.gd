class_name Store
extends Node3D
## شكل المحل: الأرض والحيطان والرفوف والمخزن والشارع، والمسارات.

var game
var astar := AStarGrid2D.new()
var shelf_nodes := {}
var warehouse_node: Node3D
var materials := {}

static func world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x, 0, cell.y)

func material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.8
		materials[color] = mat
	return materials[color]

func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material(color)
	node.position = pos
	parent.add_child(node)
	return node

func model(model_name: String, pos: Vector3, rot := 0.0, size := 1.0) -> Node3D:
	var node: Node3D = load("res://models/%s.glb" % model_name).instantiate()
	node.position = pos
	node.rotation_degrees.y = rot
	node.scale = Vector3.ONE * size
	add_child(node)
	return node

func text3d(text: String, pos: Vector3, size := 48, color := Color.WHITE, parent: Node3D = null) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = load("res://fonts/DejaVuSans-Bold.ttf")
	label.font_size = size
	label.outline_size = 14
	label.modulate = color
	label.pixel_size = 0.0065
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = pos
	if parent:
		parent.add_child(label)
	else:
		add_child(label)
	return label

func owned(cell: Vector2i) -> bool:
	for i in Data.ZONES.size():
		if game.zones[i] and Data.ZONES[i].rect.has_point(cell):
			return true
	return false

var traffic: Array = []

## الشارع بيلف: العربية اللي بتخرج من آخره بترجع من أوله بنفس المسافة، من غير ما تتنقل فجأة.
const ROAD_MIN := -64.0
const ROAD_MAX := 76.0

func _process(delta: float) -> void:
	for t in traffic:
		var node: Node3D = t.node
		if not is_instance_valid(node):
			continue
		node.position.x += t.speed * delta
		if node.position.x > ROAD_MAX:
			node.position.x -= ROAD_MAX - ROAD_MIN
		elif node.position.x < ROAD_MIN:
			node.position.x += ROAD_MAX - ROAD_MIN

func rebuild() -> void:
	for child in get_children():
		child.queue_free()
	shelf_nodes.clear()
	traffic.clear()
	for i in Data.ZONES.size():
		var rect: Rect2i = Data.ZONES[i].rect
		if game.zones[i]:
			for x in range(rect.position.x, rect.end.x):
				for z in range(rect.position.y, rect.end.y):
					paint(model("floor-wood" if i % 2 == 1 else "floor", Vector3(x, 0, z)), Color(0.78, 0.6, 0.42) if i % 2 == 1 else Color(0.93, 0.92, 0.9))
		else:
			var center := Vector3(rect.position.x + rect.size.x / 2.0 - 0.5, -0.02, rect.position.y + rect.size.y / 2.0 - 0.5)
			box(self, Vector3(rect.size.x - 0.15, 0.02, rect.size.y - 0.15), center, Color(0.3, 0.32, 0.36))
			text3d("للإيجار: %s\n%d ج" % [Data.ZONES[i].name, Data.ZONES[i].price], center + Vector3(0, 0.6, 0), 52, Color(1, 0.85, 0.3))
	_walls()
	var slots := Data.slots()
	for s in slots.size():
		if game.zones[slots[s][0]]:
			_fixture(s, slots[s][1])
	for r in game.registers:
		var counter_pos := world(Data.REGISTERS[r])
		box(self, Vector3(1.5, 0.8, 0.7), counter_pos + Vector3(0, 0.4, 0.2), Color(0.42, 0.28, 0.18))
		box(self, Vector3(1.6, 0.06, 0.8), counter_pos + Vector3(0, 0.83, 0.2), Color(0.85, 0.8, 0.7))
		model("cash-register", counter_pos + Vector3(0, 0.86, 0.2), 0, 1.0)
	# ديكور: عروض منتجات في ممرات المحل
	# نباتات في أركان المحل
	# النباتات جوه الأركان بمسافة من الحيطان، مش لاصقة فيها
	var corner_plants := [[Vector2i(0, 0), Vector3(0.7, 0, 0.7)], [Vector2i(0, 7), Vector3(0.7, 0, -0.7)], [Vector2i(15, 7), Vector3(-0.7, 0, -0.7)]]
	for item in corner_plants:
		var c: Vector2i = item[0]
		if owned(c):
			model("forest/plant", world(c) + item[1], 0, 1.1)
	_facade()
	_cart_rack()
	model("shopping-cart", Vector3(8.3, 0, 5.6), 90, 1.2)
	model("shopping-cart", Vector3(8.3, 0, 5.1), 90, 1.2)
	model("shopping-basket", Vector3(7.5, 0, 7.3), 0, 1.2)
	_outside()
	warehouse_node = Node3D.new()
	add_child(warehouse_node)
	refresh_warehouse()
	_paths()

func _walls() -> void:
	# باب المحل الرئيسي في السور الأمامي
	model("fence-door-rotate", Vector3(Data.DOOR.x + 0.33, 0, 8.0))
	for i in Data.ZONES.size():
		if not game.zones[i]:
			continue
		var rect: Rect2i = Data.ZONES[i].rect
		for x in range(rect.position.x, rect.end.x):
			if not owned(Vector2i(x, rect.position.y - 1)):
				paint(model("wall-window" if x % 3 == 1 else "wall", Vector3(x, 0, rect.position.y - 0.5)), Color(0.95, 0.93, 0.88))
			if rect.end.y == 8 and x != Data.DOOR.x:
				model("fence", Vector3(x + 0.33, 0, 8.0)).scale.x = 1.65
		for z in range(rect.position.y, rect.end.y):
			if not owned(Vector2i(rect.position.x - 1, z)):
				paint(model("wall", Vector3(rect.position.x - 0.5, 0, z), 90), Color(0.95, 0.93, 0.88))
			if not owned(Vector2i(rect.end.x, z)):
				paint(model("wall", Vector3(rect.end.x - 0.5, 0, z), -90), Color(0.95, 0.93, 0.88))

func _outside() -> void:
	# رصيف وشارع
	# الرصيف والشارع بيمتدوا على طول الخريطة من الشمال لليمين
	var road_len := ROAD_MAX - ROAD_MIN
	var road_mid := (ROAD_MAX + ROAD_MIN) / 2.0
	box(self, Vector3(road_len, 0.04, 1.4), Vector3(road_mid, -0.03, 9.0), Color(0.72, 0.7, 0.66))
	box(self, Vector3(road_len, 0.03, 2.6), Vector3(road_mid, -0.035, 11.0), Color(0.25, 0.26, 0.29))
	for n in 64:
		var dash_x := ROAD_MIN + 1.0 + n * 2.2
		box(self, Vector3(0.9, 0.01, 0.1), Vector3(dash_x, -0.01, 11.0), Color(0.95, 0.9, 0.6))
	# يافطة المحل
	box(self, Vector3(3.4, 0.7, 0.12), Vector3(3.5, 1.35, -0.45 if not game.zones[2] else -7.45), Color(0.12, 0.45, 0.32))
	text3d("سوبر ماركت", Vector3(3.5, 1.4, -0.3 if not game.zones[2] else -7.3), 64)
	# أشجار على الرصيف وخلف الشارع
	var tree_names := ["forest/tree", "forest/tree-high", "forest/plant"]
	for n in 46:
		var x := -60.0 + n * 2.8
		model(tree_names[n % 3], Vector3(x, 0, 14.0), float(n * 37 % 360), 1.1)
	# عمارات المدينة خلف الشارع
	var building_names := ["city/building-a", "city/building-b", "city/building-c", "city/building-d", "city/building-e"]
	for n in 7:
		model(building_names[n % 5], Vector3(-10.0 + n * 5.5, 0, 19.0), 180.0 if n % 2 == 0 else 0.0, 1.4)
	# عربيات ماشية على الشارع في الاتجاهين
	var car_names := ["car/sedan", "car/taxi", "car/suv", "car/van", "car/hatchback-sports"]
	# حارتين: كل حارة سرعتها ثابتة ومسافاتها متساوية، فالعربيات ما بتلحقش بعض
	var lane_speed := [2.4, 2.0]
	var lane_z := [11.6, 10.4]
	var lane_rot := [90.0, -90.0]
	var per_lane := 7
	var spacing := (ROAD_MAX - ROAD_MIN) / float(per_lane)
	for lane in 2:
		for n in per_lane:
			var car := model(car_names[(n + lane * 2) % 5], Vector3(ROAD_MIN + n * spacing, 0, lane_z[lane]), lane_rot[lane], 1.0)
			traffic.append({"node": car, "speed": lane_speed[lane] * (1.0 if lane == 0 else -1.0)})
	# أرضية الخريطة كلها
	box(self, Vector3(180, 0.02, 180), Vector3(10, -0.08, 10), Color(0.55, 0.82, 0.5))
	# أعمدة نور على الرصيف
	for n in 12:
		var x := -12.0 + n * 3.6
		box(self, Vector3(0.12, 1.6, 0.12), Vector3(x, 0.8, 8.6), Color(0.35, 0.37, 0.42))
		box(self, Vector3(0.36, 0.12, 0.2), Vector3(x, 1.62, 8.6), Color(0.95, 0.92, 0.7))
	# أشجار عشوائية حوالين الخريطة
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var forest := ["forest/tree", "forest/tree-high", "forest/plant"]
	for n in 60:
		var z := rng.randf_range(22.0, 25.0) if n % 2 == 0 else rng.randf_range(32.0, 36.0)
		var pos := Vector3(rng.randf_range(-30.0, 40.0), 0, z)
		model(forest[n % 3], pos, rng.randf_range(0.0, 360.0), rng.randf_range(0.9, 1.4))
	for n in 30:
		var pos := Vector3(rng.randf_range(-30.0, 40.0), 0, rng.randf_range(-22.0, -10.0))
		model(forest[n % 3], pos, rng.randf_range(0.0, 360.0), rng.randf_range(0.9, 1.4))
	# عمارات ورا الأشجار
	var more_buildings := ["city/building-a", "city/building-b", "city/building-c", "city/building-d", "city/building-e"]
	for n in 9:
		model(more_buildings[(n * 2) % 5], Vector3(-22.0 + n * 7.0, 0, 28.0), 180.0 if n % 2 == 0 else 0.0, 1.4)

func _fixture(s: int, cell: Vector2i) -> void:
	var root := Node3D.new()
	root.position = world(cell)
	add_child(root)
	shelf_nodes[s] = root
	refresh_fixture(s)

func refresh_fixture(s: int) -> void:
	if not shelf_nodes.has(s):
		return
	var root: Node3D = shelf_nodes[s]
	for child in root.get_children():
		child.queue_free()
	if not game.fixtures.has(s):
		box(root, Vector3(1.3, 0.02, 0.7), Vector3(0, 0.01, 0), Color(0.4, 0.75, 0.55))
		text3d("+", Vector3(0, 0.25, 0), 90, Color(0.9, 1, 0.9), root)
		return
	var fixture: Dictionary = game.fixtures[s]
	var kind: Dictionary = Data.FIXTURES[fixture.type]
	var color: Color = kind.color
	var levels: int = kind.levels
	box(root, Vector3(1.6, 0.12, 0.82), Vector3(0, 0.06, 0), color.darkened(0.4))
	var cold: bool = fixture.type == "fridge" or fixture.type == "freezer"
	if cold:
		var cabinet: Node3D = load("res://models/freezer.glb").instantiate()
		cabinet.scale = Vector3.ONE * 0.9
		cabinet.rotation_degrees.y = 180.0
		root.add_child(cabinet)
	else:
		box(root, Vector3(1.6, 0.3 + 0.32 * levels, 0.08), Vector3(0, (0.3 + 0.32 * levels) / 2.0, -0.42), color.darkened(0.15))
		for side in [-0.78, 0.78]:
			box(root, Vector3(0.05, 0.2 + 0.3 * levels, 0.8), Vector3(side, (0.2 + 0.3 * levels) / 2.0, -0.02), color.darkened(0.25))
	var empty := false
	for level in levels:
		var y := 0.16 + 0.3 * level
		var z := 0.26 - 0.25 * level
		box(root, Vector3(1.52, 0.05, 0.26), Vector3(0, y, z), color)
		if level > 0:
			box(root, Vector3(1.52, 0.3 * level, 0.03), Vector3(0, y - 0.15 * level, z - 0.11), color.darkened(0.3))
		var slot: Dictionary = fixture.levels[level]
		if slot.product >= 0:
			if slot.count <= 0:
				empty = true
				box(root, Vector3(1.4, 0.04, 0.05), Vector3(0, y + 0.04, z + 0.12), Color(1, 0.3, 0.3))
			else:
				_items(root, slot.product, slot.count, Vector3(0, y + 0.03, z))
				box(root, Vector3(0.5, 0.07, 0.02), Vector3(0, y - 0.01, z + 0.14), Color.from_string(Data.PRODUCTS[slot.product][6], Color.WHITE))
	if empty:
		text3d("خلص!", Vector3(0, 0.6 + 0.32 * levels, 0), 44, Color(1, 0.4, 0.4), root)

func _items(parent: Node3D, product: int, count_in: int, at: Vector3) -> void:
	var count := mini(count_in, 21)
	var info: Array = Data.PRODUCTS[product]
	var shape: String = info[5]
	var mesh: Mesh
	var height := 0.16
	if shape == "ball":
		var sphere := SphereMesh.new()
		sphere.radius = 0.085
		sphere.height = 0.15
		sphere.radial_segments = 8
		sphere.rings = 4
		mesh = sphere
		height = 0.14
	elif shape == "box":
		var b := BoxMesh.new()
		b.size = Vector3(0.16, 0.19, 0.1)
		mesh = b
		height = 0.19
	else:
		var c := CylinderMesh.new()
		height = 0.24 if shape == "bottle" else 0.14
		c.height = height
		c.top_radius = 0.035 if shape == "bottle" else 0.07
		c.bottom_radius = 0.07
		c.radial_segments = 10
		c.rings = 1
		mesh = c
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = count
	for n in count:
		var pos := Vector3(-0.63 + (n % 7) * 0.21, height / 2.0, 0.055 - (n / 7) * 0.11)
		multi.set_instance_transform(n, Transform3D(Basis(), pos))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material(Color.from_string(info[6], Color.WHITE))
	node.position = at
	parent.add_child(node)

func refresh_warehouse() -> void:
	if warehouse_node == null:
		return
	for child in warehouse_node.get_children():
		child.queue_free()
	box(warehouse_node, Vector3(2.6, 0.03, 6.4), Vector3(-2.4, -0.02, 2.8), Color(0.6, 0.56, 0.5))
	text3d("المخزن", Vector3(-2.4, 1.5, 0.0), 56, Color(1, 0.9, 0.6), warehouse_node)
	var n := 0
	for product in game.warehouse:
		var info: Array = Data.PRODUCTS[product]
		for c in ceili(float(game.warehouse[product]) / info[2]):
			if n >= 60:
				return
			var pos := Vector3(-3.2 + (n % 3) * 0.8, 0.25 + (n / 24) * 0.45, 0.3 + ((n / 3) % 8) * 0.75)
			box(warehouse_node, Vector3(0.62, 0.42, 0.55), pos, Color(0.76, 0.58, 0.36))
			box(warehouse_node, Vector3(0.3, 0.02, 0.56), pos + Vector3(0, 0.22, 0), Color.from_string(info[6], Color.WHITE))
			n += 1

func truck() -> void:
	var node := Node3D.new()
	add_child(node)
	box(node, Vector3(2.2, 1.1, 1.1), Vector3(-0.4, 0.9, 0), Color(0.95, 0.95, 0.95))
	box(node, Vector3(0.8, 0.8, 1.05), Vector3(1.15, 0.75, 0), Color(0.15, 0.5, 0.85))
	box(node, Vector3(0.05, 0.3, 0.85), Vector3(1.57, 0.95, 0), Color(0.7, 0.9, 1.0))
	for x in [-1.1, 0.0, 1.15]:
		for z in [-0.55, 0.55]:
			box(node, Vector3(0.38, 0.38, 0.16), Vector3(x, 0.2, z), Color(0.1, 0.1, 0.1))
	text3d("توريد", Vector3(-0.4, 1.8, 0), 44, Color.WHITE, node)
	node.position = Vector3(-18, 0, 10.6)
	var tween := node.create_tween()
	tween.tween_property(node, "position:x", -2.5, 2.5).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(2.0)
	tween.tween_property(node, "position:x", 28.0, 3.0).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(node.queue_free)

func _paths() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, -7, 23, 15)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for x in range(0, 23):
		for z in range(-7, 8):
			if not owned(Vector2i(x, z)):
				astar.set_point_solid(Vector2i(x, z))
	var slots := Data.slots()
	for s in game.fixtures:
		astar.set_point_solid(slots[s][1])
	for r in game.registers:
		astar.set_point_solid(Data.REGISTERS[r])

func cell_of(pos: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(pos.x), 0, 22), clampi(roundi(pos.z), -7, 7))

func route(from: Vector3, to: Vector2i) -> Array:
	var points: Array = []
	var ids := astar.get_id_path(cell_of(from), to, true)
	for n in range(1, ids.size()):
		points.append(world(ids[n]))
	if points.is_empty():
		points.append(world(to))
	return points

## واجهة المحل من برا: مظلة مخططة فوق الباب، وعلب زرع كبيرة على الرصيف.
func _facade() -> void:
	var green := Color(0.13, 0.52, 0.42)
	var cream := Color(0.96, 0.94, 0.88)
	# شريط علوي فوق المظلات، ولافتة واضحة للمحل
	box(self, Vector3(16.6, 0.12, 0.25), Vector3(7.8, 2.5, 8.3), Color(0.88, 0.86, 0.8))
	box(self, Vector3(16.6, 0.6, 0.1), Vector3(7.8, 2.8, 8.25), Color(0.1, 0.42, 0.34))
	text3d("سوبر ماركت", Vector3(7.8, 2.8, 8.22), 72, Color(1, 0.95, 0.7))
	# سجادة مدخل داخل المحل
	box(self, Vector3(2.0, 0.03, 0.9), world(Data.DOOR) + Vector3(0, 0.01, 0.1), Color(0.2, 0.22, 0.26))
	# مظلتين مايلتين فوق الواجهة الزجاجية، ومظلة أغمق فوق الباب
	_awning(Vector3(3.2, 2.1, 8.55), 6.2, cream)
	_awning(Vector3(12.8, 2.1, 8.55), 6.2, green)
	_awning(Vector3(8.0, 2.0, 8.6), 2.6, Color(0.1, 0.4, 0.33))
	# علب الزرع على الرصيف
	for x in [-0.8, 2.8, 14.8, 16.8]:
		box(self, Vector3(0.5, 0.5, 0.5), Vector3(x, 0.25, 9.6), Color(0.45, 0.32, 0.22))
		model("forest/plant", Vector3(x, 0.5, 9.6), 0, 0.9)

## مظلة مايلة: الحافة اللي على الرصيف أوطى، ومعاها فالنس وعمودين.
func _awning(pos: Vector3, width: float, color: Color) -> void:
	var tilt := 14.0
	var top := box(self, Vector3(width, 0.06, 1.0), pos, color)
	top.rotation_degrees.x = tilt
	var valance := box(self, Vector3(width, 0.2, 0.03), pos + Vector3(0, -0.23, 0.48), color.darkened(0.15))
	valance.rotation_degrees.x = tilt
	var pole_h := pos.y - 0.3
	for side in [-1.0, 1.0]:
		var x: float = pos.x + float(side) * (width / 2.0 - 0.35)
		box(self, Vector3(0.07, pole_h, 0.07), Vector3(x, pole_h / 2.0, 9.0), Color(0.3, 0.3, 0.32))

## رصة العربيات على الرصيف قدام المحل، مرصوصة بانتظام من أول الرصة.
const CART_SLOTS := [Vector3(10.4, 0, 9.2), Vector3(11.1, 0, 9.2), Vector3(11.8, 0, 9.2), Vector3(12.5, 0, 9.2), Vector3(13.2, 0, 9.2), Vector3(13.9, 0, 9.2)]
var cart_rack: Array = []

func _cart_rack() -> void:
	cart_rack.clear()
	for slot in CART_SLOTS:
		cart_rack.append(model("shopping-cart", slot, 90, 0.9))

## الرصة دي بتولد عربيات: الزبون بياخد عربية منها والرصة فضلت مليانة دايماً، فالعربيات مش بتخلص.
func take_cart() -> bool:
	return true

## مفيش عربية بترجع للرصة، لأن الرصة مش بتنقص.
func return_cart() -> void:
	pass

func cart_stop() -> Vector3:
	return CART_SLOTS[0]

## تلوين موديل كامل بلون واحد ثابت (بيشيل الصورة الأصلية وياخد اللون ده).
func paint(node: Node3D, color: Color) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		(child as MeshInstance3D).material_override = mat
