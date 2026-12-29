extends Node
## Uzushio harabeleri + maske tapınağı kontrol görüntüleri
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12),
		"top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	if Interiors.inst != null:   # yeni oyun evin içinde başlar
		Interiors.inst.exit()
	await get_tree().create_timer(3.0).timeout
	await main.fast_travel("uzushio")
	for k in 90:   # yükleme ekranı kapansın
		if main.get("loading") == null and Game.player.global_position.distance_to(Vector3(17000, 8, 5800)) < 1500.0:
			break
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(3.0).timeout
	print("UZ yükleme ", main.get("loading"))
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	var v = Game.village("uzushio")
	var c := Vector3(float(v["x"]), 0, -float(v["y"]))
	c.y = Game.ground_height(c.x, c.z)
	print("UZ oyuncu ", Game.player.global_position, " merkez ", c)
	var vs = get_tree().root.find_child("Koy_uzushio", true, false)
	print("UZ köy düğümü ", vs, " parça ", vs.find_children("*", "", true, false).size() if vs else -1)
	var cam := Camera3D.new()
	cam.far = 6000.0
	add_child(cam)
	var i := 0
	for e in [[Vector3(170, 120, 230), Vector3.ZERO], [Vector3(25, 14, 45), Vector3(60, 4, 0)], [Vector3(-60, 18, 60), Vector3.ZERO]]:
		cam.global_position = c + e[0]
		cam.look_at(c + e[1])
		cam.make_current()
		await get_tree().create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../_tmp/bd/uz%d.png" % i)
		i += 1
	print("UZ bitti")
	get_tree().quit()
