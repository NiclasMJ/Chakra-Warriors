class_name RogueJobs
extends RefCounted
## Kaçak hayatı: yeraltı iş panosu ("kacak" panosu). İşler gerçek nesne + mekânla (MissionWork) yürür;
## bir kısmı dünyada o an olanlardan doğar (WorldNews: firari köyünden önce bulunur).

const BOARD := "kacak"
const CHEST_RYO := 450
const SACK_RYO := 160
## İz: işlerin geride bıraktığı ipucu birikimi (0-100). Yüksekse av takımı çabuk gelir, barakayı bulur. Zamanla soğur.
const TRAIL_BASE := {"heist": 30, "decoy": 12, "jail": 26, "smuggle": 0, "poach": 8, "suikast": 24, "harac": 14}
static var _hot := false


static func trail() -> float:
	return float(Orgs.flags().get("trail", 0.0))


static func add_trail(n: float) -> void:
	Orgs.flags()["trail"] = clampf(trail() + n, 0.0, 100.0)


static func tick(dt: float) -> void:
	if not Orgs.is_rogue():
		return
	var t = trail()
	if t > 0.0:
		Orgs.flags()["trail"] = maxf(0.0, t - dt / 45.0)   # dakikada ~1,3 soğur
	if t >= 60.0 and not _hot:
		_hot = true
		Orgs._hunter_next = minf(Orgs._hunter_next, Orgs._hunter_t + 150.0)
		Hud.msg("$missions_traces_have_piled_up_villages$", Color(1, 0.6, 0.5), 6.0)
	elif t < 40.0:
		_hot = false


## Kaçak av: daimyō'nun korusunda avlan, eti kara kasaba sat; korucu yakalarsa kese ya da kılıç
static func job_poach(rk: String) -> Dictionary:
	var camp = Missions._near_spot(_hide(), 350.0, 650.0)
	var b = Missions._npc("kasap", ["$missions_dengo_black_market_butcher$", "$missions_shikazo_black_market_butcher$", "$missions_inokichi_black_market_butcher$"].pick_random(), "merchant")
	var kv := _land_vid(camp)
	var k = Missions._npc("korucu", ["$missions_yahei_ranger$", "$missions_sandayu_ranger$", "$missions_matabei_ranger$"].pick_random(), "ninja", kv)   # korunun sahibi köyün ninjası
	var cost = int({"C": 120, "B": 300, "A": 700, "S": 1500}.get(rk, 120))
	return _base(rk, "poach").merged({"title": "$missions_poaching$",
		"brief": "$missions_this_grove_belongs_daimyo_hunting$",
		"steps": [
			{"kind": "talk", "at": camp, "npc": b, "busy": "fold", "site": "hunt_camp", "text": "$missions_talk_black_market_butcher_at$", "say": "$missions_daimyos_deer_fatter_than_villagers$"},
			{"kind": "points", "at": Missions._near_spot(camp, 45, 70), "n": 2, "work": "hunt", "label": "$missions_f_hang_game_rack$", "text": "$missions_hunt_grove_shoulder_game_hang$"},
			{"kind": "talk", "at": Missions._near_spot(camp, 6, 9), "npc": k, "from": Missions._near_spot(camp, 34, 44), "text": "$missions_ranger_coming_talk_him$", "say": "$missions_dont_move_whats_that_rack$",
				"choices": [
					{"label": Lang.f("missions_take_this_purse_didnt_patrol", {"cost": cost}), "cost": cost, "pass_flag": "passed", "reply": "$missions_so_count_will_come_up$", "reply_bad": "$missions_with_that_small_change_hold$"},
					{"label": "$missions_arrow_will_decide_whose_grove$", "fight": true, "reply_bad": "$missions_poacher_wheres_my_horn_over$"}]},
			{"kind": "kill", "at": camp, "at_npc": "korucu", "enemy": "samurai", "uniform": kv, "n": _n(rk), "ename": "$missions_ranger$", "skip_if": "passed", "text": "$missions_fend_off_ranger$"},
			{"kind": "talk", "npc_id": "kasap", "pay": "pouch", "setup": "traces", "text": "$missions_collect_money_from_black_market$", "say": "$missions_both_nice_fat_ill_take$"}]})


