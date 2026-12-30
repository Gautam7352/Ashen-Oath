class_name RadialSkillButton
extends Button

## Ornate skill slot button with true _draw() radial cooldown sweep,
## keycap badge ([1]-[4]), numeric remaining timer, and mana-dim indicator.

var key_label: String = "1"
var skill_title: String = "—"
var cooldown_remaining: float = 0.0
var cooldown_max: float = 1.0
var has_mana: bool = true
var accent_color: Color = Color(0.95, 0.72, 0.29)


func _ready() -> void:
	custom_minimum_size = Vector2(88, 68)
	clip_contents = true
	text = ""


func update_slot(key_txt: String, title_txt: String, rem: float, max_cd: float, can_afford: bool, acc: Color) -> void:
	key_label = key_txt
	skill_title = title_txt
	cooldown_remaining = maxf(0.0, rem)
	cooldown_max = maxf(0.1, max_cd)
	has_mana = can_afford
	accent_color = acc
	disabled = (title_txt == "" or title_txt == "—" or cooldown_remaining > 0.0 or not can_afford)
	tooltip_text = title_txt
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg := Color(0.06, 0.07, 0.12, 0.92) if has_mana else Color(0.08, 0.06, 0.12, 0.72)
	var border := accent_color if (not disabled and skill_title != "—") else Color(0.45, 0.42, 0.36, 0.65)
	draw_rect(rect, bg, true)
	draw_rect(rect.grow(-1.0), border, false, 2.0)

	# Keycap pill top-left using theme font and scaled sizes
	var f := get_theme_font("font")
	if f == null:
		f = get_theme_default_font()
	var base_sz := maxi(13, get_theme_font_size("font_size"))
	var key_sz := maxi(11, base_sz - 2)
	var name_sz := maxi(12, base_sz - 1)
	var cd_sz := maxi(16, base_sz + 3)
	if f:
		draw_string(f, Vector2(6, 4 + key_sz), key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, key_sz, Color(0.95, 0.80, 0.36))
		var avail_w := maxf(24.0, size.x - 8.0)
		var short_name := skill_title
		if f.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz).x > avail_w:
			var max_chars := maxi(4, short_name.length() - 1)
			while max_chars > 3 and f.get_string_size(short_name.substr(0, max_chars) + ".", HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz).x > avail_w:
				max_chars -= 1
			short_name = short_name.substr(0, max_chars) + "."
		draw_string(f, Vector2(4, size.y * 0.66), short_name, HORIZONTAL_ALIGNMENT_CENTER, avail_w, name_sz, Color(0.94, 0.91, 0.84) if skill_title != "—" else Color(0.5, 0.5, 0.55))

	# True radial cooldown clock sweep
	if cooldown_remaining > 0.0:
		var ratio := clampf(cooldown_remaining / cooldown_max, 0.0, 1.0)
		var c := size * 0.5
		var r := maxf(size.x, size.y) * 0.62
		var pts := PackedVector2Array([c])
		var steps := maxi(6, int(round(28.0 * ratio)))
		for i in range(steps + 1):
			var a := -PI * 0.5 + TAU * ratio * (float(i) / float(steps))
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Color(0.03, 0.03, 0.06, 0.72))
		if f:
			draw_string(f, Vector2(0, size.y * 0.60), "%.1f" % cooldown_remaining, HORIZONTAL_ALIGNMENT_CENTER, size.x, cd_sz, Color(1.0, 0.88, 0.42))
