class_name InventoryModal
extends VBoxContainer

## Rich ARPG Inventory, Forge & Gem Panel:
## - Left: 10-slot Paperdoll (Weapon A & B, Offhand, Helm, Chest, Gloves, Boots, Amulet, Ring 1 & 2) + active Set bonuses
## - Right: 40-slot Icon Bag Grid strictly colored Blue (Magic) / Yellow-Gold (Unique) / Green (Set)
## - Side-by-side comparison tooltip (DMG/type/Might/HP/sockets/affix/set deltas)
## - Lock/Unlock items, Gem Picker dropdown, Free "Extract All", Bulk Salvage (unlocked Blue), +1..+5 upgrades.

signal state_changed()

const LootSystemScript := preload("res://scripts/loot/loot_system.gd")
const ThemeFactoryScript := preload("res://scripts/ui/theme_factory.gd")

var _player
var _selected_bag_uid: int = -1
var _selected_eq_slot: String = ""
var _selected_gem: String = ""
var _left_scroll_y: int = 0
var _bag_scroll_y: int = 0
var _left_scroll: ScrollContainer = null
var _bag_scroll: ScrollContainer = null


func build(player_ref) -> void:
	_player = player_ref
	_left_scroll_y = 0
	_bag_scroll_y = 0
	_rebuild()


func _rebuild() -> void:
	if _left_scroll != null and is_instance_valid(_left_scroll):
		_left_scroll_y = _left_scroll.scroll_vertical
	if _bag_scroll != null and is_instance_valid(_bag_scroll):
		_bag_scroll_y = _bag_scroll.scroll_vertical
	_left_scroll = null
	_bag_scroll = null

	for c in get_children():
		c.queue_free()
	if _player == null or _player.loot == null:
		return
	var loot = _player.loot

	add_theme_constant_override("separation", 6)

	if _selected_gem == "" and not loot.gems.is_empty():
		_selected_gem = String(loot.gems[0])
	elif not loot.gems.has(_selected_gem):
		_selected_gem = String(loot.gems[0]) if not loot.gems.is_empty() else ""

	# Top action bar: Loose Gems + Gem Picker + Extract All + Bulk Salvage
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var gem_lbl := Label.new()
	gem_lbl.text = "Gems: %d" % loot.gems.size()
	top.add_child(gem_lbl)

	var gem_pick := OptionButton.new()
	gem_pick.custom_minimum_size = Vector2(180, 44)
	gem_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var unique_gems: Array[String] = []
	for g in loot.gems:
		if not unique_gems.has(g):
			unique_gems.append(g)
	for g in unique_gems:
		var gd: Dictionary = LootSystemScript.GEM_DEFS.get(g, {})
		gem_pick.add_item("%s (%s)" % [gd.get("name", g), gd.get("desc", "")])
		gem_pick.set_item_metadata(gem_pick.item_count - 1, g)
		if g == _selected_gem:
			gem_pick.select(gem_pick.item_count - 1)
	gem_pick.disabled = unique_gems.is_empty()
	gem_pick.item_selected.connect(func(idx: int) -> void:
		_selected_gem = String(gem_pick.get_item_metadata(idx))
	)
	top.add_child(gem_pick)

	var ext_all := Button.new()
	ext_all.text = "Extract All Gems"
	ext_all.custom_minimum_size = Vector2(0, 44)
	ext_all.pressed.connect(func() -> void:
		loot.extract_all_gems_free()
		_player.recompute_stats(false)
		state_changed.emit()
		_rebuild()
	)
	top.add_child(ext_all)

	var bulk_btn := Button.new()
	bulk_btn.text = "Salvage Unlocked Blue"
	bulk_btn.custom_minimum_size = Vector2(0, 44)
	bulk_btn.pressed.connect(func() -> void:
		loot.bulk_salvage_blue_unlocked()
		state_changed.emit()
		_rebuild()
	)
	top.add_child(bulk_btn)
	add_child(top)

	# Split: Left scrollable Paperdoll | Right scrollable 40-slot Bag Grid
	# Both use bounded scroll areas so the detail inspector stays pinned below!
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	add_child(split)

	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(288, 0)
	left_col.add_theme_constant_override("separation", 4)
	split.add_child(left_col)

	var pd_title := Label.new()
	pd_title.text = "Equipped Gear (10 Slots)"
	pd_title.modulate = ThemeFactoryScript.ACCENT_AMBER
	left_col.add_child(pd_title)

	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(288, 208)
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_col.add_child(left_scroll)
	_left_scroll = left_scroll

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 4)
	left_scroll.add_child(left)

	for slot_key in LootSystemScript.EQUIP_SLOTS:
		var it: Dictionary = loot.equipped_armor.get(slot_key, {})
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 42)
		var slbl: String = String(LootSystemScript.SLOT_LABELS.get(slot_key, slot_key))
		if it.is_empty():
			btn.text = "[%s]  Empty" % slbl
			btn.modulate = Color(0.62, 0.64, 0.72)
		else:
			var upg := int(it.get("upgrade_lvl", 0))
			var lck := " [L]" if bool(it.get("locked", false)) else ""
			btn.text = "[%s]  %s%s%s" % [slbl, it["name"], (" +%d" % upg) if upg > 0 else "", lck]
			btn.modulate = LootSystemScript.get_rarity_color(String(it.get("rarity", "magic")))
		var sk := slot_key
		btn.pressed.connect(func() -> void:
			_selected_eq_slot = sk
			_selected_bag_uid = -1
			_rebuild()
		)
		left.add_child(btn)

	# Active Set Bonuses
	var sets: Dictionary = loot.get_active_set_counts()
	if not sets.is_empty():
		var shdr := Label.new()
		shdr.text = "\nActive Sets:"
		shdr.modulate = LootSystemScript.RARITY_COLORS["set"]
		left.add_child(shdr)
		for sid in sets.keys():
			var c: int = int(sets[sid])
			var sd: Dictionary = LootSystemScript.SET_DEFS[sid]
			var sl := Label.new()
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl.text = "%s (%d/4)\n 2pc: %s\n 4pc: %s" % [sd["name"], c, sd["bonus_2pc"]["desc"], sd["bonus_4pc"]["desc"]]
			sl.modulate = LootSystemScript.RARITY_COLORS["set"] if c >= 2 else Color(0.65, 0.75, 0.65)
			left.add_child(sl)

	# Right: Scrollable 40-Slot Bag Grid
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 4)
	split.add_child(right_col)

	var bag_hdr := Label.new()
	bag_hdr.text = "Bag (%d / %d)  —  100%% Resale" % [loot.inventory.size(), loot.max_bag_slots]
	bag_hdr.modulate = ThemeFactoryScript.ACCENT_AMBER
	right_col.add_child(bag_hdr)

	var bag_scroll := ScrollContainer.new()
	bag_scroll.custom_minimum_size = Vector2(0, 208)
	bag_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_col.add_child(bag_scroll)
	_bag_scroll = bag_scroll

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	bag_scroll.add_child(grid)

	for it in loot.inventory:
		var cell := Button.new()
		cell.custom_minimum_size = Vector2(80, 50)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rcol: Color = LootSystemScript.get_rarity_color(String(it.get("rarity", "magic")))
		var short_slot := String(it.get("slot", "")).substr(0, 3).to_upper()
		var upg := int(it.get("upgrade_lvl", 0))
		var lck := " *" if bool(it.get("locked", false)) else ""
		cell.text = "%s%s\n%s" % [short_slot, lck, ("+%d" % upg) if upg > 0 else String(it.get("damage_type", "phys")).substr(0, 4).to_upper()]
		cell.add_theme_stylebox_override("normal", ThemeFactoryScript.make_box(Color(0.08, 0.09, 0.15, 0.94), rcol, 2 if int(it["uid"]) == _selected_bag_uid else 1, 5, 4, 4))
		cell.modulate = Color(1, 1, 1) if int(it["uid"]) == _selected_bag_uid else Color(0.92, 0.92, 0.96)
		cell.tooltip_text = "%s (%dg)" % [it["name"], it["gold_value"]]
		var iuid := int(it["uid"])
		cell.pressed.connect(func() -> void:
			_selected_bag_uid = iuid
			_selected_eq_slot = ""
			_rebuild()
		)
		grid.add_child(cell)

	# Restore scroll offsets after layout so tapping deep bag items doesn't jump to top
	if _left_scroll_y > 0:
		var ly := _left_scroll_y
		left_scroll.call_deferred("set", "scroll_vertical", ly)
	if _bag_scroll_y > 0:
		var by := _bag_scroll_y
		bag_scroll.call_deferred("set", "scroll_vertical", by)

	# Pinned Detail & Comparison Inspector (full width below both scroll areas)
	var inspector := PanelContainer.new()
	inspector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(inspector)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	inspector.add_child(iv)
	_build_inspector(iv, loot)


