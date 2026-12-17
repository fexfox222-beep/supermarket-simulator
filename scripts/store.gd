class_name Store
extends Node3D
## المبنى والأقسام والمسارات.

var astar := AStarGrid2D.new()
var zones_owned := [true, false, false, false]
var sections_owned := {0: true}
var stock := {0: 8}
var registers := 1
var capacity_level := 0
var labels := {}

static func world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x, 0, cell.y)

func cap(i: int) -> int:
	return int(Data.SECTIONS[i].cap * (1.0 + 0.35 * capacity_level))

func model(model_name: String, pos: Vector3, rot := 0.0, size := 1.0) -> Node3D:
	var node: Node3D = load("res://models/%s.glb" % model_name).instantiate()
	node.position = pos
	node.rotation_degrees.y = rot
	node.scale = Vector3.ONE * size
	add_child(node)
	return node

func text3d(text: String, pos: Vector3, size := 48, color := Color.WHITE) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = load("res://fonts/DejaVuSans-Bold.ttf")
	label.font_size = size
	label.outline_size = 14
	label.modulate = color
	label.pixel_size = 0.0072
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = pos
	add_child(label)
	return label

func owned(cell: Vector2i) -> bool:
	for i in Data.ZONES.size():
		if zones_owned[i] and Data.ZONES[i].rect.has_point(cell):
			return true
	return false

func rebuild() -> void:
	for child in get_children():
		child.queue_free()
	labels.clear()
	for i in Data.ZONES.size():
		var rect: Rect2i = Data.ZONES[i].rect
		for x in range(rect.position.x, rect.end.x):
			for z in range(rect.position.y, rect.end.y):
				if zones_owned[i]:
					model("floor-wood" if i % 2 == 1 else "floor", Vector3(x, 0, z))
		if not zones_owned[i]:
			_locked_zone(i, rect)
	_walls()
	for i in Data.SECTIONS.size():
		_section(i)
	for r in registers:
		var cell: Vector2i = Data.REGISTERS[r]
		model("cash-register", world(cell), 0, 1.3)
	model("shopping-cart", Vector3(8.3, 0, 6.0), 90)
	model("shopping-basket", Vector3(7.6, 0, 7.2))
	model("bottle-return", Vector3(0, 0, 6.5), 90)
	_paths()

func _locked_zone(i: int, rect: Rect2i) -> void:
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(rect.size) - Vector2(0.15, 0.15)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.25, 0.32)
	mesh.material = mat
	plane.mesh = mesh
	var center := Vector3(rect.position.x + rect.size.x / 2.0 - 0.5, -0.01, rect.position.y + rect.size.y / 2.0 - 0.5)
	plane.position = center
	add_child(plane)
	text3d("%s\n%d ج" % [Data.ZONES[i].name, Data.ZONES[i].price], center + Vector3(0, 0.6, 0), 56, Color(1, 0.85, 0.3))

func _walls() -> void:
	for i in Data.ZONES.size():
		if not zones_owned[i]:
			continue
		var rect: Rect2i = Data.ZONES[i].rect
		for x in range(rect.position.x, rect.end.x):
			if not owned(Vector2i(x, rect.position.y - 1)):
				model("wall-window" if x % 3 == 1 else "wall", Vector3(x, 0, rect.position.y - 0.5))
			# الواجهة سور قصير عشان المحل يبان من جوه
			if rect.end.y == 8 and x != Data.DOOR.x:
				model("fence", Vector3(x + 0.33, 0, 8.0)).scale.x = 1.65
		for z in range(rect.position.y, rect.end.y):
			if not owned(Vector2i(rect.position.x - 1, z)):
				model("wall", Vector3(rect.position.x - 0.5, 0, z), 90)
			if not owned(Vector2i(rect.end.x, z)):
				model("wall", Vector3(rect.end.x - 0.5, 0, z), -90)

func _section(i: int) -> void:
	var s: Dictionary = Data.SECTIONS[i]
	if not zones_owned[s.zone]:
		return
	var pos := world(s.cell)
	if sections_owned.has(i):
		var size := 0.85 if s.model == "display-flowers" else 1.45
		var offset := Vector3(0, 0, 0.3) if s.model == "freezers-standing" else Vector3.ZERO
		model(s.model, pos + offset, 0, size)
		labels[i] = text3d("", pos + Vector3(0, 1.6, 0), 40)
		refresh(i)
	else:
		text3d("+ %s\n%d ج" % [s.name, s.buy], pos + Vector3(0, 0.3, 0), 30, Color(0.55, 0.9, 1.0))

func refresh(i: int) -> void:
	if not labels.has(i):
		return
	var label: Label3D = labels[i]
	var count: int = stock.get(i, 0)
	label.text = "%s\n%d/%d" % [Data.SECTIONS[i].name, count, cap(i)]
	label.modulate = Color(1, 0.35, 0.35) if count == 0 else (Color(1, 0.8, 0.3) if count < 4 else Color.WHITE)

func _paths() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, -7, 15, 15)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for x in range(0, 15):
		for z in range(-7, 8):
			if not owned(Vector2i(x, z)):
				astar.set_point_solid(Vector2i(x, z))
	for i in sections_owned:
		if zones_owned[Data.SECTIONS[i].zone]:
			astar.set_point_solid(Data.SECTIONS[i].cell)
	for r in registers:
		astar.set_point_solid(Data.REGISTERS[r])

func cell_of(pos: Vector3) -> Vector2i:
	var c := Vector2i(roundi(pos.x), roundi(pos.z))
	return Vector2i(clampi(c.x, 0, 14), clampi(c.y, -7, 7))

func route(from: Vector3, to: Vector2i) -> Array:
	var points: Array = []
	var ids := astar.get_id_path(cell_of(from), to, true)
	for n in range(1, ids.size()):
		points.append(world(ids[n]))
	if points.is_empty():
		points.append(world(to))
	return points
