extends RefCounted
## Oyuncunun klanı (2026-12-25): klan kurma, var olan klanın başına geçme, klan yönetimi, Kage'nin huzuru ve istekleri.
## Yeni bir klan sistemi değil: kişiler ClanFolk, bağlılık / konsey / darbe ClanPolitics kayıtlarında kalır; burası oyuncunun koltuğu.
##  · Klansız chūnin Kage'nin izniyle kendi klanını kurar (ad, arma, renk oyuncudan); iki hane ona katılır.
##  · Klanlı jōnin, klan içindeki sözü yeterse başa geçer: büyükler karar verir ya da şimdiki başla düello. Eski baş vekil olur.
##  · Baş: aidat, kasa, üyeyi işe gönderme, yetiştirme, yeni hane, toplantı. İşe giden gerçek kişidir: köyde görünmez, ölebilir.
##  · Kage başlardan vergi, asker, iş, barış ister; kabul de red de bağlılığı değiştirir. NPC klanlarına da aynı emirler gider (npc_order).
## Kayıt: profile["own_clan"] = {name, crest, col, vid, n}; ["clan_lead"] = {c, vid, cash, due, jobs, req, req_at, ...}; ["clan_say"][klan]
const OWN := "own_klan"
const COST := 20000
const SEASON := 600.0        # Aging.YEAR / 4
const SAY_HEAD := 40
const DUES := [0, 20, 40, 80]
const JOBS := {"D": {"n": 2, "need": 30.0, "t": 150.0, "pay": 600, "risk": 0.0}, "C": {"n": 3, "need": 90.0, "t": 240.0, "pay": 1600, "risk": 0.04},
	"B": {"n": 3, "need": 240.0, "t": 360.0, "pay": 4200, "risk": 0.12}}
const CRESTS := ["$clans_three_leaves$", "$clans_mountain_moon$", "$clans_twin_waves$", "$clans_bell$", "$clans_broken_ring$", "$clans_seed$", "$clans_ladder$", "$clans_wing$",
	"$clans_moon_talon$", "$clans_thorn_bloom$", "$clans_reed_gate$", "$clans_twin_currents$", "$clans_ember_moth$", "$clans_broken_flint$", "$clans_rain_lily$", "$clans_gale_hook$", "$clans_night_watch$", "$clans_frost_pass$", "$clans_twin_barbs$", "$clans_iron_knot$", "$clans_sunken_sun$", "$clans_split_quill$", "$clans_heartfire$", "$clans_stone_bell$", "$clans_briar_crown$", "$clans_rift_fang$", "$clans_needle_rain$", "$clans_forktail$", "$clans_dragon$", "$clans_phoenix$", "$clans_griffon$",
	"$clans_dawn_heron$", "$clans_reef_crab$", "$clans_tide_ray$", "$clans_dusk_bat$", "$clans_viper$", "$clans_wind_bamboo$", "$clans_winter_pine$", "$clans_foam_break$", "$clans_storm_bolt$", "$clans_ice_shelf$", "$clans_star_kunai$", "$clans_iron_link$", "$clans_gale_bow$", "$clans_hook_blade$", "$clans_war_helm$", "$clans_ink_scroll$", "$clans_paper_lantern$", "$clans_sun_shard$", "$clans_mist_iris$", "$clans_echo_drum$", "$clans_river_turtle$", "$clans_red_thorns$", "$clans_rain_parasol$", "$clans_sky_carp$", "Oni", "Kraken", "Pegasus"]   # son 50 arma: oyuncu XenoGilly çizdi
const COLS := [["$clans_brick$", Color(0.72, 0.3, 0.2)], ["$clans_indigo$", Color(0.22, 0.32, 0.58)], ["$clans_pine$", Color(0.2, 0.44, 0.32)], ["$clans_mustard$", Color(0.8, 0.62, 0.22)],
	["$clans_plum$", Color(0.45, 0.24, 0.42)], ["$akatsuki_ash$", Color(0.5, 0.5, 0.52)], ["$clans_turquoise$", Color(0.2, 0.58, 0.58)], ["$menus_snow$", Color(0.9, 0.9, 0.88)]]
static var form := false     # Kage izin verdi: Tab > Klan'da kuruluş sayfası açık
static var _f := {"name": "", "crest": 0, "col": 0}
static var _rank := 0
static var _yetis := ""   # klan ekranında yetiştirilmek üzere seçili üye
static var _t := 3.0
static var _pt := 60.0


static func T(s: String) -> String:
	return LazyFx.g("Lang").t(s)


static func CP():
	return LazyFx.g("ClanPolitics")


static func CF():
	return LazyFx.g("ClanFolk")


# ------------------------------------------------------------------ kimlik
static func own() -> Dictionary:
	return Game.profile.get("own_clan", {})


static func own_in(vid: String) -> bool:
	return String(own().get("vid", "")) == vid and vid != ""


static func mine() -> String:
	if Game.profile.is_empty() or Orgs.is_rogue():
		return ""
	var vid: String = Progress.home()
	if own_in(vid):
		return OWN
	var c := String(Game.profile.get("clan", ""))
	return c if c in CP().clans_of(vid) else ""


static func lead() -> Dictionary:
	return Game.profile.get("clan_lead", {})


static func leads(vid: String, c: String) -> bool:
	return c != "" and String(lead().get("c", "")) == c and String(lead().get("vid", "")) == vid and mine() == c and Progress.home() == vid


static func is_head() -> bool:
	return leads(Progress.home(), mine())


