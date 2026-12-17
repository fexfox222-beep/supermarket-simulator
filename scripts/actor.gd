class_name Actor
extends Node3D
## شخصية بتمشي على مسار (زبون أو موظف).

var path: Array = []
var speed := 1.6
var anim: AnimationPlayer
var current := ""

func setup(tint: Color) -> void:
	var model: Node3D = load("res://models/character-employee.glb").instantiate()
	add_child(model)
	scale = Vector3.ONE * 1.1
	anim = model.find_child("AnimationPlayer", true, false)
	if tint != Color.WHITE:
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				var mat: Material = mesh.mesh.surface_get_material(i)
				if mat is StandardMaterial3D:
					var copy: StandardMaterial3D = mat.duplicate()
					copy.albedo_color = tint
					mesh.set_surface_override_material(i, copy)
	play("idle")

func play(anim_name: String) -> void:
	if anim == null or current == anim_name or not anim.has_animation(anim_name):
		return
	current = anim_name
	anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	anim.play(anim_name, 0.15)

func arrived() -> bool:
	return path.is_empty()

func face(dir: Vector3) -> void:
	if dir.length() > 0.01:
		rotation.y = atan2(dir.x, dir.z)

func _process(delta: float) -> void:
	if path.is_empty():
		return
	play("walk")
	var target: Vector3 = path[0]
	var diff := target - position
	var step := speed * delta
	face(diff)
	if diff.length() <= step:
		position = target
		path.pop_front()
		if path.is_empty():
			play("idle")
	else:
		position += diff.normalized() * step