## Mal okutma: barakadaki sandık ve çuvalları takasçıya sat (örnek sandığı omzunda götür)
static func job_fence() -> Dictionary:
	var l = RogueHut.loot()
	var total = int(l.get("chest", 0)) * CHEST_RYO + int(l.get("sack", 0)) * SACK_RYO
	var hut: Array = RogueHut.d()["at"]
	var meet = Missions._near_spot(hut, 300.0, 500.0)
	var f = Missions._npc("takasci", ["$missions_zenigata_fence$", "$missions_kuroemon_fence$", "$missions_fukusuke_fence$"].pick_random(), "merchant")
	return _base("C", "fence").merged({"title": "$missions_fence_goods$", "no_pay": true,
		"brief": Lang.f("missions_there_chests_sacks_stolen_goods", {"chest": int(l.get("chest", 0)), "sack": int(l.get("sack", 0)), "total": total}),
		"steps": [
			{"kind": "points", "at": hut, "n": 1, "work": "haul", "label": "$missions_f_shoulder_sample_chest$", "name": "$missions_shack$", "text": "$missions_shoulder_sample_chest_from_shack$"},
			{"kind": "talk", "at": meet, "npc": f, "busy": "fold", "on_ok": "fence", "text": "$missions_take_chest_fence$", "say": "$missions_daimyos_seal_nice_bigger_seal$"}]})


static func _hide() -> Array:
	Orgs.hideout_pos()   # yeri henüz seçilmediyse seçer
	return Orgs.flags().get("hideout", [0, 0])


## Bir harita noktasının sahibi köy: en yakın köy (Outfits.village_near; üniforması olmayan yerler Konoha'ya düşer). Uzushio
## harabeleri kendi adıyla döner (en yakın üniformalı köy Kiri çıkıyordu): korucu Uzumaki zırhı giyer.
static func _land_vid(at: Array) -> String:
	var q := Vector2(float(at[0]), float(at[1]))
	var best := ""
	var bd := 1e18
	for v in Game.world_info.get("villages", []):
		var d := Vector2(float(v["x"]), float(v["y"])).distance_squared_to(q)
		if d < bd:
			bd = d
			best = String(v["id"])
	return best if best == "uzushio" else String(LazyFx.g("Outfits").village_near(Game.from_map(q)))


static func _back() -> Dictionary:
	return {"kind": "goto", "at": _hide(), "r": 14.0, "name": "$akatsuki_rogue_hideout$", "setup": "traces", "text": "$missions_return_hideout_erase_traces_at$"}


static func _base(rk: String, kind: String) -> Dictionary:
	return {"rank": rk, "village": BOARD, "giver": "$akatsuki_underworld_broker$", "hook": "RogueJobs.done", "rjob": kind}


static func _n(rk: String) -> int:
	return int({"C": 2, "B": 3, "A": 4, "S": 5}.get(rk, 2))


## Pano: rütbene açık işler + dünyadaki olaylardan doğanlar
static func board(refresh := false) -> Array:
	var M = Missions
	var now = Time.get_ticks_msec()
	var stamp = hash(_deserters().map(func(x): return x["id"]))
	if not refresh and M._boards.has(BOARD) and now - int(M._boards[BOARD]["t"]) < 600000 and int(M._boards[BOARD].get("stamp", 0)) == stamp and int(M._boards[BOARD].get("rr", -1)) == Orgs.rogue_rank():
		return M._boards[BOARD]["list"]
	var top = "CBAS".find(String(Orgs.ROGUE_RANKS[Orgs.rogue_rank()][2]))
	var ranks = []
	for i in top + 1:
		ranks.append("CBAS"[i])
	var out = []
	if RogueHut.state() in ["", "burnt"]:
		out.append(job_hut())
	elif int(RogueHut.loot().get("chest", 0)) + int(RogueHut.loot().get("sack", 0)) > 0:
		out.append(job_fence())
	for inc in _deserters():
		var dm = _job_deserter(inc)
		if not dm.is_empty():
			out.append(dm)
	var kinds = ["heist", "smuggle", "jail", "decoy", "poach", "suikast", "harac"]
	kinds.shuffle()
	kinds = kinds.slice(0, 5)
	for i in kinds.size():
		# en yüksek rütbeden hep bir iş olsun, kalanı rütbelere dağılsın
		var rk: String = ranks[ranks.size() - 1] if i == 0 else ranks[randi() % ranks.size()]
		var j = {}
		match String(kinds[i]):
			"heist":
				j = job_heist(rk)
			"smuggle":
				j = job_smuggle(rk)
			"jail":
				j = job_jail(rk)
			"decoy":
				j = job_decoy(rk)
			"poach":
				j = job_poach(rk)
			_:
				j = Orgs._rogue_job(rk, String(kinds[i]))
				j["hook"] = "RogueJobs.done"
		if not j.is_empty():
			out.append(j)
	for m in out:
		M._board_seq += 1
		m["id"] = "b%d" % M._board_seq
		m["objectives"] = m["steps"].map(func(x): return x["text"])
		var rw: Array = M.REWARD[m["rank"]]
		m["rewards"] = {"ryo": rw[0], "xp": rw[1], "gear_chance": M.GEAR_CHANCE[m["rank"]], "rep": M.REP_GAIN[m["rank"]]}
		if String(m.get("rjob", "")) == "fence":
			m["rewards"] = {"ryo": 0, "xp": rw[1], "gear_chance": 0.0, "rep": 0}   # para takasçının saydığıdır
	M._boards[BOARD] = {"t": now, "list": out, "rank": int(Game.profile["rank"]), "ranks": ranks, "stamp": stamp, "rr": Orgs.rogue_rank()}
	return out


