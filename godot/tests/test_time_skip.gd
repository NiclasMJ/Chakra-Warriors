extends Node
## Zaman atlama (Esc > Zaman atla). PART=ui: ekranlar + 1 yıllık atlama (TSLANG=en/tr) · PART=events: sorular, durdurma, engeller, yaralanma,
## saat damgaları · PART=rules: 0.702 kuralları (rakip, dükkân, klan aidatı, açlık, Akatsuki lideri) · PART=long: YRS yıl, kare süresi ve gelişim ölçümü. Deneme yuvası 97, sonda silinir.
var main: Node
var fails := 0
var step := ""
var TS


func ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
	print("%s %s" % ["GECTI" if cond else "KALDI", what])


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func shot(n: String) -> void:
	await frames(3)
	await main.shot("ts_" + n)


func leftovers() -> Array:
	var out := []
	var rx := RegEx.create_from_string("[çğışÇĞİŞ]")
	for l in Hud.dialog_layer.find_children("*", "", true, false):
		if (l is Label or l is Button or l is RichTextLabel) and l.is_visible_in_tree() and not l.is_queued_for_deletion():
			var t: String = l.get_parsed_text() if l is RichTextLabel else (l.tr(l.text) if l.auto_translate_mode != Node.AUTO_TRANSLATE_MODE_DISABLED else l.text)
			for ln in t.split("\n"):
				if (Lang.inst.locale == "en" and rx.search(ln)) or ln.contains("$") or ln.contains("\uE000") or ln.contains("timeskip_"):
					out.append(ln.left(200))
	return out


func esc() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	var r := e.duplicate()
	r.pressed = false
	Input.parse_input_event(r)
	await frames(2)


var watch := Callable()


