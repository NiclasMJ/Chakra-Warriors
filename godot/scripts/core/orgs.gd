extends Node
## Örgütler ve dünya olayları (autoload "Orgs"):
##  ANBU ve Kök (Ne) özel görevleri, kaçak ninja olmak (alın bandı çizik, av-ninjaları peşinde, Bingo Kitabı'nda kendi kaydın),
##  Akatsuki (özgün üyeler) — geç oyunda kuyruklu canavar avı (kuyruklu canavar ajanı için sinyaller/API),
##  dünya olayları: sınır savaşı, Chūnin finalinde istila (dev yılanlar), Büyük Ninja Savaşı.

signal beast_hunt_started()
signal war_started()
signal war_ended(won: bool)
signal player_defected()
signal player_pardoned()

## Akatsuki: iki kişilik takımlar (özgün üyeler; kanon karakter yok)
const AKATSUKI := [
	{"name": "Kuroshio Ren", "style": "kenjutsu", "alias": "$akatsuki_fang_depths$", "v": "kiri", "el": "suiton", "j": ["suiton_suiryuudan", "suiton_suikoudan"], "weapon": "nodachi", "hair": "dağınık", "hp": 3200.0, "pair": 0},
	{"name": "Hibana Seiji", "style": "bakuton", "alias": "$akatsuki_ash_rain$", "v": "iwa", "el": "katon", "j": ["katon_goukakyuu", "katon_housenka"], "weapon": "", "hair": "uzun", "hp": 2900.0, "pair": 0},
	{"name": "Raikō Tsubasa", "style": "kenjutsu", "alias": "$akatsuki_blue_lightning$", "v": "kumo", "el": "raiton", "j": ["raiton_chidori", "raiton_nagashi"], "weapon": "katana", "hair": "diken", "hp": 3000.0, "pair": 1},
	{"name": "Sunagami Ezo", "style": "kugutsu", "alias": "$akatsuki_sand_puppeteer$", "v": "suna", "el": "fuuton", "j": ["fuuton_daitoppa", "fuuton_shinkuu"], "weapon": "", "hair": "kısa", "hp": 2800.0, "pair": 1},
	{"name": "Mukuro Shinya", "style": "fuin", "alias": "$akatsuki_gravekeeper$", "v": "konoha", "el": "doton", "j": ["doton_doryuheki", "doton_doryuusou"], "weapon": "kusarigama", "hair": "kase", "hp": 3400.0, "pair": 2},
	{"name": "Amane Kiyoha", "style": "genjutsu", "alias": "$akatsuki_paper_angel$", "v": "ame", "el": "fuuton", "j": ["fuuton_shinkuu"], "weapon": "", "hair": "uzun", "hp": 2700.0, "pair": 2, "f": true},
	{"name": "Gekkō Saizō", "style": "kenjutsu", "alias": "$akatsuki_moon_shadow$", "v": "oto", "el": "katon", "j": ["katon_goukakyuu"], "weapon": "katana", "hair": "uzun", "hp": 3100.0, "pair": 3},
	{"name": "Tsuchigumo Bō", "style": "taijutsu", "alias": "$akatsuki_thousand_scars$", "v": "taki", "el": "doton", "j": ["doton_doryuusou"], "weapon": "savas_cekici", "hair": "kısa", "hp": 3800.0, "pair": 3},
	{"name": "Yoake no Kami", "style": "genjutsu", "alias": "$akatsuki_leader_organization$", "v": "ame", "el": "suiton", "j": ["suiton_suiryuudan", "raiton_nagashi", "fuuton_daitoppa"], "weapon": "", "hair": "diken", "hp": 6500.0, "pair": 4, "leader": true},
]

## Kaçak rütbeleri: şöhret (infamy) eşiği, ad, alınabilecek en yüksek iş rütbesi
const ROGUE_RANKS := [[0, "$family_rogue_ninja$", "C"], [300, "Yōhei", "B"], [900, "Tehaisha", "A"], [2000, "Yami no Tehaisha", "S"], [4000, "Densetsu no Nukenin", "S"]]   # 抜け忍, 傭兵 (paralı asker), 手配者 (aranan), 闇の手配者, 伝説の抜け忍
## Kaçak bu büyük gizli köylerde düşmandır (muhafızlar saldırır); küçük kasabalarda saklanabilir
const ROGUE_BANNED := ["konoha", "suna", "kiri", "kumo", "iwa", "ame"]

var _hideout_node: Node3D = null
var _raid := {}
var _t := 0.0
var _hunt_t := 0.0
var _hunter_t := 0.0
var _hunter_next := 900.0   # sonraki av-ninjası baskınına kalan süre (10-20 dk rastgele)
var _spawned: Array = []
var _invasion := {}


func p() -> Dictionary:
	return Game.profile


func state() -> Dictionary:
	if not p().has("orgs") or not p()["orgs"] is Dictionary:
		p()["orgs"] = {"hunt": false, "captured": [], "events": {}, "war": "none", "bounty": 0, "summit": false}
	return p()["orgs"]


func flags() -> Dictionary:
	return Exams.flags()


func is_akatsuki() -> bool:
	return bool(flags().get("akatsuki_member", false))


func is_rogue() -> bool:
	return not Game.profile.is_empty() and bool(flags().get("rogue", false))


# ================================================================== Akatsuki API (kuyruklu canavar ajanı için)
func members() -> Array:
	return AKATSUKI


func is_hunting() -> bool:
	return WorldAkatsuki.exists() and String(WorldAkatsuki.D()["phase"]) == "biju"   # tek kaynak dünyadaki gerçek örgüt


func captured() -> Array:
	var bs: Dictionary = TailedBeasts.beasts()
	return bs.keys().filter(func(id): return String(bs[id].get("state", "")) in ["mazo", "aka_seal"])


## Görev düşmanı olarak gerçek üye: "lider" ya da en güçlü öteki üye; örgüt yoksa ""
func aka_kisi(kim: String) -> String:
	var ms: Array = WorldAkatsuki.members()
	if ms.is_empty():
		return ""
	var lid := String(WorldAkatsuki.D()["leader"])
	if kim == "lider" and WorldAkatsuki._ok(lid):
		return lid
	ms.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	for q in ms:
		if String(q["id"]) != lid:
			return String(q["id"])
	return String(ms[0]["id"])


## Örgüt canavar avına başlayınca köyün jōnin'ine Kage haber verir (bir kez)
func _hunt_haber() -> void:
	state()["hunt"] = true
	beast_hunt_started.emit()
	Hud.news("$akatsuki_akatsuki_has_made_its_move$", "$akatsuki_red_clouded_cloaks_have_begun$", Color(0.85, 0.15, 0.15))
	Hud.dialog(Kage.sozcu(), Lang.tf("akatsuki_our_intelligence_confirmed_akatsuki_gathering_ta", {"who": String(WorldAkatsuki.leader().get("name", "?")), "n": WorldAkatsuki.members().size()}), [])


func akatsuki_look(m: Dictionary) -> Dictionary:
	# dik yakalı, bileğe inen siyah pelerin: beyaz kenarlı kızıl bulutlar
	var lk = LazyFx.g("Outfits").roll("akatsuki", m["v"])
	lk.merge({"gender": "f" if m.get("f", false) else "m", "hair_style": m["hair"], "hair": Color(0.1, 0.08, 0.1) if randf() < 0.5 else Color(0.55, 0.15, 0.15),
		"band": Color(0.2, 0.2, 0.25), "band_style": "slashed", "village": m["v"], "face_mark": "yok", "age": "adult", "weapon_r": m["weapon"] if m["weapon"] != "" else null}, true)
	return lk


## Akatsuki üyesinin dövüş tarzı: her kayıtta rastgele (kayda bağlı tohum), aynı kayıtta sabit; lider dâhil herkes farklı olabilir
func aka_style(m: Dictionary) -> String:
	var st = state()
	if not st.has("aka_styles"):
		var rng = RandomNumberGenerator.new()
		rng.seed = int(p().get("seed", 1)) * 13 + 5
		var pool = ["kenjutsu", "kugutsu", "genjutsu", "taijutsu", "fuin", "bakuton", "kuchiyose"]
		var d = {}
		for mm in AKATSUKI:
			d[mm["name"]] = pool[rng.randi() % pool.size()]
		st["aka_styles"] = d
	return String(st["aka_styles"].get(m["name"], m.get("style", "genjutsu")))


func spawn_member(m: Dictionary, at: Vector3) -> Enemy:
	var e = Enemy.new()
	var a = Enemy.archetype("rogue", 0)
	var lv = maxi(40, int(p().get("level", 1)) + 5)
	a["name"] = "%s «%s»" % [m["name"], m["alias"]]
	a["hp"] = float(m["hp"])
	a["level"] = lv
	a["power"] = 3.0 if not m.get("leader", false) else 3.8
	a["element"] = m["el"]
	a["jutsu"] = m["j"]
	a["guard"] = 0.5
	a["sub"] = 0.4
	a["aggr"] = 0.85
	a["xp"] = lv * 40
	a["ryo"] = lv * 60
	a["respawn"] = false
	a["look"] = akatsuki_look(m)
	a["faction"] = "akatsuki"
	LazyFx.g("BossStyles").dress(a, "S", hash(m["name"]), aka_style(m))
	a["name"] = "%s «%s»" % [m["name"], m["alias"]]   # tarz başlığı ada eklenmesin (lider "Kuklacı" diye anılıyordu)
	e.setup(a)
	e.set_meta("akatsuki", m["name"])
	get_tree().current_scene.add_child(e)
	at.y = Game.ground_height(at.x, at.z)
	e.global_position = at
	e.home = at
	_spawned.append(e)
	return e


# ================================================================== ANBU / Kök
func anbu_hq() -> void:
	var opts = []
	for m in anbu_missions():
		opts.append({"label": "[%s] %s" % [m["rank"], m["title"]], "tip": m["brief"], "cb": func(): Missions.accept(m)})
	if flags().get("root_member", false):
		opts.append({"label": "$akatsuki_missions_shadow_root$", "cb": root_board})
	Hud.dialog("$progress_anbu_headquarters$", "$akatsuki_put_mask_todays_special_missions$", opts)


func anbu_missions() -> Array:
	var vid = Progress.home()
	var out = []
	var rogue_camp = Missions._spot(vid, 600, 1200)
	out.append({"title": "$akatsuki_anbu_rogue_pursuit$", "rank": "A", "village": vid, "giver": "$clans_anbu_commander$", "brief": "$akatsuki_chunin_who_fled_village_heading$",
		"steps": [{"kind": "goto", "at": Missions._near_spot(rogue_camp, 120, 160), "r": 12.0, "name": "$akatsuki_last_known_location$", "text": "$akatsuki_go_where_fugitive_was_last$"},
			{"kind": "kill", "at": rogue_camp, "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$akatsuki_hyoma_rogue_chunin$", "hp": 1500.0, "level": 30, "power": 2.3, "flee": true}, "text": "$akatsuki_capture_fugitive_their_accomplices$"}]})
	var spy = Missions._spot(vid, 300, 800)
	out.append({"title": "$akatsuki_anbu_spy_network$", "rank": "S", "village": vid, "giver": "$clans_anbu_commander$", "brief": "$akatsuki_another_villages_spies_planning_assassinate$",
		"steps": [{"kind": "goto", "at": Missions._near_spot(spy, 80, 100), "r": 10.0, "night": true, "name": "$akatsuki_spy_camp$", "text": "$akatsuki_go_near_camp_at_night$"},
			{"kind": "stealth", "at": spy, "enemy": ["kumo", "iwa", "kiri", "suna"].pick_random(), "n": 5, "goal": "$akatsuki_assassination_plan$", "text": "$akatsuki_take_plan_without_being_noticed$"},
			{"kind": "kill", "at": Missions._near_spot(spy, 120, 200), "enemy": "rogue", "n": 3, "boss": {"name": "$akatsuki_kagero_spy_chief$", "hp": 2400.0, "level": 36, "power": 2.6}, "text": "$akatsuki_silence_spy_chief$"}]})
	var bd = Missions._spot(vid, 400, 900)
	out.append({"title": "$akatsuki_anbu_kage_guard$", "rank": "A", "village": vid, "giver": "$clans_anbu_commander$", "brief": "$akatsuki_kage_going_meeting_at_border$",
		"steps": [{"kind": "defend", "at": bd, "enemy": "rogue", "waves": [4, 4, 5], "text": "$akatsuki_protect_meeting_place_against_ambushes$"},
			{"kind": "goto", "at": Missions._inside(vid, 0.0, 0.25), "r": 20.0, "name": "$progress_kage_tower$", "text": "$missions_return_village$"}]})
	out.append_array(anbu_world_missions())
	return out


## Dünyanın gerçek durumundan ANBU görevleri (2026-11-30): klan gözetimi, darbe hazırlığı, gergin köyün casusları, Akatsuki izi,
## köyden kaçmış gerçek Bingo kaçağı. Oyuncu ANBU iken Kage bunlar için ulak gönderir (anbu_call).
func anbu_world_missions() -> Array:
	var vid = Progress.home()
	var out = []
	var CP = LazyFx.g("ClanPolitics")
	var CF = LazyFx.g("ClanFolk")
	var WR = LazyFx.g("WorldRelations")
	var AG = LazyFx.g("AnbuGizli")
	# 0) başka köyün gerçek Kage binasına gece sızması: en kötü ilişkili iki köy
	for f0 in AG.hedefler(vid).slice(0, 2):
		out.append(AG.sizma_gorevi(vid, f0))
	# 1) bağlılığı düşük klan: büyüklerinin gece toplantısı saklanıp dinlenir (plan varsa ortaya çıkar)
	var low: Array = CP.clans_of(vid).filter(func(c): return int(CP.rec(vid, c)["rel"]) < 0)
	low.sort_custom(func(a, b): return int(CP.rec(vid, a)["rel"]) < int(CP.rec(vid, b)["rel"]))
	if not low.is_empty():
		var c: String = low[0]
		var plot: bool = int(CP.rec(vid, c).get("plot", 0)) == 1
		out.append(AG.gozetim_gorevi(vid, c))
		# 2) bilinen darbe hazırlığı: elebaşlarını sustur
		if plot:
			var hd: Dictionary = CF.head(vid, c)
			var bn: String = CF.pname(hd, c) if not hd.is_empty() else Lang.f("akatsuki_ringleader", {"clan": CP.cn(c)})
			var spot = Missions._spot(vid, 250, 500)
			out.append({"title": "$akatsuki_anbu_stop_coup$", "rank": "S", "village": vid, "giver": "Kage", "hook": "Orgs.anbu_done", "anbu": "darbe", "clan": c,
				"brief": Lang.f("akatsuki_ringleaders_clan_meeting_secret_outside", {"clan": CP.cn(c)}),
				"steps": [{"kind": "goto", "at": Missions._near_spot(spot, 90, 120), "r": 12.0, "night": true, "name": "$akatsuki_secret_meeting$", "text": "$akatsuki_approach_meeting_place$"},
					{"kind": "kill", "at": spot, "enemy": "rogue", "n": 3, "boss": {"name": bn, "hp": 2600.0, "level": 40, "power": 2.6}, "text": "$akatsuki_scatter_plotters$"}]})
	# 3) gergin köy: sınırdaki casus kampı
	for v in WR.GREAT:
		if v != vid and ((WR.rel(vid, v) <= WR.TENSE_AT and not WR.at_war(vid, v)) or LazyFx.g("KageOrders").calindi(v)):
			var sp = Missions._spot(vid, 500, 1000)
			out.append({"title": Lang.f("akatsuki_anbu_spies", {"village": WR.vn(v)}), "rank": "A", "village": vid, "giver": "Kage", "hook": "Orgs.anbu_done", "anbu": "casus", "foe": v,
				"brief": Lang.f("akatsuki_with_tension_high_with_spy", {"village": WR.vn(v)}),
				"steps": [{"kind": "stealth", "at": sp, "enemy": v, "n": 4, "goal": "$akatsuki_spy_reports$", "text": "$akatsuki_take_reports_unseen_f$"},
					{"kind": "kill", "at": Missions._near_spot(sp, 80, 140), "enemy": v, "n": 3, "text": "$akatsuki_scatter_spies$"}]})
			break
	# 3b) SESSİZ EMİR (gizlilik, 2026-12-10): gergin / savaştaki köyün casus şefi ya da köyün kaçak muhbiri, nöbetçilerinin ortasında
	var foe := "rogue"
	for v in WR.GREAT:
		if v != vid and WR.rel(vid, v) <= WR.TENSE_AT:
			foe = v
			break
	var asp2 = Missions._spot(vid, 450, 900)
	var tn: String = ["Kagenui Sōma", "Yamiyo Kenta", "Shirabe Tōru", "Kurogane Hisa", "Utsuro Gen"].pick_random()
	out.append({"title": "$akatsuki_anbu_silent_order$", "rank": "S", "village": vid, "giver": "Kage", "hook": "Orgs.anbu_done", "anbu": "suikast", "foe": foe,
		"brief": Lang.f("akatsuki_selling_names_our_villages_ninja", {"text": tn}),
		"steps": [{"kind": "goto", "at": Missions._near_spot(asp2, 90, 120), "r": 12.0, "night": true, "name": "$akatsuki_edge_camp$", "text": "$akatsuki_go_edge_camp_at_night$"},
			{"kind": "stealth", "at": asp2, "enemy": foe if foe != "rogue" else "rogue", "n": 4, "vip": {"name": tn, "hp": 1800.0, "level": 46, "power": 2.6, "flee": true},
				"text": "$akatsuki_lay_low_then_take_target_down$"},
			{"kind": "goto", "at": Missions._inside(vid, 0.0, 0.2), "r": 18.0, "name": "$progress_kage_tower$", "text": "$akatsuki_report_kage$"}]})
	# 3c) GÖLGE TAKİBİ: köyden gizlice çıkan şüpheliyi izle, kiminle buluştuğunu gör (fark edilirsen kaçar)
	var ta = Missions._spot(vid, 150, 260)
	var tb = Missions._near_spot(ta, 180, 240)
	var sus: String = ["Hiyama Kōji", "Sugawa Ren", "Mizuchi Akane", "Tobe Haruo"].pick_random()
	out.append({"title": "$akatsuki_anbu_shadow_tail$", "rank": "A", "village": vid, "giver": "Kage", "hook": "Orgs.anbu_done", "anbu": "takip", "foe": foe,
		"brief": Lang.f("akatsuki_archive_clerk_leaves_village_every", {"sus": sus}),
		"steps": [{"kind": "goto", "at": Missions._near_spot(ta, 30, 45), "r": 14.0, "night": true, "name": "$akatsuki_suspects_way_out$", "text": "$akatsuki_go_road_suspect_takes$"},
			{"kind": "tail", "at": ta, "to": tb, "enemy": "rogue", "suspect": {"name": sus, "hp": 900.0, "level": 30, "power": 2.0, "flee": true},
				"text": "$akatsuki_follow_suspect_from_distance_dont$"},
			{"kind": "kill", "at": tb, "enemy": foe if foe != "rogue" else "rogue", "n": 3, "text": "$akatsuki_break_up_meeting$"},
			{"kind": "goto", "at": Missions._inside(vid, 0.0, 0.2), "r": 18.0, "name": "$progress_kage_tower$", "text": "$akatsuki_report_kage$"}]})
	# 4) Akatsuki izi (av sürüyorsa)
	if is_hunting() and aka_kisi("uye") != "" and not WorldAkatsuki.player_in():
		var asp = Missions._spot(vid, 700, 1300)
		out.append({"title": "$akatsuki_anbu_akatsuki_trail$", "rank": "S", "village": vid, "giver": "Kage", "hook": "Orgs.anbu_done", "anbu": "akatsuki",
			"brief": "$akatsuki_akatsuki_member_tracking_our_villages$",
			"steps": [{"kind": "goto", "at": Missions._near_spot(asp, 120, 160), "r": 14.0, "name": "$akatsuki_last_trace$", "text": "$akatsuki_follow_trail$"},
				{"kind": "kill", "at": asp, "enemy": "rogue", "n": 2, "boss": {"aka": "uye", "flee": true}, "text": "$akatsuki_stop_akatsuki_member_or_drive$"}]})
	# 5) köyden kaçmış gerçek Bingo kaçağı
	for e in Missions._bingo().get("list", []):
		if String(e.get("village", "")) == vid and String(e.get("status", "")) == "":
			var rsp = Missions._spot(vid, 600, 1200)
			out.append({"title": "ANBU: %s" % String(e["name"]), "rank": String(e.get("rank", "A")), "village": vid, "giver": "Kage", "hook": "Orgs.anbu_done", "anbu": "kacak",
				"brief": Lang.f("akatsuki_who_fled_our_village_carries", {"who": Lang.who(e), "alias": String(e.get("alias", ""))}),
				"steps": [{"kind": "goto", "at": Missions._near_spot(rsp, 120, 160), "r": 14.0, "name": "$akatsuki_last_seen$", "text": "$akatsuki_track_rogue$"},
					{"kind": "kill", "at": rsp, "enemy": "rogue", "n": 2, "boss": {"name": String(e["name"]), "hp": 2200.0, "level": int(e.get("level", 35)), "power": 2.5, "look": e.get("look", {}), "flee": true}, "text": "$akatsuki_capture_rogue$"}]})
			break
	return out