static func _deserters() -> Array:
	return (WorldNews.D()["list"] as Array).filter(func(x): return String(x["kind"]) == "deserter" and String(x["state"]) == "open")


## Sığınağın çevresinde, köylerin dışında bir yol noktası (dünya koordinatı); yoksa ZERO
static func road_spot(dmin: float, dmax: float) -> Vector3:
	var c = Missions._w(_hide())
	var a0 = randf() * TAU
	for ring in 18:
		var rr = lerpf(dmin, dmax, ring / 17.0)
		var n = int(maxf(12.0, TAU * rr / 14.0))
		for k in n:
			var a = a0 + TAU * k / n
			var p = c + Vector3(cos(a), 0, sin(a)) * rr
			if Game.road_at(p.x, p.z) <= 0.0 or Game.terrain_height(p.x, p.z) < 0.4 or Game.in_village_wall(p.x, p.z):
				continue
			var mp = Game.to_map(p)
			var near_v = false
			for v in Game.world_info["villages"]:
				if mp.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) + 150.0:
					near_v = true
					break
			if near_v:
				continue
			# yolun ortasına otur
			var dir = MissionWork.road_dir(p)
			if dir == Vector3.ZERO:
				continue
			var side = Vector3(dir.z, 0, -dir.x)
			var lo := 0.0
			var hi := 0.0
			for s in range(1, 14):
				if Game.road_at(p.x + side.x * s, p.z + side.z * s) > 0.0:
					hi = s
				else:
					break
			for s in range(1, 14):
				if Game.road_at(p.x - side.x * s, p.z - side.z * s) > 0.0:
					lo = s
				else:
					break
			p += side * (hi - lo) * 0.5
			p.y = Game.ground_height(p.x, p.z)
			return p
	return Vector3.ZERO


static func _m(p: Vector3) -> Array:
	var mp = Game.to_map(p)
	return [mp.x, mp.y]


## Kervan soygunu: yola kütük çek, kervan durunca muhafızları indir, sandıkları zulaya taşı
static func job_heist(rk: String) -> Dictionary:
	var p = road_spot(350.0, 2400.0)
	if p == Vector3.ZERO:
		return {}
	var dir = MissionWork.road_dir(p)
	# kervan yolun öbür ucundan gelir: yol boyunca geriye yürü
	var from = p
	var d = dir
	for i in 11:
		var best = Vector3.ZERO
		for da in [0.0, 0.3, -0.3, 0.6, -0.6]:
			var q = from + d.rotated(Vector3.UP, da) * 6.0
			if Game.road_at(q.x, q.z) > 0.0:
				best = q
				break
		if best == Vector3.ZERO:
			break
		d = (best - from).normalized()
		from = best
	if from.distance_to(p) < 30.0:
		return {}
	var at = _m(p)
	return _base(rk, "heist").merged({"title": "$akatsuki_caravan_heist$",
		"brief": "$missions_daimyos_tax_caravan_will_come$",
		"steps": [
			{"kind": "points", "at": at, "n": 2, "site": "ambush", "work": "block", "label": "$missions_f_drag_log_onto_road$", "name": "$missions_ambush_site$", "text": "$missions_drag_logs_onto_road_2$"},
			{"kind": "kill", "at": _m(from), "enemy": "samurai", "n": _n(rk), "ename": "$talk_caravan_guard$", "setup": "caravan", "name": "$missions_tax_caravan$", "text": "$missions_when_caravan_stops_take_down$"},
			{"kind": "points", "at": at, "n": 2, "work": "stash", "label": "$missions_f_shoulder_chest$", "name": "$missions_stash$", "text": "$missions_carry_chests_stash_2$"},
			_back()]})


