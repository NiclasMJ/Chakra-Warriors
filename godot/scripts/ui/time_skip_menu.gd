extends RefCounted
## Zaman atlama ekranları (Esc > Zaman atla): 1) kurulum (süre, zamanın bölünmesi, ayrıntılar, beklenti) 2) atlarken saat + dünya
## konsolu 3) büyük olay sorusu 4) dönüş raporu. Simülasyon: core/time_skip.gd (TimeSkip). Seçiciler ◀ ▶ (CLAUDE.md kural 17).

const FILTERS := ["all", "me", "important", "news", "relation"]
const F_NAME := {"all": "$menus_all_2$", "me": "$timeskip_cat_me$", "important": "$menus_important$", "news": "$menus_news$", "relation": "$menus_relations$"}
const SHARE_NAME := {"train": "$timeskip_train$", "missions": "$timeskip_missions$", "family": "$timeskip_family$", "study": "$timeskip_study$"}
const SHARE_COL := {"train": Color(0.45, 0.8, 1.0), "missions": Color(1.0, 0.82, 0.35), "family": Color(1.0, 0.55, 0.75), "study": Color(0.6, 0.9, 0.55)}
const KIND_NAME := {"any": "$timeskip_kind_any$", "fight": "$timeskip_kind_fight$", "escort": "$timeskip_kind_escort$", "covert": "$timeskip_kind_covert$", "work": "$timeskip_kind_work$"}
const RISK_NAME := {"careful": "$timeskip_risk_careful$", "normal": "$timeskip_risk_normal$", "reckless": "$timeskip_risk_reckless$"}
const RISK_HINT := {"careful": "$timeskip_risk_careful_hint$", "normal": "$timeskip_risk_normal_hint$", "reckless": "$timeskip_risk_reckless_hint$"}
const WHY := {"done": "$timeskip_end_done$", "stop": "$timeskip_end_stop$", "jubi": "$timeskip_end_jubi$"}

static var bg: Control = null
static var mode := ""             # "setup" / "run" / "report"
static var main: Node = null
static var _scroll_y := 0
static var _filter := 0
static var _w := {}               # atlama ekranının canlı parçaları
static var _over: Control = null  # soru penceresi


static func U():
	return LazyFx.g("UI")


static func T():
	return LazyFx.g("TimeSkip")


static func open() -> bool:
	return is_instance_valid(bg) and not bg.is_queued_for_deletion()


static func escape() -> void:
	match mode:
		"setup": Menus.pause(main)
		"report": close_report()
		"run":
			if is_instance_valid(_over):
				if T().running() and T().cur.ask.is_empty():
					_resume_run()
			elif T().running():
				_confirm_stop()


## Süre yazısı: "3 ay", "2 yıl", "1.5 yıl", "2 yıl 4 ay"
static func span_text(y: float) -> String:
	var m := maxi(0, int(round(y * 12.0)))
	if m < 12:
		return Lang.f("timeskip_months", {"n": m})
	if m % 12 == 0:
		return Lang.f("timeskip_years", {"n": m / 12})
	return Lang.f("timeskip_years_months", {"n": m / 12, "m": m % 12})


