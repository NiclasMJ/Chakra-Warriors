extends RefCounted
## Tokumu: jōninlere verilen özel dosyalar (oyuncu önerisi 2026-12-24, madde 5: gizli örgüt soruşturması, sıradan ninjanın alamadığı iş).
## · DÜNYA: gerçek bir kaçak, bir köyde gizli örgüt kurar; içeride köyün gerçek ninjalarından birini kazanır (sadakati düşük, yası ya da
##   hırsı olan). Örgüt her birkaç günde bir gerçek iş yapar: ilaç çalar, devriye yolunu satar (biri gerçekten yaralanır), mezar açar,
##   kese kaçırır. Büyürse adam öldürür. Kimse bakmazsa köyün başka bir jōnini dosyayı alır; çözebilir de çözemeyebilir de.
## · DOSYA: beş şüpheli köyün gerçek insanlarıdır. Deliller köstebeğin gerçek hâlinden çıkar (saç, klan, doğa, rütbe, cinsiyet) ve
##   ona yeten en az sayıdadır. İz yalan söylemez, insan söyler: iki tanıktan biri köstebeği kolluyordur; çelişkiyi yüzüne vurursan çözülür.
## · KARAR: yanlış adamı suçlarsan o kişi bunu unutmaz, örgüt yuvasını taşır. Doğruysa tutukla, çift taraflı kullan ya da bırak gitsin.
## · BASKIN: örgütün başı dünyadaki o gerçek kaçaktır; ölürse ölür, yuvayı iyi izlemediysen kaçar ve yeniden kurar.
## Kayıt: Game.profile["tokumu"] = {"seq", "gun", "orgs": [örgüt], "kok": {köy: köstebek}, "cozulen"}
const BUYUK := ["konoha", "suna", "kiri", "kumo", "iwa"]
const AD1 := ["Yoi", "Usu", "Sabi", "Kasumi", "Oboro", "Kuchi", "Haku", "Tama"]
const AD2 := ["garasu", "nezumi", "gumo", "mukade", "kagi", "tōrō", "ito", "suzu"]
const SURE := 14          # dosyanın ömrü (gün)
const DOGA := {"katon": "$misc_fire$", "suiton": "su", "fuuton": "$misc_wind$", "doton": "toprak", "raiton": "$misc_lightning$"}
const DOGA_AD := {"katon": "Katon", "suiton": "Suiton", "fuuton": "Fūton", "doton": "Doton", "raiton": "Raiton"}
const ACIK := ["nobet", "devriye", "hasta", "gorev", "cati"]   # yanında başkası olan iş: o gece için tanığı var


static func T(s: String) -> String:
	return LazyFx.g("Lang").t(s)


static func WP():
	return WorldPeople


static func D() -> Dictionary:
	if not Game.profile.has("tokumu"):
		Game.profile["tokumu"] = {"seq": 0, "gun": -1, "orgs": [], "kok": {}, "cozulen": 0}
	return Game.profile["tokumu"]


static func bugun() -> int:
	return int(Aging.clock() / WorldDay.DAY)


static func org(id: String) -> Dictionary:
	for o in D()["orgs"]:
		if String(o["id"]) == id:
			return o
	return {}


static func koyde(vid: String) -> Dictionary:
	for o in D()["orgs"]:
		if String(o["vid"]) == vid:
			return o
	return {}


## Jōnin ve üstü; Kage kendi masasından yönetir, kaçağın köyü yok
static func uygun() -> bool:
	return not Game.profile.is_empty() and int(Game.profile.get("rank", 0)) >= 3 and not Kage.is_kage() and not Orgs.is_rogue()


static func dosyam() -> Dictionary:
	if not uygun():
		return {}
	var o := koyde(Progress.home())
	return o if not o.is_empty() and o.has("dosya") else {}


static func acik(o: Dictionary) -> bool:
	return not o.is_empty() and o.has("dosya")


# ====================================================================== dünya
static func nabiz() -> void:
	if Game.profile.is_empty() or not WP().data().get("init", false):
		return
	var g := bugun()
	if int(D()["gun"]) == g:
		return
	if int(D()["gun"]) >= 0 and Missions.quiet():
		return   # görev sırasında olay doğmaz; gün görev bitince işler
	var ilk: bool = int(D()["gun"]) < 0
	D()["gun"] = g
	if ilk:
		return
	for vid in BUYUK:
		if koyde(vid).is_empty():
			var pay := 0.09
			if D()["kok"].has(vid) or (vid == Progress.home() and uygun()):   # köstebeği kalan köy; jōnini dosya bekleyen köy
				pay = 0.24
			if (D()["orgs"] as Array).size() < 4 and randf() < pay:
				kur(vid)
	for o in (D()["orgs"] as Array).duplicate():
		_gun(o)