## Kaçakçılık: malı küfeye yükle (istersen pirinçle ört), karakoldan geç, alıcıya teslim et
static func job_smuggle(rk: String) -> Dictionary:
	var h = _hide()
	var load_at = _m(Orgs.hideout_spawn() + Vector3(3.5, 0, 2.0))
	var post = Missions._near_spot(h, 450.0, 800.0)
	var drop = Missions._near_spot(post, 250.0, 450.0)
	var guard = Missions._npc("nobetci", ["$missions_post_sergeant_tetsuo$", "$missions_post_sergeant_monzaemon$", "$missions_post_sergeant_hanbei$"].pick_random(), "ninja")
	var buyer = Missions._npc("alici", ["$missions_kuromaru_buyer$", "$missions_zeniba_buyer$", "$missions_sukezo_buyer$"].pick_random(), "merchant")
	var cost = int({"C": 150, "B": 400, "A": 900, "S": 2000}.get(rk, 150))
	return _base(rk, "smuggle").merged({"title": "$missions_contraband$",
		"brief": "$missions_package_explosive_seals_going_buyer$",
		"steps": [
			{"kind": "points", "at": load_at, "n": 1, "site": "contraband", "work": "pack", "label": "$missions_f_load_goods_into_basket$", "name": "$missions_load$", "text": "$missions_load_goods_into_basket_front$"},
			{"kind": "talk", "at": post, "npc": guard, "busy": "fold", "site": "checkpoint", "keep_load": true, "text": "$missions_pass_through_checkpoint$", "say": "$missions_hold_every_basket_this_road$",
				"choices": [
					{"label": "$missions_rice_go_ahead_look$", "inspect": true, "pass_flag": "passed", "reply": "$missions_rice_dont_look_like_farmer$", "reply_bad": "$missions_whats_this_explosive_seals_smuggler$"},
					{"label": Lang.f("missions_take_this_purse_never_saw", {"cost": cost}), "cost": cost, "pass_flag": "passed", "reply": "$missions_roads_quiet_today_i_didnt$", "reply_bad": "$missions_bribing_me_with_empty_purse$"},
					{"label": "$friends_out_my_way$", "fight": true, "reply_bad": "$missions_so_thats_how_guards_arms$"}]},
			{"kind": "kill", "at": post, "at_npc": "nobetci", "enemy": "samurai", "n": _n(rk), "ename": "$missions_checkpoint_guard$", "skip_if": "passed", "text": "$missions_fend_off_checkpoint_guards$"},
			{"kind": "talk", "at": drop, "npc": buyer, "busy": "fold", "pay": "pouch", "text": "$missions_deliver_goods_buyer$", "say": "$missions_i_thought_youd_be_late$"},
			_back()]})


## Tutsak kurtarma: karakol kafesindeki kaçağı çıkar
static func job_jail(rk: String) -> Dictionary:
	var at = Missions._near_spot(_hide(), 500.0, 1000.0)
	var spec = _prisoner()
	var nm = String(spec.get("name", "$missions_prisoner$"))
	return _base(rk, "jail").merged({"title": "$missions_caged_rogue$",
		"brief": Lang.f("missions_has_been_caught_morning_theyll", {"who": nm}),
		"steps": [
			{"kind": "kill", "at": at, "enemy": "samurai", "n": _n(rk), "ename": "$missions_checkpoint_guard$", "site": "jail", "setup": "jail", "prisoner": spec, "name": "$missions_checkpoint_cage$", "text": "$missions_take_down_cage_guards$"},
			{"kind": "points", "at": at, "n": 1, "work": "cage", "label": "$missions_f_break_lock$", "name": "$missions_checkpoint_cage$", "text": "$missions_break_cage_lock_1$"},
			{"kind": "talk", "npc_id": "tutsak", "then": "follow", "text": "$missions_cut_prisoners_ropes$", "say": "$missions_interrogator_was_coming_morning_i$"},
			{"kind": "goto", "at": _hide(), "r": 14.0, "name": "$akatsuki_rogue_hideout$", "followers": true, "setup": "traces", "text": "$missions_take_prisoner_hideout_theyre_following$"}]})