# ====================================================================== 1) kurulum
static func setup(m: Node) -> void:
	main = m
	var keep := mode == "setup" and open()
	bg = Menus._full(0.6)
	mode = "setup"
	if Hud._region_tw != null and Hud._region_tw.is_valid():   # duraklatınca yarıda donan yer adı ekranın üstünde kalmasın
		Hud._region_tw.kill()
	Hud.region_lbl.modulate.a = 0.0
	if Interiors.inst:
		Interiors.inst.title_lbl.modulate.a = 0.0   # oda adı da öyle (odaya girer girmez duraklatınca)
	var c: Dictionary = T().config()
	var rw: int = Menus._set_frame(bg, "$timeskip_title$", "", Callable(), "")
	var side = U().vbox(8)
	side.position = Vector2(26, 130)
	side.custom_minimum_size = Vector2(rw - 52, 0)
	bg.add_child(side)
	side.add_child(U().label(String(Game.profile.get("name", "")), 26, U().TEXT))
	side.add_child(U().label(Lang.tf("timeskip_now", {"age": Aging.player_years(), "power": int(Game.profile.get("level", 1))}), 16, U().GOLD))
	var about = U().label("$timeskip_about$", 15, U().MUTED)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(rw - 52, 0)
	side.add_child(about)
	Menus._close_button(bg, func(): Menus.pause(main))
	var vs: Vector2 = bg.get_viewport_rect().size
	var fw := 420.0
	var body: VBoxContainer = _area(bg, Vector2(rw + 36, 30), Vector2(vs.x - rw - 36 - fw - 130, vs.y - 130))
	var sc: ScrollContainer = body.get_parent()
	body.add_theme_constant_override("separation", 14)
	sc.get_v_scroll_bar().value_changed.connect(func(v): _scroll_y = int(v))
	if not keep:
		_scroll_y = 0
	var y := _scroll_y
	(func():
		if is_instance_valid(sc):
			sc.scroll_vertical = y).call_deferred()
	var again := func(): setup(main)

	# --- süre
	var s1 = Menus._set_section(body, "hourglass", "$timeskip_how_long$")
	var ys: Array = T().YEARS
	_sel(s1, "$timeskip_duration$", ys.map(func(v): return Lang.t(span_text(v))), ys.find(float(c["years"])), func(i):
		c["years"] = ys[i]
		again.call())

	# --- zamanın bölünmesi
	var s2 = Menus._set_section(body, "chakra", "$timeskip_split$")
	for k in T().SHARES:
		var row = Menus._set_row(s2, SHARE_NAME[k], 210, 18, 50)
		var pb = U().bar(SHARE_COL[k], 150, 10)
		pb.max_value = 10
		pb.value = int(c[k])
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(U().spacer())
		row.add_child(pb)
		_arrows(row, "%d%%" % (int(c[k]) * 10), func(d): _give(c, k, d); again.call(), 90)
	var free: int = 10 - T().share_sum(c)
	_note(s2, Lang.tf("timeskip_free", {"n": free * 10}) if free > 0 else "$timeskip_all_planned$")

	# --- antrenman
	if int(c["train"]) > 0:
		var s3 = Menus._set_section(body, "shuriken", "$timeskip_training$")
		var ts: Array = T().trainables()
		for i in 3:
			if i > 0 and String(c["focus"][i - 1]) == "":
				break
			var ids: Array = [""] + ts.filter(func(x): return not x in (c["focus"] as Array).slice(0, i))
			_sel(s3, Lang.tf("timeskip_focus", {"n": i + 1}), ids.map(func(x): return Lang.t("$timeskip_balanced$" if i == 0 else "$timeskip_no_focus$") if x == "" else _skill_label(x)), maxi(0, ids.find(String(c["focus"][i]))), func(j):
				c["focus"][i] = ids[j]
				for q in range(i + 1, 3):
					if ids[j] == "" or c["focus"][q] == ids[j]:
						c["focus"][q] = ""
				again.call())
		_note(s3, "$timeskip_focus_hint$")
		var peer := int(T().partner())
		_note(s3, Lang.tf("timeskip_partner", {"n": peer}) if peer > 0 else "$timeskip_partner_none$")

	# --- görevler
	if int(c["missions"]) > 0:
		var s4 = Menus._set_section(body, "target", "$timeskip_missions$")
		var rs: Array = ["auto"] + T().ranks()
		_sel(s4, "$timeskip_rank$", rs.map(func(r): return Lang.tf("timeskip_rank_auto", {"rank": T().pick_rank(c)}) if r == "auto" else "%s-rank" % r), rs.find(String(c["rank"])), func(i):
			c["rank"] = rs[i]
			again.call())
		var ks: Array = T().kinds_for(String(c["rank"]))
		_sel(s4, "$timeskip_kind$", ks.map(func(k): return Lang.t(KIND_NAME[k])), maxi(0, ks.find(String(c["kind"]))), func(i):
			c["kind"] = ks[i]
			again.call())
		if PupilSquad.has_team():
			var sq: Dictionary = PupilSquad.data()
			_sel(s4, "$timeskip_squad$", [Lang.t("$timeskip_squad_comes$"), Lang.t("$timeskip_squad_stays$")], 0 if bool(sq.get("follow", true)) else 1, func(i):
				sq["follow"] = i == 0
				again.call())
			_note(s4, "$timeskip_squad_hint$")
		_note(s4, "$timeskip_missions_hint$")

	# --- yakınlar, jutsu
	if int(c["family"]) > 0:
		var s5 = Menus._set_section(body, "heart", "$timeskip_family$")
		var fs: Dictionary = LazyFx.g("Friends").all()
		var ids2: Array = [""] + T().close_ones()
		if ids2.size() == 1:
			_note(s5, "$timeskip_family_none$")
		else:
			_sel(s5, "$timeskip_family_who$", ids2.map(func(x): return Lang.t("$timeskip_family_all$") if x == "" else Lang.tf("timeskip_friend", {"who": Lang.who(fs[x]), "bond": int(fs[x].get("bond", 0))})), maxi(0, ids2.find(String(c["friend"]))), func(i):
				c["friend"] = ids2[i]
				again.call())
	if int(c["study"]) > 0:
		var s6 = Menus._set_section(body, "scroll", "$timeskip_study$")
		var js: Array = [""] + T().study_list()
		if js.size() == 1:
			_note(s6, "$timeskip_study_none$")
		else:
			_sel(s6, "$timeskip_study_what$", js.map(func(j): return Lang.t("$timeskip_study_any$") if j == "" else Lang.tf("timeskip_jutsu", {"jutsu": Data.jutsu[j]["name"], "ryo": T().study_cost(j)})), maxi(0, js.find(String(c["jutsu"]))), func(i):
				c["jutsu"] = js[i]
				again.call())
			_note(s6, Lang.tf("timeskip_study_hint", {"ryo": int(Game.profile.get("ryo", 0))}))

	# --- tutum
	if int(c["train"]) + int(c["missions"]) > 0:
		var s7 = Menus._set_section(body, "skull", "$timeskip_approach$")
		var ks2: Array = T().RISKS
		_sel(s7, "$timeskip_risk$", ks2.map(func(k): return Lang.t(RISK_NAME[k])), ks2.find(String(c["risk"])), func(i):
			c["risk"] = ks2[i]
			again.call())
		_note(s7, RISK_HINT[String(c["risk"])])

	_forecast(c, Vector2(vs.x - fw - 72, 100), fw)
	Menus._set_bottom(bg, rw, "$timeskip_back$", "", func(): Menus.pause(main), "$timeskip_start$", "hourglass", func():
		if T().blocked() == "" and T().start(main):
			run_screen())


