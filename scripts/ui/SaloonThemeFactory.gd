class_name SaloonThemeFactory
extends RefCounted

const TITLE_FONT := "res://assets/fonts/Rye-Regular.ttf"
const BUTTON_FONT := "res://assets/fonts/Cinzel-Variable.ttf"
const UI_FONT := "res://assets/fonts/Bitter-Variable.ttf"

static func create_theme() -> Theme:
	var saloon_theme: Theme = Theme.new()
	saloon_theme.default_font = ui_font()
	saloon_theme.default_font_size = 18
	saloon_theme.set_font("font", "Label", ui_font())
	saloon_theme.set_font_size("font_size", "Label", 18)
	saloon_theme.set_font("font", "Button", button_font())
	saloon_theme.set_font_size("font_size", "Button", 19)
	saloon_theme.set_color("font_color", "Button", Color("#2a170e"))
	saloon_theme.set_color("font_hover_color", "Button", Color("#170c07"))
	saloon_theme.set_color("font_pressed_color", "Button", Color("#170c07"))
	saloon_theme.set_color("font_disabled_color", "Button", Color("#756b5d"))
	return saloon_theme

static func title_font() -> FontFile:
	return load(TITLE_FONT)

static func button_font() -> Font:
	var variation: FontVariation = FontVariation.new()
	variation.base_font = load(BUTTON_FONT)
	variation.variation_opentype = {"wght": 650}
	variation.variation_embolden = 0.04
	return variation

static func ui_font() -> FontFile:
	return load(UI_FONT)

static func ui_bold_font() -> Font:
	var variation: FontVariation = FontVariation.new()
	variation.base_font = load(UI_FONT)
	variation.variation_opentype = {"wght": 760}
	variation.variation_embolden = 0.04
	return variation

static func button_style(state: String) -> StyleBoxFlat:
	match state:
		"hover":
			return _button_style(Color("#ffe7b3"), Color("#ffca58"), Color("#6f3b14"), 0, 10)
		"pressed":
			return _button_style(Color("#d4b36f"), Color("#7f5220"), Color("#3e210f"), 2, 4)
		"disabled":
			return _button_style(Color("#7f7565"), Color("#4b443b"), Color("#2f2a25"), 0, 0)
		_:
			return _button_style(Color("#f1d79c"), Color("#b9842d"), Color("#5d3415"), 0, 6)

static func panel_style(kind: String = "default") -> StyleBoxFlat:
	var fill: Color = Color(0.08, 0.05, 0.035, 0.72)
	var border: Color = Color("#b9842d")
	if kind == "cool":
		fill = Color(0.035, 0.09, 0.085, 0.72)
		border = Color("#4f9a96")
	elif kind == "danger":
		fill = Color(0.12, 0.045, 0.035, 0.76)
		border = Color("#b2473b")
	elif kind == "subtle":
		fill = Color(0.045, 0.03, 0.025, 0.55)
		border = Color("#6d5035")

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 14
	style.content_margin_top = 14
	style.content_margin_right = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(0, 0, 0, 0.28)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 5)
	return style

static func _button_style(fill: Color, border: Color, dark_edge: Color, press_offset: int, glow: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = 3
	style.border_width_top = 2
	style.border_width_right = 3
	style.border_width_bottom = 4
	style.corner_radius_top_left = 7
	style.corner_radius_top_right = 7
	style.corner_radius_bottom_left = 7
	style.corner_radius_bottom_right = 7
	style.content_margin_left = 20
	style.content_margin_top = 7 + press_offset
	style.content_margin_right = 20
	style.content_margin_bottom = 7
	style.shadow_color = Color(dark_edge.r, dark_edge.g, dark_edge.b, 0.58)
	style.shadow_size = 10 + glow
	style.shadow_offset = Vector2(0, 4 + press_offset)
	return style