## Sahte işaret: sınır ateşini yak, depo nöbetçileri ateşe koşarken depoyu soy
static func job_decoy(rk: String) -> Dictionary:
	var beacon = Missions._near_spot(_hide(), 500.0, 900.0)
	var depot = Missions._near_spot(beacon, 200.0, 280.0)
	return _base(rk, "decoy").merged({"title": "$missions_false_signal$",
		"brief": "$missions_two_guards_watch_supply_depot$",
		"steps": [
			{"kind": "points", "at": beacon, "n": 1, "site": "beacon0", "work": "decoy", "setup": "decoy", "night": true, "label": "$missions_f_light_signal_fire$", "name": "$missions_signal_fire$", "text": "$missions_light_signal_fire_at_night$"},
			{"kind": "points", "at": depot, "n": 1, "site": "depot", "work": "rob", "label": "$missions_f_shoulder_supply_sack$", "name": "$missions_supply_depot$", "text": "$missions_take_sack_from_depot_while$"},
			_back()]})


## Kendi barakan: kaçak dülgerle birlikte sığınağın yakınına kur (yakıldıysa aynı yere yeniden)
static func job_hut() -> Dictionary:
	var h = RogueHut.d()
	var again = String(h.get("state", "")) == "burnt"
	var at = h["at"] if again else Missions._near_spot(_m(Orgs.hideout_spawn()), 32.0, 48.0)
	var u = Missions._npc("usta", "$missions_gonta_rogue_carpenter$", "merchant")
	return _base("C", "hut").merged({"title": "$missions_rebuild_shack$" if again else "$missions_own_shack$", "fixed_site": again,
		"brief": ("$missions_hunting_team_burned_shack_ash$" if again else "$missions_cave_crowded_goods_plain_sight$"),
		"steps": [
			{"kind": "talk", "at": at, "npc": u, "busy": "fold", "site": "build_lot", "text": "$missions_talk_gonta_carpenter_at_shack$", "say": ("$missions_so_they_burned_i_raised$" if again else "$missions_i_used_build_granaries_village$")},
			{"kind": "points", "at": at, "n": 4, "work": "build", "label": "$missions_f_bring_log$", "text": "$missions_build_shack_posts_beams_walls$"},
			{"kind": "talk", "npc_id": "usta", "text": "$missions_finish_job_with_gonta$", "say": "$missions_done_no_door_rogue_doesnt$"}]})


## Kafesteki kişi: dünyada gerçekten yaşayan bir kaçak varsa o; yoksa adsız bir yeraltı adamı
static func _prisoner() -> Dictionary:
	var c = []
	var all = WorldPeople.all()
	for k in (all.keys() if all is Dictionary else range((all as Array).size())):
		var p = all[k]
		if p is Dictionary and WorldPeople.alive(p) and WorldPeople.is_rogue(p) and not p.get("missing", false):
			c.append(p)
	if not c.is_empty():
		var p2: Dictionary = c.pick_random()
		var sp = WorldNews._person_npc("tutsak", p2)
		sp["person"] = String(p2["id"])
		return sp
	return Missions._npc("tutsak", ["$missions_jubei_rogue$", "$missions_okiku_rogue$", "$missions_rokusuke_rogue$"].pick_random(), "civ")