static func _skill_label(k: String) -> String:
	return Lang.tf("timeskip_skill", {"skill": T().skill_name(k), "n": int(T().skill_value(k))})


## Payı değiştir: dolu iken artırınca en büyük öbür paydan alınır
static func _give(c: Dictionary, k: String, d: int) -> void:
	var v := int(c[k]) + d
	if v < 0 or v > 10:
		return
	c[k] = v
	while T().share_sum(c) > 10:
		var big := ""
		for x in T().SHARES:
			if x != k and int(c[x]) > 0 and (big == "" or int(c[x]) > int(c[big])):
				big = x
		c[big] = int(c[big]) - 1


static func _forecast(c: Dictionary, at: Vector2, w: float) -> void:
	var p = U().card(U().GOLD, 6, 22.0)
	p.position = at
	p.custom_minimum_size = Vector2(w, 0)
	bg.add_child(p)
	var v = U().vbox(9)
	p.add_child(v)
	var f: Dictionary = T().forecast(c)
	v.add_child(U().label("$timeskip_forecast$", 24, U().CREAM))
	_kv(v, "$timeskip_f_age$", Lang.tf("timeskip_arrow", {"a": "%.1f" % Aging.player_years(), "b": "%.1f" % float(f["age"])}))
	_kv(v, "$timeskip_f_power$", Lang.tf("timeskip_arrow", {"a": int(Game.profile.get("level", 1)), "b": int(f["power"])}), U().GOOD)
	for u in (f["up"] as Array).slice(0, 6):
		_kv(v, T().skill_name(u[0]), Lang.tf("timeskip_arrow", {"a": int(u[1]), "b": int(u[2])}), U().TEXT, 15)
	if int(c["missions"]) > 0:
		v.add_child(_line())
		_kv(v, "$timeskip_f_missions$", Lang.tf("timeskip_f_missions_n", {"n": maxi(0, int(round(f["missions"]))), "rank": f["rank"]}))
		_kv(v, "$timeskip_f_pace$", Lang.tf("timeskip_pace", {"n": float(f["pace"])}))
		_kv(v, "$timeskip_f_success$", "%d%%" % int(round(float(f["ok"]) * 100.0)))
		_kv(v, "$timeskip_f_ryo$", Lang.tf("timeskip_ryo", {"n": int(round(float(f["ryo"]) / 10.0)) * 10}), U().GOLD)
		_kv(v, "$timeskip_f_hurt$", "%d%%" % int(round(float(f["hurt"]) * 100.0)), U().BAD if float(f["hurt"]) > 0.5 else U().TEXT)
		if float(f["lose"]) >= 0.001:
			_kv(v, "$timeskip_f_lose$", "%.1f%%" % (float(f["lose"]) * 100.0), U().BAD)
	v.add_child(_line())
	var why: String = T().blocked()
	var note := "$timeskip_f_note$"
	if why != "":
		note = why
	elif float(f["years"]) < float(c["years"]) - 0.01:
		note = Lang.tf("timeskip_f_short", {"span": span_text(float(f["years"]))})
	var l = U().label(note, 15, U().BAD if note != "$timeskip_f_note$" else U().MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w - 44, 0)
	v.add_child(l)


