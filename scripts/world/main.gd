extends Node3D

## Ashen-Oath — Complete Story-Driven, Interconnected Multi-Room Chapter 1 ARPG.
## Wires Chapter1Builder (3-4x larger zones), StoryData, QuestManager, CompanionAI (Ser Tomas),
## Interactive Props (Gates, Explosive Casks, Spike Traps, Cracked Walls, Chests, Twin Braziers,
## Hungry Well, Training Dummy), Reactive NPC Dialogue, [J] Codex, +1..+5 Upgrading & Affixes.

const Chapter1BuilderScript := preload("res://scripts/world/zones/chapter1_builder.gd")
const Chapter2BuilderScript := preload("res://scripts/world/zones/chapter2_builder.gd")
const Chapter34BuilderScript := preload("res://scripts/world/zones/chapter3_4_builder.gd")
const Chapter5BuilderScript := preload("res://scripts/world/zones/chapter5_builder.gd")
const ThrallAIScript := preload("res://scripts/ai/thrall_ai.gd")
const WorldMapModalScript := preload("res://scripts/ui/world_map_modal.gd")
const InventoryModalScript := preload("res://scripts/ui/inventory_modal.gd")
const SettingsModalScript := preload("res://scripts/ui/settings_modal.gd")
const TouchHUDScript := preload("res://scripts/ui/touch_hud.gd")
const RadialSkillButtonScript := preload("res://scripts/ui/radial_skill_button.gd")
const ThemeFactoryScript := preload("res://scripts/ui/theme_factory.gd")
const DifficultyConfigScript := preload("res://scripts/core/difficulty_config.gd")
const SettingsManagerScript := preload("res://scripts/core/settings_manager.gd")
const StoryDataScript := preload("res://scripts/narrative/story_data.gd")
const QuestManagerScript := preload("res://scripts/narrative/quest_manager.gd")
const CompanionAIScript := preload("res://scripts/ai/companion_ai.gd")
const EnemyAIScript := preload("res://scripts/ai/enemy_ai.gd")
const InteractableScript := preload("res://scripts/world/interactable.gd")
const LootDropScript := preload("res://scripts/world/loot_drop.gd")
const FloatingTextScript := preload("res://scripts/world/floating_text.gd")
const SaveSystemScript := preload("res://scripts/core/save_system.gd")
const MultiClassScript := preload("res://scripts/character/multi_class_manager.gd")
const LootSystemScript := preload("res://scripts/loot/loot_system.gd")
const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")
const AudioManagerScript := preload("res://scripts/audio/audio_manager.gd")
const MinimapScript := preload("res://scripts/ui/minimap.gd")
const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")
const PORTAL_SHADER := "res://assets/shaders/portal_vortex.gdshader"

const ZONE_META: Dictionary = {
	"sanctuary": {"name": "Ashen Village", "subtitle": "Safe Haven", "center": Vector3(0, 0, 0), "half": Vector2(18, 15), "spawn": Vector3(0, 1.0, 5.2), "secrets_total": 0},
	"courtyard": {"name": "Old Graveyard", "subtitle": "", "center": Vector3(140, 0, 0), "half": Vector2(38, 31), "spawn": Vector3(140, 1.0, 21.8), "secrets_total": 3},
	"nave": {"name": "Abandoned Crypt", "subtitle": "", "center": Vector3(280, 0, 0), "half": Vector2(42, 33), "spawn": Vector3(280, 1.0, 25.0), "secrets_total": 3},
	"sanctum": {"name": "Warden's Sanctum", "subtitle": "Boss Arena", "center": Vector3(440, 0, 0), "half": Vector2(20, 20), "spawn": Vector3(440, 1.0, 13.5), "secrets_total": 0},
	"swamp": {"name": "Sunken Mire", "subtitle": "", "center": Vector3(0, 0, -140), "half": Vector2(36, 29), "spawn": Vector3(0, 1.0, -118.0), "secrets_total": 2},
	"abbey": {"name": "Ruined Cloister", "subtitle": "", "center": Vector3(140, 0, -140), "half": Vector2(36, 29), "spawn": Vector3(140, 1.0, -118.0), "secrets_total": 2},
	"bell_tower": {"name": "Brood Bell Tower", "subtitle": "Ch.2 Boss Arena", "center": Vector3(280, 0, -140), "half": Vector2(21, 21), "spawn": Vector3(280, 1.0, -126.0), "secrets_total": 0},
	"cove": {"name": "Sunken Cove", "subtitle": "Ch.3 — Act II", "center": Vector3(0, 0, -280), "half": Vector2(36, 28), "spawn": Vector3(0, 1.0, -260.0), "secrets_total": 2},
	"lab": {"name": "Vaelor's Lab", "subtitle": "Ch.4 — Act II", "center": Vector3(140, 0, -280), "half": Vector2(36, 28), "spawn": Vector3(140, 1.0, -260.0), "secrets_total": 2},
	"wastes": {"name": "Shattered Wastes", "subtitle": "Ch.5 — Act III", "center": Vector3(0, 0, -420), "half": Vector2(38, 29), "spawn": Vector3(0, 1.0, -398.0), "secrets_total": 2},
	"choir_core": {"name": "Hollow Choir Core", "subtitle": "FINAL BOSS", "center": Vector3(140, 0, -420), "half": Vector2(22, 22), "spawn": Vector3(140, 1.0, -406.0), "secrets_total": 0},
}

const SKILL_GLYPHS: Dictionary = {
	"shield_bash": "🛡", "cleave_arc": "⚔", "shadowstep": "◐", "rift_pulse": "✦",
	"soul_siphon": "✚", "raise_thrall": "☠", "bone_snare": "⚡", "skyward_dive": "☄",
	"radiant_sweep": "◈", "riposte_lunge": "⚔", "dagger_fan": "✦", "phantom_flurry": "⚡", "gale_dash": "◐",
	"cinder_nova": "🔥", "frost_lance": "❄",
}

const SECRET_CHEST_MAP: Dictionary = {
	"gy_secret_chest": "gy_cracked_orchard",
	"cr_oss_secret_chest": "cr_cracked_ossuary",
	"cr_east_chest": "cr_east_chest",
	"sw_secret_chest": "sw_cracked_west",
	"sw_east_chest": "sw_east_chest",
	"ab_west_chest": "ab_west_chest",
	"ab_east_chest": "ab_east_chest",
	"cv_secret_chest": "cv_cracked_smuggler",
	"cv_east_chest": "cv_east_chest",
	"lb_west_chest": "lb_west_chest",
	"lb_east_chest": "lb_east_chest",
	"ws_secret_chest": "ws_cracked_west",
	"ws_odyssey_chest": "ws_odyssey_chest",
}

const DEFAULT_CONTROLS_HINT: String = "WASD: Move | LMB/Hold: Combo/Spin | Space: Roll | Tab: Ethereal | 1-4: Skills | E: Interact | O: Settings"

var current_zone: String = "sanctuary"
var save_sys
var quest_mgr
var audio_mgr
var settings_mgr
var _companion: Node3D = null
var _sliding_wall: Node3D = null
var _active_boss: Node3D = null
var _active_boss_ch2: Node3D = null
var _active_boss_ch3: Node3D = null
var _active_boss_ch4: Node3D = null
var _active_boss_ch5: Node3D = null
var _combo_lbl: Label
var _touch_root: Control
var _zone_roots: Dictionary = {}
var _build_target_zone: String = "sanctuary"
var _title_selected_class: String = "vanguard"
var _title_class_btns: Dictionary = {}
var _title_diff_btns: Dictionary = {}
var _has_saved_game: bool = false
var _continue_btn: Button
var _modal_open: String = "" # "", "skills", "inventory", "map", "dialogue", "codex", "settings"
var _dialogue_data: Dictionary = {}
var _in_title: bool = true
var _flicker_lights: Array[Dictionary] = []
var _zone_flicker_lights: Dictionary = {} # zone_id -> Array[Dictionary]
var _portal_positions: Dictionary = {}
var _secret_positions: Dictionary = {}
var _found_secret_positions: Dictionary = {} # zone_id -> Array[Vector3]
var _model_cache: Dictionary = {}
var _time: float = 0.0
var _hitstop_timer: float = 0.0
var _minimap_timer: float = 0.0
var _skill_cd_max: Dictionary = {}
var _shatter_applied_to_weapon: bool = false
var _settings: Dictionary = {
	"shake_enabled": true,
	"shake_scale": 1.0,
	"aim_assist": true,
	"music_vol": 0.75,
	"sfx_vol": 0.85,
	"amb_vol": 0.65,
	"music_muted": false,
	"sfx_muted": false,
	"amb_muted": false,
}
var _quest_collapsed: bool = false

@onready var _player: Node3D = $Player
@onready var _cam: Camera3D = $IsoCamera
@onready var _hud: CanvasLayer = $HUD

var _title_overlay: Control
var _hud_root: Control
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _mana_bar: ProgressBar
var _xp_bar: ProgressBar
var _xp_lbl: Label
var _weapon_lbl: Label
var _gold_lbl: Label
var _potion_lbl: Label
var _zone_lbl: Label
var _secrets_lbl: Label
var _quest_lbl: Label
var _quest_panel: PanelContainer
var _prompt_lbl: Label
var _prompt_icon: TextureRect
var _log_lbl: Label
var _hint_lbl: Label
var _skill_buttons: Array = []
var _dodge_lbl: Label
var _dodge_cd_overlay: ColorRect
var _boss_box: VBoxContainer
var _boss_lbl: Label
var _boss_bar: ProgressBar
var _minimap: Control
var _modal_panel: PanelContainer
var _modal_title: Label
var _modal_body: VBoxContainer
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_equip_btn: Button
var _toast_timer: float = 0.0
var _toast_item: Dictionary = {}
var _memorial_group: Node3D
var _tl_panel: PanelContainer
var _tr_stack: VBoxContainer
var _bc_box: VBoxContainer
var _prompt_row: HBoxContainer
var _skill_row: HBoxContainer
var _title_vbox: Control
var _title_bot: VBoxContainer
var _title_gear_btn: Button
var _modal_close_btn: Button
var _menu_btn_entries: Array[Dictionary] = []
var _qt_toggle: Button
var _safe_insets: Vector4 = Vector4.ZERO
var _touch_quest_default_applied: bool = false


func _ready() -> void:
	save_sys = SaveSystemScript.new()
	quest_mgr = QuestManagerScript.new()
	settings_mgr = SettingsManagerScript.new()
	settings_mgr.load_from_disk()
	audio_mgr = AudioManagerScript.new()
	audio_mgr.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(audio_mgr)
	_hud.process_mode = Node.PROCESS_MODE_ALWAYS

	for zid in ZONE_META.keys():
		var zr := Node3D.new()
		zr.name = "Zone_" + zid
		add_child(zr)
		_zone_roots[zid] = zr

	_memorial_group = Node3D.new()
	_memorial_group.name = "MemorialGraves"
	get_zone_root("sanctuary").add_child(_memorial_group)

	Chapter1BuilderScript.build_all(self)
	Chapter2BuilderScript.build_all(self)
	Chapter34BuilderScript.build_all(self)
	Chapter5BuilderScript.build_all(self)
	_build_companion()
	_build_hud()
	_build_title_screen()

	_player.hud_updated.connect(_on_hud_updated)
	_player.combat_log.connect(_on_combat_log)
	_player.interacted_prop.connect(_on_interacted_prop)
	_player.player_died.connect(_on_player_died)
	_player.spawn_floating_text.connect(_spawn_floating_text)
	_player.impact_feel.connect(_on_impact_feel)
	_player.play_sfx.connect(func(n: String) -> void: audio_mgr.play(n))
	_player.combo_changed.connect(_on_combo_changed)
	_player.summon_thrall_requested.connect(_on_summon_thrall)
	_player.charge_progress.connect(func(r: float) -> void:
		if _touch_root and _touch_root.has_method("set_charge_ratio"):
			_touch_root.set_charge_ratio(r)
	)
	quest_mgr.state_changed.connect(_refresh_zone_hud)

	for st in get_tree().get_nodes_in_group("gaze_statues"):
		st.set_player_ref(_player)
	for mr in get_tree().get_nodes_in_group("mirrors"):
		mr.aligned_changed.connect(_on_mirror_aligned)

	for enemy in get_tree().get_nodes_in_group("enemies"):
		_wire_enemy(enemy)

	for prop in get_tree().get_nodes_in_group("interactables"):
		if prop.has_signal("interacted"):
			prop.interacted.connect(_on_interacted_prop)
	for b in get_tree().get_nodes_in_group("breakables"):
		if b.has_signal("smashed"):
			b.smashed.connect(_on_breakable_smashed)
	for c in get_tree().get_nodes_in_group("explosive_casks"):
		c.exploded.connect(_on_cask_exploded)
	for w in get_tree().get_nodes_in_group("cracked_walls"):
		w.wall_shattered.connect(_on_wall_shattered)
	for ch in get_tree().get_nodes_in_group("chests"):
		ch.chest_opened.connect(_on_chest_opened)
	for br in get_tree().get_nodes_in_group("braziers"):
		br.brazier_lit.connect(_on_brazier_lit)

	_player.input_blocked = true
	_cam.orbit_title = true
	_hud_root.visible = false
	_title_overlay.visible = true

	var saved: Dictionary = save_sys.load_state()
	_has_saved_game = not saved.is_empty()
	if _continue_btn:
		_continue_btn.visible = _has_saved_game
	if _has_saved_game:
		_player.load_save_dict(saved)
		_title_selected_class = _player.origin_class
		if saved.has("quests"):
			quest_mgr.from_dict(saved["quests"])
		if saved.has("settings") and saved["settings"] is Dictionary:
			for k in saved["settings"].keys():
				_settings[k] = saved["settings"][k]
		_apply_settings()
		_player.heirloom_bonus_dmg = quest_mgr.heirloom_bonus_dmg
		_player.shatter_bonus_dmg = quest_mgr.shatter_bonus_dmg
		_sync_world_from_save()
		_apply_ng_plus_scaling(false)
	else:
		_apply_settings()

	_apply_mobile_graphics_optimizations()
	_set_training_dummy_labels_visible(false)
	_apply_settings_live()
	_apply_ng_plus_scaling(false)
	_set_active_zone_visibility("sanctuary")
	_refresh_title_highlights()
	if get_viewport() and not get_viewport().size_changed.is_connected(_apply_safe_area):
		get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()

	if OS.get_cmdline_user_args().has("--capture-shot"):
		_run_capture_sequence()


