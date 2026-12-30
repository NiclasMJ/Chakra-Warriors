extends RefCounted
## Kage emirleri (2026-11-30 kullanıcı: "Kage olup hiçbir şeye karar veremiyoruz: savaş açamıyoruz, operasyon düzenleyemiyoruz,
## ANBU ile gözetleme yapamıyoruz, klanları kendimize katamıyoruz, klanları yok etmek için emir veremiyoruz").
## Hepsi ANBU Komutanı (makamın arka duvarı) ve Kıdemli Danışman üzerinden konuşarak verilir; Kage masası (defter) sonuçları yazar.
##  · Gerekçesiz savaş: ilişki ne olursa olsun ilan edilir; bedeli halk, klanlar ve öteki köyler öder (saldırgan damgası).
##  · Gizli operasyon (ANBU): casusluk / sabotaj / suikast. Hazır bir takım gerçekten gider (Kage takım sistemi), başarı gücüne bağlı;
##    başarısızlıkta yakalanma ihtimali: ilişki çöker, ağır işte hedef köy savaş ilan eder.
##  · Klanı köye katmak: başka köyde Kage'sine küsmüş klana sığınma teklifi; klan gerçekten taşınır (ClanFolk.move_clan).
##  · Klanı yok etme emri (kanon: Uchiha katliamı): ANBU bir gecede yapar; sağ kalan kaçar, öteki klanlar korkar, sızarsa halk döner.
const OPS := {
	"teisatsu": {"name": "$kage_teisatsu_espionage$", "rank": "B", "days": 2, "catch": 0.35, "rel": -15,
		"desc": "$kage_learn_target_villages_kage_wars$"},
	"bōryaku": {"name": "$kage_boryaku_sabotage$", "rank": "A", "days": 2, "catch": 0.45, "rel": -25,
		"desc": "$kage_depots_bridges_caravans_target_villages$"},
	"ansatsu": {"name": "$kage_ansatsu_assassination$", "rank": "S", "days": 3, "catch": 0.55, "rel": -40,
		"desc": "$kage_real_ninja_target_village_killed$"},
}

static func L():
	return LazyFx.g("Lang")


static func WR():
	return LazyFx.g("WorldRelations")


static func CP():
	return LazyFx.g("ClanPolitics")


static func D() -> Dictionary:
	if not Game.profile.has("kage_ops"):
		Game.profile["kage_ops"] = {"intel": {}, "sabo": {}}
	return Game.profile["kage_ops"]


# ================================================================== savaş
## ANBU Komutanı: her büyük köye savaş (ilişki -40 üstündeyse gerekçesiz: bedelli)
static func war_options(vid: String) -> Array:
	var opts := []
	for v in WR().GREAT + WR().MINOR:
		if v == vid or WR().at_war(vid, v) or Game.village(v).is_empty():
			continue
		var vv: String = v
		var unjust: bool = WR().rel(vid, vv) > -40
		var lab: String = Lang.tf("kage_declare_war", {"village": WR().vn(vv)})
		if unjust:
			lab += L().t("$kage_unprovoked_people_clans_will_react$")
		if WR().treaty(vid, vv) != "":
			lab += L().t("$kage_breaks_treaty$")
		opts.append({"label": lab, "cb": func(): _confirm_war(vid, vv, unjust)})
	return opts


static func _confirm_war(vid: String, foe: String, unjust: bool) -> void:
	var txt: String = Lang.tf("kage_war_with_kage_sama_our", {"village": WR().vn(foe)})
	if unjust:
		txt += "\n" + L().t("$kage_there_has_been_no_attack$")
	Hud.dialog(L().t("$clans_anbu_commander$"), txt, [
		{"label": L().t("$kage_declare_war_2$"), "cb": func(): declare(vid, foe, unjust)},
		{"label": L().t("$beasts_cancel$"), "cb": func(): pass}])