## ANBU görevi bitince gerçek sonuç
func anbu_done(m: Dictionary, ok: bool) -> void:
	if not ok:
		return
	var vid = Progress.home()
	var CP = LazyFx.g("ClanPolitics")
	match String(m.get("anbu", "")):
		"gozetim", "sizma":
			LazyFx.g("AnbuGizli").rapor(m)   # ne anlatacağını oyuncu seçer
		"darbe":
			var r2: Dictionary = CP.rec(vid, String(m["clan"]))
			r2["plot"] = 0
			r2["rel"] = mini(int(r2["rel"]), -15)
			LazyFx.g("ClanFolk").kill(vid, String(m["clan"]), 3, "$akatsuki_killed_when_anbu_broke_up$", false)
			Missions._rep(vid, 20)
			Hud.news("$akatsuki_coup_prevented$", Lang.f("akatsuki_clans_plan_collapsed_before_day", {"clan": CP.cn(String(m["clan"]))}), Color(0.85, 0.75, 0.5))
		"casus":
			LazyFx.g("WorldRelations").change(vid, String(m["foe"]), -4)
			(LazyFx.g("KageOrders").D().get("bize", {}) as Dictionary).erase(String(m["foe"]))   # çalınan kopyalar geri alındı
			Missions._rep(vid, 10)
		"akatsuki":
			Missions._rep(vid, 15)
		"suikast":
			Missions._rep(vid, 18 if bool(m.get("flags", {}).get("silent", false)) else 8)
			if String(m.get("foe", "rogue")) != "rogue":
				LazyFx.g("WorldRelations").change(vid, String(m["foe"]), -3)
		"takip":
			Missions._rep(vid, 6 if bool(m.get("flags", {}).get("detected", false)) else 14)
		"kacak":
			Missions._rep(vid, 12)


## Oyuncu ANBU iken Kage özel emir için ulak gönderir (Kage.\_process, seyrek)
var _anbu_call_t := 300.0
func anbu_call(dt: float) -> void:
	LazyFx.g("AnbuGizli").tick(dt)
	if Game.profile.is_empty() or int(p().get("rank", 0)) != 4 or is_rogue() or not Missions.active().is_empty():
		return
	_anbu_call_t -= dt
	if _anbu_call_t > 0.0:
		return
	_anbu_call_t = randf_range(420.0, 720.0)
	var ws: Array = anbu_world_missions()
	if ws.is_empty():
		return
	var m: Dictionary = ws.pick_random()
	var L = LazyFx.g("Lang")
	var msg: String = Lang.tf("akatsuki_sent_special_order_come_anbu", {"home": Kage.kage_name(Progress.home()), "title": L.t(String(m["title"]))})
	var pl = Game.player
	if pl != null and LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) == Progress.home() and (Interiors.inst == null or Interiors.inst.inside == ""):
		LazyFx.g("ClanIssues").messenger(Progress.home(), "", msg, true)
	else:
		Hud.banner(L.t("$kage_messenger_hawk$"), msg, Color(0.8, 0.85, 1.0))


func root_board() -> void:
	var vid = Progress.home()
	var target = Missions._npc("hedef", "$akatsuki_sanada_dissenting_councillor$", "vip")
	var spot = Missions._inside(vid, 0.3, 0.6)
	var m = {"title": "$akatsuki_root_silent_order$", "rank": "S", "village": vid, "giver": "$akatsuki_root$", "brief": "$akatsuki_theres_council_member_village_who$",
		"steps": [{"kind": "talk", "at": spot, "npc": target, "text": "$akatsuki_talk_target_secret$", "say": "$akatsuki_from_root_i_only_want$",
			"choices": [{"label": "$akatsuki_carry_out_order$", "ok": true, "vote": 0, "reply": "$akatsuki_shadows_silent_mission_complete_will$"},
				{"label": "$akatsuki_smuggle_him_out_village_tell$", "ok": true, "vote": 1, "reply": "$akatsuki_thank_ill_never_forget_this$"},
				{"label": "$akatsuki_take_him_kage_expose_root$", "ok": true, "vote": 2, "reply": "$akatsuki_truth_will_come_out_root$"}]},
			{"kind": "goto", "at": Missions._inside(vid, 0.0, 0.2), "r": 16.0, "name": "$akatsuki_root_headquarters$", "text": "$akatsuki_report$"}], "hook": "Orgs.root_done"}
	Hud.dialog("$akatsuki_root$", "$akatsuki_theres_no_mission_paper_just$", [{"label": "$akatsuki_take_mission$", "cb": func(): Missions.accept(m)}])


func root_done(m: Dictionary, ok: bool) -> void:
	if not ok:
		return
	var v = int(m.get("flags", {}).get("votes", 0))
	match v:
		0:
			Progress.add_ryo(3000)
			Missions._rep(Progress.home(), -10)
			Hud.msg("$akatsuki_root_left_reward_conscience_grows$", Color(0.7, 0.7, 0.8))
		1:
			Missions._rep(Progress.home(), 10)
			Hud.msg("$akatsuki_saved_life_root_hasnt_sensed$", Color(0.7, 0.9, 0.8))
		2:
			flags()["root_member"] = false
			Missions._rep(Progress.home(), 40)
			Hud.banner("$akatsuki_root_exposed$", "$akatsuki_kage_disbanded_secret_unit_40$", Color(0.9, 0.8, 0.4))


# ================================================================== kaçak ninja (köyü terk etmek)
func defect_prompt() -> void:
	if is_rogue():
		pardon_prompt()
		return
	Hud.dialog("$akatsuki_village_gate$", "$akatsuki_youre_about_slash_symbol_forehead$", [
		{"label": "$akatsuki_slash_symbol_leave_village$", "cb": defect},
		{"label": "$akatsuki_no_im_loyal_my_village$", "cb": func(): pass}])


## Geri dönüşü olmayan ihanet seçenekleri tek tıkla olmaz (2026-12-30 oyuncu: "are you sure?" sorsun)
func ihanet_sor(yazi: String, evet: String, cb: Callable, geri := Callable()) -> void:
	Hud.dialog("$akatsuki_sure$", yazi, [
		{"label": "$akatsuki_no_changed_mind$", "cb": func():
			if geri.is_valid():
				geri.call()},   # cevabı zorunlu soruya geri döner
		{"label": evet, "cb": cb}])


func defect() -> void:
	# sakin bir andaysan ve alnında bant varsa: çözüp sembolün üstüne kunaiyle çizik atarsın (kovalanırken / dövüşte sahnesiz)
	var lk: Dictionary = p().get("look", {})
	if Ceremony.calm() and lk.get("band") != null and String(lk.get("band_style", "none")) in ["head", "slashed"]:
		flags()["band_cizik"] = true
		Ceremony.start("rogue", {"vid": Progress.home(), "grant": _defect_apply})
	else:
		flags()["band_cizik"] = false   # törensiz ayrılış: çiziği sonra kendin atarsın
		_defect_apply()


## Kaçakken bandının sembolünü kendi elinle çizmek (aynı sahne, vedasız)
func band_ciz() -> void:
	if not Ceremony.calm():
		Hud.msg("$akatsuki_need_somewhere_calm_open$", Color(1, 0.6, 0.5))
		return
	Ceremony.start("rogue", {"vid": String(flags().get("rogue_from", Progress.home())), "vedasiz": true, "grant": func():
		flags()["band_cizik"] = true
		LazyFx.g("Gear").apply_look(p())
		if Game.player:
			Game.player.rebuild_model()})


func _defect_apply() -> void:
	var f = flags()
	f["rogue"] = true
	f["rogue_from"] = Progress.home()
	LazyFx.g("GeninSquad").on_defect()
	LazyFx.g("Friends").on_player_defect()
	state()["bounty"] = 5000 + int(p()["level"]) * 400
	Missions._rep(Progress.home(), -200)
	# 2026-12-14 kullanıcı: "kaçakken köyün itibarı çok yüksek, saldırsan bile kahraman görüyorlar": kaçan hain artık o köyde aranır
	var rp: Dictionary = p().get_or_add("rep", {})
	rp[Progress.home()] = mini(int(rp.get(Progress.home(), 0)), -60)
	LazyFx.g("Gear").apply_look(p())
	if Game.player:
		Game.player.rebuild_model()
	f["infamy"] = 0
	f.erase("hideout")
	player_defected.emit()
	var hp = hideout_pos()
	Hud.banner("$akatsuki_rogue_ninja$", Lang.f("akatsuki_symbol_forehead_protector_now_scratch", {"region_name": Game.region_name(hp)}), Color(0.85, 0.2, 0.2))
	Game.profile["waypoint"] = [hp.x, hp.y, hp.z, "$akatsuki_rogue_hideout$"]
	Game.profile["track"] = "waypoint"
	Sfx.play("roar", null, 0.6, 0.5)
	Game.save_soon()


func pardon_prompt() -> void:
	Hud.dialog("$talk_gate_guard$", Lang.f("akatsuki_halt_youre_rogue_but_theres", {"text": p()["name"]}), [
		{"label": "$akatsuki_accept_mission_for_pardon$", "cb": func(): Missions.accept(_pardon_mission())},
		{"label": "$akatsuki_walk_away$", "cb": func(): pass}])


func _pardon_mission() -> Dictionary:
	var vid = String(flags().get("rogue_from", Progress.home()))
	var camp = Missions._spot(vid, 900, 1600)
	return {"title": "$akatsuki_atonement$", "rank": "S", "village": vid, "giver": "$talk_gate_guard$", "hook": "Orgs.pardon_done",
		"brief": "$akatsuki_only_way_back_village_with$",
		"steps": [{"kind": "kill", "at": camp, "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$akatsuki_shinra_wanted_rogue$", "hp": 3000.0, "level": maxi(30, int(p()["level"])), "power": 2.8, "flee": true}, "text": "$akatsuki_defeat_rank_rogue$"},
			{"kind": "goto", "at": Missions._inside(vid, 0.0, 0.25), "r": 20.0, "name": "$progress_kage_tower$", "text": "$akatsuki_return_village_with_proof$"}]}


func pardon_done(_m: Dictionary, ok: bool) -> void:
	if not ok:
		return
	# af töreni: Kage karşılar, çizik bandı teslim edersin, yenisini alnına bağlarsın
	Ceremony.start("pardon", {"vid": String(flags().get("rogue_from", Progress.home())), "grant": _pardon_apply})


func _pardon_apply() -> void:
	var f = flags()
	f["rogue"] = false
	f.erase("hideout")
	state()["bounty"] = 0
	Game.profile["rep"][String(f.get("rogue_from", Progress.home()))] = 0
	LazyFx.g("Gear").apply_look(p())
	if Game.player:
		Game.player.rebuild_model()
	player_pardoned.emit()
	LazyFx.g("GeninSquad").on_pardon()
	LazyFx.g("Friends").on_player_pardon()
	Hud.banner("$akatsuki_pardoned$", "$akatsuki_welcome_back_village_reputation_starts$", Color(0.6, 1, 0.7))


## Bingo Kitabı sınıfın: kaçak rütbenin harfi (Nukenin C … Yami no Tehaisha/Densetsu S) ile eski köy rütben (Jōnin+ = S,
## Chūnin = A) arasından yükseği — eskiden yalnız köy rütbesine bakıyordu, S kaçak rütbesindeyken A görünüyordu
func _own_bingo_rank() -> String:
	var order = ["C", "B", "A", "S"]
	var rk = int(p().get("rank", 0))
	var village_l = "S" if rk >= 3 else ("A" if rk >= 2 else "B")
	var rogue_l = String(ROGUE_RANKS[rogue_rank()][2])
	return order[maxi(order.find(village_l), order.find(rogue_l))]


## Bingo Kitabı'nda kendi kaydın (kaçaksan)
func own_bingo_entry() -> Dictionary:
	if not is_rogue():
		return {}
	var pr = p()
	var L: Dictionary = (pr.get("look", {}) as Dictionary).duplicate(true)
	var vid = String(flags().get("rogue_from", Progress.home()))
	return {"id": -1, "self": true, "name": pr["name"], "alias": "$akatsuki_rogue$" + String(Game.village(vid).get("name", vid)), "village": vid,
		"village_name": Game.village(vid).get("name", vid), "rank": _own_bingo_rank(),
		"bounty": int(state().get("bounty", 5000)), "crimes": ["$akatsuki_left_their_village$", Lang.f("akatsuki_resisted_hunter_nin", {"hunters_beaten": int(flags().get("hunters_beaten", 0))})],
		"element": (pr["elements"] as Array)[0], "status": "alive", "tracked": false, "level": int(pr["level"]), "look": L,
		"region": Game.region_name(Game.player.global_position) if Game.player else "", "area": [0, 0], "hide": [0, 0], "known": 0.0}


# ------------------------------------------------------------------ kaçak hayatı: sığınak, rütbe, işler, köy yasağı
## Kaçak sığınağı: terk edilen köyden uzak (1.5-3 km), karada sabit bir nokta (dünya yeri yoksa açık arazi)
## Sığınakta doğma/ışınlanma noktası: mağara ağzının önü (kaya tepenin içine değil)
func hideout_spawn() -> Vector3:
	if is_instance_valid(_hideout_node):
		var fz: Vector3 = _hideout_node.global_transform.basis.z.normalized()
		var q = _hideout_node.global_position + fz * 5.0
		q.y = Game.ground_height(q.x, q.z)
		return q
	return hideout_pos() + Vector3(0, 0, 6)


func hideout_pos() -> Vector3:
	var f = flags()
	# kendi örgütün sığınağı örgütün kaydında SABİT (oyuncu bildirimi 2026-12-05: "sığınak yerinde değil ama örgüt çalışıyor"):
	# kaçaklık / af / köy kurma / soya geçiş kaçak sığınağı kaydını siliyordu, örgütün sığınağı rastgele başka yere taşınıyordu
	var po: Dictionary = Game.profile.get("porg", {}) if not Game.profile.is_empty() else {}
	if not po.is_empty():
		if not po.has("hq"):
			po["hq"] = f["hideout"] if f.has("hideout") else null
		if po["hq"] != null:
			f["hideout"] = po["hq"]
	if not f.has("hideout") or (f["hideout"] as Array).size() < 3:   # eski kayıttaki yer eski haritaya göreydi: bir kez yeniden seçilir
		var q := _hideout_yer(String(f.get("rogue_from", Progress.home())))
		f["hideout"] = [q.x, q.y, 2]
		if not po.is_empty():
			po["hq"] = f["hideout"]
	if not po.is_empty() and po.get("hq") == null:
		po["hq"] = f["hideout"]
	var h: Array = f["hideout"]
	var w = Game.from_map(Vector2(h[0], h[1]))
	w.y = Game.ground_height(w.x, w.z)
	return w