## Atlama bitene dek: soruları "devam" ile geç, en uzun kareyi ölç
func ride(limit := 60.0, stop_at := 1e18) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var asks := []
	var ft := []
	var last := Time.get_ticks_usec()
	while TS.running() and Time.get_ticks_msec() - t0 < limit * 1000.0:
		await get_tree().process_frame
		if watch.is_valid():
			watch.call()
		var n := Time.get_ticks_usec()
		ft.append((n - last) / 1000.0)
		last = n
		if TS.running() and not TS.cur.ask.is_empty():
			asks.append(TS.cur.ask["kind"] + ": " + Lang.t(TS.cur.ask["title"]))
			LazyFx.g("TimeSkipMenu")._answer(false)
		if TS.running() and TS.cur.elapsed >= stop_at:
			break
	ft.sort()
	return {"sec": (Time.get_ticks_msec() - t0) / 1000.0, "asks": asks, "p50": ft[ft.size() / 2], "p95": ft[int(ft.size() * 0.95)], "p99": ft[int(ft.size() * 0.99)], "max": ft[-1]}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var lang := OS.get_environment("TSLANG") if OS.get_environment("TSLANG") != "" else "en"
	Lang.apply(lang)
	await frames(2)
	main.creator_state = {"slot": 97, "name": "Ren", "gender": "m", "clan": "none", "element": "katon", "village": "kiri", "hair_style": "diken", "hair": Color(0.8, 0.8, 0.85), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	Hud.close_dialog()
	TS = LazyFx.g("TimeSkip")
	# betik hatası testi yarıda keserse sınıra dek bekleme
	get_tree().create_timer(float(OS.get_environment("CUT")) if OS.get_environment("CUT") != "" else 80.0).timeout.connect(func():
		print("KALDI yarıda kesildi: " + step)
		Game.remove_meta("time_skip")
		Game.delete_slot(97)
		get_tree().quit())
	await get_tree().create_timer(2.0).timeout
	print("SURE hazir %.1f sn" % (Time.get_ticks_msec() / 1000.0))
	ok(TS.blocked() == "$timeskip_block_academy$", "mezun olmadan kapalı: " + TS.blocked())
	var p: Dictionary = Game.profile
	p["story"] = 4
	p["rank"] = 1
	p["ryo"] = 1500
	if not p.has("mastery"):
		p["mastery"] = {}
	for k in ["ninjutsu", "taijutsu", "chakra", "dayaniklilik"]:
		p["mastery"][k] = 14.0
	Mastery.refresh_level(p)
	for part in (OS.get_environment("PART") if OS.get_environment("PART") != "" else "ui").split(","):
		step = part
		await call(part)
	Game.remove_meta("time_skip")
	Game.delete_slot(97)
	print("SONUC %d hata, %.1f sn" % [fails, Time.get_ticks_msec() / 1000.0])
	get_tree().quit()


func ui() -> void:
	var M = LazyFx.g("TimeSkipMenu")
	await esc()
	ok(Game.paused and Hud.dialog_open(), "Esc duraklatma menüsünü açar")
	await get_tree().create_timer(0.5).timeout
	await shot("1_pause")
	M.setup(main)
	await get_tree().create_timer(0.3).timeout
	await shot("2_setup")
	ok(TS.blocked() == "", "mezun genin atlayabilir: " + TS.blocked())
	ok(not "senjutsu" in TS.trainables(), "Senjutsu açılmadan listede yok: " + str(TS.trainables()))
	ok(leftovers().is_empty(), "kurulum yazıları tam: " + str(leftovers()))
	await esc()
	ok(Game.paused and not M.open() or M.mode != "setup" or Hud.dialog_open(), "Esc kurulumdan duraklatma menüsüne döner")
	M.setup(main)
	await frames(2)
	var f: Dictionary = TS.forecast(TS.config())
	var age0 := Aging.player_years()
	var clk0 := Aging.clock()
	ok(TS.start(main), "atlama başladı")
	M.run_screen()
	TS.cur.speed_i = 1
	var r := await ride(40.0, Aging.YEAR * 0.55)
	await shot("3_run")
	ok(leftovers().is_empty(), "atlama ekranı yazıları tam: " + str(leftovers()))
	await esc()
	ok(TS.running() and TS.cur.paused and Game.paused, "Esc atlamayı durdurup sorar, oyuna düşmez")
	await get_tree().create_timer(0.3).timeout
	await shot("4_confirm")
	await esc()
	ok(TS.running() and not TS.cur.paused, "ikinci Esc sürdürür")
	TS.cur._ask("attack", Lang.f("timeskip_ask_attack", {"village": "Kirigakure"}), Lang.f("timeskip_ask_attack_text", {"who": "Zabuza", "power": 140, "village": "Kirigakure"}))
	await frames(4)
	await get_tree().create_timer(0.3).timeout
	await shot("5_ask")
	M._answer(false)
	TS.cur.speed_i = 2
	var st: Dictionary = TS.cur.stats
	var ln: Array = TS.cur.lines
	var r2 := await ride(40.0)
	ok(not TS.running(), "atlama bitti")
	ok(absf(Aging.clock() - clk0 - Aging.YEAR) < 1.0, "saat 1 yıl ilerledi: %.0f" % (Aging.clock() - clk0))
	ok(absf(Aging.player_years() - age0 - 1.0) < 0.02, "yaş 1 yıl arttı: %.2f" % (Aging.player_years() - age0))
	await get_tree().create_timer(0.4).timeout
	await shot("6_report")
	ok(leftovers().is_empty(), "rapor yazıları tam: " + str(leftovers()))
	print("BEKLENTI ", f)
	print("SONUC istatistik ", st, " Güç ", p_lv())
	print("KARE ", r, " | ", r2)
	for l in ln:
		print("KONSOL %4d [%s] %s" % [int(l["at"]), l["cat"], l["text"]])
	await esc()
	await frames(5)
	ok(not Game.paused and not M.open(), "rapor kapanınca oyun sürer")
	await get_tree().create_timer(1.0).timeout
	Hud.show_game_hud(true)
	await shot("7_game")


func p_lv() -> int:
	return int(Game.profile["level"])


func _go(cfg: Dictionary) -> void:
	main._pause()
	var c: Dictionary = TS.config()
	c.merge(cfg, true)
	ok(TS.start(main), "başladı " + str(cfg))
	LazyFx.g("TimeSkipMenu").run_screen()
	TS.cur.speed_i = 2


func events() -> void:
	var M = LazyFx.g("TimeSkipMenu")
	var p: Dictionary = Game.profile
	var now := Time.get_unix_time_from_system()
	# --- saat damgası: çocuk 1 yıl büyür
	p["children"] = [{"name": "Aoi", "gender": "f", "born": now - 100.0, "clans": [], "seed": 1600000000}]
	_go({"years": 1.0, "train": 0, "missions": 10, "family": 0, "study": 0, "rank": "C", "kind": "fight", "risk": "reckless"})
	# --- köye saldırı sorulur; "dur" -> plan 3 dk sonraya, oyuna dönünce yaşanır
	var foe: Dictionary = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and String(q["village"]) != "kiri")[0]
	WorldAssault.D()["plan"] = {"who": foe["id"], "vid": "kiri", "why": "", "kind": "", "at": Aging.clock() + 200.0}
	var saw := ""
	var t0 := Time.get_ticks_msec()
	while TS.running() and Time.get_ticks_msec() - t0 < 25000:
		await get_tree().process_frame
		if not TS.cur.ask.is_empty():
			saw = TS.cur.ask["kind"]
			if saw == "attack":
				break
			M._answer(false)
	ok(saw == "attack", "saldırı sorusu geldi: " + saw)
	var e0: float = TS.cur.elapsed
	await get_tree().create_timer(0.5).timeout
	ok(TS.cur.elapsed == e0, "soru beklerken zaman akmaz")
	M._answer(true)
	ok(not TS.running() and M.mode == "report", "dur: rapor açıldı")
	M.close_report()
	await get_tree().create_timer(0.8).timeout
	var pl: Dictionary = WorldAssault.D()["plan"]
	ok(not pl.is_empty() and not pl.has("asked") and float(pl["at"]) - Aging.clock() > 170.0, "saldırı 3 dakika sonraya kaldı")
	ok(p["children"][0]["seed"] == 1600000000, "tohum sayısı kaymadı")
	ok(absf((now - float(p["children"][0]["born"])) - 100.0 - e0) < 40.0, "çocuğun doğumu geçen süre kadar geriledi: %.0f / %.0f" % [now - float(p["children"][0]["born"]) - 100.0, e0])
	WorldAssault.D()["plan"] = {}
	# --- karar isteyen konuşma: dur -> oyunda açılır
	_go({"years": 1.0})
	await ride(10.0, 60.0)
	var picked := [0]
	Hud.dialog("Mizukage", "Take a team?", [{"label": "Yes", "cb": func(): picked[0] = 1}])
	await frames(3)
	while TS.running() and TS.cur.ask.get("kind", "") != "choice":
		if not TS.cur.ask.is_empty():
			M._answer(false)
		await frames(1)
	ok(true, "karar sorusu geldi")
	M._answer(true)
	M.close_report()
	await get_tree().create_timer(1.0).timeout
	ok(Hud.dialog_open() and Hud.last_dialog == "Take a team?", "karar oyunda soruluyor")
	Hud.close_dialog()
	await get_tree().create_timer(0.6).timeout
	# --- yaralanma / uzuv kaybı / ölümsüzlük
	_go({"years": 6.0})
	var s = TS.cur
	s.paused = true
	s._resolve({"r": "C", "k": "fight", "t": "x"})
	var n := {"wound": 0, "broken": 0, "fail": 0, "lost": 0}
	for i in 3000:
		p["limbs"] = {}
		s._hurt = 0.0
		s._lost = false
		var b0: int = s.stats["broken"]
		var w0: int = s.stats["wounds"]
		var l0: int = (s.stats["lost"] as Array).size()
		s._resolve({"r": "S" if i >= 1500 else "C", "k": "fight", "t": "x"})
		if i >= 1500:
			n["lost"] += (s.stats["lost"] as Array).size() - l0
		else:
			n["broken"] += s.stats["broken"] - b0
			n["wound"] += s.stats["wounds"] - w0
	print("ORAN C (1500): ", n, " odds C ", TS.odds("C", "fight", "reckless"), " odds S ", TS.odds("S", "fight", "reckless"))
	ok(n["lost"] > 0 and n["broken"] > 0 and n["wound"] > 0, "yara, kırık ve nadir uzuv kaybı oluyor")
	ok(not Game.player.is_dead(), "ölmedi")
	p["limbs"] = {"arm_l": {"s": "broken", "t": 900.0}}
	s._asks.clear()
	s.ask = {}
	s._hurt = 0.0
	s._mis = {}
	s.paused = false
	var at0: float = s.elapsed
	while TS.running() and p["limbs"].has("arm_l") and s.elapsed < at0 + 1200.0:
		await frames(1)
		if not s.ask.is_empty():
			M._answer(false)
	ok(absf(s.elapsed - at0 - 900.0) < 30.0 or not TS.running(), "kırık 900 sn'de kaynadı: %.0f" % (s.elapsed - at0))
	M._confirm_stop()
	s.finish("stop")
	M.close_report()
	await get_tree().create_timer(0.8).timeout
	Hud.close_dialog()
	# --- ömür sonu
	Aging.set_years(p, Aging.lifespan() - 4.0)
	ok(TS.years_left() < 1.1 and float(TS.forecast({"years": 6.0, "train": 5, "missions": 3, "family": 0, "study": 0, "focus": ["", "", ""], "rank": "auto", "kind": "any", "risk": "normal"})["years"]) < 1.1, "ömrün sonuna doğru atlama kısalır")
	Aging.set_years(p, Aging.lifespan() - 2.0)
	ok(TS.blocked() == "$timeskip_block_old$", "son yıllarda kapalı")