## Örgüt kuracak gerçek kaçak ve köyde kazanacağı gerçek kişi; ikisi de yoksa örgüt de yok
static func kur(vid: String) -> Dictionary:
	var dolu := {}
	for o in D()["orgs"]:
		dolu[String(o["lider"])] = true
	var ls: Array = WP().all().values().filter(func(p): return not dolu.has(String(p["id"])) and _bas_olur(p))
	if ls.is_empty():   # serbest güçlü kaçak yok: köyün küskün bir jōnini bunun için köyünden kopar
		var js: Array = _kisiler(vid).filter(func(p): return int(p["rank"]) >= 2 and int(p["level"]) >= 45 and (int(p.get("loyalty", 60)) < 50 or WorldDay.dream(p) in ["guc", "intikam"]) and WorldDay.friend_of(String(p["id"])) == "")
		if js.is_empty():
			return {}
		var y: Dictionary = js.pick_random()
		WP().defect(y, "$misc_left_village_found_secret_organisation$")
		ls = [y]
	ls.shuffle()
	ls.sort_custom(func(a, b): return int(String(a["village"]) == vid) > int(String(b["village"]) == vid))   # önce o köyden kaçan: yolunu, kapısını bilir
	var k: Dictionary = WP().get_p(String(D()["kok"].get(vid, "")))
	if not _bos(k):
		var ks: Array = _kisiler(vid).filter(func(p): return int(p.get("loyalty", 60)) < 60 or p.get("grief", false))
		if ks.is_empty():
			return {}
		ks.sort_custom(func(a, b): return _zayif(a) > _zayif(b))
		k = ks[randi() % mini(6, ks.size())]
	D()["seq"] = int(D()["seq"]) + 1
	var ad: String = AD1.pick_random() + AD2.pick_random()
	var o := {"id": "t%d" % int(D()["seq"]), "ad": ad, "vid": vid, "tur": ["mal", "sir", "kan", "para"].pick_random(), "lider": String(ls[0]["id"]), "kos": String(k["id"]),
		"guc": 1, "olay": [], "yuva": Missions._spot(vid, 450, 900), "gun": bugun(), "son": -9}
	(D()["orgs"] as Array).append(o)
	WP().log_event(ls[0], Lang.f("misc_founded_secret_organisation_called", {"who": ad}))
	_is(o)
	return o


## Örgüt başı olabilecek gerçek kaçak: Akatsuki'den de senin örgütünden de değil, serbest, güçlü
static func _bas_olur(p: Dictionary) -> bool:
	if not WP().alive(p) or not WP().is_rogue(p) or int(p["level"]) < 45 or p.get("missing", false) or p.has("jailed"):
		return false
	return not WorldAkatsuki.is_member(p) and not p.get("porg", false)


static func _bos(p: Dictionary) -> bool:
	return not p.is_empty() and WorldDay._free(p) and not p.has("jailed")


static func _zayif(p: Dictionary) -> float:
	return 100.0 - float(p.get("loyalty", 60)) + (35.0 if p.get("grief", false) else 0.0) + (25.0 if WorldDay.dream(p) in ["guc", "intikam"] else 0.0)


## Köyde yaşayan, chūnin ve üstü gerçek kişiler (örgüt makamlara yakın birini ister)
static func _kisiler(vid: String) -> Array:
	return WP().all().values().filter(func(p): return String(p["village"]) == vid and int(p["rank"]) >= 1 and _bos(p))


## Örgütün işi: gerçek sonuç + kayıt
static func _is(o: Dictionary) -> void:
	var vid := String(o["vid"])
	var tx := ""
	match String(o["tur"]):
		"mal":
			tx = T("$misc_medicine_crates_meant_hospital_vanished_storehou$")
			var l: Dictionary = WP().get_p(String(o["lider"]))
			if not l.is_empty():
				l["level"] = int(l["level"]) + 1   # paranın aldığı güç
		"sir":
			var h: Array = _kisiler(vid).filter(func(p): return String(p["id"]) != String(o["kos"]))
			if h.is_empty():
				tx = T("$misc_someone_sold_patrols_route$")
			else:
				var y: Dictionary = h.pick_random()
				y["hurt_t"] = Aging.clock() + randf_range(500.0, 900.0)
				WP().log_event(y, "$misc_ambushed_wounded_patrol_whose_route_had$")
				tx = Lang.tf("misc_someone_sold_patrols_route_wounded_ambush", {"who": String(y["name"])})
		"kan":
			tx = T("$misc_grave_dug_up_cemetery_empty$")
			var l2: Dictionary = WP().get_p(String(o["lider"]))
			if not l2.is_empty():
				WP()._learn(l2)
		"para":
			tx = T("$misc_sealed_purse_left_village_vault_never$")
	o["son"] = bugun()
	(o["olay"] as Array).append({"gun": bugun(), "tx": tx, "yer": Missions._inside(vid, 0.3, 0.7)})
	while (o["olay"] as Array).size() > 5:
		(o["olay"] as Array).pop_front()
	LazyFx.g("WorldRelations")._news("%s: %s" % [WP().vname(vid), tx], Color(1, 0.75, 0.55))
	if vid == Progress.home() and uygun() and not acik(o):
		var msg: String = Lang.tf("misc_calling_case_waiting_mission_desk_under", {"kage": Kage.kage_name(vid), "x": tx})
		if Game.player != null and LazyFx.g("VillageFall").vid_at(Game.player.global_position, 1.0) == vid and (Interiors.inst == null or Interiors.inst.inside == ""):
			LazyFx.g("ClanIssues").messenger(vid, "", msg, true)
		else:
			Hud.banner(T("$kage_messenger_hawk$"), msg, Color(0.8, 0.85, 1.0))


