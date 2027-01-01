class_name Kin
extends RefCounted
## Kendi ailen: baban, annen ve bir kardeşin köyde yaşar (kalıcı Friends kaydı; "kin" alanı: baba / anne / kardeş).
## · Bekârken aynı evde yaşarsınız: annen evin sahibidir (karşılar, yemek yapar, sofra kurar), baban ve kardeşin akşam evdedir.
## · Baban: bildiğini öğretir (klan tekniği, yoksa avuçlarına taijutsu çalışması) — KinScene.lesson
## · Annen: yolda görürse bento verir, sarılır — KinScene.bento / hug
## · Kardeşin: kendi hızında güçlenir; kapışmaların skoru tutulur (idman maçı sistemi)

const LESSON_CD := 600.0
const BENTO_CD := 600.0
## Aile her yeni oyunda rastgele kurulur (kader): iki ebeveyn / babasız / annesiz / yetim, 0-3 kardeş, yetimde bakıcı akraba.
## Kayıt anahtarları (kin_ids); kişinin kendi "kin" alanı kardeşlerde hep "kardeş"tir.
const SIBS := ["kardeş", "kardeş2", "kardeş3"]
const KEYS := ["anne", "baba", "bakıcı", "kardeş", "kardeş2", "kardeş3"]
const CARE := {"nine": [true, "$misc_grandmother$", "$talk_grandma$", "$misc_grandmother_2$"], "dede": [false, "$family_grandfather$", "$talk_grandpa$", "$misc_grandfather$"],
	"teyze": [true, "$friends_aunt$", "$misc_auntie$", "$misc_aunt$"], "amca": [false, "$friends_uncle_2$", "$misc_uncle$", "$misc_uncle_2$"]}
const LOST := {
	"baba": ["$misc_father_held_bridge_border_caravan_got$", "$misc_night_flood_father_brought_two_children$",
		"$misc_fathers_lungs_worn_out_mine_dust$"],
	"anne": ["$misc_year_sickness_mother_never_left_her$", "$misc_mother_caught_avalanche_mountain_road_letters$",
		"$misc_mother_never_recovered_after_born_she$"],
	"ikisi": ["$misc_mother_father_left_same_mission_only$", "$misc_when_neighborhood_burned_parents_passed_out$",
		"$misc_mother_father_fell_northern_border_same$"]}


static func pr() -> Dictionary:
	return Game.profile


static func id_of(rel: String) -> String:
	var ids: Dictionary = pr().get("kin_ids", {})
	var id = String(ids.get(rel, ""))
	return id if id != "" and Friends.all().has(id) else ""


static func alive(rel: String) -> bool:
	var id = id_of(rel)
	return id != "" and not String(Friends.all()[id].get("status", "")) in ["öldü", "ölü"]


## Yaşayan ilk kişi (sıraya göre); ağabey / abla yalnız büyükse sayılır
static func _first(order: Array) -> String:
	for rel in order:
		if alive(rel) and (not rel in SIBS or Friends.all()[id_of(rel)].get("elder", false)):
			return id_of(rel)
	return ""


## Evi çekip çeviren: annen, yoksa baban, yoksa bakıcın, yoksa ağabeyin / ablan ("" = evde tek başınasın)
static func head() -> String:
	return _first(["anne", "baba", "bakıcı"] + SIBS)


## Sana ders veren: baban, yoksa ağabeyin / ablan, yoksa annen ya da bakıcın
static func teacher() -> String:
	return _first(["baba"] + SIBS + ["anne", "bakıcı"])


## Kardeşinle kapışma skoru [sen, o]
static func score(id: String) -> Array:
	return pr().get("sib_score", [0, 0]) if id == id_of("kardeş") else Friends.all().get(id, {}).get("sib_score", [0, 0])


## "Babam", "Ablam"... (günlük ve bilgi yazıları)
static func my_word(id: String) -> String:
	var f: Dictionary = Friends.all().get(id, {})
	match String(f.get("kin", "")):
		"baba": return "$talk_my_father$"
		"anne": return "$talk_my_mother$"
		"bakıcı": return String(CARE.get(String(f.get("care", "")), CARE["nine"])[3])
		"kardeş": return ("$misc_older_sister_2$" if Lineage.fem(f) else "$misc_older_brother_2$") if f.get("elder", false) else "$family_my_sibling_2$"
	return String(f.get("name", ""))


