extends Node
## RPG ilerleme (autoload "Progress"): XP/seviye, rütbe, hikâye zinciri, hocalar, etkileşimler, öğrenme.

## Oyuncunun köyüne göre: Kage unvanı, hocalar, alın koruyucu/yelek rengi, önerilen element
## Karakter yaratmada seçilemeyen soylar (Ōtsutsuki: tanrısal soy, oyuncu olamaz)
const UNPLAYABLE_CLANS := ["otsutsuki"]
const HOME_VILLAGES := {
	"konoha": {"kage": "Hokage", "s1": "Hoshino-sensei", "s2": "Kurogane-sensei", "band": Color(0.15, 0.22, 0.55), "vest": Color(0.38, 0.48, 0.28), "element": "katon", "lookout": "$progress_hokage_rock$", "dir": "$progress_northwest_village$"},
	"suna": {"kage": "Kazekage", "s1": "Takeru-sensei", "s2": "Saji-sensei", "band": Color(0.42, 0.33, 0.22), "vest": Color(0.72, 0.62, 0.45), "element": "fuuton", "lookout": "Gözetleme Kulesi", "dir": "$progress_academy_grounds_inside_village$"},
	"kiri": {"kage": "Mizukage", "s1": "Nagisa-sensei", "s2": "Shiozaki-sensei", "band": Color(0.2, 0.26, 0.38), "vest": Color(0.42, 0.5, 0.45), "element": "suiton", "lookout": "$progress_mist_tower$", "dir": "$progress_academy_grounds_inside_village$"},
	"kumo": {"kage": "Raikage", "s1": "Raizo-sensei", "s2": "Kumoji-sensei", "band": Color(0.12, 0.12, 0.14), "vest": Color(0.85, 0.85, 0.82), "element": "raiton", "lookout": "$progress_cloud_rock$", "dir": "$progress_academy_grounds_inside_village$"},
	"ame": {"kage": "Ame no Osa", "s1": "Kirisame-sensei", "s2": "Tsuyu-sensei", "band": Color(0.28, 0.3, 0.34), "vest": Color(0.32, 0.34, 0.38), "element": "suiton", "lookout": "Gözetleme Kulesi", "dir": "$progress_academy_grounds_inside_village$"},
	"tani": {"kage": "Tani no Osa", "s1": "Kawase-sensei", "s2": "Iwatani-sensei", "band": Color(0.36, 0.26, 0.18), "vest": Color(0.6, 0.48, 0.3), "element": "doton", "lookout": "Gözetleme Kulesi", "dir": "$progress_academy_grounds_inside_village$"},
	"shimo": {"kage": "Shimo no Osa", "s1": "Shimotsuki-sensei", "s2": "Hyōga-sensei", "band": Color(0.26, 0.32, 0.4), "vest": Color(0.42, 0.48, 0.56), "element": "suiton", "lookout": "Gözetleme Kulesi", "dir": "$progress_academy_grounds_inside_village$"},
	"yu": {"kage": "Yu no Osa", "s1": "Yuge-sensei", "s2": "Atsumi-sensei", "band": Color(0.22, 0.26, 0.34), "vest": Color(0.56, 0.3, 0.24), "element": "suiton", "lookout": "Gözetleme Kulesi", "dir": "$progress_academy_grounds_inside_village$"},
	"oto": {"kage": "Oto no Osa", "s1": "Kagura-sensei", "s2": "Hibiki-sensei", "band": Color(0.2, 0.18, 0.24), "vest": Color(0.6, 0.58, 0.64), "element": "fuuton", "lookout": "Gözetleme Kulesi", "dir": "$progress_academy_grounds_inside_village$"},
	"taki": {"kage": "Taki no Osa", "s1": "Kiyose-sensei", "s2": "Minase-sensei", "band": Color(0.24, 0.3, 0.3), "vest": Color(0.46, 0.48, 0.42), "element": "suiton", "lookout": "Gözetleme Kulesi", "dir": "$progress_academy_grounds_inside_village$"},
	"kusa": {"kage": "Kusa no Osa", "s1": "Kayano-sensei", "s2": "Kusamaru-sensei", "band": Color(0.3, 0.38, 0.26), "vest": Color(0.44, 0.48, 0.36), "element": "katon", "lookout": "Gözetleme Kulesi", "dir": "$progress_academy_grounds_inside_village$"},
	"iwa": {"kage": "Tsuchikage", "s1": "Ganseki-sensei", "s2": "Tsuchiya-sensei", "band": Color(0.45, 0.18, 0.15), "vest": Color(0.55, 0.25, 0.2), "element": "doton", "lookout": "$progress_stone_tower$", "dir": "$progress_academy_grounds_inside_village$"},
}

## Akademi başlangıcı (0..3) metinleri; sonrası serbest oyun (Journal). Köye göre {kage}, {vn}, {s1}... doldurulur.
const STORY_T := [
	"$progress_go_ninja_academy_talk_teacher$",
	"$progress_land_25_hits_dummies_academy$",
	"$progress_learn_henge_no_jutsu_from$",
	"$progress_graduation_exam_talk_teacher_written$",
	# 4: serbest oyun — sabit ana hikâye yok; metin Journal.objective_text() ile oyuncunun kendi hedeflerinden kurulur
	"$progress_path_open$",
]
var STORY: Array = []


func _ready() -> void:
	refresh_story()


## Küçük köy: lideri Kage değil, köyün kendi meclisinin lideri (Kusa no Osa, Ame no Osa...). Büyük beş köy dışındaki başlangıç köyleri.
const GREAT_FIVE := ["konoha", "suna", "kiri", "kumo", "iwa"]
static func minor_leader(vid: String) -> bool:
	return vid != "" and not vid in GREAT_FIVE and not LazyFx.g("VillageRise").is_city(vid)


func home() -> String:
	var h = String(Game.profile.get("village", "konoha")) if not Game.profile.is_empty() else "konoha"
	return h if HOME_VILLAGES.has(h) else "konoha"


func home_info() -> Dictionary:
	return HOME_VILLAGES[home()]


func kage_title(vid: String) -> String:
	if LazyFx.g("VillageRise").is_city(vid):
		return String(LazyFx.g("VillageRise").CITY_TITLE.get(vid, "Kage"))   # gizli köy ilan edilmiş küçük köy
	return HOME_VILLAGES.get(vid, {}).get("kage", "$progress_village_leader$")


## Hikâye metinlerini oyuncunun köyüne göre yeniden kurar (yeni oyun / kayıt yükleme)
func refresh_story() -> void:
	var info = home_info()
	var vn = String(Game.village(home()).get("name", "Konoha")) if Game.world_info.has("villages") else "Konoha"
	STORY.clear()
	for t in STORY_T:
		STORY.append(LazyFx.g("Lang").t(String(t)).replace("{kage}", info["kage"]).replace("{vn}", vn).replace("{s1}", info["s1"]).replace("{s2}", LazyFx.g("GeninSquad").sensei_name() if not p().is_empty() else info["s2"])
			.replace("{lookout}", info["lookout"]).replace("{dir}", LazyFx.g("Lang").t(String(info["dir"]))))


## Yeni oyunda doğma noktası: akademinin önü (Konoha'da eski nokta)
func home_spawn() -> Vector3:
	var vid = home()
	var v = Game.village(vid)
	var ak = oda_onu(vid, "academy") if vid != "konoha" else null
	if ak is Vector3:
		return ak
	if vid == "konoha":   # eski sabit nokta yeni yerleşimde bir evin içine düşüyordu: en yakın açık zemin
		return Missions.open_ground(Game.from_map(Vector2(v["x"] - 120, v["y"] + 120)), 20.0)
	var c = Vector2(v["x"], v["y"])
	var best = {}
	var bd = 1e12
	for it in Interact.items:
		if it["kind"] == "academy":
			var d = Game.to_map(it["pos"]).distance_to(c)
			if d < bd:
				bd = d; best = it
	if not best.is_empty():
		return best["pos"] + Vector3(0, 0.5, 10)
	return Game.from_map(c + Vector2(0, -float(v["r"]) * 0.4))


func p() -> Dictionary:
	return Game.profile


func story() -> int:
	return int(p().get("story", 0))


func set_story(i: int) -> void:
	# hikâye adımı tamamlama ödülü (erken adımlar seviye atlatır)
	i = mini(i, LazyFx.g("Journal").FREE)
	var prev = int(p().get("story", 0))
	if i > prev:
		add_xp(80 + 60 * i)
	p()["story"] = i
	if i == LazyFx.g("Journal").FREE and prev < LazyFx.g("Journal").FREE:
		# mezuniyet: bundan sonrası oyuncunun kendi hikâyesi
		LazyFx.g("Journal").add("$progress_graduated_from_academy_put_forehead$", "milestone")
		Hud.banner("$progress_path_open_2$", "$progress_theres_no_fixed_story_tab$", Color(1, 0.85, 0.45))
	Hud.objective_changed()
	Sfx.play("levelup", null, 1.3, 0.5)
	Game.save_soon()


## Rütbe için sayılan görevler: D ve üstü (Genin'ken yapılan C-rank'ler de sayılır)
func genin_missions() -> int:
	var md: Dictionary = p().get("missions_done", {})
	var n = 0
	for r in ["D", "C", "B", "A", "S"]:
		n += int(md.get(r, 0))
	return n


## Hikâye hedef metni + ilerleme sayacı (HUD ve Görevler sekmesi kullanır)
func objective_text() -> String:
	if p().get("orphan_start", false) and LazyFx.g("OrphanPath").active():
		return LazyFx.g("OrphanPath").objective()   # Ame yetimi: akademi yerine yetim yolu
	var s = story()
	if s >= LazyFx.g("Journal").FREE:
		return LazyFx.g("Journal").objective_text()
	var t: String = STORY[mini(s, STORY.size() - 1)] if not STORY.is_empty() else ""
	var pr = p()
	if s == 3 and pr.get("flags", {}).get("academy_passed", false):
		t = Lang.f("progress_graduated_team_test_go_training", {"sensei_name": LazyFx.g("GeninSquad").sensei_name()})
	elif s == 3:
		t = Lang.f("progress_graduation_exam_talk_teacher_at", {"home_info": home_info()["s1"], "level": int(pr.get("level", 1))})
	return t


func new_profile(opts: Dictionary) -> Dictionary:
	var pr = {
		"slot": opts.get("slot", 1), "name": opts.get("name", "$progress_nameless$"), "gender": opts.get("gender", "m"),
		"clan": opts.get("clan", "none"), "soy": opts.get("soy", ""), "sand_line": opts.get("sand_line", "suna") if opts.get("clan", "none") == "sabaku" else "", "elements": [opts.get("element", "katon")], "element_known": false,
		"look": opts.get("look", {}), "level": 1, "xp": 0, "rank": 0, "ryo": 150, "sp": 0, "skills": [],
		"learned": [], "slots": ["", "", "", "", "", "", "", "", ""], "inventory": {"kunai": 20, "shuriken": 20, "salve": 3, "pill": 2}, "alet_sayili": true,
		"throw_sel": "kunai", "summon": "kurbağa", "story": 0, "seed": randi(), "journal": [], "goals": [], "flags": {}, "missions_done": {"D": 0, "C": 0, "B": 0, "A": 0, "S": 0},
		"active_mission": {}, "visited": ["konoha", "suna", "kiri", "kumo", "iwa"], "stats": {"kills": 0}, "time": 0.32,
		"village": opts.get("village", "konoha"), "rep": {}, "bingo": {"list": [], "next": 1, "refresh": 900.0},
	}
	pr["look"]["village"] = pr["village"]
	if pr["clan"] == "hoshigaki" and not ClanWorld.HOSHIGAKI_SKINS.has(pr["look"].get("skin")):
		pr["look"]["skin"] = ClanWorld.HOSHIGAKI_SKINS[0]   # Hoshigaki teni mavi/gri (yaratıcıda değiştirilmediyse de)
	# akademi öğrencisi: alın koruyucu yok
	pr["look"]["band"] = null
	return pr


# ------------------------------------------------------------------ XP / seviye
## Seviye sistemi kaldırıldı (yaptıkça gelişme: Mastery). Eski XP ödülleri artık bir şey vermez.
func add_xp(_amount: int) -> void:
	return


## Ustalıklardan türeyen güç değiştiğinde: eskiden seviye atlayınca olanlar (klan teknikleri, canavar teknikleri, hikâye)
func on_power_changed() -> void:
	TailedBeasts.teach_beast_arts()
	if Game.player:
		Game.player.apply_profile_stats()
	_check_story_levels()
	clan_unlocks()


## Klan teknikleri: seviye şartı karşılanınca otomatik öğrenilir
## Seviye/klan/göz/doğa ile kendiliğinden açılan jutsular: klan hiden'leri, uyanmış kekkei genkai,
## takılı dōjutsu gözü teknikleri, sennin modu teknikleri. Seviye atlayınca ve ekipman değişince çağrılır.
func clan_unlocks(announce := true) -> void:
	var pr = p()
	if pr.is_empty():
		return
	_check_kg_awaken(announce)
	_prune_ms(pr)
	var lv = int(pr["level"])
	for jid in Data.jutsu.keys():
		if jid.begins_with("_") or jid in pr["learned"]:
			continue
		var j: Dictionary = Data.jutsu[jid]
		var lp = String(j.get("learn", ""))
		var ok = false
		var cln := String(pr.get("clan", ""))
		if not ClanWorld.sand_ok(cln, String(pr.get("sand_line", "")), jid):
			continue   # Kazekage ailesi: başka soyun tekniği (altın kum / demir kum / kum karışmaz)
		if cln == "sabaku" and ClanWorld.sand_line_of(jid) != "":
			ok = true   # kendi soyunun tekniği: klan tekniği gibi Güç ile (özel görev etiketi olanlar dahil)
		elif lp == "clan" or lp == "clan:" + String(pr.get("clan", "")):
			ok = lp != "clan" or j.get("clan", "") == pr.get("clan", "")
		elif Eyes.KETSU_USTALIK.has(jid):   # Ketsuryūgan nakli: kan teknikleri gözün ustalığıyla açılır
			ok = Eyes.ketsu_ustalik(pr) >= int(Eyes.KETSU_USTALIK[jid])
		elif lp.begins_with("kg:"):
			ok = has_nature(lp.substr(3))
		elif lp.begins_with("eye:"):
			ok = has_eye(lp.substr(4)) and Eyes.ms_allowed(pr, jid)
		elif lp == "sage:any":
			ok = "sage" in pr.get("skills", []) and LazyFx.g("Contracts").sage_art_ok(jid)   # yalnız kendi sözleşmenin sanatları; Altı Yol gücü olmadan Altı Yol tekniği yok
		# göz teknikleri gözle gelir: rütbe şartı aranmaz (Rinnegan takılıyken teknikleri hiç açılmıyordu)
		# kan sınırı da kanla gelir: köy rütbesi değil Güç açar (2026-12-30: Güç 85'te Mokuton evlerde kalıyordu, gerisi jōnin rütbesi istiyordu)
		if ok and Mastery.sart_var(pr, j) and (lp.begins_with("eye:") or lp.begins_with("kg:") or Eyes.ketsu_gozden(pr, jid) or LazyFx.g("Gear").eff_rank(pr) >= int(j.get("rank", 0))) and element_block(jid) == "":
			learn(jid, announce)
			if Eyes.ketsu_gozden(pr, jid):
				pr["ketsu_goz"] = (pr.get("ketsu_goz", []) as Array) + [jid]   # göz çıkarılınca bunlar gider
	# aile öğretisi: gizli tekniği olmayan klanlar, ünlü üyesinin kanon tekniklerini evde öğrenir (Güç şartı; rütbe aranmaz)
	var fam: Array = Data.clans.get(String(pr.get("clan", "")), {}).get("family_arts", [])
	for jid in fam:
		if jid in pr["learned"] or not Data.jutsu.has(jid):
			continue
		if Mastery.sart_var(pr, Data.jutsu[jid]) and element_block(jid) == "":
			learn(jid, false)
			if announce:
				Hud.msg(Lang.f("progress_family_taught_technique", {"who": String(Data.jutsu[jid].get("name", jid))}), Color(0.85, 0.9, 0.7), 5.0)
				LazyFx.g("Journal").add(Lang.f("progress_i_learned_technique_from_my", {"who": String(Data.jutsu[jid].get("name", jid))}), "milestone")


