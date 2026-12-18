class_name Icon
extends Control
## أيقونات مرسومة بالكود.

var kind := "coin"
var color := Color.WHITE

static func make(icon_kind: String, icon_color: Color, px := 56) -> Icon:
	var icon := Icon.new()
	icon.kind = icon_kind
	icon.color = icon_color
	icon.custom_minimum_size = Vector2(px, px)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _poly(points: Array, c: Color) -> void:
	var u := minf(size.x, size.y) / 100.0
	var pts := PackedVector2Array()
	for p in points:
		pts.append(Vector2(p[0], p[1]) * u + (size - Vector2(100, 100) * u) / 2.0)
	draw_colored_polygon(pts, c)

func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	_poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]], c)

func _circle(x: float, y: float, r: float, c: Color) -> void:
	var u := minf(size.x, size.y) / 100.0
	draw_circle(Vector2(x, y) * u + (size - Vector2(100, 100) * u) / 2.0, r * u, c)

func _draw() -> void:
	var dark := color.darkened(0.35)
	var light := color.lightened(0.45)
	match kind:
		"coin":
			_circle(50, 50, 44, dark)
			_circle(50, 50, 38, color)
			_circle(50, 50, 26, dark)
			_circle(50, 50, 22, color)
			_r(46, 32, 8, 36, dark)
		"cart":
			_poly([[12, 24], [28, 24], [36, 60], [80, 60], [88, 30], [32, 30]], color)
			_r(34, 36, 48, 6, light)
			_r(8, 18, 22, 8, dark)
			_circle(44, 78, 9, dark)
			_circle(74, 78, 9, dark)
		"box":
			_poly([[50, 12], [88, 30], [50, 48], [12, 30]], light)
			_poly([[12, 30], [50, 48], [50, 90], [12, 72]], color)
			_poly([[88, 30], [50, 48], [50, 90], [88, 72]], dark)
		"people":
			_circle(34, 32, 15, color)
			_circle(70, 36, 13, light)
			_poly([[8, 88], [10, 60], [34, 52], [58, 60], [60, 88]], color)
			_poly([[52, 88], [54, 66], [70, 58], [90, 66], [92, 88]], light)
		"store":
			_poly([[8, 40], [20, 12], [80, 12], [92, 40]], dark)
			_r(14, 40, 72, 48, color)
			_r(40, 56, 20, 32, dark)
			_r(20, 50, 14, 14, light)
			_r(66, 50, 14, 14, light)
		"branch":
			_r(10, 40, 28, 50, dark)
			_r(36, 14, 32, 76, color)
			_r(66, 34, 24, 56, dark)
			for y in [22, 40, 58, 74]:
				_r(44, y, 6, 8, light)
				_r(54, y, 6, 8, light)
		"chart":
			_r(10, 10, 6, 80, dark)
			_r(10, 84, 82, 6, dark)
			_r(24, 54, 14, 30, color)
			_r(44, 36, 14, 48, light)
			_r(64, 18, 14, 66, color)
		"star":
			var pts: Array = []
			for i in 10:
				var r := 44.0 if i % 2 == 0 else 19.0
				var a := -PI / 2 + i * PI / 5
				pts.append([50 + cos(a) * r, 54 + sin(a) * r])
			_poly(pts, color)
		"gear":
			for i in 8:
				var a := i * PI / 4
				_circle(50 + cos(a) * 38, 50 + sin(a) * 38, 11, color)
			_circle(50, 50, 34, color)
			_circle(50, 50, 14, dark)
		"truck":
			_r(6, 26, 54, 44, color)
			_poly([[60, 38], [82, 38], [94, 54], [94, 70], [60, 70]], light)
			_circle(26, 74, 10, dark)
			_circle(76, 74, 10, dark)
		"trophy":
			_poly([[26, 12], [74, 12], [70, 48], [50, 62], [30, 48]], color)
			_r(44, 60, 12, 16, dark)
			_r(30, 76, 40, 12, dark)
			_poly([[26, 20], [10, 20], [14, 40], [30, 44]], light)
			_poly([[74, 20], [90, 20], [86, 40], [70, 44]], light)
		"sun":
			for i in 8:
				var a := i * PI / 4
				_circle(50 + cos(a) * 36, 50 + sin(a) * 36, 7, light)
			_circle(50, 50, 24, color)
		"moon":
			_circle(50, 50, 34, color)
			_circle(64, 40, 30, Color(0.1, 0.14, 0.28))
		"up":
			_poly([[50, 14], [90, 70], [10, 70]], color)
		"down":
			_poly([[50, 86], [90, 30], [10, 30]], color)
		"lock":
			_r(20, 44, 60, 46, color)
			_r(30, 16, 8, 32, dark)
			_r(62, 16, 8, 32, dark)
			_r(30, 12, 40, 8, dark)
		"check":
			_poly([[14, 54], [28, 40], [42, 54], [74, 20], [88, 34], [42, 82]], color)
		"bag":
			_poly([[18, 34], [82, 34], [90, 90], [10, 90]], color)
			_r(34, 10, 6, 28, dark)
			_r(60, 10, 6, 28, dark)
			_r(34, 10, 32, 6, dark)