func long() -> void:
	var y := float(OS.get_environment("YRS")) if OS.get_environment("YRS") != "" else 3.0
	var c0: Dictionary = TS.config()
	c0.merge({"years": y, "train": 10, "missions": 0, "family": 0, "study": 0}, true)
	print("BEKLENTI ", TS.forecast(c0))
	_go({"years": y})
	var r := await ride(110.0)
	print("LONG yıl %.2f Güç %d " % [y, p_lv()], r, " kişi ", WorldPeople.all().size())
	ok(not TS.running(), "bitti")


## Türkçe ekranlar + kurulumun alt yarısı
func tr_ui() -> void:
	var M = LazyFx.g("TimeSkipMenu")
	Lang.apply("tr")
	var c: Dictionary = TS.config()
	c.merge({"years": 0.5, "train": 5, "missions": 3, "family": 1, "study": 1, "focus": ["el:katon", "taijutsu", ""], "risk": "reckless"}, true)
	main._pause()
	M.setup(main)
	await get_tree().create_timer(0.4).timeout
	await shot("tr_setup")
	for sc in M.bg.find_children("*", "ScrollContainer", true, false):
		sc.scroll_vertical = 9999
	await shot("tr_setup2")
	ok(TS.start(main), "tr başladı")
	M.run_screen()
	TS.cur.speed_i = 2
	await ride(20.0, 900.0)
	await shot("tr_run")
	ok(leftovers().is_empty(), "tr yazılar: " + str(leftovers()))
	await ride(20.0)
	await get_tree().create_timer(0.4).timeout
	await shot("tr_report")
	M.close_report()
	await get_tree().create_timer(0.8).timeout
	Lang.apply("en")


