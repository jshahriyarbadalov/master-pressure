## Единый стиль игры (T-62, 1.0.10) — один источник цветов для всего интерфейса.
## Кнопки, карточка заказа, меню, плитки, окна, обучение и подсветки на поле
## берут цвета только отсюда: GameTheme.c("success"), GameTheme.c("ink", 0.5).
## Палитры самих пиксельных спрайтов (трубы, вода, комнаты) живут в pixel_art.gd
## и themes.gd — это рисунок, а не интерфейс; их перерисует T-60.
## Тест-сторож (tests/test_theme.gd): Color("…") и Color(r, g, b) в game/ui/
## разрешены только в этом файле и в pixel_art.gd / themes.gd.
extends RefCounted

## Палитра игры: медь труб, сталь, вода бака, латунь, кирпич, бумага карточки.
const C := {
	# фон и текст (как у поля: тёмно-синий, кремовый текст)
	"bg": "141821",
	"bg_field": "1d2330",
	"cell": "2a3142",
	"wall": "12151c",
	"text": "f2e6d0",
	"text_dim": "8b93a4",
	"shade": "000000",       # затемнение под окнами и обучением (с альфой)
	"light": "ffffff",       # блики, снег, полупрозрачные надписи (с альфой)
	# бумага карточки заказа и пузыри
	"paper": "efe3c8",
	"paper_edge": "cbb994",
	"paper_row": "e6d6b3",
	"paper_light": "fffaf0",
	"ink": "2a1f1d",
	"ink_dim": "7a6a55",
	"edge": "1b2a3a",        # тёмный контур рамок и полей ввода
	"field_hint": "8a95a5",  # подсказка в пустом поле ввода
	# смысловые цвета — одни и те же на поле, в карточке, меню и окнах
	"success": "57c785",
	"success_dark": "2f6b45",
	"gold": "f2c14e",
	"gold_dark": "c9962a",
	"star": "ffcf3a",
	"star_off": "d9d2c0",
	"danger": "e4573d",
	"short": "ff9d87",       # цена, на которую не хватает монет
	"leak": "ff4d6d",
	"water_lo": "1b4b8a",
	"water_hi": "6fd3ff",
	"ice": "cceeff",
	"night": "3b5bdb",
	"locked": "3a4256",
	# элементы поля (простая отрисовка без спрайтов)
	"pipe_plain": "8a93a6",
	"source": "3a86ff",
	"tap": "e9c46a",
	"tap_low": "f4845f",
	# плитки меню
	"tile_water": "8cc2ff",
	"tile_water_in": "1f3b66",
}

## «Стекло и медь» (T-60, 1.0.11): кнопка — стеклянная трубка с тёмным контуром,
## внутри жидкость цвета действия; пустое стекло — обычные кнопки.
## [заливка (жидкость или стекло), блик сверху, контур]
const KIT := {
	"normal": ["2c4766", "d6ecff", "0d1420"],   # пустое стекло: обычные кнопки
	"primary": ["3fb1ff", "e6f6ff", "0d1420"],  # вода: главное действие («Продолжить», «Дальше»)
	"water": ["2fa7c9", "e6f6ff", "0d1420"],    # бирюзовая вода: заказ дня
	"hint": ["f2c14e", "fff3c4", "0d1420"],     # золото: подсказка
	"menu": ["2c4766", "d6ecff", "0d1420"],     # пустое стекло: меню
	"restart": ["c7613f", "ffd2bf", "0d1420"],  # кирпич: заново, сбросить
	"festive": ["e04a5c", "ffd0d6", "0d1420"],  # красный: событие
	"card": ["22364f", "a9c4e0", "0d1420"],     # тёмное стекло: карточки
}

## Стекло и медь: стенки трубок, хомуты, блики (поле, кнопки, карточки).
const GLASS := {
	"glass": "2c4766",       # стенка трубки
	"glass_dry": "1f2c3d",   # сухая труба на поле — тусклее
	"glass_dark": "22364f",  # панели и карточки
	"outline": "0d1420",     # тёмный контур всего
	"shine": "d6ecff",       # блик на стекле
	"copper": "d08a48",      # медный хомут
	"copper_hi": "f3c27f",
	"tile_a": "20304a",      # клетки поля
	"tile_b": "233450",
	"field": "1b2638",       # фон поля и экранов
}

## Фон поля из Мастерской (T-84): [фон, клетка, клетка через одну].
## Раньше сухая труба и клетка были почти одного цвета (контраст 1,1) — игроки их не различали.
## Тест следит, чтобы труба или её кант отличались от клетки хотя бы в 3 раза.
const BOARDS := {
	"steel": ["34496a", "617da6", "6a86af"],
	"sky": ["6685ab", "9db6d3", "a8c0db"],
	"sand": ["a8977a", "e0d2b2", "e8dcc0"],
	"night": ["1b2638", "20304a", "233450"],
	"caspian": ["3f7d78", "7dbcb0", "89c6ba"],
}
static var board := "steel"  ## выбранный фон; ставит main.apply_look()


## Цвет поля: 0 — фон, 1 и 2 — клетки. id — чужой фон (образец в Мастерской).
static func b(part: int, id := "") -> Color:
	return Color(BOARDS[id if id != "" else board][part])


## Лица персонажей (T-61, 1.0.13): кожа, волосы, ткань. Рисует game/ui/face.gd.
const FACE := {
	"skin0": "f6d3b5", "skin1": "ecbd95", "skin2": "d9a077", "skin3": "b97c52",
	"black": "2c2430", "brown": "5b3a29", "chestnut": "8b4a2c", "grey": "9aa3ad", "white": "eceff1",
	"blond": "e2b765", "red": "b8532d",
	"c_red": "d2503f", "c_blue": "3a78c2", "c_navy": "2b3f63", "c_green": "4b9a5f", "c_teal": "2f9c9a",
	"c_purple": "8a62b8", "c_pink": "e08aa6", "c_yellow": "efb83f", "c_orange": "e8863a", "c_white": "f4f1ea",
	"c_brown": "8a6342", "c_grey": "76808f", "c_lime": "9dbb4a", "c_black": "343a46",
	"line": "241a22", "blush": "e8806a", "lips": "b5483f", "mouth": "6b2430",
}


static func f(name: String, alpha := 1.0) -> Color:
	var col := Color(FACE[name])
	col.a = alpha
	return col


static func g(name: String, alpha := 1.0) -> Color:
	var col := Color(GLASS[name])
	col.a = alpha
	return col


static func c(name: String, alpha := 1.0) -> Color:
	var col := Color(C[name])
	col.a = alpha
	return col


static func kit(kind: String, part: int) -> Color:
	return Color(KIT[kind][part])
