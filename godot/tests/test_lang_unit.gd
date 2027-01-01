extends Node
## Yerelleştirme mantığı (dünya kurulmaz): ekler, cinsiyet, çoğul, iç içe cümle, büyük harf, eski kayıt, bütün anahtarlar.
var main: Node
var fails := 0


func eq(got: Variant, want: Variant, what: String) -> void:
	if got == want:
		print("GECTI ", what)
	else:
		fails += 1
		print("KALDI %s: beklenen «%s», gelen «%s»" % [what, want, got])


func _ready() -> void:
	var old := Lang.code()
	# örnek kalıplar: gerçek dosyalara dokunmadan bellekteki tabloya eklenir
	var tr := Lang.table("tr")
	var en := Lang.table("en")
	for r in [["zz_join", "{who|acc} {town|dat} götürdü: {n} gün", "Took {who} to {town}: {n} {n#day|days}"],
			["zz_pron", "{who} geldi, onu gördüm", "{who} came; {who?he is|she is|they are} here"],
			["zz_wrap", "Duydum: {ev}", "I heard: {ev}"], ["zz_title", "köy {1|gen} işi", "{1}'s village {2} job"],
			["zz_me", "Rakibi {who} kazandı", "{me?His|Her|Their} rival {who} won"], ["zz_num", "{x|.1f} / {n|+d} / {n|loc}", "{x|.1f} / {n|+d}"]]:
		tr[r[0]] = r[1]
		en[r[0]] = r[2]
	var hana := {"name": "Uchiha Hana", "gender": "f"}
	var riku := {"name": "Riku", "look": {"gender": "m"}}
	var s := Lang.f("zz_join", {"who": Lang.who(riku), "town": "Suna", "n": 1})
	var nested := Lang.f("zz_wrap", {"ev": Lang.decap(s)})
	Lang.apply("tr")
	eq(Lang.t(s), "Riku'yu Suna'ya götürdü: 1 gün", "tr ekler")
	eq(Lang.t("$value_settings$"), "Ayarlar", "tr düz anahtar")
	eq(Lang.src(s), Lang.t(s), "kaynak = tr")
	eq(Lang.sfx("Gaara", "gen"), "Gaara'nın", "gen ünlü")
	eq(Lang.sfx("Shisui", "abl"), "Shisui'den", "abl")
	eq(Lang.sfx("Itachi", "loc"), "Itachi'de", "loc")
	eq(Lang.sfx("Kakuzu", "acc"), "Kakuzu'yu", "acc yuvarlak")
	for p in [["3", "3'te"], ["5", "5'te"], ["6", "6'da"], ["10", "10'da"], ["40", "40'ta"], ["100", "100'de"], ["1000", "1000'de"], ["20", "20'de"]]:
		eq(Lang.sfx(p[0], "loc"), p[1], "sayı eki " + p[0])
	eq(Lang.tf("zz_num", {"x": 2.345, "n": 6}), "2.3 / +6 / 6'da", "sayı biçimi")
	Lang.apply("en")
	eq(Lang.t(s), "Took Riku to Suna: 1 day", "en sıra ve tekil")
	eq(Lang.tf("zz_join", {"who": "Riku", "town": "Suna", "n": 3}), "Took Riku to Suna: 3 days", "en çoğul")
	eq(Lang.tf("zz_pron", {"who": Lang.who(hana)}), "Uchiha Hana came; she is here", "she")
	eq(Lang.tf("zz_pron", {"who": Lang.who(riku)}), "Riku came; he is here", "he")
	eq(Lang.tf("zz_pron", {"who": "Kenta"}), "Kenta came; they are here", "bilinmeyen: they")
	eq(Lang.t(Lang.about(Lang.f("zz_me", {"who": Lang.who(riku)}), hana)), "Her rival Riku won", "günlük sahibinin cinsiyeti")
	eq(Lang.t(Lang.about(Lang.f("zz_me", {"who": "Riku"}), {"name": "X"})), "Their rival Riku won", "cinsiyeti bilinmeyen günlük sahibi")
	eq(Lang.t(nested), "I heard: took Riku to Suna: 1 day", "iç içe + küçük baş harf")
	eq(Lang.t("$value_settings$"), "Settings", "en düz anahtar")
	eq(Lang.t("$value_settings$".to_upper()), "SETTINGS", "büyütülmüş anahtar")
	eq(Lang.t(s.to_upper()).to_upper(), "TOOK RIKU TO SUNA: 1 DAY", "büyütülmüş cümle")
	eq(Lang.t("X: $value_settings$ (2)"), "X: Settings (2)", "yazı içinde anahtar")
	eq(Lang.t(Lang.fmt("$zz_title$", ["Hana", "D"])), "Hana's village D job", "sıralı değerler")
	eq(Lang.t(Lang.fmt("%s-san", ["Hana", "fazla"])), "Hana-san", "düz kalıp, fazla değer")
	eq(Lang.fmt(7, 4), 3, "sayı kalanı")
	eq(Lang.t(Lang.head("A — B", " — ")), "A", "baş bölüm")
	eq(Lang.t(Lang.tail(Lang.f("zz_wrap", {"ev": "x"}), ": ")), "x", "son bölüm")
	eq(Lang.t(Lang.dot(Lang.f("zz_wrap", {"ev": "x"}))), "I heard: x.", "nokta")
	eq(Lang.t(Lang.swap(Lang.f("zz_wrap", {"ev": "Hokage"}), "Hokage", "Kazekage")), "I heard: Kazekage", "sözcük değiştirme")
	eq(Lang.t(Lang.pick("Ak", "White")), "White", "iki dilli değer")
	eq(Lang.needs("$zz_wrap$", "ev") and not Lang.needs("$zz_wrap$", "who"), true, "kalıp değişken istiyor mu")
	for w in ["Ten", "At", "Kazan", "Fūma Kazan", "Skin Thousand Ice Petals", "Had a daughter named Hana"]:
		eq(Lang.t(w), w, "İngilizce / özel ad yeniden çevrilmiyor: " + w)
	eq(Lang.t("Ayarlar\nGörevler").contains("ö"), false, "eski kayıt: çok satır")
	# takım işi paylaşınca adım yazısındaki sayı da değişiyor (TakimIsi.num)
	var adim := Lang.f("missions_gather", {"item": "Kunai", "n": 5})
	eq(Lang.t(load("res://scripts/core/takim_isi.gd").num(adim, 5, 8)).contains("(8)"), true, "anahtarlı adım yazısında sayı")
	eq(load("res://scripts/core/takim_isi.gd").num("Ot topla (5).", 5, 8), "Ot topla (8).", "düz adım yazısında sayı")
	eq(load("res://scripts/core/one_copy.gd")._tr("misc_game_already_running").length() > 30, true, "açılış uyarısı yazı dosyasından")
	# kayda yazılıp okunan cümle bozulmuyor
	eq(Lang.t(String(JSON.parse_string(JSON.stringify({"a": nested}))["a"])), Lang.t(nested), "kayıttan okunan cümle")
	# bütün anahtarlar iki dilde de temiz çözülüyor
	for lc in ["tr", "en"]:
		Lang.apply(lc)
		var bad := []
		for k in Lang.table(lc):
			var t := Lang.t("$" + String(k) + "$")
			if t == "$" + String(k) + "$" and String(Lang.table(lc)[k]) != "" or t.contains("\uE000") or t.contains("\\") or t.contains("\uE002") or (t.contains("{") and not String(Lang.table("tr").get(k, "")).contains("{")):
				bad.append("%s=%s" % [k, t.left(50)])
		eq(bad.size(), 0, "%s: %d anahtar çözülüyor %s" % [lc, Lang.table(lc).size(), bad.slice(0, 5)])
	var t0 := Time.get_ticks_usec()
	for i in 20000:
		Lang.resolve(s, "en")
	print("HIZ değişkenli cümle: %.1f us" % ((Time.get_ticks_usec() - t0) / 20000.0))
	Lang.apply(old)
	print("SONUC: %d hata" % fails)
	get_tree().quit()