func _apply_mobile_graphics_optimizations() -> void:
	var is_mobile_gpu := (RenderingServer.get_current_rendering_method() == "mobile") or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	if not is_mobile_gpu:
		return
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we and we.environment:
		we.environment.ssao_enabled = false
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_scale = 0.75
		vp.positional_shadow_atlas_size = 1024
	RenderingServer.directional_shadow_atlas_set_size(1024, false)
	var sun := get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if sun:
		sun.directional_shadow_max_distance = 42.0
	for n in get_tree().root.find_children("*", "OmniLight3D", true, false):
		(n as OmniLight3D).shadow_enabled = false
	for n in get_tree().root.find_children("*", "SpotLight3D", true, false):
		(n as SpotLight3D).shadow_enabled = false


func _set_training_dummy_labels_visible(vis: bool) -> void:
	for d in get_tree().get_nodes_in_group("training_dummies"):
		for c in d.get_children():
			if c is Label3D:
				c.visible = vis


func _strip_desktop_keycaps(text: String) -> String:
	var out := text
	for tag in [" [Tab]", "[Tab] ", "[Tab]", " [I]", "[I] ", "[I]", " [C]", "[C] ", "[C]", " [J]", "[J] ", "[J]", " [M]", "[M] ", "[M]", " [E]", "[E] ", "[E]", " [Q]", "[Q] ", "[Q]"]:
		out = out.replace(tag, "")
	return out.strip_edges()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if _modal_open != "":
				_close_modal()
			elif not _in_title:
				_toggle_modal("settings")
		NOTIFICATION_APPLICATION_PAUSED:
			_reset_touch_and_pinch()
			if not _in_title and _player != null and save_sys != null and quest_mgr != null:
				_save_progress()
				if _modal_open == "":
					_pause_for_modal("settings")
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_reset_touch_and_pinch()
			if not _in_title and _player != null and save_sys != null and quest_mgr != null:
				_save_progress()


func _reset_touch_and_pinch() -> void:
	if _touch_root and _touch_root.has_method("reset_touches"):
		_touch_root.reset_touches()
	if _cam and _cam.has_method("reset_pinch_touches"):
		_cam.reset_pinch_touches()


func _is_touch_active() -> bool:
	return _touch_root != null and _touch_root.visible


func _compute_safe_insets() -> Vector4:
	if not (OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")):
		return Vector4.ZERO
	var win_size := Vector2(DisplayServer.window_get_size())
	var vp := get_viewport()
	if vp == null or win_size.x <= 0.0 or win_size.y <= 0.0:
		return Vector4.ZERO
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return Vector4.ZERO
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if safe.size.x <= 0.0 or safe.size.y <= 0.0:
		return Vector4.ZERO
	var sx := vp_size.x / win_size.x
	var sy := vp_size.y / win_size.y
	var left := clampf(safe.position.x * sx, 0.0, vp_size.x * 0.15)
	var top := clampf(safe.position.y * sy, 0.0, vp_size.y * 0.15)
	var right := clampf((win_size.x - safe.end.x) * sx, 0.0, vp_size.x * 0.15)
	var bottom := clampf((win_size.y - safe.end.y) * sy, 0.0, vp_size.y * 0.15)
	return Vector4(left, top, right, bottom)


func _apply_safe_area() -> void:
	_safe_insets = _compute_safe_insets()
	var left := _safe_insets.x
	var top := _safe_insets.y
	var right := _safe_insets.z
	var bottom := _safe_insets.w
	if _tl_panel:
		_tl_panel.position = Vector2(14.0 + left, 12.0 + top)
	if _tr_stack:
		_tr_stack.offset_left = -274.0 - right
		_tr_stack.offset_right = -14.0 - right
		_tr_stack.offset_top = 12.0 + top
	if _boss_box:
		_boss_box.offset_top = 12.0 + top
	if _title_gear_btn:
		_title_gear_btn.offset_left = -64.0 - right
		_title_gear_btn.offset_right = -16.0 - right
		_title_gear_btn.offset_top = 16.0 + top
		_title_gear_btn.offset_bottom = 64.0 + top
	if _title_vbox:
		_title_vbox.offset_top = 12.0 + top
	if _title_bot:
		var safe_bm := maxf(12.0, bottom + 8.0)
		_title_bot.offset_top = 0.0
		_title_bot.offset_bottom = -safe_bm
	if _touch_root and _touch_root.has_method("set_safe_insets"):
		_touch_root.set_safe_insets(left, top, right, bottom)
	_clamp_modal_panel()
	_apply_touch_hud_layout()


func _clamp_modal_panel() -> void:
	if _modal_panel == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var left := _safe_insets.x
	var top := _safe_insets.y
	var right := _safe_insets.z
	var bottom := _safe_insets.w
	var pad := 16.0
	var avail_w := maxf(300.0, vp_size.x - left - right - pad * 2.0)
	var avail_h := maxf(240.0, vp_size.y - top - bottom - pad * 2.0)
	var target_w := minf(860.0, avail_w)
	var target_h := minf(560.0, avail_h)
	var center_offset_x := (left - right) * 0.5
	var center_offset_y := (top - bottom) * 0.5
	_modal_panel.offset_left = center_offset_x - target_w * 0.5
	_modal_panel.offset_right = center_offset_x + target_w * 0.5
	_modal_panel.offset_top = center_offset_y - target_h * 0.5
	_modal_panel.offset_bottom = center_offset_y + target_h * 0.5


func _apply_touch_hud_layout() -> void:
	var touch_on := _is_touch_active()
	var left := _safe_insets.x
	var top := _safe_insets.y
	var right := _safe_insets.z
	var bottom := _safe_insets.w
	if _skill_row:
		_skill_row.visible = not touch_on
	if _hint_lbl:
		_hint_lbl.visible = not touch_on
	if _bc_box:
		_bc_box.visible = (_modal_open == "")
		if touch_on:
			_bc_box.offset_left = -220
			_bc_box.offset_right = 220
			_bc_box.offset_top = -62 - bottom
			_bc_box.offset_bottom = -8 - bottom
		else:
			_bc_box.offset_left = -360
			_bc_box.offset_right = 360
			_bc_box.offset_top = -132 - bottom
			_bc_box.offset_bottom = -10 - bottom
	if _toast_panel:
		if touch_on:
			_toast_panel.anchor_left = 0.5
			_toast_panel.anchor_right = 0.5
			_toast_panel.anchor_top = 0.0
			_toast_panel.anchor_bottom = 0.0
			_toast_panel.offset_left = -170
			_toast_panel.offset_right = 170
			_toast_panel.offset_top = 74 + top
			_toast_panel.offset_bottom = 170 + top
		else:
			_toast_panel.anchor_left = 0.0
			_toast_panel.anchor_right = 0.0
			_toast_panel.anchor_top = 1.0
			_toast_panel.anchor_bottom = 1.0
			_toast_panel.offset_left = 16 + left
			_toast_panel.offset_right = 340 + left
			_toast_panel.offset_top = -120 - bottom
			_toast_panel.offset_bottom = -20 - bottom
	if _combo_lbl:
		if touch_on:
			_combo_lbl.anchor_top = 0.22
			_combo_lbl.offset_left = -486 - right
			_combo_lbl.offset_right = -286 - right
		else:
			_combo_lbl.anchor_top = 0.44
			_combo_lbl.offset_left = -260 - right
			_combo_lbl.offset_right = -24 - right
	if _modal_close_btn:
		_modal_close_btn.text = "Close" if touch_on else "Close [Esc]"
	for entry in _menu_btn_entries:
		var mb: Button = entry.get("btn")
		if is_instance_valid(mb):
			var label: String = String(entry.get("label", ""))
			var key_tag: String = String(entry.get("key", ""))
			mb.tooltip_text = label if touch_on else "%s [%s]" % [label, key_tag]


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	_hitstop_timer = 0.0
	_model_cache.clear()
	_flicker_lights.clear()
	_zone_flicker_lights.clear()
	_portal_positions.clear()
	_secret_positions.clear()
	_found_secret_positions.clear()
	_skill_buttons.clear()
	_zone_roots.clear()
	_toast_item.clear()
	_dialogue_data.clear()
	SlashVFXScript.clear_caches()


func _apply_settings() -> void:
	if _cam:
		if "shake_enabled" in _cam:
			_cam.set("shake_enabled", bool(_settings.get("shake_enabled", true)))
		if "shake_scale" in _cam:
			_cam.set("shake_scale", float(_settings.get("shake_scale", 1.0)))
	if _player and "aim_assist" in _player:
		_player.set("aim_assist", bool(_settings.get("aim_assist", true)))
	if audio_mgr:
		audio_mgr.set_music_volume(float(_settings.get("music_vol", 0.75)))
		audio_mgr.set_sfx_volume(float(_settings.get("sfx_vol", 0.85)))
		audio_mgr.set_amb_volume(float(_settings.get("amb_vol", 0.65)))
		audio_mgr.set_muted("music", bool(_settings.get("music_muted", false)))
		audio_mgr.set_muted("sfx", bool(_settings.get("sfx_muted", false)))
		audio_mgr.set_muted("amb", bool(_settings.get("amb_muted", false)))


func _apply_shatter_bonus() -> void:
	if _player:
		_player.shatter_bonus_dmg = quest_mgr.shatter_bonus_dmg


func _apply_settings_live() -> void:
	if settings_mgr == null:
		return
	var diff_id := String(settings_mgr.get_val("difficulty", "medium"))
	var oath := bool(settings_mgr.get_val("oathbound", false))
	var ddef := DifficultyConfigScript.get_def(diff_id, oath)
	if _player:
		_player.potion_refill_mult = float(ddef["potion_refill_mult"])
		if _player.input_adapter:
			_player.input_adapter.set_mode(String(settings_mgr.get_val("control_mode", "pc")))
	if _cam and _cam.has_method("apply_settings"):
		_cam.apply_settings(
			String(settings_mgr.get_val("camera_projection", "perspective")),
			bool(settings_mgr.get_val("camera_zoom_enabled", true)),
			float(settings_mgr.get_val("camera_zoom_distance", 1.0)),
			String(settings_mgr.get_val("occlusion_mode", "fade")),
			bool(settings_mgr.get_val("screen_shake", true))
		)
	if _touch_root:
		var cm := String(settings_mgr.get_val("control_mode", "pc"))
		if _touch_root.has_method("set_control_mode"):
			_touch_root.set_control_mode("dual_stick" if cm == "dual_stick" else "arcade")
		if _touch_root.has_method("apply_appearance"):
			_touch_root.apply_appearance(float(settings_mgr.get_val("touch_opacity", 0.82)), float(settings_mgr.get_val("touch_scale", 1.0)))
		_touch_root.visible = settings_mgr.should_show_touch_hud()
	var m_vol := float(settings_mgr.get_val("vol_master", 0.90))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.001, m_vol)))
	Engine.max_fps = int(settings_mgr.get_val("fps_cap", 60))
	var fs := float(settings_mgr.get_val("font_scale", 1.0))
	var tf_script: Script = ThemeFactoryScript
	for m in tf_script.get_script_method_list():
		if String(m.get("name", "")) == "apply_font_scale":
			var ui_theme: Theme = _hud_root.theme if (_hud_root and _hud_root.theme) else ThemeFactoryScript.get_theme()
			if ui_theme:
				tf_script.call("apply_font_scale", ui_theme, fs)
			break
	_apply_safe_area()
	_apply_ng_plus_scaling(false)
	_refresh_title_highlights()


func get_zone_root(zid: String) -> Node3D:
	if _zone_roots.has(zid):
		return _zone_roots[zid]
	return self


func _set_active_zone_visibility(active_zid: String) -> void:
	for zid in _zone_roots.keys():
		var zr: Node3D = _zone_roots[zid]
		var on: bool = (String(zid) == active_zid)
		zr.visible = on
		zr.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _apply_ng_plus_scaling(refill_all: bool = false) -> void:
	var ng := int(quest_mgr.ng_plus_level)
	var diff_id := String(settings_mgr.get_val("difficulty", "medium")) if settings_mgr else "medium"
	var oath := bool(settings_mgr.get_val("oathbound", false)) if settings_mgr else false
	var ddef := DifficultyConfigScript.get_def(diff_id, oath)
	var hp_mult := (1.0 + float(ng) * 0.35) * float(ddef["enemy_hp_mult"])
	var dmg_mult := (1.0 + float(ng) * 0.25) * float(ddef["enemy_dmg_mult"])
	var wind_mult := float(ddef["windup_mult"])
	var xp_mult := (1.0 + float(ng) * 0.20) * float(ddef["xp_mult"])
	var gold_mult := (1.0 + float(ng) * 0.20) * float(ddef["gold_mult"])
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.has_method("apply_scaling"):
			e.apply_scaling(hp_mult, dmg_mult, wind_mult, xp_mult, gold_mult, refill_all)