static func roll_fate() -> Dictionary:
	var r = randf()
	var ev = "ikisi" if r < 0.55 else "babasız" if r < 0.70 else "annesiz" if r < 0.83 else "yetim"
	var q = randf()
	var n = 0 if q < 0.24 else 1 if q < 0.62 else 2 if q < 0.87 else 3
	var sib: Array = []
	for i in n:
		sib.append({"f": randf() < 0.5, "elder": randf() < 0.5})
	sib.sort_custom(func(a, b): return a["elder"] and not b["elder"])
	var care = ""
	if ev == "yetim":
		var big: bool = n > 0 and bool(sib[0]["elder"])
		if randf() < (0.35 if big else 0.65) or (n > 0 and not big):   # küçük kardeşlerle tek başına bırakılmazsın
			care = String(CARE.keys().pick_random())
	return {"ev": ev, "sib": sib, "care": care}


## Evde kalan aileden biri mi (sağ, köyde, kaçak / hapiste değil)
static func lives_home(rel: String) -> bool:
	var f: Dictionary = Friends.all().get(id_of(rel), {})
	return not f.is_empty() and String(f.get("status", "")) == "" and String(f.get("village", Progress.home())) == Progress.home()


## Konoha / Suna evinde serili futonlar: 0 evi çeviren, 1 öbür yetişkin, 2-4 kardeşler (evliysen aile kendi evindedir: boş)
static func beds() -> Array:
	var sp = Friends.spouse_id()
	var h = head()
	if h == "" or (sp != "" and String(Friends.all().get(sp, {}).get("status", "-")) == ""):
		return []
	var o: Array = [0]
	var si := 2
	for rel in KEYS:
		if id_of(rel) == h or not lives_home(rel):
			continue
		if rel in SIBS:
			o.append(si)
			si += 1
		elif not 1 in o:
			o.append(1)
	return o


## Kaderin kısa anlatımı (oyun başında ve günlükte)
static func fate_text() -> String:
	var fa: Dictionary = pr().get("kin_fate", {})
	if fa.is_empty():
		return ""
	var L = LazyFx.g("Lang")
	var o: Array = []
	if String(fa.get("lost", "")) != "":
		o.append(L.t(String(fa["lost"])))
	var h = head()
	if h == "":
		o.append(L.t("$misc_there_no_one_home_but_sometimes$"))
	elif String(fa["ev"]) == "yetim":
		o.append(Lang.tf("family_looks_after", {"care": String(Friends.all()[h]["name"])}))
	elif String(fa["ev"]) != "ikisi":
		o.append(Lang.tf("misc_keeps_household_going_now", {"who": String(Friends.all()[h]["name"])}))
	var n: int = (fa["sib"] as Array).size()
	o.append(L.t("$family_have_no_siblings$") if n == 0 else L.t("$family_have_one_sibling$") if n == 1 else Lang.tf("family_have_siblings", {"n": n}))
	return " ".join(PackedStringArray(o))


static func rel_of(id: String) -> String:
	return String(Friends.all().get(id, {}).get("kin", ""))


## Kardeşin sana göre adı (unvan, aile ağacı, haber cümlesi)
static func sib_word(fem: bool, elder := false) -> String:
	if elder:
		return "$misc_older_sister$" if fem else "$misc_older_brother$"
	return "$friends_your_sister$" if fem else "$friends_your_brother$"


## Hitap: kardeş için ağabey / abla
static func call_name(id: String) -> String:
	var f: Dictionary = Friends.all().get(id, {})
	match String(f.get("kin", "")):
		"baba": return "$family_dad$"
		"anne": return "$family_mom$"
		"kardeş":
			if f.get("elder", false):
				return "$family_older_sister$" if String(f.get("look", {}).get("gender", "m")) == "f" else "$family_older_brother$"
			return String(f.get("name", "")).split(" ")[-1]
		"bakıcı": return String(CARE.get(String(f.get("care", "")), CARE["nine"])[2])
	return String(f.get("name", ""))