static func say(c: String) -> int:
	return int((Game.profile.get("clan_say", {}) as Dictionary).get(c, 0))


static func say_add(c: String, n: int) -> void:
	if not Game.profile.has("clan_say"):
		Game.profile["clan_say"] = {}
	Game.profile["clan_say"][c] = clampi(say(c) + n, 0, 100)


## Konuşmadan klan sayfasına geçiş (oyun durur, menü oyuncunun açtığı gibi açılır)
static func _page() -> void:
	var m = Game.get_tree().current_scene
	if m == null or not m.has_method("_toggle_panel"):
		return
	Hud.close_dialog()
	if Game.paused:
		Menus.ninja_menu(m, "clan")
	else:
		m._toggle_panel(func(): Menus.ninja_menu(m, "clan"))


static func color() -> Color:
	return COLS[clampi(int(own().get("col", 0)), 0, COLS.size() - 1)][1]


static func crest(i: int) -> Texture2D:
	return load("res://assets/ui/crests/crest_%d.png" % clampi(i, 0, CRESTS.size() - 1))


# ------------------------------------------------------------------ kuruluş
static func found_why() -> String:
	if mine() != "":
		return T("$clans_already_have_clan$")
	if int(Game.profile.get("rank", 0)) < 2:
		return T("$clans_must_least_chunin_found_clan$")
	if int((Game.profile.get("rep", {}) as Dictionary).get(Progress.home(), 0)) < 20:
		return T("$clans_village_doesnt_know_well_enough_yet$")
	if int(Game.profile.get("ryo", 0)) < COST:
		return T("$clans_founding_houses_registration_cost_20_000$")
	return ""


static func found(nm: String, cr: int, co: int) -> String:
	var why := found_why()
	if why != "":
		return why
	nm = nm.strip_edges()
	if nm.length() < 2:
		return T("$clans_write_name_clan$")
	for c in Data.clans:
		if ClanWorld.clan_name(String(c)).to_lower() == nm.to_lower():
			return T("$clans_clan_name_already_exists$")
	var vid: String = Progress.home()
	Progress.add_ryo(-COST)
	Game.profile["own_clan"] = {"name": nm, "crest": cr, "col": co, "vid": vid, "n": 9}
	var r: Dictionary = CF().rec(vid, OWN)
	_houses(vid, r, 2)
	CP().rec(vid, OWN)["rel"] = 25
	form = false
	_seat(vid, OWN)
	Game.profile["clan_say"][OWN] = 70
	_group(vid)
	LazyFx.g("Journal").add(Lang.tf("clans_founded_clan", {"x": nm}), "milestone")
	Hud.banner(T("$clans_clan_founded$"), Lang.tf("clans_clan_now_village_records_first_two", {"x": nm}), Color(0.95, 0.82, 0.5))
	Game.save_soon()
	return ""


## Koltuğa oturma (kurucu ya da yeni baş)
static func _seat(vid: String, c: String) -> void:
	Game.profile["clan_lead"] = {"c": c, "vid": vid, "cash": 0, "due": Aging.clock() + SEASON, "jobs": [], "req": {}, "req_at": Aging.clock() + 180.0}
	if not Game.profile.has("clan_say"):
		Game.profile["clan_say"] = {}


## Yeni klanın evleri: köyde en çok evi olan birimden devralınır (kayıtta kalıcı; öbür mahalleler yerinden oynamaz)
static func _houses(vid: String, r: Dictionary, k: int) -> void:
	var best := ""
	var bn := 1
	for c in CF().clans(vid):
		if c == OWN:
			continue
		var n: int = CF().clan_doors(vid, c).size() + (1000 if CF().is_fam(c) else 0)
		if n > bn and CF().clan_doors(vid, c).size() > k:
			bn = n
			best = c
	if best == "":
		return
	var rn: Dictionary = CF().rec(vid, best)
	if not r.has("xd"):
		r["xd"] = []
	if not rn.has("ld"):
		rn["ld"] = {}
	var ds: Array = CF().clan_doors(vid, best)
	for q in ds.slice(ds.size() - k):
		r["xd"].append([q.x, q.y, q.z])
		rn["ld"]["%d_%d" % [roundi(q.x), roundi(q.z)]] = true


## Köy açıkken kurulan klanın sakinleri hemen görünür (mahalle grupları köye girişte bir kez kurulur)
static func _group(vid: String) -> void:
	if ClanWorld._groups.has(vid):
		var v: Dictionary = Game.village(vid)
		ClanWorld._groups[vid].append({"clan": OWN, "vid": vid, "spots": ClanWorld._resident_spots(v, OWN, 3), "nodes": []})


# ------------------------------------------------------------------ başa geçme
static func head_why(c: String) -> String:
	if int(Game.profile.get("rank", 0)) < 3:
		return T("$clans_clan_wants_least_jonin_head_earn$")
	if say(c) < SAY_HEAD:
		return Lang.tf("clans_word_doesnt_carry_weight_clan_yet", {"n": say(c), "n2": SAY_HEAD})
	return ""


static func become(vid: String, c: String) -> void:
	_seat(vid, c)
	LazyFx.g("Journal").add(Lang.tf("clans_became_head_clan", {"clan": CP().cn(c)}), "milestone")
	Hud.banner(T("$clans_clan_head$"), Lang.tf("clans_clan_now_follows_word_former_head", {"clan": CP().cn(c)}), Color(0.95, 0.82, 0.5))
	Game.save_soon()


