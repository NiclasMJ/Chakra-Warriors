extends Node
## Veri dosyalarından gelen yazılar (klan / köy tarihi, yer adları, eşya ve jutsu açıklamaları) başka dilde Türkçe kalmasın.
## Oyun içinde: tarih olayının konuşması, görevi, sonucu ve köylünün anısı İngilizce. Satırlar GECTI / KALDI, görüntü _tmp/lang_data/.
var main: Node
var fails := 0
var rx := RegEx.create_from_string("[ğışĞİŞçÇ]|[$\uE000-\uE003]")


func ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
	print("%s %s" % ["GECTI" if cond else "KALDI", what])


func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func temiz(l: Array, what: String) -> void:
	var k := l.filter(func(s): return rx.search(Lang.t(String(s))) != null)
	ok(l.size() > 0 and k.is_empty(), "%s: %d yazı, çevrilmeyen %d %s" % [what, l.size(), k.size(), str(k.slice(0, 4).map(func(s): return Lang.t(String(s))))])


func ekran() -> Array:
	var out := []
	for l in Hud.dialog_layer.find_children("*", "", true, false):
		if (l is Label or l is Button or l is RichTextLabel) and l.is_visible_in_tree() and not l.is_queued_for_deletion() and String(l.text) != "":
			out.append(l.get_parsed_text() if l is RichTextLabel else l.tr(l.text))
	return out


func cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://").path_join("../lang_data/%s.jpg" % ad), 0.9)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join("../lang_data"))
	var T = LazyFx.g("Tarih")
	var olay := []
	for o in T.veri():
		olay.append_array([o["t"], o["b"]])
		for y in o["yol"]:
			olay.append_array([y["l"], y["s"]])
		for n in o["npc"]:
			olay.append(n["s"])
	var yer: Array = Game.pois.map(func(p): return String(p["name"])).filter(func(s): return s != "")
	var esya := []
	for id in Data.items:
		esya.append_array([String(Data.items[id].get("name", "")), String(Data.items[id].get("desc", ""))])
	for dil in ["en", "de"]:
		Lang.apply(dil)
		temiz(olay, dil + " tarih olayları")
		temiz(yer, dil + " yer adları")
		temiz(yer.map(func(s): return Lang.f("world_people_here_still_talk_about", {"x": s, "bitti": s})), dil + " cümle içinde yer adı")
		temiz(esya, dil + " eşyalar")
	Lang.apply("tr")
	ok(Lang.t(String(T._olay("uchiha_guven")["t"])) == "Uchiha'nın Öfkesi", "Türkçesi aynı")
	Lang.apply("en")
	ok(Lang.t("Klanı kışkırtanı bul") == "Find who is stirring up the clan", "eski kayıttaki Türkçe yazı da çevriliyor")
	# oyun içi
	main.creator_state = {"slot": 97, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "kısa", "hair": Color(0.2, 0.15, 0.1), "eye": Color(0.2, 0.15, 0.1), "skin": Color(0.9, 0.75, 0.62), "age": "adult", "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.2)}
	main._start_new_game()
	await _w(2.0)
	while main.loading != null:
		await _w(0.3)
	await _w(1.5)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		await Interiors.inst.exit()
	Hud.close_dialog()
	Lang.apply("en")
	var kapi := {}   # kapı / tezgâh yazıları: bir bölümü hazır köy verisinden anahtarsız Türkçe gelir
	for it in Interact.items:
		kapi[String(it.get("label", ""))] = true
	kapi.erase("")
	temiz(kapi.keys(), "kapı yazıları")
	var ayni := kapi.keys().filter(func(l): return Lang.t(l) == l)
	print("  çevrilmeden gösterilen: ", ayni)
	ok(ayni.all(func(l): return not "Gir:" in l and not "gir" in l and not " ye (" in l), "kapı yazılarında Türkçe sözcük yok")
	ok(Lang.t("[F] Evine gir (uyu, kaydet)") == "[F] Enter your home (sleep, save)", "ev kapısı")
	var o: Dictionary = T._olay("uchiha_guven")
	T.baslat(o)
	temiz(T.secenek("konoha", "uchiha", "Ebina Tōma").map(func(q): return q["label"]), "konuşma seçeneği")
	T._ac(o, "Ebina Tōma")
	await _w(1.0)
	temiz(ekran(), "olay penceresi")
	await cek("olay")
	Hud.close_dialog()
	Game.profile["active_mission"] = {}
	T._gorev(o, 1, "Ebina Tōma")
	await _w(1.0)
	var m: Dictionary = Missions.active()
	ok(not m.is_empty(), "görev kuruldu")
	temiz([m.get("title", ""), m.get("brief", "")] + (m.get("steps", []) as Array).map(func(s): return s.get("text", "")), "görev yazıları")
	await cek("gorev")
	var kopya := m.duplicate(true)
	Missions._cleanup()
	Game.profile["active_mission"] = {}
	T.bitti(kopya, true)
	await _w(0.5)
	await cek("sonuc")
	temiz([T.ani("konoha")], "köylünün anısı")
	print("  ", Lang.t(T.ani("konoha")))
	Menus.world_map(main)
	await _w(2.0)
	temiz(ekran(), "dünya haritası")
	await cek("harita")
	Game.delete_slot(97) if Game.has_method("delete_slot") else null
	print("SONUC test_lang_data: %s (%d)" % ["GECTI" if fails == 0 else "KALDI", fails])
	get_tree().quit(1 if fails else 0)
