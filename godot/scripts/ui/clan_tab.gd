extends RefCounted
## Tab > Klan: klan başı, nüfus, köyle ve öbür klanlarla ilişki, darbe durumu, klanın köy değiştirmesi (Discord 2026-12-14).
## Kendi kuralı yok: hepsi ClanPolitics / ClanFolk kayıtlarından gelir ve oraya yazar.
const HALF_YEAR := 225.0
const MOVE_AT := -20       # Kage'ye bağlılık bunun altındaysa klan göçe razı olur (KageOrders.absorb_candidates ile aynı)
static var _to := 0


static func T(s: String) -> String:
	return LazyFx.g("Lang").t(s)


static func CP():
	return LazyFx.g("ClanPolitics")


static func CF():
	return LazyFx.g("ClanFolk")


static func _ready_at(r: Dictionary, k: String) -> bool:
	return Aging.clock() >= float(r.get(k, 0.0))


static func _tie_word(v: int) -> String:
	return T("$clans_allied$") if v >= 40 else (T("$clans_friendly$") if v >= 15 else (T("mesafeli") if v >= -15 else T("$clans_hostile$")))


static func build(main: Node, body: Control) -> void:
	var U = LazyFx.g("UI")
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	var col = U.vbox(12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(col)
	var vid: String = Progress.home()
	var CL = LazyFx.g("ClanLead")
	var my: String = CL.mine()
	var cs: Array = CP().clans_of(vid)
	var mine: bool = my in cs and not Orgs.is_rogue()
	if CL.form and CL.found_why() == "":
		col.add_child(CL.form_card(main))
	if mine:
		if CL.is_head():
			col.add_child(CL.lead_card(main, vid, my))
		col.add_child(_own(main, vid, my))
	elif Orgs.is_rogue():
		col.add_child(U.label(T("$clans_rogue_have_no_say_clan_affairs$"), 16, U.MUTED))
	else:
		col.add_child(U.label(T("$clans_dont_belong_clan_village_villages_clans$"), 16, U.MUTED))
	col.add_child(U.label(Lang.tf("clans_clans", {"village": WorldPeople.vname(vid)}), 20, U.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	for c in cs:
		if not mine or c != my:
			col.add_child(_other(main, vid, my if mine else "", c))


static func _facts(vid: String, c: String) -> String:
	var h: Dictionary = CF().head(vid, c)
	return "%s   •   %s   •   %s" % [Lang.tf("clans_clan_head_2", {"clan": (String(Game.profile.get("name", "")) if LazyFx.g("ClanLead").leads(vid, c) else (CF().pname(h, c) if not h.is_empty() else T("yok")))}), Lang.tf("clans_people_ninja_2", {"n": CP().pop(vid, c), "n2": CF().ninjas(vid, c).size() + CF().named(vid, c).size()}), Lang.tf("clans_clan_strength", {"n": int(CP().power(vid, c))})]


static func _own(main: Node, vid: String, c: String) -> Control:
	var U = LazyFx.g("UI")
	var r: Dictionary = CP().rec(vid, c)
	var rel := int(r["rel"])
	var again := func(): Menus.ninja_menu(main, "clan")
	var card = U.card(U.ACCENT)
	var v = U.vbox(9)
	card.add_child(v)
	v.add_child(U.label(Lang.tf("friends_clan", {"clan": CP().cn(c)}), 26, U.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(U.label(_facts(vid, c), 15, U.TEXT))
	v.add_child(U.label(Lang.tf("clans_loyalty_kage", {"n": rel, "rel": CP().loyalty_word(rel)}) + ("   •   " + T("$clans_holds_council_seat$") if r.get("seat", false) else "") + ("   •   " + T("$kage_under_anbu_watch$") if r.get("watch", false) and (Kage.is_kage() or LazyFx.g("AnbuGizli").anbu()) else ""), 16, U.GOLD))
	var b = U.bar(Color(0.45, 0.8, 0.45) if rel >= 0 else Color(0.9, 0.35, 0.3), 460, 8)
	b.max_value = 200
	b.value = rel + 100
	v.add_child(b)
	if Kage.is_kage():
		v.add_child(U.label(T("$clans_kage_run_clan_affairs_office_talking$"), 14, U.MUTED))
		return card
	var acts = U.hbox(10)
	v.add_child(acts)
	acts.add_child(U.button(T("$clans_mend_ties_village_5_000_ryo$"), func():
		_say(mend(vid, c))
		again.call(), 290))
	acts.add_child(U.button(T("$clans_turn_clan_against_kage$"), func():
		_say(incite(vid, c))
		again.call(), 270))
	LazyFx.g("AnbuGizli").kart(main, v, vid, c)
	# darbe
	var plot := int(r.get("plot", 0))
	if plot == 1:
		var sd: Array = CP().sides(vid, c)
		v.add_child(U.label(Lang.tf("clans_clan_preparing_coup_plotters_strength_kages", {"n": int(sd[0]), "n2": int(sd[1])}), 16, Color(1, 0.55, 0.45)))
		if not r.get("joined", false):
			v.add_child(_left(U.button(T("$clans_join_coup$"), func():
				CP()._join(vid, c)
				again.call(), 260)))
		else:
			v.add_child(_left(U.button(T("$clans_launch_coup_tonight$"), func():
				r["plot_at"] = Aging.clock()
				_say(T("$clans_word_out_clan_moves_tonight$")), 260)))
	else:
		v.add_child(U.label(Lang.tf("clans_coup_if_loyalty_falls_clan_starts", {"n": CP().PLOT_AT}), 14, U.MUTED))
	# göç
	var tos := targets(vid, c)
	if rel > MOVE_AT:
		v.add_child(U.label(Lang.tf("clans_migration_clan_content_here_wont_move", {"n": MOVE_AT}), 14, U.MUTED))
	elif int(Game.profile.get("rank", 0)) < 2:
		v.add_child(U.label(T("$clans_migration_clan_head_will_only_listen$"), 14, U.MUTED))
	elif not tos.is_empty():
		_to = clampi(_to, 0, tos.size() - 1)
		v.add_child(Menus._arrow_row("$clans_migration$", tos.map(func(x): return WorldPeople.vname(x)), _to, func(i): _to = i))
		v.add_child(_left(U.button(T("$clans_move_clan_village$"), func():
			var to: String = tos[_to]
			main.resume()
			Hud.dialog(T("$kage_clan_head$"), Lang.tf("clans_if_we_move_there_no_way", {"village": WorldPeople.vname(to)}), [
				{"label": T("$clans_lets_move$"), "cb": func(): migrate(vid, c, to)}, {"label": T("$beasts_cancel$"), "cb": func(): pass}]), 260)))
	return card


static func _other(main: Node, vid: String, my: String, c: String) -> Control:
	var U = LazyFx.g("UI")
	var card = U.card(Color(1, 1, 1, 0.12))
	var h = U.hbox(16)
	card.add_child(h)
	var v = U.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(U.label(CP().cn(c), 18, U.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(U.label(_facts(vid, c), 14, U.MUTED))
	v.add_child(U.label(Lang.tf("clans_toward_kage", {"rel": CP().loyalty_word(int(CP().rec(vid, c)["rel"]))}), 14, U.TEXT))
	LazyFx.g("AnbuGizli").kart(main, v, vid, c)
	if my != "":
		var t: int = CP().tie(vid, my, c)
		v.add_child(U.label(Lang.tf("clans_clan_2", {"x": _tie_word(t), "n": t}), 14, U.GOOD if t >= 15 else (U.TEXT if t >= -15 else Color(1, 0.55, 0.45))))
		h.add_child(U.button(T("$clans_send_gift_2_000_ryo$"), func():
			_say(present(vid, my, c))
			Menus.ninja_menu(main, "clan"), 250))
	return card


static func _left(n: Control) -> Control:
	n.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return n


static func _say(t: String) -> void:
	Hud.msg(t, Color(0.95, 0.88, 0.7), 4.0)


static func _pay(n: int) -> bool:
	if int(Game.profile.get("ryo", 0)) < n:
		return false
	Progress.add_ryo(-n)
	return true


static func mend(vid: String, c: String) -> String:
	var r: Dictionary = CP().rec(vid, c)
	if not _ready_at(r, "mend_at"):
		return T("$clans_mediated_only_recently_give_some_time$")
	if not _pay(5000):
		return T("$combat_not_enough_ryo$")
	r["mend_at"] = Aging.clock() + HALF_YEAR
	CP().change(vid, c, 10)
	return T("$clans_tensions_village_have_eased_10_loyalty$")


static func incite(vid: String, c: String) -> String:
	var r: Dictionary = CP().rec(vid, c)
	if not _ready_at(r, "incite_at"):
		return T("$clans_clan_still_debating_last_speech_wait$")
	r["incite_at"] = Aging.clock() + 45.0
	CP().change(vid, c, -12)
	if randf() < (0.45 if r.get("watch", false) else 0.2):
		Missions._rep(vid, -25)
		return T("$clans_clan_angrier_12_loyalty_but_words$")
	return T("$clans_clan_angrier_12_loyalty_no_one$")


static func present(vid: String, a: String, b: String) -> String:
	var r: Dictionary = CP().rec(vid, b)
	if not _ready_at(r, "present_at"):
		return T("$clans_sent_clan_gift_recently$")
	if not _pay(2000):
		return T("$combat_not_enough_ryo$")
	r["present_at"] = Aging.clock() + HALF_YEAR
	CP().tie_add(vid, a, b, 12)
	return Lang.tf("clans_clan_accepted_gift_12_friendship", {"clan": CP().cn(b)})


static func targets(vid: String, c: String) -> Array:
	return Progress.HOME_VILLAGES.keys().filter(func(x): return x != vid and not LazyFx.g("VillageFall").down(x) and not CP().clans_of(x, true).has(c))


static func migrate(vid: String, c: String, to: String) -> void:
	CF().move_clan(c, vid, to)
	(CP().D().get(vid, {}) as Dictionary).erase(c)
	CP().rec(to, c)["rel"] = 25
	WorldRelations.change(to, vid, -15)
	Game.profile["village"] = to
	if not Game.profile.has("rep"):
		Game.profile["rep"] = {}
	Game.profile["rep"][to] = maxi(20, int(Game.profile["rep"].get(to, 0)))
	Missions._rep(vid, -60)
	LazyFx.g("Gear").apply_look(Game.profile)
	if Game.player:
		Game.player.rebuild_model()
	LazyFx.g("Journal").add(Lang.tf("clans_moved_clan", {"clan": CP().cn(c), "village": WorldPeople.vname(to)}), "milestone")
	Hud.banner(T("$clans_clan_migration$"), Lang.tf("clans_clan_has_settled_now_ninja_village", {"clan": CP().cn(c), "village": WorldPeople.vname(to)}), Color(0.95, 0.8, 0.45))
	Game.save_soon()