## Büyüklerin oyu: klandaki söz + güç farkı; büyük yoksa yetişkinler
static func vote(vid: String, c: String) -> Array:
	var h: Dictionary = CF().head(vid, c)
	var hl: float = float(CF().level_of(h)) if not h.is_empty() else 40.0
	var k: float = 0.2 + say(c) / 160.0 + clampf((float(Game.profile.get("level", 1)) - hl) / 200.0, -0.2, 0.25)
	var el: Array = CF().members(vid, c).filter(func(p): return p.get("el", false))
	var n: int = maxi(3, el.size())
	var yes := 0
	for i in n:
		if randf() < k:
			yes += 1
	return [yes, n]


static func _ask_head(r: Node, vid: String, c: String) -> void:
	var why := head_why(c)
	var who := String(r.display)
	if why != "":
		Hud.dialog(who, why, [])
		return
	Hud.dialog(who, T("$clans_so_have_eye_seat_good_clans$"), [
		{"label": T("$clans_let_elders_decide$"), "cb": func():
			var s: Dictionary = CP().rec(vid, c)
			if Aging.clock() < float(s.get("vote_at", 0.0)):
				Hud.dialog(who, T("$clans_elders_have_already_met_once_season$"), [])
				return
			s["vote_at"] = Aging.clock() + SEASON
			var v := vote(vid, c)
			if int(v[0]) * 2 > int(v[1]):
				Hud.dialog(who, Lang.tf("clans_votes_counted_elders_said_name_clan", {"n": v[1], "n2": v[0]}), [])
				become(vid, c)
			else:
				say_add(c, -5)
				Hud.dialog(who, Lang.tf("clans_votes_counted_elders_only_wanted_isnt", {"n": v[1], "n2": v[0]}), [])},
		{"label": T("$clans_ill_prove_duel$"), "cb": func(): _challenge(r, vid, c)},
		{"label": T("$akatsuki_not_now$"), "cb": func(): pass}])


static func _challenge(r: Node, vid: String, c: String) -> void:
	if not is_instance_valid(r):
		return
	var h: Dictionary = CF().head(vid, c)
	r._duel(maxi(60, CF().level_of(h) if not h.is_empty() else 60), func(won: bool):
		if won:
			become(vid, c)
		else:
			say_add(c, -10)
			Hud.msg(T("$clans_lost_front_clan_word_carries_little$"), Color(1, 0.6, 0.5), 4.0))


## Kendi klanından biriyle konuşma (ClanResident.talk ekler)
static func folk_opts(r: Node) -> Array:
	if not r.has_meta("clan_folk"):
		return []
	var cf: Array = r.get_meta("clan_folk")
	var vid := String(cf[0])
	var c := String(cf[1])
	if c != mine() or vid != Progress.home() or c == "":
		return []
	var p: Dictionary = CF().rec(vid, c).get("m", {}).get(String(cf[2]), {})
	if p.is_empty() or CF().years(p) < 16.0:
		return []
	var ag := []
	if p.get("hd", false):
		ag = LazyFx.g("AnbuGizli").bas_secenek(r, vid, c)
	if is_head():
		if p.get("hd", false):
			return ag + [{"label": T("$clans_lets_talk_clan_business$"), "cb": func(): _page()}]
		return []
	var out := ag
	if p.get("hd", false):
		out.append({"label": T("$clans_want_become_head_clan$"), "cb": func(): _ask_head(r, vid, c)})
	if p.get("hd", false) or p.get("el", false):
		out.append({"label": T("$clans_there_any_work_can_do_clan$"), "cb": func(): _errand(String(r.display), vid, c)})
	return out


# ------------------------------------------------------------------ görevler (klan işi / Kage'nin istediği iş)
const ERRANDS := [
	{"t": "$clans_storehouse_road$", "b": "$clans_clans_winter_rice_goes_missing_same$", "k": "kill", "n": 3, "x": "$clans_scatter_bandits_holding_road_3$"},
	{"t": "$clans_old_boundary_stones$", "b": "$clans_lanterns_mark_clans_old_land_have$", "k": "lamp", "n": 3, "x": "$clans_light_boundary_lanterns_3$"},
	{"t": "$clans_medicine_cabinet$", "b": "$clans_clans_medicine_cabinet_empty_elders_too$", "k": "herb", "n": 6, "x": "$clans_gather_herbs_medicine_cabinet_6$"}]
const ORDERS := [
	{"t": "$clans_silent_outpost$", "b": "$clans_there_has_no_word_small_border$", "k": "kill", "n": 4, "x": "$clans_scatter_gang_raided_outpost_4$"},
	{"t": "$clans_half_finished_bridge$", "b": "$clans_craftsmen_repairing_bridge_ran_away_people$", "k": "plank", "n": 4, "x": "$clans_nail_down_bridges_missing_planks_4$"}]


static func _step(e: Dictionary, vid: String) -> Dictionary:
	var at = Missions._spot(vid, 160, 460)
	if String(e["k"]) == "kill":
		return {"kind": "kill", "at": at, "enemy": "bandit", "n": int(e["n"]), "camp": true, "text": e["x"]}
	var s := {"kind": "collect" if String(e["k"]) == "herb" else "points", "at": at, "n": int(e["n"]), "spread": 12, "work": e["k"],
		"label": {"lamp": "$missions_f_light_lantern$", "herb": "$clans_gather_herbs$", "plank": "$clans_nail_plank$"}[String(e["k"])], "text": e["x"]}
	if String(e["k"]) == "herb":
		s["item"] = "herb"
	return s


