extends Node
## Hiraishin: köylü / yandaki düşman kunaiyi çekmez, bina yıkılmaz, uzağa saplanır, ışınlanma baktığın kunaiye gider
var main: Node
var pl
func bak(p: Vector3) -> void:   # nişangâhı noktaya getir
	for i in 14:
		var ar: Array = pl.aim_ray()
		var w: Vector3 = (p - ar[0]).normalized()
		pl.yaw += rad_to_deg(wrapf(atan2(-w.x, -w.z) - atan2(-ar[1].x, -ar[1].z), -PI, PI))
		pl.pitch += rad_to_deg(asin(clampf(w.y, -1, 1)) - asin(clampf(ar[1].y, -1, 1)))
		await get_tree().process_frame
		await get_tree().process_frame
func son() -> Dictionary:
	var a: Array = pl.get_meta("hira_marks", [])
	return a[-1] if not a.is_empty() else {}
func at(jid: String, bekle: float) -> void:
	pl.chakra = pl.max_chakra
	pl.combat.cooldowns.clear()
	pl.combat.begin_cast(jid)
	await get_tree().create_timer(bekle).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.4), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	pl = main.player
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var pr = Game.profile
	pr["mastery"] = {"chakra": 150.0, "dayaniklilik": 100.0, "hiz": 100.0, "ninjutsu": 150.0, "taijutsu": 100.0, "genjutsu": 50.0}
	Mastery.refresh_level(pr)
	for j in ["hiraishin_kunai", "hiraishin_no_jutsu"]:
		if not j in pr["learned"]: pr["learned"].append(j)
	main.world.env.time_of_day = 0.45
	var v = Game.village("konoha")
	for i in 60:
		if Interiors.inst.inside == "":
			break
		Interiors.inst.exit()
		await get_tree().create_timer(0.25).timeout
	print("HIRA icerisi='%s'" % Interiors.inst.inside)
	var kapi := []
	for it in Interact.items:
		if it.get("kind", "") == "enter" and it.get("out") is Vector3 and it["pos"].y < 300.0 and Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < 900.0:
			kapi.append(it)
	var o: Vector3 = kapi[0]["out"]
	pl.respawn(o)
	await get_tree().create_timer(5.0).timeout
	# en açık yön
	var sp = pl.get_world_3d().direct_space_state
	var d := Vector3.FORWARD
	var u := 0.0
	for it in kapi:
		for i in 48:
			var x := Vector3(cos(i * TAU / 48.0), 0.03, sin(i * TAU / 48.0)).normalized()
			var b0: Vector3 = Vector3(it["out"].x, Game.jutsu_floor_at(it["out"] + Vector3.UP).y + 1.6, it["out"].z)
			var h = sp.intersect_ray(PhysicsRayQueryParameters3D.create(b0, b0 + x * 300.0, 1, [pl.get_rid()]))
			var L: float = 300.0 if h.is_empty() else b0.distance_to(h["position"])
			for q in range(5, int(L), 5):
				if Game.terrain_height(b0.x + x.x * q, b0.z + x.z * q) > b0.y + x.y * q:
					L = q
					break
			if L > u:
				u = L
				d = Vector3(x.x, 0, x.z).normalized()
				o = b0 - Vector3.UP * 1.5
	pl.respawn(o)
	await get_tree().create_timer(2.0).timeout
	print("HIRA acik yon %.0f m" % u)
	var m := {}
	if not OS.has_environment("DUVAR"):
		# 1) yandaki düşman (nişangâhtan ~14°) kunaiyi çekmesin
		var a = Enemy.archetype("genin_rival", 0)
		a["respawn"] = false
		var e = Enemy.new()
		e.setup(a)
		main.actors.add_child(e)
		var yan := d.cross(Vector3.UP)
		e.global_position = Game.jutsu_floor_at(o + d * 12.0 + yan * 3.0 + Vector3.UP)
		e.set_physics_process(false)
		var yer: Vector3 = Game.jutsu_floor_at(o + d * 12.0 + Vector3.UP)
		await bak(yer)
		print("HIRA eski yardim dusmani secerdi=%s yeni secim=%s" % [Jutsu.soft_target(pl) == e, PathJutsu.hira_hedef(pl, "hiraishin_kunai")])
		await at("hiraishin_kunai", 2.0)
		m = son()
		print("HIRA %s yere atis: sapma %s" % ["OK" if not m.is_empty() and (m["pos"] as Vector3).distance_to(yer) < 2.5 else "HATA", "yok" if m.is_empty() else "%.1f m" % (m["pos"] as Vector3).distance_to(yer)])
		# 2) düşmana bakıp kunaiye değil: işaretsiz düşman yanında ışınlanma kunaiye
		var hp0: float = e.hp
		await at("hiraishin_no_jutsu", 1.2)
		print("HIRA %s isinlanma kunaiye: %.1f m, dusman can farki %.0f" % ["OK" if not m.is_empty() and pl.global_position.distance_to(m["pos"]) < 2.5 and e.hp == hp0 else "HATA", 999.0 if m.is_empty() else pl.global_position.distance_to(m["pos"]), hp0 - e.hp])
		e.queue_free()
		# 3) uzağa atış
		pl.respawn(o)
		await get_tree().create_timer(0.5).timeout
		await bak(o + d * minf(u, 250.0) + Vector3.UP * (1.5 + minf(u, 250.0) * 0.03))
		await at("hiraishin_kunai", 7.5)
		m = son()
		var uz: float = o.distance_to(m["pos"]) if not m.is_empty() else 0.0
		await bak(m["pos"])
		await at("hiraishin_no_jutsu", 0.5)
		print("HIRA %s uzak: kunai %.0f m, isinlaninca kalan %.1f m" % ["OK" if uz > 90.0 and pl.global_position.distance_to(m["pos"]) < 4.0 else "HATA", uz, pl.global_position.distance_to(m["pos"])])
	# 4) dik duvar
	var dv := {}
	var yr: Vector3
	for it in kapi:
		var b0: Vector3 = Game.jutsu_floor_at(it["out"] + Vector3.UP)
		for i in 36:
			var x := Vector3(cos(i * TAU / 36.0), 0, sin(i * TAU / 36.0))
			var hs := []
			for y in [1.6, 3.2, 4.5, 6.5]:
				hs.append(sp.intersect_ray(PhysicsRayQueryParameters3D.create(b0 + Vector3.UP * y, b0 + x * 22.0 + Vector3.UP * y, 1, [pl.get_rid()])))
			if hs.any(func(h): return h.is_empty() or absf(h["normal"].y) > 0.1 or h["normal"].dot(-x) < 0.85):
				continue
			var L: float = b0.distance_to(hs[2]["position"])
			if L > 8.0 and hs.all(func(h): return absf(Vector2(h["position"].x - b0.x, h["position"].z - b0.z).length() - Vector2(hs[2]["position"].x - b0.x, hs[2]["position"].z - b0.z).length()) < 0.4):
				dv = hs[2]
				yr = b0
				break
		if not dv.is_empty():
			break
	print("HIRA duvar bulundu=%s" % (not dv.is_empty()))
	pl.respawn(yr + Vector3.UP * 0.2)
	await get_tree().create_timer(2.0).timeout
	var k0 = Orgs.is_rogue()
	var n0: int = WorldDamage._fall_q.size()
	for i in 3:
		await bak(dv["position"])
		await at("hiraishin_kunai", 1.0)
	m = son()
	await bak(m["node"].global_position)
	print("HIRA %s duvar: nisandan sapma %.1f m, zeminden %.1f m, yikim kuyrugu %d, kacak %s" % ["OK" if WorldDamage._fall_q.size() == n0 and Orgs.is_rogue() == k0 and m["node"].global_position.distance_to(dv["position"]) < 1.0 else "HATA", m["node"].global_position.distance_to(dv["position"]), m["node"].global_position.y - Game.terrain_height(yr.x, yr.z), WorldDamage._fall_q.size(), Orgs.is_rogue()])
	get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://").path_join("../_tmp/hira_duvar.jpg"), 0.9)
	await at("hiraishin_no_jutsu", 0.45)
	print("HIRA %s duvar isinlanma: kunaiye %.1f m" % ["OK" if pl.global_position.distance_to(m["node"].global_position) < 4.5 else "HATA", pl.global_position.distance_to(m["node"].global_position)])
	# 5) köy dışına çok uzak: süre geçse de işaret kalır
	var kon: Vector3 = m["node"].global_position
	main.travel_to_map(-9000.0, 32550.0, "Donmuş Vadi")
	await get_tree().create_timer(4.0).timeout
	print("HIRA uzaklik %.0f m, isaret duruyor=%s dugum=%s, atilabilir='%s'" % [pl.global_position.distance_to(kon), PathJutsu.hira_isaretler(pl).size(), is_instance_valid(m["node"]), CanonRules.block(pl, "hiraishin_no_jutsu")])
	await bak(pl.global_position + (kon - pl.global_position).normalized() * 200.0)
	get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://").path_join("../_tmp/hira_uzak.jpg"), 0.9)
	var hp1: float = pl.hp
	at("hiraishin_no_jutsu", 0.5)
	var t0 := Time.get_ticks_msec()
	while pl.global_position.distance_to(kon) > 12.0 and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	print("HIRA %s cok uzaktan: kunaiye %.1f m, %.1f sn" % ["OK" if pl.global_position.distance_to(kon) < 12.0 else "HATA", pl.global_position.distance_to(kon), (Time.get_ticks_msec() - t0) / 1000.0])
	while main.loading != null and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	print("HIRA yukleme bitti=%s fizik=%s" % [main.loading == null, pl.is_physics_processing()])
	get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://").path_join("../_tmp/hira.jpg"), 0.9)
	print("HIRA BITTI")
	get_tree().quit()