## Sığınak yeri: köyden en az 900 m uzakta, önündeki avlu düz, arkası toprağa gömülebilir, planlı yapıdan / sudan uzak nokta (harita verisinden)
func _hideout_yer(vid: String) -> Vector2:
	var PR = load("res://scripts/world/parsel.gd")
	var v = Game.village(vid)
	var c := Vector2(float(v.get("x", 0)), float(v.get("y", 0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("siginak" + vid)
	var iyi := INF
	var yer := c + Vector2(0, -float(v.get("r", 500)) - 1500.0)
	for k in 420:
		var m := c + Vector2.from_angle(rng.randf() * TAU) * (float(v.get("r", 500)) + rng.randf_range(900.0, 2200.0))
		var g := Vector3(m.x, 0, -m.y - 10.0)   # ağız (_ensure_hideout'taki kayma)
		var fz := Vector3(c.x - g.x, 0, -c.y - g.z).normalized()
		var fx := Vector3(fz.z, 0, -fz.x)
		var h0: float = Game.terrain_height(g.x, g.z)
		if h0 < 3.0 or not Missions._poi_outside(m) or PR.dolu(g.x, g.z, 34.0) or Game.road_edge_dist(g.x - fz.x * 9.0, g.z - fz.z * 9.0) < 34.0:
			continue
		var puan := 0.0
		for a in 5:
			for b in 5:
				var q := g + fz * (1.0 + a * 4.0) + fx * (-8.0 + b * 4.0)   # avlu
				puan = maxf(puan, absf(Game.terrain_height(q.x, q.z) - h0))
				var t := g - fz * (2.0 + a * 5.0) + fx * (-20.0 + b * 10.0)   # kayanın oturduğu yer: dibi 4.5 m gömülü
				puan = maxf(puan, maxf(h0 - Game.terrain_height(t.x, t.z) - 2.5, Game.terrain_height(t.x, t.z) - h0 - 7.0))
				if Game.water_level(q.x, q.z, h0) > h0 - 0.6 or Game.water_level(t.x, t.z, h0) > h0 - 0.6:
					puan = INF
			if puan >= iyi:
				break
		if puan < iyi:
			iyi = puan
			yer = m
			if iyi < 0.5:
				break
	return yer


func infamy() -> int:
	return int(flags().get("infamy", 0))


func add_infamy(n: int) -> void:
	var before = rogue_rank()
	flags()["infamy"] = infamy() + n
	state()["bounty"] = int(state().get("bounty", 5000)) + n * 10
	var after = rogue_rank()
	if after > before:
		Hud.banner(Lang.f("akatsuki_rogue_rank", {"after": String(ROGUE_RANKS[after][1]).to_upper()}), Lang.f("akatsuki_name_spreading_underworld_broker_now", {"after": ROGUE_RANKS[after][2]}), Color(0.85, 0.25, 0.25))


func rogue_rank() -> int:
	var r = 0
	for i in ROGUE_RANKS.size():
		if infamy() >= int(ROGUE_RANKS[i][0]):
			r = i
	return r


## Oyuncunun görünen rütbesi: kaçakta köy rütbesi yok (Discord 2026-12-18: karakter penceresinde jōnin yazıyordu)
func rank_title() -> String:
	if is_rogue():
		return rogue_rank_name()
	return String(Data.RANKS[clampi(int(Game.profile.get("rank", 0)), 0, Data.RANKS.size() - 1)])


func rogue_rank_name() -> String:
	return String(ROGUE_RANKS[rogue_rank()][1])


func _pardon_active() -> bool:
	return String(Missions.active().get("hook", "")) == "Orgs.pardon_done"


## Sığınağın Blender parçası: "yakin" yakin metreye kadar, "uzak" (varsa) uzak metreye kadar görünür; çarpışma modelin kendisinden
static func hideout_model(kok: Node3D, ad: String, yer: Vector3, a: float, yakin: float, uzak: float) -> void:
	var n: Node3D = (load("res://assets/world_bl/siginak/%s.glb" % ad) as PackedScene).instantiate()
	n.transform = Transform3D(Basis(Vector3.UP, a), yer)
	for q in n.find_children("*", "MeshInstance3D", true, false):
		var m := q as MeshInstance3D
		if String(m.name) == "uzak":
			m.visibility_range_begin = yakin
			m.visibility_range_end = uzak
		else:
			m.visibility_range_end = yakin
	kok.add_child(n)


## Sığınak: kamp + yeraltı simsarı (iş panosu). Kaçakken sahnede durur
func _ensure_hideout() -> void:
	# kendi örgütün varsa sığınak kaçak olmasan da durur (2026-11-30 kullanıcı: "örgüt kurunca sığınak nerede?": yalnız kaçakken
	# vardı; köylü olarak kurulan örgütün üyeleri hiçbir yerde görünmüyordu)
	if not is_rogue() and not LazyFx.g("PlayerOrg").exists():
		if is_instance_valid(_hideout_node):
			_hideout_node.queue_free()
			_hideout_node = null
			Interact.items = Interact.items.filter(func(it): return it.get("kind", "") != "rogue_broker")
		return
	if is_instance_valid(_hideout_node) or Game.world == null:
		# kapı listeden düşmüşse geri koy: yakında karelere yayılarak kurulan bir yer / bölge o sırada eklenen bu kapıyı kendi
		# etkileşimi sanıyor, uzaklaşınca siliyordu; mağara duruyor ama girilemiyordu (Discord 2026-12-18)
		if is_instance_valid(_hideout_node) and _hideout_node.is_inside_tree() and _hideout_node.has_meta("lair_door"):
			var hd: Dictionary = _hideout_node.get_meta("lair_door")
			if not Interact.items.any(func(it): return is_same(it, hd)):
				Interact.add(hd)
		return
	var at = hideout_pos()
	# kaçak sığınağı MAĞARA (eskiden içinden geçilen çadırlı kamptı): kaya tepenin ağzı; simsar ve kara pazar içeride
	# (Interiors "rogue_hideout"); dışarıda ateş başında takılan kaçaklar ve antrenman kuklaları
	var my: Vector3 = at + Vector3(0, 0, -10)
	my.y = Game.ground_height(my.x, my.z)   # ağız kendi yerinin yüksekliğinde (yamaçta kapı metrelerce havada / toprakta kalıyordu)
	_hideout_node = Missions._lair_mouth(my, false, "rogue_hideout", "$akatsuki_f_enter_hideout_broker_black$")
	Interact.items = Interact.items.filter(func(it): return not String(it.get("kind", "")) in ROGUE_KINDS)
	# ağız köye bakar (Missions._lair_mouth döndürür): ateş/kuklalar ağzın önüne, kayanın içine değil
	var fz: Vector3 = _hideout_node.global_transform.basis.z.normalized()
	var fx: Vector3 = _hideout_node.global_transform.basis.x.normalized()
	var mouth: Vector3 = _hideout_node.global_position
	var PR = load("res://scripts/world/parsel.gd")
	PR.bosalt(mouth.x - fz.x * 9.0, mouth.z - fz.z * 9.0, 24.0)
	PR.bosalt(mouth.x + fz.x * 8.0, mouth.z + fz.z * 8.0, 11.0)
	var fire_at = mouth + fz * 8.0
	fire_at.y = Game.ground_height(fire_at.x, fire_at.z)
	# avlu: kütüklü ateş, iki siperlik çadır, çalıntı mallar, kurutma sehpası, çizik alınlık direği (plan/blender/siginak); her parça
	# kendi yerinin zeminine oturur
	for a in [["sg_ates", 0.0, 8.0, 0.0], ["sg_cadir_a", -5.8, 10.5, -0.9], ["sg_cadir_b", -6.6, 5.4, -1.4], ["sg_ganimet", 5.4, 1.9, 0.3], ["sg_kurutma", 6.6, 12.8, 0.8], ["sg_levha", 2.6, 17.4, 0.15]]:
		var ap := mouth + fx * float(a[1]) + fz * float(a[2])
		ap.y = Game.ground_height(ap.x, ap.z)
		hideout_model(_hideout_node, String(a[0]), _hideout_node.global_transform.affine_inverse() * ap, float(a[3]), 160.0, 0.0)
	LazyFx.g("CampKit").fire_fx(_hideout_node, fire_at)
	# antrenman kuklaları (kaçak da çalışır)
	for k in 3:
		var dp = mouth + fz * (6.6 + k * 0.9) + fx * (8.6 + k * 3.0)
		dp.y = Game.ground_height(dp.x, dp.z)
		var d = LazyFx.g("TrainingDummy").new()
		_hideout_node.add_child(d)
		d.global_position = dp
		if k == 0:
			Spawner.maruta_near(_hideout_node, mouth + fx * 12.4 + fz * 12.6)
	_org_guards(mouth, fz, fx)
	LazyFx.g("OrgHayat").avlu_kur(_hideout_node, mouth, fz, fx)   # sancak + kurulan yapılar
	# eski kayıt: sığınakta tanıştığın (yeri kaydedilmemiş) kaçaklar ateş başına yerleşir
	for fid0 in LazyFx.g("Friends").all():
		var f0: Dictionary = LazyFx.g("Friends").all()[fid0]
		if LazyFx.g("Friends").is_rogue(f0) and String(f0.get("status", "")) == "" and not f0.has("site") and Lang.src(String(f0.get("title", ""))).begins_with("Kaçak ninja"):
			for k in 4:
				if LazyFx.g("Friends").at_site("hideout_%d" % k) == "":
					f0["site"] = "hideout_%d" % k
					break
	# ateş başında YALNIZ yolda tanıştığın kaçaklar (eskiden 4 yabancı hep oradaydı: kalabalık, yanlış vuruşta hepsi saldırıyordu)
	for i in 4:
		var fid = LazyFx.g("Friends").at_site("hideout_%d" % i)
		if fid == "" or LazyFx.g("Friends").all()[fid].get("party", false):   # takımındaysa zaten yanında: ateş başında kopyası durmasın (2026-12-30)
			continue
		var fr: Dictionary = LazyFx.g("Friends").all()[fid]
		var vg = Villager.new()
		vg.role = "spar"
		vg.set_meta("rogue_npc", true)
		vg.set_meta("site_key", "hideout_%d" % i)
		vg.set_meta("friend_id", fid)
		vg.display_override = String(fr["name"])
		vg.wander_r = 2.0
		vg.look_extra = LazyFx.g("Friends").look_of(fr)
		vg.lines_override = ["$akatsuki_nobody_asks_about_past_here$", "$akatsuki_my_village_sold_me_out$", "$akatsuki_if_theres_job_let_me$", "$akatsuki_watch_out_for_hunter_nin$"]
		_hideout_node.add_child(vg)
		var a2 = TAU * i / 4.0 + 0.4
		var q2 = fire_at + Vector3(cos(a2), 0, sin(a2)) * 2.6
		q2.y = Game.ground_height(q2.x, q2.z)
		vg.global_position = q2
		vg.home = q2


## Kendi örgütünün sığınağında kapı nöbeti (2026-12-07 Discord: "Kekkei no Mori'nin de Akatsuki gibi dışarıda 2 nöbetçisi olsun"):
## örgütün gerçek üyelerinden (WorldPeople) en çok ikisi mağara ağzının iki yanında ayakta durur. Lider sensin: dosttur, saldırmaz;
## sen saldırırsan karşılık verir. Ölen / ayrılan üye nöbetten düşer (members yalnız yaşayanları verir).
func _org_guards(mouth: Vector3, fz: Vector3, fx: Vector3) -> void:
	var PO = LazyFx.g("PlayerOrg")
	if not PO.exists():
		return
	var OH = LazyFx.g("OrgHayat")
	var ms: Array = LazyFx.g("OrgSefer").bosta()   # yaralı / seferdeki / ajan nöbette olmaz
	ms.sort_custom(func(a, b): return int(a["level"]) + (1000 if OH.gorev(a) == "nobetci" else 0) > int(b["level"]) + (1000 if OH.gorev(b) == "nobetci" else 0))   # nöbetçi görevi verilenler, sonra en güçlüler
	var n := 0
	for p in ms:
		if n >= 2:
			break
		if LazyFx.g("Friends").takimda(p):   # yanında gezen üye kapıda da durmasın
			continue
		var a: Dictionary = WorldPeople.arch_of(p)
		a.erase("world_person")   # nöbet yeri burası (dünyadaki konumuna taşınmasın)
		a["respawn"] = false
		var e := Enemy.new()
		e.setup(a)
		_hideout_node.add_child(e)
		var q: Vector3 = mouth + fz * 3.0 + fx * (3.6 if n == 0 else -3.6)
		q.y = Game.ground_height(q.x, q.z)
		e.global_position = q
		e.home = q
		e.wander_to = q
		# 2026-12-08 Discord: "nöbetçiler dışarıda duruyor ama düşmana girmiyor, kaçırılmamı izlediler" — tarafsızdı (kimseyi
		# hedef almaz). Liderin (senin) tarafında: sığınağa / sana saldıran düşmanı görünce kapıdan çıkıp dövüşür, sonra nöbet yerine döner.
		e.team = "player"
		e.set_meta("porg_guard", String(p["id"]))
		e.set_meta("post", true)   # gezinmez: nöbet yerinde durur
		e.rotation.y = atan2(fz.x, fz.z)   # dışarıya, yaklaşanlara bakar
		n += 1


const ROGUE_KINDS := ["rogue_broker", "rogue_tailor", "rogue_weapons", "rogue_scrolls", "rogue_summoner", "rogue_surgeon"]
## [tür, etiket, tabela, yan eşya]
const ROGUE_STALLS := [["rogue_tailor", "$akatsuki_f_black_market_tailor_outfits$", "裏呉服", "crate"],
	["rogue_weapons", "$akatsuki_f_black_market_weaponsmith_tools$", "裏武器", "barrel"],
	["rogue_scrolls", "$akatsuki_f_black_market_scrolls_scrolls$", "裏巻物", "sack"],
	["rogue_summoner", "$akatsuki_f_rogue_contract_master_kuchiyose$", "口寄せ", "crate"],
	["rogue_surgeon", "$akatsuki_f_black_surgeon_eye_transplants$", "闇医者", "barrel"]]


## Sığınak tezgâhları (Progress.interact -> rogue_*)
func rogue_shop(kind: String) -> void:
	var tag = "kacak|%s" % String(flags().get("rogue_from", "konoha"))
	match kind:
		"rogue_tailor":
			Hud.dialog("$akatsuki_black_market_tailor$", "$akatsuki_clothes_haircut_nobody_will_recognise_wanted$", [
				{"label": "$akatsuki_look_clothes$", "cb": func(): Hud.gear_shop("$akatsuki_black_market_tailor$", LazyFx.g("Gear").shop_stock("c", tag))},
				{"label": "$akatsuki_give_mirror_scissors_want_change_looks$", "cb": func(): LazyFx.g("Berber").I().ac({"kendin": true})}])
		"rogue_weapons":
			Hud.dialog("$akatsuki_black_market_weaponsmith$", "$akatsuki_its_not_cheap_but_nobody$", [
				{"label": "$akatsuki_ninja_tools$", "cb": func(): Hud.shop("$akatsuki_black_market_weaponsmith$", ["kunai", "shuriken", "mushu_dokugiri", "kosho_mimikazari", "hiko_tsubasa", "yuki_ita", "toge_dama", "kemuri_fuda", "chusha_bari", "senbon", "tag", "makibishi", "smoke", "kemuri_senkodan", "okarina", "agiz_kozu", "aobiko", "inochi_kare", "genjutsu_kosui", "genjutsu_yaku", "hikaridama", "togarashi_dama", "doku", "gedokuyaku", "kibaku_dama", "hyodama", "raizutsu", "suzu", "boenkyo", "bakusaidama", "kibaku_fuda", "kosen", "sode_kunai", "nuno_maki", "fuin_fuda", "kekkai_fuda", "salve"])},
				{"label": "$akatsuki_weapons$", "cb": func(): Hud.gear_shop("$akatsuki_black_market_weaponsmith$", LazyFx.g("Gear").shop_stock("w", tag))}])
		"rogue_scrolls":
			var r = rogue_rank()
			var sc = Progress.scroll_shop_items(10 + r * 3, 2 + r * 3)
			# Discord 2026-12-14: kaçak fūinjutsu'yu (canavar mühürleri dahil) hiçbir yerden öğrenemiyordu — köy eğitmenine giremez.
			# Kara Parşömenci köy eğitmeninin mühür dalını öğretir; rütbe şartı kaçak şöhretinden (Gear.eff_rank)
			var fo: Array = Progress.trainer_options(["fuin"])
			var so: Array = []
			if not sc.is_empty():
				so.append({"label": "$akatsuki_elemental_scrolls$", "cb": func(): Hud.shop("$akatsuki_black_market_scroll_seller$", sc)})
			if not fo.is_empty():
				so.append({"label": "$akatsuki_sealing_techniques_fuinjutsu$", "cb": func(): Hud.dialog("$akatsuki_black_market_scroll_seller$", "$akatsuki_sealing_arts_dont_belong_villages$", fo)})
			if so.is_empty():
				Hud.dialog("$akatsuki_black_market_scroll_seller$", "$akatsuki_theres_no_new_scroll_or$", [])
			else:
				Hud.dialog("$akatsuki_black_market_scroll_seller$", "$akatsuki_what_looking_for$", so)
		"rogue_summoner":
			LazyFx.g("Contracts").keeper_interact({"village": "*rogue"})
		"rogue_surgeon":
			# kaçakların hastanesi: soru sormadan iyileştirir, çalıntı gözleri takar (pahalı)
			if Game.player:
				Game.player.hp = Game.player.max_hp
			var opts = EyeSurgery.options("black")   # Orochimaru/Kabuto benzeri gizli ameliyat
			var stxt = "$akatsuki_ive_dressed_wounds_if_youve$" if not opts.is_empty() else "$akatsuki_ive_dressed_wounds_have_no$"
			# takımında getirdiğin dosta da takar: tek göz ya da iki göz (EyeSurgery.friend_*)
			var fo = EyeSurgery.friend_options("black")
			opts.append_array(fo)
			if fo.is_empty() and not opts.is_empty():
				stxt += "$akatsuki_if_want_me_transplant_into$"
			Hud.dialog("$eyes_black_surgeon$", stxt, opts)


func broker_dialog() -> void:
	var r = rogue_rank()
	var nxt = (Lang.f("akatsuki_next_rank_notoriety", {"rogue_ranks": int(ROGUE_RANKS[r + 1][0])})) if r + 1 < ROGUE_RANKS.size() else ""
	var opts = []
	if Missions.active().is_empty():
		opts.append({"label": "$akatsuki_look_at_job_board$", "tip": "$akatsuki_underworlds_jobs_hang_board_wall$", "cb": func():
			Hud.close_dialog()
			Hud.show_mission_board(LazyFx.g("RogueJobs").BOARD)})
	else:
		opts.append({"label": "$akatsuki_finish_current_job_first$", "cb": func(): pass})
	# parşömenler mağaradaki Kara Parşömenci tezgâhında (simsarda ikinci bir parşömen seçeneği yok)
	if r >= 2:
		opts.append({"label": "$akatsuki_forbidden_techniques_kinjutsu$", "tip": "$akatsuki_blacklisted_above_sells_locations_hidden$", "cb": _kinjutsu_dialog})
	else:
		opts.append({"label": "$akatsuki_forbidden_techniques_unlock_at_blacklisted$", "cb": func(): pass})
	# Akatsuki: «Aranan Gölge» ve üstü kaçaklara davet
	if WorldAkatsuki.can_invite():
		opts.append({"label": "$akatsuki_theres_message_from_red_clouds$", "tip": "$akatsuki_akatsuki_want_see_will_be$", "cb": WorldAkatsuki.invite_dialog})
	elif WorldAkatsuki.exists() and not WorldAkatsuki.player_in() and String((WorldAkatsuki.D()["me"] as Dictionary).get("test", "")) != "":
		# çağrıyı zaten kabul etti: harita işareti başka bir işle silindiyse simsar yolu yeniden tarif eder (davet kaybolmuş sanılıyordu)
		opts.append({"label": "$akatsuki_tell_me_again_where_red$", "tip": "$akatsuki_akatsuki_invitation_still_stands_cave$", "cb": func():
			WorldAkatsuki._mark()
			Hud.msg("$akatsuki_akatsuki_cave_was_marked_map$", Color(0.9, 0.4, 0.4))})
	elif not WorldAkatsuki.player_in() and WorldAkatsuki.why_not() != "":
		opts.append({"label": Lang.tf("akatsuki_akatsuki_invitation", {"why_not": WorldAkatsuki.why_not()}), "cb": func(): pass})
	opts.append({"label": "$akatsuki_rest_by_fire_health_chakra$", "cb": func():
		if Game.player:
			Game.player.hp = Game.player.max_hp
			Game.player.chakra = Game.player.max_chakra
		Game.save_soon()
		Hud.msg("$akatsuki_rested_game_saved$", Color(0.8, 0.9, 1))})
	Hud.dialog("$akatsuki_underworld_broker$", Lang.f("akatsuki_hooded_man_stirs_fire_theres", {"text": p()["name"], "rogue_rank_name": rogue_rank_name(), "infamy": infamy(), "nxt": nxt, "bounty": int(state().get("bounty", 0))}), opts)


## Kaçak işleri: suikast, kervan soygunu, haraç, kaçakçılık (ödül + şöhret)
func _rogue_job(rk: String, only := "") -> Dictionary:
	var vid = String(flags().get("rogue_from", Progress.home()))
	var h: Array = flags().get("hideout", [0, 0])
	var back = {"kind": "goto", "at": h, "r": 14.0, "name": "$akatsuki_rogue_hideout$", "text": "$akatsuki_return_hideout_tell_broker$"}
	var lv = maxi(int(p()["level"]), 10)
	var pw = float({"C": 1.4, "B": 1.9, "A": 2.4, "S": 3.0}[rk])
	var cnt = int({"C": 2, "B": 3, "A": 4, "S": 5}[rk])
	var far = Missions._near_spot(h, 500.0, 1100.0)
	var base = {"rank": rk, "village": "kacak", "giver": "$akatsuki_underworld_broker$", "hook": "Orgs.rogue_job_done"}
	var kind = only if only != "" else ["suikast", "soygun", "harac", "kacakcilik"].pick_random()
	match kind:
		"suikast":
			var t = ["$akatsuki_takenori_corrupt_governor$", "$akatsuki_gonbei_slave_trader$", "$akatsuki_isao_bribed_commander$", "$akatsuki_kanemaru_loan_shark$"].pick_random()
			return base.merged({"title": Lang.f("akatsuki_assassination", {"text": t}), "brief": Lang.f("akatsuki_staying_outside_city_with_their", {"text": t}),
				"steps": [{"kind": "kill", "at": far, "enemy": "samurai", "n": cnt, "camp": true, "night": true,
					"boss": {"name": t, "hp": 500.0 + lv * 25.0, "level": lv, "power": pw}, "text": "$akatsuki_neutralize_bodyguards_target$"}, back]})
		"soygun":
			return base.merged({"title": "$akatsuki_caravan_heist$", "brief": "$akatsuki_daimyos_tax_caravan_passing_nearby$",
				"steps": [{"kind": "kill", "at": far, "enemy": "samurai", "n": cnt + 1, "camp": true, "text": "$akatsuki_defeat_caravan_guards$"},
					{"kind": "points", "at": far, "n": 3, "spread": 10, "label": "$akatsuki_f_open_chest$", "fx": "tag", "text": "$akatsuki_empty_tax_chests_3$"}, back]})
		"harac":
			var gang = ["$akatsuki_red_scorpion$", "$akatsuki_black_fox$", "$akatsuki_iron_tooth$"].pick_random()
			return base.merged({"title": Lang.f("akatsuki_protection_money_gang", {"gang": gang}), "brief": Lang.f("akatsuki_gang_isnt_paying_brokers_cut", {"gang": gang}),
				"steps": [{"kind": "kill", "at": far, "enemy": "bandit", "n": cnt + 1, "camp": true,
					"boss": {"name": Lang.f("akatsuki_leader", {"gang": gang}), "hp": 400.0 + lv * 20.0, "level": lv, "power": pw * 0.9}, "text": "$akatsuki_defeat_gang_its_leader$"}, back]})
		_:
			var drop = Missions._near_spot(h, 900.0, 1600.0)
			return base.merged({"title": "$akatsuki_smuggling$", "brief": "$akatsuki_deliver_sealed_chest_buyer_at$",
				"steps": [{"kind": "goto", "at": drop, "r": 14.0, "name": "$akatsuki_meeting_point$", "text": "$akatsuki_take_chest_meeting_point$"},
					{"kind": "kill", "at": drop, "enemy": vid if vid in ["kumo", "kiri", "iwa", "suna"] else "rogue", "n": cnt, "text": "$akatsuki_youve_been_ambushed_fend_off$"}, back]})


## Yasak teknikler: yalnız "kinjutsu" öğrenme türü (karakter imzaları/yollar hariç), seviye ve rütbeye göre
## Simsarın satmadığı yasaklar: soy/göz/kişiye özgü (Gedō Rinne Tensei = Rinnegan, Chi no Juin ve Fushi Tensei = Orochimaru,
## Shihōhappō = sennin modlu Rasenshuriken)
const BROKER_NO := ["gedo_rinne_tensei_no_jutsu", "chi_no_juin", "fushi_tensei", "shihohappo_shuriken"]


func _kinjutsu_dialog() -> void:
	# yasak teknik parayla ÖĞRETİLMEZ: simsar yalnız mühürlü parşömenin nerede saklandığını satar. Parşömen eski bir harabede,
	# onu bekleyen güçlü bekçilerle durur — oraya gidip bekçileri yenmeden ve parşömeni açmadan teknik öğrenilmez.
	var pr = p()
	var r = rogue_rank()
	var opts = []
	var active = String(flags().get("kinjutsu_lead", ""))
	if active != "":
		Hud.dialog("$akatsuki_underworld_broker$", Lang.f("akatsuki_i_already_sold_lead_dig", {"who": String(Data.jutsu.get(active, {}).get("name", active))}), [])
		return
	for jid in Data.jutsu:
		var j = Data.jutsu[jid]
		if not j is Dictionary or String(j.get("learn", "")) != "kinjutsu" or jid in pr["learned"] or Progress.element_block(jid) != "":
			continue
		if jid in BROKER_NO:
			continue   # kanonda parşömenden öğrenilemez (Rinnegan, Orochimaru'nun mührü/ritüeli, Naruto'nun Rasenshuriken'i)
		var lv = int(j.get("level", 10))
		if lv > int(pr["level"]) + r * 2:
			continue
		var price = 600 + lv * 60
		opts.append({"label": Lang.f("akatsuki_lead_power_ryo", {"who": j.get("name", jid), "level": lv, "cost": price}), "tip": "$akatsuki_location_ruin_where_scroll_hidden$", "cb": func():
			if int(pr["ryo"]) < price:
				Hud.msg("$akatsuki_not_enough_ryo$", Color(1, 0.6, 0.5))
				return
			pr["ryo"] = int(pr["ryo"]) - price
			flags()["kinjutsu_lead"] = jid
			Missions.accept(_kinjutsu_quest(jid))})
	if opts.is_empty():
		Hud.dialog("$akatsuki_underworld_broker$", "$akatsuki_no_forbidden_scroll_leads_fit$", [])
		return
	Hud.dialog("$akatsuki_underworld_broker_leads_forbidden_scrolls$", "$akatsuki_broker_leans_over_map_villages$", opts)


## Yasak parşömen görevi: uzak bir harabe, parşömen bekçileri (güçlü kaçaklar + lider), mühürlü parşömeni aç
func _kinjutsu_quest(jid: String) -> Dictionary:
	var j: Dictionary = Data.jutsu.get(jid, {})
	var h: Array = flags().get("hideout", [0, 0])
	var at = Missions._near_spot(h, 1400.0, 2600.0)
	var lv = maxi(int(p()["level"]), int(j.get("level", 10)) + 4)
	var nm = String(j.get("name", jid))
	return {"title": Lang.f("akatsuki_forbidden_scroll", {"who": nm}), "rank": "S" if int(j.get("level", 10)) >= 25 else "A", "village": "kacak", "giver": "$akatsuki_underworld_broker$",
		"hook": "Orgs.kinjutsu_found", "jid": jid,
		"brief": Lang.f("akatsuki_sealed_scroll_technique_hidden_old", {"who": nm}),
		"steps": [{"kind": "kill", "at": at, "enemy": "rogue", "n": 4, "camp": true, "night": true,
				"boss": {"name": "$akatsuki_scroll_guardian$", "hp": 600.0 + lv * 28.0, "level": lv, "power": 2.6}, "text": "$akatsuki_defeat_scrolls_guardians$"},
			{"kind": "points", "at": at, "n": 1, "spread": 4, "label": "$akatsuki_f_open_sealed_scroll$", "fx": "tag", "text": "$akatsuki_find_open_sealed_scroll$"}]}


func kinjutsu_found(m: Dictionary, ok: bool) -> void:
	var jid = String(m.get("jid", flags().get("kinjutsu_lead", "")))
	flags().erase("kinjutsu_lead")
	if not ok or jid == "" or not Data.jutsu.has(jid):
		return
	LazyFx.g("JutsuCalisma").ogret(jid)
	add_infamy(60)
	Hud.banner("$akatsuki_forbidden_technique$", Lang.f("akatsuki_opened_sealed_scroll", {"who": String(Data.jutsu[jid].get("name", jid))}), Color(0.75, 0.2, 0.3))
	LazyFx.g("Journal").add(Lang.f("akatsuki_i_learned_technique_from_forbidden", {"who": String(Data.jutsu[jid].get("name", jid))}), "milestone")


func rogue_job_done(m: Dictionary, ok: bool) -> void:
	if not ok:
		return
	add_infamy(int({"C": 80, "B": 180, "A": 350, "S": 600}.get(String(m.get("rank", "C")), 80)))
	Hud.msg(Lang.f("akatsuki_name_growing_underworld_notoriety", {"infamy": infamy(), "rogue_rank_name": rogue_rank_name()}), Color(0.9, 0.5, 0.45))


## Kaçak büyük gizli köye girerse köy düşman olur: muhafızlar dalga dalga saldırır (Chūnin → Jōnin → ANBU → en son Kage).
## Köyden çıkıp uzak durunca alarm söner. Kefaret görevinin son adımında (köye kanıtla dönüş) alarm çalmaz.
const RAID_KAGE_AFTER := 600.0   # Kage baskının en erken 10. dakikasında gelir (2026-12-10 kullanıcı: "kage geliyor 3 dkda")
const YIKIM_DALGA := [0.0, 0.05, 0.12, 0.25]   # köyün bu kadarı yıkılınca o dalga öncekini beklemeden gelir (klanlar %12, ANBU %25)
const YIKIM_KAGE := 0.45                           # köyün yarısı gitmeden Kage sahada (2026-12-30 oyuncu: ANBU %70'te geliyordu)
const RAID_WAVES := [
	{"title": "$akatsuki_village_guards$", "kind": "chunin", "n": 3, "lv": 0, "hp": 1.1},
	{"title": "$akatsuki_jonin_team$", "kind": "chunin", "n": 3, "lv": 6, "hp": 1.2},
	{"title": "$akatsuki_clans_rose_up$", "kind": "clan", "n": 5, "lv": 0, "hp": 1.0},
	{"title": "$akatsuki_anbu_squad$", "kind": "anbu", "n": 4, "lv": 9, "hp": 1.35},
]


## Kan alarmı (kullanıcı 2026-11-28: "köye saldırıyorum, jōnin yanımdan geçip gidiyor, çocuklar selam veriyor"): kaçak
## olmasan da bir köyde birine saldırınca / öldürünce o köy alarma geçer — kaçak alarmıyla aynı düzen (yakındaki köy ninjaları
## katılır, muhafız / jōnin / ANBU dalgaları, en sonunda Kage), siviller kaçar ve konuşmaz. Son saldırıdan 75 sn sonra söner.
var _blood := {}   # {"vid", "until"}
func blood_on(vid := "") -> bool:
	if not _blood.is_empty() and LazyFx.g("VillageFall").siege(String(_blood["vid"])) and Game.player != null 			and LazyFx.g("VillageFall").vid_at(Game.player.global_position, 1.05) == String(_blood["vid"]):
		_blood["until"] = Game.now() + 75.0   # kuşatma altındaki köyde alarm sen içerideyken sönmez
	return not _blood.is_empty() and Game.now() < float(_blood["until"]) and (vid == "" or vid == String(_blood["vid"]))


var _blood_rep_t := -99.0
func blood_alarm(vid: String) -> void:
	if vid == "" or Game.player == null or LazyFx.g("VillageFall").down(vid) or Combat.krizde(Game.player):
		return
	# köyde kan dökmek itibarı yıkar (2026-12-14 kullanıcı: köye saldırınca da kahraman görülüyordu): ilk saldırıda kahraman /
	# saygın unvanı düşer, saldırı sürdükçe (2 sn'de bir) itibar erir
	if Game.now() - _blood_rep_t > 2.0:
		_blood_rep_t = Game.now()
		var rp: Dictionary = p().get_or_add("rep", {})
		var r0 = int(rp.get(vid, 0))
		rp[vid] = maxi(mini(r0 - 25, 40), mini(r0, -300))   # en dibe -300'e kadar
	_blood = {"vid": vid, "until": Game.now() + 75.0}
	if _raid.is_empty():
		_raid = {"vid": vid, "wave": 0, "t": 4.0, "out_t": 0.0, "nodes": [], "kage": false}
		Hud.banner("$akatsuki_village_alert$", Lang.f("akatsuki_blood_was_spilled_villages_ninja", {"who": Game.village(vid).get("name", vid)}), Color(0.95, 0.25, 0.2))
		Sfx.play("roar", null, 0.7, 0.5)


## Kan davası (2026-12-03 Discord önerisi): savaş yokken bir köyün Kage'sini öldürdün -> o köy FEUD_YEARS yıl seni unutmaz:
## köye her girişinde alarm kendiliğinden çalar, ninjalar dalga dalga gelir, sağlıklı yetişkin sivillerin bir kısmı da kaçmak yerine
## eline geçenle saldırır (Villager._feud_fight). Kayıt: Game.profile["kage_feud"] = {vid: bitiş (Aging.clock)}
const FEUD_YEARS := 2.0
func feud_start(vid: String) -> void:
	if vid == "" or Game.profile.is_empty():
		return
	if not Game.profile.has("kage_feud") or not Game.profile["kage_feud"] is Dictionary:
		Game.profile["kage_feud"] = {}
	Game.profile["kage_feud"][vid] = Aging.clock() + 450.0 * FEUD_YEARS
	Hud.msg(Lang.f("akatsuki_people_will_never_forget_their", {"who": Game.village(vid).get("name", vid)}), Color(0.95, 0.35, 0.3), 9.0)


func feud_on(vid: String) -> bool:
	if vid == "" or Game.profile.is_empty() or LazyFx.g("VillageFall").down(vid) or LazyFx.g("VillageFall").kurucu(vid):
		return false   # köyü yeniden kuran kişiye eski kan davası güdülmez (2026-12-26: yeniden kurunca dava uyanıp alarm çalıyordu)
	var f = Game.profile.get("kage_feud", {})
	return f is Dictionary and Aging.clock() < float(f.get(vid, -1.0))


var _feud_t := 0.0
func _feud_watch(dt: float) -> void:
	_feud_t -= dt
	if _feud_t > 0.0 or Game.player == null or not Game.profile.has("kage_feud"):
		return
	_feud_t = 0.5
	var vid: String = LazyFx.g("VillageFall").vid_at(Game.player.global_position, 1.0)
	if feud_on(vid):
		if blood_on(vid):
			_blood["until"] = Game.now() + 75.0   # içerideyken sönmez
		elif not Buffs.has("henge"):
			blood_alarm(vid)


## Kage'si oyuncunun kuklası olan köy kaçak oyuncuyu avlamaz; o köyde kan döktüyse alarm yine işler
## (Discord 2026-12-18: "kuklam Kage oldu, kapılar açık yazdı, girince yine saldırdılar, alarm çaldı")
func welcome(vid: String) -> bool:
	return vid != "" and LazyFx.g("PlayerOrg").is_puppet(vid) and not blood_on(vid)


func village_pardon(vid: String) -> void:
	if String(_blood.get("vid", "")) == vid:
		_blood = {}
	if String(_raid.get("vid", "")) == vid:
		_end_raid()


func _village_ban(dt: float) -> void:
	_feud_watch(dt)
	if not _raid.is_empty() and LazyFx.g("VillageFall").down(String(_raid.get("vid", ""))):
		_blood = {}
		_end_raid()   # köy düştü: kalan dalgalar dağılır
	if (not is_rogue() and not blood_on()) or Game.player == null:
		_blood = {}
		_end_raid()
		return
	var pl = Game.player
	var m = Game.to_map(pl.global_position)
	var inside = ""
	for vid in ROGUE_BANNED:
		var v = Game.village(vid)
		if v.is_empty() or LazyFx.g("VillageFall").down(vid):
			continue   # yok olmuş köy: muhafızı, alarmı, baskını yok (2026-11-28: "köy yok olsa da sürekli guard spawnlıyor")
		if welcome(vid):
			continue   # Kage'si kuklan: kaçak da olsan kapılar açık (kan dökersen yine alarm)
		if m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) * 1.08:   # kapı ve nöbetçileri de köyün içi (eskiden 0.95: kapı nöbetçisi görmüyordu)
			inside = vid
			break
	if inside != "" and _pardon_active() and inside == String(flags().get("rogue_from", "")):
		var st: Array = Missions.active().get("steps", [])
		if int(Missions.active().get("step", 0)) >= st.size() - 1:
			inside = ""   # Kefaret: kanıtla dönüşte köy saldırmaz
	if _raid.is_empty() and not is_rogue():
		_blood = {}   # kan alarmı söndü (köyden uzaklaştın)
		return
	if _raid.is_empty():
		if inside == "":
			_sneak_t = 0.0
			_sneak_note = false
			_field_hunt(dt)
			return
		# gizlice girdin: biri seni görmedikçe alarm yok (görüş mesafesi, görüş hattı, gece, gizlilik, Henge)
		if not _sneak_note:
			_sneak_note = true
			Hud.msg(Lang.f("akatsuki_snuck_into_if_anyone_sees", {"who": Game.village(inside).get("name", inside)}), Color(0.85, 0.8, 0.6))
		var sp = _spotted_by(inside)
		if pl.in_fight():
			sp = 2   # köyün içinde dövüşüyorsun: gizlilik kalmadı, alarm hemen çalar
		if sp == 2:
			_sneak_t = 1.2   # köy ninjası gördü: anında alarm (sivil önce bakakalır, sonra haber verir)
		elif sp == 1:
			_sneak_t += dt
		else:
			_sneak_t = maxf(0.0, _sneak_t - dt * 0.5)
		if _sneak_t < 1.2:
			return
		_raid = {"vid": inside, "wave": 0, "t": 2.0, "out_t": 0.0, "nodes": [], "kage": false}
		Hud.banner("$akatsuki_rogue_village$", Lang.f("akatsuki_alert_guards_will_attack_longer", {"who": Game.village(inside).get("name", inside)}), Color(0.95, 0.25, 0.2))
		Sfx.play("roar", null, 0.7, 0.5)
	if not _raid.has("vid"):
		_raid = {}
		return
	var vid: String = _raid["vid"]
	# 2026-12-03 (kullanıcı: "Suna'ya saldırıyorum, muhafızlar saldırırken isimli karakterler selam veriyor"): kan alarmı 75 sn'de
	# sönüyor, baskın dalgaları sürerken köyün gerçek ninjaları seni yeniden dost sayıyordu. Köyün içindeyken baskın sürdükçe alarm sönmez.
	if not _blood.is_empty() and String(_blood["vid"]) == vid and LazyFx.g("VillageFall").vid_at(Game.player.global_position, 1.1) == vid:
		_blood["until"] = maxf(float(_blood["until"]), Game.now() + 30.0)
	# teslim olan savunucu bu baskında yenilmiş sayılır, sonraki dalgalarda yeniden çağrılmaz (2026-12-02 Discord: kuşatmada
	# nüfus 4'te takılıyor, teslim olanlar dalga dalga yeniden doğuyordu, 20 dakika savaş bitmiyordu)
	var beaten: Dictionary = _raid.get("beaten", {})
	for n0 in (_raid["nodes"] as Array):
		if is_instance_valid(n0) and n0.has_meta("yielded"):
			if n0.has_meta("world_person"):
				beaten[String(n0.get_meta("world_person"))] = true
			if n0.has_meta("clan_folk"):
				beaten[String((n0.get_meta("clan_folk") as Array)[2])] = true
	_raid["beaten"] = beaten
	_raid["nodes"] = (_raid["nodes"] as Array).filter(func(n): return is_instance_valid(n) and not n.dead and not n.has_meta("yielded") and n.team == "enemy")
	_alarm_ninjas(dt)   # alarm sürerken surun dışına çıksan da yakındaki köy ninjaları katılır (eskiden sur dışındakiler izliyordu)
	if inside != vid:
		_raid["out_t"] = float(_raid["out_t"]) + dt
		if float(_raid["out_t"]) > 25.0:
			Hud.msg(Lang.f("akatsuki_alarm_has_died_down", {"who": Game.village(vid).get("name", vid)}), Color(0.8, 0.8, 0.8))
			_end_raid()
		return
	_raid["out_t"] = 0.0
	_raid["age"] = float(_raid.get("age", 0.0)) + dt
	_raid["t"] = float(_raid["t"]) - dt
	if not LazyFx.g("VillageFall").siege(vid):
		var yo: float = LazyFx.g("VillageFall").yikim_orani(vid)
		var sw := int(_raid["wave"])
		if sw < RAID_WAVES.size() and yo > 0.0 and yo >= float(YIKIM_DALGA[sw]) and float(_raid["age"]) - float(_raid.get("acil", -99.0)) > 10.0:
			_raid["acil"] = _raid["age"]
			_raid["wave"] = sw + 1
			_raid_wave(vid, RAID_WAVES[sw])
		elif yo >= YIKIM_KAGE and not _raid["kage"]:
			_raid["kage"] = true
			_raid_kage(vid)
	if (_raid["nodes"] as Array).size() > 0:
		# yeni dalga ancak öncekinin hepsi yenilince ve sonra nefes payı geçince (2026-12-10 kullanıcı: "daha ekibi dövmemişim
		# diğer ekip geliyor"): kuşatmada 12 sn, alarmda 40 sn
		_raid["t"] = maxf(float(_raid["t"]), 12.0 if LazyFx.g("VillageFall").siege(vid) else 40.0)
		return
	if float(_raid["t"]) > 0.0:
		return
	var w = int(_raid["wave"])
	if LazyFx.g("VillageFall").siege(vid):
		# kuşatma: Kage yok; kalan klan ninjaları beşer beşer gelir, sonuncusu da düşünce köy yok olur
		if (_raid["nodes"] as Array).is_empty():
			if WorldPeople.clans_left(vid) > 0:
				_raid_clans(vid, 5)
				_raid["t"] = 8.0
				if (_raid["nodes"] as Array).is_empty():
					# savaşacak kimse kalmadı (kalanların hepsi teslim oldu / çağrılamıyor): köy teslim olur, düşer
					LazyFx.g("VillageFall").destroy(vid)
					_raid = {}
					return
			else:
				LazyFx.g("VillageFall").check(vid)
				if _raid.is_empty() or not _raid.has("vid"):
					_raid = {}
					return   # köy düştü: baskın kaydı kapandı
				_raid["t"] = 5.0
	elif w < RAID_WAVES.size():
		_raid_wave(vid, RAID_WAVES[w])
		_raid["wave"] = w + 1
		_raid["t"] = 12.0
	elif not _raid["kage"] and (_raid["nodes"] as Array).is_empty() and float(_raid.get("age", 0.0)) >= RAID_KAGE_AFTER:
		_raid["kage"] = true
		_raid_kage(vid)
	elif _raid["kage"] and (_raid["nodes"] as Array).is_empty():
		# Kage de yenildi: köy kısa süre nefes alır, sonra yeniden muhafız dalgaları
		_raid["wave"] = 0
		_raid["kage"] = false
		_raid["t"] = 90.0
		add_infamy(400)


var _sneak_t := 0.0
var _sneak_note := false
## Kaçak köydeyken onu gören var mı: köylü/NPC görüş mesafesinde, önündeki yarım daire içinde ve görüş hattı açık
## 0 = görülmedin, 1 = sivil gördü, 2 = köy ninjası gördü (anında alarm)
func _spotted_by(_vid: String) -> int:
	var pl = Game.player
	if pl == null or Buffs.has("henge"):
		return 0
	var tod = Game.world.get_time_of_day() if Game.world else 0.5
	var night = tod < 0.22 or tod > 0.8
	var st_k: float = LazyFx.g("Stats").skill(Game.profile, "stealth")
	var reach = 16.0 * (0.55 if night else 1.0) * maxf(0.35, 1.0 - st_k)
	# köy ninjası eğitimli göz: gizlilik ustalığı onu en çok yarıya indirir, 24 m'den tanır (2026-11-27, kullanıcı: "konuşmaya
	# gitmeden kaçağa dalmıyorlar": yüksek gizlilikte görüş 5 m'ye düşüyor, devriye yanından geçip gidiyordu)
	var reach_n = 26.0 * (0.7 if night else 1.0) * maxf(0.75, 1.0 - st_k * 0.5)   # 2026-11-28: jōnin kaçağın yanından geçip gidiyordu; taban 0.55 -> 0.75
	var space = pl.get_world_3d().direct_space_state
	var seen = 0
	for n in get_tree().get_nodes_in_group("talkers"):
		if not (n is Node3D) or not is_instance_valid(n) or n.get("dead"):
			continue
		var d: Vector3 = pl.global_position - n.global_position
		var nin: bool = (n is Villager or n is ClanResident) and LazyFx.g("Friends").is_ninja(n) and not _spared(n)
		if d.length() > (reach_n if nin else reach):
			continue
		var fd: Vector3 = n.face_dir() if n.has_method("face_dir") else Vector3.ZERO
		if fd != Vector3.ZERO and d.length() > (9.0 if nin else 3.0) and Vector2(fd.x, fd.z).normalized().dot(Vector2(d.x, d.z).normalized()) < 0.1:
			continue   # arkası dönük (yanına sokulursan yine fark eder)
		var q = PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 1.5, pl.global_position + Vector3.UP * 1.2, 1)
		if space.intersect_ray(q).is_empty():
			if nin:
				return 2
			seen = 1
	return seen


## Köyün ninja arketipi (Konoha/Ame için Kumo şablonu + köyün kıyafeti ve doğası)
func _village_arch(vid: String, i: int, outfit := "chunin") -> Dictionary:
	var a = Enemy.archetype(vid if vid in ["kumo", "kiri", "iwa", "suna"] else "kumo", i)
	# görünüş sıfırdan köyün kendi kıyafetiyle (2026-11-27, kullanıcı: "Konoha ANBU'su savaşta Kumo kıyafeti giyiyor", "kıyafet iki
	# katman üst üste"): eskiden Kumo kalıbının görünüşüne üstten birleştiriliyordu, Kumo parçaları altta kalıyordu
	a["look"] = LazyFx.g("Outfits").uniform(outfit, vid)
	a["look"]["village"] = vid
	if vid == "konoha":
		a["element"] = ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random()   # 5 doğa eşit
		a["jutsu"] = {"katon": ["katon_goukakyuu", "katon_housenka"], "fuuton": ["fuuton_shinkuu", "fuuton_daitoppa"], "suiton": ["suiton_suiryuudan", "suiton_suikoudan"], "doton": ["doton_doryuusou", "doton_doryuheki"], "raiton": ["raiton_chidori", "raiton_nagashi"]}[a["element"]]
	elif vid == "ame":
		a["element"] = ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random()   # 5 doğa eşit
		a["jutsu"] = {"katon": ["katon_goukakyuu", "katon_housenka"], "fuuton": ["fuuton_shinkuu", "fuuton_daitoppa"], "suiton": ["suiton_suiryuudan", "suiton_suikoudan"], "doton": ["doton_doryuusou", "doton_doryuheki"], "raiton": ["raiton_chidori", "raiton_nagashi"]}[a["element"]]
	a.erase("auto_jutsu")
	return a


## Kaçağı yalnız gerçek dostları korur (Arkadaş ve üstü, yakınlık 30+). Eskiden bir kez konuşulan (tanıdık) her köy ninjası
## "dost" sayılıp alarmda saldırmıyor, [F] ile tanışma konuşması açılıyordu (2026-11-27, kullanıcı: "adamlar yanımdan geçip gidiyor")
static func _spared(v: Node) -> bool:
	if v.has_meta("no_hunt"):
		return true   # sahnesi olan nöbetçi / mahkûm (Hōzuki avlusu): kaçağı görünce av ninjasına dönüşmez, kendi akışı var
	var id = String(v.get_meta("friend_id", ""))
	if id == "":
		return false
	var f = LazyFx.g("Friends").all().get(id)
	# kendisi de kaçak olan dost (bağışladığın Bingo hedefi, kampındaki eski çete) seni avlamaz: konuşunca "Kaçak!" deyip düşman
	# kopyası doğuyor, öldürünce bütün dostlardan itibar düşüyordu (2026-11-29 Discord)
	if f is Dictionary and (bool(f.get("rogue", false)) or String(f.get("status", "")) == "kaçak"):
		return true
	return f is Dictionary and int(f.get("bond", 0)) >= 30


## Kaçak köy ninjasıyla konuşmaya kalkarsa: konuşma yok — "Kaçak!" diye saldırır ve köy alarma geçer (dostların hariç)
func rogue_confront(v: Node) -> bool:
	if not _hunter(v):
		return false
	# köyün içinde mi dışında mı fark etmez: köy ninjası kaçağı nerede görürse saldırır (eskiden yalnız sur içinde; surun
	# dışındaki tarlada / klan mahallesinde chūninler tanışma konuşması açıyor, muhafızlar dövüşürken izliyordu)
	var m = Game.to_map(Game.player.global_position)
	var inside = ""
	for vid in ROGUE_BANNED:
		var vv = Game.village(vid)
		if not vv.is_empty() and not welcome(vid) and not LazyFx.g("VillageFall").down(vid) and m.distance_to(Vector2(vv["x"], vv["y"])) < float(vv["r"]) * 1.08:
			inside = vid
			break
	Combat.popup_text(v.global_position + Vector3.UP * 2.3, "$akatsuki_rogue_ninja_alarm$" if is_rogue() else "$akatsuki_murderer_stop_them$", Color(1, 0.35, 0.3))
	if is_rogue() and inside != "" and _raid.is_empty() and not (_pardon_active() and inside == String(flags().get("rogue_from", ""))):
		_raid = {"vid": inside, "wave": 0, "t": 2.0, "out_t": 0.0, "nodes": [], "kage": false}
		Hud.banner("$akatsuki_rogue_village$", Lang.f("akatsuki_alert_guards_will_attack_longer", {"who": Game.village(inside).get("name", inside)}), Color(0.95, 0.25, 0.2))
	LazyFx.g("Crime").inst().attack(v, true)
	return true


## Bu kişi kaçağa saldıran bir köy ninjası mı (dostların ve Kefaret'te kendi köyün hariç)
func _hunter(v: Node) -> bool:
	if not (is_rogue() or blood_on()) or Game.player == null or not is_instance_valid(v) or not (v is Villager or v is ClanResident):
		return false
	if _spared(v) or not LazyFx.g("Friends").is_ninja(v):
		return false
	var vid := String(v.get("vid")) if v.get("vid") != null else ""
	if vid == "":
		vid = String(LazyFx.g("Outfits").village_near(v.global_position))
	if blood_on(vid):
		return true    # köyünde kan döküldü: af / kefaret istisnası yok, o köyün her ninjası saldırır
	if not is_rogue():
		return false   # kan alarmı yalnız o köyün ninjalarını ilgilendirir
	if welcome(vid):
		return false   # kukla Kage'nin ninjaları
	return not (_pardon_active() and vid == String(flags().get("rogue_from", "")))


## Köy dışında (tarla kuşağı, klan mahallesi, yol): köy ninjası kaçağı GÖRÜNCE saldırır (görüş mesafesi, görüş hattı, gece,
## gizlilik, Henge: köy içindeki gizlice girme kuralıyla aynı). Konuşmaya gitmeni beklemez.
var _field_t := 0.0
func _field_hunt(dt: float) -> void:
	_field_t -= dt
	var pl = Game.player
	if _field_t > 0.0 or pl == null or Buffs.has("henge"):
		return
	_field_t = 0.7
	var tod = Game.world.get_time_of_day() if Game.world else 0.5
	var night = tod < 0.22 or tod > 0.8
	var st_k: float = LazyFx.g("Stats").skill(Game.profile, "stealth")
	var reach = 24.0 * (0.65 if night else 1.0) * maxf(0.55, 1.0 - st_k * 0.5)
	var space = pl.get_world_3d().direct_space_state
	var first := true
	for n in get_tree().get_nodes_in_group("talkers"):
		if not (n is Node3D) or not is_instance_valid(n) or n.get("dead"):
			continue
		var d: Vector3 = pl.global_position - n.global_position
		if d.length() > reach or not _hunter(n):
			continue
		var fd: Vector3 = n.face_dir() if n.has_method("face_dir") else Vector3.ZERO
		if first and fd != Vector3.ZERO and d.length() > 3.0 and Vector2(fd.x, fd.z).normalized().dot(Vector2(d.x, d.z).normalized()) < 0.1:
			continue   # arkası dönük (biri fark edince yanındakiler de döner)
		var q = PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 1.5, pl.global_position + Vector3.UP * 1.2, 1)
		if not space.intersect_ray(q).is_empty():
			continue
		first = false
		Combat.popup_text(n.global_position + Vector3.UP * 2.3, "$akatsuki_rogue_ninja_seize_them$", Color(1, 0.4, 0.35))
		LazyFx.g("Crime").inst().attack(n, true)