static func _col(v, def: Color) -> Color:
	return KidLife._col(v, def)


## Aile bir kez kurulur (eski kayıtlarda da): görünüşleri senden türetilir
static func ensure() -> void:
	if pr().is_empty() or pr().get("kin_made", false):
		return
	pr()["kin_made"] = true
	var me: Dictionary = pr().get("look", {})
	var d = CharacterModel.default_look()
	var clan = String(pr().get("clan", "none"))
	if clan == "none":
		clan = ""
	var vid = Progress.home()
	var sur = ClanWorld.clan_name(clan) if clan != "" else ""
	var hair = _col(me.get("hair"), d["hair"])
	var eye = _col(me.get("eye"), d["eye"])
	var skin = _col(me.get("skin"), d["skin"])
	var hair_dad = randf() < 0.5   # saçın babandan, gözün annenden (ya da tersi)
	var ids = {}
	var fate: Dictionary = pr().get("kin_fate", {})
	var told = fate.is_empty() or pr().get("hayat_modu", false)   # hikâyeli köken (Ame yetimi) kendi kaderini verir, burada anlatılmaz
	if fate.is_empty():
		fate = roll_fate()
		pr()["kin_fate"] = fate
	var ev = String(fate["ev"])
	# [anahtar, kadın mı, kıyafet, rütbe, bağ, unvan, büyük kardeş mi, öldü mü]
	var defs = [["baba", false, "jonin", 2, 85, "$misc_father$", false, ev in ["babasız", "yetim"]], ["anne", true, "chunin", 1, 90, "$family_mother$", false, ev in ["annesiz", "yetim"]]]
	if String(fate["care"]) != "":
		var ca: Array = CARE[String(fate["care"])]
		defs.append(["bakıcı", ca[0], "chunin", 1, 85, ca[1], false, false])
	for i in mini((fate["sib"] as Array).size(), SIBS.size()):
		var sb: Dictionary = fate["sib"][i]
		defs.append([SIBS[i], sb["f"], "genin", 0, 60, ("$misc_older_sister$" if sb["f"] else "$misc_older_brother$") if sb["elder"] else "$friends_sibling$", sb["elder"], false])
	for df in defs:
		var is_sib: bool = String(df[0]) in SIBS
		var fem: bool = df[1]
		var lk = ClanWorld.clan_look(clan, String(df[2]), vid, fem, "adult")
		lk["skin"] = skin.lerp(_col(lk.get("skin"), skin), 0.25)
		match "kardeş" if is_sib else String(df[0]):
			"baba":
				if hair_dad:
					lk["hair"] = hair
				else:
					lk["eye"] = eye
				lk["beard"] = randf() < 0.6
			"anne":
				if hair_dad:
					lk["eye"] = eye
				else:
					lk["hair"] = hair
			"bakıcı":
				lk["eye"] = eye
			"kardeş":
				lk["hair"] = hair if randf() < 0.7 else hair.darkened(0.25)
				lk["eye"] = eye
		var given = String((ClanWorld.GIVEN_F if fem else ClanWorld.GIVEN_M).pick_random())
		for _r in 8:   # aile içinde aynı ad olmaz (kardeş annesiyle aynı adı alıyordu)
			if not ids.values().any(func(oid): return String(Friends.all()[oid]["name"]).ends_with(" " + given) or String(Friends.all()[oid]["name"]) == given):
				break
			given = String((ClanWorld.GIVEN_F if fem else ClanWorld.GIVEN_M).pick_random())
		var id = Friends._make_friend(("%s %s" % [sur, given]) if sur != "" else given, clan, lk, int(df[4]), String(df[5]))
		var f: Dictionary = Friends.all()[id]
		f["kin"] = "kardeş" if is_sib else String(df[0])
		if String(df[0]) == "bakıcı":
			f["care"] = String(fate["care"])
		f["rank"] = int(df[3])
		f["loyalty"] = 95
		# yeni oyun evde başlar: ev halkı ilk saatlerde evde (2026-12-12 oyuncu: "başlangıçta bile evde kimse yok" — Suna / Kiri'de
		# işler hemen rastgele dağılıyor, ailen görevde / nöbette çıkıyordu); süre bitince günlük işlerine döner
		f["job"] = "evde"
		f["job_until"] = Time.get_unix_time_from_system() + 900.0
		if bool(df[7]):   # sen küçükken öldü: mezarda, aile listesinde görünür
			f["status"] = "öldü"
			f["buried"] = true
			f["job_until"] = 0.0
		if is_sib:
			var elder: bool = df[6]
			f["elder"] = elder
			if elder and ev == "yetim" and String(fate["care"]) == "" and String(df[0]) == SIBS[0]:
				f["guard"] = true   # sana bakan ağabey / abla: yetişkin yaşta
			f.erase("born_t")   # yaş "elder" bilinmeden kurulmuş olabilir: yeniden, ağabey/abla senden büyük olacak şekilde
			f["pupil_lv"] = 12.0 if elder else 6.0
			f["taught"] = []
		f["family"] = [{"rel": "Kardeşi" if is_sib else "$misc_nephew_niece$" if String(fate["care"]) in ["teyze", "amca"] and String(df[0]) == "bakıcı" else "$misc_grandchild$" if String(df[0]) == "bakıcı" else "$misc_their_child$", "name": Lang.f("friends_you", {"who": pr().get("name", "")}), "alive": true}]
		ids[String(df[0])] = id
	for k0 in ids:
		goz_kur(Friends.all()[ids[k0]])
	pr()["kin_ids"] = ids
	pr()["sib_score"] = [0, 0]
	if told:
		_start_goods(ev)


