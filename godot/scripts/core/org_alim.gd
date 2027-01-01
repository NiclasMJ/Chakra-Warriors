extends RefCounted
## Örgüte adam almanın bedeli (2026-12-30 oyuncu: "Güç 200-250 üyeler kolayca geliyor, canavarı tek başlarına kesiyorlar"; kullanıcı:
## "derinleştirmek lazım"). Zar yok: her adayın şartı baştan bellidir. Kanon: Akatsuki üyelerini yenerek (Itachi -> Deidara, Pain ->
## Hidan), parayla (Kakuzu) ya da adıyla topladı; güçlü adam kendinden zayıfın emrine girmez.
##   ad: örgütün adı yetmiyorsa güçlüler ulağı kapıdan çevirir (itibar = kendi Gücün + örgütün ünü + kötü şöhretin)
##   düello: sana denk / senden güçlü olan ve ateşli olan sığınağının önünde seni sınar; yenersen baş eğer
##   peşin: alaycı olan kasadan peşin ister  •  iş: sakin olan önce iki başarılı sefer görmek ister
## İçerideki güçlü üye de baş eğmediyse her gün soğur, sonunda başa geçmek için meydan okur.
const SURE := 2400.0        # meydan okuyanın sığınak önünde bekleyeceği süre (dünya saati sn)
const PAY_DUS := 3         # baş eğmemiş, senden epey güçlü üyenin günlük bağlılık kaybı

static var _e: Enemy = null
static var _soz_t := 0.0     # neden gelmediği en son ne zaman söylendi


## Sığınağın önündesin ama rakip çıkmıyor: nedeni (2026-12-31 oyuncular: "çağırdıklarım hiç gelmiyor"; açık görev, düşük can ya da
## sığınağın içinde beklemek sessizce engelliyordu). Açık görev artık engel değil: düelloyu oyuncu kendisi istedi
static func _engel(pid: String) -> String:
	if Game.has_meta("arena") or Game.has_meta("kamui_space") or Game.has_meta("etkinlik_suruyor") or int(ChuninExam.stage) != 0 or Exams.cur != "":
		return "-"
	if OS_()._icerde():
		return "$akatsuki_challenger_isnt_here_theyre_waiting_front$"
	if is_instance_valid(Hud.boss) or not LazyFx.g("OrgHayat")._baskin.is_empty():
		return "$akatsuki_finish_fight_here_first_challenger_will$"
	if OS_()._ekip.has(pid):
		return "$akatsuki_challenger_out_expedition_will_face_when$"
	if Game.player.hp < Game.player.max_hp * 0.6:
		return "$akatsuki_challenger_wont_fight_someone_who_wounded$"
	return ""


static func PO():
	return LazyFx.g("PlayerOrg")


static func OS_():
	return LazyFx.g("OrgSefer")


static func D() -> Dictionary:
	return PO().D()


static func T(s: String) -> String:
	return LazyFx.g("Lang").t(s)


static func ben() -> int:
	return int(Game.profile.get("level", 1))


static func itibar() -> int:
	return ben() + OS_().un() + int(Orgs.flags().get("infamy", 0)) / 20


## Bu güçteki birinin ulağı içeri alması için gereken itibar (100'e kadar kendi gücü kadar, sonrası dikleşir)
static func gereken(lv: int) -> int:
	return lv + int(maxf(0.0, lv - 100.0) * 2.5)


static func pesin(p: Dictionary) -> int:
	return int(pow(float(p["level"]), 2.0) / 4.0 / 100.0) * 100 + 500


## Adayın şartı: {"tur": "ad" | "koy" | "duello" | "pesin" | "is" | "", "n": sayı}
static func sart(p: Dictionary) -> Dictionary:
	var lv := int(p["level"])
	var kacak: bool = WorldPeople.is_rogue(p)
	var siginan: bool = String(D().get("goal", "")) == "kakurega" and kacak   # kovalanan, kapısını açana pazarlık etmez
	if itibar() < gereken(lv) and not (siginan and lv <= ben()):
		return {"tur": "ad", "n": gereken(lv)}
	if lv > ben() - 10:
		return {"tur": "duello"}
	if siginan:
		return {"tur": ""}
	match LazyFx.g("OrgHayat").huy(p):
		"ates":
			if lv > ben() * 0.6:
				return {"tur": "duello"}
		"alayci":
			return {"tur": "pesin", "n": pesin(p)}
		"sakin":
			if int(D().get("basari", 0)) < 2:
				return {"tur": "is", "n": 2}
		"sadik":
			if not kacak and int(p.get("loyalty", 50)) >= 35 and not p.get("grief", false):
				return {"tur": "koy"}
	return {"tur": ""}


