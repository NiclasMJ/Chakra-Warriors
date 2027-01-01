extends Node
## Dönüşmüş jinchūriki uzaktaki oyuncuya saldırmaz (2026-12-30: "Son Gokū etrafta yokken lav saldırıları geliyor").
## 1) kontrollü taşıyıcı: yakında dövüşür, oyuncu 1500 m uzaklaşınca saldırı gelmez, insan hâline döner. 2) kontrolsüz: menzil dışında saldırmaz.
var main: Node
var fails := 0


func ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
	print("%s %s" % ["GECTI" if cond else "KALDI", what])


## sn boyunca: oyuncunun yediği hasar, oyuncuya başlatılan saldırı, bunlardan menzil dışında başlayan (koşup yetişen canavarın saldırması serbest)
func watch(b, sec: float, until_hit := false) -> Array:
	var pl = main.player
	var dmg := 0.0
	var n := 0
	var out := 0
	var last: String = b.atk if is_instance_valid(b) else ""   # önceden başlamış (dövüş bitince donup kalan) saldırı yeni sayılmaz
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		pl.hp = 1e8
		await get_tree().process_frame
		dmg += maxf(0.0, 1e8 - pl.hp)
		var a: String = b.atk if is_instance_valid(b) else ""
		if a != "" and a != "roar" and last == "" and b._foe() == pl:
			n += 1
			var d: float = b.global_position.distance_to(pl.global_position)
			if d > b.reach() + 5.0:
				out += 1
			print("SALDIRI %s, uzaklık %.0f m, menzil %.0f m" % [a, d, b.reach()])
		last = a
		if until_hit and n > 0 and a == "":
			break   # bir saldırıyı bitirdi
	return [int(dmg), n, out]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(75.0).timeout.connect(func():
		print("KALDI yarıda kesildi")
		Game.delete_slot(97)
		get_tree().quit())
	await get_tree().process_frame
	main.creator_state = {"slot": 97, "name": "Ren", "gender": "m", "clan": "none", "element": "katon", "village": "kiri", "hair_style": "diken", "hair": Color(0.8, 0.8, 0.85), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":   # yeni oyun oyuncunun evinde başlıyor; içerideyken uzağa taşınan oyuncu odaya geri çekilir
		while Interiors.inst.busy:
			await get_tree().process_frame
		await Interiors.inst.exit()
	var pl: Player = main.player
	pl.max_hp = 1e8
	var vs = Game.village("suna")
	var base = Game.from_map(Vector2(vs["x"] + float(vs["r"]) + 400, vs["y"]))
	for ctl in [true, false]:
		pl.respawn(base)
		await get_tree().create_timer(1.0).timeout
		TailedBeasts.beasts()["son_goku"] = {"state": "host", "trust": 0.0, "host": {"name": "Deneme", "village": "iwa", "control": ctl, "ctl_v": 2, "will": 0.7, "level": 270}}
		var a = Enemy.archetype("jinchuriki", 3)
		a["name"] = "Deneme"
		var e := Enemy.new()
		e.setup(a)
		main.actors.add_child(e)
		e.global_position = pl.global_position + pl.face_dir() * 40.0
		e.home = e.global_position
		e.target = pl
		e.state = "chase"
		LazyFx.g("EnemyJin").set_level(e, 6)
		var b = e.get_meta("jin_form")
		var near: Array = await watch(b, 20.0, true)   # kükreme de seçebilir: ilk saldırısına dek beklenir
		var far: Vector3 = base + Vector3(1500, 0, 0) if ctl else b.global_position + Vector3(600, 0, 0)
		far.y = Game.ground_height(far.x, far.z)
		pl.respawn(far)
		await watch(b, 4.0)   # yolda olan atışlar bitsin
		var d: float = b.global_position.distance_to(pl.global_position) if is_instance_valid(b) else -1.0
		var away: Array = await watch(b, 10.0)
		print("OLCUM kontrollü=%s yakın hasar/saldırı %s | uzak (%.0f m) %s | dev beden duruyor=%s, taşıyıcı görünür=%s" % [ctl, near, d, away, is_instance_valid(b), is_instance_valid(e) and e.visible])
		ok(near[1] >= 1, "yakında dövüşüyor")
		ok(away[2] == 0 and (away[0] == 0 or away[1] > 0), "uzaktan saldırı gelmiyor")
		if ctl:
			ok(not is_instance_valid(b) and e.visible, "insan hâline döndü")
		if is_instance_valid(b):
			b.queue_free()
		if is_instance_valid(e):
			e.queue_free()
	Game.delete_slot(97)
	print("SONUC %d hata, %.1f sn" % [fails, Time.get_ticks_msec() / 1000.0])
	get_tree().quit()
