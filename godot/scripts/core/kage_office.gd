extends RefCounted
## Kage makamı oyunun içinde (2026-11-30; kullanıcı: "Kage masası eski sistemde kalmış, işlevi yok; önerileri hayata geçir").
## Masa artık düğmesiz bir defter (KageDesk). İş insanlarla yürür:
##  · Takım liderleri: hazır takımların liderleri (köyün gerçek jōnin / chūnin'i) makamda bekler; görevi lidere verirsin, takım çıkıp gider.
##  · Sorumlular: Akademi Başhocası, Hastane Başhekimi, Savunma Komutanı, Pazar Kâhyası, İstihbarat Şefi kendi yatırım isteğini anlatır.
##  · Olaylar: mektup, festival, afet, baskın, istila haberini getiren kişi seni bulur, makamda bekler; kararı onunla konuşarak verirsin.

const DEPTS := {
	"akademi": ["$kage_academy_headmaster$", "$kage_academy_needs_new_classrooms_every$"],
	"hastane": ["$kage_chief_medical_officer$", "$kage_our_wards_not_enough_with$"],
	"savunma": ["$kage_defense_commander$", "$kage_walls_need_watchtowers_we_will$"],
	"pazar": ["$kage_market_steward$", "$kage_merchants_want_new_stalls_if$"],
	"istihbarat": ["$kage_intelligence_chief$", "$kage_if_we_widen_our_network$"],
}


static func L():
	return LazyFx.g("Lang")


static func _civ_look(arch: String, vid: String, f: bool) -> Dictionary:
	var lk: Dictionary = CharacterModel.default_look()
	lk["gender"] = "f" if f else "m"
	lk.merge(LazyFx.g("Outfits").roll(arch, vid), true)
	lk["village"] = vid
	lk["whole"] = true
	return lk


## Olayı getiren kişi: kimliği olayın türünden
static func reporter(ev: Dictionary) -> Dictionary:
	var home := Progress.home()
	var f: bool = absi(int(ev["id"])) % 2 == 0
	match String(ev["type"]):
		"mektup":
			var v := String(ev.get("village", home))
			return {"who": Lang.tf("kage_messenger", {"village": LazyFx.g("WorldRelations").vn(v)}), "look": Interiors.envoy_look(v)}
		"festival":
			return {"who": L().t("$kage_merchants_representative$"), "look": _civ_look("merchant", home, f)}
		"afet":
			return {"who": L().t("$kage_villager_seeking_help$"), "look": _civ_look("farmer", home, f)}
		"baskin":
			return {"who": L().t("$kage_villager_fleeing_hamlet$"), "look": _civ_look("farmer", home, f)}
		"istila":
			return {"who": L().t("$kage_border_guard$"), "look": Interiors.envoy_look(home)}
	return {"who": L().t("$kage_messenger_2$"), "look": _civ_look("worker", home, f)}


static func options(ev: Dictionary) -> Array:
	match String(ev["type"]):
		"mektup": return [["kabul", "$kage_accept_5_000$"], ["ret", "$clans_refuse$"]]
		"festival": return [["kabul", "$kage_hold_festival_12_000$"], ["ret", "$kage_cancel$"]]
		"afet": return [["kabul", "$kage_send_aid_15_000$"], ["ret", "$kage_dont_send$"]]
		"darbe": return [["uzlas", "$kage_negotiate_30_000$"], ["baskin", "$kage_preemptive_raid$"], ["bekle", "$kage_wait_face$"]]
	return [["kabul", "$kage_defend_person$"], ["takim", "$kage_send_strongest_team$"]]


## Yeni olay: haberi getiren seni bulur (köydeysen yürüyerek, değilsen şahinle) ve makamda bekler
static func event_arrived(ev: Dictionary) -> void:
	if not Kage.is_kage():
		return
	var r := reporter(ev)
	var msg: String = Lang.tf("kage_kage_sama_i_will_explain", {"title": L().t(String(ev["title"]))})
	var pl = Game.player
	if pl != null and LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) == Progress.home() and (Interiors.inst == null or Interiors.inst.inside == ""):
		LazyFx.g("ClanIssues").messenger(Progress.home(), "", msg, false, "", String(r["who"]), r["look"])
	else:
		Hud.banner(L().t("$kage_messenger_hawk$"), msg, Color(1, 0.8, 0.4))
	Kage.add_log(Lang.tf("kage_new_matter", {"title": L().t(String(ev["title"]))}))


