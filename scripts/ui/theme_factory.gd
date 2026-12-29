class_name ThemeFactory
extends RefCounted

## Balanced "Dark and Whimsical" Shadowborn-aligned UI Theme Factory.
## Bundles SIL OFL Cinzel (display serif) + Lato (crisp sans-serif body).

const BG_PANEL := Color(0.063, 0.071, 0.118, 0.88)      # #10121E deep indigo-slate
const BG_PANEL_DARK := Color(0.043, 0.047, 0.082, 0.95) # #0B0C15
const BG_BTN := Color(0.110, 0.125, 0.200, 0.94)        # #1C2033 slate
const BG_BTN_HOVER := Color(0.165, 0.188, 0.290, 0.98)
const BORDER_BRONZE := Color(0.780, 0.604, 0.263, 0.92) # #C79A43 aged bronze-gold
const ACCENT_AMBER := Color(0.949, 0.722, 0.294, 1.0)   # #F2B84B warm hearth amber
const ACCENT_EMERALD := Color(0.271, 0.831, 0.514, 1.0) # #45D483 secret / heal emerald
const TEXT_IVORY := Color(0.941, 0.894, 0.784, 1.0)     # #F0E4C8

static var _cached_theme: Theme = null
static var _display_font: Font = null
static var _body_font: Font = null


static func get_display_font() -> Font:
	if _display_font == null and ResourceLoader.exists("res://assets/fonts/Cinzel.ttf"):
		_display_font = load("res://assets/fonts/Cinzel.ttf")
	return _display_font


static func get_body_font() -> Font:
	if _body_font == null and ResourceLoader.exists("res://assets/fonts/Lato-Regular.ttf"):
		_body_font = load("res://assets/fonts/Lato-Regular.ttf")
	return _body_font


static func make_box(bg: Color, border: Color, bw: int = 2, radius: int = 7, pad_x: int = 10, pad_y: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme
	var t := Theme.new()
	var body_f := get_body_font()
	if body_f:
		t.default_font = body_f
	t.default_font_size = 13

	t.set_color("font_color", "Label", TEXT_IVORY)
	t.set_color("font_color", "Button", TEXT_IVORY)
	t.set_color("font_hover_color", "Button", ACCENT_AMBER)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.56, 0.64, 0.72))

	t.set_stylebox("panel", "PanelContainer", make_box(BG_PANEL, BORDER_BRONZE, 2, 8, 10, 8))
	t.set_stylebox("normal", "Button", make_box(BG_BTN, BORDER_BRONZE, 1, 6, 10, 6))
	t.set_stylebox("hover", "Button", make_box(BG_BTN_HOVER, ACCENT_AMBER, 2, 6, 10, 6))
	t.set_stylebox("pressed", "Button", make_box(Color(0.22, 0.17, 0.10, 0.96), ACCENT_AMBER, 2, 6, 10, 6))
	t.set_stylebox("disabled", "Button", make_box(Color(0.07, 0.08, 0.12, 0.65), Color(0.35, 0.36, 0.42, 0.55), 1, 6, 10, 6))
	t.set_stylebox("background", "ProgressBar", make_box(BG_PANEL_DARK, Color(0.32, 0.28, 0.20, 0.8), 1, 4, 0, 0))

	_cached_theme = t
	return t


static func load_icon(icon_name: String) -> Texture2D:
	var path := "res://assets/ui/icons/%s.svg" % icon_name
	if ResourceLoader.exists(path):
		return load(path)
	return null