func _rebuild_memorial_graves() -> void:
	if _memorial_group == null:
		return
	for c in _memorial_group.get_children():
		c.queue_free()
	for i in range(quest_mgr.retired_heroes.size()):
		var rh: Dictionary = quest_mgr.retired_heroes[i]
		var pos := Vector3(-8.5 + float(i % 5) * 2.2, 0.0, -7.5 - float(int(i / 5)) * 2.2)
		var gpath := "res://assets/models/kaykit/halloween/gravestone.gltf"
		if ResourceLoader.exists(gpath):
			var gs: Node3D = load(gpath).instantiate()
			gs.position = pos
			gs.scale = Vector3(0.85, 0.85, 0.85)
			_memorial_group.add_child(gs)
		var lbl := Label3D.new()
		lbl.position = pos + Vector3(0, 1.55, 0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 24
		lbl.pixel_size = 0.006
		lbl.modulate = ThemeFactoryScript.ACCENT_AMBER
		lbl.text = "%s\nLv.%d %s" % [String(rh.get("name", "Hero")), int(rh.get("level", 1)), String(rh.get("class", "")).capitalize()]
		_memorial_group.add_child(lbl)


func _wire_enemy(enemy: Node3D) -> void:
	enemy.set_player_ref(_player)
	enemy.died.connect(_on_enemy_died)
	enemy.hp_changed.connect(_on_enemy_hp_changed)
	if enemy.has_signal("boss_phase_changed"):
		enemy.boss_phase_changed.connect(_on_boss_phase_changed)
	if enemy.has_signal("summon_requested"):
		enemy.summon_requested.connect(_on_boss_summon)


func _build_companion() -> void:
	_companion = CharacterBody3D.new()
	_companion.set_script(CompanionAIScript)
	_companion.set_player_ref(_player)
	_companion.bark.connect(func(txt: String, pos: Vector3) -> void: _spawn_floating_text(pos, txt, Color(0.55, 1.0, 0.72), false))
	_companion.visible = false
	add_child(_companion)


func _resolve_zone_for_pos(world_pos: Vector3) -> String:
	var best_z := current_zone
	var best_d := 1e9
	for zid in ZONE_META.keys():
		var c: Vector3 = ZONE_META[zid]["center"]
		var d := Vector2(world_pos.x - c.x, world_pos.z - c.z).length()
		if d < best_d:
			best_d = d
			best_z = String(zid)
	return best_z


func _mark_secret_position_found(zone_id: String, world_pos: Vector3) -> void:
	if not _found_secret_positions.has(zone_id):
		_found_secret_positions[zone_id] = []
	var arr: Array = _found_secret_positions[zone_id]
	for p in arr:
		if p.distance_to(world_pos) < 1.5:
			return
	arr.append(world_pos)


func _sync_world_from_save() -> void:
	_found_secret_positions.clear()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.apply_persisted_hp(save_sys.get_enemy_hp(enemy.enemy_uid, enemy.max_hp))
	if save_sys.count_secrets_in_zone("nave") > 0 and _sliding_wall:
		_sliding_wall.position.x -= 4.8
	for g in get_tree().get_nodes_in_group("locked_gates"):
		if quest_mgr.opened_gates.has(g.gate_id):
			g.open_gate(true)
	for ch in get_tree().get_nodes_in_group("chests"):
		if quest_mgr.opened_chests.has(ch.chest_id):
			ch.set_opened_silent()
			if SECRET_CHEST_MAP.has(ch.chest_id):
				var oz := _resolve_zone_for_pos(ch.global_position)
				save_sys.mark_secret_found(oz, String(SECRET_CHEST_MAP[ch.chest_id]))
				_mark_secret_position_found(oz, ch.global_position)
	for w in get_tree().get_nodes_in_group("cracked_walls"):
		if quest_mgr.broken_walls.has(w.wall_id):
			w.shatter_instant()
			_mark_secret_position_found(_resolve_zone_for_pos(w.global_position), w.global_position)
	for prop in get_tree().get_nodes_in_group("interactables"):
		if prop.interact_type == "secret_sword" and save_sys.secrets_found.has("courtyard:relic_sword"):
			_mark_secret_position_found("courtyard", prop.global_position)
		elif prop.interact_type == "secret_lever" and save_sys.secrets_found.has("nave:bookcase_wall"):
			_mark_secret_position_found("nave", prop.global_position)
		elif prop.interact_type == "hungry_well" and save_sys.secrets_found.has("courtyard:hungry_well"):
			_mark_secret_position_found("courtyard", prop.global_position)
	for br in get_tree().get_nodes_in_group("braziers"):
		if quest_mgr.brazier_lit_ids.has(br.brazier_id):
			br.light_now(true)
	for mr in get_tree().get_nodes_in_group("mirrors"):
		if quest_mgr.aligned_mirrors.has(mr.mirror_id):
			mr.set_aligned_silent()
	# Ensure defeated bosses keep later campaign chapters unlocked on loaded saves.
	if quest_mgr.boss_ch2_slain: quest_mgr.mark_zone_visited("cove")
	if quest_mgr.boss_ch3_slain: quest_mgr.mark_zone_visited("lab")
	if quest_mgr.boss_ch4_slain:
		quest_mgr.mark_zone_visited("wastes")
		quest_mgr.mark_zone_visited("choir_core")
	if _companion:
		_companion.visible = quest_mgr.tomas_freed and quest_mgr.companion_enabled
	_rebuild_memorial_graves()


func _process(delta: float) -> void:
	_time += delta
	if get_tree().paused:
		if Engine.time_scale != 1.0:
			Engine.time_scale = 1.0
		_hitstop_timer = 0.0
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer -= delta
		if _hitstop_timer <= 0.0:
			Engine.time_scale = 1.0

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel:
			_toast_panel.visible = false

	# Iterate flicker lights ONLY for the active zone.
	var active_lights: Array = _zone_flicker_lights.get(current_zone, [])
	for fl in active_lights:
		var light: OmniLight3D = fl["node"]
		if not is_instance_valid(light):
			continue
		var base_e: float = fl["energy"]
		light.light_energy = base_e * (0.86 + 0.14 * sin(_time * 9.5 + fl["phase"]) + 0.06 * sin(_time * 22.0))

	if _minimap and not _in_title:
		_minimap_timer += delta
		if _minimap_timer >= 0.10:
			_minimap_timer = 0.0
			_refresh_minimap()


func _refresh_minimap() -> void:
	var meta: Dictionary = ZONE_META[current_zone]
	_minimap.zone_id = current_zone
	_minimap.zone_center = meta["center"]
	_minimap.zone_half_size = meta["half"]
	_minimap.player_pos = _player.global_position
	_minimap.player_yaw = _player.rotation.y
	_minimap.pulse_time = _time
	_minimap.show_companion = (_companion != null and _companion.visible)
	if _companion:
		_minimap.companion_pos = _companion.global_position
	if _minimap.has_method("reveal_around_player"):
		_minimap.reveal_around_player(save_sys, 2)
	elif _minimap.has_method("mark_explored"):
		if _minimap.mark_explored(_player.global_position, 2.2):
			quest_mgr.minimap_fog[current_zone] = _minimap.export_grid()
	if _minimap.has_method("export_grid"):
		quest_mgr.minimap_fog[current_zone] = _minimap.export_grid()
	var edots: Array[Dictionary] = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_dead and e.zone_id == current_zone:
			edots.append({"pos": e.global_position, "boss": e.is_boss, "spectral": e.is_spectral})
	_minimap.enemy_dots = edots
	var pdots: Array[Vector3] = []
	for v in _portal_positions.get(current_zone, []):
		pdots.append(v)
	_minimap.portal_dots = pdots
	var sdots: Array[Vector3] = []
	var found_arr: Array = _found_secret_positions.get(current_zone, [])
	for v in _secret_positions.get(current_zone, []):
		var already_found := false
		for fp in found_arr:
			if v.distance_to(fp) <= 4.5:
				already_found = true
				break
		if not already_found:
			sdots.append(v)
	_minimap.secret_dots = sdots
	_minimap.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _in_title:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and _modal_open != "":
			_close_modal()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_C: _toggle_modal("skills")
			KEY_I: _toggle_modal("inventory")
			KEY_M: _toggle_modal("map")
			KEY_J: _toggle_modal("codex")
			KEY_O: _toggle_modal("settings")
			KEY_T:
				if settings_mgr:
					var cur_on: bool = _touch_root.visible if _touch_root else false
					settings_mgr.set_val("touch_hud_override", "off" if cur_on else "on")
					settings_mgr.save_to_disk()
					_apply_settings_live()
			KEY_ESCAPE:
				if _modal_open != "":
					_close_modal()
				else:
					_toggle_modal("settings")


func _start_game(load_existing: bool) -> void:
	_in_title = false
	_title_overlay.visible = false
	_hud_root.visible = true
	Engine.time_scale = 1.0
	_hitstop_timer = 0.0
	get_tree().paused = false
	_player.input_blocked = false
	_cam.orbit_title = false
	_set_training_dummy_labels_visible(true)
	if _is_touch_active() and not _touch_quest_default_applied:
		_quest_collapsed = true
		if _quest_panel:
			_quest_panel.visible = false
		_touch_quest_default_applied = true
	if not load_existing:
		save_sys.reset_all_enemies()
		save_sys.secrets_found.clear()
		_found_secret_positions.clear()
		quest_mgr.keys.clear()
		quest_mgr.codex_unlocked.clear()
		quest_mgr.opened_gates.clear()
		quest_mgr.opened_chests.clear()
		quest_mgr.broken_walls.clear()
		quest_mgr.brazier_lit_ids.clear()
		quest_mgr.aligned_mirrors.clear()
		quest_mgr.minimap_fog.clear()
		var init_z: Array[String] = ["sanctuary", "courtyard", "swamp"]
		quest_mgr.visited_zones = init_z
		quest_mgr.boss_ch1_slain = false
		quest_mgr.boss_ch2_slain = false
		quest_mgr.boss_ch3_slain = false
		quest_mgr.boss_ch4_slain = false
		quest_mgr.boss_ch5_slain = false
		quest_mgr.tomas_freed = false
		quest_mgr.well_tosses = 0
		quest_mgr.sunbell_shards = 0
		quest_mgr.mirrors_aligned = 0
		quest_mgr.ending_choice = ""
		quest_mgr.shatter_bonus_dmg = 0.0
		_shatter_applied_to_weapon = false
		_player.level = 1
		_player.xp = 0
		_player.xp_needed = 100
		_player.loot.create_starter_items()
		_player.loot.gold = 200
		_player.set_origin_class(_title_selected_class)
		_player.heirloom_bonus_dmg = quest_mgr.heirloom_bonus_dmg
		for e in get_tree().get_nodes_in_group("enemies"):
			e.respawn_full()
		_apply_ng_plus_scaling()
		_save_progress()
	_teleport_to_zone("sanctuary")
	audio_mgr.play("secret", 0.04, -10.0)


func _on_impact_feel(shake: float, hitstop_sec: float, zoom: float) -> void:
	if _cam:
		_cam.add_shake(shake)
		if zoom > 0.0:
			_cam.zoom_punch(zoom)
	if get_tree().paused or hitstop_sec <= 0.0:
		return
	if _player and _player.has_method("apply_hitstop"):
		# Per-entity hitstop keeps camera shake, sparks, and timers live!
		_player.apply_hitstop(hitstop_sec)
	else:
		# Gentle fallback when per-entity hitstop is unavailable.
		Engine.time_scale = 0.25
		_hitstop_timer = hitstop_sec * 0.25


# ==================== BUILDER HOOKS (called by Chapter1Builder) ====================

func _place(path: String, pos: Vector3, yaw_deg: float = 0.0, s: float = 1.0, parent_zone: String = "") -> Node3D:
	if not _model_cache.has(path):
		if ResourceLoader.exists(path):
			_model_cache[path] = load(path)
		else:
			return null
	var packed: PackedScene = _model_cache[path]
	var inst: Node3D = packed.instantiate()
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	inst.scale = Vector3(s, s, s)
	var target_parent: Node3D = get_zone_root(parent_zone if parent_zone != "" else _build_target_zone)
	target_parent.add_child(inst)
	return inst


func _make_lantern_light(pos: Vector3, col: Color, energy: float, r: float = 13.0, with_fire: bool = true, parent_zone: String = "") -> void:
	var owner_z := parent_zone if parent_zone != "" else _build_target_zone
	var target_parent: Node3D = get_zone_root(owner_z)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 0.6, 0)
	light.light_color = col
	light.omni_range = r
	target_parent.add_child(light)
	var entry := {"node": light, "energy": energy, "phase": randf() * 6.28}
	_flicker_lights.append(entry)
	if not _zone_flicker_lights.has(owner_z):
		_zone_flicker_lights[owner_z] = []
	_zone_flicker_lights[owner_z].append(entry)
	if with_fire:
		target_parent.add_child(FXFactoryScript.make_fire_particles(pos, col.lightened(0.25), col.darkened(0.25), 0.72))


func _make_portal(pos: Vector3, target_zone: String, prompt: String, col: Color, owner_zone: String) -> void:
	var target_parent: Node3D = get_zone_root(owner_zone)
	var prop := Area3D.new()
	prop.set_script(InteractableScript)
	prop.interact_type = "portal"
	prop.target_zone = target_zone
	prop.prompt_text = prompt
	prop.position = pos
	prop.add_to_group("interactables")
	# Cached stone archway frame so portals feel grounded without uncached load() per portal!
	var arch_path := "res://assets/models/kaykit/halloween/arch_gate.gltf"
	if not _model_cache.has(arch_path) and ResourceLoader.exists(arch_path):
		_model_cache[arch_path] = load(arch_path)
	if _model_cache.has(arch_path):
		var arch: Node3D = (_model_cache[arch_path] as PackedScene).instantiate()
		arch.position = Vector3(0, -1.5, 0)
		arch.scale = Vector3(1.12, 1.12, 1.12)
		prop.add_child(arch)
	var gate := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.35, 2.75)
	gate.mesh = qm
	if ResourceLoader.exists(PORTAL_SHADER):
		var sm := ShaderMaterial.new()
		sm.shader = load(PORTAL_SHADER)
		sm.set_shader_parameter("color_inner", col.lightened(0.28))
		sm.set_shader_parameter("color_outer", col.darkened(0.22))
		gate.material_override = sm
	else:
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(col.r, col.g, col.b, 0.45)
		gm.emission_enabled = true
		gm.emission = col
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gate.material_override = gm
	prop.add_child(gate)
	prop.add_child(FXFactoryScript.make_portal_vortex(Vector3.ZERO, col))
	var glow := OmniLight3D.new()
	glow.light_color = col
	glow.light_energy = 2.0
	glow.omni_range = 8.5
	prop.add_child(glow)
	target_parent.add_child(prop)
	if not _portal_positions.has(owner_zone):
		_portal_positions[owner_zone] = []
	_portal_positions[owner_zone].append(pos)