# ------------------------------------------------------------------ doğalar (element + kekkei genkai) ve öğrenme şartları
const EYE_KINDS := {"sharingan": [1, 4, 5], "mangekyo": [4, 5], "ems": [5], "rinnegan": [6], "rinne_sharingan": [], "byakugan": [2],
	"tenseigan": [7], "jogan": [8], "ketsuryugan": [3], "kokugan": []}


## Temel chakra doğası ya da uyanmış kekkei genkai (mokuton, hyoton, yoton, ... shikotsumyaku)
func has_nature(n: String) -> bool:
	var pr = p()
	if pr.is_empty():
		return false
	if n in pr.get("elements", []) or n in pr.get("natures", []):
		return true
	return false


## Element şartı: tekniğin istediği her doğaya sahip olmalısın (Su ile başlayan Ateş jutsusu öğrenemez).
## Klan teknikleri de dahil: klanın elementini sonradan ikinci doğa olarak alınca kendiliğinden açılır.
## İstisna: Efsane Yolu ustalarının kendi stilleri, göz ve sennin teknikleri. "" = sorun yok
func element_block(jid: String) -> String:
	var j: Dictionary = Data.jutsu.get(jid, {})
	var lp = String(j.get("learn", ""))
	# göz teknikleri göz gücüyle çalışır (Amaterasu, Enton); ama Şimşek'i göze bağlayanlar Raiton ister
	if lp.begins_with("path:") or lp.begins_with("sage") or lp.begins_with("beast:") or lp.begins_with("weapon:") or (lp.begins_with("eye:") and not jid in ["raiden", "kamui_raikiri", "indora_no_ya"]):
		return ""
	# kana bağlı teknik: nakil hücreyle değil, yalnız o soyun kanıyla (Hashirama seviyesi Mokuton)
	var bl = String(j.get("blood", ""))
	if bl != "" and String(p().get("clan", "")) != bl:
		return Lang.f("progress_only_available_those_with_blood", {"who": Lang.head(String(j.get("name", jid)), " ("), "who2": String(Data.clans.get(bl, {}).get("name", bl))})
	# Kazekage ailesi: başka soyun tekniği ("Jiton gerekli" diyordu; asıl sebep soy farkı — Gaara'nın kumu Jiton taşımaz)
	var cln0 := String(p().get("clan", ""))
	if cln0 == "sabaku" and not ClanWorld.sand_ok(cln0, String(p().get("sand_line", "")), jid):
		var Lg = LazyFx.g("Lang")
		return Lang.tf("progress_belongs_lineage_lineage_kazekage_family", {"who": Lang.head(String(j.get("name", jid)), " ("), "jid": Lg.t(String(ClanWorld.SAND_LINE_NAMES.get(ClanWorld.sand_line_of(jid), ""))), "suna": Lg.t(String(ClanWorld.SAND_LINE_NAMES.get(String(p().get("sand_line", "suna")) if String(p().get("sand_line", "")) != "" else "suna", "")))})
	var els: Array = j.get("elements", [])
	if els.is_empty() and String(j.get("element", "")) != "":
		els = [String(j["element"])]
	for el in els:
		if not has_nature(el):
			return Lang.f("progress_requires_nature", {"who": Lang.head(String(j.get("name", jid)), " ("), "names": LazyFx.g("Elements").NAMES.get(el, el)})
	return ""


## Kekkei genkai görevi bitti (Missions hook)
func kg_quest_done(m: Dictionary, ok: bool) -> void:
	LazyFx.g("KgPaths").quest_done(m, ok)


## Kekkei genkai uyanışı (klan soyu, nadir olay ya da görev ödülü)
func awaken_nature(n: String, announce := true) -> void:
	var pr = p()
	if pr.is_empty() or has_nature(n):
		return
	if not pr.has("natures"):
		pr["natures"] = []
	pr["natures"].append(n)
	if announce:
		Hud.banner("$progress_kekkei_genkai_awakened$", LazyFx.g("Elements").NAMES.get(n, n.capitalize()), Color(0.9, 0.75, 0.3))
		Sfx.play("levelup", null, 0.6)
	clan_unlocks(announce)


func _check_kg_awaken(announce: bool) -> void:
	var pr = p()
	var cl: Dictionary = Data.clans.get(pr.get("clan", "none"), {})
	var src: Array = []
	for n in cl.get("kg_natures", []):
		if String(pr.get("clan", "")) == "sabaku" and String(pr.get("sand_line", "suna")) in ["", "suna"] and n == "jiton":
			continue   # Gaara soyu: kum Shukaku'dan / kendi chakrasından, Mıknatıs Salınımı değil
		src.append([n, int(cl.get("kg_level", 1))])
	# klansız kan soyu (Darui'nin Ranton'u, Pakura'nın Shakuton'u gibi klan adı olmayan kekkei genkai)
	var soy: Dictionary = LazyFx.g("KgPaths").SOY.get(String(pr.get("soy", "")), {})
	if not soy.is_empty():
		src.append([String(soy["nature"]), int(soy["level"])])
	for sn in src:
		var n: String = sn[0]
		# kanon: Mokuton = Doton + Suiton'un birleşimi; Senju'da bile ancak iki doğayı da taşıyanda uyanır (Hashirama)
		if n == "mokuton" and not (has_nature("doton") and has_nature("suiton")):
			if announce and int(pr["level"]) >= int(sn[1]) and not pr.get("flags", {}).get("mokuton_hint", false):
				pr["flags"]["mokuton_hint"] = true
				Hud.msg("$progress_wood_sleeps_senju_blood_if$", Color(0.6, 0.85, 0.45), 6.0)
			continue
		if int(pr["level"]) >= int(sn[1]) and not has_nature(n):
			if not pr.has("natures"):
				pr["natures"] = []
			pr["natures"].append(n)
			if announce:
				Hud.banner("$progress_kekkei_genkai_awakened$", LazyFx.g("Elements").NAMES.get(n, n.capitalize()), Color(0.9, 0.75, 0.3))


func has_eye(kind: String) -> bool:
	if kind == "rinne_sharingan":   # kaldırıldı (Ōtsutsuki içeriği oyunda yok)
		return false
	var want: Array = EYE_KINDS.get(kind, [])
	for slot in ["sag_goz", "sol_goz"]:
		var g = LazyFx.g("Gear").equipped(p(), slot)
		if not g.is_empty() and int(LazyFx.g("Gear").item(g["id"]).get("eye", {}).get("kind", 0)) in want:
			return true
	return false


## Mangekyō tarzı şartı ("" = sorun yok). _prune_ms'in sileceği her teknik burada da engellenir: öğretilip sonra silinen teknik olmaz
func ms_block(jid: String) -> String:
	if not Eyes.ms_tracked(jid) or Eyes.ms_allowed(p(), jid):
		return ""
	for st in Eyes.MS_STYLES:
		if jid in Eyes.MS_STYLES[st]["eyes"]:
			return Lang.f("progress_eye_technique_right_left_eye", {"ms_styles": Eyes.MS_STYLES[st]["name"]})
		if jid in Eyes.MS_STYLES[st]["jutsu"]:
			return Lang.f("progress_requires_mangekyo", {"ms_styles": Eyes.MS_STYLES[st]["name"]})
	return ""


## Bir jutsuyu şu an öğrenebilir mi? "" = evet, değilse sebep
## Göz kimliğinin oyuncuya görünen adı (jutsu şartlarında)
func eye_name(id: String) -> String:
	return String({"sharingan": "Sharingan", "mangekyo": "Mangekyō Sharingan", "ems": "$menus_eternal_mangekyo_sharingan$", "rinnegan": "Rinnegan",
		"byakugan": "Byakugan", "tenseigan": "Tenseigan", "jogan": "Jōgan"}.get(id, id.capitalize()))


func can_learn(jid: String) -> String:
	var pr = p()
	var j: Dictionary = Data.jutsu.get(jid, {})
	if j.is_empty():
		return "$progress_unknown_jutsu$"
	if jid in pr["learned"]:
		return "$progress_already_know$"
	if (pr.get("calisma", {}).get(jid, {}) as Dictionary).get("hoca", false):
		return "$progress_bag_still_practicing$"
	var creq = LegendPaths.canon_req(jid)   # kanon şartı (jinchūriki vb.) — hocalar da öğretemez
	if creq != "":
		return creq.left(1).to_upper() + creq.substr(1)
	var mb = ms_block(jid)
	if mb != "":
		return mb
	if Eyes.ketsu_gozden(pr, jid):
		var ku := Eyes.ketsu_ustalik(pr)
		if ku < int(Eyes.KETSU_USTALIK[jid]):
			return Lang.tf("progress_requires_ketsuryugan_eye_mastery", {"n": int(Eyes.KETSU_USTALIK[jid])})
		return "" if Mastery.sart_var(pr, j) else Lang.f("progress_need", {"what": Mastery.sart_ad(j), "n": Mastery.sart_sayi(j)})
	# başka klanın hiden tekniği: seviyeden önce (Sharingan "Ustalık" eksikliğini aşar, klanı aşamaz)
	var jc = String(j.get("clan", ""))
	if jc != "" and jc != String(pr.get("clan", "")) and (String(j.get("learn", "")) == "clan" or String(j.get("category", "")) == "hiden"):
		return Lang.f("progress_clan_technique", {"who": String(Data.clans.get(jc, {}).get("name", jc.capitalize()))})
	if not Mastery.sart_var(pr, j):
		return Lang.f("progress_need", {"what": Mastery.sart_ad(j), "n": Mastery.sart_sayi(j)})
	if not String(j.get("learn", "")).begins_with("kg:") and LazyFx.g("Gear").eff_rank(pr) < int(j.get("rank", 0)):
		return Lang.f("gear_requires_rank", {"ranks": Data.RANKS[int(j.get("rank", 0))]})
	for el in j.get("elements", []):
		if not has_nature(el):
			return Lang.f("progress_requires_nature_2", {"names": LazyFx.g("Elements").NAMES.get(el, el)})
	var lp = String(j.get("learn", ""))
	if lp.begins_with("kg:") and not has_nature(lp.substr(3)):
		return Lang.f("progress_requires_kekkei_genkai", {"substr": LazyFx.g("Menus")._el_name(lp.substr(3))})
	if lp.begins_with("eye:") and not has_eye(lp.substr(4)):
		return Lang.f("progress_requires_eye", {"substr": eye_name(lp.substr(4))})
	if lp.begins_with("clan:") and lp.substr(5) != pr.get("clan", ""):
		return "$progress_clan_technique_2$"
	if lp == "sage:any" and not "sage" in pr.get("skills", []):
		return "$progress_requires_sage_mode$"
	if lp == "sage:any" and not LazyFx.g("Contracts").sage_art_ok(jid):
		return "$progress_requires_sage_mode$"
	if lp.begins_with("weapon:"):
		return Lang.f("progress_learned_when_captured", {"who": String(LazyFx.g("Gear").item(lp.substr(7)).get("name", lp.substr(7)))})
	if lp.begins_with("beast:"):
		return Lang.f("progress_must_be_jinchuriki", {"who": Lang.head(String(LazyFx.g("BeastModels").INFO.get(lp.substr(6), {}).get("name", lp.substr(6))), " —")})
	if lp.begins_with("contract:"):
		return Lang.f("progress_requires", {"who": String(LazyFx.g("Contracts").DEFS.get(lp.substr(9), {}).get("name", "$progress_summoning_contract$"))})
	if lp == "kinjutsu":
		return "$progress_forbidden_technique_buy_scrolls_trail$"
	if lp == "shrine:uzumaki":
		return "$progress_uzumaki_mask_shrine_uzushio_ruins$"
	if lp == "shrine:hozuki":
		return "$progress_hidden_underground_laboratory_hozuki_castle$"
	if lp.begins_with("quest:"):
		return "$progress_learned_through_special_mission$"
	if lp.begins_with("locked:"):
		return "$progress_cannot_be_learned_right_now$"
	if lp.begins_with("path:"):
		return Lang.f("progress_legendary_path_taught_by_master", {"who": LegendPaths.PATHS.get(lp.substr(5), {}).get("name", "$progress_paths$")})
	return ""


## can_learn sebebinin oyuncuya görünen hâli
func reason_text(why: String) -> String:
	return Lang.t(why)


## Eğitmen seçenekleri: kinds = ["konoha", "jonin", "taijutsu", ...] -> Hud.dialog seçenekleri
func trainer_options(kinds: Array, max_n := 8, own := "") -> Array:
	var pr = p()
	var list = []
	for jid in Data.jutsu.keys():
		if jid.begins_with("_"):
			continue
		var j: Dictionary = Data.jutsu[jid]
		var lp = String(j.get("learn", ""))
		if not lp.begins_with("trainer:") or not lp.substr(8) in kinds or jid in pr["learned"]:
			continue
		if can_learn(jid) != "":
			continue
		list.append(jid)
	# köyün kendi teknikleri önce (ör. Kusagakure'nin Katon: Onidōrō'su: 8'lik listede temel tekniklerin arkasında kalıyordu)
	var ownk := "trainer:" + own
	list.sort_custom(func(a, b):
		var oa: bool = own != "" and String(Data.jutsu[a].get("learn", "")) == ownk
		var ob: bool = own != "" and String(Data.jutsu[b].get("learn", "")) == ownk
		if oa != ob:
			return oa
		return int(Data.jutsu[a].get("level", 1)) < int(Data.jutsu[b].get("level", 1)))
	var opts = []
	for jid in list.slice(0, max_n):
		var j: Dictionary = Data.jutsu[jid]
		var price = [150, 300, 600, 1200, 2200, 4000][clampi(int(j.get("tier", 2)), 0, 5)]
		if jid == "shousen":
			price = 200   # ilk tıbbi teknik: hastanenin kendi fiyatı (kademe fiyatı seviye 4'te 2200 Ryō ediyordu)
		opts.append({"label": "%s [%s] — %d Ryō" % [j["name"], j.get("canon_rank", "?"), price], "tip": j.get("desc", ""),
			"cb": func(): _buy_learn(jid, price)})
	return opts