static func _gun(o: Dictionary) -> void:
	var l: Dictionary = WP().get_p(String(o["lider"]))
	if l.is_empty() or not WP().alive(l) or l.has("jailed") or not WP().is_rogue(l):   # başsız kaldı
		_bitir(o, Lang.tf("misc_lost_leader_fell_apart", {"who": String(o["ad"])}))
		return
	var k: Dictionary = WP().get_p(String(o["kos"]))
	if not acik(o) and not _bos(k):
		var ks: Array = _kisiler(String(o["vid"])).filter(func(p): return int(p.get("loyalty", 60)) < 60)
		if ks.is_empty():
			_bitir(o, Lang.tf("misc_could_not_keep_foothold_village_trail", {"who": String(o["ad"])}))
			return
		o["kos"] = String(ks.pick_random()["id"])
	if bugun() - int(o["son"]) >= 3 and randf() < 0.55:
		_is(o)
		if (o["olay"] as Array).size() % 2 == 0:
			o["guc"] = mini(5, int(o["guc"]) + 1)
	if int(o["guc"]) >= 5 and randf() < 0.3:   # büyüyen örgüt adam öldürür
		var h: Array = _kisiler(String(o["vid"])).filter(func(p): return int(p["rank"]) <= 2 and String(p["id"]) != String(o["kos"]) and WorldDay.friend_of(String(p["id"])) == "")
		if not h.is_empty():
			var q: Dictionary = h.pick_random()
			WP()._die(q, Lang.f("misc_silenced", {"who": String(o["ad"])}))
			LazyFx.g("WorldRelations")._news(Lang.tf("misc_found_dead_home_mark_wall", {"who": String(q["name"]), "who2": String(o["ad"])}), Color(1, 0.55, 0.45))
			o["guc"] = 3
	if acik(o):
		if bugun() - int(o["dosya"]["gun"]) > SURE and Missions.active().get("tokumu", "") != o["id"]:
			o.erase("dosya")
			o["npc"] = bugun()
			Missions._rep(String(o["vid"]), -5)
			Hud.banner(T("$misc_case_taken$"), Lang.tf("misc_could_not_wait_case_handed_another", {"kage": Kage.kage_name(String(o["vid"])), "who": String(o["ad"])}), Color(1, 0.65, 0.45))
		return
	# köyün başka jōnini: dosya bir süre sahipsiz kalırsa (senin köyünde sana birkaç gün tanınır)
	var bekle := 6 if String(o["vid"]) == Progress.home() and uygun() else 3
	if bugun() - int(o["gun"]) >= bekle and randf() < 0.1:
		var js: Array = _kisiler(String(o["vid"])).filter(func(p): return int(p["rank"]) >= 2 and String(p["id"]) != String(o["kos"]))
		if js.is_empty():
			return
		var j: Dictionary = js.pick_random()
		if float(j["level"]) * randf_range(0.7, 1.4) >= float(l["level"]):
			WP().log_event(j, Lang.f("misc_brought_down", {"who": String(o["ad"])}))
			if _bos(k):
				_hapse(k, String(o["vid"]))
			if randf() < 0.5:
				LazyFx.g("Capture").npc_jail(l, LazyFx.g("Capture")._npc_where(l, false), Lang.f("talk_caught_by", {"who": String(j["name"])}))
			_bitir(o, Lang.tf("misc_brought_down_man_inside", {"who": String(j["name"]), "who2": String(o["ad"]), "who3": String(k.get("name", "?"))}))
		else:
			j["hurt_t"] = Aging.clock() + 800.0
			o["yuva"] = Missions._spot(String(o["vid"]), 450, 900)
			LazyFx.g("WorldRelations")._news(Lang.tf("misc_ambushed_while_tracking_came_back_wounded", {"who": String(j["name"]), "who2": String(o["ad"])}), Color(1, 0.7, 0.5))


static func _bitir(o: Dictionary, haber: String) -> void:
	(D()["orgs"] as Array).erase(o)
	if haber != "":
		LazyFx.g("WorldRelations")._news(haber, Color(0.75, 0.9, 1.0))


## Köyün kendi hapishanesi: kaçak değil, köylü tutuklu
static func _hapse(p: Dictionary, vid: String) -> void:
	p["missing"] = true
	p["jailed"] = {"at": vid, "t0": Time.get_unix_time_from_system(), "tries": 0}
	WP().log_event(p, "$misc_exposed_as_mole_arrested$")
	WorldDay.clear_person(String(p["id"]))


# ====================================================================== şüphelinin görünen özellikleri
static func sac(p: Dictionary) -> String:
	var v = WP().look_of(p).get("hair", Color(0.1, 0.1, 0.1))
	var c: Color = v if v is Color else Color.html(String(v))
	if c.v < 0.27:
		return "siyah"
	if c.s < 0.2:
		return "beyaz" if c.v > 0.72 else "gri"
	if c.h < 0.03 or c.h > 0.94:
		return "$misc_red$"
	if c.h < 0.115:
		return "kahverengi" if c.v < 0.7 else "turuncu"
	if c.h < 0.19:
		return "$misc_blond$" if c.v > 0.5 else "kahverengi"
	if c.h < 0.45:
		return "$misc_green$"
	return "mavi" if c.h < 0.7 else "mor"


static func ozellik(p: Dictionary, k: String):
	match k:
		"cins": return bool(p["female"])
		"sac": return sac(p)
		"klan": return String(p.get("clan", "")) != ""
		"doga": return String((p["els"] as Array)[0])
		"rutbe": return int(p["rank"]) >= 2
	return null


static func uyar(p: Dictionary, k: String, v) -> bool:
	return String(v) in (p["els"] as Array) if k == "doga" else ozellik(p, k) == v