func _build_inspector(iv: VBoxContainer, loot) -> void:
	var item: Dictionary = {}
	var is_equipped := false
	if _selected_eq_slot != "" and loot.equipped_armor.has(_selected_eq_slot):
		item = loot.equipped_armor[_selected_eq_slot]
		is_equipped = true
	elif _selected_bag_uid != -1:
		for it in loot.inventory:
			if int(it["uid"]) == _selected_bag_uid:
				item = it
				break
	if item.is_empty():
		var hint := Label.new()
		hint.text = "Select an equipped slot or bag item to inspect stats, compare deltas, lock, upgrade, or socket gems."
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(hint)
		return

	var rname := String(LootSystemScript.RARITY_LABELS.get(item["rarity"], "Magic"))
	var title := Label.new()
	title.text = "%s  [%s • +%d]  %s" % [item["name"], rname, int(item.get("upgrade_lvl", 0)), ("(LOCKED)" if bool(item.get("locked", false)) else "")]
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.modulate = LootSystemScript.get_rarity_color(String(item["rarity"]))
	iv.add_child(title)

	var lines: Array[String] = []
	lines.append("Slot: %s  |  Value: %dg  |  Type: %s" % [String(item["slot"]).capitalize(), int(item["gold_value"]), String(item.get("damage_type", "physical")).capitalize()])
	if float(item.get("base_damage", 0.0)) > 0.0:
		lines.append("Base DMG: %.0f  |  Stagger: %.0f" % [float(item["base_damage"]), float(item.get("stagger", 24.0))])
	lines.append("Might: +%.0f  |  Max HP: +%.0f  |  Sockets: %d" % [float(item.get("might_bonus", 0.0)), float(item.get("hp_bonus", 0.0)), item.get("sockets", []).size()])
	var afx := String(item.get("affix", ""))
	if afx != "" and LootSystemScript.AFFIX_DEFS.has(afx):
		lines.append("Affix: %s — %s" % [LootSystemScript.AFFIX_DEFS[afx]["name"], LootSystemScript.AFFIX_DEFS[afx]["desc"]])
	var s_names: Array[String] = []
	for g in item.get("sockets", []):
		s_names.append(String(g).capitalize() if String(g) != "" else "Empty")
	if not s_names.is_empty():
		lines.append("Socketed: " + ", ".join(s_names))

	if not is_equipped:
		var d: Dictionary = loot.get_stat_delta_vs_equipped(item)
		var dmg_tag := ("DMG %+.0f  " % float(d["damage"])) if absf(float(d["damage"])) > 0.01 else ""
		lines.append("vs %s (%s): %sMight %+.0f  HP %+.0f  Sockets %+d" % [d["eq_name"], d["slot"], dmg_tag, float(d["might"]), float(d["hp"]), int(d["sockets"])])

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = "\n".join(lines)
	iv.add_child(body)

	var btns := HFlowContainer.new()
	btns.add_theme_constant_override("h_separation", 8)
	btns.add_theme_constant_override("v_separation", 6)
	iv.add_child(btns)
	var uid := int(item["uid"])
	var act_h := 44

	if not is_equipped:
		if String(item["slot"]) == "weapon":
			for pair in [["Equip A", "weapon_a"], ["Equip B", "weapon_b"]]:
				var eb := Button.new()
				eb.text = pair[0]
				eb.custom_minimum_size = Vector2(0, act_h)
				var tslot: String = pair[1]
				eb.pressed.connect(func() -> void:
					loot.equip_item_from_bag(uid, tslot)
					_player.recompute_stats(false)
					_selected_bag_uid = -1
					state_changed.emit()
					_rebuild()
				)
				btns.add_child(eb)
		elif String(item["slot"]) == "ring":
			for pair in [["Ring 1", "ring_1"], ["Ring 2", "ring_2"]]:
				var eb := Button.new()
				eb.text = pair[0]
				eb.custom_minimum_size = Vector2(0, act_h)
				var tslot: String = pair[1]
				eb.pressed.connect(func() -> void:
					loot.equip_item_from_bag(uid, tslot)
					_player.recompute_stats(false)
					_selected_bag_uid = -1
					state_changed.emit()
					_rebuild()
				)
				btns.add_child(eb)
		else:
			var eb := Button.new()
			eb.text = "Equip"
			eb.custom_minimum_size = Vector2(0, act_h)
			eb.pressed.connect(func() -> void:
				loot.equip_item_from_bag(uid)
				_player.recompute_stats(false)
				_selected_bag_uid = -1
				state_changed.emit()
				_rebuild()
			)
			btns.add_child(eb)

	var upg := int(item.get("upgrade_lvl", 0))
	if upg < 5:
		var cost := 50 * (upg + 1)
		var ubtn := Button.new()
		ubtn.text = "+1 (%dg)" % cost
		ubtn.custom_minimum_size = Vector2(0, act_h)
		ubtn.disabled = loot.gold < cost
		ubtn.pressed.connect(func() -> void:
			loot.upgrade_item(uid)
			_player.recompute_stats(false)
			state_changed.emit()
			_rebuild()
		)
		btns.add_child(ubtn)

	if _selected_gem != "" and item.get("sockets", []).has(""):
		var sbtn := Button.new()
		sbtn.text = "Socket %s" % _selected_gem.capitalize()
		sbtn.custom_minimum_size = Vector2(0, act_h)
		sbtn.pressed.connect(func() -> void:
			loot.socket_gem_in_item(uid, _selected_gem)
			_player.recompute_stats(false)
			state_changed.emit()
			_rebuild()
		)
		btns.add_child(sbtn)

	var lbtn := Button.new()
	lbtn.text = "Unlock" if bool(item.get("locked", false)) else "Lock"
	lbtn.custom_minimum_size = Vector2(0, act_h)
	lbtn.pressed.connect(func() -> void:
		loot.toggle_lock(uid)
		state_changed.emit()
		_rebuild()
	)
	btns.add_child(lbtn)

	if not is_equipped:
		var sell_b := Button.new()
		sell_b.text = "Sell (%dg)" % int(item["gold_value"])
		sell_b.custom_minimum_size = Vector2(0, act_h)
		sell_b.disabled = bool(item.get("locked", false))
		sell_b.pressed.connect(func() -> void:
			loot.sell_item_full_value(uid)
			_selected_bag_uid = -1
			state_changed.emit()
			_rebuild()
		)
		btns.add_child(sell_b)