## Alarm: köyün sokaktaki ninjaları (devriye, nöbetçi, çatıdaki, antrenmandaki, hoca) kaçağı görünce saldırıya katılır
## (eskiden yalnız baskın dalgaları saldırıyordu, devriyeler yanından geçip gidiyordu). Dostların katılmaz.
var _alarm_t := 0.0
func _alarm_ninjas(dt: float) -> void:
	_alarm_t -= dt
	if _alarm_t > 0.0 or Game.player == null:
		return
	_alarm_t = 1.0
	var pp = Game.player.global_position
	var n = 0
	for v in get_tree().get_nodes_in_group("talkers"):   # yakındaki bütün köy ninjaları (eskiden saniyede 3 kişi, 32 m: kalanlar izliyordu)
		if n >= 12:
			break
		if not _hunter(v):
			continue
		if v.global_position.distance_to(pp) > 60.0:
			continue
		n += 1
		Combat.popup_text(v.global_position + Vector3.UP * 2.3, "$akatsuki_rogue_stop_them$" if is_rogue() else "$akatsuki_murderer_stop_them$", Color(1, 0.4, 0.35))
		LazyFx.g("Crime").inst().attack(v, true)


func _raid_wave(vid: String, wd: Dictionary) -> void:
	var vname = String(Game.village(vid).get("name", vid))
	if String(wd["kind"]) == "clan":
		_raid_clans(vid, int(wd["n"]))
		return
	Hud.banner(String(wd["title"]).to_upper(), Lang.f("akatsuki_searching_for", {"village": vname}), Color(0.9, 0.35, 0.3))
	var ws: Array = []
	for i in int(wd["n"]):
		var a = _village_arch(vid, i, "anbu" if wd["kind"] == "anbu" else ("chunin" if int(wd["lv"]) == 0 else "jonin"))   # ANBU kendi kıyafetiyle (koyu takım, metal plaka, maske)
		a["respawn"] = false
		a["name"] = "%s %s" % [vname, "ANBU" if wd["kind"] == "anbu" else ("Jōnin" if int(wd["lv"]) > 0 else "$kage_guard_2$")]
		# köy ninjaları yoldaki aynı rütbeyle aynı eğride (muhafız chūnin ~16-22, jōnin ~28-36, ANBU ~34-42); kaçak ünü biraz yükseltir
		LazyFx.g("Stats").npc_ninja(a, randi_range(35, 45) + int(wd["lv"]) * 5 + rogue_rank() * 3, float(wd["hp"]))   # muhafız ~35-55, jōnin ~65-85, ANBU ~80-100
		var e = Enemy.new()
		e.setup(a)
		e.set_meta("village_guard", vid)
		e.set_meta("faction", vid)
		get_tree().current_scene.add_child(e)
		(_raid["nodes"] as Array).append(e)
		_spawned.append(e)
		ws.append(e)
	_raid_seek(vid, ws)