static func declare(vid: String, foe: String, unjust: bool) -> void:
	if WR().treaty(vid, foe) != "":
		WR().break_treaty(vid, foe)
	WR().declare_war(vid, foe)
	if unjust:
		for c in CP().clans_of(vid):
			CP().change(vid, c, -6)
		Missions._rep(vid, -10)
		for v in WR().GREAT:
			if v != vid and v != foe:
				WR().change(v, vid, -8)   # saldırgan damgası
		Kage.add_log(Lang.tf("kage_unprovoked_war_was_declared_clans", {"village": WR().vn(foe)}))
	Hud.banner(L().t("SAVAŞ"), Lang.tf("kage_war_has_been_declared", {"village": WR().vn(foe)}), Color(0.95, 0.3, 0.25))


## Savaş gücüne katkı (WorldRelations.battle bonusu): casusluk ve sabotaj
static func battle_bonus(a: String, b: String) -> float:
	if a != Progress.home():
		return 0.0
	var now := Aging.clock()
	var bonus := 0.0
	if now < float((D()["intel"] as Dictionary).get(b, 0.0)):
		bonus += 0.12
	if now < float((D()["sabo"] as Dictionary).get(b, 0.0)):
		bonus += 0.18
	return bonus


# ================================================================== gizli operasyon
static func op_villages(vid: String) -> Array:
	return (WR().GREAT + WR().MINOR).filter(func(v): return v != vid and not Game.village(v).is_empty())


static func ops_menu(vid: String) -> void:
	var opts := []
	for v in op_villages(vid):
		var vv: String = v
		var st: String = WR().state(vid, vv)
		opts.append({"label": "%s (%s, %+d)" % [WR().vn(vv), L().t(st), WR().rel(vid, vv)], "cb": func(): _op_pick(vid, vv)})
	opts.append({"label": L().t("$beasts_cancel$"), "cb": func(): pass})
	Hud.dialog(L().t("$clans_anbu_commander$"), L().t("$kage_which_village_covert_operation_against$"), opts)


static func _op_pick(vid: String, tgt: String) -> void:
	var opts := []
	for k in OPS:
		var o: Dictionary = OPS[k]
		var kk: String = k
		opts.append({"label": "%s — %s" % [L().t(String(o["name"])), L().t(String(o["desc"]))], "cb": func():
			if kk == "ansatsu":
				_target_pick(vid, tgt)
			else:
				_squad_pick(vid, tgt, kk, "")})
	opts.append({"label": L().t("$beasts_cancel$"), "cb": func(): pass})
	Hud.dialog(L().t("$clans_anbu_commander$"), Lang.tf("kage_what_should_be_done", {"village": WR().vn(tgt)}), opts)


## Suikast hedefi: o köyün gerçek ninjaları (en güçlü jōnin'ler; Kage en zor)
static func targets(tgt: String) -> Array:
	var ps: Array = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and String(q.get("village", "")) == tgt and not WorldPeople.is_rogue(q) and int(q.get("rank", 0)) >= 2)
	ps.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	return ps.slice(0, 6)


static func _target_pick(vid: String, tgt: String) -> void:
	var opts := []
	for p in targets(tgt):
		var pid := String(p["id"])
		var kg: bool = String(p.get("kage", "")) != ""
		opts.append({"label": Lang.f("kage_power", {"who": Lang.who(p), "text": L().t(" — Kage") if kg else "", "level": int(p["level"])}), "cb": func(): _squad_pick(vid, tgt, "ansatsu", pid)})
	if opts.is_empty():
		Hud.dialog(L().t("$clans_anbu_commander$"), L().t("$kage_there_no_known_ninja_that$"), [])
		return
	opts.append({"label": L().t("$beasts_cancel$"), "cb": func(): pass})
	Hud.dialog(L().t("$clans_anbu_commander$"), L().t("$kage_who$"), opts)


static func _diff(op: String, pid: String) -> int:
	var d := int(Kage.RANK_POWER[String(OPS[op]["rank"])])
	if pid != "":
		var p: Dictionary = WorldPeople.get_p(pid)
		d = maxi(d, int(float(p.get("level", 60)) * (1.6 if String(p.get("kage", "")) != "" else 1.1)))
	return d


