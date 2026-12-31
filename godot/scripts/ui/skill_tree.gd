class_name SkillTree
extends RefCounted
## Yetenek ağacı ekranı (Tab > Yetenekler): üstte dal sekmeleri, ortada sürüklenip yakınlaştırılabilen düğüm grafiği
## (kademe satırları, ön şart çizgileri, kilitli/açık/öğrenilmiş durumları), sağda ayrıntı kartı + onaylı öğrenme.
## Veri: data/skills.json (tools/build_skills.py), etkiler: Stats.skill().

static var branch := "taijutsu"
static var sel := ""
static var zoom := 1.0
static var pan := Vector2.ZERO
static var confirm := ""
static var fitted := ""


## Dalın tüm kademeleri görünecek şekilde yakınlaştırma
static func _fit(br: String) -> void:
	var maxt = 1
	for n in _nodes_of(br):
		maxt = maxi(maxt, int(n["tier"]))
	zoom = clampf(560.0 / (maxt * 140.0 + 30.0), 0.55, 1.0)
	pan = Vector2.ZERO
	fitted = br

const FX_TEXT := {
	"charm": "$menus_friendship_bond_gain$", "love": "$menus_affection_gain$", "haggle": "$menus_haggling_chance$", "persuade": "$menus_rogue_surrender_chance$",
	"hp": "$menus_max_health$", "chakra": "$menus_chakra_reserve_2$", "melee": "$menus_melee$", "jutsu": "$menus_jutsu_damage$", "speed": "$menus_run_speed$",
	"regen_chakra": "$menus_chakra_regeneration$", "regen_hp": "$menus_health_regeneration$", "jutsu_cost": "$menus_jutsu_cost$", "seal_speed": "$menus_seal_speed$",
	"wall_run": "$menus_wall_run_speed$", "leap": "$menus_ctrl_leap_distance$", "air_dash": "$menus_air_dashes$", "jumps": "$menus_air_jumps$",
	"water_cost": "$menus_water_walking_chakra_use$", "guard": "$menus_block_damage_reduction$", "def": "$menus_damage_taken_reduction$", "throw_dmg": "$menus_throw_damage$",
	"tag_dmg": "$menus_explosive_trap_damage$", "kg": "$menus_kekkei_genkai_jutsu$", "gen_power": "$menus_genjutsu_power$", "gen_resist": "$menus_genjutsu_resistance$",
	"heal": "$menus_healing$", "poison_resist": "$menus_poison_burn_resistance$", "sage_time": "$menus_sage_mode_duration$", "sage_power": "$menus_sage_mode_power$",
	"summon_cost": "$menus_summoning_cost$", "summon_power": "$menus_summon_power$", "eye_cost": "$menus_eye_chakra_cost$", "eye_power": "$menus_eye_techniques$",
	"eye_dodge": "$menus_eye_foresight_evasion$", "eye_cd": "$menus_eye_cooldown$", "shop": "$menus_shop_prices$", "xp": "XP %+d%%", "ryo": "$menus_ryo_earned$",
	"stealth": "$menus_stealth$", "sense": "$menus_detection_range$", "squad": "$menus_ally_power$", "combo": "$menus_combo_speed$", "el_main": "$menus_main_nature_jutsu$",
	"el_all": "$menus_all_element_jutsu$", "gates": "$menus_eight_gates_endurance$", "carry": "$menus_carry_capacity$", "fuin": "$menus_sealing_jutsu$", "backstab": "$menus_back_attack$",
	"rep": "$menus_reputation_gain$", "w_all": "$menus_all_weapons$", "w_blade": "$menus_blades$", "w_dual": "$menus_dual_weapons$", "w_sword": "$menus_swords$",
	"w_heavy": "$menus_heavy_weapons$", "w_staff": "$menus_staff_spear$", "w_chain": "$menus_chain$", "w_sickle": "$menus_sickle_2$", "w_fan": "$menus_fan$", "w_claw": "$menus_claw$",
}
const FLAT := ["hp", "chakra", "air_dash", "jumps"]