## Baskın savunanı senin yanında doğmaz: köyün içinden (görüş dışı, 70-100 m) gelir, son görüldüğün bölgeyi arar
func _raid_seek(vid: String, ws: Array) -> void:
	var v: Dictionary = Game.village(vid)
	var dir := Vector3.ZERO
	if v.has("x"):
		dir = Game.from_map(Vector2(float(v["x"]), float(v["y"]))) - Game.player.global_position
	LazyFx.g("Awareness").seek(ws, dir, 70.0, 100.0, false)


## Köyün klanları savunmaya gelir (2026-11-28: "o kadar klan var, savunsunlar; kolay olmasın"): hazır kalıp değil, köyün
## dünyada yaşayan gerçek klan üyeleri — en güçlüleri, her klandan en çok iki kişi, kendi klan teknikleri ve gözleriyle.
## Düşen gerçekten ölür (klanı o kadar küçülür). Köyde klan üyesi kalmadıysa bu dalga boş geçer.
func _raid_clans(vid: String, n: int) -> void:
	var sg: bool = LazyFx.g("VillageFall").siege(vid)
	var CI = LazyFx.g("ClanIssues")   # şehitleri yüzünden bir yıl savunmadan muaf tutulan klan çağrılmaz (kuşatma hariç)
	var beaten: Dictionary = _raid.get("beaten", {})
	var pool: Array = WorldPeople.all().values().filter(func(p): return String(p["village"]) == vid and String(p["clan"]) != "" and WorldPeople.alive(p) 		and not WorldPeople.is_rogue(p) and not _on_stage(String(p["id"])) and not beaten.has(String(p["id"])) and (sg or not _spared_person(p)) and (sg or not CI.exempt(vid, String(p["clan"]))))
	pool.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var per := {}
	var picked: Array = []
	for p in pool:
		var c = String(p["clan"])
		if int(per.get(c, 0)) >= 2 and not sg:
			continue
		per[c] = int(per.get(c, 0)) + 1
		picked.append(p)
		if picked.size() >= n:
			break
	# isimlilerden sonra kalan yerler klanların kayıtlı ninjalarıyla (gerçek nüfus; ölen kayıtta da ölür) — kalabalık klan önde
	var CF = LazyFx.g("ClanFolk")
	var folk: Array = []
	var fused := beaten.duplicate()   # teslim olanlar yeniden seçilmez
	var order: Array = CF.clans(vid).filter(func(c): return CF.ninjas(vid, c).size() > 0 and (sg or not (CI.exempt(vid, c) or LazyFx.g("ClanPolitics").kuskun(vid, c))))
	var oi := 0
	while picked.size() + folk.size() < n and not order.is_empty():
		var c2: String = order[oi % order.size()]
		var fp: Dictionary = CF.pick_fighter(vid, c2, fused)
		if fp.is_empty():
			order.erase(c2)
			continue
		folk.append([c2, fp])
		per[c2] = int(per.get(c2, 0)) + 1
		oi += 1
	if picked.is_empty() and folk.is_empty():
		return
	var names: Array = per.keys().map(func(c): return ClanWorld.clan_name(String(c)))   # aile adları da (fam_ iç adı yazılmasın)
	if sg:
		Hud.banner("$akatsuki_last_stand$", Lang.f("akatsuki_clan_ninja_remain_village", {"names": ", ".join(names), "village": WorldPeople.clans_left(vid)}), Color(0.9, 0.35, 0.3))
	else:
		Hud.banner("$akatsuki_clans_have_risen$", Lang.f("akatsuki_have_come_defend_village", {"names": ", ".join(names)}), Color(0.9, 0.35, 0.3))
	var cs2: Array = []
	var i := 0
	for p in picked:
		var a = WorldPeople.arch_of(p, "jonin" if int(p["rank"]) >= 2 else "chunin")
		var e = Enemy.new()
		e.setup(a)
		e.set_meta("village_guard", vid)
		e.set_meta("faction", vid)
		get_tree().current_scene.add_child(e)
		WorldPeople.after_spawn(e, p)
		WorldPeople._active[String(p["id"])] = weakref(e)
		(_raid["nodes"] as Array).append(e)
		_spawned.append(e)
		cs2.append(e)
		i += 1
	for fe in folk:
		var e2: Enemy = CF.make_enemy(vid, String(fe[0]), fe[1])
		e2.set_meta("village_guard", vid)
		e2.set_meta("faction", vid)
		get_tree().current_scene.add_child(e2)
		(_raid["nodes"] as Array).append(e2)
		_spawned.append(e2)
		cs2.append(e2)
		i += 1
	_raid_seek(vid, cs2)