static func sart_yazi(p: Dictionary) -> String:
	var s := sart(p)
	match String(s["tur"]):
		"ad": return Lang.tf("akatsuki_never_heard_reputation_takes", {"n": itibar(), "n2": int(s["n"])})
		"duello": return T("$akatsuki_condition_beat_them_first$")
		"pesin": return Lang.tf("akatsuki_condition_ryo_up_front", {"n": int(s["n"])})
		"is": return Lang.tf("akatsuki_condition_wants_see_successful_expeditions_first", {"n": int(s["n"]), "n2": int(D().get("basari", 0))})
		"koy": return T("$akatsuki_loyal_their_village_will_not_come$")
	return T("$akatsuki_ready_join$")


static func davet(pid: String) -> void:
	var p: Dictionary = WorldPeople.get_p(pid)
	if p.is_empty() or p.get("porg", false) or not WorldPeople.alive(p) or PO().members().size() >= PO().MAX:
		return
	var ad := String(p["name"])
	if PO().refused(p):
		Hud.dialog(ad, T("$misc_already_have_my_answer_dont$"), [])
		return
	var s := sart(p)
	match String(s["tur"]):
		"ad":
			Hud.dialog(ad, T("$akatsuki_have_never_heard_organization_come_back$"), [])
		"koy":
			Hud.dialog(ad, T("$akatsuki_will_not_leave_village_do_not$"), [])
		"is":
			Hud.dialog(ad, T("$akatsuki_judge_deeds_not_words_come_back$"), [])
		"pesin":
			Hud.dialog(ad, Lang.tf("akatsuki_do_not_swing_sword_free_ryo", {"n": int(s["n"]), "n2": int(D().get("funds", 0))}), [
				{"label": T("$akatsuki_pay_coffers$"), "cb": func():
					if int(D().get("funds", 0)) < int(s["n"]):
						Hud.dialog(ad, T("$akatsuki_coffers_empty_send_word_when_they$"), [])
						return
					D()["funds"] = int(D()["funds"]) - int(s["n"])
					Sfx.play("coin")
					katil(p, 45, T("$akatsuki_good_am_yours_until_money_runs$"))},
				{"label": T("$beasts_cancel$"), "cb": func(): pass}])
		"duello":
			if D().has("duello"):
				Hud.dialog(ad, T("$akatsuki_finish_business_waiting_door_first_then$"), [])
				return
			Hud.dialog(ad, T("$akatsuki_if_am_take_orders_show_who$"), [
				{"label": T("$akatsuki_im_coming$"), "cb": func(): _kur(p, false)},
				{"label": T("$beasts_cancel$"), "cb": func(): pass}])
		_:
			katil(p, 55, T("$akatsuki_very_well_stand_under_banner$"))


static func katil(p: Dictionary, b: int, soz: String) -> void:
	if p.get("porg", false) or not WorldPeople.alive(p):
		return
	if not WorldPeople.is_rogue(p):
		WorldPeople.defect(p, Lang.f("akatsuki_left_their_village_join_organization", {"who": String(D()["name"])}))
	p["porg"] = true
	p["porg_bag"] = b
	(D()["members"] as Array).append(String(p["id"]))
	WorldPeople.log_event(p, Lang.f("misc_joined_organization", {"text": String(D()["name"])}))
	Hud.dialog(String(p["name"]), soz, [])
	LazyFx.g("WorldNews").headline(Lang.tf("akatsuki_joined_organization_called", {"who": String(p["name"]), "who2": String(D()["name"])}), Color(0.9, 0.75, 0.5))
	Game.save_soon()


# ------------------------------------------------------------------ sığınağın önünde düello (öldürmez)
static func _kur(p: Dictionary, lider: bool) -> void:
	D()["duello"] = {"pid": String(p["id"]), "t": Aging.clock() + SURE, "lider": lider}
	var hp: Vector3 = Orgs.hideout_pos()
	Game.profile["waypoint"] = [hp.x, hp.y, hp.z, Lang.tf("akatsuki_duel", {"who": String(p["name"])})]
	Game.profile["track"] = "waypoint"