static func delil_yazi(k: String, v) -> String:
	match k:
		"cins": return T("$misc_narrow_light_footprint_dust_womans_foot$") if v else T("$misc_wide_heavy_footprint_dust_mans_foot$")
		"sac": return Lang.tf("misc_single_hair_caught_lock_spring_colour", {"x": T(String(v))})
		"klan": return T("$misc_seal_undone_way_clans_teach_their$") if v else T("$misc_seal_undone_plain_academy_way_clan$")
		"doga": return Lang.tf("misc_trace_door_fresh_chakra", {"who": DOGA_AD.get(String(v), String(v))})
		"rutbe": return T("$misc_lock_not_forced_only_jonin_hold$") if v else T("$misc_jonin_door_never_opened_they_came$")
	return ""


static func soz_yazi(k: String, v) -> String:
	match k:
		"cins": return T("$misc_never_saw_face_but_heard_whispering$") if v else T("$misc_never_saw_face_but_heard_whispering_2$")
		"sac": return Lang.tf("misc_wind_pulled_hood_back_moment_moon", {"x": T(String(v))})
		"klan": return T("$misc_heard_talk_clan_which_clan_could$") if v else T("$misc_have_no_clan_behind_those_words$")
		"doga": return Lang.tf("misc_dark_saw_flash_open_palm_then", {"x": T(DOGA.get(String(v), String(v)))})
		"rutbe": return T("$misc_other_one_said_jonin_san$") if v else T("$misc_other_one_said_chunin_san$")
	return ""


## Kartta görünen: oyuncu delille bunu karşılaştırır
static func kart_yazi(p: Dictionary) -> Array:
	var els: Array = (p["els"] as Array).map(func(e): return DOGA_AD.get(String(e), String(e)))
	return [T("$menus_female$") if p["female"] else T("$menus_male$"), T(WP().RANK_NAMES[clampi(int(p["rank"]), 0, 3)]),
		(Lang.tf("friends_clan", {"clan": LazyFx.g("ClanPolitics").cn(String(p["clan"]))})) if String(p.get("clan", "")) != "" else T("$clans_none_name$"),
		Lang.tf("misc_hair", {"x": T(sac(p))}), Lang.tf("misc_nature", {"els": ", ".join(PackedStringArray(els))})]


# ====================================================================== dosyanın kurulması
## Olay yeri ilanı asılınca hazırlanır ("taslak"), olay yeri incelenince dosya olur: yerde bulunan izler gerçek delillerdir.
## Dört masum + köstebek: üç delil tek başına yetmez, doğru tanığın sözüyle birlikte yalnız köstebeği bırakır
static func dosya_kur(o: Dictionary) -> bool:
	var k: Dictionary = WP().get_p(String(o["kos"]))
	if not _bos(k):
		return false
	var c: Array = _kisiler(String(o["vid"])).filter(func(p): return String(p["id"]) != String(k["id"]))
	if c.size() < 4:
		return false
	var en := []
	var enp := -1e9
	for deneme in 260:
		c.shuffle()
		var m: Array = c.slice(0, 4)
		var ks := ["cins", "sac", "klan", "doga", "rutbe"]
		ks.shuffle()
		var kalan := m.duplicate()
		var puan := 0.0
		for i in 3:
			var ele := kalan.filter(func(p): return not uyar(p, ks[i], ozellik(k, ks[i])))
			puan += 1.0 if ele.size() in [1, 2] else -2.0
			kalan = kalan.filter(func(p): return uyar(p, ks[i], ozellik(k, ks[i])))
		var son := kalan.filter(func(p): return uyar(p, ks[3], ozellik(k, ks[3])))
		puan += 4.0 if kalan.size() == 1 else (1.0 if kalan.size() == 2 else -3.0)
		puan += 6.0 if son.is_empty() else -8.0 * son.size()
		if puan > enp:
			enp = puan
			en = [m, ks]
	var ks2: Array = en[1]
	var sup: Array = (en[0] as Array).map(func(p): return String(p["id"])) + [String(k["id"])]
	sup.shuffle()
	var delil := []
	for i in 3:
		delil.append([ks2[i], ozellik(k, ks2[i])])
	# yalancı: delillerden birinin tersini söyler (bir masuma uyan değer)
	var yk := ""
	var yv = null
	for i in 3:
		for p in en[0]:
			if not uyar(p, ks2[i], ozellik(k, ks2[i])):
				yk = ks2[i]
				yv = ozellik(p, yk)
	if yk == "":
		yk = "cins"
		yv = not bool(k["female"])
	var bag := ""
	for q in WorldDay._bonds(k):
		if _bos(q) and String(q["village"]) == String(o["vid"]) and not String(q["id"]) in sup:
			bag = String(q["id"])
			break
	var kayit := {}
	for id in sup:
		var p2: Dictionary = WP().get_p(id)
		var a := WorldDay.act_of(p2, "gece")
		if a == "senlik" or (id == String(k["id"]) and a in ACIK):
			a = "ev"
		kayit[id] = a
	o["taslak"] = {"gun": bugun(), "sup": sup, "delil": delil, "soz": [[ks2[3], ozellik(k, ks2[3]), "", true], [yk, yv, bag, false]], "kayit": kayit,
		"bul": {}, "ele": {}, "yuva": 0, "hak": 2, "son": "", "sira": randi() % 2}
	return true


static func _g(o: Dictionary, k: String) -> bool:
	return bool((o["dosya"]["bul"] as Dictionary).get(k, false))