func _on_stage(id: String) -> bool:
	var w = WorldPeople._active.get(id)
	var n = w.get_ref() if w is WeakRef else w
	return n != null and is_instance_valid(n) and not n.is_queued_for_deletion() and not n.get("dead")


## Dostun / ailen olan dünya kişisi sana karşı savaşa sürülmez
func _spared_person(p: Dictionary) -> bool:
	for f in LazyFx.g("Friends").all().values():
		if f is Dictionary and String(f.get("wid", "")) == String(p["id"]) and float(f.get("bond", 0.0)) >= 30.0:
			return true
	return false


func _raid_kage(vid: String) -> void:
	var title = Progress.kage_title(vid) if Progress.has_method("kage_title") else "Kage"
	var e = kage_fighter(vid)
	(_raid["nodes"] as Array).append(e)
	_spawned.append(e)
	_raid_seek(vid, [e])
	Hud.banner(title.to_upper(), "$akatsuki_village_leader_searching_for_person$", Color(1, 0.6, 0.2))


## Yeniden kurduğun köy seninle barıştı: dava kaydı silinir, sahadaki av ve köy ninjaları çekilir
func kurucu_baris(vid: String) -> void:
	var fd = Game.profile.get("kage_feud", {})
	if fd is Dictionary:
		fd.erase(vid)
	village_pardon(vid)
	for e in get_tree().get_nodes_in_group("fighters"):
		if e is Enemy and is_instance_valid(e) and not e.is_dead() and String(e.get("team")) == "enemy" \
				and (e.has_meta("hunter_nin") or String(e.get_meta("faction", "")) in [vid, "hunter"] or String(e.get_meta("village_guard", "")) == vid):
			e.queue_free()


## Köyün evlerinin çoğu yıkıldı (VillageFall): Kage dalga sırasını beklemeden gelir. Zaten sahnedeyse o döner.
func yikim_kage(vid: String) -> Node:
	for n in _spawned:
		if is_instance_valid(n) and n is Enemy and not n.is_dead() and String(n.get_meta("kage_of", "")) == vid:
			return n
	if String(_raid.get("vid", "")) == vid and vid in ROGUE_BANNED:
		_raid["kage"] = true
		_raid_kage(vid)
	else:   # küçük köy: dalga düzeni yok, Kage tek başına çıkar
		var e := kage_fighter(vid)
		_spawned.append(e)
		_raid_seek(vid, [e])
		Hud.banner(String(Progress.kage_title(vid)).to_upper(), "$akatsuki_village_leader_searching_for_person$", Color(1, 0.6, 0.2))
	# aramaz, doğrudan karşına çıkar: arama düzeni 25 m'lik boş yer istiyor, sık köyde Kage 400 m öteye düşüyordu
	var k: Enemy = _spawned.back()
	var pp: Vector3 = Game.player.global_position
	var yon: Vector3 = LazyFx.g("VillageFall").center(vid) - pp
	yon.y = 0.0
	yon = yon.normalized() if yon.length() > 5.0 else Vector3.FORWARD
	var yer: Vector3 = Missions.open_ground(pp + yon * 38.0, 4.0)
	if Vector2(yer.x - pp.x, yer.z - pp.z).length() > 80.0:
		yer = pp + yon * 38.0
		yer.y = Game.ground_height(yer.x, yer.z)
	k.global_position = yer + Vector3.UP * 0.5
	k.home = yer
	k.target = Game.player
	k.state = "chase"
	return k


## Köyün gerçek Kage'si savaşçı olarak sahneye (baskında düşman, köy saldırısında savunan); yeri çağıran belirler
func kage_fighter(vid: String) -> Enemy:
	var a = _village_arch(vid, 0, "jonin")
	a["respawn"] = false
	# köyün GERÇEK Kage'si (Kage.reign: adı, görünüşü, klanı) — eskiden isimsiz şablondu: 2 temel jutsu, ölünce haber yok
	var kname = Kage.kage_name(vid)
	a["name"] = Lang.f("akatsuki_protecting_their_village", {"kname": kname})
	var lv = randi_range(185, 215)   # Kage = köyün en güçlüsü: Güç ~200 (eskiden 130-170, Güç 75 oyuncu kıpırdamadan eritiyordu)
	LazyFx.g("Stats").npc_ninja(a, lv, 2.6)
	# kopuk kural: rol çarpanı (2.6 = Kage dayanıklılığı) cana olduğu kadar vuruşa da biniyordu -> Güç 200 Kage, Güç ~500 gibi
	# vuruyordu (Güç 75 oyuncuyu tek atıyordu). Rol yalnız cana: vuruş, aynı Güç'teki ninjanın eğrisi (Stats.npc_ninja rol 1)
	a["power"] = LazyFx.g("Stats").npc_power(lv)   # rol (2.6) yalnız cana; vuruş aynı Güç'teki oyuncununki
	a["guard"] = 0.5
	a["sub"] = 0.35
	a["skill"] = 0.8
	var per = Kage.kage_persona(vid)
	for k in per:
		a["look"][k] = per[k]
	# savaşta da Kage kıyafeti: beyaz Kage cübbesi, köy renginde iç giysi, köy renkli Kage şapkası (eskiden jōnin yeleğiyle çıkıyordu)
	a["look"].merge(LazyFx.g("KageAttire").look(vid), true)
	a["look"]["head_style"] = "kage"
	a["look"]["kage_vid"] = vid
	a["look"]["village"] = vid
	var kc = Kage.kage_clan(vid)
	var strong: Array = LazyFx.g("KageArts").STRONG.get(vid, [])
	if not kc in strong and not strong.is_empty():
		# eski kayıt: zayıf klandan / klansız Kage -> köyün güçlü klanından yeni lider (kullanıcı: Kage hep güçlü klandan)
		kc = String(strong.pick_random())
		var r = Kage.reign(vid)
		if not r.is_empty() and String(r.get("friend", "")) == "":
			r["clan"] = kc
			r["name"] = ClanWorld.person_name(kc, String(r.get("persona", {}).get("gender", "m")) == "f")
			a["name"] = Lang.f("akatsuki_protecting_their_village", {"kname": Kage.kage_name(vid)})
	var js: Array = []
	if kc != "":
		a["clan"] = kc
		js.append_array(ClanWorld.clan_jutsu(kc, lv, 4))   # klanın en üst teknikleri (Yuki Kage -> Hyōton'un son seviyesi)
	# köyün doğasının A/S teknikleri (eskiden kaçak otomatik listesi: B-rank tavanı, "güçlü jutsuları yok")
	a["element"] = String(LazyFx.g("KageArts").VILLAGE_ELEMENTS.get(vid, ["katon"])[0])
	for j in LazyFx.g("KageArts").village_jutsu(vid, 5):
		if not j in js:
			js.append(j)
	a["jutsu"] = js.slice(0, 8)
	a["no_clan"] = true
	LazyFx.g("BossStyles").dress(a, "S", hash(vid) % 100000, "")
	var e = Enemy.new()
	e.setup(a)
	e.set_meta("village_guard", vid)
	e.set_meta("faction", vid)
	e.set_meta("kage_of", vid)   # ölünce Kage.kage_killed: haber + halef
	get_tree().current_scene.add_child(e)
	LazyFx.g("KageArts").prepare(e, kc)   # klan modunun gözü / ek teknikleri (Uchiha Mangekyō, Senju Mokuton...)
	return e
	Hud.boss_bar(e)


func clear_session() -> void:
	_blood = {}
	_end_raid()
	for s2 in _spawned:
		if is_instance_valid(s2) and s2 is Node:
			s2.queue_free()
	_spawned.clear()
	_sneak_t = 0.0
	_alarm_t = 0.0


func _end_raid() -> void:
	if _raid.is_empty():
		return
	for n in _raid.get("nodes", []):
		if is_instance_valid(n) and not n.dead:
			n.queue_free()
	_raid = {}


## Oyuncu yenildi: av-ninjaları seni ölü sanıp bırakır (ödülü alamadan izini kaybeder), köy kuşatması çekilir —
## olay biter; sığınakta dirilince aynı av ekibi seni yeniden kesmez
func on_player_defeated() -> void:
	var gone = 0
	for s2 in _spawned:
		if is_instance_valid(s2) and s2.has_meta("hunter_nin") and not s2.is_dead():
			FX.smoke_puff(s2.global_position + Vector3.UP, 0.8, 10)
			s2.queue_free()
			gone += 1
	if gone > 0:
		_hunter_t = 0.0
		_hunter_next = randf_range(900.0, 1500.0)
		var lost = int(int(p().get("ryo", 0)) * 0.15)
		if lost > 0:
			Progress.add_ryo(-lost)
		Hud.msg(Lang.f("akatsuki_hunter_nin_left_for_dead", {"lost": lost}), Color(1, 0.6, 0.5), 7.0)
	if not _raid.is_empty():
		_end_raid()
		Hud.msg("$akatsuki_siege_over_village_guards_drove$", Color(1, 0.6, 0.5), 6.0)


