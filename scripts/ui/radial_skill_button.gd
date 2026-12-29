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
	custom_minimum_size = Vector2(72, 64)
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

	# Keycap pill top-left
	var f := get_theme_default_font()
	if f:
		draw_string(f, Vector2(6, 15), key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.80, 0.36))
		var short_name := skill_title if skill_title.length() <= 10 else skill_title.substr(0, 9) + "."
		draw_string(f, Vector2(4, size.y * 0.62), short_name, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 10, Color(0.94, 0.91, 0.84) if skill_title != "—" else Color(0.5, 0.5, 0.55))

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
			draw_string(f, Vector2(0, size.y * 0.58), "%.1f" % cooldown_remaining, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(1.0, 0.88, 0.42))
