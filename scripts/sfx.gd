class_name Sfx
extends Node
## أصوات بتتولد بالكود (من غير ملفات).

var enabled := true
var sounds := {}
var players: Array = []
var next := 0

func _ready() -> void:
	for n in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	sounds["click"] = _tone([[900, 0.04], [1300, 0.05]], 0.35)
	sounds["pop"] = _tone([[500, 0.04], [800, 0.06], [1100, 0.05]], 0.3)
	sounds["coin"] = _tone([[1318, 0.07], [1760, 0.16]], 0.4)
	sounds["buy"] = _tone([[660, 0.06], [880, 0.06], [1320, 0.12]], 0.4)
	sounds["error"] = _tone([[220, 0.12], [160, 0.18]], 0.45)
	sounds["levelup"] = _tone([[523, 0.1], [659, 0.1], [784, 0.1], [1046, 0.3]], 0.45)
	sounds["truck"] = _tone([[110, 0.25], [130, 0.25], [110, 0.2]], 0.5)
	sounds["pick"] = _tone([[300, 0.03], [450, 0.04]], 0.25)

func _tone(notes: Array, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	for n in notes:
		var freq: float = n[0]
		var count := int(rate * float(n[1]))
		for i in count:
			var env := 1.0 - float(i) / count
			var v := sin(TAU * freq * float(i) / rate) * env * vol
			var s := int(clampf(v, -1.0, 1.0) * 30000.0)
			data.append(s & 0xFF)
			data.append((s >> 8) & 0xFF)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func play(sound: String) -> void:
	if not enabled or not sounds.has(sound):
		return
	var p: AudioStreamPlayer = players[next]
	next = (next + 1) % players.size()
	p.stream = sounds[sound]
	p.play()