static func fx_lines(n: Dictionary) -> Array:
	var out = []
	for k in n.get("fx", {}):
		var v = float(n["fx"][k])
		var fmt: String = FX_TEXT.get(k, k + " %+d")
		out.append(Lang.fmt(fmt, int(v) if k in FLAT else int(round(v * 100.0))))
	for u in n.get("unlock", []):
		out.append("$menus_unlocks$" + {"genjutsu": "$menus_genjutsu_techniques$", "kai": "$menus_kai_genjutsu_release$", "gentle_fist": "$menus_gentle_fist$", "strong_fist": "$menus_strong_fist$",
			"gates": "$menus_eight_gates_mastery$", "elem2": "$menus_second_chakra_nature$", "elem3": "$menus_third_chakra_nature$", "barrier": "$menus_barrier_seal$", "scroll_store": "$menus_scroll_storage$",
			"scalpel": "$menus_chakra_scalpel$", "wire": "$menus_wire_traps$", "multi_throw": "$menus_multi_throw$", "mark_teleport": "$menus_teleportation_mark$", "sensor": "$menus_sensor_ninja$",
			"lotus": "$skills_tai_lotus_name$", "shape": "$menus_shape_transformation$", "gen_reflect": "$menus_genjutsu_reflection$", "byakugou": "$menus_face_seal$", "gossip": "$menus_real_clues_from_gossip_marked$"}.get(u, u))
	return out


static func _nodes_of(br: String) -> Array:
	var out = []
	var nodes: Dictionary = Data.skills.get("nodes", {})
	for sid in nodes:
		if nodes[sid]["branch"] == br:
			out.append(nodes[sid])
	return out


## Düğümlerin grafik konumları (kademe satırları, satır içinde ortalı)
static func _layout(br: String) -> Dictionary:
	var rows = {}
	for n in _nodes_of(br):
		var t = int(n["tier"])
		if not rows.has(t):
			rows[t] = []
		rows[t].append(n["id"])
	var pos = {}
	for t in rows:
		var ids: Array = rows[t]
		for i in ids.size():
			pos[ids[i]] = Vector2((i - (ids.size() - 1) * 0.5) * 178.0, 70.0 + (t - 1) * 140.0)
	return pos