static func _errand(who: String, vid: String, c: String) -> void:
	if not Missions.active().is_empty():
		Hud.dialog(who, T("$clans_finish_work_have_then_well_talk$"), [])
		return
	var r: Dictionary = CP().rec(vid, c)
	if Aging.clock() < float(r.get("errand_at", 0.0)):
		Hud.dialog(who, T("$clans_all_well_now_stop_again_few$"), [])
		return
	var e: Dictionary = ERRANDS[int(r.get("errand_i", 0)) % ERRANDS.size()]
	Hud.dialog(who, T(String(e["b"])), [
		{"label": T("$clans_ill_take_care$"), "cb": func():
			r["errand_i"] = int(r.get("errand_i", 0)) + 1
			r["errand_at"] = Aging.clock() + 150.0
			Missions.accept({"title": e["t"], "rank": "C", "village": vid, "giver": who, "brief": e["b"], "hook": "ClanLead.done", "cl": ["say", vid, c], "steps": [_step(e, vid)]})},
		{"label": T("$akatsuki_not_now$"), "cb": func(): pass}])


static func done(m: Dictionary, ok: bool) -> void:
	var a: Array = m.get("cl", [])
	if a.size() < 3:
		return
	var vid := String(a[1])
	var c := String(a[2])
	if String(a[0]) == "say":
		say_add(c, 12 if ok else -4)
		if ok:
			CP().change(vid, c, 2)
			Hud.msg(Lang.tf("kage_word_carries_more_weight_clan_100", {"clan": CP().cn(c), "n": say(c)}), Color(0.7, 0.95, 0.7), 4.0)
		return
	CP().change(vid, c, 14 if ok else -8)
	if ok:
		say_add(c, 5)
		Hud.msg(T("$clans_fulfilled_kages_request_14_loyalty$"), Color(0.7, 0.95, 0.7), 4.0)


# ------------------------------------------------------------------ yönetim
static func ninjas_free(vid: String, c: String) -> Array:
	return CF().ninjas(vid, c).filter(func(p): return float(p.get("away", 0.0)) <= Aging.clock() and int(p["r"]) > 0)


static func dues(vid: String, c: String) -> int:
	var s := 0
	for p in CF().ninjas(vid, c):
		s += int(DUES[clampi(int(p["r"]), 0, 3)])
	return s


static func _team(vid: String, c: String, rank: String) -> Array:
	var fr := ninjas_free(vid, c)
	fr.sort_custom(func(a, b): return int(a["r"]) < int(b["r"]) if rank == "D" else int(a["r"]) > int(b["r"]))
	return fr.slice(0, int(JOBS[rank]["n"]))


static func chance(team: Array, rank: String) -> float:
	var s := 0.0
	for p in team:
		s += float(CF().RANK_LV[int(p["r"])])
	return clampf(0.3 + 0.55 * s / float(JOBS[rank]["need"]), 0.1, 0.95)


static func send(vid: String, c: String, rank: String) -> String:
	var tm := _team(vid, c, rank)
	if tm.size() < int(JOBS[rank]["n"]):
		return T("$clans_dont_have_enough_free_ninja_village$")
	var end: float = Aging.clock() + float(JOBS[rank]["t"])
	for p in tm:
		p["away"] = end
	lead()["jobs"].append({"k": "is", "rank": rank, "ids": tm.map(func(p): return String(p["id"])), "end": end, "p": chance(tm, rank)})
	return Lang.tf("clans_set_out", {"return": ", ".join(tm.map(func(p): return String(p["g"])))})


## "Üye yetiştir"in şu anki hâli: kim yetişir, kaça; olmuyorsa neden ve ne zaman (düğmenin altında durur)
static func raise_state(vid: String, c: String) -> String:
	var l := lead()
	var gun := Aging.YEAR / 365.0
	if Aging.clock() < float(l.get("raise_at", 0.0)):
		return Lang.tf("clans_training_already_trained_someone_season_can", {"days": maxi(1, int(ceil((float(l["raise_at"]) - Aging.clock()) / gun)))})
	var yakin := {}
	var kalan := INF
	for q in [[1, 14.0, 1500], [2, 19.0, 6000]]:
		for p in ninjas_free(vid, c):
			if int(p["r"]) != int(q[0]):
				continue
			var eksik: float = float(q[1]) - CF().years(p)
			if eksik <= 0.0:
				var ne: String = T("chūnin") if int(q[0]) == 1 else T("jōnin")
				if int(l["cash"]) < int(q[2]):
					return Lang.tf("clans_training_ready_become_treasury_needs_ryo", {"x": CF().pname(p, c), "x2": ne, "n": int(q[2])})
				return Lang.tf("clans_training_ready_become_ryo", {"x": CF().pname(p, c), "x2": ne, "n": int(q[2])})
			if eksik < kalan:
				kalan = eksik
				yakin = p
	if yakin.is_empty():
		return T("$clans_training_no_free_genin_chunin_jonin$")
	return Lang.tf("clans_training_nobody_ready_genin_can_trained", {"yakin": CF().pname(yakin, c), "n": int(CF().years(yakin))})


## Şu an yetişebilecek üyeler: [kişi, yeni rütbe, ücret]
static func raisable(vid: String, c: String) -> Array:
	var out := []
	for q in [[1, 14.0, 1500], [2, 19.0, 6000]]:
		for p in ninjas_free(vid, c):
			if int(p["r"]) == int(q[0]) and CF().years(p) >= float(q[1]):
				out.append([p, int(q[0]) + 1, int(q[2])])
	return out