func _hunter_tick(dt: float) -> void:
	if not is_rogue() or Game.player == null or _pardon_active():
		return   # Kefaret görevinde av-ninjaları gelmez (köy affı bekliyor)
	if Missions.quiet():
		return   # görev/antrenman ortasında av ekibi gelmez (sayaç da işlemez)
	if Interiors.inst and Interiors.inst.inside != "":
		return   # sığınak / mağara / bina içi: dışarıdaki av ekibi seni bulamaz (içerisi dünyada uzak bir yerde durur)
	_hunter_t += dt
	if _hunter_t < _hunter_next:
		return
	if LazyFx.g("Awareness").pursuit_busy():
		return   # başka bir ekip sahnede / az önce biri geldi: sıra bekler
	# önceki av ekibi hâlâ ortalıktaysa yenisi gelmez; sığınakta güvendesin
	for s in _spawned:
		if is_instance_valid(s) and s.has_meta("hunter_nin") and not s.is_dead():
			return
	if Game.player.global_position.distance_to(hideout_pos()) < 160.0:
		return
	if welcome(String(flags().get("rogue_from", "konoha"))):
		return   # köyün Kage'si kuklan: peşine av takımı salmaz
	# köy içinde değilken av-ninjaları gelir
	var m = Game.to_map(Game.player.global_position)
	for v in Game.world_info.get("villages", []):
		if m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
			return
	_hunter_t = 0.0
	_hunter_next = randf_range(600.0, 1200.0)
	var vid = String(flags().get("rogue_from", "konoha"))
	Hud.banner("$akatsuki_hunter_nin_2$", Lang.f("akatsuki_trail_hide_or_face_them", {"who": Game.village(vid).get("name", vid)}), Color(0.9, 0.3, 0.3))
	var vv: Dictionary = Game.village(vid)
	var vdir := Vector3.ZERO
	if vv.has("x"):
		vdir = Game.from_map(Vector2(vv["x"], vv["y"])) - Game.player.global_position
	LazyFx.g("Awareness").seek(hunters_at(Game.player.global_position, 30.0), vdir)


## Köyünün av takımı verilen yerin çevresine çıkar (seni bulduklarında ya da barakanı bastıklarında aynı takım)
func hunters_at(pp: Vector3, ring: float) -> Array:
	var out = []
	var vid = String(flags().get("rogue_from", "konoha"))
	var kind = vid if vid in ["kumo", "kiri", "iwa", "suna"] else "rogue"
	var base_n = 2 if rogue_rank() < 2 else 3
	var hn = Combat.foe_count(base_n)
	for i in hn:   # takımın kadar: yalnızken tek av-ninjası (eksik kalan güç ona biner: aşırı kolay olmasın)
		var e = Enemy.new()
		var a = Enemy.archetype(kind, i)
		# kişisel ad (eskiden yalnız "Av-Ninjası": bağışlanıp dost olan, sonra Kage seçilen "Av-Ninjası Hokage" oluyordu)
		var fem_h = randf() < 0.3
		a["name"] = Lang.f("akatsuki_hunter_nin", {"given_m": (ClanWorld.GIVEN_F if fem_h else ClanWorld.GIVEN_M).pick_random()})
		a["respawn"] = false
		LazyFx.g("Stats").npc_ninja(a, randi_range(70, 85) + rogue_rank() * 4, 1.35)   # av-ninjası: ANBU dengi   # av-ninjası: ANBU eğrisi (eskiden +6/rütbe ile S'de kesilemiyordu)
		# köyün gizli birliğinin üniforması (Konoha Anbu, Kiri Oinin...; karargâhtakilerle aynı: SecretUnits.look). Eskiden genel
		# kalıbın (Konoha için "rogue", diğerleri köy chūnin'i) üstüne yalnız maske takılıyordu (2026-11-27, kullanıcı: "ANBU'lar bulut
		# köyü kıyafeti giyiyor")
		var fem_l = a["look"].get("gender", "m")
		a["look"] = LazyFx.g("SecretUnits").look(vid, i)
		a["look"]["gender"] = "f" if fem_h else fem_l
		a["look"]["village"] = vid
		a["look"]["band_style"] = "head"
		if hn < base_n:
			Enemy.toughen(a, ceili(float(base_n) / hn), "B")
		e.setup(a)
		if not Lang.src(e.display_name).contains(" ") or Lang.src(e.display_name).begins_with(Lang.src(Lang.head(a["name"], " — "))):
			e.display_name = "%s %s" % [String(Missions.BB_FAMILY.pick_random()), e.display_name]   # klansızsa soyadı
		e.set_meta("hunter_nin", true)
		e.set_meta("faction", "hunter")
		get_tree().current_scene.add_child(e)
		var q = Missions.open_ground(pp + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * ring, 15.0)   # ağaç/bina içinde doğmasın
		e.global_position = q
		e.home = q
		_spawned.append(e)
		out.append(e)
	return out


func on_enemy_killed(e: Node) -> void:
	if e.has_meta("rorg"):
		var info: Array = e.get_meta("rorg")
		for o in random_orgs():
			if o["name"] == info[0]:
				_ro_member_down(String(info[0]), String(info[1]))
	if e.has_meta("hunter_nin"):
		flags()["hunters_beaten"] = int(flags().get("hunters_beaten", 0)) + 1
		state()["bounty"] = int(state().get("bounty", 5000)) + 1500
		add_infamy(25)
	if e.has_meta("akatsuki"):
		var n = String(e.get_meta("akatsuki"))
		var dead: Array = state().get("akatsuki_dead", [])
		if not n in dead:
			dead.append(n)
		state()["akatsuki_dead"] = dead
		Hud.news("$akatsuki_akatsuki_member_down$", n, Color(0.95, 0.4, 0.3))
		Missions._rep(Progress.home(), 30)


# ================================================================== Chūnin finalinde istila
## Ses ninjaları + dev yılanlar stadyumu basar. done(won: bool)
func exam_invasion(center: Vector3, done: Callable) -> void:
	_invasion = {"done": done, "enemies": [], "t": 0.0}
	Hud.banner("$akatsuki_invasion$", "$akatsuki_sound_ninja_giant_snakes_have$", Color(0.9, 0.2, 0.2))
	Sfx.play("roar", center, 0.6, 0.9)
	FX.smoke_puff(center + Vector3.UP * 6, 4.0, 40)
	for i in 8:
		var e = Enemy.new()
		var a = Enemy.archetype("oto", i)
		a["respawn"] = false
		a["level"] = maxi(12, int(p()["level"]))
		e.setup(a)
		get_tree().current_scene.add_child(e)
		var q = center + Vector3(cos(i * 0.8), 0, sin(i * 0.8)) * randf_range(15, 30)
		q.y = Game.ground_height(q.x, q.z)
		e.global_position = q
		e.home = q
		_invasion["enemies"].append(e)
	# dev yılanlar (Konoha Yıkımı'ndaki gibi tribünleri yıkarak gelir)
	for i in 3:
		var s = Summon.new()
		s.contract = "yılan"
		s.tier = 2 if i == 0 else 1
		s.def = LazyFx.g("Contracts").DEFS["yılan"]["tiers"][s.tier]
		s.team = "enemy"
		s.owner_f = null
		get_tree().current_scene.add_child(s)
		s.life = 99999.0
		var q = center + Vector3(-45 + i * 45, 0, 40 + (25 if i == 0 else 0))
		q.y = Game.ground_height(q.x, q.z)
		s.global_position = q
		_invasion["enemies"].append(s)
	Missions.target_marker = center
	Missions.has_marker = true
	Missions.target_name = "$akatsuki_invasion_stadium$"


func _invasion_tick(dt: float) -> void:
	if _invasion.is_empty():
		return
	_invasion["t"] = float(_invasion["t"]) + dt
	var alive = 0
	for e in _invasion["enemies"]:
		if is_instance_valid(e) and not e.is_dead():
			alive += 1
	Hud.objective_progress(Lang.f("akatsuki_invaders_left", {"alive": alive}))
	if alive == 0 or float(_invasion["t"]) > 300.0:
		var cb: Callable = _invasion["done"]
		var won = alive == 0
		for e in _invasion["enemies"]:
			if is_instance_valid(e):
				e.queue_free()
		_invasion = {}
		Missions.has_marker = false
		if won:
			Progress.add_xp(500)
			Missions._rep(Progress.home(), 20)
		cb.call(won)


# ================================================================== dünya olayları (hikâyeye göre zamanlanır)
func _events_tick() -> void:
	var pr = p()
	var ev: Dictionary = state()["events"]
	var rank = int(pr["rank"])
	if not Missions.active().is_empty() or Game.ui_open or Missions.quiet():
		return
	# Sınır savaşı: chūnin olduktan bir süre sonra
	if rank >= 2 and Progress.story() >= LazyFx.g("Journal").FREE and not ev.has("border_war") and randf() < 0.02:
		ev["border_war"] = "active"
		_border_war()
		return
	# Kuyruklu canavar avı: jōnin olunca
	if rank >= 3 and is_hunting() and not is_rogue() and not bool(state().get("hunt", false)):
		_hunt_haber()
		return
	# Büyük Ninja Savaşı: Kage zirvesinden sonra
	if state().get("summit", false) and state().get("war", "none") == "none" and is_hunting() and not is_rogue() and aka_kisi("lider") != "" and randf() < 0.05:
		_great_war_prompt()


func _border_war() -> void:
	var home = Progress.home()
	var rival = ["konoha", "suna", "kiri", "kumo", "iwa"].filter(func(x): return x != home and not Game.village(x).is_empty()).pick_random()
	if has_node("/root/Kage"):
		Kage.change_relation(rival, -30)
	var outpost = Missions._spot(home, 700, 1300)
	var kind = rival if rival in ["kumo", "kiri", "iwa", "suna"] else "rogue"
	var m = {"title": Lang.f("akatsuki_border_war_vanguard", {"who": Game.village(rival).get("name", rival)}), "rank": "B", "village": home, "giver": Kage.sozcu(), "hook": "Orgs.event_done", "event": "border_war",
		"brief": Lang.f("akatsuki_attacked_our_border_post_defend", {"who": Game.village(rival).get("name", rival)}),
		"steps": [{"kind": "goto", "at": Missions._near_spot(outpost, 60, 80), "r": 14.0, "name": "Sınır Karakolu", "text": "$akatsuki_hurry_border_post$"},
			{"kind": "defend", "at": outpost, "enemy": kind, "waves": [3, 4, 5], "text": "$missions_repel_waves_attackers$"},
			{"kind": "kill", "at": Missions._near_spot(outpost, 80, 120), "enemy": kind, "n": 2, "boss": {"name": "$akatsuki_vanguard_commander$", "hp": 1800.0, "level": maxi(20, int(p()["level"])), "power": 2.3}, "text": "$akatsuki_defeat_vanguard_commander$"}]}
	if Kage.is_kage():   # köyün başı sensin: kimse seni çağırmaz, emri sen verirsin
		var rn := String(Game.village(rival).get("name", rival))
		Hud.dialog("$friends_messenger$", Lang.tf("akatsuki_urgent_news_attacked_our_border_post", {"x": rn}), [
			{"label": "$akatsuki_will_go_post_myself$", "cb": func(): Missions.accept(m)},
			{"label": "$akatsuki_send_jonin$", "cb": func():
				state()["events"]["border_war"] = "sent"
				get_tree().create_timer(90.0).timeout.connect(func():
					if not Kage.is_kage() or Progress.home() != home:
						return
					var ok := randf() < 0.6 + 0.08 * float((Game.profile.get("kage", {}) as Dictionary).get("upg", {}).get("savunma", 0))
					state()["events"]["border_war"] = "won" if ok else "lost"
					Missions._rep(home, 5 if ok else -8)
					Hud.msg(Lang.t(Lang.fmt(("$akatsuki_jonin_drove_vanguard_back_border$" if ok else "$akatsuki_border_post_fell_vanguard_jonin_came$"), rn)), Color(0.75, 0.95, 0.75) if ok else Color(1, 0.7, 0.5), 6.0))}])
		return
	Hud.dialog("$friends_messenger$", Lang.f("akatsuki_urgent_news_attacked_our_border", {"who": Game.village(rival).get("name", rival), "kage": Progress.home_info()["kage"]}), [
		{"label": "$akatsuki_set_out_at_once$", "cb": func(): Missions.accept(m)}, {"label": "$akatsuki_i_cant_go_now_reputation$", "cb": func():
			Missions._rep(Progress.home(), -15)
			state()["events"]["border_war"] = "ignored"}])


func event_done(m: Dictionary, ok: bool) -> void:
	var id = String(m.get("event", ""))
	if id != "":
		state()["events"][id] = "won" if ok else "lost"
	if ok:
		Missions._rep(Progress.home(), 25)


func _great_war_prompt() -> void:
	state()["war"] = "called"
	war_started.emit()
	Hud.banner("$akatsuki_fourth_great_ninja_war$", "$akatsuki_allied_shinobi_forces_assembling$", Color(1, 0.55, 0.2))
	var field = null
	for l in Game.world_info.get("landmarks", []):
		if l.get("arena", false):
			field = [float(l["x"]), float(l["y"])]
			break
	if field == null:
		field = Missions._spot(Progress.home(), 2000, 3000)
	var m = {"title": "$akatsuki_great_ninja_war$", "rank": "S", "village": Progress.home(), "giver": "$akatsuki_allied_forces_commander_chief$", "hook": "Orgs.war_done",
		"brief": "$akatsuki_five_great_villages_have_united$",
		"steps": [{"kind": "goto", "at": Missions._near_spot(field, 150, 200), "r": 25.0, "name": "$akatsuki_allied_headquarters$", "text": "$akatsuki_go_allied_headquarters_battlefield$"},
			{"kind": "defend", "at": field, "enemy": "rogue", "ename": "$akatsuki_white_clone$", "waves": [6, 7, 8, 9], "text": "$akatsuki_stop_waves_white_clone_army$"},
			{"kind": "kill", "at": Missions._near_spot(field, 60, 100), "enemy": "rogue", "n": 1, "boss": {"aka": "uye"}, "text": "$akatsuki_defeat_akatsuki_commander$"},
			{"kind": "kill", "at": field, "enemy": "rogue", "n": 2, "boss": {"aka": "lider"}, "text": "$akatsuki_defeat_organizations_leader$"}]}
	Hud.dialog("$akatsuki_allied_forces_commander_chief$", "$akatsuki_promise_we_made_at_kage$", [{"label": "$akatsuki_join_war$", "cb": func(): Missions.accept(m)}, {"label": "$akatsuki_i_need_prepare$", "cb": func(): state()["war"] = "none"}])


func war_done(_m: Dictionary, ok: bool) -> void:
	state()["war"] = "won" if ok else "none"
	war_ended.emit(ok)
	if ok:
		Hud.banner("$akatsuki_war_over$", "$akatsuki_five_villages_won_together_name$", Color(1, 0.85, 0.4))
		Progress.add_xp(5000)
		var gid = LazyFx.g("Gear").random_legendary()
		if gid != "":
			LazyFx.g("Gear").grant(p(), gid)
		for v in ["konoha", "suna", "kiri", "kumo", "iwa"]:
			Missions._rep(v, 50)


# ================================================================== güncelleme
func _process(dt: float) -> void:
	if Game.player == null or Game.profile.is_empty() or Game.paused:
		return
	_invasion_tick(dt)
	_hunter_tick(dt)
	_village_ban(dt)
	_ensure_hideout()
	LazyFx.g("RogueHut").tick()
	LazyFx.g("RogueJobs").tick(dt)
	_ro_tick(dt)
	_ro_job_tick(dt)
	_t += dt
	if _t >= 20.0:
		_t = 0.0
		_events_tick()
	for e in _spawned.duplicate():
		if not is_instance_valid(e):
			_spawned.erase(e)
		elif e.global_position.distance_to(Game.player_anchor()) > 600.0:   # Kamui boyutunda: bıraktığı yere göre
			e.queue_free()
			_spawned.erase(e)

# ------------------------------------------------------------------ rastgele üretilen örgütler (Akatsuki benzeri, her kayıtta farklı)
const RO_A := ["$akatsuki_crimson$", "$akatsuki_black$", "$akatsuki_silver$", "$akatsuki_pale$", "$akatsuki_bloody$", "$missions_silent$", "$akatsuki_iron$", "$menus_night$", "$akatsuki_ash$", "$combat_storm$"]
const RO_B := ["$akatsuki_crescent$", "Lotus", "$akatsuki_crane$", "$akatsuki_snake_fang$", "$akatsuki_moon$", "$akatsuki_spider$", "$akatsuki_fan$", "$akatsuki_wolf$", "$akatsuki_flame$", "$akatsuki_shadow$"]
const RO_GOALS := [
	["Yasak parşömenleri toplamak", "$akatsuki_forbidden_techniques_villages_burned_will$"],
	["Daimyo'yu devirmek", "$akatsuki_greedy_lords_who_rule_nations$"],
	["Paralı asker imparatorluğu kurmak", "$akatsuki_war_best_business_every_village$"],
	["Ölümsüzlük", "$akatsuki_theres_way_pass_from_body$"],
	["Kayıp bir klanın intikamı", "$akatsuki_villages_that_destroyed_our_clan$"],
	["$akatsuki_selling_tailed_beasts$", "$akatsuki_beasts_most_valuable_goods_we$"],
]
const RO_STYLES := ["kenjutsu", "kugutsu", "genjutsu", "taijutsu", "fuin", "bakuton", "kuchiyose"]
var _ro_t := 0.0


## Akatsuki ayakta mı (üyelerinin hepsi düşmediyse)
func akatsuki_alive() -> bool:
	return WorldAkatsuki.exists() or not (Game.profile.has("aka_end") or (state().get("akatsuki_dead", []) as Array).size() >= AKATSUKI.size())


func _org_gone(o: Dictionary) -> bool:
	return (o["dead"] as Array).size() >= (o["members"] as Array).size()