## Köy eğitmeni: köyün element uzmanlığı + genel dallar (rütbeye göre)
func village_trainer_options(vid: String) -> Array:
	var kinds = [vid, "taijutsu", "genjutsu", "academy"]
	if int(p().get("rank", 0)) >= 2:
		kinds.append_array(["jonin", "fuin"])
	return trainer_options(kinds, 8, vid) + trainer_options(["mod"], 12)   # sonda: oyuncunun kendi jutsuları


## Parşömenlerde yalnız temel beş element jutsusu satılır; klan, kekkei genkai, yol ve karakter imza teknikleri
## (kâğıt klonu, kurbağa yağı, kuzgun klonu, kum kolu, kılıç stilleri...) parşömenle değil kendi yollarıyla öğrenilir
const SCROLL_BASIC := ["katon", "suiton", "fuuton", "doton", "raiton"]
const SCROLL_BANNED := ["kusanagi_no_tsurugi_chidorigatana", "kumo_ryu_kaengiri", "nadeshiko_ryu_koha_reppuken", "mujin_meisai", "nezumi_kedama"]


static func scroll_sellable(jid: String) -> bool:
	var j: Dictionary = Data.jutsu.get(jid, {})
	var els: Array = j.get("elements", [])
	if j.is_empty() or els.is_empty() or jid in SCROLL_BANNED or String(j.get("clan", "")) != "":
		return false
	for el in els:
		if not el in SCROLL_BASIC:
			return false
	return true


## Parşömeni olmayan genel element teknikleri (yalnız köy eğitmeni öğretiyordu; dükkânda hiç çıkmıyordu: Katon'da 44 teknikten
## yalnız 4'ünün parşömeni vardı). Göz / sennin / bijū / sözleşme / yol / yasak teknikler buraya girmez, kendi yollarıyla öğrenilir.
const SCROLL_TRAINERS := ["konoha", "kiri", "suna", "iwa", "kumo"]
const SCROLL_EXTRA := ["suiton_taihodan", "suiton_mizu_arare"]   # köy dışı eğitmen tekniği ama parşömencide de satılır (Onidōrō 2026-12-02 Tenrō klan tekniği oldu: satılmaz)
func _ensure_scroll_items() -> void:
	var have = {}
	for iid in Data.items:
		if Data.items[iid] is Dictionary and not Data.items[iid].has("_auto") and Data.items[iid].get("kind", "") == "scroll":
			have[String(Data.items[iid].get("jutsu", ""))] = true
	for jid in Data.jutsu.keys():
		if jid.begins_with("_") or have.has(jid) or Data.items.has("scroll_" + jid) and not Data.items["scroll_" + jid].has("_auto"):
			continue
		var j: Dictionary = Data.jutsu[jid]
		var lp = String(j.get("learn", ""))
		if (lp == "scroll" or lp.begins_with("trainer:") and lp.substr(8) in SCROLL_TRAINERS or jid in SCROLL_EXTRA) and scroll_sellable(jid):
			Data.items["scroll_" + jid] = {"name": LazyFx.g("Lang").t(Lang.f("misc_scroll", {"jid": Lang.who(j)})), "kind": "scroll", "jutsu": jid, "_auto": true,
				"price": [200, 200, 400, 800, 1600, 3000][clampi(int(j.get("tier", 2)), 0, 5)], "desc": String(j.get("desc", ""))}


## Dükkânda gösterilecek jutsu parşömenleri: oyuncunun doğasına uygun, seviyesine yakın
func scroll_shop_items(max_n := 10, extra_lv := 0) -> Array:
	_ensure_scroll_items()
	var pr = p()
	var out = []
	for iid in Data.items.keys():
		var it: Dictionary = Data.items[iid]
		if it.get("kind", "") != "scroll":
			continue
		var jid = String(it.get("jutsu", ""))
		var j: Dictionary = Data.jutsu.get(jid, {})
		if not scroll_sellable(jid) or jid in pr["learned"] or (int(j.get("level", 1)) > int(pr["level"]) + 4 + extra_lv and not Mastery.sart_var(pr, j)):
			continue
		# eğitmen tekniği: eğitmenin uyguladığı rütbe ve kanon şartı parşömende de geçerli
		if String(j.get("learn", "")).begins_with("trainer:") and (LazyFx.g("Gear").eff_rank(pr) < int(j.get("rank", 0)) or LegendPaths.canon_req(jid) != ""):
			continue
		var natured = true
		for el in j.get("elements", []):
			if not has_nature(el):
				natured = false
		if natured:
			out.append(iid)
	out.sort_custom(func(a, b): return int(Data.jutsu[Data.items[a]["jutsu"]].get("level", 1)) > int(Data.jutsu[Data.items[b]["jutsu"]].get("level", 1)))
	return out.slice(0, max_n)


func add_ryo(amount: int) -> void:
	if amount > 0:
		amount = int(amount * (1.0 + LazyFx.g("Stats").skill(p(), "ryo")))
	p()["ryo"] = int(p()["ryo"]) + amount
	LazyFx.g("Istatistik").arti("kazanc" if amount > 0 else "harcama", absf(amount))
	if amount > 0:
		Hud.float_text("+%d Ryō" % amount, Color(1, 0.85, 0.4))
		Sfx.play("coin")
	elif amount < 0:
		Hud.float_text("%d Ryō" % amount, Color(1, 0.45, 0.4))   # her harcama/kayıp görünür (para "kendi kendine" azalıyor sanılıyordu)


## Mangekyō tarzı dışında kalan (ya da göz yuvasında zaten olan) öğrenilmiş teknikleri kaldır: önceden her Mangekyō
## tekniği açılıyordu. Göz değişince yeni tarzın teknikleri clan_unlocks ile açılır.
func _prune_ms(pr: Dictionary) -> void:
	var rm = []
	for jid in pr.get("learned", []):
		if ms_block(jid) != "":
			rm.append(jid)
		elif jid in pr.get("ketsu_goz", []) and Eyes.ketsu_ustalik(pr) < int(Eyes.KETSU_USTALIK.get(jid, 1)):
			rm.append(jid)
			pr["ketsu_goz"].erase(jid)
	for jid in rm:
		pr["learned"].erase(jid)
		var slots: Array = pr["slots"]
		for i in slots.size():
			if slots[i] == jid:
				slots[i] = ""


func learn(jid: String, announce := true) -> bool:
	var pr = p()
	if jid in pr["learned"]:
		return false
	var eb = element_block(jid)
	if eb == "":
		eb = ms_block(jid)
	if eb != "":
		if announce:
			Hud.msg(eb, Color(1, 0.6, 0.4))
		return false
	pr["learned"].append(jid)
	var slots: Array = pr["slots"]
	var is_mode: bool = LazyFx.g("Modes").is_mode_jutsu(jid)
	for i in slots.size():
		if is_mode:
			if String(pr.get("mode_sel", "")) == "":
				pr["mode_sel"] = jid
			break   # mod yuvaya takılmaz: Tab > Modlar, B ile açılır
		if slots[i] == "" or slots[i] == null:
			slots[i] = jid
			break
	if announce:
		_yeni.append(jid)
		if _yeni.size() == 1:
			_yeni_duyur.call_deferred()
	Game.save_soon()
	return true


## Aynı anda öğrenilenler (göz açılışı 19 teknik birden verebiliyor) tek afiş ve tek sesle duyurulur, kayıt da bir kez yapılır.
## 2026-12-25 oyuncu: "göz / Susanoo açınca 5 sn donuyor, bildirim sesi üst üste": her teknik için tam kayıt + afiş + ses vardı
var _yeni: Array = []

func _yeni_duyur() -> void:
	var l := _yeni
	_yeni = []
	if l.is_empty():
		return
	var LL = LazyFx.g("Lang")
	var ad := l.map(func(j): return String((Data.jutsu.get(j, {}) as Dictionary).get("name", j)))
	var bas := "$progress_new_jutsu$"
	var alt := ", ".join(ad)
	var col := Color(0.5, 0.85, 1.0)
	if l.size() == 1 and LazyFx.g("Modes").is_mode_jutsu(l[0]):
		bas = "$progress_new_mode$"
		alt = Lang.tf("progress_tab_modes_open_with_b", {"jid": ad[0]})
		col = Color(1.0, 0.8, 0.4)
	elif l.size() > 1:
		bas = Lang.tf("progress_new_jutsu_2", {"n": l.size()})
	if Hud.banner_kare == Engine.get_process_frames():   # aynı karede daha önemli bir afiş çıktı (doğa uyanışı gibi): onu ezme
		Hud.news(bas, alt, col)
	elif l.size() > 4:   # afişte ilk dördü, tam liste sol alttaki kutuda
		Hud.news(bas, alt, col)
		Hud.banner(bas, Lang.tf("progress_more_techniques", {"who": ", ".join(ad.slice(0, 4)), "n": l.size() - 4}), col, false)
	else:
		Hud.banner(bas, alt, col)
	Sfx.play("levelup", null, 0.8)


## Eski kayıt: rütbe alındığı halde rütbe kıyafeti hiç verilmemiş (set yuvasına geçişten önce terfi edenler) — bir kez verilir
## Klanın başlangıç silahı (eski kayıtlara bir kez): Shiranui = Senbon İğneleri (silah yuvası; yeni oyunda Gear.ensure verir)
func clan_starter_kit(pr: Dictionary) -> void:
	if pr.is_empty():
		return
	if not pr.has("flags"):
		pr["flags"] = {}
	# Hatake yadigârı (eski kayıtlara bir kez): Hakkō Chakura Tō
	if not pr["flags"].get("hatake_kit", false):
		pr["flags"]["hatake_kit"] = true
		if String(pr.get("clan", "")) == "hatake" and not "hakko_chakura_to" in LazyFx.g("Gear").owned_ids(pr):
			LazyFx.g("Gear").grant(pr, "hakko_chakura_to", "sag" if LazyFx.g("Gear").equipped(pr, "sag").is_empty() else "")
			LazyFx.g("Gear").apply_look(pr)
			Hud.msg("$progress_family_heirloom_hakko_chakura_tanto$", Color(0.85, 0.9, 1.0), 6.0)
	if not pr["flags"].get("senju_kolye", false):   # Senju yadigârı (kanon: Hashirama'dan torunlarına); parayla satılmaz
		pr["flags"]["senju_kolye"] = true
		if str(pr.get("clan", "")) == "senju" and not "shodai_kubikazari" in LazyFx.g("Gear").owned_ids(pr):
			LazyFx.g("Gear").grant(pr, "shodai_kubikazari")
			Hud.msg("$progress_family_heirloom_first_hokages_necklace$", Color(0.7, 0.95, 0.9), 6.0)
	if String(pr.get("clan", "")) == "shiranui" and not pr.get("flags", {}).get("shiranui_kasa", false):
		# eski kayıtlardaki Shiranui'ye de senbon şemsiyesi (Amagasa) verilir: senbonla ikisinden birini seçer
		if not pr.has("flags"):
			pr["flags"] = {}
		pr["flags"]["shiranui_kasa"] = true
		if not "amagasa" in LazyFx.g("Gear").owned_ids(pr):
			LazyFx.g("Gear").grant(pr, "amagasa")
			Hud.msg("$progress_family_weapon_amagasa_senbon_umbrella$", Color(0.7, 0.95, 0.9), 7.0)
	if pr.get("flags", {}).get("clan_kit", false):
		return
	if not pr.has("flags"):
		pr["flags"] = {}
	pr["flags"]["clan_kit"] = true
	if String(pr.get("clan", "")) == "shiranui" and not "senbon" in LazyFx.g("Gear").owned_ids(pr):
		LazyFx.g("Gear").grant(pr, "senbon", "sag" if LazyFx.g("Gear").equipped(pr, "sag").is_empty() else "")
		LazyFx.g("Gear").apply_look(pr)


func ensure_rank_outfit() -> void:
	var pr = p()
	if pr.is_empty() or not pr.has("flags"):
		return
	var rk = int(pr.get("rank", 0))
	# eski kayıt: küçük köy ninjasına verilmiş Konoha chūnin / jōnin takımı -> köyün kendi üniforması (giyiliyse onunla değişir)
	if rk >= 2 and home() != "konoha" and not pr["flags"].has("rank_outfit_minor_fix"):
		pr["flags"]["rank_outfit_minor_fix"] = true
		var G = LazyFx.g("Gear")
		var own: String = _uniform_or("set_chunin")
		if G.item("set_%s_chunin" % home()).is_empty() and ("set_chunin" in G.owned_ids(pr) or "set_jonin" in G.owned_ids(pr)):
			var cur: String = String(G.equipped(pr, "set").get("id", ""))
			var jon: bool = rk >= 3 and not G.item("set_%s_jonin" % home()).is_empty()
			if not own in G.owned_ids(pr) or cur in ["set_chunin", "set_jonin"]:
				G.grant(pr, ("set_%s_jonin" % home()) if jon else own, "set" if cur in ["set_chunin", "set_jonin"] else "")
				if Game.player and is_instance_valid(Game.player):
					Game.player.rebuild_model()
	# eski kayıt: Konoha tasarımlı genel ANBU takımı verilmiş başka köy ANBU'su -> köyünün kendi ANBU takımı (giyiliyse değişir)
	if rk >= 4 and not pr["flags"].has("anbu_village_fix"):
		pr["flags"]["anbu_village_fix"] = true
		var G2 = LazyFx.g("Gear")
		var aset: String = G2.anbu_set_of(home())
		if aset != "set_anbu" and "set_anbu" in G2.owned_ids(pr) and not aset in G2.owned_ids(pr):
			var wearing: bool = String(G2.equipped(pr, "set").get("id", "")) == "set_anbu"
			G2.grant(pr, aset, "set" if wearing else "")
			if wearing and Game.player and is_instance_valid(Game.player):
				Game.player.rebuild_model()
	if rk < 2 or rk > 4 or pr["flags"].has("rank_outfit_%d" % rk):
		return
	match rk:
		2:
			_rank_set("set_%s_chunin" % home(), _uniform_or("set_chunin"))
		3:
			_rank_set("set_%s_jonin" % home(), _uniform_or("set_jonin"))
		4:
			_rank_set(LazyFx.g("Gear").anbu_set_of(home()), "set_anbu")


## Köye özel rütbe seti yoksa: Konoha genel seti alır, küçük köy kendi üniformasını (Kusa ninjasına Konoha chūnin takımı veriliyordu),
## köysüz kişi yalın ninja takımını
func _uniform_or(konoha_set: String) -> String:
	var h: String = home()
	if h == "konoha":
		return konoha_set
	return String(Outfits.MINOR_UNIFORM.get(h, "set_shinobi"))