## Seçilen üyeyi (kayıt numarası) bir rütbe yükseltir
static func raise(vid: String, c: String, id: String) -> String:
	var l := lead()
	if Aging.clock() < float(l.get("raise_at", 0.0)):
		return T("$clans_have_already_trained_member_season$")
	for x in raisable(vid, c):
		if String(x[0]["id"]) != id:
			continue
		if int(l["cash"]) < int(x[2]):
			return Lang.tf("clans_treasury_needs_ryo", {"n": int(x[2])})
		l["cash"] = int(l["cash"]) - int(x[2])
		l["raise_at"] = Aging.clock() + SEASON
		x[0]["r"] = int(x[1])
		say_add(c, 3)
		return Lang.tf("clans_now", {"x": CF().pname(x[0], c), "x2": T("chūnin") if int(x[1]) == 2 else T("jōnin")})
	return T("$clans_there_no_member_train_right_now$")


static func household(vid: String, c: String) -> String:
	var l := lead()
	if Aging.clock() < float(l.get("house_at", 0.0)):
		return T("$clans_newcomers_still_settling_check_again_next$")
	var r: Dictionary = CF().rec(vid, c)
	var alive := {}
	for p in CF().members(vid, c):
		alive[int(p["h"])] = true
	var ev: int = CF().clan_doors(vid, c).size()
	if ev > 0 and alive.size() >= ev * 3:
		return T("$clans_there_no_room_left_district_ask$")
	if int(l["cash"]) < 3000:
		return Lang.tf("clans_treasury_needs_ryo", {"n": 3000})
	l["cash"] = int(l["cash"]) - 3000
	l["house_at"] = Aging.clock() + SEASON * 0.5
	var rng := RandomNumberGenerator.new()
	var h := int(r["h"])
	r["h"] = h + 1
	var y := rng.randf_range(22.0, 38.0)
	var a: Dictionary = CF()._new(r, rng, c, h, y + 1.0, false, {})
	var b: Dictionary = CF()._new(r, rng, c, h, y, true, {})
	a["s"] = b["id"]
	b["s"] = a["id"]
	if rng.randf() < 0.6:
		CF()._new(r, rng, c, h, rng.randf_range(1.0, y - 19.0), rng.randf() < 0.5, {})["p"] = [String(a["id"]), String(b["id"])]
	return Lang.tf("clans_joined_clan", {"x": String(a["g"]), "x2": String(b["g"])})


static func gather(vid: String, c: String) -> String:
	var l := lead()
	if Aging.clock() < float(l.get("gather_at", 0.0)):
		return T("$clans_seasons_gathering_has_already_held$")
	if int(l["cash"]) < 1000:
		return Lang.tf("clans_treasury_needs_ryo", {"n": 1000})
	l["cash"] = int(l["cash"]) - 1000
	l["gather_at"] = Aging.clock() + SEASON
	say_add(c, 12)
	return T("$clans_all_households_sat_down_same_table$")


static func cash(n: int) -> String:
	var l := lead()
	if n > 0:
		if int(Game.profile.get("ryo", 0)) < n:
			return T("$combat_not_enough_ryo$")
		Progress.add_ryo(-n)
		l["cash"] = int(l["cash"]) + n
		return Lang.tf("clans_put_ryo_into_treasury", {"n": n})
	if int(l["cash"]) < -n:
		return T("$clans_there_isnt_much_money_treasury$")
	l["cash"] = int(l["cash"]) + n
	Progress.add_ryo(-n)
	say_add(mine(), -4)
	return Lang.tf("clans_took_ryo_treasury_elders_looked_ledger", {"n": -n})


# ------------------------------------------------------------------ zaman
static func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or Game.profile.is_empty() or Game.player == null or lead().is_empty() or not WorldPeople.data().get("init", false):
		return
	_t = 3.0
	if not is_head():
		return
	var l := lead()
	var vid := String(l["vid"])
	var c := String(l["c"])
	var now: float = Aging.clock()
	if not vid in Kage.GREAT:   # küçük köyde klan siyaseti dönmüyor: yalnız bu klan için döner
		_pt -= 3.0
		if _pt <= 0.0:
			_pt = float(CP().TICK)
			CP()._clan_tick(vid, c)
	if now >= float(l["due"]):
		l["due"] = now + SEASON
		var g := dues(vid, c)
		l["cash"] = int(l["cash"]) + g
		Hud.msg(Lang.tf("clans_clans_dues_collected_ryo", {"clan": CP().cn(c), "n": g}), Color(0.95, 0.88, 0.7), 4.0)
	for j in (l["jobs"] as Array).duplicate():
		if now >= float(j["end"]):
			l["jobs"].erase(j)
			_back(vid, c, j)
	if c != OWN and say(c) <= 0:
		Game.profile.erase("clan_lead")
		Hud.banner(T("$clans_clan_chose_new_head$"), T("$clans_elders_no_longer_listen_former_head$"), Color(1, 0.6, 0.5))
		return
	if Kage.is_kage() or Game.has_meta("time_skip"):   # zaman atlama: cevap veremeyeceğin istek gelmez
		return
	var q: Dictionary = l.get("req", {})
	if q.is_empty():
		if now >= float(l["req_at"]):
			l["req"] = _new_req(vid, c)
	elif now >= float(q["until"]):
		l["req"] = {}
		l["req_at"] = now + SEASON * 0.6
		CP().change(vid, c, -8)
		Hud.msg(T("$clans_left_kages_request_unanswered_8_loyalty$"), Color(1, 0.6, 0.5), 4.0)
	elif not q.get("told", false) and not Missions.quiet() and not Hud.dialog_open() and Game.now() > float(Game.player.fight_until):
		if LazyFx.g("VillageFall").vid_at(Game.player.global_position, 1.0) == vid and not (Interiors.inst != null and Interiors.inst.inside != ""):
			q["told"] = true
			LazyFx.g("ClanIssues").messenger(vid, c, Lang.tf("clans_youre_head_clan_arent_kage_calling", {"clan": CP().cn(c)}), true)