## Makamda olayı getiren kişiyle görüşme
static func event_talk(eid: int) -> void:
	var ev := {}
	for e in Kage.st()["events"]:
		if int(e["id"]) == eid:
			ev = e
	if ev.is_empty():
		return
	var r := reporter(ev)
	var opts := []
	for o in options(ev):
		var ch: String = o[0]
		var tp := String(ev["type"])
		opts.append({"label": L().t(String(o[1])), "cb": func():
			var out: String = Kage.resolve_event(eid, ch)
			if ch == "kabul" and tp in ["baskin", "istila"]:
				Hud.close_dialog()
				return
			Hud.dialog(String(r["who"]), L().t(out), [])})
	Hud.dialog(String(r["who"]), "%s\n%s" % [L().t(String(ev["title"])), L().t(String(ev["text"]))], opts)


## Makamda bekleyen takım liderleri: hazır takımlar + raporunu henüz vermemiş dönen takımlar (yaralı da olsa lider raporla gelir)
static func ready_squads() -> Array:
	var out := []
	var sq: Array = Kage.st()["squads"]
	for i in sq.size():
		if (sq[i]["members"] as Array).is_empty():
			continue
		if sq[i]["status"] == "hazır" or not (sq[i].get("report", {}) as Dictionary).is_empty():
			out.append(i)
	return out


# ------------------------------------------------------------------ GÖREV RAPORU (2026-12-05)
## Görev biten takımın lideri Kage'yi bulur: köydeysen (dışarıda) yürüyüp gelir ve raporu yüz yüze verir; değilsen ulak şahin
## haber getirir, lider makamda raporuyla bekler. Rapor: görev, müşteri, yolda olanlar, sonuç, ücret / köy payı, kayıp, yaralılar.
## Kage'nin tepkisi takımın moralini etkiler (öv / prim / teselli / hesap sor).
const OK_LINES := [
	"$kage_we_ran_into_bandit_gang$",
	"$kage_we_reached_target_at_night$",
	"$kage_at_border_we_came_face$",
	"$kage_client_was_very_pleased_sent$",
	"$kage_job_took_longer_than_expected$",
	"$kage_we_lost_trail_rain_picked$",
	"$kage_really_stood_out_this_mission$",
]
const FAIL_LINES := [
	"$kage_target_was_far_stronger_than$",
	"$kage_we_were_ambushed_i_ordered$",
	"$kage_intel_was_wrong_we_were$",
	"$kage_client_didnt_tell_us_everything$",
	"$kage_bad_weather_exhaustion_fault_mine$",
]


static func _report_text(sq: Dictionary, rp: Dictionary) -> String:
	var mem: Array = sq["members"]
	var other: String = Lang.who(mem[randi() % mem.size()]) if mem.size() > 0 else ""
	var lines: Array = OK_LINES if bool(rp["ok"]) else FAIL_LINES
	var ln: String = Lang.t(Lang.fmt(String(lines[randi() % lines.size()]), other))
	var head: String = Lang.tf("kage_kage_sama_has_returned_mission", {"who": Lang.who(sq), "title": L().t(String(rp["title"])), "rank": String(rp["rank"]), "client": L().t(String(rp["client"]))})
	var tail := ""
	if bool(rp["ok"]):
		tail = Lang.tf("kage_mission_accomplished_fee_ryo_villages", {"pay": int(rp["pay"]), "cut": int(rp["cut"])})
	else:
		tail = Lang.tf("kage_we_failed_mission_team_wounded", {"heal": float(rp["heal"])})
		if String(rp["lost"]) != "":
			tail += " " + Lang.tf("kage_fell_line_duty_i_couldnt", {"lost": String(rp["lost"])})
	return "%s\n%s\n%s" % [head, ln, tail]


