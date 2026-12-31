extends RefCounted
## Karakterlerin listesi (2026-12-25): kaydırmalı, son oynanan üstte; oyna / kopyala / geri dön / sil. Yuva sayısı sınırı yok.
const K := preload("res://scripts/core/kayitlar.gd")


static func _ui():
	return LazyFx.g("UI")


## Oyuncunun yazdığı ad çevrilmez ("Demir" İngilizcede "Iron" oluyordu)
static func _ad(l: Label) -> Label:
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


static func _alt_yazi(o: Dictionary) -> String:
	var p: Array = []
	var kl: String = ClanWorld.clan_name(String(o["klan"]))
	if kl != "":
		p.append(kl)
	var v: Dictionary = Game.village(String(o["koy"]))
	if not v.is_empty():
		p.append(String(v.get("name", "")))
	p.append(Lang.t("$misc_rogue_ninja$") if o["kacak"] else Lang.t(Data.RANKS[clampi(int(o["rutbe"]), 0, Data.RANKS.size() - 1)]))
	p.append(Lang.tf("menus_power_4", {"level": int(o["guc"])}))
	if o.get("demir", false):
		p.append("Ironman")
	return "  •  ".join(p)


## Ana menüde "Devam Et"in altındaki satır
static func kisa(o: Dictionary) -> String:
	return "%s  •  %s" % [String(o["ad"]), K.tarih_yazi(float(o["zaman"]))]


static func ac(main: Node) -> void:
	var U = _ui()
	var bg: Control = LazyFx.g("Menus")._full(0.65)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(cc)
	var root: VBoxContainer = U.vbox(18)
	cc.add_child(root)
	root.add_child(U.header("$menus_characters$", 28))
	var l := K.liste()
	if l.is_empty():
		var bos: Label = U.label("$menus_have_no_character_yet$", 18, U.MUTED)
		bos.custom_minimum_size = Vector2(1120, 120)
		root.add_child(bos)
	else:
		var v: VBoxContainer = LazyFx.g("Menus")._scroll(root, 1120, minf(640.0, l.size() * 142.0 + 6.0))
		v.add_theme_constant_override("separation", 10)
		for i in l.size():
			v.add_child(_satir(main, bg, l[i], i == 0))
	_yuzler(root)
	var alt: HBoxContainer = U.hbox(14)
	root.add_child(alt)
	alt.add_child(U.button("$menus_back_2$", func(): LazyFx.g("Menus").main_menu(main), 200, "arrow"))
	alt.add_child(U.spacer())
	alt.add_child(U.primary("$menus_new_character$", func(): main.start_creator(K.bos()), 260, "plus"))


## Portresi olmayan kayıtların yüzü sırayla çizilir, bir daha çizilmesin diye kaydın yanına yazılır
static func _yuzler(kok: Control) -> void:
	for tr in kok.find_children("yuz_*", "", true, false):
		await kok.get_tree().process_frame
		if not is_instance_valid(tr) or not tr.is_inside_tree():
			return
		var no := int(String(tr.name).trim_prefix("yuz_"))
		var lk: Dictionary = K.gorunus(no)
		if lk.is_empty():
			continue
		var im: Image = await Hud.yuz_ciz(lk)
		if im == null:
			continue
		K.portre_kaydet(no, im)
		if not is_instance_valid(tr) or not tr.is_inside_tree():
			return
		var yeni := _yuz(ImageTexture.create_from_image(im))
		tr.add_sibling(yeni)
		tr.queue_free()


static func _yuz(t: Texture2D) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = t
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(100, 100)
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tr