## Rütbe kıyafeti: köye özel set yoksa genel set; set yuvasına kuşanır ve karakter hemen yeniden giydirilir
func _rank_set(id: String, fallback: String) -> void:
	var pr = p()
	if LazyFx.g("Gear").item(id).is_empty():
		id = fallback
	LazyFx.g("Gear").grant(pr, id, "set")
	pr["flags"]["rank_outfit_%d" % int(pr["rank"])] = true
	Hud.msg(Lang.f("progress_new_outfit_tab_equipment", {"who": LazyFx.g("Gear").item(id).get("name", id)}), Color(0.6, 0.9, 1.0))
	if Game.player and is_instance_valid(Game.player):
		Game.player.rebuild_model()


func promote(rank: int) -> void:
	var pr = p()
	pr["rank"] = rank
	var look: Dictionary = pr["look"]
	LazyFx.g("Gear").ensure(pr)
	var hi = home_info()
	match rank:
		1:
			LazyFx.g("Gear").grant(pr, "alin_koruyucu", "kafa", hi["band"])
			Hud.msg("$progress_new_equipment_forehead_protector_tab$", Color(0.6, 0.9, 1.0))
		2:
			LazyFx.g("GeninSquad").disband()
			# kıyafetler set yuvasında (eski "zirh" yuvası kalktı: yelek verilip görünmüyordu) — köyün Chūnin seti giydirilir
			_rank_set("set_%s_chunin" % home(), _uniform_or("set_chunin"))
		3:
			_rank_set("set_%s_jonin" % home(), _uniform_or("set_jonin"))
			PupilSquad.form.call_deferred(true)   # jōnin hoca: köy sana üç genin verir
		4:
			_rank_set(LazyFx.g("Gear").anbu_set_of(home()), "set_anbu")
		5:
			Hud.msg("$progress_kage_candidacy_has_been_officially$", Color(1, 0.85, 0.5))
		6:
			pass  # Kage.inaugurate cübbe ve şapkayı verir
	# chūnin olan herkes Kage Bunshin bilir (2026-12-10 Discord oyuncusu: "chūnin'de ver, kanonda o seviyede çoğu kişi yapabiliyor";
	# eski Yasak Parşömen görevi kalkınca tekniği öğrenmenin yolu kalmamıştı)
	if rank >= 2 and not "bunshin" in pr["learned"]:
		if learn("bunshin", false):
			Hud.msg(LazyFx.g("Lang").t("$progress_as_chunin_learned_kage_bunshin$"), Color(0.6, 0.9, 1.0))
	LazyFx.g("Gear").apply_look(pr)
	Hud.banner(Data.RANKS[rank].to_upper(), "$progress_youve_been_promoted$", Color(1, 0.6, 0.25))
	Sfx.play("levelup", null, 0.7)
	if Game.player:
		Game.player.rebuild_model()
	Game.save_soon()


# ------------------------------------------------------------------ olay kancaları
## yielded: ölmedi, savaşı kalıcı bıraktı (Combat.give_up): yenilgi sayılır, öldürme sayılmaz
func on_enemy_killed(e: Node, yielded := false) -> void:
	if e.has_meta("gave_up") and not yielded:
		return   # savaşı bıraktığında sayılmıştı (süren yanma sonradan öldürdüyse ikinci kez sayılmaz)
	add_xp(kill_xp(e))
	if not e.has_meta("loot"):
		add_ryo(int(e.ryo))   # cesedi aranabilen düşmanın parası cesette (F: üstünü ara)
	if not yielded:
		p()["stats"]["kills"] = int(p()["stats"].get("kills", 0)) + 1
		LazyFx.g("Istatistik").oldurdu(e)
	Missions.on_kill(e)
	Orgs.on_enemy_killed(e)
	LazyFx.g("Friends").on_kill()
	var big := ""   # ilk büyük zafer: Güç sıçraması
	for m in ["bingo_id", "kage_of", "boss_q"]:
		if e.has_meta(m):
			big = "%s:%s" % [m, e.get_meta(m)]
			break
	if big == "" and e is Enemy and int((e.arch as Dictionary).get("akatsuki", -1)) >= 0:
		big = "aka:%s" % String(e.arch.get("name", e.arch.get("akatsuki")))
	if big != "":
		LazyFx.g("Mastery").zafer(p(), big, Combat.power_of(e))
	LazyFx.g("Journal").on_enemy_killed(e)
	if not yielded:
		TailedBeasts.on_kill(e)


## Öldürme XP'si: düşmanın seviyesiyle büyür ama oyuncunun seviyesine göre sınırlıdır.
## (eskiden boss/Bingo XP'si hem seviye×30 hem de seviye çarpanıyla iki kez büyüyordu: tek kaçak = birkaç seviye)
func kill_xp(e: Node) -> int:
	var plv = int(p().get("level", 1))
	var elv = int(e.get("level")) if e.get("level") != null else 1
	var eff = mini(elv, plv + 4)   # çok üst seviye düşman da oyuncudan en fazla 4 seviye üstüymüş gibi sayılır
	var diff = clampf(1.0 + (elv - plv) * 0.05, 0.25, 1.4)   # zayıf düşmanlar az, güçlüler biraz fazla
	var xp = float(e.xp) * (1.0 + eff / 10.0) * diff
	var big = e.has_meta("bingo_id") or e.has_meta("boss_q") or e is Boss
	var cap = Data.xp_for_level(plv) * (0.6 if big else 0.18)   # tek öldürme: sıradan ≤ seviyenin %18'i, boss ≤ %60'ı
	return int(minf(xp, cap))


## Rinnegan uyanışı: iki gözde Ebedi Mangekyō ve Sv.70 → bir kez "Altı Yolun Mirası" görevi önerilir
var _rinne_t := 10.0


func _check_rinnegan_path(dt: float) -> void:
	_rinne_t -= dt
	if _rinne_t > 0.0:
		return
	_rinne_t = 8.0
	var pr = p()
	var f: Dictionary = pr.get("flags", {})
	if true:   # kanon dışı kısayol kapatıldı: Rinnegan yalnız Ebedi Mangekyō + Senju hücresi + Güç 100 (Eyes, zamanla uyanır)
		return
	if f.get("rinne_offer", false) or int(pr.get("level", 1)) < 70 or not Missions.active().is_empty():
		return
	for slot in ["sag_goz", "sol_goz"]:
		if String(LazyFx.g("Gear").equipped(pr, slot).get("id", "")) != "goz_ems":
			return
	f["rinne_offer"] = true
	var tomb = Missions._spot("ame", 1800, 3200)
	var t2 = [tomb[0] + 40.0, tomb[1] + 20.0]
	Hud.dialog("$eyes_voice_eyes$", "$progress_ring_has_appeared_depths_eternal$", [
		{"label": "$progress_search_for_tomb_rank_mission$", "cb": func():
			Missions.accept({"title": "$progress_legacy_six_paths$", "rank": "S", "village": home(), "hook": "Progress.rinnegan_done", "giver": "$eyes_voice_eyes$",
				"brief": "$progress_find_forgotten_tomb_sage_six$",
				"steps": [
					{"kind": "goto", "at": tomb, "r": 30.0, "name": "$progress_tomb_six_paths$", "text": "$progress_find_forgotten_tomb_beyond_land$"},
					{"kind": "kill", "at": tomb, "enemy": "rogue", "n": 4, "camp": true,
						"boss": {"name": "$progress_ogen_tomb_guardian$", "hp": 9000.0, "level": 80, "power": 3.6, "style": "fuin"}, "text": "$progress_defeat_guardians_protecting_legacy$"},
					{"kind": "points", "at": t2, "n": 6, "spread": 18, "label": "$progress_f_awaken_paths_seal_stone$", "fx": "seal", "text": "$progress_awaken_seal_stones_six_paths$"},
				]})},
		{"label": "$progress_not_now$", "cb": func(): f["rinne_offer"] = false}])


func rinnegan_done(m: Dictionary, ok: bool) -> void:
	if not ok:
		p()["flags"]["rinne_offer"] = false
		return
	var pr = p()
	for slot in ["sag_goz", "sol_goz"]:
		var g = LazyFx.g("Gear").equipped(pr, slot)
		if not g.is_empty():
			pr["gear"].erase(g)
		LazyFx.g("Gear").grant(pr, "goz_rinnegan", slot, null, null, {"lvl": 3, "origin": "uyanis"})
	LazyFx.g("Gear").apply_look(pr)
	if Game.player:
		Game.player.rebuild_model()
		FX.aura(Game.player, Color(0.7, 0.6, 1.0), 2.0, Vector3(0, 0.9, 0), 3.0)
		FX.ring(Game.player.global_position + Vector3.UP, Color(0.8, 0.75, 1.0), 14.0, 0.8)
	Hud.banner("$progress_rinnegan_awakened$", "$progress_eyes_six_paths_now_yours$", Color(0.75, 0.65, 1.0))
	Sfx.play("genjutsu", null, 0.6)
	Game.save_soon()


func on_hit_landed(t: Node) -> void:
	Exams.on_hit(t)


func on_dummy_hit(_d: Node, _dmg: float) -> void:
	var pr = p()
	if _d.has_meta("drill"):
		LegendPaths.node().on_drill_hit(_d)   # yol antrenmanı vuruşu
	# antrenman kuklası: vuruş ustalığı 2 kat (normal isabet 0.02 + kukla 0.02; ~25 vuruşta 1 puan) (yumrukla taijutsu, silahla kenjutsu)
	var armed = String(LazyFx.g("Gear").weapon(pr).get("style", "fist")) != "fist" and bool(pr.get("weapon_drawn", false))
	LazyFx.g("Mastery").gain(pr, "kenjutsu" if armed else "taijutsu", 0.02)   # kukla: normal isabetin (0.02) üstüne -> toplam 2 kat
	if story() == 1:
		pr["flags"]["dummy_hits"] = int(pr["flags"].get("dummy_hits", 0)) + 1
		Hud.objective_progress(Lang.f("progress_dummy_hits_25", {"dummy_hits": pr["flags"]["dummy_hits"]}))
	if pr["flags"].get("grad_exam", false):
		pass


func on_dummy_broken(_d: Node) -> void:
	var pr = p()
	# antrenman: düşük seviyede kukla devirmek biraz XP verir (Sv.10'dan sonra vermez)
	if int(pr.get("level", 1)) < 10:
		add_xp(25)
	if story() == 3:
		pr["flags"]["grad_broken"] = int(pr["flags"].get("grad_broken", 0)) + 1
		Hud.objective_progress(Lang.f("progress_dummies_knocked_down_3", {"grad_broken": pr["flags"]["grad_broken"]}))
	Missions.on_dummy_broken()
	Exams.on_dummy_broken(_d)


func on_technique_used(id: String) -> void:
	Exams.on_technique(id)
	ChuninExam.on_technique(id)
	if story() == 2 and id == "henge":
		p()["flags"]["henge_used"] = true
		Hud.objective_progress("$progress_henge_used_return_teacher$")


func on_player_died() -> void:
	if Game.player and is_instance_valid(Game.player):
		Game.player._death_sent = true   # aynı düşüş için ikinci kez işlenmesin (Player._physics_process yedek tetiği)
	if Cheats.on("god") and Game.player:   # hile: ölümsüzlük (can düşüren her yol buraya gelir)
		Game.player.hp = Game.player.max_hp
		return
	if ChuninExam.player_down():   # sınav maçı: ölüm yok, gözetmen maçı durdurur
		return
	if Game.has_meta("arena"):   # arena deneme sürümü: ölüm yok, raunt biter
		Game.get_meta("arena").player_down()
		return
	# jinchūriki oyuncu Akatsuki avcılarına yenildi (2026-12-02 kullanıcı): ölmeden önce mağaraya sürüklenir, canavarı Gedō Mazō'ya
	# sökülür (çıkarma sahnesi: AkaExtract), sonra ölümün kendi akışı (bu fonksiyon yeniden; canavar gitmiş olur)
	var aka_ex: Array = LazyFx.g("AkaExtract").ready_id()
	if not aka_ex.is_empty():
		DeathScene.start(func(): LazyFx.g("AkaExtract").begin(String(aka_ex[0]), aka_ex[1], func():
				if Game.player:
					Game.player.hp = 0.0
				Progress.on_player_died()),
			func(): Hud.banner(LazyFx.g("Lang").t("$progress_red_clouds$"), LazyFx.g("Lang").t("$progress_as_lose_consciousness_cloaks_with$"), Color(0.85, 0.15, 0.18)))
		return
	# yakalanma kararı en başta: aşağıda av-ninjaları "ölü sanıp" siliniyor, sonra seni yenen kimse kalmıyordu
	var cap_vid: String = LazyFx.g("Capture").should_capture()
	var kapali := not Orgs.is_rogue() and _koy_dusman(home())   # alarm aşağıda sönüyor: önce bakılır
	LazyFx.g("PathJutsu").ura_shisho_trigger(Game.player)   # Danzō'nun ölüm mührü: çevredekileri de götürür
	LazyFx.g("Journal").on_player_defeated()   # seni yenen kişi rakibin olur; bir gün geri döner
	# sınavda ölen elenir: sınav o an biter (Chūnin her aşaması, takım sınavı)
	# Gözetmenler / hoca alandan çıkarır: Ironman'de de kalıcı ölüm ve yakalanma yok (2026-12-30 oyuncu: yazı "bir sonraki dönem katıl"
	# derken kayıt siliniyordu)
	var sinavda: bool = not int(ChuninExam.stage) in [0, 9] or Exams.cur == "bell"
	if sinavda:
		cap_vid = ""
	if not int(ChuninExam.stage) in [0, 9]:   # 9 = ev sahibi köye yolculuk (henüz sınav yok)
		ChuninExam._fail("$progress_were_badly_wounded_exam_proctors$")
	elif Exams.cur == "bell":
		Exams._clear_nodes()
		Exams._bell_result(false, "dead")
	# ölüm = yenilgi (eskiden olay sürüyordu: dirilip aynı düşmana 4-5 kez dönülüyordu)
	if not Missions.active().is_empty():
		Missions.fail("$progress_were_badly_wounded_passed_out$")
	Kage.lose_raid()
	LazyFx.g("WorldAssault").player_defeated()
	Orgs.on_player_defeated()
	var rogue = Orgs.is_rogue()
	var pr = p()
	if not sinavda:
		LazyFx.g("Yara").oyuncu_dustu()
	var lost = int(int(pr["ryo"]) * 0.1)
	if lost > 0:
		add_ryo(-lost)
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.abort()   # içeride (mağara/in) öldün: oda kapanır, kapıya atılmazsın; düşman inde seni bekler
	# Ironman: ölüm kalıcı. Yolu devralacak çocuğun varsa oyun onunla sürer; yoksa kayıt silinir, oyun biter.
	if bool(pr.get("ironman", false)) and not sinavda:
		var old_name = String(pr.get("name", ""))
		if not Legacy.heir_pool().is_empty():
			Legacy.choose_heir(Lang.tf("progress_fell_battle", {"old_name": old_name}), func(heir_id: String):
				var pass_on = func():
					var pos2 = _hospital_pos()
					_calm_after_death(pos2)
					Legacy.fallen(heir_id)
					Game.player.respawn(pos2)
					Hud.banner("$misc_new_generation$", Lang.f("family_path_lives", {"who": String(p()["name"]), "old_name": old_name.split(" ")[-1]}), Color(1.0, 0.85, 0.45))
				DeathScene.start(pass_on, func(): Hud.banner("$misc_died$", Lang.f("progress_fell_battle_forehead_protector_passes", {"old_name": old_name}), Color(0.9, 0.3, 0.3))))
		else:
			var slot_i = int(pr.get("slot", 1))
			var ozet: Dictionary = LazyFx.g("Istatistik").ozet()   # kayıt silinmeden önce: hayatının dökümü
			var over = func():
				var mn = Game.get_tree().current_scene
				Game.profile = {}   # ana menüye dönüş kaydetmesin
				Game.delete_slot(slot_i)
				if mn != null and mn.has_method("to_main_menu"):
					mn.to_main_menu()
				Game.delete_slot(slot_i)
				LazyFx.g("SonEkran").ac(ozet)
			DeathScene.start(over, func(): Hud.banner("$misc_game_over$", Lang.f("progress_dead_there_no_one_inherit", {"old_name": old_name}), Color(0.9, 0.3, 0.3)))
		return
	# kaçak, yasanın adamına yenildiyse ihtimalle yakalanır: zincir, müsadere, hapishaneye taşıma (Capture)
	if cap_vid != "":
		DeathScene.start(func(): LazyFx.g("Capture").begin(cap_vid), func(): Hud.banner(LazyFx.g("Lang").t("$progress_defeated$"), LazyFx.g("Lang").t("$progress_darkness_hear_rattle_chains$"), Color(0.9, 0.3, 0.3)))
		return
	# ölüm ara sahnesi (sendeleme -> diz çökme -> yığılma -> karanlık); yeniden doğuş karanlıkta olur
	var wake = func():
		# kaçak köy hastanesinde doğamaz: sığınağında uyanır
		var pos = Missions.open_ground(Orgs.hideout_spawn(), 6.0) if Orgs.is_rogue() else (_sur_disi(home()) if kapali else _hospital_pos())
		_calm_after_death(pos)   # sen baygınken olur: uyandığında kimse başında değildir
		Game.player.respawn(pos)
		if lost > 0:   # uyanınca fark edersin
			Hud.msg(Lang.f("progress_when_passed_out_10_money", {"lost": lost}), Color(1, 0.6, 0.5), 8.0)
	# yazı ara sahnede ekran kararırken çıkar
	var title = func(): Hud.banner("$progress_defeated$", "$progress_wake_up_at_hideout_beside$" if rogue else ("$progress_hospital_turned_away_wake_up_outside$" if kapali else "$progress_wake_up_hospital$"), Color(0.9, 0.3, 0.3))
	DeathScene.start(wake, title)


