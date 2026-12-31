extends RefCounted
## Akatsuki üye alımı (2026-11-30 Discord önerisi; kullanıcı: "adamın dediği gibi yap"). Yalnız oyuncu liderken.
## Gedō Mazō boş yüzük için aday bulur (dünyanın gerçek kaçakları / köyüne küsmüş güçlüler: WorldAkatsuki.ring_candidates) ->
## lider heykelle (Akatsuki panosu, Liderlik sekmesi) ya kendisi gider ya da bir takım gönderir.
##  · Kendin: adayın yeri izciyle işaretlenir; bulup konuşursun ("Kimsin, ne istiyorsun?"), teklif edersin, "sana ihtiyacım yok"
##    der; süreli dövüş. Süre bitmeden yenersen katılır. Süre geçince yenersen "beni etkilemedin"
##    der, kaybolur: ya yeniden iz sürersin (başka yerde) ya da sonsuza dek gider.
##  · Takım: Kage görevi gibi; takımın gücü adayın gücüne karşı, dönüşte sonuç. Zayıf takımda kayıp olabilir. (Ücret yok: kullanıcı kararı)
const FIGHT_T := 75.0
const TEAM_T := 180.0
const WIN_HP := 0.25

static var _t := 90.0
static var node: Enemy = null
static var fight_left := -1.0
static var _late := false
static var _beep := 0.0


static func L():
	return LazyFx.g("Lang")


static func D() -> Dictionary:
	var d: Dictionary = WorldAkatsuki.D()
	if not d.has("scout"):
		d["scout"] = {}
	return d["scout"]


static func cand() -> Dictionary:
	var pid := String(D().get("pid", ""))
	return WorldPeople.get_p(pid) if pid != "" else {}


static func spot() -> Vector3:
	var mp: Array = D().get("mp", [])
	if mp.size() < 2:
		return Vector3.INF
	var p := Game.from_map(Vector2(float(mp[0]), float(mp[1])))
	p.y = Game.ground_height(p.x, p.z)
	return p


static func tick(dt: float) -> void:
	if Game.profile.is_empty() or Game.player == null or not WorldAkatsuki.exists() or not WorldAkatsuki.player_leads():
		_drop()
		return
	var s := D()
	if float(s.get("team_until", 0.0)) > 0.0 and Aging.clock() >= float(s["team_until"]):
		_team_result()
	_fight_tick(dt)
	_near_tick()
	_t -= dt
	if _t > 0.0:
		return
	_t = 20.0
	if String(s.get("pid", "")) != "":
		var c := cand()
		if c.is_empty() or not WorldPeople.alive(c) or WorldAkatsuki.is_member(c):
			_clear()
		return
	if Aging.clock() < float(s.get("next", 0.0)) or (WorldAkatsuki.D()["slots"] as Array).find("", 1) < 0:
		return
	var lost: Array = s.get("lost", [])
	var cs: Array = WorldAkatsuki.ring_candidates().filter(func(q): return not String(q["id"]) in lost)
	if cs.is_empty():
		return
	var p: Dictionary = cs.slice(0, 6).pick_random()
	_place(p)
	Hud.banner(L().t("AKATSUKI"), Lang.tf("akatsuki_gedo_statue_has_found_new", {"who": Lang.who(p), "level": int(p["level"])}), Color(0.85, 0.15, 0.18))


## Adayı dünyada bir yere koyar (köyünün dışında; kaçaksa yabanda)
static func _place(p: Dictionary) -> void:
	var s := D()
	s["pid"] = String(p["id"])
	var q: Array = Missions._spot(String(p.get("village", "konoha")), 900.0, 1800.0)
	s["mp"] = [float(q[0]), float(q[1])]
	s["mode"] = ""
	_drop()


static func _clear() -> void:
	var s := D()
	s.erase("pid")
	s.erase("mp")
	s.erase("mode")
	s["next"] = Aging.clock() + 240.0
	_drop()


static func _drop() -> void:
	if node != null and is_instance_valid(node) and not node.is_dead():
		node.queue_free()
	node = null
	fight_left = -1.0


# ------------------------------------------------------------------ heykel (pano)
## Kendin git: izci yeri işaretler
static func go_self() -> void:
	var p := cand()
	if p.is_empty():
		return
	D()["mode"] = "self"
	var at := spot()
	Game.profile["waypoint"] = [at.x, at.y, at.z, Lang.tf("akatsuki_recruit", {"who": Lang.who(p)})]
	Game.profile["track"] = "waypoint"
	Hud.msg(Lang.tf("akatsuki_tracker_found_location_marked_map", {"who": Lang.who(p)}), Color(0.9, 0.4, 0.4), 6.0)