static func _squad_pick(vid: String, tgt: String, op: String, pid: String) -> void:
	var k: Dictionary = Kage.st()
	var opts := []
	var diff := _diff(op, pid)
	for i in (k["squads"] as Array).size():
		var sq: Dictionary = k["squads"][i]
		if String(sq["status"]) != "hazır":
			continue
		var ii: int = i
		var job := {"op": op, "tgt": tgt, "pid": pid, "diff": diff, "rank": String(OPS[op]["rank"]), "title": "", "pay": 0}
		var ch: float = Kage.success_chance(sq, job)
		opts.append({"label": Lang.tf("kage_power_success", {"who": Lang.who(sq), "power": int(sq["power"]), "chance": int(ch * 100.0)}), "cb": func(): send(vid, ii, tgt, op, pid)})
	if opts.is_empty():
		Hud.dialog(L().t("$clans_anbu_commander$"), L().t("$kage_no_team_ready_kage_sama$"), [])
		return
	opts.append({"label": L().t("$beasts_cancel$"), "cb": func(): pass})
	Hud.dialog(L().t("$clans_anbu_commander$"), Lang.tf("kage_which_team_should_go_difficulty", {"diff": diff}), opts)


static func send(vid: String, si: int, tgt: String, op: String, pid: String) -> void:
	var k: Dictionary = Kage.st()
	var sq: Dictionary = k["squads"][si]
	var o: Dictionary = OPS[op]
	var title: String = L().t(String(o["name"])) + " — " + WR().vn(tgt)
	if pid != "":
		title += " (%s)" % String(WorldPeople.get_p(pid).get("name", ""))
	var job := {"id": randi(), "op": op, "tgt": tgt, "pid": pid, "diff": _diff(op, pid), "rank": String(o["rank"]), "title": title, "client": L().t("$kage_hidden$"), "pay": 0, "days": int(o["days"])}
	sq["status"] = "görevde"
	sq["busy"] = float(o["days"]) * Kage.DAY_LEN
	sq["job"] = job
	Kage.add_log(Lang.tf("kage_left_covert_mission", {"who": Lang.who(sq), "title": title}))
	Hud.msg(Lang.tf("kage_has_set_out_anbu_commander", {"who": Lang.who(sq)}), Color(0.75, 0.8, 0.95), 5.0)


## Kage._finish_job çağırır (job.op varsa): sonuç
static func result(sq: Dictionary, job: Dictionary, ok: bool) -> void:
	var vid := Progress.home()
	var tgt := String(job["tgt"])
	var op := String(job["op"])
	var o: Dictionary = OPS[op]
	var tn: String = WR().vn(tgt)
	sq["status"] = "hazır"
	var rep := ""
	if ok:
		sq["morale"] = mini(100, int(sq["morale"]) + 6)
		match op:
			"teisatsu":
				D()["intel"][tgt] = Aging.clock() + Aging.YEAR
				rep = _intel_report(tgt)
			"bōryaku":
				D()["sabo"][tgt] = Aging.clock() + Aging.YEAR
				for al in WR().allies_of(tgt):
					WR().change(tgt, String(al), -10)   # suç birbirine atılır
				rep = Lang.tf("kage_sabotage_succeeded_depots_bridges_burned", {"text": tn})
			"ansatsu":
				var p: Dictionary = WorldPeople.get_p(String(job["pid"]))
				if not p.is_empty() and WorldPeople.alive(p):
					WorldPeople._die(p, "$kage_was_killed_at_midnight_by$")
					rep = Lang.tf("kage_assassination_succeeded_dead_no_trace", {"who": Lang.who(p)})
		Kage.add_log("✔ " + String(job["title"]) + ": " + rep)
		Hud.dialog(L().t("$clans_anbu_commander$"), rep, [])
		return
	# başarısız: yaralı döner, yakalanma ihtimali
	sq["morale"] = maxi(10, int(sq["morale"]) - 20)
	sq["status"] = "yaralı"
	sq["busy"] = Kage.DAY_LEN
	var caught: bool = randf() < float(o["catch"])
	if caught:
		WR().change(vid, tgt, int(o["rel"]))
		rep = Lang.tf("kage_operation_failed_our_team_was", {"text": tn, "rel": int(o["rel"])})
		if (sq["members"] as Array).size() > 2 and randf() < 0.5:
			var who = (sq["members"] as Array).pop_back()
			rep += " " + Lang.tf("kage_was_taken_prisoner_did_not", {"who": Lang.who(who)})
			sq["power"] = Kage._sum_pow(sq)
		if op != "teisatsu" and (WR().rel(vid, tgt) <= WR().WAR_AT or op == "ansatsu") and not WR().at_war(vid, tgt):
			WR().declare_war(tgt, vid)
			rep += " " + Lang.tf("kage_has_declared_war_us", {"text": tn})
	else:
		rep = L().t("$kage_operation_failed_but_team_withdrew$")
	Kage.add_log("✘ " + String(job["title"]) + ": " + rep)
	Hud.dialog(L().t("$clans_anbu_commander$"), rep, [])