static func _satir(main: Node, bg: Control, o: Dictionary, ilk: bool) -> Control:
	var U = _ui()
	var no := int(o["no"])
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(1096, 132)
	var sb: StyleBoxFlat = U.glass(14, 14, 0.78)
	if ilk:
		sb.border_color = U.GOLD
	p.add_theme_stylebox_override("panel", sb)
	var h: HBoxContainer = U.hbox(18)
	p.add_child(h)
	var yuz := K.portre_dokusu(no)
	var tr: TextureRect
	if yuz != null:
		tr = _yuz(yuz)
	else:
		tr = LazyFx.g("Icons").view("person", 72, U.GOLD)
		if not o["bozuk"]:
			tr.name = "yuz_%d" % no
	tr.custom_minimum_size = Vector2(100, 100)
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(tr)
	var y: VBoxContainer = U.vbox(4)
	y.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	y.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(y)
	if o["bozuk"]:
		y.add_child(U.label("$menus_save_could_not_read$", 24, U.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
		y.add_child(U.label("$menus_file_damaged_if_there_restore_point$", 15, U.MUTED))
	else:
		y.add_child(_ad(U.label(String(o["ad"]), 26, U.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)))
		y.add_child(U.label(_alt_yazi(o), 17, U.GOLD))
		var son: Array = [K.tarih_yazi(float(o["zaman"]))]
		var su := K.sure_yazi(float(o["oynama"]))
		if su != "":
			son.push_front(su)
		if o.get("kopya", false):
			son.push_front(Lang.t("$menus_copy$"))
		y.add_child(U.label("  •  ".join(son), 14, U.MUTED))
	var d: HBoxContainer = U.hbox(6)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(d)
	if not o["bozuk"]:
		d.add_child(U.primary("$menus_play$", func(): main.load_slot(no), 180, "play"))
		if not o["demir"]:
			d.add_child(U.icon_button("plus", "$menus_copy_2$", func():
				var yeni := K.kopyala(no)
				Hud.msg(Lang.tf("menus_copied", {"who": String(o["ad"])}) if yeni > 0 else Lang.t("$menus_could_not_copy_no_disk_space$"), Color(0.6, 1, 0.6) if yeni > 0 else Color(1, 0.5, 0.4))
				ac(main), 74))
		else:
			d.add_child(U.spacer(74, 0, false))   # düğmeler alt alta hizalı kalsın
	if not o["demir"] and not K.yedekler(no).is_empty():
		d.add_child(U.icon_button("hourglass", "$beasts_go_back$", func(): _geri(main, bg, o), 74))
	else:
		d.add_child(U.spacer(74, 0, false))
	d.add_child(U.icon_button("close", "$menus_delete$", func(): _onay(bg, "消", Lang.tf("menus_delete_2", {"who": String(o["ad"])}),
		Lang.t("$menus_character_deleted_good_together_restore_points$"), "$menus_delete_character$", func():
			Game.delete_slot(no)
			Hud.msg(Lang.tf("menus_deleted", {"who": String(o["ad"])}), Color(1, 0.6, 0.5))
			ac(main)), 74))
	return p


## Üstte açılan küçük pencere: [kapat işlevi, içerik kutusu]
static func _pencere(bg: Control) -> Array:
	var U = _ui()
	var ov := ColorRect.new()
	ov.color = Color(0, 0, 0, 0.6)
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.add_child(ov)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", U.ink_panel(0.97, 28))
	cc.add_child(p)
	var v: VBoxContainer = U.vbox(14)
	p.add_child(v)
	U.pop_in(p, 0.96)
	return [func(): ov.queue_free(), v]


static func _baslik(v: VBoxContainer, muhur: String, yazi: String) -> void:
	var U = _ui()
	var hd: HBoxContainer = U.hbox(12)
	hd.add_child(U.seal(muhur, 34.0))
	var t: Label = U.label(yazi, 26, U.CREAM)
	t.add_theme_font_override("font", U.title_font())
	hd.add_child(t)
	v.add_child(hd)


static func _onay(bg: Control, muhur: String, baslik: String, metin: String, evet: String, cb: Callable) -> void:
	var U = _ui()
	var w := _pencere(bg)
	var v: VBoxContainer = w[1]
	_baslik(v, muhur, baslik)
	var d: Label = U.label(metin, 16, U.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(540, 0)
	v.add_child(d)
	v.add_child(U.spacer(0, 6, false))
	var h: HBoxContainer = U.hbox(12)
	v.add_child(h)
	var iptal: Button = U.button("$beasts_cancel$", w[0], 200, "arrow")
	h.add_child(iptal)
	h.add_child(U.spacer())
	var e: Button = U.primary(evet, cb, 240, "check")
	var kir := Color(0.72, 0.13, 0.1)
	for s in [["normal", kir], ["hover", kir.lightened(0.15)], ["pressed", kir.darkened(0.2)], ["focus", kir.lightened(0.15)]]:
		e.add_theme_stylebox_override(s[0], U.brush(s[1], "b"))
	h.add_child(e)
	iptal.call_deferred("grab_focus")


## Karakterin geri dönüş noktaları
static func _geri(main: Node, bg: Control, o: Dictionary) -> void:
	var U = _ui()
	var no := int(o["no"])
	var w := _pencere(bg)
	var v: VBoxContainer = w[1]
	_baslik(v, "戻", Lang.tf("menus_restore_points", {"who": String(o["ad"])}))
	var a: Label = U.label("$menus_while_play_game_keeps_copy_character$", 15, U.MUTED)
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a.custom_minimum_size = Vector2(720, 0)
	v.add_child(a)
	for y in K.yedekler(no):
		var oz := K.yedek_ozeti(y["yol"])
		if oz.is_empty():
			continue
		var h: HBoxContainer = U.hbox(16)
		v.add_child(h)
		var c: VBoxContainer = U.vbox(2)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_child(U.label(K.tarih_yazi(K.yerel(int(y["mt"]))), 19, U.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
		var su := K.sure_yazi(float(oz["oynama"]))
		c.add_child(U.label(_alt_yazi(oz) + ("  •  " + su if su != "" else ""), 14, U.GOLD))
		h.add_child(c)
		h.add_child(U.primary("$menus_go_back$", func():
			var ok := K.geri_don(no, y["yol"])
			Hud.msg(Lang.tf("menus_went_back_point_chose", {"who": String(oz["ad"])}) if ok else Lang.t("$menus_could_not_go_back_save_could$"), Color(0.6, 1, 0.6) if ok else Color(1, 0.5, 0.4))
			ac(main), 200, "hourglass"))
	v.add_child(U.spacer(0, 4, false))
	var k: Button = U.button("$menus_close$", w[0], 200, "arrow")
	k.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(k)
	k.call_deferred("grab_focus")