## Takım gönder (pair: 1..4)
static func send_team(pair: int) -> String:
	var p := cand()
	if p.is_empty():
		return ""
	var sl: Array = WorldAkatsuki.D()["slots"]
	var team: Array = [String(sl[pair * 2]), String(sl[pair * 2 + 1])].filter(func(id): return WorldAkatsuki._ok(id))
	if team.is_empty():
		return L().t("$akatsuki_there_no_one_this_team$")
	var s := D()
	s["mode"] = "team"
	s["team"] = pair
	s["team_until"] = Aging.clock() + TEAM_T
	var names: String = " & ".join(PackedStringArray(team.map(func(id): return String(WorldPeople.get_p(id)["name"]))))
	return Lang.tf("akatsuki_went_bring_they_will_report", {"names": names, "who": Lang.who(p)})


static func team_power(pair: int) -> float:
	var sl: Array = WorldAkatsuki.D()["slots"]
	var pw := 0.0
	for id in [String(sl[pair * 2]), String(sl[pair * 2 + 1])]:
		if WorldAkatsuki._ok(id):
			pw += float(WorldPeople.get_p(id)["level"])
	return pw


static func team_chance(pair: int) -> float:
	var p := cand()
	if p.is_empty():
		return 0.0
	return clampf(0.5 + (team_power(pair) - float(p["level"]) * 1.3) / maxf(60.0, float(p["level"])), 0.08, 0.92)


static func _team_result() -> void:
	var s := D()
	var pair := int(s.get("team", 1))
	s["team_until"] = 0.0
	var p := cand()
	if p.is_empty():
		_clear()
		return
	var ok: bool = randf() < team_chance(pair)
	var nm := String(p["name"])
	if ok:
		_join(p)
		Hud.banner(L().t("AKATSUKI"), Lang.tf("akatsuki_team_back_was_defeated_put", {"who": nm}), Color(0.85, 0.15, 0.18))
		return
	var msg: String = Lang.tf("akatsuki_team_back_drove_them_off", {"who": nm})
	# zayıf takım bedel öder: biri ağır yaralanır ya da ölür
	if team_power(pair) < float(p["level"]) and randf() < 0.3:
		var sl: Array = WorldAkatsuki.D()["slots"]
		var vic := String(sl[pair * 2 + randi() % 2])
		if WorldAkatsuki._ok(vic):
			WorldPeople._die(WorldPeople.get_p(vic), Lang.f("akatsuki_died_trying_force_into_akatsuki", {"who": nm}))
			msg += " " + Lang.tf("akatsuki_did_not_come_back", {"vic": String(WorldPeople.get_p(vic)["name"])})
	Hud.banner(L().t("AKATSUKI"), msg, Color(0.9, 0.4, 0.3))
	_escape(p)


static func _join(p: Dictionary) -> void:
	var sl: Array = WorldAkatsuki.D()["slots"]
	var free: int = sl.find("", 1)
	if free < 0:
		_clear()
		return
	if not WorldPeople.is_rogue(p):
		WorldPeople.defect(p, "$akatsuki_answered_akatsukis_call_turned_their$")
	sl[free] = String(p["id"])
	WorldPeople.log_event(p, Lang.f("akatsuki_joined_akatsuki_put_ring", {"free": WorldAkatsuki.ring(free)}))
	WorldAkatsuki._news(Lang.f("akatsuki_joined_akatsuki_put_ring_2", {"who": Lang.who(p), "free": WorldAkatsuki.ring(free)}))
	_clear()


## Aday kaçtı: yarı yarıya başka yerde yeniden iz sürülür, yoksa sonsuza dek kaybolur
static func _escape(p: Dictionary) -> void:
	var s := D()
	if randf() < 0.5:
		_place(p)
		s["next"] = Aging.clock()
		Hud.msg(Lang.tf("akatsuki_gedo_statue_picked_up_trail", {"who": Lang.who(p)}), Color(0.9, 0.5, 0.4), 6.0)
	else:
		if not s.has("lost"):
			s["lost"] = []
		(s["lost"] as Array).append(String(p["id"]))
		Hud.msg(Lang.tf("akatsuki_trail_has_gone_cold_for", {"who": Lang.who(p)}), Color(0.8, 0.6, 0.55), 6.0)
		_clear()


# ------------------------------------------------------------------ yüz yüze
static func _near_tick() -> void:
	var s := D()
	if String(s.get("mode", "")) != "self" or String(s.get("pid", "")) == "":
		return
	var at := spot()
	if at == Vector3.INF or (Interiors.inst != null and Interiors.inst.inside != ""):
		return
	var d: float = Game.player.global_position.distance_to(at)
	if (node == null or not is_instance_valid(node)) and d < 140.0:
		var p := cand()
		node = Kage._real_ninja(p, "neutral")
		node.set_meta("respawn", false)
		node.set_meta("on_talk", func(_n): talk())
		node.set_meta("talk_face", true)
		Game.get_tree().current_scene.add_child(node)
		var q: Vector3 = Missions.open_ground(at, 10.0)
		node.global_position = q
		node.home = q
	elif node != null and is_instance_valid(node) and d > 260.0 and fight_left < 0.0:
		_drop()
	if node != null and is_instance_valid(node) and fight_left < 0.0 and node.team == "neutral":
		node.wander_to = node.home   # seni bekler: dolaşıp uzaklaşmaz (yanına gelince "Konuş")