# ==================== UI (TITLE, HUD, DIALOGUE, CODEX, SKILLS, BAG+UPGRADE, MAP, SETTINGS) ====================

func _make_panel_style(bg: Color, border: Color, bw: int = 2, radius: int = 8) -> StyleBoxFlat:
	return ThemeFactoryScript.make_box(bg, border, bw, radius, 10, 8)


func _refresh_title_highlights() -> void:
	for arch in _title_class_btns.keys():
		var cb: Button = _title_class_btns[arch]
		var sel: bool = (String(arch) == _title_selected_class)
		cb.add_theme_stylebox_override("normal", ThemeFactoryScript.make_box(
			Color(0.24, 0.16, 0.08, 0.96) if sel else ThemeFactoryScript.BG_BTN,
			ThemeFactoryScript.ACCENT_AMBER if sel else ThemeFactoryScript.BORDER_BRONZE,
			2 if sel else 1, 6
		))
	if settings_mgr:
		var cur_d := String(settings_mgr.get_val("difficulty", "medium"))
		for d_id in _title_diff_btns.keys():
			var db: Button = _title_diff_btns[d_id]
			var dsel: bool = (String(d_id) == cur_d)
			db.add_theme_stylebox_override("normal", ThemeFactoryScript.make_box(
				Color(0.16, 0.24, 0.36, 0.96) if dsel else ThemeFactoryScript.BG_PANEL,
				ThemeFactoryScript.ACCENT_AMBER if dsel else Color(0.45, 0.42, 0.38, 0.8),
				2 if dsel else 1, 6
			))


func _build_title_screen() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_overlay.offset_left = 0.0
	_title_overlay.offset_top = 0.0
	_title_overlay.offset_right = 0.0
	_title_overlay.offset_bottom = 0.0
	_title_overlay.theme = ThemeFactoryScript.get_theme()
	_hud.add_child(_title_overlay)

	var title_scrim := PanelContainer.new()
	title_scrim.anchor_left = 0.5
	title_scrim.anchor_right = 0.5
	title_scrim.anchor_top = 0.05
	title_scrim.offset_left = -340
	title_scrim.offset_right = 340
	title_scrim.add_theme_stylebox_override("panel", ThemeFactoryScript.make_box(Color(0.03, 0.035, 0.07, 0.64), Color(0.78, 0.60, 0.26, 0.45), 1, 12, 24, 10))
	_title_overlay.add_child(title_scrim)

	var vbox := VBoxContainer.new()
	_title_vbox = title_scrim
	title_scrim.add_child(vbox)

	var title := Label.new()
	title.text = "ASHEN OATH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 66)
	var disp_f := ThemeFactoryScript.get_display_font()
	if disp_f:
		title.add_theme_font_override("font", disp_f)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.88))
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.modulate = ThemeFactoryScript.ACCENT_AMBER
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "THE BROKEN SUNBELL"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.modulate = ThemeFactoryScript.TEXT_IVORY
	vbox.add_child(sub)

	# Title Settings Gear Button (top-right)
	var gear_btn := Button.new()
	gear_btn.anchor_left = 1.0
	gear_btn.anchor_right = 1.0
	gear_btn.offset_left = -64
	gear_btn.offset_right = -16
	gear_btn.offset_top = 16
	gear_btn.offset_bottom = 64
	gear_btn.custom_minimum_size = Vector2(48, 48)
	gear_btn.icon = ThemeFactoryScript.load_icon("gear_settings")
	gear_btn.tooltip_text = "Settings"
	gear_btn.pressed.connect(func() -> void: _toggle_modal("settings"))
	_title_gear_btn = gear_btn
	_title_overlay.add_child(gear_btn)

	var bot := VBoxContainer.new()
	bot.anchor_left = 0.5
	bot.anchor_right = 0.5
	bot.anchor_top = 0.58
	bot.anchor_bottom = 1.0
	bot.alignment = BoxContainer.ALIGNMENT_END
	bot.offset_left = -330
	bot.offset_right = 330
	bot.offset_top = 0
	bot.offset_bottom = -12
	bot.add_theme_constant_override("separation", 8)
	_title_bot = bot
	_title_overlay.add_child(bot)

	var class_row := HBoxContainer.new()
	class_row.alignment = BoxContainer.ALIGNMENT_CENTER
	class_row.add_theme_constant_override("separation", 12)
	bot.add_child(class_row)
	_title_class_btns.clear()
	for pair in [["VANGUARD", "vanguard"], ["NIGHTSTALKER", "nightstalker"], ["VOIDWEAVER", "voidweaver"]]:
		var cb := Button.new()
		cb.text = pair[0]
		cb.custom_minimum_size = Vector2(180, 48)
		var arch: String = pair[1]
		cb.pressed.connect(func() -> void:
			_title_selected_class = arch
			_player.preview_origin_class(arch)
			_refresh_title_highlights()
			audio_mgr.play("swing_1", 0.05)
		)
		class_row.add_child(cb)
		_title_class_btns[arch] = cb

	var diff_row := HBoxContainer.new()
	diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_row.add_theme_constant_override("separation", 8)
	bot.add_child(diff_row)
	_title_diff_btns.clear()
	for d_id in DifficultyConfigScript.MODES:
		var ddef: Dictionary = DifficultyConfigScript.DEFS[d_id]
		var db := Button.new()
		db.text = "%s" % ddef["label"].to_upper()
		db.custom_minimum_size = Vector2(118, 44)
		var chosen_d: String = d_id
		db.pressed.connect(func() -> void:
			if settings_mgr:
				settings_mgr.set_val("difficulty", chosen_d)
				settings_mgr.save_to_disk()
				_apply_settings_live()
		)
		diff_row.add_child(db)
		_title_diff_btns[d_id] = db

	var play_row := HBoxContainer.new()
	play_row.alignment = BoxContainer.ALIGNMENT_CENTER
	play_row.add_theme_constant_override("separation", 14)
	bot.add_child(play_row)
	_continue_btn = Button.new()
	_continue_btn.text = "CONTINUE"
	_continue_btn.custom_minimum_size = Vector2(220, 50)
	_continue_btn.add_theme_font_size_override("font_size", 20)
	_continue_btn.add_theme_stylebox_override("normal", ThemeFactoryScript.make_box(Color(0.56, 0.14, 0.16, 0.96), ThemeFactoryScript.ACCENT_AMBER, 2, 8))
	_continue_btn.visible = _has_saved_game
	_continue_btn.pressed.connect(func() -> void: _start_game(true))
	play_row.add_child(_continue_btn)
	var play_btn := Button.new()
	play_btn.text = "NEW GAME"
	play_btn.custom_minimum_size = Vector2(220, 50)
	play_btn.add_theme_font_size_override("font_size", 20)
	play_btn.add_theme_stylebox_override("normal", ThemeFactoryScript.make_box(Color(0.14, 0.20, 0.34, 0.96), ThemeFactoryScript.BORDER_BRONZE, 2, 8))
	play_btn.pressed.connect(func() -> void: _start_game(false))
	play_row.add_child(play_btn)
	if _modal_panel and _modal_panel.get_parent() == _hud:
		_hud.move_child(_modal_panel, -1)