## Ölüm bütün modları kapatır (2026-12-08 kullanıcı: "mod açıkken ölünce modla doğuyorsun hastanede"): pelerin / tam dönüşüm,
## canavar Chakra / Bağ / Baryon, teknikten açılan modlar (buff'ları düşünce kendi izleyicileri görünüşü siler), göz, kapılar, uçuş.
func _modes_off_after_death() -> void:
	var pl = Game.player
	if pl == null or not is_instance_valid(pl):
		return
	if pl.flight_source() != "":
		pl.stop_flight()
	LazyFx.g("BijuModes").stop()
	if pl.combat and pl.combat.modes:
		pl.combat.modes.close_all("")
		if pl.combat.modes.cloak != null:
			pl.combat.modes.cloak.set_meta("link", false)
	for b in LazyFx.g("Modes").BUFF_OF.values():
		Buffs.remove(String(b))


## Baygınken saatler geçer: seni kovalayanlar peşini bırakır, uyanacağın yerin başındaki düşmanlar çekip gider.
## Geçici gelenler dağılır, kalıcı olanlar evine (evi buradaysa uzağa) döner; aynı düşmanın içinde tekrar tekrar doğulmaz.
func _calm_after_death(pos: Vector3) -> void:
	_modes_off_after_death()
	if Game.world:
		Game.world.env.time_of_day = fposmod(Game.world.env.time_of_day + 0.25, 1.0)
	# tam dönüşmüş jinchūriki (dev canavar) Enemy değildir: atlanınca hastanenin başında bekleyip yine öldürüyordu.
	# Önce insan hâline döner, sonra aşağıda ötekiler gibi gönderilir
	for b in get_tree().get_nodes_in_group("tailed_beasts"):
		if is_instance_valid(b) and b.get("jin_host") != null and is_instance_valid(b.jin_host) and not b.is_queued_for_deletion() \
				and b.global_position.distance_to(pos) < 400.0 and Combat.hostile(Game.player, b):
			LazyFx.g("EnemyJin").form_broken(b, false)
	for f in get_tree().get_nodes_in_group("fighters"):
		if not f is Enemy or not is_instance_valid(f) or f.is_dead() or not Combat.hostile(Game.player, f):
			continue
		var d0: float = f.global_position.distance_to(pos)
		var hunting: bool = f.target == Game.player
		if not hunting and d0 >= 170.0:
			continue
		f.lose_target(240.0)
		f.state = "idle"
		if d0 >= 170.0:
			continue   # uzakta kaldı: yalnız peşini bırakır
		var h: Vector3 = f.home
		if not bool(f.arch.get("respawn", true)):
			f.queue_free()   # kalıcı değil: sen baygınken dağılıp gitti
			continue
		if h.distance_to(pos) < 170.0:
			var a = randf() * TAU
			h = Missions.open_ground(pos + Vector3(cos(a), 0.0, sin(a)) * randf_range(210.0, 260.0), 40.0)
			f.home = h
		f.velocity = Vector3.ZERO
		f.global_position = h + Vector3.UP * 0.2
	# yoldan geçen köy takımları da gider, bir süre yenisi gelmez
	var at = Game.find_named(get_tree().current_scene, "AmbientTeams")
	if at != null:
		at.clear_near(pos, 220.0)
	WorldDay.clear_near(pos, 220.0)


func _process(_dt: float) -> void:
	if Game.player == null or Game.profile.is_empty():
		return
	LazyFx.g("Journal").tick(_dt)
	LazyFx.g("ClanMech").tick(_dt)
	_weights_tick()
	_check_rinnegan_path(_dt)
	# ziyaret edilen köyler (hızlı seyahat); büyük beş köy baştan açık (eski kayıtlar dahil)
	for big in ["konoha", "suna", "kiri", "kumo", "iwa"]:
		if not big in p()["visited"]:
			p()["visited"].append(big)
	var m = Game.to_map(Game.player.global_position)
	for v in Game.world_info["villages"]:
		if not v["id"] in p()["visited"] and m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
			p()["visited"].append(v["id"])
			Hud.banner(v["name"], "$progress_discovered_fast_travel_unlocked_map$", Color(0.8, 0.95, 1.0))
			LazyFx.g("Journal").add(Lang.f("progress_set_foot_for_first_time", {"who": Lang.who(v)}), "travel")
			add_xp(60)
	_gizli_t -= _dt
	if _gizli_t <= 0.0:
		_gizli_t = 1.0
		_gizli_yer_bak()


## Keşfedilen gizli yerler haritada kalır (oyuncu bildirimi 2026-12-25: "Akatsuki mağarasını buldum, haritaya kaydolmuyor")
var _gizli_t := 0.0
const MAGARA := "akatsuki_magara"


func _gizli_yer_bak() -> void:
	var bul: Array = p().get("gizli_yer", [])
	if MAGARA in bul:
		return
	var ic: bool = Interiors.inst != null and Interiors.inst.inside == "akatsuki_cave"
	if not ic and not WorldAkatsuki.player_in():
		var c: Array = WorldAkatsuki.CAVE   # önce ucuz uzaklık
		var pp: Vector3 = Game.player.global_position
		if Vector2(pp.x - float(c[0]), pp.z - float(c[1])).length() > 90.0 or Game.has_meta("kamui_space"):
			return
		var g: Vector3 = AkatsukiCave.gate_pos()
		if Vector2(pp.x - g.x, pp.z - g.z).length() > 55.0:
			return
	bul.append(MAGARA)
	p()["gizli_yer"] = bul
	if WorldAkatsuki.player_in():
		return   # üye zaten biliyordu: duyuru yok
	Hud.banner("$paths_hidden_place_found$", Lang.f("progress_marked_map", {"x": _magara_adi()}), Color(0.95, 0.35, 0.35))
	LazyFx.g("Journal").add("$progress_found_hidden_cave_canyon_land_rivers$", "travel")
	add_xp(60)


func _magara_adi() -> String:
	return "Akatsuki Mağarası" if WorldAkatsuki.exists() else "$menus_cave_gedo_statue$"


## Haritada kalıcı görünen gizli yerler: [{pos, name, glyph, col, important, git}]  (git: ışınlanınca varılan yer)
func gizli_yerler() -> Array:
	var out := []
	var sinav: bool = String((WorldAkatsuki.D()["me"] as Dictionary).get("test", "")) != ""
	if MAGARA in (p().get("gizli_yer", []) as Array) or (WorldAkatsuki.exists() and (WorldAkatsuki.player_in() or sinav)):
		out.append({"pos": WorldAkatsuki.cave_pos(), "name": _magara_adi(), "glyph": "◆", "col": Color(0.95, 0.3, 0.3), "important": true, "git": AkatsukiCave.gate_pos()})
	for pid in LegendPaths.PATHS:   # bulunan ustaların inleri
		if LegendPaths.state(pid) >= LegendPaths.FOUND and LegendPaths.lairs.has(pid):
			var l: Array = LegendPaths.lairs[pid]
			var q: Vector3 = Game.from_map(Vector2(float(l[0]), float(l[1])))
			q.y = Game.ground_height(q.x, q.z)
			out.append({"pos": q, "name": String(LegendPaths.PATHS[pid]["site"]["place"]), "glyph": "◆", "col": (LegendPaths.PATHS[pid]["color"] as Color).lightened(0.25), "important": true, "git": q})
	return out


## Evdeki notta oyuncunun kendi seçtiği hedefler (kanon karakterin hayali değil)
func _note_line() -> String:
	var gs = LazyFx.g("Journal").goals()
	if gs.is_empty():
		return "$progress_ill_forge_my_own_path$"
	return "$progress_my_goals$" + ", ".join(gs.map(func(g): return String(LazyFx.g("Journal").GOALS[g]["name"])))


func _check_story_levels() -> void:
	var lv = int(p()["level"])
	var rk = int(p()["rank"])
	if story() >= LazyFx.g("Journal").FREE and rk == 1 and lv == 30:
		Hud.msg(Lang.f("progress_can_apply_for_chunin_exam", {"kage": home_info()["kage"]}), Color(1, 0.8, 0.4))
	if rk == 2 and lv >= 90 and int(p()["missions_done"].get("A", 0)) >= 4 and int(p()["missions_done"].get("B", 0)) >= 6:
		Hud.msg(Lang.f("progress_can_apply_for_jonin_promotion", {"kage": home_info()["kage"]}), Color(1, 0.8, 0.4))