## Başlangıç: tek maaşlı ya da maaşsız evde para az; ama gidenlerden kalan bir şey vardır
static func _start_goods(ev: String) -> void:
	var fate: Dictionary = pr()["kin_fate"]
	if ev != "ikisi":
		fate["lost"] = String((LOST[{"babasız": "baba", "annesiz": "anne", "yetim": "ikisi"}[ev]] as Array).pick_random())
	if int(pr().get("story", 0)) == 0 and int(pr().get("rank", 0)) == 0 and int(pr().get("ryo", 0)) == 150 and not pr().get("hayat_modu", false):   # yalnız taze oyun; eski kayda dokunulmaz
		pr()["ryo"] = int({"ikisi": 170, "babasız": 120, "annesiz": 120, "yetim": 80}[ev])
		var inv: Dictionary = pr()["inventory"]
		if ev in ["babasız", "yetim"]:
			inv["kunai"] = int(inv.get("kunai", 0)) + 4   # babanın kunai kesesi
		if ev in ["annesiz", "yetim"]:
			inv["salve"] = int(inv.get("salve", 0)) + 3   # annenin merhem kutusu
	LazyFx.g("Journal").add(fate_text(), "milestone")


# ------------------------------------------------------------------ aile gözleri ve gücü (2026-12-31 oyuncu bildirimi)
## Dünya kaydı (wid) olmayan yakınların (aile, mezun çocuk) gözü burada kurulur ve gelişir; dünya kaydı olanınki WorldDay.goz_esle ile gelir.
## Kanon: Byakugan / Ketsuryūgan doğuştan, Sharingan herkeste açılmaz; ölüm kalım anında ya da büyük kayıpta uyanır, tomoe kazanır.
static func guc(f: Dictionary) -> float:
	if f.has("pupil_lv"):
		return float(f["pupil_lv"])
	var lr: Array = WorldPeople.RANK_LV[clampi(int(f.get("rank", 0)), 0, 3)]
	return (float(lr[0]) + float(lr[1])) * 0.5


static func _soy_goz(f: Dictionary) -> int:
	return int(ClanWorld.EYE_KIND.get(String(f.get("clan", "")), 0))