func _build_hud() -> void:
	for c in _hud.get_children(): c.queue_free()
	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.offset_left = 0.0
	_hud_root.offset_top = 0.0
	_hud_root.offset_right = 0.0
	_hud_root.offset_bottom = 0.0
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.theme = ThemeFactoryScript.get_theme()
	_hud.add_child(_hud_root)

	# Top-Left Frame (Compact HP / Mana / XP + Weapon Set A/B + Gold/Keys)
	var tl_panel := PanelContainer.new()
	tl_panel.position = Vector2(14, 12)
	tl_panel.add_theme_stylebox_override("panel", ThemeFactoryScript.make_box(ThemeFactoryScript.BG_PANEL, ThemeFactoryScript.BORDER_BRONZE, 2, 8, 10, 7))
	_tl_panel = tl_panel
	_hud_root.add_child(tl_panel)
	var tl := VBoxContainer.new()
	tl.custom_minimum_size = Vector2(224, 0)
	tl.add_theme_constant_override("separation", 3)
	tl_panel.add_child(tl)
	_hp_lbl = Label.new()
	_hp_lbl.add_theme_font_size_override("font_size", 12)
	tl.add_child(_hp_lbl)
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(220, 14)
	_hp_bar.show_percentage = false
	_hp_bar.add_theme_stylebox_override("fill", ThemeFactoryScript.make_box(Color(0.86, 0.16, 0.20), Color(1, 0.42, 0.42), 0, 4, 0, 0))
	tl.add_child(_hp_bar)
	_mana_bar = ProgressBar.new()
	_mana_bar.custom_minimum_size = Vector2(220, 9)
	_mana_bar.show_percentage = false
	_mana_bar.add_theme_stylebox_override("fill", ThemeFactoryScript.make_box(Color(0.22, 0.52, 0.98), Color(0.5, 0.80, 1), 0, 4, 0, 0))
	tl.add_child(_mana_bar)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(220, 4)
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("fill", ThemeFactoryScript.make_box(ThemeFactoryScript.ACCENT_AMBER, Color(1, 1, 1), 0, 2, 0, 0))
	tl.add_child(_xp_bar)
	_xp_lbl = Label.new()
	_weapon_lbl = Label.new()
	_gold_lbl = Label.new()
	_potion_lbl = Label.new()
	for l in [_xp_lbl, _weapon_lbl, _gold_lbl, _potion_lbl]:
		l.add_theme_font_size_override("font_size", 11)
		tl.add_child(l)

	# Boss Bar Top-Center (Cinzel serif)
	_boss_box = VBoxContainer.new()
	_boss_box.anchor_left = 0.5
	_boss_box.anchor_right = 0.5
	_boss_box.offset_left = -250
	_boss_box.offset_right = 250
	_boss_box.offset_top = 12
	_boss_box.visible = false
	_hud_root.add_child(_boss_box)
	var boss_pill := PanelContainer.new()
	boss_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boss_pill.add_theme_stylebox_override("panel", ThemeFactoryScript.make_box(Color(0.04, 0.04, 0.08, 0.72), Color(0.78, 0.32, 0.24, 0.65), 1, 6, 12, 3))
	_boss_box.add_child(boss_pill)
	_boss_lbl = Label.new()
	_boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_lbl.add_theme_font_size_override("font_size", 19)
	var df := ThemeFactoryScript.get_display_font()
	if df:
		_boss_lbl.add_theme_font_override("font", df)
	_boss_lbl.modulate = Color(1.0, 0.45, 0.36)
	boss_pill.add_child(_boss_lbl)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(480, 16)
	_boss_bar.show_percentage = false
	_boss_bar.add_theme_stylebox_override("fill", ThemeFactoryScript.make_box(Color(0.80, 0.10, 0.16), Color(1.0, 0.42, 0.28), 1, 4, 0, 0))
	_boss_box.add_child(_boss_bar)

	# Top-Right: Zone + Secrets X/Y + Fog-of-War Minimap + Settings Gear + SVG Modal Icons + Collapsible Quest Tracker
	var tr := VBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -274
	tr.offset_right = -14
	tr.offset_top = 12
	tr.add_theme_constant_override("separation", 4)
	_tr_stack = tr
	_hud_root.add_child(tr)
	_zone_lbl = Label.new()
	_zone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if df:
		_zone_lbl.add_theme_font_override("font", df)
	tr.add_child(_zone_lbl)
	_secrets_lbl = Label.new()
	_secrets_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_secrets_lbl.modulate = ThemeFactoryScript.ACCENT_AMBER
	tr.add_child(_secrets_lbl)

	var mm_wrap := HBoxContainer.new()
	mm_wrap.alignment = BoxContainer.ALIGNMENT_END
	tr.add_child(mm_wrap)
	_minimap = Control.new()
	_minimap.set_script(MinimapScript)
	_minimap.custom_minimum_size = Vector2(138, 114)
	mm_wrap.add_child(_minimap)

	var menu_row := HBoxContainer.new()
	menu_row.alignment = BoxContainer.ALIGNMENT_END
	menu_row.add_theme_constant_override("separation", 6)
	tr.add_child(menu_row)
	_menu_btn_entries.clear()
	for entry in [["skills", "C", "skills"], ["bag", "I", "inventory"], ["codex", "J", "codex"], ["map", "M", "map"], ["gear_settings", "Esc", "settings"]]:
		var btn := Button.new()
		btn.icon = ThemeFactoryScript.load_icon(entry[0])
		btn.tooltip_text = "%s [%s]" % [entry[2].capitalize(), entry[1]]
		btn.custom_minimum_size = Vector2(44, 42)
		var target_m: String = entry[2]
		btn.pressed.connect(func() -> void: _toggle_modal(target_m))
		menu_row.add_child(btn)
		_menu_btn_entries.append({"btn": btn, "label": entry[2].capitalize(), "key": entry[1]})

	var qt_toggle := Button.new()
	qt_toggle.text = "Quest"
	qt_toggle.custom_minimum_size = Vector2(84, 38)
	qt_toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
	qt_toggle.pressed.connect(func() -> void:
		_quest_collapsed = not _quest_collapsed
		if _quest_panel: _quest_panel.visible = not _quest_collapsed
	)
	_qt_toggle = qt_toggle
	tr.add_child(qt_toggle)

	_quest_panel = PanelContainer.new()
	_quest_panel.add_theme_stylebox_override("panel", ThemeFactoryScript.make_box(ThemeFactoryScript.BG_PANEL, Color(0.78, 0.60, 0.26, 0.72), 1, 6, 8, 6))
	tr.add_child(_quest_panel)
	_quest_lbl = Label.new()
	_quest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quest_lbl.add_theme_font_size_override("font_size", 11)
	_quest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_lbl.custom_minimum_size = Vector2(236, 0)
	_quest_panel.add_child(_quest_lbl)

	# Combo Hit Counter (Right-Center)
	_combo_lbl = Label.new()
	_combo_lbl.anchor_left = 1.0
	_combo_lbl.anchor_right = 1.0
	_combo_lbl.anchor_top = 0.44
	_combo_lbl.offset_left = -260
	_combo_lbl.offset_right = -24
	_combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_lbl.add_theme_font_size_override("font_size", 28)
	_combo_lbl.modulate = ThemeFactoryScript.ACCENT_AMBER
	_combo_lbl.visible = false
	_hud_root.add_child(_combo_lbl)

	# Non-blocking Quick-Equip Toast (Bottom-Left)
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.0
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_left = 16
	_toast_panel.offset_right = 330
	_toast_panel.offset_top = -104
	_toast_panel.offset_bottom = -20
	_toast_panel.add_theme_stylebox_override("panel", ThemeFactoryScript.make_box(Color(0.07, 0.07, 0.13, 0.94), Color(0.96, 0.78, 0.28), 2, 8))
	_toast_panel.visible = false
	_hud_root.add_child(_toast_panel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	_toast_panel.add_child(tv)
	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 12)
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_toast_lbl)
	var t_row := HBoxContainer.new()
	tv.add_child(t_row)
	_toast_equip_btn = Button.new()
	_toast_equip_btn.text = "Quick Equip"
	_toast_equip_btn.custom_minimum_size = Vector2(132, 42)
	_toast_equip_btn.pressed.connect(_on_quick_equip_pressed)
	t_row.add_child(_toast_equip_btn)
	var t_dismiss := Button.new()
	t_dismiss.text = "Hide"
	t_dismiss.custom_minimum_size = Vector2(72, 42)
	t_dismiss.pressed.connect(func() -> void:
		_toast_timer = 0.0
		_toast_panel.visible = false
	)
	t_row.add_child(t_dismiss)

	# Full Multi-Touch Mobile HUD (Arcade & Dual-Stick, wired to try_dodge!)
	var touch := Control.new()
	touch.set_script(TouchHUDScript)
	touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch.offset_left = 0.0
	touch.offset_top = 0.0
	touch.offset_right = 0.0
	touch.offset_bottom = 0.0
	touch.visible = false
	touch.move_vector_changed.connect(func(v: Vector2) -> void:
		if _player and _player.input_adapter: _player.input_adapter.touch_move = v
	)
	touch.aim_vector_changed.connect(func(v: Vector2) -> void:
		if _player and _player.input_adapter: _player.input_adapter.touch_aim = v
	)
	touch.attack_pressed.connect(func() -> void: _player.begin_touch_attack())
	touch.attack_released.connect(func() -> void: _player.release_touch_attack())
	touch.dodge_pressed.connect(func() -> void:
		if _player:
			if _player.has_method("try_dodge"):
				_player.try_dodge()
			elif _player.input_adapter:
				_player.input_adapter.buffer_action("dodge")
	)
	touch.swap_pressed.connect(func() -> void: _player.swap_weapon())
	touch.potion_pressed.connect(func() -> void: _player.use_potion())
	touch.interact_pressed.connect(func() -> void: _player.trigger_contextual_action())
	touch.skill_pressed.connect(func(idx: int) -> void: _player.cast_active_slot(idx))
	_touch_root = touch
	_hud_root.add_child(_touch_root)

	# Bottom-Center Action Bar: Contextual Hand Glyph + 4 Radial-Cooldown Skill Tiles
	var bc := VBoxContainer.new()
	bc.anchor_left = 0.5
	bc.anchor_right = 0.5
	bc.anchor_top = 1.0
	bc.anchor_bottom = 1.0
	bc.offset_left = -360
	bc.offset_right = 360
	bc.offset_top = -132
	bc.offset_bottom = -10
	bc.add_theme_constant_override("separation", 4)
	_bc_box = bc
	_hud_root.add_child(bc)

	var prompt_row := HBoxContainer.new()
	prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_row.add_theme_constant_override("separation", 6)
	_prompt_row = prompt_row
	bc.add_child(prompt_row)
	_prompt_icon = TextureRect.new()
	_prompt_icon.texture = ThemeFactoryScript.load_icon("hand_interact")
	_prompt_icon.custom_minimum_size = Vector2(22, 22)
	_prompt_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_prompt_icon.visible = false
	prompt_row.add_child(_prompt_icon)
	_prompt_lbl = Label.new()
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 16)
	_prompt_lbl.modulate = ThemeFactoryScript.ACCENT_AMBER
	prompt_row.add_child(_prompt_lbl)

	var skill_row := HBoxContainer.new()
	skill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	skill_row.add_theme_constant_override("separation", 8)
	_skill_row = skill_row
	bc.add_child(skill_row)
	_skill_buttons.clear()
	for i in range(4):
		var sb := Button.new()
		sb.set_script(RadialSkillButtonScript)
		var slot := i
		sb.pressed.connect(func() -> void: _player.cast_active_slot(slot))
		skill_row.add_child(sb)
		_skill_buttons.append(sb)

	# Dodge Cooldown Indicator beside skill slots
	var dodge_panel := PanelContainer.new()
	dodge_panel.custom_minimum_size = Vector2(88, 40)
	dodge_panel.clip_contents = true
	dodge_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.10, 0.15, 0.92), Color(0.42, 0.78, 0.96), 2, 6))
	_dodge_cd_overlay = ColorRect.new()
	_dodge_cd_overlay.color = Color(0.0, 0.0, 0.0, 0.58)
	_dodge_cd_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dodge_cd_overlay.anchor_left = 0.0
	_dodge_cd_overlay.anchor_right = 1.0
	_dodge_cd_overlay.anchor_top = 1.0
	_dodge_cd_overlay.anchor_bottom = 1.0
	_dodge_cd_overlay.visible = false
	dodge_panel.add_child(_dodge_cd_overlay)
	_dodge_lbl = Label.new()
	_dodge_lbl.text = "ROLL\nREADY"
	_dodge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dodge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dodge_lbl.add_theme_font_size_override("font_size", 10)
	_dodge_lbl.modulate = Color(0.75, 0.92, 1.0)
	dodge_panel.add_child(_dodge_lbl)
	skill_row.add_child(dodge_panel)

	_log_lbl = Label.new()
	_log_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_lbl.add_theme_font_size_override("font_size", 12)
	_log_lbl.modulate = Color(0.95, 0.93, 0.88)
	_log_lbl.text = "Welcome to Ashen-Oath."
	bc.add_child(_log_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 10)
	_hint_lbl.modulate = Color(0.68, 0.70, 0.80, 0.90)
	_hint_lbl.text = DEFAULT_CONTROLS_HINT
	bc.add_child(_hint_lbl)

	# Modal Panel (wider for Paperdoll Inventory & Settings tabs)
	_modal_panel = PanelContainer.new()
	_modal_panel.anchor_left = 0.5
	_modal_panel.anchor_right = 0.5
	_modal_panel.anchor_top = 0.5
	_modal_panel.anchor_bottom = 0.5
	_modal_panel.offset_left = -430
	_modal_panel.offset_right = 430
	_modal_panel.offset_top = -280
	_modal_panel.offset_bottom = 280
	_modal_panel.add_theme_stylebox_override("panel", ThemeFactoryScript.make_box(ThemeFactoryScript.BG_PANEL_DARK, ThemeFactoryScript.BORDER_BRONZE, 2, 10, 14, 12))
	_modal_panel.visible = false
	_hud.add_child(_modal_panel)
	_modal_panel.theme = ThemeFactoryScript.get_theme()
	var mv := VBoxContainer.new()
	_modal_panel.add_child(mv)
	var header := HBoxContainer.new()
	mv.add_child(header)
	_modal_title = Label.new()
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_title.add_theme_font_size_override("font_size", 18)
	if df:
		_modal_title.add_theme_font_override("font", df)
	_modal_title.modulate = ThemeFactoryScript.ACCENT_AMBER
	header.add_child(_modal_title)
	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.custom_minimum_size = Vector2(96, 44)
	close_btn.pressed.connect(_close_modal)
	_modal_close_btn = close_btn
	header.add_child(close_btn)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(scroll)
	_modal_body = VBoxContainer.new()
	_modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_modal_body)


# ==================== GAMEPLAY & WORLD INTERACTION EVENTS ====================

func _teleport_to_zone(zone_id: String) -> void:
	if not ZONE_META.has(zone_id): return
	_reset_touch_and_pinch()
	current_zone = zone_id
	_set_active_zone_visibility(zone_id)
	quest_mgr.mark_zone_visited(zone_id)
	_player.reset_hit_combo()
	_player.global_position = ZONE_META[zone_id]["spawn"]
	if _minimap and _minimap.has_method("load_grid"):
		_minimap.zone_center = ZONE_META[zone_id]["center"]
		_minimap.zone_half_size = ZONE_META[zone_id]["half"]
		_minimap.load_grid(quest_mgr.minimap_fog.get(zone_id, []))
		_minimap.mark_explored(_player.global_position, 2.2)
		quest_mgr.minimap_fog[zone_id] = _minimap.export_grid()
		_minimap_timer = 0.10
	if _companion and _companion.visible:
		_companion.global_position = _player.global_position + Vector3(-2.0, 0, 1.5)
	_refresh_zone_hud()
	var active_zone_boss: Node3D = null
	if zone_id == "sanctum": active_zone_boss = _active_boss
	elif zone_id == "bell_tower": active_zone_boss = _active_boss_ch2
	elif zone_id == "cove": active_zone_boss = _active_boss_ch3
	elif zone_id == "lab": active_zone_boss = _active_boss_ch4
	elif zone_id == "choir_core": active_zone_boss = _active_boss_ch5
	var is_boss_zone: bool = (active_zone_boss != null and not active_zone_boss.is_dead)
	audio_mgr.set_boss_music(is_boss_zone)
	audio_mgr.set_zone_ambience(zone_id)
	if _boss_box:
		_boss_box.visible = is_boss_zone
		if is_boss_zone:
			_boss_lbl.text = "%s  —  Phase %d" % [active_zone_boss.enemy_name, active_zone_boss.boss_phase]
			_boss_bar.max_value = active_zone_boss.max_hp
			_boss_bar.value = active_zone_boss.current_hp
	_on_combat_log("Entered %s" % ZONE_META[zone_id]["name"])


func _refresh_zone_hud() -> void:
	var meta: Dictionary = ZONE_META[current_zone]
	_zone_lbl.text = meta["name"]
	var total: int = int(meta["secrets_total"])
	var found: int = save_sys.count_secrets_in_zone(current_zone)
	_secrets_lbl.text = "Secrets: %d / %d" % [found, total] if total > 0 else String(meta.get("subtitle", ""))
	if _quest_lbl:
		_quest_lbl.text = quest_mgr.get_tracker_text(current_zone)


func _on_interacted_prop(prop: Node) -> void:
	var itype: String = String(prop.interact_type)
	if itype.begins_with("npc_"):
		_open_dialogue(itype.trim_prefix("npc_"))
		return
	if itype.begins_with("lore_"):
		var lid := itype.trim_prefix("lore_")
		if quest_mgr.unlock_lore(lid):
			audio_mgr.play("secret")
			_player.grant_xp_and_gold(25, 0)
			_save_progress()
		_open_codex_entry(lid)
		return
	if itype.begins_with("gate_"):
		var gid := itype.trim_prefix("gate_")
		for g in get_tree().get_nodes_in_group("locked_gates"):
			if g.gate_id == gid and not g.is_open:
				var can_open := false
				if g.required_key != "" and quest_mgr.has_key(g.required_key):
					can_open = true
				elif g.required_braziers > 0 and quest_mgr.brazier_lit_ids.size() >= g.required_braziers:
					can_open = true
				if can_open:
					g.open_gate(false)
					quest_mgr.mark_id_once(quest_mgr.opened_gates, gid)
					audio_mgr.play("secret")
					if gid == "cage_gate":
						quest_mgr.tomas_freed = true
						quest_mgr.complete_quest("side_rescue_tomas")
						if _companion:
							_companion.visible = true
							_companion.global_position = _player.global_position + Vector3(-2, 0, 1)
						_player.grant_xp_and_gold(140, 120)
						_on_combat_log("Ser Tomas freed! He now fights beside you!")
					else:
						_on_combat_log("Unlocked %s!" % g.display_name)
					_save_progress()
				else:
					audio_mgr.play("hit_resisted")
					_on_combat_log("Locked! Needs %s" % (g.required_key.replace("_", " ").capitalize() if g.required_key != "" else ("%d Lit Braziers" % g.required_braziers)))
		return

	match itype:
		"chest":
			if prop.has_method("trigger"):
				prop.trigger()
		"brazier":
			if prop.has_method("light_now"):
				prop.light_now(false)
		"mirror":
			if prop.has_method("trigger"):
				prop.trigger()
		"portal":
			audio_mgr.play("ethereal_slash", 0.05)
			_save_progress()
			_teleport_to_zone(prop.target_zone)
		"shrine":
			_player.full_heal()
			audio_mgr.play("potion")
			SlashVFXScript.spawn_burst(self, _player.global_position, Color(0.32, 0.95, 0.65), 14, 3.8)
			_on_combat_log("Healing Shrine restored HP, Mana & Potions!")
		"secret_sword":
			if save_sys.mark_secret_found("courtyard", "relic_sword"):
				_mark_secret_position_found("courtyard", prop.global_position)
				audio_mgr.play("secret")
				_player.multiclass.oath_shards += 1
				var relic: Dictionary = _gen_loot(_player.level + 1, "unique")
				_player.loot.add_to_bag(relic)
				_player.grant_xp_and_gold(120, 0)
				_spawn_loot_orb(prop.global_position, {"kind": "gold", "amount": 80}, Color(1.0, 0.85, 0.25), true)
				_refresh_zone_hud()
				_save_progress()
				_on_combat_log("SECRET! Pulled Gildedfang: +1 Oath Shard, +120 XP & %s!" % relic["name"])
		"secret_lever":
			if save_sys.mark_secret_found("nave", "bookcase_wall"):
				_mark_secret_position_found("nave", prop.global_position)
				audio_mgr.play("secret")
				if _sliding_wall:
					create_tween().tween_property(_sliding_wall, "position:x", _sliding_wall.position.x - 4.8, 0.85)
				_player.loot.gems.append("amethyst")
				_player.grant_xp_and_gold(110, 0)
				_refresh_zone_hud()
				_save_progress()
				_on_combat_log("SECRET! Sliding bookcase opened +Amethyst Gem & +110 XP!")
		"hungry_well":
			if _player.loot.gold < 50:
				_on_combat_log("The Hungry Well murmurs: 'Fifty shiny coins, friend...'")
				return
			_player.loot.gold -= 50
			quest_mgr.well_tosses += 1
			audio_mgr.play("coin")
			if quest_mgr.well_tosses >= 3:
				if save_sys.mark_secret_found("courtyard", "hungry_well"):
					_mark_secret_position_found("courtyard", prop.global_position)
					audio_mgr.play("secret")
					var ring: Dictionary = _gen_loot(_player.level + 1, "unique")
					_player.loot.add_to_bag(ring)
					_player.grant_xp_and_gold(120, 0)
					_on_combat_log("SECRET! The Well burps up a Relic: %s (+120 XP)!" % ring["name"])
					_refresh_zone_hud()
			else:
				_on_combat_log("Splash! (%d/3 coins tossed into the Hungry Well)" % quest_mgr.well_tosses)
			_save_progress()