static func build(main: Node, body: Control) -> void:
	var pr = Game.profile
	var nodes: Dictionary = Data.skills.get("nodes", {})
	var root = UI.vbox(14)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(root)
	var redraw = func() -> void:
		Menus.ninja_menu(main, "skills")
	# --- üst: dal sekmeleri + puan
	var top = UI.hbox(10)
	root.add_child(top)
	top.add_child(UI.icon_label("star", Lang.f("menus_skill_points", {"sp": int(pr.get("sp", 0))}), 20, UI.GOLD))
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(20, 0)
	top.add_child(spacer)
	var tabs = HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tabs)
	for b in Data.skills.get("branches", []):
		var own = 0
		var tot = 0
		for n in _nodes_of(b["id"]):
			tot += 1
			if n["id"] in pr["skills"]:
				own += 1
		var bid: String = b["id"]
		tabs.add_child(UI.chip("%s  %d/%d" % [b["name"], own, tot], branch == bid, func():
			branch = bid
			sel = ""
			confirm = ""
			pan = Vector2.ZERO
			redraw.call()))
	var h = UI.hbox(18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(h)
	# --- orta: kaydırılabilir / yakınlaştırılabilir grafik
	var view = Panel.new()
	view.custom_minimum_size = Vector2(880, 600)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.clip_contents = true
	view.add_theme_stylebox_override("panel", UI._box(Color(0.03, 0.035, 0.05, 0.55), Color(1, 1, 1, 0.08), 1, 14, 0))
	h.add_child(view)
	var canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(canvas)
	if fitted != branch:
		_fit(branch)
	var pos = _layout(branch)
	var place = func() -> void:
		canvas.scale = Vector2.ONE * zoom
		canvas.position = Vector2(view.size.x * 0.5, 10.0) + pan
	view.resized.connect(place)
	place.call_deferred()
	var drag = {"on": false}
	view.gui_input.connect(func(e):
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_LEFT:
				drag["on"] = e.pressed
			elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var old = zoom
				zoom = clampf(zoom * (1.1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.9), 0.5, 1.6)
				# imleç altındaki nokta yerinde kalsın
				var anchor = Vector2(view.size.x * 0.5, 10.0)
				var local = (e.position - anchor - pan) / old
				pan = e.position - anchor - local * zoom
				place.call()
		elif e is InputEventMouseMotion and drag["on"]:
			pan += e.relative
			place.call())
	# ön şart çizgileri
	var lines = Control.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(lines)
	lines.draw.connect(func():
		for sid in pos:
			for r in nodes[sid]["req"]:
				if not pos.has(r):
					continue
				var owned = sid in pr["skills"] and r in pr["skills"]
				var ready = r in pr["skills"]
				var col = Color(UI.GOLD, 0.9) if owned else (Color(1, 1, 1, 0.45) if ready else Color(1, 1, 1, 0.12))
				var a: Vector2 = pos[r] + Vector2(0, 76)   # etiketlerin altından çık
				var b: Vector2 = pos[sid] - Vector2(0, 38)
				var mid = b.y - 14.0
				lines.draw_polyline(PackedVector2Array([a, Vector2(a.x, mid), Vector2(b.x, mid), b]), col, 3.0 if owned else 2.0, true))
	# kademe etiketleri
	var tiers = {}
	for sid in pos:
		tiers[int(nodes[sid]["tier"])] = true
	for t in tiers:
		var tl = UI.label(Lang.f("menus_stage", {"cur_tier": t}), 12, Color(1, 1, 1, 0.25))
		tl.position = Vector2(-560, 60.0 + (t - 1) * 140.0)
		canvas.add_child(tl)
	# --- sağ: ayrıntı kartı
	var right = UI.card()
	right.custom_minimum_size = Vector2(400, 0)
	right.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(right)
	var rv = UI.vbox(10)
	right.add_child(rv)
	var detail = func(sid: String) -> void:
		_detail(main, rv, sid)
		# kart genişliği içeriğe göre değişmesin: değişirse grafik sağa sola kayar
		for c in rv.get_children():
			if c is Label:
				c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				c.custom_minimum_size.x = 360.0
	# düğümler
	var bicon = "star"
	for b in Data.skills.get("branches", []):
		if b["id"] == branch:
			bicon = b["icon"]
	for sid in pos:
		var n: Dictionary = nodes[sid]
		var owned: bool = sid in pr["skills"]
		var block = Stats.skill_block(pr, sid)
		var can: bool = block == ""
		var col = UI.GOLD if owned else (UI.GOOD if can else Color(1, 1, 1, 0.28))
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(76, 76)
		btn.size = Vector2(76, 76)
		btn.position = pos[sid] - Vector2(38, 38)
		var nb = UI._box(Color(UI.GOLD, 0.24) if owned else Color(0.07, 0.08, 0.11, 0.96), col, 3 if (owned or can) else 1, 38, 0)
		var hb = nb.duplicate()
		hb.border_color = UI.GOLD
		hb.set_border_width_all(3)
		var sb = hb.duplicate()
		sb.shadow_color = Color(UI.GOLD, 0.55)
		sb.shadow_size = 14
		btn.add_theme_stylebox_override("normal", sb if sel == sid else nb)
		btn.add_theme_stylebox_override("hover", sb if sel == sid else hb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb if sel == sid else hb)
		var ic = Icons.view(n.get("icon", "") if n.get("icon", "") != "" else bicon, 36, col)
		ic.position = Vector2(20, 20)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ic)
		if not owned:
			var cost = UI.label(str(int(n["cost"])), 12, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
			cost.position = Vector2(54, 54)
			cost.size = Vector2(18, 16)
			btn.add_child(cost)
		btn.mouse_entered.connect(func(): detail.call(sid))
		btn.mouse_exited.connect(func(): detail.call(sel))
		btn.pressed.connect(func():
			Sfx.play("click")
			sel = sid
			confirm = ""
			redraw.call())
		canvas.add_child(btn)
		var nl = UI.label(n["name"], 13, col if not owned else UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
		nl.position = pos[sid] + Vector2(-85, 42)
		nl.size = Vector2(170, 18)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(nl)
		var ll = UI.label(Lang.f("menus_power_4", {"level": int(n["level"])}), 11, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_CENTER)
		ll.position = pos[sid] + Vector2(-40, 60)
		ll.size = Vector2(80, 14)
		ll.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(ll)
	root.add_child(UI.label("$menus_drag_pan_wheel_zoom_click$", 12, UI.MUTED))
	detail.call(sel)


static func _detail(main: Node, rv: VBoxContainer, sid: String) -> void:
	for c in rv.get_children():
		c.queue_free()
	var pr = Game.profile
	var nodes: Dictionary = Data.skills.get("nodes", {})
	if sid == "" or not nodes.has(sid):
		rv.add_child(UI.label("$menus_select_node$", 16, UI.MUTED))
		rv.add_child(UI.label("$menus_gain_1_point_per_level$", 13, UI.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		return
	var n: Dictionary = nodes[sid]
	var owned: bool = sid in pr["skills"]
	var block = Stats.skill_block(pr, sid)
	var nm = UI.label(n["name"], 24, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	rv.add_child(nm)
	var bname = n["branch"]
	for b in Data.skills.get("branches", []):
		if b["id"] == n["branch"]:
			bname = b["name"]
	rv.add_child(UI.label(Lang.f("menus_tier_points", {"bname": bname, "tier": int(n["tier"]), "cost": int(n["cost"])}), 14, UI.MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
	var d = UI.label(n["desc"], 16, UI.TEXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(360, 0)
	rv.add_child(d)
	for line in fx_lines(n):
		rv.add_child(UI.label("• " + line, 15, UI.GOOD))
	# şartlar
	rv.add_child(UI.label("$menus_requirements$", 14, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, true))
	var ok_lv = int(pr["level"]) >= int(n["level"])
	rv.add_child(UI.label(("✓ " if ok_lv else "✗ ") + Lang.f("menus_power_4", {"level": int(n["level"])}), 14, UI.GOOD if ok_lv else UI.BAD))
	for r in n["req"]:
		var have = r in pr["skills"]
		rv.add_child(UI.label(("✓ " if have else "✗ ") + nodes.get(r, {}).get("name", r), 14, UI.GOOD if have else UI.BAD))
	var need: Dictionary = n.get("need", {})
	if need.get("clanless", false):
		rv.add_child(UI.label("$menus_clanless_ninja_only$", 14, UI.MUTED))
	if need.has("rank"):
		rv.add_child(UI.label(Lang.f("menus_rank_2", {"rank": Data.RANKS[mini(int(need["rank"]), Data.RANKS.size() - 1)]}), 14, UI.MUTED))
	if need.get("eye", false):
		rv.add_child(UI.label("$menus_dojutsu_eye$", 14, UI.MUTED))
	if need.get("kg", false):
		rv.add_child(UI.label("$menus_kekkei_genkai$", 14, UI.MUTED))
	if owned:
		rv.add_child(UI.icon_label("check", "$menus_learned_2$", 18, UI.GOLD))
		return
	if block != "":
		rv.add_child(UI.label(block, 15, UI.BAD, HORIZONTAL_ALIGNMENT_LEFT, true))
		return
	if sid != sel:
		rv.add_child(UI.label("$menus_click_node_learn$", 14, UI.MUTED))
		return
	if confirm != sid:
		rv.add_child(UI.primary(Lang.f("menus_learn_points", {"cost": int(n["cost"])}), func():
			confirm = sid
			Menus.ninja_menu(main, "skills"), 360, "plus"))
	else:
		rv.add_child(UI.label(Lang.f("menus_sure_points_will_be_spent", {"cost": int(n["cost"])}), 15, UI.GOLD))
		var row = UI.hbox(8)
		rv.add_child(row)
		row.add_child(UI.primary("$menus_confirm$", func(): learn(main, sid), 180, "check"))
		row.add_child(UI.button("$beasts_cancel$", func():
			confirm = ""
			Menus.ninja_menu(main, "skills"), 160))


## Öğren (elem2/elem3: önce doğa seçimi)
static func learn(main: Node, sid: String) -> void:
	var pr = Game.profile
	var n: Dictionary = Data.skills["nodes"][sid]
	confirm = ""
	if "elem2" in n.get("unlock", []) or "elem3" in n.get("unlock", []):
		var opts = []
		for e in ["katon", "suiton", "fuuton", "doton", "raiton"]:
			if e in pr["elements"]:
				continue
			opts.append({"label": e.capitalize(), "cb": func():
				if not Stats.learn_skill(pr, sid):
					return
				pr["elements"].append(e)
				var starter = {"katon": "katon_goukakyuu", "suiton": "suiton_suikoudan", "fuuton": "fuuton_shinkuu", "doton": "doton_doryuusou", "raiton": "raiton_nagashi"}[e]
				Progress.learn(starter)
				Progress.clan_unlocks(true)
				if Game.player:
					Game.player.apply_profile_stats()})
		Hud.dialog("$menus_new_chakra_nature$", "$menus_which_nature_will_develop$", opts)
		return
	if Stats.learn_skill(pr, sid):
		Sfx.play("levelup", null, 1.4, 0.6)
		Hud.msg(Lang.f("menus_new_skill", {"who": Lang.who(n)}), Color(0.95, 0.8, 0.45))
		if Game.player:
			Game.player.apply_profile_stats()
	Menus.ninja_menu(main, "skills")