# ------------------------------------------------------------------ etkileşimler [F]
func interact(it: Dictionary) -> void:
	var kind: String = it["kind"]
	var pr = p()
	match kind:
		"talim":
			LazyFx.g("TakimAntrenman").I().isle(it)   # sabah takım antrenmanı
		"etkinlik":
			LazyFx.g("KoyEtkinlik").I().isle(it)   # köy şenliği / müsabakası
		"kamp":
			LazyFx.g("Kamp").I().isle(it)   # yabanda kamp: dal, ateş, çadır, av, balık
		"beast_seal", "beast_talk", "mind_exit", "jubi_revive":
			TailedBeasts.interact(it)
		"kamui_exit":
			preload("res://scripts/world/kamui_space.gd").node().leave_player()
		"aka_gate":
			WorldAkatsuki.gate(it)
		"hideout":
			WorldAkatsuki.old_hideout()
		"aka_panel":
			LazyFx.g("AkatsukiPanel").open()
		"confiscated_bag":
			LazyFx.g("Capture").take_bag()
		"evidence_store":
			LazyFx.g("Capture").take_evidence(it)
		"prison_sleep":
			LazyFx.g("Capture").sleep()
		"prison_guard":
			LazyFx.g("Capture").guard_talk()
		"prison_escape":
			LazyFx.g("Capture").escape_try()
		"prison_yard":
			LazyFx.g("Capture").yard_go()
		"hozuki_gate":
			_hozuki_gate()
		"hozuki_bookcase":
			_hozuki_bookcase(it)
		"hozuki_box":
			_hozuki_box()
		"gedo_summon":
			AkatsukiCave.summon(Interiors.inst)
		"aka_tag":
			AkatsukiCave.tear(it)
		"aka_sok":
			WorldAkatsuki.sok_dialog()
		"aka_leader":
			# üye mağarada: F panoyu açar (2026-11-30 kullanıcı: "Lidere seslen F diyor, basınca panel açılsın"); liderle konuşma panoda
			if WorldAkatsuki.player_in() and Interiors.inst != null and Interiors.inst.inside == "akatsuki_cave":
				LazyFx.g("AkatsukiPanel").open("lider" if WorldAkatsuki.player_leads() else "genel")
			else:
				WorldAkatsuki.leader_dialog()
		"petition":
			LazyFx.g("ClanIssues").audience(it)
		"clan_report":
			LazyFx.g("ClanPolitics").advisor_report(String(it.get("vid", home())))
		"anbu_report":
			LazyFx.g("ClanPolitics").anbu_talk(String(it.get("vid", home())))
		"council_door":
			LazyFx.g("ClanCouncil").enter_room(String(it.get("vid", home())))
		"org_table":
			LazyFx.g("OrgPanel").open()   # örgüt panosu (Akatsuki panosuyla aynı düzen; rehineler de burada)
		"event_talk":
			LazyFx.g("KageOffice").event_talk(int(it.get("eid", 0)), it)
		"squad_talk":
			LazyFx.g("KageOffice").squad_talk(int(it.get("i", -1)), it)
		"invest_site":
			LazyFx.g("KageInvest").site_talk(it)
		"orphan_shelter":
			LazyFx.g("OrphanPath").shelter_talk()
		"orphan_steal":
			LazyFx.g("OrphanPath").steal()
		"orphan_loot":
			LazyFx.g("OrphanPath").loot(it)
		"porg_build":
			LazyFx.g("PlayerOrg").build_here()
		"porg_uye":
			LazyFx.g("OrgHayat").konus(String(it["pid"]))
		"porg_sar":
			LazyFx.g("OrgSefer").sar(String(it["pid"]))
		"porg_ajan":
			LazyFx.g("OrgHayat").ajan_konus(String(it["vid"]))
		"porg_anma":
			LazyFx.g("OrgHayat").anma()
		"fushin":
			LazyFx.g("KageInvest").talk()
		"mulk":
			LazyFx.g("Mulk").pano(it)
		"dept_talk":
			LazyFx.g("KageOffice").dept_talk(String(it.get("id", "")))
		"office_back":
			Interiors.inst.switch_room(String(Interiors.inst.door.get("room", "kage")), String(it.get("vid", home())))
		"envoy":
			LazyFx.g("KageSummit").envoy_menu()
		"kage_audience":
			LazyFx.g("KageSummit").audience(String(it.get("vid", "")))
		"summit_door":
			LazyFx.g("KageSummit").enter_room(String(it.get("vid", home())))
		"summit_seat":
			LazyFx.g("KageSummit").open_meeting(Interiors.inst.room)
		"council_seat":
			LazyFx.g("ClanCouncil").open_meeting(String(it.get("vid", home())), Interiors.inst.room)
		"academy":
			_academy()
		"mission_board":
			_mission_board(it)
		"graveyard":
			LazyFx.g("Graveyard").talk(it)
		"ramen":
			_ramen(it)
		"rogue_stew":
			_rogue_stew(it)
		"street_food":
			_street_food(it)
		"enter":
			if Interiors.inst:
				Interiors.inst.enter(it)
		"gamble":
			LazyFx.g("Gamble").sit(it)
		"exit":
			if Interiors.inst and Interiors.inst.inside == "chunin_hall" and ChuninExam.stage == 3 and ChuninExam._duel_live() and not ChuninExam.st["duel"].is_dead():
				Hud.msg(Lang.t("$progress_match_still_cant_leave_hall_until$"), Color(1, 0.8, 0.5), 3.0)
			elif Interiors.inst:
				Interiors.inst.exit()
		"cradle":
			HomeLife.on_cradle()
		"bed":
			if HomeLife.on_bed():
				return
			_sleep(0, LazyFx.g("Lang").t("$progress_lay_down_futon_closed_eyes$") + LazyFx.g("EvEsya").uyandi())
		"inn_sleep", "inn":
			Hud.dialog(it.get("title", "$missions_innkeeper$"), LazyFx.g("Talk").keeper("inn"), [
				{"label": "$progress_eat_dinner_30_ryo_health$", "cb": func(): _eat(30, "$progress_rice_miso_soup_grilled_fish$", "$missions_innkeeper$")},
				{"label": "$progress_rent_room_sleep_40_ryo$", "cb": func(): _sleep(40, "$progress_spent_restful_night_inn_room$")},
			])
		"uzumaki_shrine":
			_uzumaki_shrine()
		"naka_tatami", "naka_up", "naka_tablet":
			LazyFx.g("UchihaLife").interact(kind)
		"shrine":
			if Eyes.clear_hatred():
				Hud.banner("$progress_peace$", "$progress_as_prayed_hatred_inside_dissolved$", Color(0.8, 0.85, 1.0))
			Buffs.add("shrine", 300.0, {"armor": 0.9, "melee": 1.05})
			Game.player.chakra = Game.player.max_chakra
			Game.save_soon()
			Hud.dialog("$progress_shrine$", "$progress_joined_hands_prayed_heart_filled$", [])   # "Yeteneklerini sıfırla" kalktı (2026-12-14 Discord): yetenek ağacı yok, para alıp hiçbir şey yapmıyordu
		"trainer":
			var vid: String = it.get("village", home())
			var topts = trainer_options(it["kinds"]) if it.has("kinds") else village_trainer_options(vid)
			var ttxt = "$progress_which_technique_would_like_learn$" if not topts.is_empty() else "$progress_theres_no_new_technique_i$"
			Hud.dialog(it.get("title", "$progress_trainer$"), ttxt, topts)
		"berber":
			LazyFx.g("Berber").I().konus(it)
		"gizli":
			LazyFx.g("AnbuGizli").I().f(it)
		"tailor":
			LazyFx.g("Yara").onar()   # terzi, üstündeki yırtıkları konuşurken diker
			Hud.gear_shop("Terzi", LazyFx.g("Gear").shop_stock("c", String(it.get("village", home()))))
		"kg_site":
			LazyFx.g("KgPaths").interact_site(it)
		"path_mentor":
			LegendPaths.interact(it)
		"home_note":
			var lv = int(pr["level"])
			Hud.dialog("$progress_notes$", Lang.f("progress_own_handwriting_power_ryo_missions", {"note_line": _note_line(), "level": lv, "rank_title": Orgs.rank_title(), "ryo": int(pr["ryo"]), "missions_done": pr["missions_done"]["D"], "missions_done2": pr["missions_done"]["C"], "missions_done3": pr["missions_done"]["B"], "missions_done4": pr["missions_done"]["A"], "missions_done5": pr["missions_done"]["S"]}) + HomeLife.note_text() + LazyFx.g("KidLife").note_text(), [
				{"label": "$progress_furnish_house$", "cb": func(): LazyFx.g("EvEsya").ac()},
				{"label": "$progress_properties_shops$", "cb": func(): LazyFx.g("MulkPanel").liste()}])
		"bbq":
			_eat(80, "$progress_yakiniku_health_chakra_restored_20$", "$progress_waiter$")
			Buffs.add("bbq", 60.0, {"melee": 1.2})
		"hospital":
			Game.player.hp = Game.player.max_hp
			var opts = []
			if int(pr["level"]) >= 4 and not "shousen" in pr["learned"]:
				opts.append({"label": "$progress_learn_medical_ninjutsu_200_ryo$", "cb": func(): _buy_learn("shousen", 200)})
			LazyFx.g("Yara").hastane(opts)
			opts.append_array(LazyFx.g("Limbs").hospital_options(String(it.get("vid", home()))))   # uzuv: kırık sarılır, protez / yenileme
			opts.append_array(trainer_options(["hospital"], 5))
			# kanon: köy hastanesi başkasının dōjutsusunu takmaz (klan gözü klanın malıdır; nakiller sahada ya da gizlice yapılır)
			var jar = not EyeSurgery.options("black").is_empty()
			Hud.dialog("$kage_hospital$", "$progress_wounds_were_dressed_youre_fully$" + ("\n\n" + "$progress_medic_refuses_eye_jar$" if jar else ""), opts)
		"training":
			_training_ground()
		"swing":
			Game.player.sit(it["pos"])
		"lookout":
			Game.save_soon()
			Hud.dialog(home_info()["lookout"], "$progress_village_lies_at_feet_will$", [])
		"rogue_broker":
			Orgs.broker_dialog()
		"rogue_hut":
			LazyFx.g("RogueHut").use()
		"rogue_board":
			if Missions.active().is_empty():
				Hud.show_mission_board(LazyFx.g("RogueJobs").BOARD)
			else:
				Hud.msg("$family_finish_what_youre_doing_first$", Color(1, 0.85, 0.6))
		"rogue_tailor", "rogue_weapons", "rogue_scrolls", "rogue_summoner", "rogue_surgeon":
			Orgs.rogue_shop(kind)
		"plaque":   # yazıt / levha: köyün lore'unu anlatan yer (Taki Kahraman Suyu köşkü...)
			Hud.dialog(String(it.get("title", "")), String(it.get("text", "")), [])
		"memorial":
			Hud.dialog("$progress_memorial_stone$", "$progress_names_shinobi_who_gave_their$", [])
		"gate":
			var gopts = []
			if Orgs.is_rogue():
				Orgs.pardon_prompt()
			else:
				if _in_home(it) and int(pr["rank"]) >= 1 and int(pr["rank"]) < 6:
					gopts.append({"label": "$progress_leave_village_become_rogue_ninja$", "cb": Orgs.defect_prompt})
				Hud.dialog("$talk_gate_guard$", LazyFx.g("Talk").keeper("gate"), gopts)
		"shop_weapons":
			Hud.dialog("Silah Dükkânı", LazyFx.g("Talk").keeper("weapon"), [
				{"label": "$akatsuki_ninja_tools$", "cb": func(): Hud.shop("Silah Dükkânı", ["kunai", "shuriken", "omori", "kamp_takimi", "mushu_dokugiri", "kosho_mimikazari", "hiko_tsubasa", "yuki_ita", "toge_dama", "kemuri_fuda", "chusha_bari", "senbon", "tag", "makibishi", "smoke", "kemuri_senkodan", "okarina", "agiz_kozu", "aobiko", "inochi_kare", "hikaridama", "togarashi_dama", "doku", "gedokuyaku", "kibaku_dama", "hyodama", "raizutsu", "suzu", "boenkyo", "bakusaidama", "kibaku_fuda", "kosen", "sode_kunai", "nuno_maki", "fuin_fuda", "kekkai_fuda"])},
				{"label": "$progress_weapons_basic_blades_always_stock_rest$", "cb": func(): Hud.gear_shop("Silahçı", LazyFx.g("Gear").shop_stock("w", String(it.get("village", home()))))},
				{"label": "$progress_outfit_sets$", "cb": func(): Hud.gear_shop("Terzi", LazyFx.g("Gear").shop_stock("c", String(it.get("village", home()))))},
			])
		"shop_weapons_old":
			Hud.shop("Silah Dükkânı", ["kunai", "shuriken", "omori", "kamp_takimi", "tag", "smoke", "scroll_katon_housenka", "scroll_suiton_suijinheki", "scroll_fuuton_daitoppa", "scroll_doton_doryuheki"])
		"shop_items":
			Hud.shop("Eczane", ["salve", "zoketsugan", "smoke"])
		"shop_scrolls":
			var sc = scroll_shop_items(999)   # liste kayar: doğana uygun tüm parşömenler
			if sc.is_empty():
				Hud.dialog("$progress_scroll_seller$", "$progress_i_dont_have_new_element$", [])
			else:
				Hud.shop("$progress_scroll_seller_element_jutsu$", sc)
		"chunin_exam":
			ChuninExam.apply()
		"fod_tower":
			ChuninExam.enter_tower()
		"quest", "bounty_board":
			pass  # Missions.on_interact ele alır
		"teahouse":
			_eat(20, "$progress_hot_green_tea_dango_youve$", "$progress_teahouse_owner$")
		"onsen":
			Game.player.hp = Game.player.max_hp
			Game.player.chakra = Game.player.max_chakra
			Hud.dialog("Kaplıca", "$progress_hot_water_washed_away_all$", [])
		"sage":
			_sage_falls()
		"contract_realm":
			LazyFx.g("Contracts").realm_interact(it)
		"contract_keeper":
			LazyFx.g("Contracts").keeper_interact(it)
		"valley":
			_valley_meditate()
		"anbu":
			Exams.anbu_offer()
		_:
			Hud.dialog(it.get("label", "").replace("[F] ", ""), "$progress_nothing_do_here_for_now$", [])
	Missions.on_interact(it)


func _in_home(it: Dictionary) -> bool:
	var v = Game.village(home())
	return Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) * 1.6


## Köyünle kanlı bıçaklısın: alarm çalıyor, köy kuşatma altında ya da Kage'sinin kanı elinde. Hastanesi sana kapalıdır
## (2026-12-23 oyuncu raporu: Konoha ninjaları peşindeyken Konoha hastanesinde uyanıp tekrar tekrar ölüyordu).
func _koy_dusman(vid: String) -> bool:
	return Orgs.blood_on(vid) or Orgs.feud_on(vid) or LazyFx.g("VillageFall").siege(vid)


## Köyün surlarından uzakta, düz ve açık bir yer
func _sur_disi(_vid: String) -> Vector3:
	var m: Vector2 = Orgs._hideout_yer(_vid)
	return Missions.open_ground(Game.from_map(m), 12.0) + Vector3(0, 0.5, 0)


func _hospital_pos() -> Vector3:
	var on = oda_onu(home(), "hospital")
	return on if on is Vector3 else home_spawn()


## Köydeki işlevli binanın kapı önü (hastane, akademi...): köy kuruluysa kapı kaydından, uzaktaysa köy planından. Yoksa null.
## Eski Konoha'nın / eski köylerin sabit noktaları yeni haritada duvar dibine düşüyordu (2026-12-23 Discord: hastane yerine Uchiha duvarı).
func oda_onu(vid: String, oda: String, yalniz_kurulu := false) -> Variant:
	var v = Game.village(vid)
	var c := Vector3(float(v["x"]), 0.0, -float(v["y"]))
	for it in Interact.items:
		if String(it.get("room", "")) == oda and String(it.get("kind", "")) == "enter" and String(it.get("vid", vid)) == vid:
			var q: Vector3 = it["out"] if it.get("out") is Vector3 else it["pos"]
			if Vector2(q.x - c.x, q.z - c.z).length() < 1500.0:
				q.y = Game.ground_height(q.x, q.z) + 0.5
				return Missions.open_ground(q, 6.0) + Vector3(0, 0.5, 0)
	if yalniz_kurulu:
		return null
	var yer: Array = []      # [x, z, yön, kapı önü payı] köy merkezine göre
	if vid == "konoha" and Game.konoha_bl != null:
		if oda == "hospital":
			var K = Game.konoha_bl
			c = K.O
			yer = [K.HILL.x, K.HILL.y + 30.0, 0.3, 7.0]
	elif vid == "kumo" and Game.kumo_bl != null:
		for b in Game.kumo_bl.P["b"]:
			if String(b["a"]) == {"hospital": "kumo_hospital", "academy": "kumo_academy"}.get(oda, ""):
				yer = [float(b["x"]), float(b["z"]), deg_to_rad(float(b["r"]) + 180.0), 14.0]
	else:
		var f := "res://data/world/sehir/%s.json" % vid
		var e = (JSON.parse_string(FileAccess.get_file_as_string(f)) as Dictionary).get("oda", {}).get(oda) if FileAccess.file_exists(f) else null
		if e is Array:
			yer = [float(e[1]), float(e[2]), float(e[3]), 4.0]
	if yer.is_empty():
		return null
	var p2 := c + Vector3(yer[0] + sin(yer[2]) * yer[3], 0.0, yer[1] + cos(yer[2]) * yer[3])
	p2.y = Game.ground_height(p2.x, p2.z) + 0.5
	return p2


## Tezgâhtaki en yakın tabureye oturt (ramen)
func _sit_at(seats: Array, face := 0.0) -> void:
	var pl = Game.player
	if seats.is_empty() or pl == null:
		return
	# boş tabure: üstünde oturan müşteri varsa atla (iki kişi aynı tabureye oturuyordu)
	var free = seats.filter(func(q):
		for v in pl.get_tree().get_nodes_in_group("talkers"):
			if is_instance_valid(v) and Vector2(v.global_position.x - q.x, v.global_position.z - q.z).length() < 0.7:
				return false
		return true)
	if free.is_empty():
		free = seats
	var best: Vector3 = free[0]
	for q in free:
		if q.distance_to(pl.global_position) < best.distance_to(pl.global_position):
			best = q
	pl.global_position = best
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	pl.facing = face
	pl.model.rotation.y = face
	pl.model.play("sit", 0.2)
	pl.input_locked = 3.5


