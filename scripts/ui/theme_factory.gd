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
const BASE_FONT_SIZE: int = 14
const MIN_FONT_SCALE: float = 0.75
const MAX_FONT_SCALE: float = 1.40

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
	t.default_font_size = BASE_FONT_SIZE

	t.set_color("font_color", "Label", TEXT_IVORY)
	t.set_color("font_color", "Button", TEXT_IVORY)
	t.set_color("font_hover_color", "Button", ACCENT_AMBER)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.56, 0.64, 0.72))

	t.set_stylebox("panel", "PanelContainer", make_box(BG_PANEL, BORDER_BRONZE, 2, 8, 10, 8))
	t.set_stylebox("normal", "Button", make_box(BG_BTN, BORDER_BRONZE, 1, 6, 10, 8))
	t.set_stylebox("hover", "Button", make_box(BG_BTN_HOVER, ACCENT_AMBER, 2, 6, 10, 8))
	t.set_stylebox("pressed", "Button", make_box(Color(0.22, 0.17, 0.10, 0.96), ACCENT_AMBER, 2, 6, 10, 8))
	t.set_stylebox("disabled", "Button", make_box(Color(0.07, 0.08, 0.12, 0.65), Color(0.35, 0.36, 0.42, 0.55), 1, 6, 10, 8))
	t.set_stylebox("background", "ProgressBar", make_box(BG_PANEL_DARK, Color(0.32, 0.28, 0.20, 0.8), 1, 4, 0, 0))

	# Touch-friendly scrollbars (~14px wide/tall with generous grabber thumbs)
	var v_track := make_box(Color(0.05, 0.06, 0.10, 0.72), Color(0.28, 0.25, 0.20, 0.45), 1, 6, 7, 4)
	var v_grab := make_box(Color(0.42, 0.35, 0.22, 0.88), BORDER_BRONZE, 1, 6, 7, 18)
	var v_grab_hi := make_box(Color(0.56, 0.46, 0.27, 0.96), ACCENT_AMBER, 1, 6, 7, 18)
	var v_grab_pr := make_box(Color(0.72, 0.56, 0.29, 1.0), ACCENT_AMBER, 1, 6, 7, 18)
	t.set_stylebox("scroll", "VScrollBar", v_track)
	t.set_stylebox("scroll_focus", "VScrollBar", v_track)
	t.set_stylebox("grabber", "VScrollBar", v_grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", v_grab_hi)
	t.set_stylebox("grabber_pressed", "VScrollBar", v_grab_pr)

	var h_track := make_box(Color(0.05, 0.06, 0.10, 0.72), Color(0.28, 0.25, 0.20, 0.45), 1, 6, 4, 7)
	var h_grab := make_box(Color(0.42, 0.35, 0.22, 0.88), BORDER_BRONZE, 1, 6, 18, 7)
	var h_grab_hi := make_box(Color(0.56, 0.46, 0.27, 0.96), ACCENT_AMBER, 1, 6, 18, 7)
	var h_grab_pr := make_box(Color(0.72, 0.56, 0.29, 1.0), ACCENT_AMBER, 1, 6, 18, 7)
	t.set_stylebox("scroll", "HScrollBar", h_track)
	t.set_stylebox("scroll_focus", "HScrollBar", h_track)
	t.set_stylebox("grabber", "HScrollBar", h_grab)
	t.set_stylebox("grabber_highlight", "HScrollBar", h_grab_hi)
	t.set_stylebox("grabber_pressed", "HScrollBar", h_grab_pr)

	# Touch-friendly PopupMenu dropdown rows (~40-44px tall for OptionButton pickers)
	t.set_color("font_color", "PopupMenu", TEXT_IVORY)
	t.set_color("font_hover_color", "PopupMenu", ACCENT_AMBER)
	t.set_color("font_disabled_color", "PopupMenu", Color(0.55, 0.56, 0.64, 0.72))
	t.set_font_size("font_size", "PopupMenu", BASE_FONT_SIZE)
	t.set_constant("v_separation", "PopupMenu", 22)
	t.set_constant("h_separation", "PopupMenu", 10)
	t.set_constant("item_start_padding", "PopupMenu", 12)
	t.set_constant("item_end_padding", "PopupMenu", 12)
	t.set_stylebox("panel", "PopupMenu", make_box(BG_PANEL_DARK, BORDER_BRONZE, 2, 8, 8, 8))
	t.set_stylebox("hover", "PopupMenu", make_box(BG_BTN_HOVER, ACCENT_AMBER, 1, 5, 10, 8))

	_cached_theme = t
	return t


static func apply_font_scale(theme: Theme, font_scale: float) -> void:
	if theme == null:
		return
	var clamped := clampf(font_scale, MIN_FONT_SCALE, MAX_FONT_SCALE)
	var scaled_size := int(round(float(BASE_FONT_SIZE) * clamped))
	theme.default_font_size = scaled_size
	theme.set_font_size("font_size", "PopupMenu", scaled_size)


static func load_icon(icon_name: String) -> Texture2D:
	var path := "res://assets/ui/icons/%s.svg" % icon_name
	if ResourceLoader.exists(path):
		return load(path)
	return null