# ---------------------------------------------------------------------- küçük parçalar
static func _area(parent: Control, at: Vector2, size: Vector2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.position = at
	sc.size = size
	sc.custom_minimum_size = size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var v = U().vbox(8)
	v.custom_minimum_size = Vector2(size.x - 16, 0)
	sc.add_child(v)
	return v


static func _sel(sec: VBoxContainer, title: String, labels: Array, idx: int, cb: Callable) -> void:
	var row = Menus._set_row(sec, title, 210, 18, 50)
	row.add_child(U().spacer())
	var n := labels.size()
	idx = clampi(idx, 0, n - 1)
	_arrows(row, String(labels[idx]), func(d): cb.call(posmod(idx + d, n)), 330)


static func _arrows(row: HBoxContainer, text: String, cb: Callable, w: float) -> void:
	row.add_child(Menus._arrow_btn("◀", func(): cb.call(-1)))
	var l = U().label(text, 17, U().CREAM, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.custom_minimum_size = Vector2(w, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	row.add_child(l)
	row.add_child(Menus._arrow_btn("▶", func(): cb.call(1)))


static func _note(sec: VBoxContainer, text: String) -> void:
	var l = U().label(text, 15, U().MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	sec.add_child(l)


static func _kv(v: VBoxContainer, k: String, val: String, col := Color(0.95, 0.93, 0.89), size := 17) -> void:
	var h = U().hbox(10)
	h.add_child(U().label(k, size, U().MUTED))
	h.add_child(U().spacer())
	h.add_child(U().label(val, size, col, HORIZONTAL_ALIGNMENT_RIGHT, true))
	v.add_child(h)


static func _line() -> ColorRect:
	var c := ColorRect.new()
	c.color = U().LINE
	c.custom_minimum_size = Vector2(0, 1)
	return c


# ====================================================================== 2) atlarken
## Saat: dış halka bütün atlamanın doluşu, ibre yılda bir tur
class Dial extends Control:
	var k := 0.0
	var hand := 0.0

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y) - 8.0
		var ui = LazyFx.g("UI")
		draw_circle(c, r, Color(0.03, 0.027, 0.025, 0.85))
		draw_arc(c, r, 0.0, TAU, 96, Color(1, 0.95, 0.88, 0.14), 9.0, true)
		if k > 0.001:
			draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * minf(k, 1.0), 96, ui.GOLD, 9.0, true)
		for i in 12:
			var d := Vector2.from_angle(TAU * i / 12.0)
			draw_line(c + d * (r - 24.0), c + d * (r - (14.0 if i % 3 else 10.0)), Color(ui.TEXT, 0.35 if i % 3 else 0.8), 2.0 if i % 3 else 3.0, true)
		var h := Vector2.from_angle(TAU * hand - PI * 0.5)
		draw_line(c - h * 12.0, c + h * (r - 34.0), ui.ACCENT, 4.0, true)
		draw_circle(c, 6.0, ui.ACCENT)


class Pulse extends Node:
	var t := 0.0

	func _process(dt: float) -> void:
		t -= dt
		LazyFx.g("TimeSkipMenu").refresh(t <= 0.0)
		if t <= 0.0:
			t = 0.12


static func run_screen() -> void:
	var s = T().cur
	main = s.main
	bg = Menus._full(0.75)
	mode = "run"
	_over = null
	_w = {}
	var vs: Vector2 = bg.get_viewport_rect().size
	var lw := 470.0
	var left = U().vbox(12)
	left.position = Vector2(50, 34)
	left.custom_minimum_size = Vector2(lw, 0)
	bg.add_child(left)
	var top = U().hbox(22)
	left.add_child(top)
	var dial := Dial.new()
	dial.custom_minimum_size = Vector2(190, 190)
	top.add_child(dial)
	var tv = U().vbox(4)
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(tv)
	tv.add_child(U().label("$timeskip_running$", 15, U().ACCENT, HORIZONTAL_ALIGNMENT_LEFT, true))
	_w["span"] = U().label("", 30, U().CREAM)
	_w["of"] = U().label("", 16, U().MUTED)
	_w["age"] = U().label("", 18, U().GOLD)
	for k in ["span", "of", "age"]:
		tv.add_child(_w[k])
	var pb = U().bar(U().GOLD, lw, 14)
	pb.max_value = 1.0
	pb.step = 0.0
	left.add_child(pb)
	_w["dial"] = dial
	_w["bar"] = pb
	left.add_child(_card_title("$timeskip_doing$"))
	var dc = U().card()
	dc.custom_minimum_size = Vector2(lw, 190)
	left.add_child(dc)
	_w["doing"] = U().vbox(8)
	dc.add_child(_w["doing"])
	left.add_child(_card_title("$timeskip_so_far$"))
	var gc = U().card()
	gc.custom_minimum_size = Vector2(lw, 0)
	left.add_child(gc)
	_w["gains"] = U().vbox(5)
	gc.add_child(_w["gains"])

	# --- dünya konsolu
	var x := 50.0 + lw + 34.0
	var cp = U().card(Color(0, 0, 0, 0), 6, 16.0)
	cp.position = Vector2(x, 34)
	cp.size = Vector2(vs.x - x - 50, vs.y - 140)
	cp.custom_minimum_size = cp.size
	bg.add_child(cp)
	var cv = U().vbox(8)
	cp.add_child(cv)
	var ch = U().hbox(10)
	cv.add_child(ch)
	var ct = U().label("$timeskip_console$", 24, U().CREAM)
	ct.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(ct)
	ch.add_child(Menus._arrow_btn("◀", func(): _set_filter(-1)))
	_w["flt"] = U().label("", 16, U().GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
	_w["flt"].custom_minimum_size = Vector2(150, 0)
	_w["flt"].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ch.add_child(_w["flt"])
	ch.add_child(Menus._arrow_btn("▶", func(): _set_filter(1)))
	var con := RichTextLabel.new()
	con.bbcode_enabled = true
	con.scroll_following = true
	con.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # satırlar eklenirken çevrildi
	con.size_flags_vertical = Control.SIZE_EXPAND_FILL
	con.add_theme_font_override("normal_font", U().font(false))
	con.add_theme_font_override("bold_font", U().font(true))
	con.add_theme_font_size_override("normal_font_size", 16)
	con.add_theme_font_size_override("bold_font_size", 16)
	con.add_theme_constant_override("line_separation", 5)
	cv.add_child(con)
	_w["con"] = con
	_set_filter(0)

	# --- alt düğmeler
	var bot = U().hbox(14)
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_left = 50; bot.offset_right = -50; bot.offset_top = -80; bot.offset_bottom = -24
	bg.add_child(bot)
	var sl = U().label("$timeskip_speed$", 16, U().MUTED)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bot.add_child(sl)
	bot.add_child(Menus._arrow_btn("◀", func(): _speed(-1)))
	_w["speed"] = U().label("", 18, U().CREAM, HORIZONTAL_ALIGNMENT_CENTER, true)
	_w["speed"].custom_minimum_size = Vector2(60, 0)
	_w["speed"].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bot.add_child(_w["speed"])
	bot.add_child(Menus._arrow_btn("▶", func(): _speed(1)))
	bot.add_child(U().spacer())
	_w["pause"] = U().button("$timeskip_pause$", func():
		if T().running():
			T().cur.paused = not T().cur.paused
			refresh(true), 220, "hourglass")
	bot.add_child(_w["pause"])
	bot.add_child(U().primary("$timeskip_stop$", func():
		if T().running():
			T().cur.finish("stop"), 260, "close"))
	var pulse := Pulse.new()
	pulse.process_mode = Node.PROCESS_MODE_ALWAYS
	bg.add_child(pulse)
	refresh(true)
	if s != null and not s.ask.is_empty():
		show_ask()


static func _card_title(t: String) -> Label:
	return U().label(t, 17, U().GOLD, HORIZONTAL_ALIGNMENT_LEFT, true)


static func _speed(d: int) -> void:
	if T().running():
		T().cur.speed_i = clampi(int(T().cur.speed_i) + d, 0, T().SPEEDS.size() - 1)
		refresh(true)


static func refresh(texts: bool) -> void:
	if not T().running() or mode != "run" or not open():
		return
	var s = T().cur
	var k := clampf(s.elapsed / maxf(s.total, 1.0), 0.0, 1.0)
	_w["dial"].k = k
	_w["dial"].hand = fmod(s.elapsed / Aging.YEAR, 1.0)
	_w["dial"].queue_redraw()
	_w["bar"].value = k
	if not texts:
		return
	_w["span"].text = Lang.t(span_text(s.elapsed / Aging.YEAR))
	_w["of"].text = Lang.tf("timeskip_of", {"span": span_text(s.total / Aging.YEAR), "n": int(k * 100.0)})
	_w["age"].text = Lang.tf("timeskip_now", {"age": Aging.player_years(), "power": int(Game.profile.get("level", 1))})
	_w["speed"].text = "%d×" % int(T().SPEEDS[s.speed_i])
	_w["pause"].text = "$timeskip_go$" if s.paused else "$timeskip_pause$"
	_fill_doing(s)
	var g: VBoxContainer = _w["gains"]
	for c in g.get_children():
		c.queue_free()
	_kv(g, "$timeskip_f_power$", Lang.tf("timeskip_arrow", {"a": int(s._before["power"]), "b": int(Game.profile.get("level", 1))}), U().GOOD)
	_kv(g, "$timeskip_f_missions$", Lang.tf("timeskip_done_failed", {"n": s.missions_done(), "m": int(s.stats["failed"])}))
	_kv(g, "$timeskip_f_ryo$", Lang.tf("timeskip_ryo", {"n": int(s.stats["ryo"])}), U().GOLD)
	for u in s.growth().slice(0, 4):
		_kv(g, u[0], Lang.tf("timeskip_arrow", {"a": "%.1f" % u[1], "b": "%.1f" % u[2]}), U().TEXT, 15)


static func _fill_doing(s) -> void:
	var v: VBoxContainer = _w["doing"]
	for c in v.get_children():
		c.queue_free()
	var d: Dictionary = s.doing
	var any := false
	if d.has("hurt"):
		_doing_row(v, "$timeskip_d_hurt$", Lang.tf("timeskip_d_weeks", {"n": maxi(1, int(ceil(float(d["hurt"]) / Aging.YEAR * 52.0)))}), -1.0, U().BAD)
		return
	if d.has("train"):
		any = true
		_doing_row(v, "$timeskip_train$", ", ".join(PackedStringArray((d["train"] as Array).map(func(k): return Lang.t(T().skill_name(k))))), -1.0, SHARE_COL["train"])
	if d.has("mission") and not (d["mission"] as Dictionary).is_empty():
		any = true
		var m: Dictionary = d["mission"]
		if m.get("quick", false):   # günler süren görevler: ad ve çubuk titremesin, tempo yazsın
			_doing_row(v, Lang.tf("timeskip_d_mission", {"rank": m["r"]}), Lang.tf("timeskip_pace", {"n": float(m["pace"])}), -1.0, SHARE_COL["missions"])
		else:
			_doing_row(v, Lang.tf("timeskip_d_mission", {"rank": m["r"]}), Lang.t(String(m["t"])), 1.0 - float(m["left"]) / float(m["dur"]), SHARE_COL["missions"])
	elif d.has("wait"):
		any = true
		_doing_row(v, "$timeskip_missions$", "$timeskip_d_wait$", -1.0, U().BAD)
	if d.has("study") and not (d["study"] as Dictionary).is_empty():
		any = true
		var st: Dictionary = d["study"]
		_doing_row(v, "$timeskip_study$", Lang.t(String(Data.jutsu[st["id"]]["name"])), 1.0 - float(st["left"]) / float(st["dur"]), SHARE_COL["study"])
	if not any:
		v.add_child(U().label("$timeskip_d_nothing$", 16, U().MUTED))


static func _doing_row(v: VBoxContainer, k: String, t: String, p: float, col: Color) -> void:
	v.add_child(U().label(k, 14, col, HORIZONTAL_ALIGNMENT_LEFT, true))
	var l = U().label(t, 16)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size = Vector2(430, 0)
	v.add_child(l)
	if p >= 0.0:
		var b = U().bar(col, 430, 5)
		b.max_value = 1.0
		b.step = 0.0
		b.value = p
		v.add_child(b)


# ---------------------------------------------------------------------- konsol
static func _set_filter(d: int) -> void:
	_filter = posmod(_filter + d, FILTERS.size())
	_w["flt"].text = F_NAME[FILTERS[_filter]]
	var con: RichTextLabel = _w["con"]
	con.clear()
	var ls: Array = T().cur.lines if T().cur != null and is_instance_valid(T().cur) else []
	for e in ls.filter(_fits).slice(-500):
		_print(con, e)


static func _fits(e: Dictionary) -> bool:
	var f: String = FILTERS[_filter]
	return f == "all" or f == String(e["cat"])


static func console_add(e: Dictionary) -> void:
	if mode != "run" or not open() or not is_instance_valid(_w.get("con")) or not _fits(e):
		return
	var con: RichTextLabel = _w["con"]
	_print(con, e)
	if con.get_paragraph_count() > 600:
		con.remove_paragraph(0)


static func _print(con: RichTextLabel, e: Dictionary) -> void:
	var NL = LazyFx.g("NotifyLog")
	var m := int(float(e["at"]) / Aging.YEAR * 12.0)
	var cat := String(e["cat"])
	var col: Color = SHARE_COL["train"] if cat == "me" else NL.CAT_COL.get(cat, U().MUTED)
	var nm := Lang.t("$timeskip_cat_me$" if cat == "me" else String(NL.CAT_NAME.get(cat, "$menus_system$")))
	var txt := String(e["text"])
	if cat == "news" and txt.begins_with(Lang.t("$menus_news$") + ":"):
		txt = txt.substr(txt.find(":") + 1).strip_edges()   # tür etiketi zaten "Haber"
	txt = txt.replace("[", "[lb]")
	if cat in ["me", "important"]:
		txt = "[color=#%s]%s[/color]" % [(e["col"] as Color).to_html(false), txt]
	con.append_text("[color=#8a857c]%s[/color]  [b][color=#%s]%s[/color][/b]  %s\n" % [Lang.tf("timeskip_stamp", {"y": m / 12 + 1, "m": m % 12 + 1}), col.to_html(false), nm, txt])


# ====================================================================== 3) soru penceresi
static func _popup(title: String, text: String, buttons: Array) -> void:
	if is_instance_valid(_over):
		_over.queue_free()
	_over = ColorRect.new()
	(_over as ColorRect).color = Color(0, 0, 0, 0.6)
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(_over)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.add_child(cc)
	var p = U().panel()
	p.add_theme_stylebox_override("panel", U().ink_panel(0.97, 34))
	cc.add_child(p)
	var v = U().vbox(14)
	v.custom_minimum_size = Vector2(620, 0)
	p.add_child(v)
	for q in [[title, 28, U().CREAM], [text, 18, U().TEXT]]:
		var l = U().label(Lang.t(q[0]), q[1], q[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(620, 0)
		v.add_child(l)
	v.add_child(U().spacer(0, 6, false))
	var h = U().hbox(16)
	v.add_child(h)
	for i in buttons.size():
		var b = U().primary(buttons[i][0], buttons[i][1], 300) if i == 0 else U().button(buttons[i][0], buttons[i][1], 300)
		h.add_child(b)
	U().pop_in(p)


static func show_ask() -> void:
	if not T().running() or T().cur.ask.is_empty():
		return
	if mode != "run" or not open():
		run_screen()
		return
	var a: Dictionary = T().cur.ask
	Sfx.play("click")
	var choice: bool = a["kind"] == "choice"
	_popup(a["title"], a["text"], [["$timeskip_ans_decide$" if choice else ("$timeskip_ans_fight$" if a["kind"] in ["attack", "coup"] else "$timeskip_ans_stop$"), func(): _answer(true)],
		["$timeskip_ans_pass$" if choice else "$timeskip_ans_go$", func(): _answer(false)]])


static func _answer(stop: bool) -> void:
	if is_instance_valid(_over):
		_over.queue_free()
	_over = null
	if T().running():
		T().cur.answer(stop)


static func _confirm_stop() -> void:
	T().cur.paused = true
	_popup("$timeskip_confirm$", "$timeskip_confirm_text$", [["$timeskip_ans_stop$", func():
		_over = null
		T().cur.finish("stop")], ["$timeskip_ans_go$", _resume_run]])


static func _resume_run() -> void:
	if is_instance_valid(_over):
		_over.queue_free()
	_over = null
	if T().running():
		T().cur.paused = false


# ====================================================================== 4) dönüş raporu
static func report(s, why: String) -> void:
	var st: Dictionary = s.stats
	bg = Menus._full(0.75)
	mode = "report"
	_over = null
	var vs: Vector2 = bg.get_viewport_rect().size
	var head = U().vbox(4)
	head.position = Vector2(70, 40)
	bg.add_child(head)
	head.add_child(U().label(Lang.tf("timeskip_report", {"span": span_text(s.elapsed / Aging.YEAR)}), 42, U().CREAM))
	head.add_child(U().label(WHY.get(why, "$timeskip_end_done$"), 18, U().GOLD))
	var cw := (vs.x - 140.0 - 60.0) / 3.0
	var cols := []
	for i in 3:
		var c = U().card(Color(0, 0, 0, 0), 6, 22.0)
		c.position = Vector2(70 + i * (cw + 30), 150)
		c.custom_minimum_size = Vector2(cw, 0)
		bg.add_child(c)
		var v = U().vbox(9)
		c.add_child(v)
		cols.append(v)
	# --- sen
	var a: VBoxContainer = cols[0]
	a.add_child(U().label("$timeskip_r_you$", 24, U().CREAM))
	_kv(a, "$timeskip_f_age$", Lang.tf("timeskip_arrow", {"a": "%.1f" % float(s._before["age"]), "b": "%.1f" % Aging.player_years()}))
	_kv(a, "$timeskip_f_power$", Lang.tf("timeskip_arrow", {"a": int(s._before["power"]), "b": int(Game.profile.get("level", 1))}), U().GOOD)
	a.add_child(_line())
	var gr: Array = s.growth()
	if gr.is_empty():
		_note(a, "$timeskip_r_no_growth$")
	for u in gr.slice(0, 11):
		_kv(a, u[0], Lang.tf("timeskip_arrow", {"a": "%.1f" % u[1], "b": "%.1f" % u[2]}), U().TEXT, 16)
	# --- işlerin
	var b: VBoxContainer = cols[1]
	b.add_child(U().label("$timeskip_r_deeds$", 24, U().CREAM))
	for r in ["D", "C", "B", "A", "S"]:
		if int(st["done"].get(r, 0)) > 0:
			_kv(b, Lang.tf("timeskip_r_rank", {"rank": r}), str(int(st["done"][r])))
	_kv(b, "$timeskip_r_failed$", str(int(st["failed"])))
	_kv(b, "$timeskip_f_ryo$", Lang.tf("timeskip_ryo", {"n": int(st["ryo"])}), U().GOLD)
	b.add_child(_line())
	_kv(b, "$timeskip_r_wounds$", str(int(st["wounds"])))
	_kv(b, "$timeskip_r_broken$", str(int(st["broken"])))
	for x in st["lost"]:
		_kv(b, "$timeskip_r_lost$", Lang.t(x), U().BAD)
	b.add_child(_line())
	_kv(b, "$timeskip_r_bond$", "+%d" % int(st["bond"]))
	var grads := 0
	for id in st["pupils"]:   # genin takımın: şimdiki üç öğrenci ve chūnin olanların sayısı
		var f: Dictionary = LazyFx.g("Friends").all().get(id, {})
		if int(f.get("rank", 0)) >= 1:
			grads += 1
		elif PupilSquad._in_team(f):
			_kv(b, Lang.tf("timeskip_r_pupil", {"who": Lang.who(f)}), Lang.tf("timeskip_r_pupil_power", {"a": int(st["pupils"][id]), "b": int(f["pupil_lv"])}), U().GOOD, 16)
	if grads > 0:
		_kv(b, "$timeskip_r_chunin$", str(grads), U().GOOD, 16)
	for x in (st["jutsu"] as Array).slice(0, 6):
		_kv(b, "$timeskip_r_jutsu$", Lang.t(String(x)), Color(0.5, 0.85, 1.0), 16)
	for x in (st["gear"] as Array).slice(0, 5):
		_kv(b, "$timeskip_r_gear$", Lang.t(String(x)), U().GOOD, 16)
	# --- dünya
	var w: VBoxContainer = cols[2]
	w.add_child(U().label("$timeskip_r_world$", 24, U().CREAM))
	var n0 := w.get_child_count()
	var nr: String = T().next_rank_ready()
	if nr != "":
		_note_col(w, Lang.tf("timeskip_r_promotion", {"rank": nr}), U().GOLD)
	for x in st["births"]:
		_note_col(w, Lang.tf("timeskip_r_birth", {"who": x}), U().GOOD)
	for x in (st["deaths"] as Array).slice(0, 6):
		_note_col(w, Lang.tf("timeskip_r_death", {"who": x}), U().BAD)
	for v in st["wars"]:
		_note_col(w, Lang.tf("timeskip_r_war", {"foe": WorldPeople.vname(v)}), U().BAD)
	for v in s.new_kages():
		_note_col(w, Lang.tf("timeskip_r_kage", {"who": Kage.kage_name(v)}), U().TEXT)
	if w.get_child_count() == n0:
		_note(w, "$timeskip_r_quiet$")
	_note(w, "$timeskip_r_log$")
	var bot = U().hbox(12)
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_left = 70; bot.offset_right = -70; bot.offset_top = -84; bot.offset_bottom = -28
	bg.add_child(bot)
	bot.add_child(U().spacer())
	bot.add_child(U().primary("$timeskip_r_continue$", close_report, 320, "play"))


static func _note_col(v: VBoxContainer, text: String, col: Color) -> void:
	var l = U().label(text, 17, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	v.add_child(l)


static func close_report() -> void:
	mode = ""
	bg = null
	main.resume()
	var todo: Array = T().after
	T().after = []
	for cb in todo:   # ertelenen konuşma ve chakra doğası seçimi sırayla
		await main.get_tree().create_timer(0.4).timeout
		(cb as Callable).call()
		while Hud.dialog_open():
			await main.get_tree().process_frame