## Kage ve kaçak: aynı akış hatasız sürer
func roles() -> void:
	var M = LazyFx.g("TimeSkipMenu")
	var p: Dictionary = Game.profile
	for k in ["ninjutsu", "taijutsu", "chakra", "dayaniklilik"]:
		p["mastery"][k] = 280.0
	Mastery.refresh_level(p)
	Kage._inaug_grant()
	Hud.close_dialog()
	await get_tree().create_timer(0.5).timeout
	ok(Kage.is_kage(), "Kage oldu")
	var d0 := int(Kage.st().get("day", 0))
	_go({"years": 1.0, "train": 3, "missions": 5, "family": 1, "study": 1, "rank": "auto", "kind": "any", "risk": "normal", "focus": ["", "", ""]})
	var CP = LazyFx.g("ClanPolitics")
	var cs: Array = CP.clans_of(Progress.home())
	if not cs.is_empty():
		CP._coup(Progress.home(), cs[0])
		await frames(4)
		ok(TS.cur.ask.get("kind", "") == "coup" and CP.live.is_empty(), "Kage: darbe soruluyor, sahne kurulmuyor")
	var L: Array = TS.cur.lines
	var r := await ride(30.0)
	print("KAGE gün %d -> %d " % [d0, int(Kage.st().get("day", 0))], r)
	ok(not TS.running() and int(Kage.st().get("day", 0)) > d0, "Kage köyünün günleri işledi")
	for l in L.slice(0, 30):
		print("KONSOL %4d [%s] %s" % [int(l["at"]), l["cat"], l["text"]])
	M.close_report()
	await get_tree().create_timer(1.0).timeout
	Hud.close_dialog()
	await get_tree().create_timer(0.6).timeout
	Orgs._defect_apply()
	Hud.close_dialog()
	await get_tree().create_timer(0.6).timeout
	ok(Orgs.is_rogue(), "kaçak oldu")
	print("KACAK engel=", TS.blocked(), " rütbeler ", TS.ranks(), " türler ", TS.kinds_for("auto"))
	if TS.blocked() == "":
		var i0: int = Orgs.infamy()
		_go({"years": 1.0, "missions": 10, "train": 0, "family": 0, "study": 0})
		var L2: Array = TS.cur.lines
		var r2 := await ride(30.0)
		ok(not TS.running(), "kaçak atlaması bitti")
		print("KACAK nam %d -> %d " % [i0, Orgs.infamy()], r2)
		for l in L2.filter(func(x): return x["cat"] == "me"):
			print("KONSOL %4d %s" % [int(l["at"]), l["text"]])
		M.close_report()
	await get_tree().create_timer(1.0).timeout


