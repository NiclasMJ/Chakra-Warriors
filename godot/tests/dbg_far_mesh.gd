extends Node
## Uzak kişinin sade ağı: sadeleşme oranı, ana akış maliyeti, yan yana görüntü. Satırlar "FM".
var main: Node


func _tri(m: Mesh) -> int:
	var n := 0
	if not (m is ArrayMesh): return 0
	for s in m.get_surface_count(): n += m.surface_get_array_index_len(s)
	return n / 3


func _ready() -> void:
	await get_tree().process_frame
	var FM = CharacterModel.FarMesh
	var snap: Dictionary = Game.settings.duplicate(true)
	Game.set_quality4(0)
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	var t_in := Time.get_ticks_msec()
	await get_tree().create_timer(3.0).timeout
	while Interiors.inst and (Interiors.inst.busy or Interiors.inst.inside == "") and Time.get_ticks_msec() - t_in < 11000:
		await get_tree().process_frame
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	Hud.close_dialog()
	Game.world.env.time_of_day = 0.45
	var v = Game.village("konoha")
	var p = Game.from_map(Vector2(v["x"], v["y"] - 60.0))
	p.y = Game.ground_height(p.x, p.z) + 0.1
	main.player.respawn(p)
	var worst := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 14000:
		var u := Time.get_ticks_usec()
		FM.pump()
		worst = maxi(worst, Time.get_ticks_usec() - u)
		await get_tree().process_frame
	print("FM ana akis en uzun %.1f ms | sirada %d" % [worst / 1000.0, FM._q.size()])
	var seen := {}
	var folk: Array = []
	var on := 0
	for b in get_tree().root.find_children("*", "CharacterBody3D", true, false):
		var m = b.get("model")
		if not (m is CharacterModel) or not b.is_visible_in_tree(): continue
		if b != main.player: folk.append(b)
		if m._far_want: on += 1
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or seen.has(mi.mesh) or _tri(mi.mesh) < 2500: continue
			seen[mi.mesh] = true
			var f = (mi.mesh.get_meta("_far") if mi.mesh.has_meta("_far") else "yok")
			print("FM %-18s %6d -> %s" % [mi.name if not String(mi.name).begins_with("@") else "set", _tri(mi.mesh), str(_tri(f)) if f is ArrayMesh else "%s veri %d" % [f, FM._src(mi.mesh).size()]])
	print("FM kisi %d, sade %d" % [folk.size(), on])
	# yan yana: aynı kareler özgün / sade; model kademesi karışmasın diye takma elle
	var sv := get_viewport()
	folk.sort_custom(func(a, c): return a.global_position.distance_to(p) < c.global_position.distance_to(p))
	Hud.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 70.0
	get_tree().paused = true
	cam.make_current()
	# yalnız kuruluşu bitmiş kişiler; her ağır parça TEK BAŞINA özgün / sade
	folk = folk.filter(func(x): return x.model.built and not x.model._culled)
	for i in mini(3, folk.size()):
		var b: Node3D = folk[i]
		cam.look_at_from_position(b.global_position - b.global_basis.z * 2.2 + Vector3(0.8, 1.3, 0), b.global_position + Vector3(0, 0.9, 0))
		var all: Array = b.model.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.is_visible_in_tree())
		var heavy: Array = all.filter(func(x): return _tri(x.mesh) >= 2500 and x.name != "VFace")
		var cells: Array = []
		for part in [null] + heavy:
			for o in all: o.visible = part == null or o == part
			for k in 2:
				FM.swap(b.model, k == 1)
				for f in 3: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im := sv.get_texture().get_image()
				var h := int(im.get_height() * 0.72)
				var w := h / 2
				cells.append(im.get_region(Rect2i((im.get_width() - w) / 2, (im.get_height() - h) / 2, w, h)))
			if part != null:
				print("FM parca %d %s ozgun %d sade %s kutu %s" % [i, part.name, _tri(part.mesh), str(_tri(part.mesh.get_meta("_far"))) if part.mesh.has_meta("_far") and part.mesh.get_meta("_far") is ArrayMesh else "yok", part.get_aabb()])
		for o in all: o.visible = true
		var o2 := Image.create_empty(cells[0].get_width() * cells.size(), cells[0].get_height(), false, cells[0].get_format())
		for k in cells.size(): o2.blit_rect(cells[k], Rect2i(Vector2i.ZERO, cells[k].get_size()), Vector2i(k * cells[k].get_width(), 0))
		o2.save_png("res://../_tmp/part_%d.png" % i)
	for ks in snap: Game.settings[ks] = snap[ks]
	print("FM bitti")
	get_tree().quit()