static func tick() -> void:
	if not D().has("duello") or Game.player == null:
		return
	var d: Dictionary = D()["duello"]
	var p: Dictionary = WorldPeople.get_p(String(d["pid"]))
	if p.is_empty() or not WorldPeople.alive(p):
		_temizle()
		return
	if not is_instance_valid(_e):
		if Aging.clock() > float(d["t"]):
			_bitti(p, bool(d["lider"]), false, true)
			return
		var hp: Vector3 = Orgs.hideout_pos()
		if Game.player.is_dead() or not (Game.player.global_position.distance_to(hp) <= 70.0 or (OS_()._icerde() and Interiors.inst.inside == "rogue_hideout")):
			return
		var neden := _engel(String(d["pid"]))
		if neden != "":   # kapıdasın: süre işlemez, neden gelmediği söylenir
			d["t"] = maxf(float(d["t"]), Aging.clock() + 300.0)
			if neden != "-" and Game.now() - _soz_t > 20.0:
				_soz_t = Game.now()
				Hud.msg("%s: %s" % [String(p["name"]), T(neden)], Color(0.95, 0.8, 0.5), 6.0)
			return
		if Orgs._on_stage(String(d["pid"])):   # aynı kişi dünyada başka yerde geziyor: oradan ayrılıp düelloya gelir
			var w = WorldPeople._active.get(String(d["pid"]))
			var n = w.get_ref() if w is WeakRef else w
			if n.get("team") == "enemy" and n.get("target") == Game.player:
				return
			n.queue_free()
			WorldPeople._active.erase(String(d["pid"]))
			return
		_e = Kage._real_ninja(p, "enemy")
		_e.set_meta("spar", true)      # dostça dövüş kuralı: ne o seni öldürür ne sen onu
		_e.set_meta("spare", true)
		_e.set_meta("faction", "duel")
		Game.player.get_tree().current_scene.add_child(_e)
		var yon: Vector3 = Game.player.global_position - hp
		yon.y = 0.0
		_e.global_position = Missions.open_ground(Game.player.global_position + (yon.normalized() if yon.length() > 1.0 else Vector3.BACK) * 14.0, 12.0)
		_e.home = _e.global_position
		_e.target = Game.player
		WorldPeople._active[String(d["pid"])] = weakref(_e)
		Hud.banner(T("$akatsuki_duel_2$"), Lang.tf("akatsuki_testing_whoever_falls_below_quarter_their", {"who": String(p["name"])}), Color(0.95, 0.75, 0.45))
		return
	Game.player.set_meta("bout_t", Game.now())
	var won: bool = _e.is_dead() or float(_e.hp) < float(_e.max_hp) * 0.25
	var lost: bool = Game.player.is_dead() or Game.player.hp < Game.player.max_hp * 0.25 or Game.player.global_position.distance_to(_e.global_position) > 160.0
	if won or lost:
		_bitti(p, bool(d["lider"]), won and not Game.player.is_dead(), false)


static func _temizle() -> void:
	var wp = Game.profile.get("waypoint")   # düello bitti: işareti haritada kalmasın
	if D().has("duello") and wp is Array and wp.size() > 3 and String(wp[3]) == Lang.tf("akatsuki_duel", {"who": String(WorldPeople.get_p(String(D()["duello"]["pid"])).get("name", "?"))}):
		Game.profile.erase("waypoint")
		if String(Game.profile.get("track", "")) == "waypoint":
			Game.profile["track"] = ""
	D().erase("duello")
	if is_instance_valid(_e):
		WorldPeople._active.erase(String(_e.arch.get("world_person", "")))
		FX.smoke_puff(_e.global_position + Vector3.UP, 0.7, 8)
		_e.queue_free()
	_e = null


static func _bitti(p: Dictionary, lider: bool, won: bool, gelmedi: bool) -> void:
	_temizle()
	var ad := String(p["name"])
	if won:
		p["porg_boyun"] = true
		if lider:
			OS_().bag(p, 45)
			Hud.dialog(ad, T("$akatsuki_fine_leader_will_not_ask_again$"), [])
			for q in PO().members():
				OS_().bag(q, 4)
		else:
			katil(p, 65, T("$akatsuki_fought_well_word_word_stand_under$"))
		return
	if not gelmedi:
		Game.player.hp = maxf(Game.player.hp, Game.player.max_hp * 0.3)
	if lider:
		if PO().members().any(func(q): return String(q["id"]) == String(p["id"])):
			LazyFx.g("OrgHayat")._ayril(p, true)
	else:
		p["porg_no"] = Aging.clock() + PO().REFUSE_T
		Hud.dialog(ad, T("$akatsuki_never_came_do_not_take_orders$") if gelmedi else T("$akatsuki_do_not_serve_someone_who_cannot$"), [])


# ------------------------------------------------------------------ içerideki güçlü üye
static func boyun_egmez(p: Dictionary) -> bool:
	return int(p["level"]) > ben() + 20 and not p.get("porg_boyun", false)


## Örgütün her günü (OrgHayat.gun): baş eğmemiş güçlü üye soğur; iyice soğuyunca başa geçmek ister
static func gun() -> void:
	for p in PO().members():
		if not boyun_egmez(p):
			continue
		var b: int = OS_().bag(p, -PAY_DUS)
		if b <= 25 and not D().has("duello") and not WorldDay.hurt(p) and LazyFx.g("OrgHayat").huy(p) != "sadik":
			_kur(p, true)
			Hud.banner(T("$akatsuki_challenge$"), Lang.tf("akatsuki_claims_stronger_than_wants_lead_organization", {"who": String(p["name"])}), Color(0.95, 0.4, 0.3))