static func _back(vid: String, c: String, j: Dictionary) -> void:
	var m: Dictionary = CF().rec(vid, c)["m"]
	var lost := []
	var risk: float = 0.08 if String(j["k"]) == "sinir" else float(JOBS[String(j["rank"])]["risk"])
	for id in j["ids"]:
		if not m.has(id) or m[id].get("d", false):
			continue
		m[id].erase("away")
		if randf() < risk:
			lost.append(CF().pname(m[id], c))
			CF().kill_one(vid, c, m[id], "$clans_died_mission$")
	if not lost.is_empty():
		say_add(c, -6 * lost.size())
		LazyFx.g("Journal").add(Lang.tf("clans_did_not_return_mission", {"lost": ", ".join(lost)}), "milestone")
	var dead: String = (" " + Lang.tf("clans_did_not_return_mission", {"lost": ", ".join(lost)})) if not lost.is_empty() else ""
	if String(j["k"]) == "sinir":
		CP().change(vid, c, 6)
		Hud.msg(T("$clans_ninja_sent_border_finished_their_watch$") + dead, Color(0.95, 0.88, 0.7), 5.0)
	elif randf() < float(j["p"]):
		lead()["cash"] = int(lead()["cash"]) + int(JOBS[String(j["rank"])]["pay"])
		CP().change(vid, c, 1)
		Hud.msg(Lang.tf("clans_clans_rank_job_done_ryo_treasury", {"rank": String(j["rank"]), "ryo": int(JOBS[String(j["rank"])]["pay"])}) + dead, Color(0.7, 0.95, 0.7), 5.0)
	else:
		Hud.msg(Lang.tf("clans_clans_rank_job_failed", {"rank": String(j["rank"])}) + dead, Color(1, 0.6, 0.5), 5.0)


# ------------------------------------------------------------------ Kage'nin huzuru
static func _new_req(vid: String, c: String) -> Dictionary:
	var ks := ["vergi", "is"]
	if ninjas_free(vid, c).size() >= 3:
		ks.append("asker")
	var foe := _foe(vid, c)
	if foe != "":
		ks.append("baris")
	var last := String(lead().get("last", ""))
	if ks.size() > 1:
		ks.erase(last)
	var k: String = ks.pick_random()
	lead()["last"] = k
	var n: int = CF().ninjas(vid, c).size()
	return {"k": k, "until": Aging.clock() + SEASON, "told": false, "n": {"vergi": 300 + 25 * n, "asker": clampi(int(n / 4.0), 1, 6), "is": randi() % ORDERS.size(), "baris": 0}[k], "foe": foe}


static func _foe(vid: String, c: String) -> String:
	var out := ""
	var low := 0
	for o in CP().clans_of(vid):
		if o != c and int(CP().tie(vid, c, o)) < low:
			low = int(CP().tie(vid, c, o))
			out = o
	return out


## Kage'nin makamındaki seçenekler (Progress._mission_board)
static func kage_opts(it: Dictionary) -> Array:
	if Kage.is_kage() or Orgs.is_rogue():
		return []
	if is_head():
		return [{"label": T("$clans_come_before_clan$") + (" (!)" if not (lead().get("req", {}) as Dictionary).is_empty() else ""), "cb": func(): audience(it)}]
	if mine() == "" and int(Game.profile.get("rank", 0)) >= 1:
		return [{"label": T("$clans_want_found_own_clan$"), "cb": func(): _ask_found(it)}]
	return []


static func _who(it: Dictionary) -> String:
	return String(it.get("giver", Kage.kage_name(Progress.home())))


static func _ask_found(it: Dictionary) -> void:
	var why := found_why()
	if why != "":
		Hud.dialog(_who(it), why, [])
		return
	Hud.dialog(_who(it), T("$clans_new_clan_either_new_burden_villages$"), [
		{"label": T("$clans_let_write_name_crest$"), "cb": func():
			form = true
			_page()},
		{"label": T("$family_let_me_think_little_more$"), "cb": func(): pass}])