func _gen_loot(level: int, rarity: String = "", is_boss: bool = false) -> Dictionary:
	var ddef := DifficultyConfigScript.get_def(String(settings_mgr.get_val("difficulty", "medium")), bool(settings_mgr.get_val("oathbound", false))) if settings_mgr else {"unique_bonus_weight": 0.0, "set_bonus_weight": 0.0}
	return _player.loot.generate_loot(level, rarity, float(ddef["unique_bonus_weight"]), float(ddef["set_bonus_weight"]), _player.origin_class, is_boss)


func _on_brazier_lit(bid: String, pos: Vector3) -> void:
	var count: int = quest_mgr.light_brazier(bid)
	audio_mgr.play("secret")
	_player.grant_xp_and_gold(60, 0)
	SlashVFXScript.spawn_burst(self, pos, Color(1.0, 0.65, 0.18), 14, 4.0)
	_on_combat_log("Seal Brazier lit! (%d / 2) +60 XP" % count)
	_save_progress()


func _on_chest_opened(cid: String, pos: Vector3, is_gold: bool) -> void:
	if not quest_mgr.mark_id_once(quest_mgr.opened_chests, cid):
		return
	var owner_z := _resolve_zone_for_pos(pos)
	var is_secret_chest := SECRET_CHEST_MAP.has(cid)
	var secret_xp := 0
	if is_secret_chest:
		var sid: String = String(SECRET_CHEST_MAP[cid])
		if save_sys.mark_secret_found(owner_z, sid):
			secret_xp = 120 if is_gold else 80
		_mark_secret_position_found(owner_z, pos)
		_refresh_zone_hud()
	if secret_xp > 0:
		_player.grant_xp_and_gold(secret_xp, 0)
	audio_mgr.play("secret" if (is_gold or is_secret_chest) else "coin")
	_spawn_loot_orb(pos, {"kind": "gold", "amount": 120 if is_gold else 55}, Color(1.0, 0.85, 0.25), true)
	var item: Dictionary = _gen_loot(_player.level + (1 if is_gold else 0), "unique" if is_gold else "magic")
	var rcol: Color = LootSystemScript.RARITY_COLORS.get(item["rarity"], Color.WHITE)
	_spawn_loot_orb(pos + Vector3(0.6, 0, 0.5), {"kind": "item", "item": item}, rcol, true)
	_on_combat_log("Opened %s Chest!%s" % [("SECRET Golden" if is_secret_chest else ("Golden" if is_gold else "Crypt")), (" (+%d XP)" % secret_xp) if secret_xp > 0 else ""])
	_save_progress()


func _on_wall_shattered(wid: String, pos: Vector3) -> void:
	if quest_mgr.mark_id_once(quest_mgr.broken_walls, wid):
		var owner_z := _resolve_zone_for_pos(pos)
		audio_mgr.play("takedown")
		if save_sys.mark_secret_found(owner_z, wid):
			_player.grant_xp_and_gold(90, 0)
		_mark_secret_position_found(owner_z, pos)
		_refresh_zone_hud()
		_on_combat_log("SECRET WALL SHATTERED! Hidden treasure revealed! (+90 XP)")
		_save_progress()


func _on_cask_exploded(pos: Vector3, radius: float, dmg: int) -> void:
	audio_mgr.play("takedown")
	_on_impact_feel(0.55, 0.04, 0.08)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_dead and e.is_visible_in_tree() and pos.distance_to(e.global_position) <= radius:
			e.apply_damage(dmg, 42.0, pos, false)
	for other in get_tree().get_nodes_in_group("explosive_casks"):
		if is_instance_valid(other) and other.is_visible_in_tree() and not other.is_broken and pos.distance_to(other.global_position) <= radius:
			other.smash()


func _on_breakable_smashed(pos: Vector3, is_urn: bool) -> void:
	audio_mgr.play("crate")
	_spawn_loot_orb(pos, {"kind": "gold", "amount": randi_range(6, 18)}, Color(1.0, 0.84, 0.22), false)
	if is_urn and randf() < 0.45:
		_spawn_loot_orb(pos + Vector3(0.4, 0, 0.3), {"kind": "heal", "amount": 22}, Color(0.32, 0.96, 0.52), false)


func _spawn_loot_orb(pos: Vector3, payload: Dictionary, col: Color, pillar: bool) -> void:
	var orb := Node3D.new()
	orb.set_script(LootDropScript)
	orb.position = pos
	orb.setup(payload, _player, col, pillar)
	orb.collected.connect(_on_loot_collected)
	get_zone_root(current_zone).add_child(orb)


func _on_loot_collected(payload: Dictionary) -> void:
	var kind: String = String(payload.get("kind", ""))
	if kind == "gold":
		var amt: int = int(payload.get("amount", 10))
		_player.loot.gold += amt
		audio_mgr.play("coin")
		_spawn_floating_text(_player.global_position + Vector3(0, 1.8, 0), "+%dg" % amt, Color(1.0, 0.85, 0.25), false)
	elif kind == "heal":
		var amt: int = int(payload.get("amount", 20))
		_player.current_hp = mini(_player.max_hp, _player.current_hp + amt)
		audio_mgr.play("potion")
		_spawn_floating_text(_player.global_position + Vector3(0, 1.8, 0), "+%d HP" % amt, Color(0.35, 0.96, 0.52), false)
	elif kind == "item":
		var item: Dictionary = payload["item"]
		if _player.loot.add_to_bag(item):
			audio_mgr.play_loot_chime(String(item.get("rarity", "common")))
			_on_combat_log("Looted [%s] %s!" % [String(item["rarity"]).to_upper(), item["name"]])
			_maybe_show_quick_equip_toast(item)


func _is_item_upgrade(item: Dictionary) -> bool:
	var d: Dictionary = _player.loot.get_stat_delta_vs_equipped(item)
	if String(item.get("slot", "")) == "weapon":
		return float(d.get("base_damage", 0.0)) > 0.5 or (float(d.get("might", 0.0)) + float(d.get("focus_bonus", 0.0)) + float(d.get("agility_bonus", 0.0))) > 1.5
	var score := float(d.get("might", 0.0)) + float(d.get("focus_bonus", 0.0)) + float(d.get("agility_bonus", 0.0)) + float(d.get("vitality_bonus", 0.0)) + float(d.get("hp", 0.0)) * 0.18
	return score > 0.5


func _maybe_show_quick_equip_toast(item: Dictionary) -> void:
	if not _toast_panel or not _is_item_upgrade(item):
		return
	_toast_item = item
	var rcol: Color = LootSystemScript.RARITY_COLORS.get(String(item.get("rarity", "common")), Color.WHITE)
	var d: Dictionary = _player.loot.get_stat_delta_vs_equipped(item)
	var summary := "DMG %+.0f" % float(d.get("base_damage", 0.0)) if String(item.get("slot", "")) == "weapon" else "M %+.0f  HP %+.0f" % [float(d.get("might", 0.0)), float(d.get("hp", 0.0))]
	_toast_lbl.text = "▲ UPGRADE: %s\n(%s • %s)" % [String(item.get("name", "")), String(item.get("slot", "")).capitalize(), summary]
	_toast_lbl.modulate = rcol
	_toast_panel.visible = true
	_toast_timer = 4.2


func _on_quick_equip_pressed() -> void:
	if _toast_item.is_empty():
		return
	var uid: int = int(_toast_item.get("uid", -1))
	if String(_toast_item.get("slot", "")) == "weapon":
		var target_slot: int = _player.get_equipped_weapon_slot() if _player.has_method("get_equipped_weapon_slot") else _player.active_weapon_idx
		_equip_weapon_from_bag_by_uid(uid, target_slot)
	else:
		_player.loot.equip_armor_from_bag(uid)
		_player.recompute_stats(false)
	audio_mgr.play("coin")
	_save_progress()
	_toast_item.clear()
	_toast_timer = 0.0
	if _toast_panel:
		_toast_panel.visible = false
	if _modal_open == "inventory":
		_rebuild_modal()


func _equip_weapon_from_bag_by_uid(uid: int, slot_idx: int) -> bool:
	var bag_idx := -1
	for i in range(_player.loot.inventory.size()):
		if int(_player.loot.inventory[i].get("uid", -1)) == uid:
			bag_idx = i
			break
	if bag_idx < 0:
		return false
	var chosen: Dictionary = _player.loot.inventory[bag_idx].duplicate(true)
	var replaced: Dictionary = {}
	if _player.loot.has_method("equip_weapon_from_bag"):
		replaced = _player.loot.equip_weapon_from_bag(bag_idx, slot_idx)
		if _player.loot.equipped_weapons.size() > slot_idx and not _player.loot.equipped_weapons[slot_idx].is_empty():
			chosen = _player.loot.equipped_weapons[slot_idx].duplicate(true)
	else:
		replaced = _player.weapons[slot_idx].duplicate(true)
		_player.loot.inventory.remove_at(bag_idx)
		_player.loot.inventory.append(replaced)
	if _player.has_method("set_weapon_data"):
		_player.set_weapon_data(slot_idx, chosen)
	else:
		_player.weapons[slot_idx] = chosen
		if _player.active_weapon_idx == slot_idx and _player.hero_rig:
			_player.hero_rig.set_weapon_visual(chosen.get("damage_type", "physical"))
		_player._emit_hud()
	_player.recompute_stats(false)
	_on_combat_log("Equipped %s into Weapon Slot %s!" % [String(chosen.get("name", "Weapon")), "A" if slot_idx == 0 else "B"])
	return true


func _on_enemy_hp_changed(enemy_node: Node3D, cur_hp: int, m_hp: int) -> void:
	save_sys.record_enemy_hp(enemy_node.enemy_uid, cur_hp)
	if enemy_node.is_boss and _boss_bar:
		_boss_bar.max_value = m_hp
		_boss_bar.value = cur_hp
		_boss_lbl.text = "%s  —  Phase %d" % [enemy_node.enemy_name, enemy_node.boss_phase]


func _on_boss_summon(pos: Vector3, rig_k: String, owner_zone: String = "") -> void:
	var z := owner_zone if owner_zone != "" else current_zone
	var boss_node: Node3D = null
	if z == "sanctum": boss_node = _active_boss
	elif z == "bell_tower": boss_node = _active_boss_ch2
	elif z == "cove": boss_node = _active_boss_ch3
	elif z == "lab": boss_node = _active_boss_ch4
	elif z == "choir_core": boss_node = _active_boss_ch5
	var sstats: Dictionary = EnemyAIScript.get_summon_stats(boss_node)
	var w := CharacterBody3D.new()
	w.set_script(EnemyAIScript)
	w.enemy_uid = EnemyAIScript.next_summon_uid()
	w.enemy_name = String(sstats.get("name", "Warden's Shade"))
	w.rig_kind = rig_k
	w.zone_id = z
	w.max_hp = int(sstats.get("max_hp", 95))
	w.max_stagger = float(sstats.get("max_stagger", 40.0))
	w.is_spectral = true
	w.is_summon = true
	w.attack_damage = int(sstats.get("attack_damage", 14))
	w.xp_reward = int(sstats.get("xp_reward", 30))
	w.gold_reward = int(sstats.get("gold_reward", 15))
	w.position = pos
	w.add_to_group("enemies")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 1.1
	col.shape = cap
	w.add_child(col)
	get_zone_root(z).add_child(w)
	_wire_enemy(w)
	if _is_touch_active():
		_on_combat_log("The boss summons %s! Swap to Ethereal!" % w.enemy_name)
	else:
		_on_combat_log("The boss summons %s! Press [Tab] for Ethereal!" % w.enemy_name)