static func _intel_report(tgt: String) -> String:
	var lines := []
	lines.append(Lang.tf("kage_espionage_report", {"village": WR().vn(tgt)}))
	var kp: Dictionary = CP()._kage_person(tgt)
	if not kp.is_empty():
		lines.append(Lang.tf("kage_kage_power", {"who": String(kp.get("name", "?")), "level": int(kp.get("level", 0))}))
	var ws: Array = WR().wars_of(tgt)
	lines.append(Lang.tf("kage_at_war_with", {"village": (", ".join(PackedStringArray(ws.map(func(x): return WR().vn(String(x))))) if not ws.is_empty() else L().t("yok"))}))
	var al: Array = WR().allies_of(tgt)
	lines.append(Lang.tf("kage_allies", {"village": (", ".join(PackedStringArray(al.map(func(x): return WR().vn(String(x))))) if not al.is_empty() else L().t("yok"))}))
	var plots: Array = CP().clans_of(tgt).filter(func(c): return int(CP().rec(tgt, c).get("plot", 0)) >= 1)
	if not plots.is_empty():
		lines.append(Lang.tf("kage_clans_gathering_secret", {"clan": ", ".join(PackedStringArray(plots.map(func(c): return CP().cn(c))))}))
	var jin: Array = []
	var bs: Dictionary = TailedBeasts.beasts()
	for b in bs:
		var h: Dictionary = (bs[b] as Dictionary).get("host", {})
		if String(h.get("village", "")) == tgt:
			jin.append(TailedBeasts._bname(String(b)))
	if not jin.is_empty():
		lines.append(L().t("Jinchūriki: %s") % ", ".join(PackedStringArray(jin)))
	lines.append(L().t("$kage_for_year_our_teams_will$"))
	return "\n".join(PackedStringArray(lines))


# ================================================================== klanlar
## Kıdemli Danışman: sığınma teklifi ve yok etme emri
static func clan_options(vid: String) -> Array:
	return [
		{"label": L().t("$kage_bring_clan_from_another_village$"), "cb": func(): _absorb_menu(vid)},
		{"label": L().t("$kage_order_destruction_clan$"), "cb": func(): _purge_menu(vid)},
	]


## Sığınma adayı: başka köyde Kage'sine küsmüş (bağlılık -20 altı) ya da köyü düşmüş klanlar
static func absorb_candidates(vid: String) -> Array:
	var out := []
	for v in WR().GREAT + WR().MINOR:
		if v == vid:
			continue
		var fallen: bool = LazyFx.g("VillageFall").down(v)
		for c in CP().clans_of(v):
			if CP().clans_of(vid, true).has(c):
				continue
			if fallen or int(CP().rec(v, c)["rel"]) <= -20:
				out.append([v, c])
	return out


static func absorb_cost(v: String, c: String) -> int:
	return 20000 + CP().pop(v, c) * 600