# ====================================================================== görevler
## Görev masasındaki ilan (Missions.board_missions): dosya yoksa olay yeri, varsa sıradaki iz
static func pano(vid: String) -> Array:
	if vid != Progress.home() or not uygun():
		return []
	var o := koyde(vid)
	if o.is_empty() or (o["olay"] as Array).is_empty():
		return []
	if not acik(o):
		return [gorev(o, "yer")] if _taslak(o) else []
	for t in ["yer", "tanik", "kurye"]:
		if not _g(o, t):
			return [gorev(o, t)]
	return [gorev(o, "baskin")] if int(o["dosya"]["yuva"]) > 0 else []


static func _taslak(o: Dictionary) -> bool:
	var t: Dictionary = o.get("taslak", {})
	if not t.is_empty() and String(o["kos"]) in t["sup"] and (t["sup"] as Array).all(func(id): return _bos(WP().get_p(String(id)))):
		return true
	return dosya_kur(o)


static func damga() -> int:
	var o := koyde(Progress.home()) if uygun() else {}
	return 0 if o.is_empty() else hash([o["id"], (o["olay"] as Array).size(), acik(o), (o["dosya"]["bul"] as Dictionary).size() if acik(o) else 0, int(o["dosya"]["yuva"]) if acik(o) else 0]) % 100000


static func gorev(o: Dictionary, tur: String, kim := "") -> Dictionary:
	var vid := String(o["vid"])
	var kage := Missions._inside(vid, 0.0, 0.2)
	var son: Dictionary = (o["olay"] as Array).back()
	var m := {"village": vid, "giver": "Kage", "hook": "Tokumu.done", "tokumu": String(o["id"]), "tis": tur, "rank": "A"}
	var rapor := {"kind": "goto", "at": kage, "r": 18.0, "name": "$progress_kage_tower$", "text": "$akatsuki_report_kage$"}
	match tur:
		"yer":
			m["title"] = T("$misc_tokumu_scene$")
			m["brief"] = Lang.tf("misc_work_organisation_people_only_whisper_about", {"tx": String(son["tx"]), "who": String(o["ad"])})
			m["steps"] = [{"kind": "collect", "at": son["yer"], "item": "ipucu", "n": 3, "spread": 9, "work": "clue", "label": "$missions_f_examine_trail$", "clues": ["prints", "bandana", "ash"],
				"finds": (o["taslak"]["delil"] as Array).map(func(s): return delil_yazi(String(s[0]), s[1])),
				"text": "$misc_examine_traces_scene_3$"}]
		"tanik":
			m["title"] = T("$misc_tokumu_two_witnesses$")
			m["rank"] = "B"
			m["brief"] = T("$misc_two_people_out_street_night_hear$")
			var sz: Array = (o["dosya"]["soz"] as Array).duplicate()
			if int(o["dosya"]["sira"]) == 1:
				sz.reverse()
			var st := []
			for i in 2:
				var s: Array = sz[i]
				var p: Dictionary = WP().get_p(String(s[2]))
				var n: Dictionary = WorldNews._person_npc("tanik%d" % i, p) if _bos(p) else Missions._npc("tanik%d" % i, _tanik_ad(o, i), "civ", vid)
				_ad_yaz(s, String(n["name"]))
				st.append({"kind": "talk", "at": Missions._inside(vid, 0.2, 0.6), "npc": n, "busy": "sweep" if p.is_empty() else "", "text": Lang.tf("misc_hear_witness", {"who": String(n["name"])}),
					"say": soz_yazi(String(s[0]), s[1]), "choices": [
						{"label": T("$misc_sure$"), "reply": T("$misc_dark_but_am_not_blind_said$")},
						{"label": T("$misc_do_not_tell_anyone_but$"), "reply": T("$misc_have_lost_enough_sleep_already_who$")}]})
			m["steps"] = st
		"kurye":
			var yv: Array = o["yuva"]
			var ta := Missions._near_spot(yv, 190, 240)
			m["title"] = T("$misc_tokumu_night_courier$")
			m["brief"] = Lang.tf("misc_courier_passes_outside_village_midnight_do", {"who": String(o["ad"])})
			m["steps"] = [{"kind": "goto", "at": Missions._near_spot(ta, 25, 40), "r": 14.0, "night": true, "name": T("$misc_couriers_path$"), "text": T("$misc_night_go_path_courier_will_take$")},
				{"kind": "tail", "at": ta, "to": yv, "enemy": "rogue", "suspect": {"name": T("$misc_courier$"), "hp": 900.0, "level": 30, "power": 2.0, "flee": true},
					"text": T("$misc_follow_courier_afar_stay_out_sight$")}]
		"yuzles":
			var p3: Dictionary = WP().get_p(kim)
			m["kim"] = kim
			m["title"] = T("$misc_tokumu_confrontation$")
			m["brief"] = Lang.tf("misc_name_file_if_wrong_cannot_take", {"who": String(p3["name"])})
			m["steps"] = [{"kind": "talk", "at": Missions._inside(vid, 0.3, 0.65), "npc": WorldNews._person_npc("supheli", p3), "text": Lang.tf("misc_confront", {"who": String(p3["name"])}),
				"say": T("$misc_hour_face_what_did_something_happen$"), "choices": [
					{"label": T("$misc_where_night$"), "reply": Lang.tf("misc_night_why_do_ask", {"who": T(savunma(o, kim))})},
					{"label": Lang.tf("misc_have_heard_name", {"who": String(o["ad"])}), "reply": T("$misc_there_anyone_who_hasnt_even_children$")}]}]
		"baskin":
			var l: Dictionary = WP().get_p(String(o["lider"]))
			var dy: Dictionary = o["dosya"]
			var kacar: bool = int(dy["yuva"]) < 2 and randf() < 0.45
			var n2 := clampi(2 + int(o["guc"]), 3, 6)
			if String(dy["son"]) == "cift":
				n2 = n2 + 2 if dy.get("ihanet", false) else maxi(2, n2 - 2)
			m["rank"] = "S"
			m["title"] = Lang.tf("misc_tokumu_hideout", {"who": String(o["ad"])})
			m["brief"] = Lang.tf("misc_know_where_hideout_their_leader_bingo", {"who": String(l.get("name", "?"))})
			m["kacti"] = kacar
			m["steps"] = [{"kind": "goto", "at": Missions._near_spot(o["yuva"], 100, 140), "r": 14.0, "night": true, "name": T("$misc_near_hideout$"), "text": T("$misc_reach_hideout_night$")},
				{"kind": "kill", "at": o["yuva"], "enemy": "rogue", "n": n2, "camp": true, "lair": "yuva", "text": Lang.tf("misc_break_up_hideout", {"who": String(o["ad"])}),
					"boss": {"name": Lang.tf("misc_deputy", {"who": String(o["ad"])}), "hp": 2200.0, "level": 40, "power": 2.5} if kacar else {"name": String(l.get("name", "?")), "person": String(o["lider"])}},
				rapor]
	return m


