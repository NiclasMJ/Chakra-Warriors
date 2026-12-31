class_name KageDesk
extends RefCounted
## Kage masası: takımlara görev dağıt, köye yatırım yap, diğer köylerle diplomasi, köy olaylarına karar ver, kayıt defteri.

static var tab := "gorev"
static var picked_squad := -1


static func open(t := "") -> void:
	if t != "":
		tab = t
	ExamUI._pause()
	var k = Kage.st()
	var bg = Menus._full(0.55)
	var root = HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 30; root.offset_right = -30; root.offset_top = 24; root.offset_bottom = -24
	root.add_theme_constant_override("separation", 18)
	bg.add_child(root)
	# sol: sekme rayı
	var rail = UI.vbox(10)
	rail.custom_minimum_size = Vector2(96, 0)
	root.add_child(rail)
	# Kage defteri (2026-11-30): düğme yok, yalnız bilgi; işler makamdaki insanlarla yürür (KageOffice)
	for tt in [["gorev", "mission", "$akatsuki_teams$"], ["koy", "village", "$misc_village$"], ["klan", "heart", "$kage_clans$"], ["diplomasi", "scroll", "$kage_diplomacy$"], ["olay", "info", "$kage_events$"], ["kayit", "book", "$kage_records$"]]:
		var b = UI.icon_button(tt[1], tt[2], func():
			tab = tt[0]
			open(), 88, tab == tt[0])
		rail.add_child(b)
	# ana panel
	var panel = UI.panel()
	panel.add_theme_stylebox_override("panel", UI.glass(18, 24))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(panel)
	var v = UI.vbox(12)
	panel.add_child(v)
	var head = UI.hbox(18)
	var kt = Progress.home_info()["kage"]
	head.add_child(UI.label(Lang.t("$kage_ledger$").replace("影", "長" if Progress.minor_leader(Progress.home()) else "影") % Lang.t(kt).to_upper(), 26, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, true))
	head.add_child(UI.spacer())
	head.add_child(UI.icon_label("coin", Lang.t("%s Ryō") % _num(int(k["funds"])), 18, UI.CREAM))
	head.add_child(UI.icon_label("hourglass", Lang.tf("kage_day_2", {"day": int(k["day"])}), 18, UI.CREAM))
	head.add_child(UI.icon_label("star", Lang.tf("kage_reputation", {"home": Missions.rep(Progress.home())}), 18, UI.CREAM))
	head.add_child(UI.icon_label("chakra", Lang.tf("kage_income_day", {"daily_income": _num(Kage.daily_income())}), 16, UI.MUTED))
	head.add_child(UI.spacer(70, 0, false))
	v.add_child(head)
	match tab:
		"gorev":
			_tab_jobs(v)
		"koy":
			_tab_village(v)
		"diplomasi":
			# küçük köylerle birlikte kartlar ekrana sığmaz: kaydırılır
			var sc = ScrollContainer.new()
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
			v.add_child(sc)
			var dv = UI.vbox(12)
			dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sc.add_child(dv)
			_tab_diplo(dv)
		"olay":
			_tab_events(v)
		"klan":
			_tab_clans(v)
		"kayit":
			_tab_log(v)
	_wrap_long(v, head)
	Menus._close_button(bg, func(): ExamUI._resume())