static func _absorb_menu(vid: String) -> void:
	var opts := []
	for vc in absorb_candidates(vid):
		var v := String(vc[0])
		var c := String(vc[1])
		var paid := absorb_paid(v, c)
		opts.append({"label": (Lang.tf("kage_clan_people_ryo", {"clan": CP().cn(c), "village": WR().vn(v), "pop": CP().pop(v, c), "absorb_cost": absorb_cost(v, c)})) + ((Lang.tf("kage_paid", {"paid": paid})) if paid > 0 else ""), "cb": func(): absorb(vid, v, c)})
	if opts.is_empty():
		Hud.dialog(L().t("$beasts_senior_advisor$"), L().t("$kage_right_now_no_clan_another$"), [])
		return
	opts.append({"label": L().t("$beasts_cancel$"), "cb": func(): pass})
	Hud.dialog(L().t("$beasts_senior_advisor$"), L().t("$kage_clans_who_have_turned_against$"), opts)


## Sığınma bedeli parça parça ödenebilir (2026-12-10 Discord: "Uchiha 800k, bir kerede imkânsız"): hazineden ya da kendi cebinden
## ödenen pay klan başına birikir (kayıtta), tamamlanınca klan yerleşir.
static func absorb_paid(fr: String, c: String) -> int:
	return int((Kage.st().get("absorb_paid", {}) as Dictionary).get(fr + "|" + c, 0))


static func _absorb_pay(vid: String, fr: String, c: String, from_treasury: bool) -> void:
	var k: Dictionary = Kage.st()
	if not k.has("absorb_paid"):
		k["absorb_paid"] = {}
	if not CP().clans_of(fr).has(c):   # klan çoktan yerleşti / dağıldı
		return
	var key := fr + "|" + c
	var left := absorb_cost(fr, c) - absorb_paid(fr, c)
	var have: int = int(k["funds"]) if from_treasury else int(Game.profile.get("ryo", 0))
	var pay := mini(left, have)
	if pay <= 0:
		Hud.msg(L().t("$kage_no_money_pay_with$"), Color(1, 0.6, 0.4))
		return
	if from_treasury:
		k["funds"] = int(k["funds"]) - pay
	else:
		Game.profile["ryo"] = int(Game.profile["ryo"]) - pay
	k["absorb_paid"][key] = absorb_paid(fr, c) + pay
	Hud.msg(Lang.tf("kage_clan_refuge_paid_ryo", {"clan": CP().cn(c), "pay": pay, "absorb_paid": absorb_paid(fr, c), "absorb_cost": absorb_cost(fr, c)}), Color(0.95, 0.85, 0.5))
	absorb(vid, fr, c)


static func absorb(vid: String, fr: String, c: String) -> void:
	var cost := absorb_cost(fr, c)
	var k: Dictionary = Kage.st()
	var paid := absorb_paid(fr, c)
	if paid < cost:
		var left := cost - paid
		var po := []
		if int(k["funds"]) > 0:
			po.append({"label": Lang.tf("kage_pay_from_treasury_ryo", {"funds": mini(left, int(k["funds"]))}), "cb": func(): _absorb_pay(vid, fr, c, true)})
		if int(Game.profile.get("ryo", 0)) > 0:
			po.append({"label": Lang.tf("kage_pay_from_own_pocket_ryo", {"ryo": mini(left, int(Game.profile.get("ryo", 0)))}), "cb": func(): _absorb_pay(vid, fr, c, false)})
		po.append({"label": L().t("$akatsuki_later$"), "cb": func(): pass})
		Hud.dialog(L().t("$beasts_senior_advisor$"), Lang.tf("kage_clans_refuge_costs_ryo_paid", {"clan": CP().cn(c), "cost": cost, "paid": paid, "left": left}), po)
		return
	(k.get("absorb_paid", {}) as Dictionary).erase(fr + "|" + c)
	var n: int = CP().pop(fr, c)
	LazyFx.g("ClanFolk").move_clan(c, fr, vid)
	var pd: Dictionary = CP().D()
	if pd.has(fr):
		(pd[fr] as Dictionary).erase(c)
	var r: Dictionary = CP().rec(vid, c)
	r["rel"] = 25   # sığınağı veren Kage'ye minnet
	WR().change(vid, fr, -15)
	for c2 in CP().clans_of(vid):
		if c2 != c:
			CP().change(vid, c2, -3)   # yerleşik klanlar mahalle paylaşımından hoşnut değil
	Kage.add_log(Lang.tf("kage_clan_people_took_refuge_our", {"clan": CP().cn(c), "n": n, "village": WR().vn(fr), "cost": cost}))
	WR()._news(Lang.f("kage_clan_left_took_refuge", {"clan": CP().cn(c), "village": WR().vn(fr), "village2": WR().vn(vid)}))
	Hud.banner(L().t("$kage_new_clan$"), Lang.tf("kage_clan_has_settled_village_people", {"clan": CP().cn(c), "n": n, "village": WR().vn(fr)}), Color(0.95, 0.85, 0.5))