## Elle oynanan görevin sonunda takım eskisi gibi tecrübe kazanır (tam pay)
func live() -> void:
	var p: Dictionary = Game.profile
	p["rank"] = 3
	p.erase("pupils")
	PupilSquad.form(false)
	var node = main.find_children("PupilSquad", "", true, false)[0]
	var f: Dictionary = LazyFx.g("Friends").all()["pu_0"]
	var a := float(f["pupil_lv"])
	var b := int(f["bond"])
	node._mkey = "C"
	node._mdone = 0
	node._mission_end_tick()
	ok(is_equal_approx(float(f["pupil_lv"]) - a, 1.2) and int(f["bond"]) >= b + 5 and int(PupilSquad.data()["missions"]) == 1, "oynanan C görevi: +%.2f Güç, bağ +%d" % [float(f["pupil_lv"]) - a, int(f["bond"]) - b])
	p["rank"] = 1


## Genin takımı: atlanan D/C görevleri öğrencileri geliştirir, A geliştirmez; chūnin olunca yeni takım gelir
func squad() -> void:
	var M = LazyFx.g("TimeSkipMenu")
	var p: Dictionary = Game.profile
	var F = LazyFx.g("Friends")
	p["cheats"] = {"god": true}
	p["rank"] = 3
	for k in ["ninjutsu", "taijutsu", "chakra", "dayaniklilik"]:
		p["mastery"][k] = 100.0
	Mastery.refresh_level(p)
	p.erase("pupils")
	PupilSquad.form(false)
	var lv := func() -> float:
		var s := 0.0
		for id in PupilSquad.ids():
			s += float(F.all()[id]["pupil_lv"])
		return s / 3.0
	# ikinci öğrenci düzeni: takımındaki akademi mezunu
	var sid: String = F._make_friend("Deneme", "", {"gender": "m", "hair_style": "kısa", "hair": Color.BLACK, "top": Color.RED, "age": "teen"}, 45, "$friends_student$")
	F.all()[sid].merge({"student": true, "party": true, "rank": 0, "ninja": true}, true)
	print("PARTI ", F.party_ids(), " rütbeler ", TS.ranks())
	for row in [["D", true, 0.25], ["C", true, 0.25], ["B", true, 0.25], ["A", true, 0.25], ["D", false, 0.25], ["D", true, 2.0]]:
		PupilSquad.data()["follow"] = row[1]
		var c: Dictionary = TS.config()
		c.merge({"years": row[2], "missions": 10, "train": 0, "family": 0, "study": 0, "rank": row[0], "kind": "any", "risk": "normal"}, true)
		if row[0] == "D" and row[1] and row[2] < 1.0:
			main._pause()
			M.setup(main)
			await get_tree().create_timer(0.3).timeout
			for sc in M.bg.find_children("*", "ScrollContainer", true, false):
				sc.scroll_vertical = 420
			await shot("squad_setup")
			ok(leftovers().is_empty(), "kurulum yazıları: " + str(leftovers()))
		var a: float = lv.call()
		var gen0 := int(PupilSquad.data().get("gen", 0))
		_go({})
		var st: Dictionary = TS.cur.stats
		var ln: Array = TS.cur.lines
		var was := {"s": ""}
		watch = func():
			var s := str(PupilSquad.ids().map(func(id): return [id, F.all()[id]["name"], F.all()[id]["rank"], F.all()[id]["status"], F.all()[id].get("pupil")]))
			if s != was["s"] and TS.running():
				was["s"] = s
				print("DURUM %d %s lv %s" % [int(TS.cur.elapsed), s, PupilSquad.ids().map(func(id): return snappedf(float(F.all()[id]["pupil_lv"]), 0.1))])
		await ride(20.0)
		watch = Callable()
		var b: float = lv.call()
		print("TAKIM %s gelsin=%s %.2f yıl: Güç %.1f -> %.1f, görev %s, nesil %d -> %d, sm %s rütbe %s" % [row[0], row[1], row[2], a, b, st["done"], gen0, int(PupilSquad.data()["gen"]), F.all().get(sid, {}).get("sm"), F.all().get(sid, {}).get("rank")])
		if row[2] > 1.0:
			await get_tree().create_timer(0.3).timeout
			await shot("squad_report")
			ok(leftovers().is_empty(), "rapor yazıları: " + str(leftovers()))
			ok(int(PupilSquad.data()["gen"]) > gen0 and String(PupilSquad.data()["state"]) == "active", "takım chūnin oldu, yeni üç genin geldi")
			for l in ln.filter(func(x): return x["cat"] != "world").slice(0, 60):
				print("KONSOL %4d [%s] %s" % [int(l["at"]), l["cat"], l["text"]])
		elif row[1] and row[0] != "A":
			ok(b > a + 1.0, "%s görevleri takımı geliştirdi" % row[0])
		else:
			ok(is_equal_approx(a, b), "%s (gelsin=%s) takımı geliştirmedi" % [row[0], row[1]])
		M.close_report()
		await get_tree().create_timer(0.7).timeout
		Hud.close_dialog()
	ok(int(F.all()[sid].get("rank", 0)) >= 1, "takımdaki akademi mezunu öğrenci de rütbe aldı")
	p["rank"] = 2
	ok(not PupilSquad.has_team(), "chūnin için takım satırı yok")
	p["cheats"] = {}


