extends Node
## Kiri dükkânları + oyuncu evi: yeni oyun evde mi başlıyor, her kapıya girilip çıkılıyor mu, aile işareti nerede (KS satırları, ks_*.png)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "suiton", "village": "kiri", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	for k in 240:
		await _w(0.5)
		if Interiors.inst != null and Interiors.inst.inside != "" and not Interiors.inst.busy:
			break
	Hud.close_dialog()
	print("KS baslangic oda=", Interiors.inst.inside)
	Interiors.inst.exit()
	await _w(3.0)
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	var v = Game.village("kiri")
	var c: Vector3 = Game.from_map(Vector2(v["x"], v["y"]))
	var door: Vector3 = HomeLife.door_pos()
	print("KS ev merkezden ", snappedf(Vector2(door.x - c.x, door.z - c.z).length(), 0.1), " m")
	for id in Friends.all():
		var f: Dictionary = Friends.all()[id]
		if f.has("kin"):
			var p: Vector3 = Friends.where(id)
			print("KS aile ", f["kin"], " is=", Friends.job_of(f), " merkeze=", snappedf(Vector2(p.x - c.x, p.z - c.z).length(), 0.1) if p != Vector3.INF else -1.0, " eve=", snappedf(p.distance_to(door), 0.1) if p != Vector3.INF else -1.0)
	print("KS harita ", Interact.landmarks(c, 1000.0).map(func(l): return l["name"]))
	var pl = main.player
	var cam := Camera3D.new()
	cam.far = 4000.0
	main.add_child(cam)
	var doors = Interact.items.filter(func(it): return String(it.get("vid", "")) == "kiri" and String(it.get("room", "")) in ["pharmacy", "weapon_shop", "scrolls", "tailor", "teahouse", "inn", "home_player"] and not it.get("interior", false))
	print("KS kapi sayisi ", doors.size())
	for it in doors:
		var dp: Vector3 = it["pos"]
		pl.respawn(dp + Vector3.UP * 0.5)
		await _w(1.5)
		var near: Dictionary = Interact.nearest(pl.global_position)
		await Interiors.inst.enter(it)
		await _w(1.5)
		var room = Interiors.inst.inside
		Hud.close_dialog()
		Interiors.inst.exit()
		await _w(2.5)
		var p0: Vector3 = pl.global_position
		var mv := 0.0
		for y in [0.0, 90.0, 180.0, 270.0]:
			pl.yaw = y
			Input.action_press("forward")
			await _w(0.5)
			Input.action_release("forward")
			mv = maxf(mv, pl.global_position.distance_to(p0))
			pl.global_position = p0
			pl.velocity = Vector3.ZERO
		print("KS %s yerel=(%d,%d) en_yakin=%s oda=%s zemin=%.2f yol=%.1f hareket=%.1f" % [it["room"], dp.x - c.x, c.z - dp.z, near.get("room", "?"), room, p0.y - Game.ground_height(p0.x, p0.z), Game.road_edge_dist(dp.x, dp.z), mv])
		# kameralar: kapının dışa bakan yönü = en yakın katıdan uzaklaşan yön; 4 yönden açık olanı seç
		var best := Vector3.FORWARD
		var bl := -1.0
		var sp = get_viewport().world_3d.direct_space_state
		for k in 16:
			var d := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
			var hb = sp.intersect_ray(PhysicsRayQueryParameters3D.create(dp + Vector3.UP * 2.0, dp + Vector3.UP * 2.0 - d * 6.0))
			var hf = sp.intersect_ray(PhysicsRayQueryParameters3D.create(dp + Vector3.UP * 3.0, dp + Vector3.UP * 5.0 + d * 16.0))
			var sc: float = (6.0 - dp.distance_to(hb["position"]) if not hb.is_empty() else 0.0) + (6.0 if hf.is_empty() else 0.0)
			if sc > bl:
				bl = sc
				best = d
		pl.visible = false
		cam.global_position = dp + best * 14.0 + Vector3.UP * 5.0
		cam.look_at(dp + Vector3.UP * 3.0)
		cam.current = true
		await _w(1.0)
		await main.shot("ks_%s" % it["room"])
		pl.visible = true
	print("KS bitti")
	get_tree().quit()