static func audience(it: Dictionary) -> void:
	var vid: String = Progress.home()
	var c := mine()
	var l := lead()
	var who := _who(it)
	var q: Dictionary = l.get("req", {})
	if not q.is_empty():
		var txt: String = {"vergi": Lang.tf("clans_village_walls_need_repairs_expect_contribution", {"n": int(q["n"])}),
			"asker": Lang.tf("clans_border_watch_has_grown_thin_want", {"n": int(q["n"])}),
			"is": T(String(ORDERS[int(q["n"]) % ORDERS.size()]["b"])),
			"baris": Lang.tf("clans_clan_clan_bad_terms_two_clans", {"clan": CP().cn(String(q["foe"]))})}[String(q["k"])]
		Hud.dialog(who, txt, [
			{"label": T("$progress_i_accept$"), "cb": func(): Hud.dialog(who, accept(vid, c), [])},
			{"label": T("$clans_clan_will_not_do$"), "cb": func(): Hud.dialog(who, refuse(vid, c), [])},
			{"label": T("$family_let_me_think_little_more$"), "cb": func(): pass}])
		return
	var rel := int(CP().rec(vid, c)["rel"])
	var hi: String = T("$clans_clan_one_pillars_village_tell_what$") if rel >= 40 else (T("$clans_im_listening_keep_short$") if rel >= 0 else T("$clans_know_how_angry_clan_came_anyway$"))
	var op := [{"label": T("$clans_want_stipend_clan$"), "cb": func(): Hud.dialog(who, ask(vid, c, "odenek"), [])}]
	if vid in Kage.GREAT:   # konsey yalnız büyük köylerde toplanır
		op.append({"label": T("$clans_want_seat_council$"), "cb": func(): Hud.dialog(who, ask(vid, c, "koltuk"), [])})
	op.append({"label": T("$clans_want_new_houses_district$"), "cb": func(): Hud.dialog(who, ask(vid, c, "ev"), [])})
	op.append({"label": T("$clans_only_came_pay_respects$"), "cb": func(): pass})
	Hud.dialog(who, hi, op)


static func _req_end() -> void:
	lead()["req"] = {}
	lead()["req_at"] = Aging.clock() + SEASON * randf_range(0.5, 0.9)


static func accept(vid: String, c: String) -> String:
	var l := lead()
	var q: Dictionary = l["req"]
	match String(q["k"]):
		"vergi":
			if int(l["cash"]) < int(q["n"]):
				return T("$clans_dont_have_much_treasury_come_back$")
			l["cash"] = int(l["cash"]) - int(q["n"])
			CP().change(vid, c, 9)
		"asker":
			var fr := ninjas_free(vid, c)
			fr.sort_custom(func(a, b): return int(a["r"]) > int(b["r"]))
			if fr.size() < int(q["n"]):
				return T("$clans_clan_doesnt_have_many_free_ninja$")
			var end: float = Aging.clock() + SEASON
			var tm := fr.slice(0, int(q["n"]))
			for p in tm:
				p["away"] = end
			l["jobs"].append({"k": "sinir", "rank": "C", "ids": tm.map(func(p): return String(p["id"])), "end": end, "p": 1.0})
			CP().change(vid, c, 8)
		"is":
			if not Missions.active().is_empty():
				return T("$clans_finish_work_have_then_well_talk$")
			var e: Dictionary = ORDERS[int(q["n"]) % ORDERS.size()]
			Missions.accept({"title": e["t"], "rank": "B", "village": vid, "giver": Kage.kage_name(vid), "brief": e["b"], "hook": "ClanLead.done", "cl": ["kage", vid, c], "steps": [_step(e, vid)]})
		"baris":
			if int(l["cash"]) < 1500:
				return T("$clans_dont_have_much_treasury_come_back$")
			l["cash"] = int(l["cash"]) - 1500
			CP().tie_add(vid, c, String(q["foe"]), 25)
			CP().change(vid, c, 7)
	_req_end()
	return T("$clans_village_wont_forget$")


static func refuse(vid: String, c: String) -> String:
	_req_end()
	CP().change(vid, c, -12)
	say_add(c, 3)
	return T("$clans_ive_noted_honesty_clans_name_went$")


static func ask(vid: String, c: String, k: String) -> String:
	var l := lead()
	var r: Dictionary = CP().rec(vid, c)
	if Aging.clock() < float(l.get("ask_at", 0.0)):
		return T("$clans_ive_already_heard_one_request_season$")
	var rel := int(r["rel"])
	match k:
		"odenek":
			if rel < 10:
				return T("$clans_cant_open_treasury_clan_turns_back$")
			l["cash"] = int(l["cash"]) + 3000
			l["ask_at"] = Aging.clock() + SEASON
			return T("$clans_ive_set_aside_3_000_ryo$")
		"koltuk":
			if r.get("seat", false):
				return T("$clans_clan_already_has_seat$")
			if rel < 25:
				return T("$clans_council_table_those_trust_clan_isnt$")
			var t: String = CP().toggle_seat(vid, c)
			if r.get("seat", false):
				l["ask_at"] = Aging.clock() + SEASON
			return T(t) if not r.get("seat", false) else T("$clans_seat_belongs_clan_what_said_there$")
	if rel < 15:
		return T("$clans_cant_open_treasury_clan_turns_back$")
	var got: Array = CF().extend_district(vid, c, 2)
	if got.is_empty() or int(got[1]) == 0:
		return T("$clans_there_no_empty_houses_village_right$")
	l["ask_at"] = Aging.clock() + SEASON
	CP().tie_add(vid, c, String(got[0]), -10)
	return Lang.tf("clans_houses_now_part_district_family_wasnt", {"n": int(got[1]), "clan": CP().cn(String(got[0]))})


## Yapay zekâ eşitliği: Kage aynı emirleri öbür klanlara da verir; bağlı klan yerine getirir, kırgın klan reddeder
static func npc_order(vid: String, c: String) -> void:
	if CP().player_kage_of(vid) or leads(vid, c) or randf() > 0.1:
		return
	if int(CP().rec(vid, c)["rel"]) < 0:
		CP().change(vid, c, -6)
		return
	CP().change(vid, c, 4)
	if randf() < 0.15:
		CF().kill(vid, c, 1, "$clans_died_border_watch$")