static func _tanik_ad(o: Dictionary, i: int) -> String:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s|tanik%d" % [o["id"], i])
	return LazyFx.g("MissionGen")._person(r)


## Tanığın adı söze yazılır (dosyada kim ne dedi görünsün): söz = [özellik, değer, kişi kimliği, doğru mu, ad]
static func _ad_yaz(s: Array, ad: String) -> void:
	while s.size() < 5:
		s.append("")
	s[4] = ad


## Şüphelinin o gece için söylediği yer
static func savunma(o: Dictionary, id: String) -> String:
	return {"nobet": "$misc_gate_watch$", "devriye": "$misc_patrol_2$", "cati": "$misc_rooftop_watch$", "hasta": "$misc_hospital_bed$", "gorev": "$misc_not_even_village_mission$",
		"antrenman": "$misc_training_alone_field$", "meyhane": "$misc_drinking_alone$"}.get(String(o["dosya"]["kayit"].get(id, "ev")), "$misc_home_asleep$")


# ====================================================================== sonuçlar (Missions._call_hook)
static func done(m: Dictionary, ok: bool) -> void:
	var o := org(String(m.get("tokumu", "")))
	if o.is_empty():
		return
	var tur := String(m.get("tis", ""))
	if not ok:
		if tur in ["kurye", "baskin"]:
			_tasin(o)
			Hud.msg(Lang.tf("misc_has_moved_hideout_trail_must_picked", {"who": String(o["ad"])}), Color(1, 0.7, 0.5), 6.0)
		return
	if not acik(o):
		if tur != "yer" or not o.has("taslak"):
			return
		o["dosya"] = o["taslak"]
		o["dosya"]["gun"] = bugun()
		o.erase("taslak")
	var d: Dictionary = o["dosya"]
	match tur:
		"yer":
			d["bul"]["yer"] = true
			_bildir(o, T("$misc_three_traces_file_five_people_could$"))
		"tanik":
			d["bul"]["tanik"] = true
			_bildir(o, T("$misc_both_statements_file_traces_do_not$"))
		"kurye":
			d["bul"]["kurye"] = true
			var fl: Dictionary = m.get("flags", {})
			d["yuva"] = maxi(int(d["yuva"]), 1 if fl.get("detected", false) or fl.get("tail_lost", false) else 2)
			_bildir(o, T("$misc_saw_hideout_no_one_saw$") if int(d["yuva"]) == 2 else T("$misc_know_where_hideout_but_courier_saw$"))
		"yuzles":
			_hukum(o, String(m["kim"]))
		"baskin":
			_son(o, m)


static func _bildir(o: Dictionary, tx: String) -> void:
	Hud.dialog(Lang.tf("misc_case", {"who": String(o["ad"])}), tx, [{"label": T("$misc_open_case$"), "cb": func(): ac()}, {"label": T("$akatsuki_later$"), "cb": func(): pass}])


static func ac() -> void:
	LazyFx.g("TokumuPanel").ac()


static func _tasin(o: Dictionary) -> void:
	o["yuva"] = Missions._spot(String(o["vid"]), 450, 900)
	if acik(o):
		o["dosya"]["yuva"] = 0
		(o["dosya"]["bul"] as Dictionary).erase("kurye")


## Nöbet defteri: masada okunur; yanında başkası olanlar temize çıkar
static func defter(o: Dictionary) -> void:
	o["dosya"]["bul"]["defter"] = true


static func defter_yazi(o: Dictionary, id: String) -> String:
	var a := String(o["dosya"]["kayit"].get(id, "ev"))
	return {"nobet": T("$misc_gate_watch_night_partner_confirms$"), "devriye": T("$misc_patrol_night_team_confirms$"), "cati": T("$misc_rooftop_watch_night_signed_book$"),
		"hasta": T("$misc_hospital_night_bed_occupied$"), "gorev": T("$misc_outside_village_night_mission$")}.get(a, T("$misc_no_entry_night$"))


static func temiz(o: Dictionary, id: String) -> bool:
	return _g(o, "defter") and String(o["dosya"]["kayit"].get(id, "ev")) in ACIK