static func _purge_menu(vid: String) -> void:
	var opts := []
	var kc: String = Kage.kage_clan(vid)
	for c in CP().clans_of(vid):
		if c == kc:
			continue
		var cc: String = c
		opts.append({"label": Lang.tf("kage_clan_people_ninja", {"clan": CP().cn(c), "village": CP().pop(vid, c), "village2": LazyFx.g("ClanFolk").ninjas(vid, c).size()}), "cb": func(): _purge_confirm(vid, cc)})
	opts.append({"label": L().t("$beasts_cancel$"), "cb": func(): pass})
	Hud.dialog(L().t("$beasts_senior_advisor$"), L().t("$kage_do_really_want_this_kage$"), opts)


static func _purge_confirm(vid: String, c: String) -> void:
	var plot: bool = int(CP().rec(vid, c).get("plot", 0)) >= 1
	var txt: String = Lang.tf("kage_entire_clan_children_included_single", {"clan": CP().cn(c)})
	if plot:
		txt += "\n" + L().t("$kage_clan_secretly_preparing_coup_council$")
	Hud.dialog(L().t("$beasts_senior_advisor$"), txt, [
		{"label": L().t("$kage_give_order$"), "cb": func(): purge(vid, c)},
		{"label": L().t("$beasts_cancel$"), "cb": func(): pass}])


static func purge(vid: String, c: String) -> void:
	var CF = LazyFx.g("ClanFolk")
	var plot: bool = int(CP().rec(vid, c).get("plot", 0)) >= 1
	var total: int = CP().pop(vid, c)
	var spare: int = 1 if randf() < 0.7 else 0   # kanon: biri hep kurtulur
	var dead: int = CF.kill(vid, c, maxi(0, total - spare), Lang.f("kage_died_massacre", {"clan": CP().cn(c)}))
	var surv := ""
	if spare > 0:
		var left: Array = CF.members(vid, c).filter(func(p): return not p.get("d", false))
		if not left.is_empty():
			surv = CF.pname(left[0], c)
			CP().rec(vid, c)["avenger"] = surv
	var r: Dictionary = CP().rec(vid, c)
	r["seat"] = false
	r["plot"] = 0
	for c2 in CP().clans_of(vid):
		if c2 != c:
			CP().change(vid, c2, -8 if plot else -15)   # korku
	var leaked: bool = randf() < (0.3 if plot else 0.55)
	if leaked:
		Missions._rep(vid, -25)
		for v in WR().GREAT:
			if v != vid:
				WR().change(v, vid, -6)
		WR()._news(Lang.f("kage_rumour_clan_was_wiped_out", {"clan": CP().cn(c)}), Color(1, 0.4, 0.4))
	else:
		WR()._news(Lang.f("kage_clan_vanished_single_night_no", {"clan": CP().cn(c)}), Color(1, 0.55, 0.5))
	var msg: String = Lang.tf("kage_clan_lost_people", {"clan": CP().cn(c), "dead": dead})
	if surv != "":
		msg += " " + Lang.tf("kage_one_survived_they_said_have", {"surv": surv})
	msg += " " + (L().t("$kage_secret_out_people_other_villages$") if leaked else L().t("$kage_secret_safe_for_now$"))
	Kage.add_log(L().t("$kage_destruction_order$") + msg)
	Hud.dialog(L().t("$clans_anbu_commander$"), msg, [])
