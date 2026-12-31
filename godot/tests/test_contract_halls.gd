extends Node
## Sözleşme salonu yerleşimi (tüm köyler): taban başka yapıyla kesişiyor mu, kapı önü açık mı, zemin düz mü, kapıdan yola yürünüyor mu.
## 2026-12-30 Discord: Iwa'da salon taş kulenin içine girmişti. HL satırları, son satır HL SONUC. VIDS=iwa,suna ile daraltılır; _tmp/hall/*.png
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/hall/%s%s.png" % [OS.get_environment("TAG"), n]))


func _hit_box(sp, xf: Transform3D, size: Vector3, own: Array) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	q.shape = bs
	q.transform = xf
	q.collision_mask = 1
	q.exclude = own
	var out := []
	for h in sp.intersect_shape(q, 16):
		if not h["collider"] is CharacterBody3D:
			out.append(String(h["collider"].name))
	return out


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../_tmp/hall"))
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "doton", "village": (OS.get_environment("START") if OS.get_environment("START") != "" else "konoha"), "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	for k in 240:
		await _w(0.5)
		if k % 10 == 0:
			print("HLA bekle %d icerde=%s mesgul=%s durdu=%s" % [k, Interiors.inst.inside if Interiors.inst else "-", Interiors.inst.busy if Interiors.inst else "-", get_tree().paused])
		if Interiors.inst != null and Interiors.inst.inside != "" and not Interiors.inst.busy and k > 6:
			break
	print("HLA evde")
	Hud.close_dialog()
	Interiors.inst.exit()
	await _w(2.0)
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	Hud.show_game_hud(false)
	var pl = main.player
	var cam := Camera3D.new()
	cam.far = 4000.0
	main.add_child(cam)
	var vs = Game.world.find_child("VillageStream", true, false)
	var only: PackedStringArray = OS.get_environment("VIDS").split(",", false)
	var bad := []
	var total := 0
	for it in Interact.items.duplicate():
		if String(it.get("room", "")) != "contract_hall" or it.get("interior", false):
			continue
		var vid := String(it["vid"])
		if not only.is_empty() and not vid in only:
			continue
		total += 1
		var from: Vector3 = it["pos"]
		print("HLA git ", vid)
		cam.current = false
		pl.respawn(from + Vector3(0, 1, -22))
		var t0 := Time.get_ticks_msec()
		while vid != "konoha" and not (vs.built.has(vid) and vs.built[vid]["done"]) and Time.get_ticks_msec() - t0 < 200000:
			await _w(0.5)
		print("HLA kuruldu ", vid, " ", Time.get_ticks_msec() - t0)
		await _w(9.0)
		pl.respawn((it["pos"] as Vector3) + Vector3(0, 1, -30))
		await _w(3.0)
		var hall: Node3D = it["node"]
		# arama süresi + aynı yeri yeniden buluyor mu (her açılışta aynı yer)
		var was := hall.global_transform
		it.erase("settled")
		hall.global_transform = Transform3D(Basis.IDENTITY, it["home"])
		await get_tree().physics_frame
		await get_tree().physics_frame
		pl.global_position = was.origin + Vector3(0, 40, 0) + was.basis * Vector3(0, 0, -30)
		var ts := Time.get_ticks_usec()
		var CR = load("res://scripts/world/contract_realms.gd")
		CR.slice_max = 0
		var done: bool = await CR.settle(it, Game.village(vid))
		print("HLT %s arama=%.1f ms en_uzun_kare=%.1f ms bitti=%s ayni_yer=%s" % [vid, (Time.get_ticks_usec() - ts) / 1000.0, CR.slice_max / 1000.0, done, hall.global_position.distance_to(was.origin) < 0.1])
		await get_tree().physics_frame
		await get_tree().physics_frame
		var own := []
		for b in hall.find_children("*", "StaticBody3D", true, false):
			own.append(b.get_rid())
		var sp = hall.get_world_3d().direct_space_state
		var xf := hall.global_transform
		var body := _hit_box(sp, xf * Transform3D(Basis.IDENTITY, Vector3(0, 4.2, 0)), Vector3(10.6, 6.8, 9.6), own)
		var front := _hit_box(sp, xf * Transform3D(Basis.IDENTITY, Vector3(0, 1.8, -7.6)), Vector3(4.0, 2.2, 5.0), own)
		var lo := 1e9
		var hi := -1e9
		var covered := 0
		for ix in range(-5, 6):
			for iz in range(-5, 6):
				var g: Vector3 = xf * Vector3(ix, 0, iz * 0.94)
				var h: float = Game.ground_height(g.x, g.z)
				lo = minf(lo, h)
				hi = maxf(hi, h)
				var rq := PhysicsRayQueryParameters3D.create(Vector3(g.x, h + 60, g.z), Vector3(g.x, h - 1, g.z), 1, own)
				var r = sp.intersect_ray(rq)
				if not r.is_empty() and r["position"].y > h + 1.0:
					covered += 1
		var door: Vector3 = xf * Vector3(0, 0, -6.0)
		# etkileşim noktası kapının önünde mi
		var ip: Vector3 = it["pos"]
		var ilocal := xf.affine_inverse() * ip
		# kapıdan en yakın yola yürüme: 1,5 m ızgarada taşma araması (en çok 70 m)
		var reach := _reach(sp, door, own)
		var ok: bool = body.is_empty() and front.is_empty() and covered == 0 and hi - lo < 1.2 and reach >= 0.0 and Vector2(ilocal.x, ilocal.z).distance_to(Vector2(0, -5.2)) < 0.5
		if not ok:
			bad.append(vid)
		print("HL %s %s taban_carpan=%s kapi_onu=%s ustu_kapali=%d/121 egim=%.2f yol_kenari=%.1f yola_yuruyus=%.0f tasinma=%.0f konum=%s yon=%.0f" % ["TAMAM" if ok else "HATA ", vid, body, front, covered, hi - lo, Game.road_edge_dist(door.x, door.z), reach, from.distance_to(ip), ip.snapped(Vector3.ONE * 0.1), rad_to_deg(hall.rotation.y)])
		pl.visible = false
		cam.current = true
		cam.global_position = xf * Vector3(5, 5, -19)
		cam.look_at(xf * Vector3(0, 2.5, 0))
		await _w(0.8)
		await _shot(vid + "_on")
		cam.global_position = xf * Vector3(-14, 34, -26)
		cam.look_at(xf * Vector3(0, 0, 0))
		await _w(0.6)
		await _shot(vid + "_ust")
		pl.visible = true
		# oyuncu akışı: kapıdan gir, çık; kapının önünde, binanın dışında mı
		cam.current = false
		pl.respawn(it["pos"] as Vector3 + Vector3(0, 0.5, 0))
		await _w(1.0)
		await Interiors.inst.enter(it)
		var room := String(Interiors.inst.inside)
		await _w(1.0)
		await Interiors.inst.exit()
		await _w(1.0)
		var l: Vector3 = hall.global_transform.affine_inverse() * pl.global_position
		var io_ok := room == "contract_hall" and Interiors.inst.inside == "" and absf(l.x) < 3.0 and l.z < -4.0 and l.z > -9.0 and absf(l.y) < 1.5
		if not io_ok and not vid in bad:
			bad.append(vid)
		print("HLG %s %s oda=%s cikis_yerel=%s" % ["TAMAM" if io_ok else "HATA", vid, room, l.snapped(Vector3.ONE * 0.1)])
	print("HL SONUC %d koy, hatali %d: %s" % [total, bad.size(), bad])
	get_tree().quit()


## Kapıdan yola adım adım yayılma; varılan yol uzaklığı, yoksa -1
func _reach(sp, door: Vector3, own: Array) -> float:
	var step := 1.5
	var seen := {Vector2i.ZERO: true}
	var q := [Vector2i.ZERO]
	var i := 0
	while i < q.size() and i < 7000:
		var c: Vector2i = q[i]
		i += 1
		var p := door + Vector3(c.x * step, 0, c.y * step)
		if Game.road_edge_dist(p.x, p.z) < 0.0:
			return Vector2(c).length() * step
		var h0: float = Game.ground_height(p.x, p.z)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or Vector2(n).length() * step > 70.0:
				continue
			seen[n] = true
			var w := door + Vector3(n.x * step, 0, n.y * step)
			var h: float = Game.ground_height(w.x, w.z)
			if absf(h - h0) > 1.6 or not _hit_box(sp, Transform3D(Basis.IDENTITY, Vector3(w.x, h + 1.3, w.z)), Vector3(0.9, 1.2, 0.9), []).is_empty():
				continue
			q.append(n)
	return -1.0