# ------------------------------------------------------------------ Tab > Klan sayfası
static func form_card(main: Node) -> Control:
	var U = LazyFx.g("UI")
	var card = U.card(U.ACCENT)
	var row = U.hbox(18)
	card.add_child(row)
	var again := func(): Menus.ninja_menu(main, "clan")
	row.add_child(_crest_rect(int(_f["crest"]), COLS[int(_f["col"])][1], 150))
	var v = U.vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(U.label(T("$clans_found_clan$"), 26, U.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	var ed := LineEdit.new()
	ed.text = String(_f["name"])
	ed.placeholder_text = T("$clans_clans_name$")
	ed.max_length = 14
	ed.custom_minimum_size = Vector2(320, 44)
	ed.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ed.add_theme_font_size_override("font_size", 18)
	ed.text_changed.connect(func(t): _f["name"] = t)
	v.add_child(ed)
	v.add_child(Menus._arrow_row("$clans_crest$", CRESTS.map(func(x): return T(x)), int(_f["crest"]), func(i):
		_f["crest"] = i
		again.call()))
	v.add_child(Menus._arrow_row("Renk", COLS.map(func(x): return T(String(x[0]))), int(_f["col"]), func(i):
		_f["col"] = i
		again.call()))
	var b = U.button(T("$clans_found_clan_20_000_ryo$"), func():
		var w := found(String(_f["name"]), int(_f["crest"]), int(_f["col"]))
		if w != "":
			Hud.msg(w, Color(1, 0.6, 0.5), 4.0)
		else:
			again.call(), 300)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(b)
	return card


static func _crest_rect(i: int, col: Color, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = crest(i)
	t.modulate = col
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


static func lead_card(main: Node, vid: String, c: String) -> Control:
	var U = LazyFx.g("UI")
	var l := lead()
	var card = U.card(U.GOLD)
	var row = U.hbox(18)
	card.add_child(row)
	if c == OWN:
		row.add_child(_crest_rect(int(own()["crest"]), color(), 110))
	var v = U.vbox(9)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var act := func(t: String):
		Hud.msg(t, Color(0.95, 0.88, 0.7), 4.0)
		Menus.ninja_menu(main, "clan")
	v.add_child(U.label(T("$clans_clan_management$"), 22, U.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(U.label(Lang.tf("clans_treasury_ryo_seasonal_dues_ryo_standing", {"n": int(l["cash"]), "n2": dues(vid, c), "n3": say(c)}), 15, U.TEXT))
	var fr := ninjas_free(vid, c).size()
	v.add_child(U.label(Lang.tf("clans_free_ninja", {"n": fr}), 14, U.MUTED))
	for j in l["jobs"]:
		var kn: String = T("$clans_border_watch$") if String(j["k"]) == "sinir" else Lang.tf("clans_rank_job", {"rank": String(j["rank"])})
		v.add_child(U.label("%s: %s" % [kn, Lang.tf("clans_ninja_days_left", {"n": (j["ids"] as Array).size(), "n2": maxi(1, int(ceil((float(j["end"]) - Aging.clock()) / (Aging.YEAR / 365.0))))})], 14, U.TEXT))
	var ks: Array = JOBS.keys()
	v.add_child(Menus._arrow_row("$clans_job$", ks.map(func(k): return Lang.tf("clans_rank_ninja_ryo_success", {"x": k, "n": int(JOBS[k]["n"]), "ryo": int(JOBS[k]["pay"]), "n2": int(round(chance(_team(vid, c, k), k) * 100.0))})), _rank, func(i): _rank = i))
	var a = U.hbox(10)
	v.add_child(a)
	a.add_child(U.button(T("$clans_send_ninja$"), func(): act.call(send(vid, c, ks[_rank])), 190))
	a.add_child(U.button(T("$clans_take_household_3_000$"), func(): act.call(household(vid, c)), 230))
	var ad: Array = raisable(vid, c)
	if ad.is_empty() or Aging.clock() < float(l.get("raise_at", 0.0)):
		v.add_child(U.label(raise_state(vid, c), 14, U.MUTED))
	else:
		var sec := 0
		for k in ad.size():
			if String(ad[k][0]["id"]) == _yetis:
				sec = k
		var kim := String(ad[sec][0]["id"])
		v.add_child(Menus._arrow_row("$clans_train$", ad.map(func(x): return Lang.tf("clans_age_ryo", {"x": CF().pname(x[0], c), "n": int(CF().years(x[0])), "x2": T("chūnin") if int(x[1]) == 2 else T("jōnin"), "n2": int(x[2])})), sec, func(i):
			_yetis = String(ad[i][0]["id"])
			Menus.ninja_menu(main, "clan")))
		var yb = U.button(T("$clans_train_member$"), func(): act.call(raise(vid, c, kim)), 190)
		yb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(yb)
	var b = U.hbox(10)
	v.add_child(b)
	b.add_child(U.button(T("$clans_hold_gathering_1_000$"), func(): act.call(gather(vid, c)), 230))
	b.add_child(U.button(T("$clans_put_1_000_treasury$"), func(): act.call(cash(1000)), 190))
	b.add_child(U.button(T("$clans_take_1_000_treasury$"), func(): act.call(cash(-1000)), 190))
	var q: Dictionary = l.get("req", {})
	if not q.is_empty() and not Kage.is_kage():
		v.add_child(U.label(T("$clans_kage_waiting_go_office_speak_clan$"), 15, Color(1, 0.8, 0.45)))
	return card