## Tanığın yüzüne vurmak: yalancıysa çözülür ve yuvayı söyler; doğru söylemişse gücenir
static func yuzune_vur(o: Dictionary, i: int) -> void:
	var s: Array = o["dosya"]["soz"][i]
	o["dosya"]["bul"]["vurdu"] = true
	if bool(s[3]):
		Missions._rep(String(o["vid"]), -4)
		Hud.dialog(String(s[4]), T("$misc_told_what_saw_thanks_do_not$"), [{"label": T("$misc_back_case$"), "cb": func(): ac()}])
		return
	o["dosya"]["bul"]["yalan"] = true
	o["dosya"]["yuva"] = maxi(1, int(o["dosya"]["yuva"]))
	var p: Dictionary = WP().get_p(String(s[2]))
	Hud.dialog(String(s[4]), (T("$misc_lied_wanted_protect_someone_only_person$") if not p.is_empty()
		else T("$misc_lied_they_left_purse_door_childs$")), [{"label": T("$misc_back_case$"), "cb": func(): ac()}])


# ====================================================================== hüküm
static func _hukum(o: Dictionary, id: String) -> void:
	var p: Dictionary = WP().get_p(id)
	var d: Dictionary = o["dosya"]
	var vid := String(o["vid"])
	var fid: String = WorldDay.friend_of(id)
	if id != String(o["kos"]):
		p["loyalty"] = maxi(0, int(p.get("loyalty", 60)) - 20)
		WP().log_event(p, "$misc_accused_being_mole_innocent$")
		Missions._rep(vid, -8)
		if fid != "":
			LazyFx.g("Friends").add_bond(fid, -15, true)
		d["ele"][id] = true
		d["hak"] = int(d["hak"]) - 1
		o["guc"] = mini(5, int(o["guc"]) + 1)
		_tasin(o)
		var son: bool = int(d["hak"]) <= 0
		var tx := T("$misc_have_bled_village_read_file_properly$")
		if son:
			tx += "\n\n" + Lang.tf("misc_wrong_second_time_took_case", {"kage": Kage.kage_name(vid)})
			o.erase("dosya")
			o["gun"] = bugun()
		else:
			tx += "\n\n" + T("$misc_wrong_organisation_heard_moved_hideout_have$")
		Hud.dialog(String(p["name"]), tx, [])
		var ky := _yanimda(String(p["name"]))
		if ky != null:
			ky.line = T("$misc_have_nothing_left_say$")
		return
	var op := [{"label": T("$misc_under_arrest_show_hands$"), "cb": func(): _tutukla(o, p)},
		{"label": T("$misc_now_will_bring_them_what_write$"), "cb": func():
			d["son"] = "cift"
			d["yuva"] = 2
			var kc := _yanimda(String(p["name"]))
			if kc != null:
				kc.line = T("$misc_we_should_not_seen_here_if$")
			d["ihanet"] = randf() < (0.12 if fid != "" or int(p.get("loyalty", 60)) >= 45 else 0.4)
			Hud.dialog(String(p["name"]), T("$misc_all_right_will_tell_where_hideout$"), [{"label": T("$misc_open_case$"), "cb": func(): ac()}])},
		{"label": T("$misc_leave_village_tonight_never_saw$"), "cb": func():
			d["son"] = "kac"
			d["yuva"] = 2
			if fid != "":
				LazyFx.g("Friends").add_bond(fid, 20, true)
			WP().defect(p, "$misc_fled_village_after_being_exposed_as$")
			WorldDay.clear_person(String(p["id"]))
			var kk := _yanimda(String(p["name"]))
			if kk != null:
				kk.line = ""
				MissionWork.I().walk_off(kk)
			if randf() < 0.35:
				Missions._rep(vid, -15)
				Hud.msg(T("$misc_gate_guard_saw_two_kage_heard$"), Color(1, 0.65, 0.45), 6.0)
			Hud.dialog(String(p["name"]), T("$misc_do_not_know_why_doing_hideout$"), [{"label": T("$misc_open_case$"), "cb": func(): ac()}])}]
	Hud.dialog(String(p["name"]), itiraf(p), op)


## İtiraf, kişinin gerçek hâlinden
static func itiraf(p: Dictionary) -> String:
	if p.get("grief", false):
		var c: Dictionary = WP().get_p(String(p.get("close", "")))
		if not c.is_empty() and not WP().alive(c):
			return Lang.tf("misc_when_died_village_put_up_stone", {"who": String(c["name"])})
		return T("$misc_loss_village_put_up_stone_all$")
	if WorldDay.dream(p) in ["guc", "intikam"]:
		return T("$misc_waited_turn_village_years_they_gave$")
	if not LazyFx.g("WorldKin").kids_of(p).is_empty():
		return T("$misc_they_knew_childs_way_home_hour$")
	return T("$misc_first_time_only_left_window_open$")


## Yüzleştiğin kişi: görev bitince de bir süre orada durur
static func _yanimda(ad: String) -> QuestNPC:
	for n in Game.get_tree().get_nodes_in_group("talkers"):
		if n is QuestNPC and n.display == ad and Game.player != null and n.global_position.distance_to(Game.player.global_position) < 60.0:
			return n
	return null


## Karşı koymadı: nöbetçiye teslim edilir (ekran kararır, kişi götürülmüştür)
static func _goturuldu(ad: String) -> void:
	var II = Interiors.inst
	await II._fade(1.0, 0.3)
	var n := _yanimda(ad)
	if n != null:
		n.queue_free()
	await Game.get_tree().create_timer(0.4).timeout
	await II._fade(0.0, 0.4)


