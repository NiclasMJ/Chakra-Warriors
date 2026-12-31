extends Node
## Lider oyuncu Gedō Mazō'nun sahibi sayılır: canavarlar kaçmaz, dokuzu tamamlanınca haber gelir, On Kuyruk dirilir; NPC lider yolu değişmez
var main: Node
var bad := 0
func _w(t: float) -> void:
	await get_tree().create_timer(t, true).timeout
func _ok(n: String, v: bool) -> void:
	if not v:
		bad += 1
	print("AS ", "GEÇTİ " if v else "KALDI ", n)
func _st(id: String) -> String:
	return String(TailedBeasts.beasts()[id].get("state", ""))
func _fill(ids: Array, by: String) -> void:
	var j: Dictionary = WorldJubi.D()
	j["mazo"] = ids.duplicate()
	j["by"] = by
	j["stage"] = "gather"
	j.erase("ready")
	for id in WorldJubi.NINE:
		TailedBeasts.beasts()[id] = {"state": "mazo" if id in ids else "wild", "trust": 0.0}
func _lead(id: String) -> void:
	var a: Dictionary = WorldAkatsuki.D()
	a["leader"] = id
	a["slots"] = [id, "", "", "", "", "", "", "", "", ""]
	a["phase"] = "biju"
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Uchiha Kenta", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(4.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["level"] = 200
	Gear.grant(Game.profile, "goz_rinnegan", "sag_goz", null, null, {"lvl": 3, "origin": "uyanis"})
	var j: Dictionary = WorldJubi.D()
	var nine: Array = WorldJubi.NINE
	_ok("Rinnegan takılı", Progress.has_eye("rinnegan"))
	# 1. mühür biter, canavar heykelde kalır
	_lead("player")
	_fill([], "")
	WorldAkatsuki.capture("matatabi", "test", ["player"])
	TailedBeasts.beasts()["matatabi"]["seal_end"] = Aging.clock() - 1.0
	WorldAkatsuki._seals()
	for i in 5:
		WorldJubi.world_tick()
	_ok("tek canavar 5 turda kaçmadı", _st("matatabi") == "mazo" and j["by"] == "player" and j["mazo"] == ["matatabi"])
	_ok("bir canavarla diriliş yok", not WorldJubi.can_revive() and not j.get("ready", false))
	# 2. ölen liderin heykeli devralınır
	_fill(nine.slice(0, 5), "yok_boyle_biri")
	WorldJubi.world_tick()
	_ok("ölen liderin heykeli oyuncuya kaldı", j["by"] == "player" and _st(nine[0]) == "mazo" and WorldJubi.gathered().size() == 5)
	# 3. diriliş beklerken başa geçti
	_fill(nine, "yok_boyle_biri")
	j["stage"] = "revive"
	WorldJubi._revive()
	_ok("bekleyen diriliş oyuncuya kaldı", j["stage"] == "gather" and j["by"] == "player" and WorldJubi.can_revive())
	# 4. Rinnegan yoksa salınır
	_fill(nine.slice(0, 3), "player")
	var eq: Dictionary = (Game.profile["equip"] as Dictionary).duplicate()
	Game.profile["equip"]["sag_goz"] = -1
	WorldJubi.world_tick()
	_ok("Rinnegan'sız lider tutamaz", _st(nine[0]) == "wild" and j["by"] == "" and (j["mazo"] as Array).is_empty())
	Game.profile["equip"] = eq
	# 5. NPC lider yolu aynı
	var npc: Dictionary = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and String(q.get("kage", "")) == "")[0]
	npc["eye"] = [6, 3]
	_lead(String(npc["id"]))
	_fill(nine.slice(0, 8), String(npc["id"]))
	WorldJubi.world_tick()
	_ok("NPC lider sekizini tutuyor, oyuncuya sayılmıyor", j["by"] == String(npc["id"]) and _st(nine[0]) == "mazo" and WorldJubi.gathered().is_empty())
	_fill(nine, String(npc["id"]))
	WorldJubi.world_tick()
	_ok("NPC lider dokuzda dirilişi başlatır", j["stage"] == "revive")
	WorldJubi._unmark()
	# 6. karışık dokuz: sekizi heykelde, biri kapta -> haber bir kez -> heykel çağrılır -> On Kuyruk
	_lead("player")
	_fill(nine.slice(0, 8), "player")
	TailedBeasts.beasts()[nine[8]]["state"] = "sealed_jar"
	var n0 := (Game.profile["journal"] as Array).size()
	WorldJubi.world_tick()
	WorldJubi.world_tick()
	_ok("dokuz tamam: haber bir kez", j.get("ready", false) and (Game.profile["journal"] as Array).size() == n0 + 1 and j["stage"] == "gather")
	print("AS yazı: ", Lang.t(str((Game.profile["journal"] as Array)[-1])))
	_ok("diriliş hazır", WorldJubi.can_revive())
	WorldJubi.player_revive({"pos": Game.player.global_position + Vector3(150, 0, 0)})
	await _w(2.0)
	_ok("On Kuyruk oyuncunun", j["stage"] == "mine" and is_instance_valid(WorldJubi.actor) and WorldJubi.actor.ally_owner == Game.player)
	_ok("dokuzu da On Kuyruk'ta, heykel boş", nine.all(func(id): return _st(id) == "jubi_mine") and (j["mazo"] as Array).is_empty() and WorldAkatsuki.mazo_n() == 0)
	WorldJubi.world_tick()
	_ok("sonraki tur bozmuyor", j["stage"] == "mine")
	print("AS SONUÇ hata=", bad)
	Game.delete_slot(96)
	Game.profile = {}
	get_tree().quit()