static func talk() -> void:
	var p := cand()
	if p.is_empty() or node == null or not is_instance_valid(node):
		return
	_menu(L().t("$akatsuki_who_what_do_want$"))


## Konuşma: seçenekler kısa (düğmeye sığsın); yan sorular etkisiz ama karakterin sesi, sonra ana menüye döner
static func _menu(line: String) -> void:
	var p := cand()
	if p.is_empty():
		return
	var nm := String(p["name"])
	var rogue: bool = WorldPeople.is_rogue(p)
	var cr: Array = p.get("crimes", [])
	Hud.dialog(nm, line, [
		{"label": L().t("$akatsuki_akatsuki_has_chosen$"), "cb": _offer},
		{"label": L().t("$akatsuki_why_did_leave_village$") if rogue else L().t("$akatsuki_what_has_village_given$"), "cb": func():
			var why: String = (Lang.tf("akatsuki_rest_none_business", {"text": L().t(String(cr[0]))})) if rogue and not cr.is_empty() else (L().t("$akatsuki_my_village_missions_orders_gravestone$") if not rogue else L().t("$akatsuki_if_i_had_stayed_there$"))
			_menu(why)},
		{"label": L().t("$akatsuki_ive_heard_strength$"), "cb": func():
			_menu(L().t("$akatsuki_rumours_exaggerate_or_maybe_they$"))},
		{"label": L().t("$akatsuki_do_know_red_clouds$"), "cb": func():
			_menu(L().t("$akatsuki_everyone_does_rogues_who_hunt$"))},
		{"label": L().t("$akatsuki_nothing$"), "cb": func(): pass}])


static func _offer() -> void:
	var p := cand()
	if p.is_empty():
		return
	var nm := String(p["name"])
	var strong: bool = float(p["level"]) >= float(Game.profile.get("level", 1)) * 0.8
	var rep: String = L().t("$akatsuki_one_rings_i_dont_need$") if strong else L().t("$akatsuki_one_rings_take_orders_from$")
	_offer_menu(nm, rep)


static func _offer_menu(nm: String, line: String) -> void:
	Hud.dialog(nm, line, [
		{"label": L().t("$akatsuki_let_me_show_my_strength$"), "cb": _start_fight},
		{"label": L().t("$akatsuki_what_would_akatsuki_give$"), "cb": func():
			_offer_menu(nm, L().t("$akatsuki_money_power_place_hide_im$"))},
		{"label": L().t("$akatsuki_later$"), "cb": func(): pass}])


static func _start_fight() -> void:
	if node == null or not is_instance_valid(node):
		return
	node.team = "enemy"
	node.set_meta("duel_rival", true)   # dostça dövüş kuralı: seni öldürmez, kimse karışmaz
	node.set_meta("spare", true)        # o da ölmez: yenilince yere çöker
	node.target = Game.player
	fight_left = FIGHT_T + float(cand().get("level", 60)) * 0.1
	_late = false
	_beep = 0.0
	Hud.banner(L().t("$akatsuki_trial$"), Lang.tf("akatsuki_win_within_seconds_or_they", {"fight_left": int(fight_left)}), Color(0.85, 0.15, 0.18))


static func _fight_tick(dt: float) -> void:
	if fight_left < 0.0 or node == null or not is_instance_valid(node):
		return
	var p := cand()
	if Game.player.is_dead() or Game.player.hp <= maxf(1.5, Game.player.max_hp * 0.04):
		# sen düştün: dövüş biter, aday küçümser, yerinde kalır (yeniden denenebilir)
		fight_left = -1.0
		node.team = "neutral"
		node.remove_meta("duel_rival")
		node.hp = node.max_hp
		Hud.dialog(String(p.get("name", "")), L().t("$akatsuki_that_akatsukis_strength$"), [])
		return
	if not _late:
		fight_left -= dt
		_beep -= dt
		if _beep <= 0.0:
			_beep = 10.0
			Hud.msg(Lang.tf("akatsuki_time_left", {"fight_left": int(ceil(fight_left))}), Color(1, 0.75, 0.4), 2.0)
		if fight_left <= 0.0:
			_late = true
			fight_left = 0.0
			Hud.msg(L().t("$akatsuki_times_up_fight_goes_but$"), Color(1, 0.55, 0.4), 4.0)
	if node.hp <= node.max_hp * WIN_HP:
		var nm := String(p.get("name", ""))
		fight_left = -1.0
		node.team = "neutral"
		node.target = null
		node.remove_meta("duel_rival")
		if not _late:
			Hud.dialog(nm, L().t("$akatsuki_fine_im_give_me_ring$") + "\n\n" + Lang.tf("akatsuki_has_joined_akatsuki", {"who": nm}), [])
			_join(p)
		else:
			Hud.dialog(nm, L().t("$akatsuki_didnt_impress_me_they_vanish$"), [])
			_drop()
			_escape(p)