static func _report_opts(i: int, who: String) -> Array:
	var sq: Dictionary = Kage.st()["squads"][i]
	var rp: Dictionary = sq.get("report", {})
	var done := func(mor: int, cost: int, reply: String):
		var s2: Dictionary = Kage.st()["squads"][i]
		if cost > 0:
			if int(Kage.st()["funds"]) < cost:
				Hud.msg(L().t("$kage_not_enough_ryo_treasury$"), LazyFx.g("UI").BAD)
				return
			Kage.st()["funds"] = int(Kage.st()["funds"]) - cost
		s2["morale"] = clampi(int(s2["morale"]) + mor, 10, 100)
		s2.erase("report")
		Kage.add_log(Lang.tf("kage_delivered_their_report", {"who": Lang.who(s2)}))
		Hud.dialog(who, L().t(reply), [])
	if bool(rp.get("ok", false)):
		return [
			{"label": L().t("$kage_praise_team_morale_5$"), "cb": func(): done.call(5, 0, "Sağ olun, Kage-sama! Takım bunu duyunca çok sevinecek.")},
			{"label": L().t("$kage_give_bonus_2_000_ryo$"), "cb": func(): done.call(12, 2000, "Bu cömertliğinizi unutmayacağız, Kage-sama!")},
			{"label": L().t("$kage_take_report_move$"), "cb": func(): done.call(0, 0, "Emredersiniz.")},
		]
	return [
		{"label": L().t("$kage_console_them_morale_8$"), "cb": func(): done.call(8, 0, "...Teşekkürler, Kage-sama. Bir dahakine sizi utandırmayacağız.")},
		{"label": L().t("$kage_hold_them_accountable_morale_5$"), "cb": func(): done.call(-5, 0, "Haklısınız. Hatamızın bedelini ödeyeceğiz.")},
	]


static func report_arrived(i: int) -> void:
	if i < 0 or not Kage.is_kage():
		return
	var sq: Dictionary = Kage.st()["squads"][i]
	var rp: Dictionary = sq.get("report", {})
	if rp.is_empty() or (sq["members"] as Array).is_empty():
		return
	var who: String = String(sq["members"][0]["name"])
	var home := Progress.home()
	var pl = Game.player
	var in_village: bool = pl != null and LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) == home and (Interiors.inst == null or Interiors.inst.inside == "")
	if in_village and not Missions.quiet():
		LazyFx.g("ClanIssues").messenger(home, "", _report_text(sq, rp), false, home, "%s — %s" % [who, String(sq["name"])], leader_look(sq), _report_opts(i, who))
	else:
		Hud.banner(L().t("$kage_messenger_hawk$"), Lang.tf("kage_has_returned_leader_waiting_office", {"who": Lang.who(sq), "who2": who}), Color(1, 0.8, 0.4))


static func leader_look(sq: Dictionary) -> Dictionary:
	var m: Dictionary = sq["members"][0]
	if not m.has("pid"):
		return Interiors.envoy_look(Progress.home())
	var CF = LazyFx.g("ClanFolk")
	var p: Dictionary = CF.rec(Progress.home(), String(m["cid"])).get("m", {}).get(String(m["pid"]), {})
	var lk: Dictionary = ClanWorld.clan_look(String(m["cid"]), "jonin" if String(m["rank"]) == "Jōnin" else "chunin", Progress.home(), bool(p.get("f", false)), Aging.stage(CF.years(p)) if not p.is_empty() else "adult")
	lk["whole"] = true
	return lk


static func squad_talk(i: int) -> void:
	var k = Kage.st()
	if i < 0 or i >= (k["squads"] as Array).size():
		return
	var sq: Dictionary = k["squads"][i]
	var who: String = String(sq["members"][0]["name"])
	if not (sq.get("report", {}) as Dictionary).is_empty():   # önce görev raporu
		Hud.dialog(who, _report_text(sq, sq["report"]), _report_opts(i, who))
		return
	if sq["status"] != "hazır":
		Hud.dialog(who, L().t("$kage_team_still_hospital_kage_sama$"), [])
		return
	var names: Array = (sq["members"] as Array).slice(1).map(func(m): return "%s (%s)" % [m["name"], L().t(String(m["rank"]))])
	var txt: String = Lang.tf("kage_ready_kage_sama_with_me", {"who": Lang.who(sq), "names": ", ".join(PackedStringArray(names)), "power": int(sq["power"]), "morale": int(sq["morale"])})
	var opts := []
	for rq in k["requests"]:
		var rid := int(rq["id"])
		var ch: float = Kage.success_chance(sq, rq)
		opts.append({"label": Lang.tf("kage_success_ryo", {"rank": rq["rank"], "chance": int(ch * 100), "title": L().t(String(rq["title"])), "client": L().t(String(rq["client"])), "pay": int(rq["pay"])}), "cb": func():
			Kage.assign(i, rid)
			Hud.dialog(who, L().t("$kage_as_command_team_sets_out$") if ch >= 0.4 else L().t("$kage_hard_job_but_as_command$"), [])
			for n in Game.get_tree().get_nodes_in_group("talkers"):
				if n.has_meta("squad_i") and int(n.get_meta("squad_i")) == i and n.has_method("vanish"):
					n.going_home = true
					n.goal = (Interiors.inst.office_door if Interiors.inst.office_door != Vector3.INF else Interiors.inst.origin + Vector3(0, 0, 0.5)) if Interiors.inst else n.global_position
					n.get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(n): n.vanish())})
	if opts.is_empty():
		txt += "\n" + L().t("$kage_there_no_mission_requests_give$")
	Hud.dialog(who, txt, opts)