## Uyu: sabaha atla, iyileş, kaydet (ekran kararır)
func _sleep(price: int, text: String) -> void:
	if price > 0 and int(p()["ryo"]) < price:
		Hud.dialog("$missions_innkeeper$", Lang.f("progress_one_night_ryo_sorry", {"cost": price}), [])
		return
	if price > 0:
		add_ryo(-price)
	var pl = Game.player
	if Interiors.inst:
		await Interiors.inst._fade(1.0, 0.6)
	if Game.world:
		Game.world.env.time_of_day = 0.27
	LazyFx.g("MealInvite").uyudu()
	pl.hp = pl.max_hp
	pl.chakra = pl.max_chakra
	Game.save_soon()
	if Interiors.inst:
		await get_tree().create_timer(0.6).timeout
		await Interiors.inst._fade(0.0, 0.8)
	Hud.dialog("$progress_sleep$", text, [])


## Kaçak sığınağının kazanı (2026-12-14: kaçağın da yemek yeri olsun): boş banka oturup kâseyle içilir
func _rogue_stew(it: Dictionary) -> void:
	if int(p()["ryo"]) < 20:
		Hud.dialog("$progress_pot$", "$progress_rogue_by_pot_shrugs_nothings$", [])
		return
	if Game.player.get_node_or_null("EatAnim"):
		return
	add_ryo(-20)
	Game.player.set_meta("eat_text", "$progress_eating_soup$")
	_sit_at(it.get("seats", []), float(it.get("seat_face", 0.0)))
	var ea = LazyFx.g("EatAnim").start(Game.player, LazyFx.g("BuildKonoha").RAMEN_STOOL_H)
	await ea.done
	var pl = Game.player
	if not is_instance_valid(pl):
		return
	pl.remove_meta("eat_text")
	pl.hp = minf(pl.max_hp, pl.hp + pl.max_hp * 0.5)
	pl.chakra = minf(pl.max_chakra, pl.chakra + pl.max_chakra * 0.5)
	Aging.feed(0.03)
	LazyFx.g("ClanMech").on_eat()
	Hud.msg("$progress_smoky_salty_stew_but_stomach$", Color(1, 0.85, 0.6))


## Ramen: taburede oturup gerçekten yer (EatAnim: Itadakimasu, çubuklarla lokmalar, suyunu içme); yemek bitince doyar
func _ramen(it: Dictionary) -> void:
	if int(p()["ryo"]) < 50:
		Hud.dialog("$progress_ramen_chef$", "$progress_sorry_need_50_ryo$", [])
		return
	if Game.player.get_node_or_null("EatAnim"):
		return
	add_ryo(-50)
	_sit_at(it.get("seats", []), float(it.get("seat_face", 0.0)))
	var ea = LazyFx.g("EatAnim").start(Game.player, float(it.get("seat_h", LazyFx.g("BuildKonoha").RAMEN_STOOL_H)))
	await ea.done
	Game.player.hp = Game.player.max_hp
	Game.player.chakra = Game.player.max_chakra
	Aging.feed(0.05)
	LazyFx.g("ClanMech").on_eat()
	Hud.dialog("$progress_ramen_chef$", LazyFx.g("Talk").keeper("ramen"), [])


## Sokak tezgâhı (2026-12-05): köyün kendi yemeği; satın alınca ayakta gerçekten yenir (StreetEat), bitince can + chakra %35 dolar
func _street_food(it: Dictionary) -> void:
	var SF = load("res://scripts/core/street_food.gd")
	var id := String(it.get("food", "onigiri"))
	var inf: Array = SF.info(id)
	var price := int(inf[2])
	Hud.dialog("$progress_vendor$", "%s — %s" % [inf[0], String(inf[1])], [
		{"label": Lang.f("progress_buy_eat_ryo_health_chakra", {"cost": price}), "cb": func(): _street_eat(id, price)},
	])


func _street_eat(id: String, price: int) -> void:
	if int(p()["ryo"]) < price:
		Hud.dialog("$progress_vendor$", Lang.f("missions_sorry_need_ryo", {"cost": price}), [])
		return
	if Game.player.get_node_or_null("EatAnim"):
		return
	add_ryo(-price)
	var ea = load("res://scripts/actors/street_eat.gd").start_food(Game.player, id)
	await ea.done
	var pl = Game.player
	if not is_instance_valid(pl):
		return
	pl.hp = minf(pl.max_hp, pl.hp + pl.max_hp * 0.35)
	pl.chakra = minf(pl.max_chakra, pl.chakra + pl.max_chakra * 0.35)
	Aging.feed(0.02)
	LazyFx.g("ClanMech").on_eat()


func _eat(price: int, text: String, who: String) -> void:
	if int(p()["ryo"]) < price:
		Hud.dialog(who, Lang.f("missions_sorry_need_ryo", {"cost": price}), [])
		return
	add_ryo(-price)
	Game.player.hp = Game.player.max_hp
	Game.player.chakra = Game.player.max_chakra
	Game.player.model.play("eat", 0.1, 1.0, true)
	LazyFx.g("ClanMech").on_eat()
	Hud.dialog(who, text, [])


func _buy_learn(jid: String, price: int) -> void:
	if int(p()["ryo"]) < price:
		Hud.msg("$combat_not_enough_ryo$", Color(1, 0.5, 0.4))
		return
	if LazyFx.g("JutsuCalisma").ogret(jid):   # hoca sırayı gösterir, çalışması oyuncuya kalır
		add_ryo(-price)


func _academy() -> void:
	var s = story()
	var pr = p()
	var sensei = home_info()["s1"]
	var vn = String(Game.village(home()).get("name", "Konoha"))
	var ders: Array = LazyFx.g("TakimAntrenman").ders_secenek()
	if s in [1, 2, 3] and not ders.is_empty():   # öğrenci: sabah dersi, hikâye konuşması yanında durur
		Hud.dialog(sensei, Lang.f("progress_good_morning_class_about_start", {"who": pr["name"]}), ders + [{"label": "$progress_wanted_ask_something_else$", "cb": func(): _academy_hikaye(s, sensei, vn)}])
		return
	_academy_hikaye(s, sensei, vn)


func _academy_hikaye(s: int, sensei: String, vn: String) -> void:
	var pr = p()
	match s:
		0:
			Hud.dialog(sensei, Lang.f("progress_welcome_become_ninja_must_first", {"who": Lang.who(pr)}), [])
			set_story(1)
		1:
			if int(pr["flags"].get("dummy_hits", 0)) >= 25:
				Hud.dialog(sensei, "$progress_nice_taijutsu_now_ill_teach$", [])
				learn("henge")
				set_story(2)
			else:
				Hud.dialog(sensei, Lang.f("progress_hits_go_no_slacking", {"dummy_hits": (25 - int(pr["flags"].get("dummy_hits", 0)))}), [])
		2:
			if pr["flags"].get("henge_used", false):
				Hud.dialog(sensei, "$progress_perfect_transformation_youre_ready_for$", [])
				pr["flags"]["grad_broken"] = 0
				set_story(3)
			else:
				Hud.dialog(sensei, "$progress_use_henge_with_1_key$", [])
		3:
			Exams.academy_talk()
		_:
			var opts: Array = LazyFx.g("TakimAntrenman").ders_secenek()   # sabah dersi günüyse
			if int(pr["level"]) >= 3 and not "shunshin" in pr["learned"]:
				opts.append({"label": "$progress_learn_shunshin_150_ryo$", "cb": func(): _buy_learn("shunshin", 150)})
			if int(pr["level"]) >= 5 and not "narakumi" in pr["learned"]:
				opts.append({"label": "$progress_genjutsu_lesson_narakumi_250_ryo$", "cb": func():
					if not "genjutsu" in pr["skills"]:
						pr["skills"].append("genjutsu")
					_buy_learn("narakumi", 250)})
			# akademi dersleri (2026-12-12 Discord: "Akademide öğrenilir" yazan teknikler hiçbir yerden alınamıyordu, ör. Sennen Goroshi):
			# mezuniyetten sonra hoca öğretir; ücretsiz, Güç / doğa şartı tutanlar, bir seferde en çok altısı
			var _ac := 0
			for ajid in Data.jutsu.keys():
				if _ac >= 6:
					break
				var aj = Data.jutsu[ajid]
				if not (aj is Dictionary) or String(aj.get("learn", "")) != "academy" or ajid in pr["learned"] or can_learn(ajid) != "":
					continue
				_ac += 1
				var aid := String(ajid)
				opts.append({"label": Lang.tf("progress_academy_lesson", {"who": String(aj.get("name", aid))}), "tip": String(aj.get("desc", "")), "cb": func(): LazyFx.g("JutsuCalisma").ogret(aid)})
			opts.append_array(LazyFx.g("Friends")._teacher_opts())   # Chūnin+: akademide öğretmenlik (başla / ders ver / bırak)
			var line = Lang.tf("progress_im_proud_safe_travels_whatever", {"who": Lang.who(pr)})   # önce çevir sonra ad: ad eklenmiş cümle çeviride eşleşmiyordu (yarım Türkçe kalıyordu)
			if int(pr.get("rank", 0)) < 2:
				line += " " + Lang.t("$progress_come_back_when_youre_chunin$")
			Hud.dialog(sensei, line, opts)


## Yetenek ağacını sıfırlama (tapınak / antrenman alanı): puanlar geri verilir
func respec_option() -> Dictionary:
	var cost = int(Data.skills.get("respec_cost", 500)) * maxi(1, int(p()["level"]) / 10)
	return {"label": Lang.f("progress_reset_skills_ryo", {"cost": cost}), "cb": func():
		var pr = p()
		if int(pr["ryo"]) < cost:
			Hud.msg("$combat_not_enough_ryo$", Color(1, 0.5, 0.4))
			return
		add_ryo(-cost)
		var back = LazyFx.g("Stats").respec(pr)
		if Game.player:
			Game.player.apply_profile_stats()
		Hud.msg(Lang.f("progress_skills_reset_points_returned", {"back": back}), Color(0.7, 1, 0.7))}


var _wt_last := Vector3.INF
var _wt_dist := 0.0
## Bacak ağırlıkları: hız %25 düşer; yerde koşulan her 25 m dayanıklılık (+ az hız) ustalığı verir
func _weights_tick() -> void:
	if not preload("res://scripts/combat/omori.gd").takili(p()):   # ayrı alet: hangi kıyafet olursa olsun
		_wt_last = Vector3.INF
		return
	var pl = Game.player
	if bool(p().get("omori_off", false)):   # Omori çıkarıldı: yavaşlatma ve antrenman yok, beden hafif
		_wt_last = Vector3.INF
		Buffs.add("omori_serbest", 0.5, {"speed": preload("res://scripts/combat/omori.gd").FREE_SPEED, "_name": "$progress_omori_off$", "_desc": "$progress_weights_ground_youre_very_fast$"})
		return
	Buffs.add("agirlik", 0.5, {"speed": 0.75, "_name": "$paths_leg_weights$", "_desc": "$progress_youre_slower_endurance_rises_as$"})
	var pos = pl.global_position
	if _wt_last != Vector3.INF and pl.grounded and pl.input_locked <= 0.0:
		var d = Vector2(pos.x - _wt_last.x, pos.z - _wt_last.z).length()
		if d < 3.0:   # ışınlanma / hızlı seyahat sayılmaz
			_wt_dist += d
	_wt_last = pos
	if _wt_dist >= 25.0:
		_wt_dist -= 25.0
		LazyFx.g("Mastery").gain(p(), "dayaniklilik", 0.18)
		LazyFx.g("Mastery").gain(p(), "hiz", 0.045)   # 0.015 idi (kullanıcı: hız çok yavaş)


const TALIM := {   # her köyün talim sahası: adı ve orada ne çalışılır (modeller plan/blender/talim)
	"konoha": ["$progress_training_ground_3$", "$progress_stumps_dummies_forest_edge_made_team$"],
	"suna": ["Suna no Keikoba", "$progress_sand_court_work_footing_heavy_ground$"],
	"kiri": ["Muchū no Hashira", "$progress_leap_pillar_pillar_mist_find_target$"],
	"kumo": ["Raimei no Dai", "$progress_training_top_needle_peak_balance_agility$"],
	"iwa": ["Ishiwari no Ba", "$progress_lift_round_stones_break_blocks_fists$"],
	"kusa": ["Kinoko no Hiroba", "$progress_climb_cap_cap_giant_mushrooms_bamboo$"],
	"ame": ["Haikan no Ba", "$progress_run_along_pipes_practise_wall_runs$"],
	"taki": ["Ne no Hiroba", "$progress_run_along_giant_roots_leap_hanging$"],
	"oto": ["Hibiki no Niwa", "$progress_pass_under_bell_ropes_without_sound$"],
	"yu": ["Yukemuri no Kui", "$progress_balance_training_posts_above_steaming_pool$"],
	"shimo": ["Hyōchū no Niwa", "$progress_climb_ice_pillars_then_warm_up$"],
	"tani": ["Wareme no Ba", "$progress_climb_ravine_walls_rope_cross_rope$"],
	"nami": ["Hobashira no Hama", "$progress_climb_net_beached_boat_up_top$"],
	"uzushio": ["Uzu no Niwa", "$progress_spiral_court_old_seal_masters_seal$"],
	"tetsu": ["Tameshigiri no Ba", "$progress_straw_roll_cutting_ground_sword_practice$"],
}
func _training_ground() -> void:
	var pr = p()
	var s = story()
	if s == 3 and pr["flags"].get("academy_passed", false):
		Hud.dialog(LazyFx.g("GeninSquad").sensei_name(), "$progress_so_graduated_i_choose_my$", [{"label": "$progress_start_team_test$", "cb": Exams.bell_start}, {"label": "$progress_bit$", "cb": func(): pass}])
		return
	# chakra kâğıdı testi: mezun olmuş ama doğasını bilmeyen herkes isteğe bağlı yapabilir
	if s >= LazyFx.g("Journal").FREE and not pr.get("element_known", false):
		var el: String = pr["elements"][0]
		var names = {"katon": "$progress_paper_burned_ash_fire_katon$", "suiton": "$progress_paper_got_wet_water_suiton$", "fuuton": "$progress_paper_split_two_wind_fuuton$",
			"doton": "$progress_paper_crumbled_earth_doton$", "raiton": "$progress_paper_crinkled_lightning_raiton$"}
		pr["element_known"] = true
		Hud.dialog(LazyFx.g("GeninSquad").sensei_name(), Lang.f("progress_channel_chakra_into_chakra_paper", {"names": names[el]}), [])
		var starter = {"katon": "katon_goukakyuu", "suiton": "suiton_suikoudan", "fuuton": "fuuton_shinkuu", "doton": "doton_doryuusou", "raiton": "raiton_nagashi"}[el]
		learn(starter)
		LazyFx.g("Journal").add(Lang.f("progress_chakra_paper_revealed_nature", {"text": el.capitalize()}), "milestone")
		return
	var opts = []
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 25 and "raiton" in pr["elements"] and not "raiton_chidori" in pr["learned"]:
		opts.append({"label": "$progress_chidori_training_800_ryo$", "cb": func(): _buy_learn("raiton_chidori", 800)})
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 30 and "katon" in pr["elements"] and not "katon_karyuu" in pr["learned"]:
		opts.append({"label": "$progress_karyuu_endan_training_1200_ryo$", "cb": func(): _buy_learn("katon_karyuu", 1200)})
	opts.append_array(village_trainer_options(home()))
	var ts: Array = TALIM.get(LazyFx.g("VillageFall").vid_at(Game.player.global_position, 1.3), TALIM["konoha"])
	Hud.dialog(String(ts[0]), Lang.t(String(ts[1])) + "\n" + Lang.t("$progress_can_practise_combos_dummies_chakra_kneading$"), opts)