## Görev temposu: Güç 100'de yarım yılda D 60, C 30, B 12, A 6, S 3 (yaralanma kapalı); Güç 50'de yarısı
func pace() -> void:
	var M = LazyFx.g("TimeSkipMenu")
	var p: Dictionary = Game.profile
	for row in [["D", 1, 100.0, 60], ["C", 1, 100.0, 30], ["B", 3, 100.0, 12], ["A", 3, 100.0, 6], ["S", 3, 100.0, 3], ["D", 1, 37.15, 30]]:
		p["cheats"] = {"god": true}
		p["rank"] = row[1]
		for k in ["ninjutsu", "taijutsu", "chakra", "dayaniklilik"]:
			p["mastery"][k] = row[2]
		Mastery.refresh_level(p)
		var lv := p_lv()
		var c: Dictionary = TS.config()
		c.merge({"years": 0.5, "missions": 10, "train": 0, "family": 0, "study": 0, "rank": row[0], "kind": "any", "risk": "normal"}, true)
		var f: Dictionary = TS.forecast(c)
		if row[0] == "D" and lv == 100:
			main._pause()
			M.setup(main)
			await get_tree().create_timer(0.3).timeout
			await shot("pace_setup")
		_go({})
		var st: Dictionary = TS.cur.stats
		var ln: Array = TS.cur.lines
		await ride(15.0, 700.0)
		if row[0] in ["D", "A"] and lv == 100:
			await shot("pace_run_" + row[0])
		await ride(15.0)
		var n := 0
		for r in st["done"]:
			n += int(st["done"][r])
		n += int(st["failed"])
		ok(n >= int(row[3]) - 1 and n <= int(row[3]) * 1.15 + 1, "%s-rank, Güç %d: yarım yılda %d görev (hedef %d, beklenti %.1f)" % [row[0], lv, n, row[3], f["missions"]])
		if row[0] in ["D", "S"] and lv == 100:
			for l in ln.filter(func(x): return x["cat"] == "me").slice(0, 8):
				print("KONSOL %4d %s" % [int(l["at"]), l["text"]])
		M.close_report()
		await get_tree().create_timer(0.7).timeout
		Hud.close_dialog()
	p["cheats"] = {}
	for q in [[30.0, "C"], [55.0, "B"], [100.0, "A"], [150.0, "S"]]:
		p["level"] = q[0]
		var od: Dictionary = TS.odds(q[1], "any", "normal")
		var per: float = 12.0 * TS.MONTH / TS.mission_time(q[1])
		print("RISK Güç %d %s: yılda %.1f görev, %.2f yara, uzuv kaybı %%%.1f" % [int(q[0]), q[1], per, per * float(od["hurt"]), (1.0 - pow(1.0 - float(od["lose"]), per)) * 100.0])