## Kage masasına gerçekten otur (2026-11-30 kullanıcı): koltuğa geçer, oturur, defter açılır; defter kapanınca oturmaya devam,
## hareket tuşuyla kalkar. Koltuğun oturağı çarpışmalı olduğundan oturuşta fizik durur (kamera _process'te sürer).
static var seated := false
const DESK_D := 15.0   # makamın derinliği (Interiors._kage_office D)


static func desk_sit(open_desk := true) -> void:
	var II = Interiors.inst
	var pl = Game.player
	if II == null or pl == null or II.inside == "" or seated:
		return
	seated = true
	await II._fade(1.0, 0.25)
	pl.set_physics_process(false)
	pl.velocity = Vector3.ZERO
	II._teleport(II.office_seat if II.office_seat != Vector3.INF else II.L(0.0, 0.0, DESK_D - 1.55), 0.0)   # odanın ışınlaması: duvardan geçme koruması geri çekmesin
	pl.yaw = 0.0   # kamera masanın önünden Kage'ye bakar (arkadan bakınca koltuğun arkalığı ekranı kapatıyordu)
	pl.facing = PI
	pl.model.transform = Transform3D(Basis(Vector3.UP, pl.facing).scaled(Vector3.ONE * pl.model.age_scale), Vector3.ZERO)
	pl.model.play("sit", 0.0)
	# kalça oturağın üstüne (Villager._seat_fix gibi): klip oturunca kalçayı ölç, modeli o kadar kaydır
	await Game.get_tree().create_timer(0.5).timeout
	var sk: Skeleton3D = pl.model.skel
	var hb: int = sk.find_bone("Hips") if sk else -1
	if hb >= 0:
		var hy: float = (sk.global_transform * sk.get_bone_global_pose(hb)).origin.y - (II.office_seat.y if II.office_seat != Vector3.INF else II.origin.y)
		pl.model.position.y += clampf(0.64 - hy, -0.4, 0.4)   # oturak üstü 0,56 + kalça kemiğinin oturaktan yüksekliği
	await II._fade(0.0, 0.25)
	await Game.get_tree().create_timer(0.4).timeout
	if open_desk and seated:
		LazyFx.g("KageDesk").open()
	while seated:
		await Game.get_tree().create_timer(0.1).timeout
		if not is_instance_valid(pl) or Interiors.inst == null or Interiors.inst.inside == "":
			break
		if Game.paused or Hud.dialog_open():
			continue
		pl.model.play("sit", 0.2)
		if Input.get_vector("left", "right", "back", "forward").length() > 0.3:
			break
	stand()


static func stand() -> void:
	seated = false
	var pl = Game.player
	if pl == null or not is_instance_valid(pl):
		return
	if Interiors.inst != null and Interiors.inst.inside != "":
		Interiors.inst._teleport(Interiors.inst.office_stand if Interiors.inst.office_stand != Vector3.INF else Interiors.inst.L(1.45, 0.05, DESK_D - 1.7), 0.0)
	pl.model.position.y = 0.0
	pl.set_physics_process(true)
	pl.model.play("idle", 0.25)


## Sorumlu: yatırım isteği
static func dept_talk(id: String) -> void:
	var d: Array = DEPTS[id]
	var lv := int(Kage.st()["upg"].get(id, 0))
	var who: String = L().t(String(d[0]))
	if lv >= 3:
		Hud.dialog(who, L().t("$kage_our_department_at_its_best$"), [])
		return
	var cost: int = Kage.upgrade_cost(id)
	var txt: String = L().t(String(d[1])) + "\n" + Lang.tf("kage_we_at_level_3_at", {"level": lv, "cost": cost, "funds": int(Kage.st()["funds"])})
	Hud.dialog(who, txt, [
		{"label": Lang.tf("kage_i_approve_ryo", {"cost": cost}), "cb": func():
			if Kage.buy_upgrade(id):
				Hud.dialog(who, L().t("$kage_we_start_right_away_will$"), [])
			else:
				Hud.dialog(who, L().t("$beasts_there_not_enough_treasury_kage$"), [])},
		{"label": L().t("$kage_not_for_now$"), "cb": func(): Hud.dialog(who, L().t("$kage_understood_need_remains_though$"), [])}])
