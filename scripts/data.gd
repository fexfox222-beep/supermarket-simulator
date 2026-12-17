class_name Data
extends RefCounted
## كل أرقام اللعبة: الأقسام، التوسعات، التطويرات.

const ZONES := [
	{"name": "المحل الأساسي", "rect": Rect2i(0, 0, 9, 8), "price": 0},
	{"name": "جناح اليمين", "rect": Rect2i(9, 0, 6, 8), "price": 600},
	{"name": "الصالة الخلفية", "rect": Rect2i(0, -7, 9, 7), "price": 1800},
	{"name": "جناح الهدايا", "rect": Rect2i(9, -7, 6, 7), "price": 4000},
]

# zone, cell, model, buy, cost (شراء القطعة), sell (سعر البيع), cap
const SECTIONS := [
	{"name": "الفاكهة", "model": "display-fruit", "zone": 0, "cell": Vector2i(1, 1), "buy": 0, "cost": 2, "sell": 5, "cap": 12},
	{"name": "المخبز", "model": "display-bread", "zone": 0, "cell": Vector2i(3, 1), "buy": 80, "cost": 3, "sell": 7, "cap": 12},
	{"name": "المعلبات", "model": "display-cans", "zone": 0, "cell": Vector2i(5, 1), "buy": 150, "cost": 4, "sell": 9, "cap": 14},
	{"name": "المقرمشات", "model": "shelf-bags", "zone": 0, "cell": Vector2i(7, 1), "buy": 220, "cost": 4, "sell": 10, "cap": 14},
	{"name": "الكرتونيات", "model": "shelf-boxes", "zone": 0, "cell": Vector2i(1, 3), "buy": 300, "cost": 5, "sell": 12, "cap": 14},
	{"name": "المجمدات", "model": "freezer", "zone": 0, "cell": Vector2i(3, 3), "buy": 420, "cost": 7, "sell": 16, "cap": 12},
	{"name": "المشروبات", "model": "freezers-standing", "zone": 0, "cell": Vector2i(5, 3), "buy": 550, "cost": 6, "sell": 14, "cap": 16},
	{"name": "الورد", "model": "display-flowers", "zone": 1, "cell": Vector2i(11, 1), "buy": 500, "cost": 9, "sell": 22, "cap": 10},
	{"name": "الملابس", "model": "clothing-rack", "zone": 1, "cell": Vector2i(11, 4), "buy": 700, "cost": 14, "sell": 32, "cap": 10},
	{"name": "التيشيرتات", "model": "clothing-table", "zone": 1, "cell": Vector2i(13, 4), "buy": 800, "cost": 12, "sell": 28, "cap": 10},
	{"name": "الإكسسوارات", "model": "display-small", "zone": 1, "cell": Vector2i(13, 1), "buy": 400, "cost": 6, "sell": 15, "cap": 10},
	{"name": "مخبز كبير", "model": "display-bread", "zone": 2, "cell": Vector2i(1, -2), "buy": 600, "cost": 5, "sell": 13, "cap": 18},
	{"name": "سوبر معلبات", "model": "display-cans", "zone": 2, "cell": Vector2i(3, -2), "buy": 750, "cost": 8, "sell": 19, "cap": 18},
	{"name": "الحلويات", "model": "shelf-bags", "zone": 2, "cell": Vector2i(5, -2), "buy": 900, "cost": 9, "sell": 21, "cap": 18},
	{"name": "المنظفات", "model": "shelf-boxes", "zone": 2, "cell": Vector2i(7, -2), "buy": 1000, "cost": 11, "sell": 25, "cap": 16},
	{"name": "الآيس كريم", "model": "freezer", "zone": 2, "cell": Vector2i(2, -5), "buy": 1200, "cost": 10, "sell": 26, "cap": 16},
	{"name": "العصاير", "model": "freezers-standing", "zone": 2, "cell": Vector2i(6, -5), "buy": 1400, "cost": 11, "sell": 27, "cap": 18},
	{"name": "ماكينة الألعاب", "model": "gacha-machine", "zone": 3, "cell": Vector2i(10, -2), "buy": 1500, "cost": 8, "sell": 30, "cap": 20},
	{"name": "باقات الهدايا", "model": "display-flowers", "zone": 3, "cell": Vector2i(12, -5), "buy": 2200, "cost": 20, "sell": 55, "cap": 12},
	{"name": "الأزياء", "model": "clothing-rack", "zone": 3, "cell": Vector2i(13, -2), "buy": 2000, "cost": 24, "sell": 60, "cap": 12},
]

const REGISTERS := [Vector2i(2, 6), Vector2i(4, 6), Vector2i(6, 6)]
const REGISTER_PRICES := [0, 350, 1200]
const CASHIER_PRICES := [150, 500, 1500]
const STOCKER_PRICES := [250, 900, 2500]

const UPGRADES := {
	"register": {"name": "كاشير أسرع", "base": 120, "max": 5},
	"ads": {"name": "إعلانات (زباين أكتر)", "base": 200, "max": 5},
	"capacity": {"name": "رفوف أكبر", "base": 250, "max": 4},
	"staff": {"name": "تدريب العمال", "base": 180, "max": 5},
}

const DOOR := Vector2i(8, 7)