## Kayıt başına bir kez (eski kayıtlar da): ebeveynin kendi Gücü, klanın gözü
static func goz_kur(f: Dictionary) -> void:
	if f.get("goz_kur", false):
		return
	f["goz_kur"] = true
	if String(f.get("kin", "")) in ["baba", "anne", "bakıcı"] and not f.has("pupil_lv"):
		var lr: Array = WorldPeople.RANK_LV[clampi(int(f.get("rank", 0)), 0, 3)]
		f["pupil_lv"] = float(randi_range(int(lr[0]), int(lr[1]))) + float(f.get("idman", 0.0))   # oyuncunun Gücüne bağlı değil: bir gün onu geçersin
	if not f.has("kin") or f.has("eye_sides") or int((f.get("eye", [0, 0]) as Array)[0]) > 0:
		return
	var k := _soy_goz(f)
	if k in [2, 3]:
		f["eye"] = [k, clampi(1 + int(guc(f)) / 50, 1, 3)]
	elif k == 1 and randf() < 0.35 + int(f.get("rank", 0)) * 0.18:
		f["eye"] = [1, clampi(1 + int(guc(f)) / 45, 1, 3)]


## Sharingan bir adım ilerler: uyanır, tomoe kazanır, (yas) Mangekyō olur. neden: "calisma" | "yara" | "yas"
static func goz_ilerle(f: Dictionary, neden: String, kim := "") -> bool:
	if _soy_goz(f) != 1 or f.has("eye_sides") or f.has("wid") or String(f.get("status", "")) == "öldü":
		return false
	var e: Array = f.get("eye", [0, 0])
	var L = LazyFx.g("Lang")
	var g := guc(f)
	var txt := ""
	if int(e[0]) == 0 and (neden != "calisma" or g >= 25.0):
		f["eye"] = [1, 1]
		txt = Lang.f("misc_their_sharingan_has_awakened", {"who": Lang.who(f)})
	elif int(e[0]) == 1 and int(e[1]) < 3 and (neden == "yas" or g >= 30.0 + int(e[1]) * 25):
		f["eye"] = [1, int(e[1]) + 1]
		txt = Lang.f("misc_their_sharingan_now_has_n_tomoe", {"who": Lang.who(f), "n": int(e[1]) + 1})
	elif int(e[0]) == 1 and int(e[1]) >= 3 and neden == "yas" and randf() < 0.6:
		f["eye"] = [4, 3]
		txt = Lang.f("misc_grief_awakened_their_mangekyo_sharingan", {"who": Lang.who(f)})
	else:
		return false
	var nm := String(f.get("name", ""))
	var ek: String = {"yara": L.t("$misc_they_came_back_edge_death$"), "yas": Lang.tf("misc_losing_changed_them", {"who": kim})}.get(neden, "")
	Friends.log_event(f, (txt + " " + ek).strip_edges())
	Hud.msg((txt + " " + ek).strip_edges(), Color(0.95, 0.45, 0.4), 6.0)
	return true


static var _goz_t := 0.0
static func _goz_nabiz(dt: float) -> void:
	_goz_t -= dt
	if _goz_t > 0.0:
		return
	_goz_t = 3.0
	var fs: Dictionary = Friends.all()
	var ilk: bool = not pr().get("yas_kur", false)
	pr()["yas_kur"] = true
	for id in fs:
		var f: Dictionary = fs[id]
		goz_kur(f)
		if String(f.get("status", "")) == "öldü":
			if not f.get("yas_ok", false):
				f["yas_ok"] = true
				if not ilk and LazyFx.g("KinDrama").is_family(String(id)):
					_yas(String(id), f)
			continue
		if String(f.get("kin", "")) in ["baba", "anne", "bakıcı"] and float(f.get("pupil_lv", 6.0)) < float(WorldPeople.RANK_LV[clampi(int(f.get("rank", 0)), 0, 3)][1]) + 25.0:
			f["pupil_lv"] = float(f.get("pupil_lv", 6.0)) + 3.0 / 1500.0
		if randf() < 3.0 / 7200.0:   # çalışarak: iki saatte bir kadar, Gücü yetiyorsa
			goz_ilerle(f, "calisma")