## Dünyadan doğan iş: köyünden yeni kaçan ninjayı köyün takımından önce bul, sığınağa getir
static func _job_deserter(inc: Dictionary) -> Dictionary:
	var p = WorldPeople.get_p(String(inc["who"]))
	if p.is_empty() or not WorldPeople.alive(p) or not WorldPeople.is_rogue(p):
		return {}
	var vid = String(inc["vid"])
	var hide = Missions._near_spot(Missions._spot(vid, 60, 120), 450, 800)
	var spec = WorldNews._person_npc("firari", p)
	var nm = String(p["name"])
	return _base(WorldNews.rank_of(inc) if WorldNews.rank_of(inc) in ["C", "B", "A", "S"] else "C", "deserter").merged({"title": "$missions_help_deserter$", "dyn": true, "news": String(inc["id"]),
		"brief": Lang.f("missions_fled_last_night_village_sent", {"who": nm, "village": WorldPeople.vname(vid)}),
		"steps": [
			{"kind": "talk", "at": hide, "npc": spec, "then": "follow", "text": Lang.f("missions_find_before_villages_team_does", {"who": nm}), "say": "$missions_stay_back_headband_slashed_youre$"},
			{"kind": "goto", "at": _hide(), "r": 14.0, "name": "$akatsuki_rogue_hideout$", "followers": true, "text": "$missions_take_deserter_hideout_theyre_following$"}]})


## Kaçak işi bitti: şöhret + dünyaya yansıması
static func done(m: Dictionary, ok: bool) -> void:
	var kind = String(m.get("rjob", ""))
	if kind == "hut":
		if ok and m.has("hut_at"):
			RogueHut.built(m["hut_at"])
			Hud.msg("$missions_shack_yours_now_goods_steal$", Color(0.8, 1, 0.8), 6.0)
		return
	if kind == "fence":
		return
	Orgs.rogue_job_done(m, ok)
	if not ok:
		return
	if kind == "fence":
		return
	# ganimet barakaya
	match kind:
		"heist":
			RogueHut.add_loot("chest", 2)
		"decoy":
			RogueHut.add_loot("sack", 1)
	# geride kalan iz: işin türü + nasıl yapıldığı - sildiğin izler; av takımı ve baraka baskını buna bakar
	var fl: Dictionary = m.get("flags", {})
	var base = float(TRAIL_BASE.get(kind, 20))
	if fl.get("detected", false):
		base += 25.0
	if kind in ["smuggle", "poach"] and not fl.get("passed", false):
		base += 28.0   # dövüşerek geçtin: yerde nöbetçi var
	var wiped = int(fl.get("wiped", 0))
	var left = maxf(0.0, base - wiped * 13.0)
	add_trail(left)
	if left > 0.0 or wiped > 0:
		Hud.msg(Lang.f("missions_trail_left_behind_total_trail", {"left": int(left), "wiped": (Lang.f("missions_erased_traces", {"wiped": wiped})) if wiped > 0 else "", "trail": int(trail())}), Color(1, 0.8, 0.6), 6.0)
	RogueHut.heat(clampf((trail() - 45.0) / 160.0, 0.0, 0.35))   # iz 60'ın altındaysa baraka bulunmaz; 60'ta ~%9, 100'de %34
	var me = String(Game.profile.get("name", "$missions_rogue$"))
	var vid = String(Orgs.flags().get("rogue_from", Progress.home()))
	var vn = WorldPeople.vname(vid)
	match String(m.get("rjob", "")):
		"heist":
			# köy soygunu duyar: av takımı beklenenden erken yola çıkar
			WorldNews.headline(Lang.f("missions_daimyos_tax_caravan_was_robbed", {"village": vn, "you": me}), Color(1, 0.6, 0.5))
		"smuggle":
			if not m.get("flags", {}).get("passed", false):
				WorldNews.headline(Lang.f("missions_border_checkpoint_was_raided_guards", {"village": vn}), Color(1, 0.6, 0.5))
		"decoy":
			WorldNews.headline(Lang.f("missions_border_signal_fire_was_lit", {"village": vn}), Color(1, 0.6, 0.5))
		"jail":
			WorldNews.headline(Lang.f("missions_checkpoint_cage_was_broken_prisoner", {"village": vn}), Color(1, 0.6, 0.5))
		"deserter":
			var inc = WorldNews.find(String(m.get("news", "")))
			if not inc.is_empty():
				WorldNews._close(inc)
				var p = WorldPeople.get_p(String(inc["who"]))
				WorldNews.headline(Lang.f("missions_deserter_lost_their_pursuers_trackers", {"village": WorldPeople.vname(String(inc["vid"])), "who": String(p.get("name", "ninja"))}), Color(1, 0.6, 0.5))