## Sonun Vadisi meditasyonu: Güç 35'te bir kez, iki heykelin arasında ikinci chakra doğası uyanır (oyuncu 2026-12-12: "meditasyon hiçbir şey yapmıyor").
## Öncesinde ve sonrasında oturup dinlenmek chakrayı doldurur.
func _valley_meditate() -> void:
	var pr = p()
	var pl = Game.player
	if pl == null:
		return
	var ready: bool = int(pr["level"]) >= 35 and not bool(pr.get("flags", {}).get("valley_awake", false)) and (pr["elements"] as Array).size() < 5
	pl.input_locked = maxf(pl.input_locked, 4.2)
	if pl.model:
		pl.model.play("sit", 0.3)
	Sfx.play("chakra", pl.global_position, 0.7)
	await get_tree().create_timer(4.0).timeout
	if not is_instance_valid(pl):
		return
	pl.chakra = pl.max_chakra
	if pl.model:
		pl.model.play("idle", 0.3)
	if not ready:
		var txt := "$progress_river_roars_between_two_giant$"
		if int(pr["level"]) < 35:
			txt += "$progress_hidden_awakening_awaits_at_power$"
		Hud.dialog("Sonun Vadisi", txt, [])
		return
	var opts = []
	for e in ["katon", "suiton", "fuuton", "doton", "raiton"]:
		if e in pr["elements"]:
			continue
		opts.append({"label": String(LazyFx.g("Elements").NAMES.get(e, e.capitalize())), "cb": func():
			if not pr.has("flags"):
				pr["flags"] = {}
			pr["flags"]["valley_awake"] = true
			pr["elements"].append(e)
			var starter = {"katon": "katon_goukakyuu", "suiton": "suiton_suikoudan", "fuuton": "fuuton_shinkuu", "doton": "doton_doryuusou", "raiton": "raiton_nagashi"}[e]
			learn(starter)
			clan_unlocks(true)
			if Game.player:
				Game.player.apply_profile_stats()
			Hud.banner("$progress_new_chakra_nature$", String(LazyFx.g("Elements").NAMES.get(e, e.capitalize())), Color(0.9, 0.75, 0.3))
			Sfx.play("levelup", null, 0.6)
			Game.save_soon()})
	Hud.dialog("Sonun Vadisi", "$progress_shadow_two_statues_chakra_split$", opts)


func _sage_falls() -> void:
	var pr = p()
	var opts = []
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 25 and not "rasengan" in pr["learned"]:
		opts.append({"label": "$progress_rasengan_training_3_stages$", "cb": func(): RasenganTraining.start()})
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 22 and not "kuchiyose" in pr["learned"]:
		opts.append({"label": "$progress_sign_toad_contract$", "cb": func(): LazyFx.g("Contracts").sign("kurbağa")})
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 40 and not "sage" in pr["skills"]:
		opts.append({"label": "$progress_sage_training_natural_energy_meditation$", "cb": func():
			if Game.player and Game.player.combat and Game.player.combat.modes:
				Game.player.combat.modes.start_sage_training("kurbağa")})
	opts.append_array(LazyFx.g("SageOgret").bilge_opts())
	Hud.dialog("$progress_elder_toad_sage$", "$progress_listen_natures_energy_youngster_those$" if opts.is_empty() else "$progress_youre_ready_what_would_like$", opts)


func _mission_board(it: Dictionary) -> void:
	var pr = p()
	var s = story()
	if Orgs.is_rogue() and _in_home(it):
		Hud.dialog(home_info()["kage"] + "$progress_tower$", "$progress_there_no_missions_for_rogue$", [])
		return
	if _in_home(it):
		var rk = int(pr["rank"])
		if rk >= 6:
			Hud.dialog(home_info()["kage"] + "$progress_tower$", Lang.f("progress_desk_awaits", {"kage": home_info()["kage"]}), [
				{"label": "$progress_sit_at_kages_desk$", "cb": func(): LazyFx.g("KageOffice").desk_sit()},
				{"label": "$progress_look_at_mission_board$", "cb": func(): Missions.open_board(it)}])
			return
		var opts = []
		if rk == 2 and int(pr["level"]) >= 90:
			opts.append({"label": "$progress_jonin_promotion_review_2$", "cb": func(): Exams.jonin_offer()})
		if rk >= 2 and int(pr["level"]) >= 70 and String(pr.get("specialty", "")) == "":
			opts.append({"label": "$progress_choose_tokubetsu_jonin_specialty$", "cb": func(): Exams.specialty_offer()})
		if rk in [3, 4] and int(pr["level"]) >= 180:
			opts.append({"label": Lang.f("progress_candidacy", {"kage": home_info()["kage"]}), "cb": func(): Kage.offer_candidacy()})
		if s >= LazyFx.g("Journal").FREE and int(pr["level"]) >= 30 and rk == 1:
			opts.append({"label": "$progress_apply_for_chunin_exam$", "cb": func(): ChuninExam.apply()})
		if it.get("kage_office", false):
			opts.append_array(LazyFx.g("Friends")._kage_teach_opts())   # isteğe bağlı öğretmenlik / genin takımı
		if it.has("giver"):
			opts.append_array(LazyFx.g("ClanLead").kage_opts(it))   # klan kurma izni / klan başı olarak huzura çıkma
		if not opts.is_empty():
			opts.push_front({"label": "$progress_show_missions$" if it.has("giver") else "$progress_mission_board$", "cb": func(): Missions.open_board(it)})
			if it.has("giver"):
				Hud.dialog(it["giver"], _kage_greet(it, true), opts)
			else:
				Hud.dialog(home_info()["kage"] + "$progress_tower$", "$progress_what_brings_here$", opts)
			return
	# Kage ofisinde görevleri Kage'nin kendisi verir
	if it.has("giver"):
		Hud.dialog(it["giver"], _kage_greet(it, _in_home(it)), [
			{"label": "$progress_show_missions$", "cb": func(): Missions.open_board(it)},
			{"label": "$progress_nothing_for_now$", "cb": func(): pass}])
		return
	Missions.open_board(it)


## Kage'nin karşılaması: rütbeye ve köy aidiyetine göre
func _kage_greet(it: Dictionary, home_v: bool) -> String:
	var nm = String(p().get("name", "ninja"))
	if not home_v and int(p().get("rank", 0)) >= 6:
		return Lang.f("progress_its_honour_host_kage_my", {"who": nm})
	if not home_v:
		var vn = String(Game.village(String(it.get("vid", ""))).get("name", "$progress_our_village$"))
		return Lang.f("progress_welcome_foreign_ninja_if_want", {"village": vn})
	var rk = int(p().get("rank", 0))
	var lines = []
	match rk:
		0, 1:
			lines = [Lang.f("progress_ah_for_young_genin_every", {"who": nm}),
				Lang.f("progress_i_see_enthusiasm_d_rank", {"who": nm}),
				Lang.f("progress_how_getting_along_with_team", {"who": nm})]
		2:
			lines = [Lang.f("progress_chunin_no_longer_just_follow", {"who": nm}),
				Lang.f("progress_theres_movement_at_borders_ive", {"who": nm})]
		3, 4:
			lines = [Lang.f("progress_youre_one_village_ninja_i", {"who": nm}),
				Lang.f("progress_half_reports_my_desk_bear", {"who": nm})]
		_:
			lines = [Lang.f("progress_welcome_villages_future_rests_shoulders", {"who": nm})]
	return lines.pick_random()


## Uzumaki maske tapınağı (kanon: Shiki Fūjin bir Uzumaki mühür tekniği; Shinigami maskesi klanın maske iblisi odasında
## saklanır). Yalnız Uzumaki klanı ya da bir Kage tekniği burada öğrenebilir; güç şartı jutsunun seviyesi.
## AME SAVAŞ YETİMİ (2026-12-02 kullanıcı: "yağmur köyü için yetim çocuk oynayabilme"; kanon: Nagato — savaşta öldürülen anne babası,
## Rinnegan, Yahiko ve Konan'la büyür, Jiraiya'dan ders, Hanzō pususu, Akatsuki): iki göz doğuştan Rinnegan; aile savaşta ölmüş;
## WorldAkatsuki'nin yetim takımında Rinnegan'lı çocuk oyuncunun kendisi (lider oğlan + kız oyuncunun yakın arkadaşı, takımında).
func orphan_setup() -> void:
	var pr = p()
	pr["orphan_start"] = true
	var G = LazyFx.g("Gear")
	G.ensure(pr)
	for slot in ["sag_goz", "sol_goz"]:
		G.grant(pr, "goz_rinnegan", slot, null, null, {"lvl": 1, "origin": "dogustan", "xp": 0.0})
	G.apply_look(pr)
	clan_unlocks(false)
	pr["kin_fate"] = {"ev": "yetim", "sib": [], "care": ""}   # bu kökenin kendi hikâyesi var: rastgele aile kurulmaz
	LazyFx.g("Kin").ensure()
	for rel in ["baba", "anne", "kardeş"]:
		var id: String = LazyFx.g("Kin").id_of(rel)
		if id != "" and Friends.all().has(id):
			var f: Dictionary = Friends.all()[id]
			f["status"] = "öldü"
			f["party"] = false
			f["news"] = "$progress_died_war_streets_ame$"
	LazyFx.g("Journal").add("$progress_my_mother_father_died_war$", "milestone")
	LazyFx.g("OrphanPath").start()   # akademi yok: yetim yolu (barınak, hayatta kalma, gezgin sennin)


## Hōzuki-jō kapısı: kaleyi Kusagakure yönetir (Narutopedia). Tenrō klanı (kalenin efendileri: Mui, Mujō) ya da Kusa'nın Osa'sı
## efendinin dairesine çıkar; başkası buraya ancak zincirle (mahkûm) girer.
func hozuki_master_ok() -> bool:
	if Orgs.is_rogue():
		return false
	return String(p().get("clan", "")) == "tenro" or (Kage.is_kage() and home() == "kusa")


func _hozuki_gate() -> void:
	var L = LazyFx.g("Lang")
	if not hozuki_master_ok():
		Hud.msg(L.t("$progress_hozuki_castles_iron_gate_shut$"), Color(0.85, 0.7, 0.6), 5.0)
		return
	Hud.dialog(L.t("$misc_hozuki_castle_2$"), L.t("$progress_guards_recognise_bow_castle_belongs$"), [
		{"label": L.t("$progress_go_up_masters_quarters$"), "cb": func():
			var H = load("res://scripts/world/hozuki_castle.gd")
			var gp: Vector3 = H.gate_pos()
			Interiors.inst.enter({"kind": "enter", "room": "hozuki_keep", "vid": "kusa", "pos": gp, "out": gp})},
		{"label": L.t("$beasts_cancel$"), "cb": func(): pass}])


## Kitaplığın arkasındaki gizli merdiven (Blood Prison: kutu, efendinin odasındaki kitaplığın arkasından inilen yer altı laboratuvarında)
func _hozuki_bookcase(it: Dictionary) -> void:
	var I = Interiors.inst
	if I == null:
		return
	if bool(it.get("down", true)):
		Hud.msg(LazyFx.g("Lang").t("$progress_bookcase_slides_aside_behind_stone$"), Color(0.85, 0.75, 0.6), 4.0)
		I._teleport(I.L(40.0 - 5.5, 0.1, 2.6), 0.0)
	else:
		I._teleport(I.L(5.2, 0.05, 11.0), 180.0)


func _hozuki_box() -> void:
	var pr = p()
	var L = LazyFx.g("Lang")
	var jd: Dictionary = Data.jutsu.get("gokuraku_no_hako", {})
	var ttl: String = L.t("Gokuraku no Hako")
	if "gokuraku_no_hako" in pr["learned"]:
		Hud.dialog(ttl, L.t("$progress_box_rests_its_sealed_pedestal$"), [])
		return
	if int(pr["level"]) < int(jd.get("level", 90)):
		Hud.dialog(ttl, Lang.tf("progress_boxs_seals_push_back_lack", {"level": int(jd.get("level", 90))}), [])
		return
	Hud.dialog(ttl, L.t("$progress_box_ultimate_bliss_dates_back$"), [
		{"label": L.t("$progress_bind_boxs_seal_own_chakra$"), "cb": func():
			learn("gokuraku_no_hako")
			Hud.banner("GOKURAKU NO HAKO", L.t("$progress_boxs_chains_bound_chakra_can$"), Color(0.85, 0.55, 0.4))
			LazyFx.g("Journal").add("$progress_beneath_hozuki_castle_i_bound$", "milestone")},
		{"label": L.t("$progress_dont_touch$"), "cb": func(): pass}])


func _uzumaki_shrine() -> void:
	var pr = p()
	var jd: Dictionary = Data.jutsu.get("shiki_fujin", {})
	if "shiki_fujin" in pr["learned"]:
		Hud.dialog("$progress_uzumaki_mask_shrine$", "$progress_demon_masks_walls_silent_empty$", [])
		return
	var ok_blood = String(pr.get("clan", "")) == "uzumaki" or Kage.is_kage()
	if not ok_blood:
		Hud.dialog("$progress_uzumaki_mask_shrine$", "$progress_door_sealed_with_uzumaki_seals$", [])
		return
	if int(pr["level"]) < int(jd.get("level", 28)):
		Hud.dialog("$progress_uzumaki_mask_shrine$", Lang.f("progress_seals_opened_but_chakra_front", {"level": int(jd.get("level", 28))}), [])
		return
	Hud.dialog("$progress_uzumaki_mask_shrine$", "$progress_demon_masks_hang_along_walls$", [
		{"label": "$progress_put_shinigami_mask$", "cb": func():
			if Game.player:
				var pl = Game.player
				var sg = LazyFx.g("Shinigami").spawn(pl.get_tree().current_scene, pl.global_position - pl.face_dir() * 1.4, atan2(-pl.face_dir().x, -pl.face_dir().z))
				sg.fade(0.6, 0.8)
				pl.get_tree().create_timer(3.0).timeout.connect(Combat.if_alive([sg], func():
					if is_instance_valid(sg):
						sg.fade(0.0, 0.6)
						pl.get_tree().create_timer(0.7).timeout.connect(Combat.if_alive([sg], func(): if is_instance_valid(sg): sg.queue_free()))))
			learn("shiki_fujin")
			Hud.banner("$progress_shiki_fujin$", "$progress_god_death_appeared_behind_know$", Color(0.7, 0.6, 0.85))
			LazyFx.g("Journal").add("$progress_i_put_shinigami_mask_at$", "milestone")},
		{"label": "$progress_dont_touch$", "cb": func(): pass}])
