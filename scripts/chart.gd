class_name LineChart
extends Control
## رسم بياني بسيط: كل خط [لون، قيم].

var series: Array = []
var names: Array = []

func _draw() -> void:
	var font: Font = load("res://fonts/DejaVuSans-Bold.ttf")
	var pad := Vector2(60, 24)
	var area := Rect2(pad, size - pad - Vector2(16, 40))
	draw_rect(Rect2(Vector2.ZERO, size), Color("f6f8fc"))
	var top := 1.0
	var count := 2
	for s in series:
		for v in s[1]:
			top = maxf(top, float(v))
		count = maxi(count, s[1].size())
	for i in 5:
		var y := area.end.y - area.size.y * i / 4.0
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color("dde3ee"), 2)
		draw_string(font, Vector2(4, y + 6), _short(top * i / 4.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("7a869c"))
	for s in series:
		var pts := PackedVector2Array()
		var values: Array = s[1]
		for i in values.size():
			pts.append(Vector2(area.position.x + area.size.x * i / float(count - 1), area.end.y - area.size.y * float(values[i]) / top))
		if pts.size() >= 2:
			draw_polyline(pts, s[0], 5.0, true)
		if pts.size() >= 1:
			draw_circle(pts[pts.size() - 1], 7, s[0])
	for i in names.size():
		draw_rect(Rect2(area.position.x + i * 130, size.y - 28, 18, 18), series[i][0])
		draw_string(font, Vector2(area.position.x + i * 130 + 24, size.y - 12), names[i], HORIZONTAL_ALIGNMENT_LEFT, 100, 16, Color("33415c"))

func _short(v: float) -> String:
	if v >= 1000000:
		return "%.1fM" % (v / 1000000.0)
	if v >= 1000:
		return "%.0fK" % (v / 1000.0)
	return "%d" % int(v)