static func _tutukla(o: Dictionary, p: Dictionary) -> void:
	var d: Dictionary = o["dosya"]
	var vid := String(o["vid"])
	d["son"] = "tutuk"
	d["yuva"] = maxi(1, int(d["yuva"]))
	if WorldDay.friend_of(String(p["id"])) != "" or int(p.get("loyalty", 60)) >= 45 or randf() < 0.35:
		_hapse(p, vid)
		Hud.dialog(String(p["name"]), T("$misc_will_not_resist_wish_could_have$"), [{"label": T("$misc_hand_over_guards$"), "cb": func():
			await _goturuldu(String(p["name"]))
			ac()}])
		return
	var pl = Game.player
	var AN = LazyFx.g("TakimAntrenman").I()
	WorldDay.clear_person(String(p["id"]))
	var g := _yanimda(String(p["name"]))   # konuştuğun kişi dövüşçüye dönüşür, yerinde kopyası kalmaz
	var yer: Vector3 = pl.global_position + Vector3(4, 0.2, 0)
	if g != null:
		yer = g.global_position + Vector3.UP * 0.1
		g.queue_free()
	var e: Enemy = AN._rakip(WP().arch_of(p), yer)
	Hud.banner(T("$misc_resisting_arrest$"), Lang.tf("misc_will_not_surrender_capture_do_not", {"who": String(p["name"])}), Color(1, 0.6, 0.45))
	var s: float = await AN._dovus_bekle(e, 240.0)
	if s >= 1.0:
		_hapse(p, vid)
		Hud.banner(T("$misc_mole_caught$"), String(p["name"]), Color(0.7, 0.95, 0.75))
	else:
		WP().defect(p, "$misc_fought_way_out_village_after_being$")
		Hud.banner(T("$misc_mole_escaped$"), Lang.tf("misc_vanished_over_rooftops_rogue_now", {"who": String(p["name"])}), Color(1, 0.6, 0.45))
	Game.save_soon()


# ====================================================================== baskından sonra
static func _son(o: Dictionary, m: Dictionary) -> void:
	var d: Dictionary = o["dosya"]
	var vid := String(o["vid"])
	var k: Dictionary = WP().get_p(String(o["kos"]))
	var l: Dictionary = WP().get_p(String(o["lider"]))
	var kok: bool = String(d["son"]) == ""
	var tx: String = Lang.tf("misc_no_more", {"who": String(o["ad"])})
	if m.get("kacti", false):
		tx += " " + Lang.tf("misc_but_not_hideout_will_return_one", {"who": String(l.get("name", "?"))})
	else:
		tx += " " + Lang.tf("misc_their_leader_gone_too", {"who": String(l.get("name", "?"))})
	if kok:
		tx += "\n\n" + T("$misc_never_found_their_man_inside_hand$")
		D()["kok"][vid] = String(o["kos"])
	else:
		D()["kok"].erase(vid)
		if String(d["son"]) == "cift" and _bos(k):
			if d.get("ihanet", false):
				tx += "\n\n" + Lang.tf("misc_told_them_coming_they_waiting", {"who": String(k["name"])})
				_hapse(k, vid)
			else:
				k["loyalty"] = mini(100, int(k.get("loyalty", 50)) + 25)
				WP().log_event(k, "$misc_worked_village_as_double_agent_pardoned$")
				tx += "\n\n" + Lang.tf("misc_kept_bargain_name_will_not_stay", {"who": String(k["name"])})
	tx += "\n\n" + Lang.tf("misc_found_ledger_hideout_lists_who_sold", {"village": WP().vname(_alici(vid))})
	D()["cozulen"] = int(D()["cozulen"]) + (0 if kok else 1)
	Missions._rep(vid, 6 if kok else 16)
	Progress.add_ryo(1500 if kok else 4000)
	LazyFx.g("Journal").add(Lang.tf("misc_brought_down_2", {"who": String(o["ad"])}), "milestone")
	_bitir(o, Lang.tf("misc_has_brought_down", {"who": String(o["ad"])}))
	var al := _alici(vid)
	Hud.dialog(Kage.kage_name(vid), tx, [
		{"label": T("$misc_give_ledger_kage$"), "cb": func():
			Missions._rep(vid, 10)
			LazyFx.g("WorldRelations").change(vid, al, -5)
			Hud.dialog(Kage.kage_name(vid), Lang.tf("misc_will_keep_desk_next_time_envoy", {"village": WP().vname(al)}), [])},
		{"label": T("$misc_sell_ledger_buyer$"), "cb": func():
			Progress.add_ryo(6000)
			if randf() < 0.4:
				Missions._rep(vid, -25)
				Hud.dialog(Kage.kage_name(vid), T("$misc_hear_they_have_ledger_either_lost$"), [])
			else:
				Hud.msg(T("$misc_no_one_asked_any_questions_6$"), Color(1, 0.85, 0.5), 5.0)},
		{"label": T("$misc_burn_ledger_also_holds_names_people$"), "cb": func():
			for q in _kisiler(vid).slice(0, 6):
				q["loyalty"] = mini(100, int(q.get("loyalty", 60)) + 8)
			Hud.msg(T("$misc_few_people_slept_well_night_villages$"), Color(0.75, 0.95, 0.8), 6.0)}])
	Game.save_soon()


static func _alici(vid: String) -> String:
	var WR = LazyFx.g("WorldRelations")
	var en := ""
	for v in WR.GREAT:
		if v != vid and (en == "" or WR.rel(vid, v) < WR.rel(vid, en)):
			en = v
	return en
