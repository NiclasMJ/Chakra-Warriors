extends Node
## On Kuyruk ve zaman atlama: oyuncunun bedeninde / emrindeyken atlanır, dünyayı tehdit ederken atlanmaz.
## SAVE=<kayıt kopyası> ise o kayıt 97. yuvaya kopyalanıp açılır ve YRS yıl atlanır. Yuva sonda silinir.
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
	get_tree().create_timer(110.0).timeout.connect(func():
		print("KALDI yarıda kesildi")
		done())
	Lang.apply("en")
	var src := OS.get_environment("SAVE")
	var f := FileAccess.open(Game.save_dir().path_join("kayit_97.json"), FileAccess.WRITE)   # testlerin kendi kayıt klasörü
	f.store_buffer(FileAccess.get_file_as_bytes(src))
	f.close()
	while is_instance_valid(main.loading):   # açılış ekranı dururken yükleme isteği sessizce yok sayılıyor
		await get_tree().process_frame
	await get_tree().process_frame
	await main.load_slot(97)
	ok(Game.profile.has("level"), "kayıt açıldı")
	if not Game.profile.has("level"):
		done()
		return
	await get_tree().create_timer(4.0).timeout
	Hud.close_dialog()
	TS = LazyFx.g("TimeSkip")
	var p: Dictionary = Game.profile
	var d: Dictionary = WorldJubi.D()
	print("OLCUM evre=%s jin=%s Güç %d yaş %.1f ömür %.1f engel=%s" % [d["stage"], p.get("jubi_jinchuriki"), int(p["level"]), Aging.player_years(), Aging.lifespan(), TS.blocked()])
	var jub := "$timeskip_block_jubi$"
	ok(d["stage"] == "host" and TS.blocked() == "", "On Kuyruk jinchūrikisi atlayabilir: " + TS.blocked())
	for st in ["revive", "boss", "tree", "dream"]:
		d["stage"] = st
		ok(TS.blocked() == jub, "tehditken kapalı: " + st)
	for st in ["", "gather", "mine"]:
		d["stage"] = st
		ok(TS.blocked() != jub, "tehdit değilken açık: " + st)
	d["stage"] = "host"
	var M = LazyFx.g("TimeSkipMenu")
	var y := float(OS.get_environment("YRS")) if OS.get_environment("YRS") != "" else 1.0
	var c: Dictionary = TS.config()
	c.merge({"years": y, "train": 5, "missions": 5, "family": 0, "study": 0}, true)
	main._pause()
	M.setup(main)
	await get_tree().create_timer(0.5).timeout
	await main.shot("sage_setup")
	var a0 := Aging.player_years()
	ok(TS.start(main), "atlama başladı")
	M.run_screen()
	TS.cur.speed_i = 2
	var s = TS.cur
	var asks := []
	var mid := false
	while TS.running():
		await get_tree().process_frame
		if TS.running() and not TS.cur.ask.is_empty():
			asks.append(Lang.t(TS.cur.ask["title"]))
			M._answer(false)
		if not mid and TS.running() and TS.cur.elapsed > TS.cur.total * 0.6:
			mid = true
			await main.shot("sage_run")
	print("OLCUM yaş %.2f → %.2f, sorular %s, evre %s" % [a0, Aging.player_years(), asks, d["stage"]])
	ok(absf(Aging.player_years() - a0 - y) < 0.1, "süre sonuna dek sürdü")
	ok(WorldJubi.D()["stage"] == "host" and p.get("jubi_jinchuriki", false), "On Kuyruk hâlâ bedeninde")
	await get_tree().create_timer(0.5).timeout
	await main.shot("sage_report")
	done()