## Uzun yazılar satır kaydırır: tek satırlık uzun açıklama paneli ekrandan geniş olmaya zorluyor, sağdaki Ryō / gün /
## itibar ekran dışında kalıyordu (2026-11-30 kullanıcı: "ryo kısmı görünmüyor")
static func _wrap_long(n: Node, head: Node) -> void:
	for c in n.get_children():
		if c == head:
			continue
		if c is Label and (c as Label).text.length() > 60 and (c as Label).autowrap_mode == TextServer.AUTOWRAP_OFF:
			(c as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			(c as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if (c as Label).custom_minimum_size.x < 200.0:
				(c as Label).custom_minimum_size.x = 200.0
		_wrap_long(c, head)


static func _num(n: int) -> String:
	var s = str(absi(n))
	var out = ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func _rank_col(r: String) -> Color:
	return {"D": Color(0.55, 0.62, 0.5), "C": Color(0.3, 0.55, 0.85), "B": Color(0.62, 0.38, 0.85), "A": Color(0.9, 0.45, 0.15), "S": Color(0.85, 0.12, 0.12)}.get(r, UI.TEXT)


static func _tab_jobs(v: VBoxContainer) -> void:
	var k = Kage.st()
	var cols = UI.hbox(18)
	v.add_child(cols)
	var left = Menus._scroll(cols, 560, 620)
	left.add_child(UI.header("$kage_ninja_teams$", 18))
	var sqs: Array = k["squads"]
	for i in sqs.size():
		var sq: Dictionary = sqs[i]
		var on = picked_squad == i
		var card = UI.card(UI.GOLD if on else (UI.GOOD if sq["status"] == "hazır" else UI.LINE))
		var cv = UI.vbox(4)
		card.add_child(cv)
		var h = UI.hbox(8)
		h.add_child(UI.label(String(sq["name"]), 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		h.add_child(UI.spacer())
		var stc = {"hazır": UI.GOOD, "görevde": UI.ACCENT, "yaralı": UI.BAD}.get(sq["status"], UI.MUTED)
		var stt = Lang.cap(String(sq["status"]))
		if sq["status"] != "hazır":
			stt += Lang.f("kage_s", {"busy": int(float(sq["busy"]))})
		h.add_child(UI.label(stt, 15, stc, HORIZONTAL_ALIGNMENT_RIGHT, true))
		cv.add_child(h)
		var mem = []
		for m in sq["members"]:
			mem.append("%s (%s)" % [m["name"], m["rank"]])
		var ml = UI.label(", ".join(mem), 13, UI.MUTED)
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.custom_minimum_size = Vector2(500, 0)
		cv.add_child(ml)
		var sh = UI.hbox(14)
		sh.add_child(UI.icon_label("sword", Lang.f("menus_power_4", {"level": int(sq["power"])}), 14, UI.TEXT))
		sh.add_child(UI.icon_label("heart", Lang.f("kage_morale", {"morale": int(sq["morale"])}), 14, UI.TEXT))
		sh.add_child(UI.icon_label("check", Lang.f("kage_missions", {"missions": int(sq["missions"])}), 14, UI.TEXT))
		if not (sq["job"] as Dictionary).is_empty():
			sh.add_child(UI.label("→ %s" % sq["job"].get("title", ""), 14, UI.ACCENT))
		cv.add_child(sh)
		if sq["status"] == "hazır":
			cv.add_child(UI.label(Lang.t("$kage_leader_awaits_orders_office$"), 13, UI.GOOD))
		left.add_child(card)
	var right = Menus._scroll(cols, 560, 620)
	right.add_child(UI.header("$kage_mission_requests$", 18))
	right.add_child(UI.label("$kage_give_mission_person_team_leader$", 13, UI.MUTED))
	for rq in k["requests"]:
		var card = UI.card(_rank_col(rq["rank"]))
		var cv = UI.vbox(4)
		card.add_child(cv)
		var h = UI.hbox(10)
		h.add_child(Menus._rank_stamp(String(rq["rank"]), 44))
		var tv = UI.vbox(2)
		tv.add_child(UI.label(String(rq["title"]), 17, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		tv.add_child(UI.label(Lang.f("kage_days_difficulty", {"client": rq["client"], "days": int(rq["days"]), "diff": int(rq["diff"])}), 13, UI.MUTED))
		h.add_child(tv)
		h.add_child(UI.spacer())
		var pv = UI.vbox(2)   # ücret + müşterinin kaç gün daha bekleyeceği
		pv.add_child(UI.icon_label("coin", _num(int(rq["pay"])), 16, UI.GOLD))
		pv.add_child(UI.label(Lang.tf("kage_days_left", {"days": maxi(1, int(rq.get("son", k["day"])) - int(k["day"]) + 1)}), 13, UI.MUTED))
		h.add_child(pv)
		cv.add_child(h)
		right.add_child(card)


static func _tab_village(v: VBoxContainer) -> void:
	var k = Kage.st()
	v.add_child(UI.header("$kage_village_investments$", 18))
	v.add_child(UI.label("$kage_every_investment_makes_visible_change$", 14, UI.MUTED))
	var kinc := int(k.get("clan_inc", 0))
	v.add_child(UI.label(Lang.tf("kage_daily_income_ryo_base_3_000", {"x": _num(Kage.daily_income()), "pazar": _num(int(k["upg"].get("pazar", 0)) * 2500), "clan": _num(LazyFx.g("ClanPolitics").paylar(Progress.home())), "x2": _num(Kage.ticaret_geliri()), "n": kinc, "x3": _num(LazyFx.g("KageInvest").income(Progress.home()))}), 14, UI.CREAM))
	var WH = LazyFx.g("WarHome")
	var hv := Progress.home()
	if WH.weary(hv) > 0.5 or WH.orphans(hv) > 0:   # savaşın köydeki bedeli (WarHome)
		v.add_child(UI.label(Lang.tf("kage_war_weariness_100_45_protests", {"weary": int(WH.weary(hv)), "orphans": WH.orphans(hv), "orphan_cost": WH.orphans(hv) * WH.ORPHAN_COST, "mig": int(WH.rec(hv)["mig"])}), 14, UI.BAD if WH.weary(hv) >= 45.0 else UI.MUTED))
	v.add_child(UI.button(Lang.t("$kage_new_investment_head_public_works$"), func():
		Menus.clear()
		ExamUI._resume()
		LazyFx.g("KageInvest").talk(), 320))
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	for id in Kage.UPGRADES:
		var u: Array = Kage.UPGRADES[id]
		var lv = int(k["upg"].get(id, 0))
		var card = UI.card(UI.GOLD if lv > 0 else UI.LINE)
		card.custom_minimum_size = Vector2(560, 120)
		var cv = UI.vbox(6)
		card.add_child(cv)
		var h = UI.hbox(8)
		h.add_child(UI.icon_label(u[2], String(u[0]), 19, UI.CREAM))
		h.add_child(UI.spacer())
		h.add_child(UI.label("●".repeat(lv) + "○".repeat(3 - lv), 18, UI.GOLD))
		cv.add_child(h)
		cv.add_child(UI.label(String(u[1]), 14, UI.MUTED))
		if lv < 3:
			cv.add_child(UI.label(Lang.tf("kage_next_level_ryo_its_head", {"upgrade_cost": _num(Kage.upgrade_cost(id))}), 14, UI.ACCENT))
		else:
			cv.add_child(UI.label("$kage_max_level$", 14, UI.GOOD, HORIZONTAL_ALIGNMENT_LEFT, true))
		grid.add_child(card)


static func _tab_diplo(v: VBoxContainer) -> void:
	var k = Kage.st()
	v.add_child(UI.header("$kage_diplomacy_2$", 18))
	v.add_child(UI.label("$kage_diplomacy_not_run_from_desk$", 14, UI.MUTED))
	for vid in Array((k["rel"] as Dictionary).keys()) + WorldRelations.MINOR:
		if Game.village(vid).is_empty():
			continue
		var rel = Kage.relation(vid)
		var vn = String(Game.village(vid).get("name", vid))
		var card = UI.card(UI.GOOD if rel >= 30 else (UI.BAD if rel <= -40 else UI.LINE))
		var cv = UI.vbox(6)
		card.add_child(cv)
		var h = UI.hbox(10)
		h.add_child(UI.label("%s  —  %s" % [vn, Progress.kage_title(vid)] if vid in WorldRelations.GREAT else vn, 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		h.add_child(UI.spacer())
		var tags = []
		match WorldRelations.pact(Progress.home(), vid):   # yürürlükteki antlaşma (savaşla / bozulan ilişkiyle düşer)
			"ticaret": tags.append(Lang.tf("kage_trade_ryo_day", {"x": _num(Kage.TICARET)}))
			"ittifak": tags.append(Lang.t("İttifak"))
		if WorldRelations.at_war(Progress.home(), vid):
			var w: Dictionary = WorldRelations.D()["war"][WorldRelations.key(Progress.home(), vid)]
			tags.append(Lang.tf("kage_war_front_losses", {"village": WorldRelations.vn(String(w.get("front", ""))), "dead": int(w["dead"].get(Progress.home(), 0)), "village2": int(w["dead"].get(vid, 0))}))
		elif rel <= -40:
			tags.append("$kage_tense$")
		if vid in WorldRelations.MINOR:
			var sw = WorldRelations.sway_of(vid)
			tags.append(Lang.t("$kage_minor_village$") if sw == "" else (Lang.tf("kage_under_our_protection_ryo_day", {"x": _num(Kage.HIMAYE)}) if sw == Progress.home() else Lang.tf("kage_under_control", {"village": WorldRelations.vn(sw)})))
		var la = WorldRelations.leader(vid)
		tags.append(Lang.t("$kage_bold$" if la.x > 0.2 else ("$kage_cautious$" if la.x < -0.2 else "$kage_measured$")) + ", " + Lang.t("$kage_warm$" if la.y > 0.2 else ("$kage_cold$" if la.y < -0.2 else "mesafeli")))
		h.add_child(UI.label(" • ".join(tags), 14, UI.ACCENT))
		cv.add_child(h)
		var bar = UI.bar(UI.GOOD if rel >= 0 else UI.BAD, 700, 12)
		bar.min_value = -100
		bar.max_value = 100
		bar.value = rel
		var bh = UI.hbox(10)
		bh.add_child(bar)
		bh.add_child(UI.label("%+d" % rel, 16, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(bh)
		var tr_t: String = WorldRelations.treaty(Progress.home(), vid)
		if tr_t != "":
			cv.add_child(UI.label(Lang.tf("kage_treaty", {"ateskes": Lang.t("$kage_ceasefire$" if tr_t == "ateskes" else "$kage_non_aggression$")}), 14, UI.GOOD))
		v.add_child(card)
	# dünyada olanlar: öbür köylerin kendi arası
	var wc = UI.card(UI.LINE)
	var wv = UI.vbox(4)
	wc.add_child(wv)
	wv.add_child(UI.label("$kage_world$", 16, UI.GOLD))
	var G: Array = WorldRelations.GREAT
	for i in G.size():
		for j in range(i + 1, G.size()):
			var a2 = String(G[i])
			var b2 = String(G[j])
			if Progress.home() in [a2, b2]:
				continue
			var stt = WorldRelations.state(a2, b2)
			wv.add_child(UI.label("%s – %s: %s (%+d)" % [WorldRelations.vn(a2), WorldRelations.vn(b2), Lang.t(stt), WorldRelations.rel(a2, b2)], 14, UI.BAD if stt in ["SAVAŞ", "Düşmanca"] else (UI.GOOD if stt in ["İttifak", "Dostane"] else UI.TEXT)))
	var sw_l = []
	for m in WorldRelations.D()["sway"]:
		sw_l.append(Lang.t("%s → %s") % [WorldRelations.vn(String(m)), WorldRelations.vn(WorldRelations.sway_of(String(m)))])
	if not sw_l.is_empty():
		wv.add_child(UI.label(Lang.t("$kage_control$") + ", ".join(sw_l), 14, UI.ACCENT))
	for hx in WorldRelations.recent().slice(0, 6):
		var hl = UI.label("• " + Lang.t(String(hx)), 13, UI.MUTED)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wv.add_child(hl)
	v.add_child(wc)


static func _tab_events(v: VBoxContainer) -> void:
	var k = Kage.st()
	v.add_child(UI.header("$kage_village_events$", 18))
	if Kage.summit_ready():
		var c = UI.card(UI.GOLD)
		var cv = UI.vbox(6)
		c.add_child(cv)
		cv.add_child(UI.icon_label("village", "$kage_invitation_from_land_iron_five_2$", 19, UI.CREAM))
		var uye: bool = LazyFx.g("KageSummit")._player_kage()   # masada yalnız beş büyük köyün Kage'si oturur
		cv.add_child(UI.label("$kage_whether_form_united_army_against$" if uye else "$kage_kage_five_great_villages_will_discuss$", 14, UI.MUTED))
		cv.add_child(UI.primary("$kage_go_summit$" if uye else "$kage_send_envoy$", func():
			ExamUI._resume()
			Kage.start_summit(), 220))
		v.add_child(c)
	if (k["events"] as Array).is_empty() and not Kage.summit_ready():
		v.add_child(UI.label("$kage_no_events_awaiting_decision_right$", 15, UI.MUTED))
	for ev in k["events"]:
		var card = UI.card(UI.ACCENT)
		var cv = UI.vbox(6)
		card.add_child(cv)
		cv.add_child(UI.label(String(ev["title"]), 19, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(UI.label(String(ev["text"]), 15, UI.MUTED))
		var rp: Dictionary = LazyFx.g("KageOffice").reporter(ev)
		cv.add_child(UI.label(Lang.tf("kage_waiting_for_office_front_desk", {"who": String(rp["who"])}), 14, UI.ACCENT))
		if String(ev["type"]) != "darbe" and ev.has("son"):
			var kalan := int(ev["son"]) - int(k["day"])
			cv.add_child(UI.label(Lang.t("$kage_today_last_day_decide$") if kalan <= 0 else Lang.tf("kage_have_days_decide", {"n": (kalan + 1)}), 14, UI.BAD if kalan <= 0 else UI.MUTED))
		v.add_child(card)


## İç işleri: köyün klanları, Kage'ye bağlılıkları, konsey koltuğu, ANBU gözetimi, ödenek
static func _tab_clans(v: VBoxContainer) -> void:
	var CP = LazyFx.g("ClanPolitics")
	var vid := Progress.home()
	v.add_child(UI.header("$kage_clans_internal_affairs$", 18))
	v.add_child(UI.label("$kage_how_loyal_clans_clan_whose_loyalty$", 14, UI.MUTED))
	var sc = Menus._scroll(v, 1100, 560)
	var cs: Array = CP.clans_of(vid)
	var vp: Dictionary = LazyFx.g("ClanFolk").village_pop(vid)   # köy nüfusu: klanlar + sıradan aileler
	var nt: String = Lang.tf("kage_village_population_clans_families_people", {"total": int(vp["total"]), "clan_pop": int(vp["clan_pop"]), "families": int(vp["families"]), "family_pop": int(vp["family_pop"])})
	if int(vp["families"]) == 0:   # Konoha: herkes bir klandan
		nt = Lang.tf("kage_village_population_clans", {"n": int(vp["total"]), "n2": cs.size()})
	sc.add_child(UI.label(nt, 16, UI.GOLD))
	if cs.is_empty():
		sc.add_child(UI.label("$kage_there_no_clans_village$", 15, UI.MUTED))
	for c in cs:
		var r: Dictionary = CP.rec(vid, c)
		var rel := int(r["rel"])
		var col: Color = Color(0.45, 0.85, 0.45) if rel >= 30 else (Color(0.95, 0.8, 0.35) if rel >= -20 else Color(0.95, 0.35, 0.3))
		var card = UI.card(col)
		var cv = UI.vbox(6)
		card.add_child(cv)
		var tags := []
		if c == Kage.kage_clan(vid):
			tags.append("$kage_clan$")
		if r.get("seat", false):
			tags.append("konseyde")
		if r.get("watch", false):
			tags.append("$kage_under_anbu_watch$")
		if r.get("watch", false) and int(r.get("plot", 0)) == 1:
			tags.append("$kage_preparing_coup$")
		var CF = LazyFx.g("ClanFolk")
		var hd: Dictionary = CF.head(vid, c)
		cv.add_child(UI.label(Lang.tf("kage_clan_loyalty_population_ninja_power", {"clan": CP.cn(c), "rel": rel, "village": CP.pop(vid, c), "village2": CF.ninjas(vid, c).size() + CP.members(vid, c).size(), "village3": int(CP.power(vid, c)), "is_empty": ("  •  " + ", ".join(PackedStringArray(tags.map(func(x): return Lang.t(String(x)))))) if not tags.is_empty() else ""}), 17, col, HORIZONTAL_ALIGNMENT_LEFT, true))
		if not hd.is_empty():
			cv.add_child(UI.label(Lang.tf("kage_clan_head_age", {"pname": CF.pname(hd, c), "years": int(CF.years(hd))}), 14, UI.MUTED))
		_klan_ayrinti(cv, CP, vid, c, r)
		sc.add_child(card)


## Klan kartının ayrıntısı: bağlılık nereye gidiyor ve neden, köye verdiği, dostu / hasmı, son olanlar
static func _klan_ayrinti(cv: VBoxContainer, CP, vid: String, c: String, r: Dictionary) -> void:
	var rel := int(r["rel"])
	var hd: Array = CP.hedef(vid, c)
	var ned := []
	for s in hd[1]:
		ned.append("%s %+d" % [s[0], int(s[1])])
	var yon: String = Lang.tf("kage_loyalty_drifting_toward", {"n": int(hd[0])})
	cv.add_child(UI.label(yon + ("" if ned.is_empty() else "  (" + ", ".join(PackedStringArray(ned)) + ")"), 14, UI.GOOD if int(hd[0]) >= rel else UI.ACCENT))
	var pay: int = CP.pay(vid, c)
	if CP.kuskun(vid, c):
		cv.add_child(UI.label(Lang.t("$kage_turned_away_gives_no_ninja_squads$"), 14, UI.BAD))
	else:
		cv.add_child(UI.label(Lang.tf("kage_daily_dues_treasury_ryo", {"pay": _num(pay)}) if pay > 0 else Lang.t("$kage_pays_no_dues_treasury_because_resentful$"), 14, UI.TEXT if pay > 0 else UI.ACCENT))
	var dost := []
	var hasim := []
	for c2 in CP.clans_of(vid):
		if c2 == c:
			continue
		var t := int(CP.tie(vid, c, c2))
		if t >= 25:
			dost.append(CP.cn(c2))
		elif t <= -20:
			hasim.append(CP.cn(c2))
	if not dost.is_empty() or not hasim.is_empty():
		var p := []
		if not dost.is_empty():
			p.append(Lang.tf("kage_friends", {"dost": ", ".join(PackedStringArray(dost))}))
		if not hasim.is_empty():
			p.append(Lang.tf("kage_rivals", {"hasim": ", ".join(PackedStringArray(hasim))}))
		cv.add_child(UI.label("  •  ".join(PackedStringArray(p)), 14, UI.MUTED))
	for s in r.get("son", []):
		cv.add_child(UI.label(Lang.tf("kage_day_3", {"n": int(s[0]), "n2": int(s[1]), "x": String(s[2])}), 13, UI.GOOD if int(s[1]) > 0 else UI.BAD))


static func _tab_log(v: VBoxContainer) -> void:
	v.add_child(UI.header("$kage_record_book$", 18))
	var sc = Menus._scroll(v, 1100, 600)
	for line in Kage.st()["log"]:
		sc.add_child(UI.label(String(line), 15, UI.TEXT))