## Rakibe bağlı gelişme, dükkân, klan aidatı, açlık, Akatsuki lideri
func rules() -> void:
	var M = LazyFx.g("TimeSkipMenu")
	var p: Dictionary = Game.profile
	var peer: float = TS.partner()
	ok(peer >= 60.0, "köyde çalışacak güçlü ninja var: %.0f" % peer)
	var base := {"years": 1.0, "train": 10, "missions": 0, "family": 0, "study": 0, "rank": "D", "kind": "any", "risk": "normal", "focus": ["", "", ""], "jutsu": "", "friend": ""}
	# dengiyle çalışan tam, kendinden çok zayıfla çalışan çok az gelişir; D görev güçlü ninjaya az öğretir
	ok(TS.teach("ninjutsu", 100.0, 100.0) >= 1.0 and TS.teach("ninjutsu", 250.0, 80.0) < 0.1 and TS.teach("hiz", 250.0, 80.0) == 1.0, "rakip oranı: %.2f / %.2f" % [TS.teach("ninjutsu", 100.0, 100.0), TS.teach("ninjutsu", 250.0, 80.0)])
	p["rank"] = 3
	for k in ["ninjutsu", "taijutsu", "chakra", "dayaniklilik"]:
		p["mastery"][k] = 120.0
	Mastery.refresh_level(p)
	var lv := p_lv()
	var rs: Array = TS.ranks()
	var d: Dictionary = TS.forecast(base.merged({"train": 0, "missions": 10, "rank": rs[0]}, true))
	var a: Dictionary = TS.forecast(base.merged({"train": 0, "missions": 10, "rank": rs[-1]}, true))
	print("OLCUM görev rütbeleri %s: %s Güç %d / %s Güç %d (başta %d)" % [rs, d["rank"], int(d["power"]), a["rank"], int(a["power"]), lv])
	ok(rs.size() > 1 and int(a["power"]) > int(d["power"]), "zor görev kolaydan çok öğretir")
	# dükkân ve klan başlığı: atlanan yıl boyunca kazanır
	var MU = LazyFx.g("Mulk")
	var CL = LazyFx.g("ClanLead")
	p["ryo"] = 200000
	Missions._rep("kiri", 100)
	var bought := false
	for tur in MU.TUR:
		if MU.al("kiri", tur):
			bought = true
			break
	ok(bought, "dükkân alındı")
	var r0: Dictionary = MU.hepsi().values()[0] if bought else {}
	var c: String = LazyFx.g("ClanPolitics").clans_of("kiri")[0]
	p["clan"] = c
	p["clan_say"] = {c: 80}
	p["clan_lead"] = {"c": c, "vid": "kiri", "cash": 0, "due": Aging.clock() + CL.SEASON, "jobs": [], "req": {"k": "vergi", "until": Aging.clock() + 60.0, "told": true, "n": 300}, "req_at": 0.0}
	ok(CL.is_head(), "klan başı: " + c)
	Game.settings["hayatta_kalma"] = "zor"
	MealInvite.fed()
	MealInvite.uyudu()
	# Akatsuki'nin lideri yaşlansa da kendiliğinden ölmez
	var AD: Dictionary = WorldAkatsuki.D()
	var eski := String(AD["leader"])
	var ld: Dictionary = {}
	for q in WorldPeople.all().values():
		if WorldPeople.alive(q) and not LazyFx.g("OldAge").ageless(q):
			ld = q
			break
	ok(not ld.is_empty(), "lider adayı bulundu")
	AD["leader"] = String(ld.get("id", ""))
	ok(LazyFx.g("OldAge").ageless(ld), "Akatsuki lideri yaşlılıktan ölmez")
	AD["leader"] = ""
	ok(not LazyFx.g("OldAge").ageless(ld), "lider değilken yaşlanır")
	AD["leader"] = eski
	var fc: Dictionary = TS.forecast(base)
	_go(base)
	var r := await ride(40.0)
	print("KURAL Güç %d -> %d (beklenti %d, rakip %.0f) dükkân %s kasa %d | %s" % [lv, p_lv(), int(fc["power"]), peer, str(r0.get("toplam", 0)), int((p.get("clan_lead", {}) as Dictionary).get("cash", -1)), str(r["asks"])])
	ok(not TS.running(), "atlama bitti")
	ok(absi(p_lv() - int(fc["power"])) <= 4, "beklenti tuttu")
	ok(int(r0.get("toplam", 0)) != 0, "dükkân işledi")
	ok(int(p["clan_lead"]["cash"]) > 0, "klan aidatı toplandı")
	ok(float(p["clan_lead"]["req"]["until"]) > Aging.clock() + 500.0, "Kage'nin isteği dönüşü bekliyor")
	ok(MealInvite.aclik() == 0.0 and MealInvite.yorgun() == 0.0, "dönüşte aç ve uykusuz değil")
	M.close_report()
	await get_tree().create_timer(0.8).timeout
