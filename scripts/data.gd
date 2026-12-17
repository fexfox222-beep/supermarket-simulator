class_name Data
extends RefCounted
## كل أرقام اللعبة: البضاعة والرفوف والتوسعات.

const ZONES := [
	{"name": "المحل الأساسي", "rect": Rect2i(0, 0, 9, 8), "price": 0},
	{"name": "جناح اليمين", "rect": Rect2i(9, 0, 6, 8), "price": 3000},
	{"name": "الصالة الخلفية", "rect": Rect2i(0, -7, 9, 7), "price": 8000},
	{"name": "الجناح الكبير", "rect": Rect2i(9, -7, 6, 7), "price": 15000},
]

const FIXTURES := {
	"shelf": {"name": "رف بقالة", "price": 300, "levels": 3, "cap": 14, "color": Color(0.55, 0.6, 0.72)},
	"produce": {"name": "ستاند خضار وفاكهة", "price": 350, "levels": 3, "cap": 14, "color": Color(0.62, 0.42, 0.24)},
	"bakery": {"name": "رف مخبوزات", "price": 400, "levels": 3, "cap": 14, "color": Color(0.85, 0.65, 0.38)},
	"fridge": {"name": "تلاجة", "price": 900, "levels": 3, "cap": 12, "color": Color(0.9, 0.95, 1.0)},
	"freezer": {"name": "فريزر", "price": 1200, "levels": 2, "cap": 12, "color": Color(0.55, 0.8, 0.95)},
}

# [الاسم، نوع الرف، عدد القطع في الكرتونة، سعر الكرتونة، سعر البيع المعتاد، الشكل، اللون، المستوى]
const PRODUCTS := [
	["أرز", "shelf", 12, 300, 32, "box", "f4f1e4", 1],
	["مكرونة", "shelf", 20, 200, 13, "box", "f2c14e", 1],
	["سكر", "shelf", 10, 280, 35, "box", "7fb8e8", 1],
	["طماطم", "produce", 15, 180, 16, "ball", "e0372f", 1],
	["بطاطس", "produce", 15, 210, 18, "ball", "c99a5b", 1],
	["شاي", "shelf", 24, 480, 26, "box", "c62828", 1],
	["زيت", "shelf", 12, 720, 75, "bottle", "ffd54a", 2],
	["شيبسي", "shelf", 30, 240, 10, "box", "ff7a1a", 2],
	["خيار", "produce", 15, 150, 14, "ball", "3f9b3f", 2],
	["عيش فينو", "bakery", 30, 60, 3, "ball", "d8a25a", 2],
	["مياه معدنية", "shelf", 12, 60, 7, "bottle", "9bd8ff", 2],
	["صلصة", "shelf", 24, 240, 13, "can", "d8342a", 3],
	["فول معلب", "shelf", 24, 360, 20, "can", "8a5a2b", 3],
	["بسكويت", "shelf", 36, 216, 8, "box", "a9682f", 3],
	["موز", "produce", 12, 240, 26, "ball", "ffe135", 3],
	["لبن", "fridge", 12, 420, 45, "bottle", "ffffff", 3],
	["زبادي", "fridge", 24, 144, 8, "can", "eaf2ff", 3],
	["عيش بلدي", "bakery", 40, 60, 2, "ball", "b9854a", 3],
	["تونة", "shelf", 24, 840, 44, "can", "2f6fb0", 4],
	["ملح", "shelf", 24, 120, 7, "box", "dfe6ee", 4],
	["برتقال", "produce", 20, 240, 16, "ball", "ff9800", 4],
	["جبنة بيضا", "fridge", 12, 360, 38, "box", "f7f3d0", 4],
	["مياه غازية", "fridge", 24, 288, 16, "can", "b71c1c", 4],
	["صابون", "shelf", 48, 480, 13, "box", "66cc99", 4],
	["عصير", "fridge", 24, 240, 13, "bottle", "ff8f00", 5],
	["بيض", "fridge", 10, 600, 75, "ball", "f6e3c4", 5],
	["كرواسون", "bakery", 20, 200, 15, "ball", "e09b3d", 5],
	["مسحوق غسيل", "shelf", 8, 480, 75, "box", "3d5afe", 5],
	["تفاح", "produce", 12, 600, 65, "ball", "9ccc3c", 5],
	["دقيق", "shelf", 10, 180, 23, "box", "efe6cf", 5],
	["خضار مجمد", "freezer", 12, 300, 32, "box", "4caf50", 6],
	["آيس كريم", "freezer", 24, 360, 20, "can", "ff80ab", 6],
	["كيك", "bakery", 24, 240, 14, "box", "8d4b2f", 6],
	["برجر", "freezer", 10, 700, 90, "box", "a0522d", 7],
	["فراخ مجمدة", "freezer", 8, 960, 150, "box", "ffc9a3", 7],
	["عدس", "shelf", 12, 480, 50, "box", "e8743b", 7],
	["زبدة", "fridge", 20, 900, 58, "box", "ffe680", 7],
]

const REGISTERS := [Vector2i(2, 6), Vector2i(4, 6), Vector2i(6, 6)]
const REGISTER_PRICES := [0, 1500, 5000]
const CASHIER_PRICES := [800, 2500, 6000]
const STOCKER_PRICES := [1000, 3000, 7000]
const CASHIER_WAGE := 60
const STOCKER_WAGE := 50
const DOOR := Vector2i(8, 7)
const DAY_SECONDS := 210.0

const UPGRADES := {
	"register": {"name": "كاشير أسرع", "base": 600, "max": 5},
	"ads": {"name": "إعلانات (زباين أكتر)", "base": 800, "max": 5},
	"warehouse": {"name": "مخزن أكبر", "base": 700, "max": 5},
	"staff": {"name": "تدريب العمال", "base": 500, "max": 5},
}

## أماكن الرفوف: [المنطقة، الخانة]
static func slots() -> Array:
	var result: Array = []
	var layout := [[[1, 3, 5, 7], [1, 3]], [[10, 12, 14], [1, 3]], [[1, 3, 5, 7], [-2, -4, -6]], [[10, 12, 14], [-2, -4, -6]]]
	for zone in layout.size():
		for z in layout[zone][1]:
			for x in layout[zone][0]:
				result.append([zone, Vector2i(x, z)])
	return result