## Aileden biri öldü: kalanların gözü acıyla uyanır / güçlenir
static func _yas(olen: String, o: Dictionary) -> void:
	for id in Friends.all():
		if String(id) == olen or not LazyFx.g("KinDrama").is_family(String(id)) or randf() > 0.85:
			continue
		goz_ilerle(Friends.all()[id], "yas", String(o.get("name", "")))


## Kardeşin kendi hızında gelişir (sana göre değil)
static func tick(dt: float) -> void:
	_goz_nabiz(dt)
	LazyFx.g("KinQuests").tick(dt)
	LazyFx.g("Kamp").nabiz(dt)   # kayıtlı yaban kampı
	LazyFx.g("TakimAntrenman").nabiz()   # sabah antrenmanı
	LazyFx.g("KoyEtkinlik").nabiz()   # köy şenliği ve müsabakası
	LazyFx.g("Tokumu").nabiz()   # köylerdeki gizli örgütler, jōnin dosyaları
	for rel in SIBS:
		var id = id_of(rel)
		if id != "":
			var f: Dictionary = Friends.all()[id]
			f["pupil_lv"] = float(f.get("pupil_lv", 6.0)) + dt / 700.0


static func on_spar(id: String, player_won: bool) -> void:
	if rel_of(id) != "kardeş":
		return
	var sc: Array = score(id).duplicate()
	sc[0 if player_won else 1] = int(sc[0 if player_won else 1]) + 1
	var f: Dictionary = Friends.all()[id]
	if id == id_of("kardeş"):
		pr()["sib_score"] = sc
	else:
		f["sib_score"] = sc
	if player_won:
		f["pupil_lv"] = float(f.get("pupil_lv", 6.0)) + 0.6   # yenilen kardeş hırslanır, daha çok çalışır
		f["news"] = "$misc_were_lucky_last_time_ive$"
	else:
		f["news"] = Lang.fmt(("$misc_score_even_my_dad_saw$" if alive("baba") else "$misc_score_whole_neighborhood_saw_beat_hehe$"), [int(sc[1]), int(sc[0])])


## Aile üyesiyle konuşurken çıkan seçenekler
static func opts(id: String, v: Node) -> Array:
	var f: Dictionary = Friends.all().get(id, {})
	var rel = String(f.get("kin", ""))
	if rel == "" or String(f.get("status", "")) != "":
		return []
	var now = Time.get_unix_time_from_system()
	var o = []
	var inside = v != null and v.get("interior") == true
	o.append_array(LazyFx.g("KinQuests").opts(id))
	if id == head():
		o.append_array(HomeLife.spouse_opts(id))   # evdeyse: sofra, sarılma, iyi geceler
		if not inside:
			if now - float(f.get("kin_bento", 0.0)) >= BENTO_CD:
				o.append({"label": "$misc_mom_im_hungry$" if rel == "anne" else Lang.tf("misc_im_hungry", {"x": LazyFx.g("Lang").t(call_name(id))}), "cb": func(): KinScene.start("bento", id, v)})
			o.append({"label": "$family_hug$", "cb": func(): KinScene.start("hug", id, v)})
	if id == teacher() and not inside and now - float(f.get("kin_lesson", 0.0)) >= LESSON_CD:
		o.append({"label": "$misc_dad_teach_me_something$" if rel == "baba" else Lang.tf("misc_teach_something", {"x": LazyFx.g("Lang").t(call_name(id))}), "cb": func(): KinScene.start("lesson", id, v)})
	match rel:
		"kardeş":
			var sc: Array = score(id)
			if not inside:
				o.append({"label": Lang.f("misc_lets_clash_score", {"n": int(sc[0]), "n2": int(sc[1]), "call_name": call_name(id)}), "cb": func(): Friends.begin_activity(id, "train")})
	return o


## Aile menüsü satırları: [[başlık, id], ...]
static func rows() -> Array:
	var o = []
	for rel in KEYS:
		var id = id_of(rel)
		if id != "":
			o.append(["%s: %s" % [Lang.t(String(Friends.all()[id].get("title", rel))), Friends.all()[id]["name"]], id])
	return o
