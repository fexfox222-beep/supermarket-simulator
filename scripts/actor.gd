class_name Actor
extends Node3D
## شخصية بتمشي على مسار: زبون أو موظف.

const CIVILIANS := ["male-a", "male-b", "male-c", "male-d", "male-e", "male-f", "male-g",
	"female-a", "female-b", "female-c", "female-d", "female-e", "female-f"]

var path: Array = []
var speed := 1.6
var anim: AnimationPlayer
var current := ""
var busy := 0.0
var cart: Node3D

func setup(model_name: String, with_cart := false, employee := false) -> void:
	var file := "res://models/character-employee.glb" if employee else "res://models/chars/character-%s.glb" % model_name
	var model: Node3D = load(file).instantiate()
	add_child(model)
	scale = Vector3.ONE * 1.3
	anim = model.find_child("AnimationPlayer", true, false)
	if with_cart:
		cart = load("res://models/shopping-cart.glb").instantiate()
		cart.position = Vector3(0, 0, 0.5)
		cart.scale = Vector3.ONE * 0.9
		add_child(cart)
	play("idle")

func play(anim_name: String, loop := true) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	if current == anim_name and loop:
		return
	current = anim_name
	anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	anim.play(anim_name, 0.15)

## حركة مرة واحدة (فرحان، زعلان، بيمسك حاجة)، وبعدها يرجع طبيعي.
func emote(anim_name: String, seconds := 1.2) -> void:
	if anim and anim.has_animation(anim_name):
		busy = seconds
		current = ""
		play(anim_name, false)

func arrived() -> bool:
	return path.is_empty()

func face(dir: Vector3) -> void:
	if dir.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 0.5)

func _process(delta: float) -> void:
	if busy > 0.0:
		busy -= delta
		if busy <= 0.0:
			current = ""
			play("walk" if not path.is_empty() else "idle")
		else:
			return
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
