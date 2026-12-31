extends Node
## Yaşlılıktan ölüm (OldAge): adı olan ninjalar, dostlar, aile. SAVE=<kayıt kopyası> 97. yuvada açılır, sonda silinir.
## Önce tek tek kurallar (Kage, canavar taşıyıcısı, ölümsüz yollar, sahnedeki kişi, dul), sonra YRS yıllık atlama.
var main: Node
var fails := 0
var TS


func ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
	print("%s %s" % ["GECTI" if cond else "KALDI", what])


func done() -> void:
	Game.remove_meta("time_skip")
	Game.delete_slot(97)
	print("SONUC %d hata, %.1f sn" % [fails, Time.get_ticks_msec() / 1000.0])
	get_tree().quit()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(125.0).timeout.connect(func():
		print("KALDI yarıda kesildi")
		done())
	Lang.apply(OS.get_environment("TSLANG") if OS.get_environment("TSLANG") != "" else "en")
	var f := FileAccess.open(Game.save_dir().path_join("kayit_97.json"), FileAccess.WRITE)   # testlerin kendi kayıt klasörü
	f.store_buffer(FileAccess.get_file_as_bytes(OS.get_environment("SAVE")))
	f.close()
	while is_instance_valid(main.loading):   # açılış ekranı dururken yükleme isteği sessizce yok sayılıyor
		await get_tree().process_frame
	await get_tree().process_frame
	await main.load_slot(97)
	ok(Game.profile.has("level"), "kayıt açıldı")
	if not Game.profile.has("level"):
		done()
		return
	Game.profile["slot"] = 97   # kopya kendi yuvasına yazsın
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	TS = LazyFx.g("TimeSkip")
	var OA = LazyFx.g("OldAge")
	var Fr = LazyFx.g("Friends")
	var fs: Dictionary = Fr.all()
	var dead := func() -> int:
		return fs.values().filter(func(x): return String(x.get("status", "")) == "öldü").size() + WorldPeople.all().values().filter(func(x): return not WorldPeople.alive(x)).size()
	# --- eski kayıt: ömrünü çoktan aşanlar aynı anda ölmez
	var n0: int = dead.call()
	OA.tick()
	ok(dead.call() == n0, "ilk turda toplu ölüm yok (%d -> %d)" % [n0, dead.call()])
	for id in fs:
		var x: Dictionary = fs[id]
		if String(x.get("status", "")) != "öldü" and Aging.person_years(x) > 72.0:
			print("OLCUM yaşlı %s yaş %.1f ömür %.1f bağ %d" % [x["name"], Aging.person_years(x), OA.life_of(x), int(x.get("bond", 0))])
	# --- Kage (dünya kişisi)
	var free := WorldPeople.all().values().filter(func(x): return WorldPeople.alive(x) and not WorldPeople.is_rogue(x) and not x.get("missing", false) and not x.has("run") and String(x.get("kage", "")) == "" and WorldDay.friend_of(String(x["id"])) == "" and not OA.ageless(x) and WorldPeople.bingo_of(x).is_empty() and String(x.get("village", "")) == "suna")
	free.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var kg: Dictionary = free[0]
	WorldDay.kage_leave("suna", "$kage_grew_old_gave_up_hat$")
	WorldDay.kage_take(kg, "suna")
	Game.profile["reigns"]["suna"] = {"name": kg["name"], "gen": 5, "persona": {}, "friend": "", "wid": kg["id"]}
	kg["life"] = 1.0
	OA.tick()
	ok(not WorldPeople.alive(kg) and Kage.kage_name("suna") != String(kg["name"]), "Kage öldü, halef: %s" % Kage.kage_name("suna"))
	print("OLCUM kayıt: ", Lang.t(String((kg["log"] as Array)[-1])))
	# --- ölümsüz yol, sahnedeki kişi, yakınların yası
	var ja: Dictionary = free[1]
	var pa = ja.get("path")
	ja["path"] = "jashin"
	ja["life"] = 1.0
	OA.tick()
	ok(WorldPeople.alive(ja), "Jashin yolundaki yaşlanıp ölmez")
	if pa == null:
		ja.erase("path")
	else:
		ja["path"] = pa
	var nd := Node3D.new()
	add_child(nd)
	WorldPeople._active[String(ja["id"])] = weakref(nd)
	OA.tick()
	ok(WorldPeople.alive(ja), "sahnedeki kişi gözünün önünde ölmez")
	nd.free()
	var grief := func() -> int: return WorldPeople.all().values().filter(func(x): return x.get("grief", false)).size()
	var g0: int = grief.call()
	var av0: int = (WorldKin.D()["avengers"] as Array).size()
	OA.tick()
	ok(not WorldPeople.alive(ja), "ayrılınca öldü")
	ok(grief.call() <= g0 and (WorldKin.D()["avengers"] as Array).size() == av0, "yaşlılıkta yas kaçışı / intikam yok")
	# --- canavar taşıyan ve Kage olan dost
	var cand := fs.keys().filter(func(k): return String(fs[k].get("status", "")) == "" and not fs[k].has("kin") and not fs[k].get("child", false) and String(fs[k].get("wid", "")) == "" and k != Fr.spouse_id() and not Fr._on_stage(k))
	var fk: String = cand[-1]
	var keep: Dictionary = (TailedBeasts.beasts()["isobu"] as Dictionary).duplicate(true)
	TailedBeasts.beasts()["isobu"] = {"state": "host", "host": {"name": fs[fk]["name"], "village": "iwa", "friend": fk}}
	fs[fk]["beast"] = "isobu"
	fs[fk]["kage"] = "iwa"
	Game.profile["reigns"]["iwa"] = {"name": fs[fk]["name"], "gen": 5, "persona": {}, "friend": fk}
	fs[fk]["life"] = 1.0
	OA.tick()
	ok(String(fs[fk]["status"]) == "öldü" and String(TailedBeasts.beasts()["isobu"]["state"]) == "wild", "taşıyıcı dost öldü, canavar serbest")
	ok(String(Kage.reign("iwa").get("friend", "")) != fk, "Kage dostun halefi: %s" % Kage.kage_name("iwa"))
	TailedBeasts.beasts()["isobu"] = keep
	Fr.revive(fk)
	OA.tick()
	ok(String(fs[fk]["status"]) == "", "diriltilen dost hemen yeniden ölmez")
	Hud.close_dialog()
	# --- atlama
	var y := float(OS.get_environment("YRS")) if OS.get_environment("YRS") != "" else 5.0
	var before := {}
	for id in fs:
		before[id] = String(fs[id].get("status", ""))
	var wb := WorldPeople.all().values().filter(func(x): return x.get("natural", false)).size()
	ok(TS.blocked() == "", "atlanabilir: " + TS.blocked())
	var c: Dictionary = TS.config()
	c.merge({"years": y, "train": 10, "missions": 0, "family": 0, "study": 0}, true)
	main._pause()
	LazyFx.g("TimeSkipMenu").setup(main)
	TS.start(main)
	LazyFx.g("TimeSkipMenu").run_screen()
	TS.cur.speed_i = 2
	var asks := []
	var worst := 0.0
	var news := {}
	while TS.running():
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
		if TS.running():
			for l in TS.cur.lines:
				if "old age" in String(l["text"]) or "yaşlılıktan" in String(l["text"]):
					news[l["text"]] = true
			if not TS.cur.ask.is_empty():
				asks.append(Lang.t(TS.cur.ask["title"]))
				if asks.size() == 1:
					await main.shot("oldage_ask")
				LazyFx.g("TimeSkipMenu")._answer(false)
	print("OLCUM sorular ", asks)
	print("OLCUM konsol ", news.keys())
	for id in fs:
		if String(fs[id].get("status", "")) == "öldü" and before.get(id, "") != "öldü":
			print("OLCUM öldü: %s, ömür %.1f, gömülü %s, son kayıt: %s" % [fs[id]["name"], float(fs[id].get("life", 0.0)), fs[id].get("buried", false), Lang.t(String((fs[id].get("log", [""]) as Array)[-1]))])
	print("OLCUM doğal ölen dünya ninjası %d, en uzun kare %.0f ms" % [WorldPeople.all().values().filter(func(x): return x.get("natural", false)).size() - wb, worst])
	var late := []
	for x in fs.values() + WorldPeople.all().values():
		if String(x.get("status", "")) != "öldü" and x.has("life") and Aging.person_years(x) > float(x["life"]) + 0.1 and not OA.ageless(x) and not x.get("missing", false) and not x.has("run") and not x.get("abducted", false):
			late.append("%s %.1f/%.1f" % [x["name"], Aging.person_years(x), x["life"]])
	ok(late.is_empty(), "ömrünü aşmış yaşayan yok: " + str(late))
	await get_tree().create_timer(0.5).timeout
	await main.shot("oldage_report")
	LazyFx.g("TimeSkipMenu").close_report()
	await get_tree().create_timer(4.0).timeout
	print("OLCUM dönüşte ulak penceresi: ", Hud.dialog_open())
	done()
