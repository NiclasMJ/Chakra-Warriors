extends Node
## Yeni sürüm penceresi: GitHub yanıtı taklit edilir; menüde açılır mı, aynı / eski sürümde ve oyun içinde susar mı (UD satırları + _tmp/update_dialog/*.png)
var main: Node


func _shot(n: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../_tmp/update_dialog"))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/update_dialog/%s.png" % n))


func _ask(tag: String, zip: String = "ChakraWarriors_v9.9.9.zip") -> bool:
	var u = LazyFx.g("Updater").new()
	main.add_child(u)
	u.http = HTTPRequest.new()
	u.add_child(u.http)
	var body = JSON.stringify({"tag_name": tag, "body": "## Summons\n- **Test** note one\n- Test note two", "assets": [{"name": zip, "size": 1896000000}]})
	Hud.last_dialog = ""
	u._on_info(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), body.to_utf8_buffer())
	await get_tree().create_timer(2.5).timeout
	return Hud.last_dialog != ""


func _ready() -> void:
	await get_tree().process_frame
	main.to_main_menu()
	await get_tree().create_timer(2.0).timeout
	print("UD mod=%s surum=%s" % [main.mode, Game.version])
	print("UD ayni surum acildi=%s (false olmali)" % await _ask("v" + Game.version))
	print("UD eski surum acildi=%s (false olmali)" % await _ask("v0.1.0"))
	print("UD zip yok acildi=%s (false olmali)" % await _ask("v9.9.9", "baska.zip"))
	for l in ["tr", "en"]:
		LazyFx.g("Lang").apply(l)
		print("UD yeni surum %s acildi=%s (true olmali)" % [l, await _ask("v9.9.9")])
		await _shot(l)
		Hud.close_dialog()
		await get_tree().create_timer(1.0).timeout
		print("UD kapaninca menu geldi=%s (true olmali)" % Hud.dialog_open())
		await _shot("menu_" + l)
	var old = main.mode
	main.mode = "game"
	print("UD oyun icinde acildi=%s (false olmali)" % await _ask("v9.9.9"))
	main.mode = "creator"
	print("UD karakter yaratmada acildi=%s (false olmali)" % await _ask("v9.9.9"))
	main.mode = old
	print("UD bitti")
	get_tree().quit()