## Yeraltı örgütleri: Akatsuki ayaktayken başka örgüt YOKTUR (eskiden baştan 2 örgüt daha vardı, üyeleri sık sık
## geliyordu: "her gün bir organizasyon"). Akatsuki çökünce boşluğu TEK yeni örgüt doldurur; o da çökerse bir süre sonra
## başka biri. Dönen liste yalnız yaşayan (çökmemiş) örgütler.
func random_orgs() -> Array:
	var st = state()
	if akatsuki_alive():
		return []
	var all_o: Array = st.get("rorgs", [])
	var live = all_o.filter(func(o): return not _org_gone(o))
	if not live.is_empty():
		return live.slice(0, 1)
	# boşluk: yeni örgüt (son çöküşten 30 dk sonra; ilki Akatsuki düşer düşmez)
	var now = Time.get_unix_time_from_system()
	if not all_o.is_empty() and now - float(st.get("rorg_gone_t", now)) < 1800.0:
		if not st.has("rorg_gone_t"):
			st["rorg_gone_t"] = now
		return []
	var o = _make_org(all_o.size())
	all_o.append(o)
	st["rorgs"] = all_o
	st.erase("rorg_gone_t")
	Hud.news("$akatsuki_new_organization$", Lang.f("akatsuki_someone_has_filled_void_underworld", {"who": Lang.who(o), "goal": o["goal"]}), Color.html(o["accent"]))
	LazyFx.g("Journal").add(Lang.f("akatsuki_new_organization_was_born_underworld", {"who": Lang.who(o), "goal": o["goal"]}), "milestone")
	return [o]


func _make_org(oi: int) -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = int(p().get("seed", 1)) * 31 + 7 + oi * 977
	var out = []
	var used_goals = []
	for _k in 1:
		var g = rng.randi() % RO_GOALS.size()
		while g in used_goals:
			g = (g + 1) % RO_GOALS.size()
		used_goals.append(g)
		var name = "%s %s" % [RO_A[rng.randi() % RO_A.size()], RO_B[rng.randi() % RO_B.size()]]
		var cloak = Color.from_hsv(rng.randf(), rng.randf_range(0.2, 0.6), rng.randf_range(0.08, 0.3))
		var accent = Color.from_hsv(rng.randf(), rng.randf_range(0.6, 0.9), rng.randf_range(0.6, 0.95))
		var vids = ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki"]
		var els = ["katon", "suiton", "fuuton", "doton", "raiton"]
		var members = []
		for mi in 5:
			var first = ["Aoi", "Raiden", "Kuro", "Shiki", "Tenma", "Yami", "Hokuto", "Saru", "Ginga", "Kaen", "Mizore", "Toki"][rng.randi() % 12]
			var last = ["Hayabusa", "Kurogane", "Amagiri", "Tsukikage", "Ishida", "Mibu", "Kasumi", "Onibi"][rng.randi() % 8]
			members.append({"name": "%s %s" % [last, first], "alias": (Lang.f("akatsuki_leader_2", {"text": name})) if mi == 0 else ["$akatsuki_silent_blade$", "$akatsuki_poisoned_shadow$", "$missions_stone_heart$", "$missions_red_claw$", "$akatsuki_wind_phantom$", "$missions_bonebreaker$"][rng.randi() % 6],
				"v": vids[rng.randi() % vids.size()], "el": els[rng.randi() % els.size()], "style": RO_STYLES[rng.randi() % RO_STYLES.size()],
				"f": rng.randf() < 0.3, "hair": ["uzun", "diken", "kısa", "dağınık", "atkuyruğu"][rng.randi() % 5], "leader": mi == 0, "hp": 5000.0 if mi == 0 else 2600.0})
		# örgütün kıyafet kimliği: pelerin tipi, desen, başlık, maske — bütün üyeler aynısını giyer
		var dress = {"outer_style": ["org_pelerin", "haori_uzun", "palto", "panco", "mino"][rng.randi() % 5],
			"pattern": [1, 2, 3, 4, 5][rng.randi() % 5],
			"head": ["", "kasa", "kapuson", "basortu"][rng.randi() % 4],
			"face": ["", "", "cloth", "kitsune", "oni", "tengu", "goz_bandi"][rng.randi() % 7],
			"top": Color.from_hsv(rng.randf(), rng.randf_range(0.1, 0.4), rng.randf_range(0.1, 0.35)).to_html(false)}
		out.append({"name": name, "cloak": cloak.to_html(false), "accent": accent.to_html(false), "pattern": int(dress["pattern"]), "dress": dress,
			"goal": RO_GOALS[g][0], "speech": RO_GOALS[g][1], "members": members, "dead": []})
	return out[0]


func _ro_look(o: Dictionary, m: Dictionary) -> Dictionary:
	var lk = LazyFx.g("Outfits").roll("org", m["v"])
	lk.merge({"outer": Color.html(o["cloak"]), "outer_accent": Color.html(o["accent"]), "outer_pattern": int(o["pattern"]), "gender": "f" if m["f"] else "m",
		"hair_style": m["hair"], "band": Color(0.2, 0.2, 0.25), "band_style": "slashed", "village": m["v"], "age": "adult"}, true)
	var dr: Dictionary = o.get("dress", {})
	if not dr.is_empty():
		var top = Color.html(dr["top"])
		lk["outer_style"] = dr["outer_style"]
		lk["top"] = top; lk["top2"] = top; lk["pants"] = top.darkened(0.15)
		lk["head_style"] = null if dr["head"] == "" else dr["head"]
		lk["headgear"] = Color.html(o["cloak"]).lightened(0.15) if dr["head"] != "kasa" else Color(0.78, 0.66, 0.42)
		lk["face_style"] = null if dr["face"] == "" else dr["face"]
		lk["facegear"] = Color.html(o["accent"]) if dr["face"] == "cloth" else Color(0.95, 0.94, 0.9)
		if m["leader"]:
			lk["outer_accent"] = Color.html(o["accent"]).lightened(0.25)   # lider: daha parlak kenar
	return lk


func spawn_ro_member(o: Dictionary, m: Dictionary, at: Vector3) -> Enemy:
	var e = Enemy.new()
	var a = Enemy.archetype("rogue", 0)
	var lv = maxi(25, int(p().get("level", 1)) + (8 if m["leader"] else 3))
	a["hp"] = float(m["hp"]) * (0.5 + lv / 80.0)
	a["level"] = lv
	a["power"] = 2.4 + (0.8 if m["leader"] else 0.0)
	a["element"] = m["el"]
	a["respawn"] = false
	a["look"] = _ro_look(o, m)
	a["faction"] = "rogue"
	LazyFx.g("BossStyles").dress(a, "S" if m["leader"] else "A", hash(m["name"]), String(m["style"]))
	a["name"] = "%s «%s» — %s" % [m["name"], m["alias"], o["name"]]
	e.setup(a)
	e.set_meta("rorg", [o["name"], m["name"]])
	get_tree().current_scene.add_child(e)
	at = Missions.open_ground(at, 20.0)
	e.global_position = at
	e.home = at
	_spawned.append(e)
	return e


## Örgüt üyeleri yolda belirir (Sv.18+ ve köy dışında): amaçlarını söyler, saldırır
func _ro_tick(dt: float) -> void:
	if int(p().get("level", 1)) < 18 or Game.player == null:
		return
	_ro_t += dt
	if _ro_t < 1500.0:   # örgüt üyesi karşılaşması seyrek (eskiden ~9 dk'da bir)
		return
	_ro_t = 0.0
	var m0 = Game.to_map(Game.player.global_position)
	for v in Game.world_info.get("villages", []):
		if m0.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) * 1.2:
			return
	if randf() > 0.35 or random_orgs().is_empty():
		return
	var o: Dictionary = random_orgs().pick_random()
	var alive = (o["members"] as Array).filter(func(x): return not String(x["name"]) in o["dead"] and not x["leader"])
	if alive.is_empty():
		return
	var pp = Game.player.global_position + Game.player.face_dir() * 30.0
	alive.shuffle()
	for m in alive.slice(0, 1):   # 1v1: örgüt üyesi tek başına gelir
		spawn_ro_member(o, m, pp + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
	Hud.banner(String(o["name"]).to_upper(), Lang.f("akatsuki_their_goal", {"speech": o["speech"], "goal": o["goal"]}), Color.html(o["accent"]))


## Bingo Kitabı'nda örgüt üyeleri (izlenemez)
func ro_bingo_entries() -> Array:
	var out = []
	var i = 0
	for o in random_orgs():
		for m in o["members"]:
			i += 1
			out.append({"id": -300 - i, "self": true, "org": true, "name": m["name"], "alias": m["alias"], "village": m["v"],
				"village_name": Lang.f("akatsuki_goal", {"who": Lang.who(o), "goal": o["goal"]}), "rank": "S" if m["leader"] else "A",
				"bounty": 60000 if m["leader"] else 25000, "crimes": [Lang.f("akatsuki_member", {"who": Lang.who(o)}), o["goal"]], "element": m["el"],
				"status": "dead" if String(m["name"]) in o["dead"] else "alive", "tracked": false, "level": 60 if m["leader"] else 40,
				"look": _ro_look(o, m), "region": "$akatsuki_unknown_they_travel_pairs$", "area": [0, 0], "hide": [0, 0], "known": 0.0})
	return out


# ------------------------------------------------------------------ örgüt amaçları: görevler, merkez ve lider
var _ro_job_t := 300.0


## Amaca göre görev: sonunda örgütün bir üyesiyle karşılaşılır (yenince üye düşer)
func ro_goal_job(o: Dictionary) -> Dictionary:
	var alive = (o["members"] as Array).filter(func(x): return not String(x["name"]) in o["dead"] and not x["leader"])
	if alive.is_empty():
		return {}
	var m: Dictionary = alive.pick_random()
	var vid = Progress.home()
	var lv = maxi(22, int(p().get("level", 1)) + 3)
	var boss = {"name": "%s «%s» — %s" % [m["name"], m["alias"], o["name"]], "hp": 1800.0 + lv * 45.0, "level": lv, "power": 2.6,
		"look": _ro_look(o, m), "style": m["style"], "rank": "A"}
	var near = Missions._spot(vid, 300, 900)
	var far = Missions._spot(vid, 900, 1700)
	var base = {"rank": "A", "village": vid, "giver": "$akatsuki_village_messenger_bird$", "hook": "Orgs.ro_goal_done", "rorg": [o["name"], m["name"]]}
	var t = {}
	match String(o["goal"]):
		"Yasak parşömenleri toplamak":
			t = {"title": Lang.f("akatsuki_temple_raid", {"who": Lang.who(o)}), "brief": Lang.f("akatsuki_attacked_sealing_temple_near_village", {"who": Lang.who(o)}),
				"steps": [{"kind": "kill", "at": near, "enemy": "rogue", "n": 3, "camp": true, "boss": boss, "text": "$akatsuki_defeat_temple_raiders_organization_member$"},
					{"kind": "collect", "at": near, "item": "$missions_sealing_scroll$", "n": 3, "spread": 20, "text": "$akatsuki_gather_scattered_scrolls_3$"}]}
		"Daimyo'yu devirmek":
			t = {"title": Lang.f("akatsuki_assassination_envoy", {"who": Lang.who(o)}), "brief": Lang.f("akatsuki_daimyos_envoy_road_want_kill", {"who": Lang.who(o)}),
				"steps": [{"kind": "goto", "at": near, "r": 18.0, "name": "$akatsuki_envoys_caravan$", "text": "$akatsuki_catch_up_with_envoys_caravan$"},
					{"kind": "kill", "at": near, "enemy": "rogue", "n": 3, "boss": boss, "text": "$akatsuki_defeat_assassins_organization_member$"}]}
		"Paralı asker imparatorluğu kurmak":
			t = {"title": Lang.f("akatsuki_hired_army", {"who": Lang.who(o)}), "brief": Lang.f("akatsuki_massing_hired_army_at_village", {"who": Lang.who(o)}),
				"steps": [{"kind": "kill", "at": far, "enemy": "rogue", "n": 5, "camp": true, "boss": boss, "text": "$akatsuki_break_up_mercenary_camp$"}]}
		"Ölümsüzlük":
			t = {"title": Lang.f("akatsuki_missing_villagers", {"who": Lang.who(o)}), "brief": Lang.f("akatsuki_villagers_disappearing_kidnapping_them_for", {"who": Lang.who(o)}),
				"steps": [{"kind": "track", "from": near, "to": far, "text": "$akatsuki_follow_kidnappers_trail$"},
					{"kind": "kill", "at": far, "enemy": "rogue", "n": 3, "camp": true, "boss": boss, "text": "$akatsuki_raid_experiment_lair_defeat_organization$"}]}
		"Kayıp bir klanın intikamı":
			t = {"title": Lang.f("akatsuki_revenge_raid", {"who": Lang.who(o)}), "brief": Lang.f("akatsuki_have_moved_set_villages_outer", {"who": Lang.who(o)}),
				"steps": [{"kind": "defend", "at": Missions._spot(vid, 60, 160), "enemy": "rogue", "waves": [3, 4], "text": "$akatsuki_defend_outer_district$"},
					{"kind": "kill", "at": near, "enemy": "rogue", "n": 1, "boss": boss, "text": "$akatsuki_defeat_organization_member_leading_raid$"}]}
		_:
			t = {"title": Lang.f("akatsuki_host_hunt", {"who": Lang.who(o)}), "brief": Lang.f("akatsuki_after_jinchuriki_theyll_sell_beast", {"who": Lang.who(o)}),
				"steps": [{"kind": "goto", "at": far, "r": 20.0, "name": "$akatsuki_hosts_hiding_place$", "text": "$akatsuki_go_where_host_hiding$"},
					{"kind": "kill", "at": far, "enemy": "rogue", "n": 2, "boss": boss, "text": "$akatsuki_defeat_hunters_organization_member$"}]}
	return base.merged(t)


func ro_goal_done(m: Dictionary, ok: bool) -> void:
	if not ok or not m.has("rorg"):
		return
	_ro_member_down(String(m["rorg"][0]), String(m["rorg"][1]))


func _ro_member_down(org_name: String, member: String) -> void:
	for o in random_orgs():
		if o["name"] != org_name:
			continue
		if not member in o["dead"]:
			o["dead"].append(member)
		var rest = (o["members"] as Array).filter(func(x): return not String(x["name"]) in o["dead"] and not x["leader"])
		Hud.msg(Lang.f("akatsuki_one_has_fallen_members_left", {"who": Lang.who(o), "rest": rest.size()}), Color.html(o["accent"]))
		if rest.is_empty() and not o.get("base_open", false):
			o["base_open"] = true
			Hud.banner(String(o["name"]).to_upper(), "$akatsuki_its_members_have_fallen_location$", Color.html(o["accent"]))
			if int(p().get("rank", 0)) >= 3:
				get_tree().create_timer(2.0).timeout.connect(func(): _ro_base_offer(o))


func _ro_base_offer(o: Dictionary) -> void:
	var lead: Dictionary = o["members"][0]
	if String(lead["name"]) in o["dead"]:
		return
	var at = Missions._spot(["ame", "kusa", "taki", "oto"].filter(func(x): return not Game.village(x).is_empty()).pick_random(), 900, 1800)
	var lv = maxi(40, int(p().get("level", 1)) + 8)
	var job = {"title": Lang.f("akatsuki_leader_3", {"who": Lang.who(o)}), "rank": "S", "village": Progress.home(), "giver": "$akatsuki_village_messenger_bird$", "hook": "Orgs.ro_goal_done", "rorg": [o["name"], lead["name"]],
		"brief": Lang.f("akatsuki_organizations_leader_at_their_secret", {"speech": o["speech"], "who": Lang.who(lead), "goal": o["goal"]}),
		"steps": [{"kind": "goto", "at": at, "r": 25.0, "name": Lang.f("akatsuki_base", {"who": Lang.who(o)}), "text": "$akatsuki_go_organizations_secret_base$"},
			{"kind": "kill", "at": at, "enemy": "rogue", "n": 4, "camp": true, "boss": {"name": "%s «%s» — %s" % [lead["name"], lead["alias"], o["name"]], "hp": 6000.0 + lv * 80.0,
				"level": lv, "power": 3.6, "look": _ro_look(o, lead), "style": lead["style"], "rank": "S"}, "text": "$akatsuki_defeat_organizations_leader$"}]}
	var opts = [{"label": "$akatsuki_go_base$", "cb": func(): Missions.accept(job)}, {"label": "$progress_not_now$", "cb": func(): o["base_open"] = false}]
	if not Missions.active().is_empty():
		opts = [{"label": "$akatsuki_finish_current_mission_first_word$", "cb": func(): o["base_open"] = false}]
	Hud.dialog("$akatsuki_village_messenger_bird$", job["brief"], opts)


## Ara sıra köyden örgüt haberi (Güç 18+, en az Chūnin — A-rank işi genine verilmez; lider baskını S-rank: Jōnin)
func _ro_job_tick(dt: float) -> void:
	if int(p().get("level", 1)) < 18 or int(p().get("rank", 0)) < 2 or is_rogue() or not Missions.active().is_empty() or Game.player == null:
		return
	_ro_job_t -= dt
	if _ro_job_t > 0.0:
		return
	_ro_job_t = 900.0
	var orgs = random_orgs().filter(func(o): return not String(o["members"][0]["name"]) in o["dead"])
	if orgs.is_empty():
		return
	var o: Dictionary = orgs.pick_random()
	if o.get("base_open", false):
		if int(p().get("rank", 0)) >= 3:
			_ro_base_offer(o)
		return
	var job = ro_goal_job(o)
	if job.is_empty():
		return
	Hud.dialog("$akatsuki_village_messenger_bird$", Lang.f("akatsuki_sealed_note_its_leg", {"title": job["title"], "brief": job["brief"]}), [
		{"label": "$akatsuki_take_mission$", "cb": func(): Missions.accept(job)}, {"label": "$akatsuki_not_now$", "cb": func(): pass}])