func _on_enemy_died(enemy_node: Node3D, was_takedown: bool) -> void:
	save_sys.record_enemy_hp(enemy_node.enemy_uid, 0)
	_player.potion_charges = minf(float(_player.max_potions), _player.potion_charges + (0.25 if was_takedown else 0.10))
	_player.grant_xp_and_gold(enemy_node.xp_reward, 0)
	_spawn_loot_orb(enemy_node.global_position, {"kind": "gold", "amount": enemy_node.gold_reward}, Color(1.0, 0.85, 0.24), false)

	if enemy_node.drops_key == "chapel_key":
		quest_mgr.add_key("chapel_key")
		quest_mgr.add_key("cage_key")
		audio_mgr.play("secret")
		_on_combat_log("KEY DROPPED: Iron Chapel Key & Ser Tomas's Cage Key!")
	elif enemy_node.drops_key == "abbey_key":
		quest_mgr.add_key("abbey_key")
		audio_mgr.play("secret")
		_on_combat_log("KEY DROPPED: Blighted Abbey Gate Key!")

	if enemy_node.is_boss or enemy_node.is_miniboss or randf() < 0.50:
		var rarity := "unique" if enemy_node.is_boss else ("set" if (enemy_node.is_miniboss and randf() < 0.35) else "")
		var ddef := DifficultyConfigScript.get_def(String(settings_mgr.get_val("difficulty", "medium")), bool(settings_mgr.get_val("oathbound", false)))
		var item: Dictionary = _player.loot.generate_loot(_player.level + int(quest_mgr.ng_plus_level), rarity, float(ddef["unique_bonus_weight"]), float(ddef["set_bonus_weight"]), _player.origin_class, enemy_node.is_boss)
		var rcol: Color = LootSystemScript.get_rarity_color(String(item["rarity"]))
		_spawn_loot_orb(enemy_node.global_position + Vector3(0.5, 0, -0.4), {"kind": "item", "item": item}, rcol, true)

	if enemy_node.is_boss:
		_boss_box.visible = false
		var unlocked_zones: Array[String] = quest_mgr.unlock_next_zones_for_boss(enemy_node.zone_id)
		var milestone_xp := 0
		if enemy_node.zone_id == "choir_core":
			if not quest_mgr.boss_ch5_slain: milestone_xp = 1000
			quest_mgr.boss_ch5_slain = true
			quest_mgr.sunbell_shards = 5
			_open_ending_modal()
		elif enemy_node.zone_id == "lab":
			if not quest_mgr.boss_ch4_slain: milestone_xp = 750
			quest_mgr.boss_ch4_slain = true
			quest_mgr.sunbell_shards = maxi(4, quest_mgr.sunbell_shards)
			quest_mgr.unlock_lore("lore_10_twist")
			_open_codex_entry("lore_10_twist")
		elif enemy_node.zone_id == "cove":
			if not quest_mgr.boss_ch3_slain: milestone_xp = 550
			quest_mgr.boss_ch3_slain = true
			quest_mgr.sunbell_shards = maxi(3, quest_mgr.sunbell_shards)
			quest_mgr.unlock_lore("lore_09_cove")
			_open_codex_entry("lore_09_cove")
		elif enemy_node.zone_id == "bell_tower":
			if not quest_mgr.boss_ch2_slain: milestone_xp = 400
			quest_mgr.boss_ch2_slain = true
			quest_mgr.sunbell_shards = maxi(2, quest_mgr.sunbell_shards)
			quest_mgr.unlock_lore("lore_08_ch2_victory")
			_open_codex_entry("lore_08_ch2_victory")
		else:
			if not quest_mgr.boss_ch1_slain: milestone_xp = 250
			quest_mgr.boss_ch1_slain = true
			quest_mgr.sunbell_shards = maxi(1, quest_mgr.sunbell_shards)
			quest_mgr.complete_quest("main_ch1_clapper")
			quest_mgr.unlock_lore("lore_06_ch1_victory")
			_open_codex_entry("lore_06_ch1_victory")
		if milestone_xp > 0:
			_player.grant_xp_and_gold(milestone_xp, 0)
		if not unlocked_zones.is_empty():
			var names: Array[String] = []
			for uz in unlocked_zones:
				names.append(String(ZONE_META.get(uz, {"name": uz})["name"]))
			if _is_touch_active():
				_on_combat_log("NEW CHAPTER UNLOCKED: %s (World Map)! (+%d XP)" % [", ".join(names), milestone_xp])
			else:
				_on_combat_log("NEW CHAPTER UNLOCKED: %s (World Map [M])! (+%d XP)" % [", ".join(names), milestone_xp])
		if _player.hero_rig: _player.hero_rig.play_action("cheer", 2.0)
		audio_mgr.set_boss_music(false)
		audio_mgr.play("levelup")
	_save_progress()


func _on_boss_phase_changed(boss_name: String, phase: int) -> void:
	audio_mgr.play("takedown")
	_on_impact_feel(0.65, 0.06, 0.12)
	_on_combat_log("%s enters PHASE %d!" % [boss_name, phase])
	if _boss_lbl:
		_boss_lbl.text = "%s  —  Phase %d" % [boss_name, phase]


func _on_player_died() -> void:
	var killer := String(_player.last_attacker_name) if _player else "The Dark"
	quest_mgr.record_death(killer)
	var diff_id := String(settings_mgr.get_val("difficulty", "medium")) if settings_mgr else "medium"
	var oath := bool(settings_mgr.get_val("oathbound", false)) if settings_mgr else false
	var death_msg := "Returned to Ashen Village — enemies KEEP the scars you carved!"
	if oath:
		save_sys.reset_all_enemies()
		for e in get_tree().get_nodes_in_group("enemies"):
			e.respawn_full()
		_apply_ng_plus_scaling(true)
		death_msg = "Oathbound Reset — ALL foes rise anew!"
	elif diff_id == "hard":
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_boss and not e.is_dead:
				var next_hp := DifficultyConfigScript.get_boss_hp_after_death(e.max_hp, e.current_hp, diff_id, false)
				e.apply_persisted_hp(next_hp)
				save_sys.record_enemy_hp(e.enemy_uid, next_hp)
		death_msg = "Returned to Ashen Village (Hard: bosses recovered 10% HP)."
	_save_progress()
	_player.full_heal()
	_teleport_to_zone("sanctuary")
	_on_combat_log(death_msg)


func _on_hud_updated(state: Dictionary) -> void:
	_hp_bar.max_value = state["max_hp"]
	_hp_bar.value = state["hp"]
	_hp_lbl.text = "HP  %d / %d" % [state["hp"], state["max_hp"]]
	_mana_bar.max_value = state["max_mana"]
	_mana_bar.value = state["mana"]
	_xp_bar.max_value = state["xp_needed"]
	_xp_bar.value = state["xp"]
	var diff_tag := String(settings_mgr.get_val("difficulty", "medium")).capitalize() if settings_mgr else "Medium"
	var ob_tag := " • OATH" if (settings_mgr and bool(settings_mgr.get_val("oathbound", false))) else ""
	_xp_lbl.text = "Lv.%d %s  •  %s%s  •  SP %d" % [state["level"], _player.origin_class.capitalize(), diff_tag, ob_tag, _player.multiclass.skill_points]
	var touch_on := _is_touch_active()
	_weapon_lbl.text = ("%s [%s]" if touch_on else "[Tab] %s [%s]") % [state["weapon_name"], state["weapon_type"].to_upper()]
	_gold_lbl.text = "Gold: %d  Keys: %d  Shards: %d" % [state["gold"], quest_mgr.keys.size(), _player.multiclass.oath_shards]
	_potion_lbl.text = ("Potions: %.2f / %d" if touch_on else "[Q] Potions: %.2f / %d") % [state["potions"], state["max_potions"]]
	var raw_ptxt := String(state["prompt"])
	var ptxt := raw_ptxt.replace("[E] ", "") if touch_on else raw_ptxt
	_prompt_lbl.text = ptxt
	if _prompt_icon:
		_prompt_icon.visible = (ptxt != "")
	if _touch_root and _touch_root.has_method("set_context_active"):
		_touch_root.set_context_active(raw_ptxt != "", raw_ptxt.contains("TAKEDOWN"))
	if _touch_root and _touch_root.has_method("update_action_badges"):
		var pot_count := int(floorf(float(state.get("potions", 0.0))))
		var is_eth := String(state.get("weapon_type", "")).to_lower() == "ethereal"
		_touch_root.update_action_badges(pot_count, is_eth)
	var bar: Array = state["active_bar"]
	var cds: Dictionary = state["cooldowns"]
	var cur_mana: int = int(state["mana"])
	var touch_slots: Array = []
	for i in range(4):
		var sid: String = bar[i] if i < bar.size() else ""
		var btn = _skill_buttons[i]
		if sid == "":
			if btn.has_method("update_slot"):
				btn.update_slot(str(i + 1), "—", 0.0, 1.0, false, ThemeFactoryScript.BORDER_BRONZE)
			touch_slots.append({"name": "—", "cd_ratio": 0.0, "mana_ok": false, "empty": true})
		else:
			var def: Dictionary = _player.multiclass.get_skill_def(sid)
			var rem: float = float(cds.get(sid, 0.0))
			var max_cd: float = float(def.get("cooldown", 4.0))
			var cost: int = int(def.get("mana_cost", 10))
			var col: Color = def.get("color", ThemeFactoryScript.ACCENT_AMBER)
			var sname := String(def.get("name", sid))
			var mana_ok := cur_mana >= cost
			if btn.has_method("update_slot"):
				btn.update_slot(str(i + 1), sname, rem, max_cd, mana_ok, col)
			var cd_ratio := clampf(rem / maxf(0.01, max_cd), 0.0, 1.0) if rem > 0.0 else 0.0
			touch_slots.append({"name": sname, "cd_ratio": cd_ratio, "mana_ok": mana_ok, "empty": false})
	if _touch_root and _touch_root.has_method("update_skill_slots"):
		_touch_root.update_skill_slots(touch_slots)


func _on_combo_changed(count: int) -> void:
	if audio_mgr:
		audio_mgr.set_combo_count(count)
	if _combo_lbl == null: return
	if count < 2 or _modal_open != "":
		_combo_lbl.visible = false
		return
	_combo_lbl.visible = true
	var tag := "CRIT +10%!" if count >= 8 else ("CHAIN" if count < 5 else "FURY!")
	_combo_lbl.text = "%dx %s" % [count, tag]
	_combo_lbl.modulate = Color(1.0, 0.35, 0.25) if count >= 8 else Color(1.0, 0.85, 0.25)


func _on_mirror_aligned(mid: String, is_aligned: bool) -> void:
	if is_aligned and quest_mgr.mark_id_once(quest_mgr.aligned_mirrors, mid):
		quest_mgr.mirrors_aligned = quest_mgr.aligned_mirrors.size()
		# Track puzzle completion without inflating lab's 2/2 secret chest counter.
		save_sys.mark_secret_found("lab_puzzle", mid)
		audio_mgr.play("secret")
		_on_combat_log("Looking Glass aligned! (%d / 2)" % quest_mgr.mirrors_aligned)
		if quest_mgr.mirrors_aligned >= 2:
			_player.multiclass.oath_shards += 1
			var relic: Dictionary = _gen_loot(_player.level + 2, "unique")
			_player.loot.add_to_bag(relic)
			_on_combat_log("ALL MIRRORS ALIGNED! Granted Mythic Odyssey item: %s!" % relic["name"])
		_save_progress()


func _pause_for_modal(which: String) -> void:
	_modal_open = which
	Engine.time_scale = 1.0
	_hitstop_timer = 0.0
	_reset_touch_and_pinch()
	_player.input_blocked = true
	get_tree().paused = true
	if _combo_lbl:
		_combo_lbl.visible = false
	if _bc_box:
		_bc_box.visible = false
	if _in_title and _title_overlay:
		_title_overlay.visible = false
	_clamp_modal_panel()
	if _modal_close_btn:
		_modal_close_btn.text = "Close" if _is_touch_active() else "Close [Esc]"
	if _modal_panel:
		if _modal_panel.get_parent() == _hud:
			_hud.move_child(_modal_panel, -1)
		_modal_panel.visible = true
	_rebuild_modal()


func _open_ending_modal() -> void:
	_dialogue_data = {
		"name": "THE SUNBELL IS WHOLE",
		"mood": "Act III Finale — Choose Your Ending",
		"text": "The Hollow Sovereign kneels in violet embers. Five bronze shards float before you. Do you bind the Choir in mercy and greet dawn — or shatter the Bell and claim its Psychic fury?",
		"options": [
			{"label": "Reforge the Bell (Mercy Ending • NG+ Dawn Ascent)", "action": "end_reforge"},
			{"label": "Shatter the Shard (Ruin Ending • Void-Touched)", "action": "end_shatter"},
		],
	}
	audio_mgr.play_voice_blip("sovereign")
	_pause_for_modal("dialogue")


func _on_summon_thrall(pos: Vector3) -> void:
	var th := CharacterBody3D.new()
	th.set_script(ThrallAIScript)
	th.position = pos
	get_zone_root(current_zone).add_child(th)
	th.setup(_player)
	audio_mgr.play("secret")
	_on_combat_log("Raised Skeletal Thrall ally for 14s!")


func _on_combat_log(msg: String) -> void:
	if _log_lbl: _log_lbl.text = msg


func _spawn_floating_text(world_pos: Vector3, text_val: String, color_val: Color, is_big: bool) -> void:
	if settings_mgr and not bool(settings_mgr.get_val("damage_numbers", true)):
		return
	var ft := Label3D.new()
	ft.set_script(FloatingTextScript)
	ft.setup(text_val, color_val, is_big)
	if settings_mgr:
		var s := float(settings_mgr.get_val("damage_number_scale", 1.0))
		ft.pixel_size *= s
	add_child(ft)
	ft.global_position = world_pos


func _open_dialogue(npc_id: String) -> void:
	var ctx := {
		"deaths": quest_mgr.death_count,
		"last_killer": quest_mgr.last_killer,
		"boss_slain": quest_mgr.boss_ch1_slain,
		"tomas_freed": quest_mgr.tomas_freed,
		"ch1_secrets": save_sys.count_secrets_in_zone("courtyard") + save_sys.count_secrets_in_zone("nave"),
	}
	_dialogue_data = StoryDataScript.get_npc_dialogue(npc_id, ctx)
	audio_mgr.play_voice_blip(npc_id)
	_pause_for_modal("dialogue")


func _open_codex_entry(lore_id: String) -> void:
	var entry: Dictionary = StoryDataScript.LORE_ENTRIES.get(lore_id, {"title": "Note", "body": "..."})
	_dialogue_data = {"name": entry["title"], "mood": "Codex Lore", "text": entry["body"], "options": [{"label": "Close", "action": "close"}]}
	_pause_for_modal("dialogue")


func _toggle_modal(which: String) -> void:
	if _modal_open == which:
		_close_modal()
		return
	_pause_for_modal(which)


func _close_modal() -> void:
	_modal_open = ""
	Engine.time_scale = 1.0
	_hitstop_timer = 0.0
	get_tree().paused = false
	_player.input_blocked = false
	if _modal_panel: _modal_panel.visible = false
	if _bc_box: _bc_box.visible = true
	if _in_title and _title_overlay:
		_title_overlay.visible = true
	_on_combo_changed(_player._hit_combo_count)


func _rebuild_modal() -> void:
	for c in _modal_body.get_children(): c.queue_free()
	match _modal_open:
		"dialogue":
			_modal_title.text = "%s  —  %s" % [_dialogue_data.get("name", ""), _dialogue_data.get("mood", "")]
			var body := Label.new()
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body.text = "\n\"%s\"\n" % String(_dialogue_data.get("text", ""))
			_modal_body.add_child(body)
			for opt in _dialogue_data.get("options", []):
				var b := Button.new()
				var opt_lbl := String(opt["label"])
				b.text = _strip_desktop_keycaps(opt_lbl) if _is_touch_active() else opt_lbl
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				b.custom_minimum_size.y = 46
				var act: String = String(opt.get("action", "close"))
				var reply_txt: String = String(opt.get("reply", ""))
				b.pressed.connect(func() -> void:
					if act == "close": _close_modal()
					elif act == "open_inventory": _toggle_modal("inventory")
					elif act == "open_skills": _toggle_modal("skills")
					elif act == "open_map": _toggle_modal("map")
					elif act == "open_codex": _toggle_modal("codex")
					elif act == "toggle_companion":
						quest_mgr.companion_enabled = not quest_mgr.companion_enabled
						if _companion: _companion.visible = quest_mgr.tomas_freed and quest_mgr.companion_enabled
						_close_modal()
					elif act == "end_reforge":
						quest_mgr.ending_choice = "reforge"
						quest_mgr.unlock_lore("lore_12_ending_reforge")
						quest_mgr.ng_plus_level += 1
						save_sys.reset_all_enemies()
						for e in get_tree().get_nodes_in_group("enemies"):
							e.respawn_full()
						_apply_ng_plus_scaling(true)
						_save_progress()
						_open_codex_entry("lore_12_ending_reforge")
					elif act == "end_shatter":
						quest_mgr.ending_choice = "shatter"
						quest_mgr.unlock_lore("lore_13_ending_shatter")
						quest_mgr.shatter_bonus_dmg += 15.0
						_player.shatter_bonus_dmg = quest_mgr.shatter_bonus_dmg
						_save_progress()
						_open_codex_entry("lore_13_ending_shatter")
					elif act == "reply":
						_dialogue_data["text"] = reply_txt
						_rebuild_modal()
				)
				_modal_body.add_child(b)
		"codex":
			_modal_title.text = "Story Codex & Lore  (%d / %d)" % [quest_mgr.codex_unlocked.size(), StoryDataScript.LORE_ENTRIES.size()]
			for lid in StoryDataScript.LORE_ENTRIES.keys():
				var entry: Dictionary = StoryDataScript.LORE_ENTRIES[lid]
				if quest_mgr.codex_unlocked.has(lid):
					var lbl := Label.new()
					lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					lbl.text = "\n[%s]\n%s" % [entry["title"], entry["body"]]
					_modal_body.add_child(lbl)
				else:
					var locked := Label.new()
					locked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					locked.text = "\n[Undiscovered Note]  —  %s" % String(entry.get("hint", "Explore Ashen-Oath"))
					locked.modulate = Color(0.58, 0.60, 0.68)
					_modal_body.add_child(locked)
		"skills":
			_modal_title.text = "Multi-Class Skill Trees  (SP: %d | Oath Shards: %d)" % [_player.multiclass.skill_points, _player.multiclass.oath_shards]
			var rbtn := Button.new()
			rbtn.text = "Free Respec All Points"
			rbtn.custom_minimum_size.y = 44
			rbtn.pressed.connect(func() -> void:
				_player.multiclass.respec()
				_player.recompute_stats(false)
				_save_progress()
				_rebuild_modal()
			)
			_modal_body.add_child(rbtn)
			for tree_id in MultiClassScript.TREES.keys():
				var t: Dictionary = MultiClassScript.TREES[tree_id]
				var unlocked: bool = _player.multiclass.is_tree_unlocked(tree_id)
				var hdr := Label.new()
				hdr.text = "\n=== %s (%s) %s ===" % [t["name"], t["role"], "" if unlocked else "[LOCKED]"]
				_modal_body.add_child(hdr)
				if not unlocked:
					var ubtn := Button.new()
					ubtn.text = "Unlock %s (1 Oath Shard)" % t["name"]
					ubtn.custom_minimum_size.y = 44
					ubtn.disabled = _player.multiclass.oath_shards < 1
					ubtn.pressed.connect(func() -> void:
						_player.multiclass.unlock_tree(tree_id)
						audio_mgr.play("levelup")
						_save_progress()
						_rebuild_modal()
					)
					_modal_body.add_child(ubtn)
				for skill in t["skills"]:
					var sid: String = skill["id"]
					var rank: int = int(_player.multiclass.invested_ranks.get(sid, 0))
					var max_rank: int = int(skill.get("max_rank", 5))
					var sbox := VBoxContainer.new()
					sbox.add_theme_constant_override("separation", 4)
					var btn := Button.new()
					btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					btn.custom_minimum_size.y = 46
					btn.text = "%s (Rank %d/%d)%s — %s" % [skill["name"], rank, max_rank, " [MAX]" if rank >= max_rank else "", skill["desc"]]
					btn.disabled = (not unlocked) or (rank >= max_rank) or (_player.multiclass.skill_points < 1)
					btn.pressed.connect(func() -> void:
						_player.multiclass.invest_skill(sid)
						_player.recompute_stats(false)
						audio_mgr.play("coin")
						_save_progress()
						_rebuild_modal()
					)
					sbox.add_child(btn)
					if skill["type"] == "active" and rank > 0:
						var eq_row := HBoxContainer.new()
						eq_row.add_theme_constant_override("separation", 6)
						var eq_lbl := Label.new()
						eq_lbl.text = "Equip Slot:"
						eq_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
						eq_row.add_child(eq_lbl)
						for slot_i in range(4):
							var sbtn := Button.new()
							sbtn.text = str(slot_i + 1) if _is_touch_active() else "[%d]" % (slot_i + 1)
							sbtn.custom_minimum_size = Vector2(56, 42)
							var eq_here: bool = (_player.multiclass.active_bar[slot_i] == sid)
							sbtn.disabled = eq_here
							var chosen_slot := slot_i
							sbtn.pressed.connect(func() -> void:
								_player.multiclass.equip_active(chosen_slot, sid)
								_player._emit_hud()
								_save_progress()
								_rebuild_modal()
							)
							eq_row.add_child(sbtn)
						sbox.add_child(eq_row)
					_modal_body.add_child(sbox)
		"inventory":
			_modal_title.text = "Forge, Gear & Gems  (Gold: %d | Bag: %d/%d)" % [_player.loot.gold, _player.loot.inventory.size(), _player.loot.max_bag_slots]
			var inv := VBoxContainer.new()
			inv.set_script(InventoryModalScript)
			inv.build(_player)
			inv.state_changed.connect(func() -> void:
				_modal_title.text = "Forge, Gear & Gems  (Gold: %d | Bag: %d/%d)" % [_player.loot.gold, _player.loot.inventory.size(), _player.loot.max_bag_slots]
				audio_mgr.play("coin")
				_save_progress()
			)
			_modal_body.add_child(inv)
		"settings":
			_modal_title.text = "Pause & Settings"
			var sm := VBoxContainer.new()
			sm.set_script(SettingsModalScript)
			sm.build(settings_mgr, _in_title)
			sm.settings_changed.connect(func() -> void: _apply_settings_live())
			sm.resume_requested.connect(_close_modal)
			sm.save_requested.connect(func() -> void:
				_save_progress()
				_on_combat_log("Game saved.")
			)
			sm.quit_to_title_requested.connect(func() -> void:
				_close_modal()
				_reset_touch_and_pinch()
				_in_title = true
				_player.input_blocked = true
				_cam.orbit_title = true
				_hud_root.visible = false
				_title_overlay.visible = true
				_set_training_dummy_labels_visible(false)
				_apply_safe_area()
			)
			_modal_body.add_child(sm)
		"map":
			_modal_title.text = "World Map  •  Sunbell Shards: %d / 5  (3 Acts • 5 Chapters)" % quest_mgr.sunbell_shards
			var wmap := Control.new()
			wmap.set_script(WorldMapModalScript)
			var sc_dict: Dictionary = {}
			for zid in ZONE_META.keys():
				sc_dict[zid] = save_sys.count_secrets_in_zone(zid)
			var defeated_bosses: Array[String] = []
			if quest_mgr.boss_ch1_slain: defeated_bosses.append("sanctum")
			if quest_mgr.boss_ch2_slain: defeated_bosses.append("bell_tower")
			if quest_mgr.boss_ch3_slain: defeated_bosses.append("cove")
			if quest_mgr.boss_ch4_slain: defeated_bosses.append("lab")
			if quest_mgr.boss_ch5_slain: defeated_bosses.append("choir_core")
			wmap.build(current_zone, sc_dict, ZONE_META, quest_mgr.visited_zones, defeated_bosses)
			wmap.zone_selected.connect(func(zid: String) -> void:
				_close_modal()
				_teleport_to_zone(zid)
			)
			wmap.reset_requested.connect(func() -> void:
				save_sys.reset_all_enemies()
				for e in get_tree().get_nodes_in_group("enemies"): e.respawn_full()
				_apply_ng_plus_scaling(true)
				_save_progress()
				_close_modal()
			)
			wmap.retire_requested.connect(func() -> void:
				if not quest_mgr.can_retire(_player.level):
					_on_combat_log("Reach Lv.8 or slay The Crypt Warden (Ch.1) to retire a Legacy Hero.")
					_close_modal()
					return
				var hname := "Oathbound #%d" % (quest_mgr.retired_heroes.size() + 1)
				var hweapon: Dictionary = _player.loot.make_heirloom_weapon(hname, _player.origin_class, _player.level)
				quest_mgr.heirloom_weapons.append(hweapon.duplicate(true))
				_player.loot.add_to_bag(hweapon)
				quest_mgr.retire_hero(hname, _player.origin_class, _player.level)
				_player.heirloom_bonus_dmg = quest_mgr.heirloom_bonus_dmg
				save_sys.reset_all_enemies()
				for e in get_tree().get_nodes_in_group("enemies"): e.respawn_full()
				_apply_ng_plus_scaling(true)
				_rebuild_memorial_graves()
				_save_progress()
				_close_modal()
				_teleport_to_zone("sanctuary")
				_on_combat_log("%s laid in the Village Memorial! Claimed Unique %s (NG+%d)!" % [hname, hweapon["name"], quest_mgr.ng_plus_level])
			)
			_modal_body.add_child(wmap)


func _save_progress() -> void:
	var payload: Dictionary = _player.to_save_dict()
	payload["quests"] = quest_mgr.to_dict()
	payload["settings"] = _settings.duplicate(true)
	save_sys.save_state(payload)


func _run_capture_sequence() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.agent/shots"))
	await get_tree().create_timer(1.0).timeout
	_save_shot("res://.agent/shots/p4_01_village.png")
	_start_game(true)
	await get_tree().create_timer(0.6).timeout
	_open_dialogue("bram")
	await get_tree().create_timer(0.5).timeout
	_save_shot("res://.agent/shots/p4_02_dialogue.png")
	_close_modal()
	_teleport_to_zone("courtyard")
	_player.global_position = Vector3(140, 1.0, 4.0)
	await get_tree().create_timer(0.8).timeout
	_save_shot("res://.agent/shots/p4_03_graveyard_big.png")
	_teleport_to_zone("nave")
	_player.global_position = Vector3(280, 1.0, 2.0)
	await get_tree().create_timer(0.8).timeout
	_save_shot("res://.agent/shots/p4_04_crypt_big.png")
	_teleport_to_zone("cove")
	_player.global_position = Vector3(0, 1.0, -276.0)
	await get_tree().create_timer(0.8).timeout
	_save_shot("res://.agent/shots/p7_cove.png")
	_teleport_to_zone("lab")
	_player.global_position = Vector3(140, 1.0, -278.0)
	await get_tree().create_timer(0.8).timeout
	_save_shot("res://.agent/shots/p7_lab_mirrors.png")
	_teleport_to_zone("wastes")
	_player.global_position = Vector3(0, 1.0, -412.0)
	await get_tree().create_timer(0.8).timeout
	_save_shot("res://.agent/shots/p8_wastes.png")
	_teleport_to_zone("choir_core")
	_player.global_position = Vector3(140, 1.0, -414.0)
	await get_tree().create_timer(0.8).timeout
	_save_shot("res://.agent/shots/p8_sovereign.png")
	_toggle_modal("map")
	await get_tree().create_timer(0.5).timeout
	_save_shot("res://.agent/shots/p8_full_map.png")
	get_tree().quit(0)


func _save_shot(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(ProjectSettings.globalize_path(path))
		print("Saved screenshot: %s" % path)
