extends RefCounted
## Örgütün içi (2026-12-25 kullanıcı: "gerçek bir örgüt yönetiyor hissi olsun"): sağ kol, üye görevleri, bağlılık, ücret, toplantı ve kararlar,
## köylerdeki ajanlar, sığınağa baskın. Dışarıdaki işler OrgSefer'de. Üyeler dünyanın gerçek ninjalarıdır (WorldPeople).
## Kayıt: porg = {sagkol, rapor, karar, karar_t, baskin, ajan {köy: {id, t, yakalandi}}, haber [..], pay, siginan [..], anma [..]}
const GOREV := {
	"akinci": ["$akatsuki_raider$", "$akatsuki_leads_way_expeditions_adds_tenth_their$"],
	"nobetci": ["$combat_sentry$", "$akatsuki_holds_gate_watches_road_raid_warnings$"],
	"sifaci": ["$missions_healer$", "$akatsuki_stays_wounded_they_get_back_their$"],
	"egitmen": ["$progress_trainer$", "$akatsuki_trains_weaker_members_every_day_makes$"],
	"ulak": ["$friends_messenger$", "$akatsuki_travels_village_village_brings_piece_news$"],
}
const PAY := [["$akatsuki_little_members_15$", 0.15, -2], ["$akatsuki_fair_35$", 0.35, 2], ["$akatsuki_generous_members_55$", 0.55, 5]]
const GUN := 300.0         # dünya saati sn: örgütün bir günü (PlayerOrg.TICK ile aynı)
const BASKIN_HABER := 240.0
const BASKIN_NOBET := 420.0
## Konuşma huyu kişinin kimliğinden (hep aynı kişi aynı huyda)
const HUY := ["ates", "sakin", "alayci", "sadik"]

static var _baskin := {}   # sahnedeki baskın: {"nodes"}
static var _ajan_npc := {} # köy -> sahnedeki ajan (Villager)
static var _t := 0.0


static func PO():
	return LazyFx.g("PlayerOrg")


static func OS_():
	return LazyFx.g("OrgSefer")


static func D() -> Dictionary:
	return PO().D()


static func L():
	return LazyFx.g("Lang")


static func huy(p: Dictionary) -> String:
	return HUY[absi(hash(String(p["id"]))) % HUY.size()]


static func gorev(p: Dictionary) -> String:
	return String(p.get("porg_gorev", "akinci"))


static func gorev_ver(p: Dictionary, g: String) -> void:
	p["porg_gorev"] = g


static func olan(g: String) -> Array:
	return PO().members().filter(func(p): return gorev(p) == g and not WorldDay.hurt(p))


static func sagkol() -> Dictionary:
	var p: Dictionary = WorldPeople.get_p(String(D().get("sagkol", "")))
	return p if not p.is_empty() and WorldPeople.alive(p) and p.get("porg", false) else {}


# ------------------------------------------------------------------ sığınak salonu
## Interiors._rogue_hideout çağırır: üyeler sırada dizilmez; herkes işinin başında. [F] ile konuşulur.
static func oda_kur(I) -> void:
	var gezen: Array = OS_()._mesgul_ids()
	var sk := sagkol()
	var ms: Array = PO().members().filter(func(p): return not String(p["id"]) in gezen and not LazyFx.g("Friends").takimda(p))
	var ranza := 0
	var bos := 0
	# ateş başı, erzak rafı, ranza önü, ilan panosu, salon ortası
	const YER := [[5.4, 27.6, 220.0], [-5.4, 16.2, 40.0], [6.2, 30.5, -90.0], [4.6, 41.0, 160.0], [-3.4, 34.0, 120.0], [2.6, 17.4, 200.0], [6.0, 20.0, -60.0]]
	for p in ms:
		var pid := String(p["id"])
		var lk: Dictionary = WorldPeople.look_of(p).duplicate()
		lk["whole"] = true
		var ad := String(p["name"])
		var x := 0.0
		var z := 0.0
		if WorldDay.hurt(p):
			x = 12.0   # alt ranza
			z = 12.2 + 2.95 * (ranza % 5)
			ranza += 1
			I.person("patient", x, z, -90.0, ad, _sozler(p), {"look_extra": lk, "y": 0.45})
		elif not sk.is_empty() and pid == String(sk["id"]):
			x = 1.9
			z = 14.9
			I.person("guard", x, z, 0.0, "%s\n%s" % [ad, L().t("$akatsuki_right_hand$")], _sozler(p), {"look_extra": lk})
		elif gorev(p) == "nobetci":
			x = -1.6
			z = 5.2
			I.person("guard", x, z, 0.0, ad, _sozler(p), {"look_extra": lk})
		elif gorev(p) == "sifaci":
			x = 9.8
			z = 14.0
			I.person("guard", x, z, 90.0, ad, _sozler(p), {"look_extra": lk})
		else:
			if bos >= YER.size():
				continue
			var y: Array = YER[bos]
			bos += 1
			x = float(y[0])
			z = float(y[1])
			I.person("spar" if gorev(p) == "egitmen" else "guard", x, z, float(y[2]), ad, _sozler(p), {"look_extra": lk})
		I.act(x, z, 1.9, "porg_uye", Lang.tf("interiors_f_talk", {"title": ad}), {"pid": pid})
	for sid in D().get("siginan", []):   # sığınanlar (Kakurega): örgüte üye değil, burada yaşar
		var sp: Dictionary = WorldPeople.get_p(String(sid))
		if not sp.is_empty() and WorldPeople.alive(sp) and bos < YER.size():
			var sy: Array = YER[bos]
			bos += 1
			I.person("sitter", float(sy[0]), float(sy[1]), float(sy[2]), String(sp["name"]), ["$akatsuki_slept_through_whole_night_here_first$", "$akatsuki_owe_dont_know_how_ill_pay$"], {"look_extra": WorldPeople.look_of(sp), "floor_sit": true})


static func _sozler(p: Dictionary) -> Array:
	if WorldDay.hurt(p):
		return ["$akatsuki_ill_up_tomorrow_maybe_day_after$", "$akatsuki_who_carried_wasnt$"]
	if OS_().bag(p) < 25:
		return ["...", "$akatsuki_when_will_see_share$", "$akatsuki_some_people_here_bleed_free$"]
	return {"ates": ["$akatsuki_any_new_work_im_rusting_sitting$", "$akatsuki_next_time_ill_front$"],
		"sakin": ["$akatsuki_quiet_outside_quiet_never_good$", "$akatsuki_ive_sharpened_knife_said_prayers$"],
		"alayci": ["$akatsuki_boss_here_everybody_look_busy$", "$akatsuki_if_we_fed_soup_enemy_war$"],
		"sadik": ["$akatsuki_wherever_go_we_go$", "$akatsuki_under_banner_feel_home_first_time$"]}[huy(p)]


## Kapıdan girince: sağ kolun günün özetini yüzüne anlatır (yoksa en eski üye)
static func karsila() -> void:
	var d := D()
	var rp: Array = d.get("rapor", [])
	var kr: Dictionary = d.get("karar", {})
	if rp.is_empty() and kr.is_empty():
		return
	var p := sagkol()
	if p.is_empty():
		var ms: Array = PO().members()
		if ms.is_empty():
			return
		p = ms[0]
	var s: Array = [L().t("$akatsuki_welcome_back_boss$")]
	for r in rp.slice(-3):
		var kim: String = ", ".join(PackedStringArray(r["kim"]))
		if r["ok"]:
			s.append(Lang.tf("akatsuki_job_done_came_back_safe_ryo", {"who": L().t(String(r["ad"])), "who2": kim if kim != "" else L().t("$menus_team_2$"), "n": int(r["kasa"])}))
		else:
			s.append(Lang.tf("akatsuki_job_failed_wont_hide_people_hanging", {"who": L().t(String(r["ad"]))}))
	d["rapor"] = []
	var yarali: Array = PO().members().filter(func(q): return WorldDay.hurt(q))
	if not yarali.is_empty():
		s.append(Lang.tf("akatsuki_lying_bunk_visit_would_mean_lot", {"who": ", ".join(PackedStringArray(yarali.map(func(q): return String(q["name"]))))}))
	var kus: Array = PO().members().filter(func(q): return OS_().bag(q) < 30)
	if not kus.is_empty():
		s.append(Lang.tf("akatsuki_restless_they_sit_apart_night", {"who": String(kus[0]["name"])}))
	if d.has("baskin"):
		s.append(Lang.tf("akatsuki_bad_news_after_us_already_way", {"village": (String(d["baskin"]["ad"]) if d["baskin"].has("ad") else WorldPeople.vname(String(d["baskin"]["vid"])))}))
	var o := []
	if not kr.is_empty():
		s.append(L().t("$akatsuki_there_something_only_can_decide$"))
		o.append({"label": L().t("$akatsuki_call_everyone_table$"), "cb": toplanti})
	o.append({"label": L().t("$akatsuki_well_done_may_go$"), "cb": func(): pass})
	Hud.dialog(String(p["name"]), "\n".join(PackedStringArray(s)), o)


# ------------------------------------------------------------------ üyeyle konuşma
static func konus(pid: String) -> void:
	var p: Dictionary = WorldPeople.get_p(pid)
	if p.is_empty():
		return
	var b: int = OS_().bag(p)
	var hal: String = L().t("$akatsuki_would_give_their_life$") if b >= 80 else (L().t("$akatsuki_trusts$") if b >= 50 else (L().t("$akatsuki_has_their_mind_elsewhere$") if b >= 25 else L().t("$akatsuki_thinking_leaving$")))
	var o := []
	if not WorldDay.hurt(p):
		if String(sagkol().get("id", "")) != pid:
			o.append({"label": L().t("$akatsuki_will_right_hand$"), "cb": func():
				D()["sagkol"] = pid
				OS_().bag(p, 10)
				Hud.dialog(String(p["name"]), L().t("$akatsuki_while_youre_away_nobody_touches_place$"), [])})
		o.append({"label": Lang.tf("akatsuki_change_their_job_now", {"x": L().t(String(GOREV[gorev(p)][0]))}), "cb": func(): _gorev_sec(pid)})
	o.append({"label": L().t("$akatsuki_give_purse_coffer_500_ryo$"), "cb": func():
		if int(D().get("funds", 0)) < 500:
			Hud.dialog(String(p["name"]), L().t("$akatsuki_coffer_empty_know_word_enough_now$"), [])
			return
		D()["funds"] = int(D()["funds"]) - 500
		OS_().bag(p, 8)
		Sfx.play("coin")
		Hud.dialog(String(p["name"]), {"ates": L().t("$akatsuki_ill_buy_new_sword_first_enemy$"), "sakin": L().t("$akatsuki_ill_send_mother_village_thank$"),
			"alayci": L().t("$akatsuki_bribe_accept$"), "sadik": L().t("$akatsuki_im_not_here_money_but_thank$")}[huy(p)], [])})
	o.append({"label": L().t("$friends_give_weapon$"), "cb": func(): LazyFx.g("Friends").weapon_dialog(String(p["name"]), p, func(): pass)})
	o.append({"label": L().t("$akatsuki_back_work$"), "cb": func(): pass})
	Hud.dialog(String(p["name"]), "%s\n\n%s" % [L().t("\"%s\"") % L().t(String(_sozler(p).pick_random())), Lang.tf("akatsuki_power_loyalty_100", {"n": int(p["level"]), "n2": b, "hal": hal}) + ("\n" + L().t("$akatsuki_sees_themselves_as_stronger_than_their$") if LazyFx.g("OrgAlim").boyun_egmez(p) else "")], o)


static func _gorev_sec(pid: String) -> void:
	var p: Dictionary = WorldPeople.get_p(pid)
	var o := []
	for g in GOREV:
		var g2: String = g
		o.append({"label": L().t(String(GOREV[g][0])), "tip": L().t(String(GOREV[g][1])), "cb": func():
			gorev_ver(p, g2)
			Hud.msg(Lang.tf("akatsuki_now", {"who": String(p["name"]), "x": L().t(String(GOREV[g2][0]))}), Color(0.85, 0.9, 1.0))})
	Hud.dialog(String(p["name"]), L().t("$akatsuki_ill_do_whatever_job_give$"), o)


# ------------------------------------------------------------------ kararlar: toplantı masası
## Sıradaki mesele: dünyanın o anki hâlinden doğar. {tur, a, b, ...}
static func _karar_uret() -> Dictionary:
	var ms: Array = PO().members().filter(func(p): return not WorldDay.hurt(p))
	if ms.size() < 2:
		return {}
	var hav := []
	ms.sort_custom(func(a, b): return OS_().bag(a) < OS_().bag(b))
	if OS_().bag(ms[0]) < 40 and int(D().get("funds", 0)) > 2000:
		hav.append({"tur": "calinti", "a": String(ms[0]["id"]), "miktar": int(int(D()["funds"]) * 0.2)})
	hav.append({"tur": "kavga", "a": String(ms[0]["id"]), "b": String(ms[1]["id"])})
	for p in ms:
		if not WorldPeople.is_rogue(p) or String(p.get("village", "")) == "":
			continue
		hav.append({"tur": "aile", "a": String(p["id"]), "vid": String(p["village"])})
		break
	if not Orgs.random_orgs().is_empty():
		hav.append({"tur": "rakip", "ad": String(Orgs.random_orgs()[0]["name"]), "miktar": 2000 + OS_().un() * 10})
	for v in WorldPeople.MAJOR:
		for w in LazyFx.g("WorldRelations").wars_of(v):
			var dv: String = w if w is String else LazyFx.g("WorldRelations").other(String(w), v)
			hav.append({"tur": "savas", "vid": v, "dusman": dv, "miktar": 8000})
			break
	return hav.pick_random()


static func _soz(p: Dictionary, metin: String) -> String:
	return "%s: \"%s\"" % [String(p.get("name", "?")), L().t(metin)]


## Üyeler masanın çevresine oturur, iki kişi ayrı görüş söyler, kararı sen verirsin; karar bağlılıkları oynatır
static func toplanti() -> void:
	var kr: Dictionary = D().get("karar", {})
	if kr.is_empty():
		Hud.dialog(String(D()["name"]), L().t("$akatsuki_nothing_discuss_table_everyone_work$"), [])
		return
	await _masaya_otur()
	var ms: Array = PO().members()
	var a: Dictionary = WorldPeople.get_p(String(kr.get("a", "")))
	var b: Dictionary = WorldPeople.get_p(String(kr.get("b", "")))
	var baska: Array = ms.filter(func(p): return String(p["id"]) != String(kr.get("a", "")) and String(p["id"]) != String(kr.get("b", "")))
	var s1: Dictionary = baska[0] if baska.size() > 0 else ms[0]
	var s2: Dictionary = baska[1] if baska.size() > 1 else ms[-1]
	match String(kr["tur"]):
		"calinti":
			_mesele(Lang.tf("akatsuki_ryo_missing_coffer_everyone_looking", {"n": int(kr["miktar"]), "who": String(a["name"])}) + "\n\n" + _soz(s1, "$akatsuki_who_steals_once_steals_again_show$") + "\n" + _soz(s2, "$akatsuki_did_anyone_ask_why$"), [
				[L().t("$akatsuki_ask_front_everyone_why$"), func():
					OS_().bag(a, 22)
					D()["funds"] = int(D()["funds"]) - int(kr["miktar"]) / 2
					return _soz(a, "$akatsuki_sibling_ill_ashamed_couldnt_say_half$")],
				[L().t("$akatsuki_take_out_their_share_close_matter$"), func():
					OS_().bag(a, -6)
					return _soz(a, "$akatsuki_understood$")],
				[L().t("$akatsuki_throw_them_out$"), func():
					_ayril(a, false)
					for q in PO().members(): OS_().bag(q, 3)
					return _soz(s1, "$akatsuki_right_thing_do$")]])
		"kavga":
			_mesele(Lang.tf("akatsuki_went_each_other_last_night_one", {"who": String(a["name"]), "who2": String(b["name"])}) + "\n\n" + _soz(a, "$akatsuki_if_they_hadnt_fallen_back_nobody$") + "\n" + _soz(b, "$akatsuki_if_hadnt_fallen_back_wed_all$"), [
				[Lang.tf("akatsuki_right", {"who": String(a["name"])}), func():
					OS_().bag(a, 10); OS_().bag(b, -14)
					return _soz(b, "$akatsuki_ill_remember$")],
				[Lang.tf("akatsuki_right", {"who": String(b["name"])}), func():
					OS_().bag(b, 10); OS_().bag(a, -14)
					return _soz(a, "$akatsuki_so_thats_how$")],
				[L().t("$akatsuki_next_time_two_go_together$"), func():
					OS_().bag(a, 4); OS_().bag(b, 4)
					D()["ikili"] = [String(a["id"]), String(b["id"])]
					return _soz(s1, "$akatsuki_now_thats_what_call_boss$")]])
		"aile":
			var vn := WorldPeople.vname(String(kr["vid"]))
			_mesele(Lang.tf("akatsuki_got_letter_family_left_behind_village", {"who": String(a["name"]), "x": vn}) + "\n\n" + _soz(s1, "$akatsuki_could_trap_exactly_what_theyre_waiting$") + "\n" + _soz(s2, "$akatsuki_tomorrow_will_familys_turn$"), [
				[L().t("$akatsuki_well_get_them_out_there$"), func():
					OS_().bag(a, 30)
					for q in PO().members(): OS_().bag(q, 4)
					var o: Dictionary = OS_()._is("in", "B", Missions._near_spot(OS_()._koy_xy(String(kr["vid"])), 450, 800, true), "$akatsuki_rescue_family$", "$akatsuki_family_held_outpost_outside_village_scatter$", [String(a["name"])], {"kasa": 0})
					OS_().isler().append(o)
					return _soz(a, "$akatsuki_ill_never_forget_as_long_as$")],
				[L().t("$akatsuki_send_money_get_them_across_border$"), func():
					if int(D().get("funds", 0)) < 3000:
						OS_().bag(a, -6)
						return _soz(a, "$akatsuki_coffer_doesnt_have_much_know$")
					D()["funds"] = int(D()["funds"]) - 3000
					OS_().bag(a, 16)
					return _soz(a, "$akatsuki_theyre_already_their_way_thank_boss$")],
				[L().t("$akatsuki_theres_nothing_we_can_do$"), func():
					OS_().bag(a, -30)
					return Lang.tf("akatsuki_gets_up_table_nobody_says_word", {"who": String(a["name"])})]])
		"rakip":
			_mesele(Lang.tf("akatsuki_sent_messenger_everyone_who_works_these", {"who": String(kr["ad"]), "n": int(kr["miktar"])}) + "\n\n" + _soz(s1, "$akatsuki_lets_cut_off_messengers_ear_send$") + "\n" + _soz(s2, "$akatsuki_not_ready_yet_we_pay_year$"), [
				[L().t("$akatsuki_pay$"), func():
					D()["funds"] = maxi(0, int(D().get("funds", 0)) - int(kr["miktar"]))
					D()["un"] = maxi(0, OS_().un() - 15)
					return _soz(s1, "$akatsuki_theyll_talk_about_villages$")],
				[L().t("$akatsuki_let_them_come_take$"), func():
					D()["un"] = OS_().un() + 15
					D()["baskin"] = {"vid": "", "ad": String(kr["ad"]), "t": Aging.clock() + _uyari_sure(), "n": 5}
					return _soz(s1, "$akatsuki_ill_reinforce_gate$")]])
		"savas":
			_mesele(Lang.tf("akatsuki_war_sent_word_secret_they_want", {"village": WorldPeople.vname(String(kr["vid"])), "village2": WorldPeople.vname(String(kr["dusman"])), "village3": WorldPeople.vname(String(kr["vid"])), "n": int(kr["miktar"])}) + "\n\n" + _soz(s1, "$akatsuki_big_money_big_grave$") + "\n" + _soz(s2, "$akatsuki_village_wins_will_owe_us$"), [
				[L().t("$akatsuki_accept$"), func():
					var o2: Dictionary = OS_()._is("in", "A", Missions._near_spot(OS_()._koy_xy(String(kr["dusman"])), 600, 1000, true), "$akatsuki_war_contract$", "$akatsuki_scatter_vanguard_camp_border$", [WorldPeople.vname(String(kr["dusman"]))], {"kasa": int(kr["miktar"])})
					OS_().isler().append(o2)
					return _soz(s2, "$akatsuki_job_board_lets_take_best_us$")],
				[L().t("$akatsuki_not_our_war$"), func():
					for q in PO().members(): OS_().bag(q, 2)
					return _soz(s1, "$akatsuki_wise$")]])
	D().erase("karar")
	D()["karar_t"] = Aging.clock() + GUN * randf_range(2.0, 4.0)


static func _mesele(metin: String, sec: Array) -> void:
	var o := []
	for s in sec:
		var cb: Callable = s[1]
		o.append({"label": String(s[0]), "cb": func():
			var cevap = cb.call()
			Hud.dialog(String(D()["name"]), String(cevap), [])
			Game.save_soon()})
	Hud.dialog(L().t("$akatsuki_meeting$"), metin, o)


## Salondaki üyeler masanın çevresine yürür / oturur (sahne: gerçek kişiler, 2 sn)
static func _masaya_otur() -> void:
	var I = Interiors.inst
	if I == null or I.inside != "rogue_hideout":
		return
	var adlar: Array = PO().members().filter(func(p): return not WorldDay.hurt(p)).map(func(p): return String(p["name"]))
	var i := 0
	for v in I.npcs:
		if not is_instance_valid(v) or not String(v.display_override).split("\n")[0] in adlar:
			continue
		var a := PI * (0.15 + 0.7 * i / maxf(1.0, adlar.size() - 1.0))
		var q: Vector3 = I.L(cos(a) * 2.7, 0.05, 13.5 + sin(a) * 2.3)
		v.home = q
		v.goal = q
		v.fixed_face = false
		i += 1
		if i >= 8:
			break
	await I.get_tree().create_timer(2.0).timeout


# ------------------------------------------------------------------ ücret, bağlılık, gün
static func pay_i() -> int:
	return clampi(int(D().get("pay", 1)), 0, PAY.size() - 1)


static func ucret() -> int:
	var s := 0.0
	for p in PO().members():
		s += float(p["level"]) * 2.0 + pow(maxf(0.0, float(p["level"]) - 100.0), 2.0) / 20.0   # usta ninja pahalıdır
	return int(s * (0.6 if yapi("ambar") else 1.0))   # ambar: karnı tok adam daha azına razı


# ------------------------------------------------------------------ sığınağın gelişimi (görünür yapılar)
const YAPI := {
	"kule": ["$akatsuki_watchtower$", 6000, "$akatsuki_raid_warnings_come_three_minutes_earlier$"],
	"ambar": ["$akatsuki_food_store$", 5000, "$akatsuki_members_eat_well_daily_wages_drop$"],
	"talim": ["$akatsuki_training_ground$", 8000, "$akatsuki_every_member_weaker_than_grows_little$"],
	"sifa": ["$akatsuki_healing_corner$", 7000, "$akatsuki_wounded_get_back_their_feet_twice$"],
}
## yapı -> avludaki yeri [sağ, ön, dönüş]
const YAPI_YER := {"kule": [-12.5, 15.0, 0.5], "ambar": [-13.4, 8.2, 1.2], "talim": [10.4, 18.6, -0.5]}


static func yapi(ad: String) -> bool:
	return ad in (D().get("yapi", []) as Array)


static func yapi_kur(ad: String) -> String:
	var f := int(YAPI[ad][1])
	var kasa := int(D().get("funds", 0))
	if kasa + int(Game.profile.get("ryo", 0)) < f:
		return Lang.tf("misc_not_enough_money_ryo_needed", {"build_cost": f})
	D()["funds"] = maxi(0, kasa - f)
	if f > kasa:
		Progress.add_ryo(-(f - kasa))
	(D().get_or_add("yapi", []) as Array).append(ad)
	for p in PO().members():
		OS_().bag(p, 3)
	if is_instance_valid(Orgs._hideout_node):   # avlu yeni hâliyle kurulur
		Orgs._hideout_node.queue_free()
		Orgs._hideout_node = null
	return Lang.tf("akatsuki_built_people_gather_around_slapping_each", {"who": L().t(String(YAPI[ad][0]))})


## Orgs._ensure_hideout çağırır: sancak + kurulan yapılar mağara ağzının önünde
static func avlu_kur(kok: Node3D, agiz: Vector3, fz: Vector3, fx: Vector3) -> void:
	if not PO().exists():
		return
	var PR = load("res://scripts/world/parsel.gd")
	var ters: Transform3D = kok.global_transform.affine_inverse()
	var koy := func(ad: String, x: float, z: float, a: float) -> void:
		var q: Vector3 = agiz + fx * x + fz * z
		q.y = Game.ground_height(q.x, q.z)
		PR.bosalt(q.x, q.z, 5.0)
		Orgs.hideout_model(kok, ad, ters * q, a, 200.0, 0.0)
	koy.call("og_sancak_%s_%s" % [String(D()["goal"]), String(D().get("renk", "kan"))], 2.4, 5.0, PI)
	for y in YAPI_YER:
		if yapi(String(y)):
			var k: Array = YAPI_YER[y]
			koy.call("og_" + String(y), float(k[0]), float(k[1]), float(k[2]))


## Salonun içindeki parçalar: şifa köşesi ranzaların başında, anma duvarı ateşin karşısında (ölen üyelerin adları tahtalarda)
static func salon_esya(I) -> void:
	if yapi("sifa"):
		_ic(I, "og_sifa", 9.6, 11.0, PI)
	var an: Array = D().get("anma", [])
	if an.is_empty():
		return
	_ic(I, "og_anma", 6.9, 36.6, -PI * 0.5)
	for i in mini(10, an.size()):
		var l := Label3D.new()
		l.text = String(an[an.size() - 1 - i]).replace(" ", "\n")
		l.font_size = 40
		l.pixel_size = 0.0022
		l.modulate = Color(0.16, 0.1, 0.06)
		l.outline_size = 0
		I.room.add_child(l)
		l.global_position = I.L(6.9 - 0.125, 1.72 - int(i / 5) * 0.68, 36.6 + (-1.2 + (i % 5) * 0.6))
		l.rotation.y = -PI * 0.5
	I.act(5.4, 36.6, 2.0, "porg_anma", L().t("$akatsuki_stand_memorial_wall$"))


static func _ic(I, ad: String, x: float, d: float, a: float) -> void:
	var n: Node3D = (load("res://assets/world_bl/siginak/%s.glb" % ad) as PackedScene).instantiate()
	I.room.add_child(n)
	n.global_position = I.L(x, 0.0, d)
	n.rotation.y = a


static func anma() -> void:
	var an: Array = D().get("anma", [])
	for p in PO().members():
		if Aging.clock() > float(D().get("anma_t", 0.0)):
			OS_().bag(p, 3)
	D()["anma_t"] = Aging.clock() + GUN * 4.0
	Hud.dialog(L().t("$akatsuki_memorial_wall$"), "%s\n\n%s" % [", ".join(PackedStringArray(an)), L().t("$akatsuki_light_one_candles_footsteps_stop_behind$")], [])


static func _ayril(p: Dictionary, hain: bool) -> void:
	(D()["members"] as Array).erase(String(p["id"]))
	p.erase("porg")
	if String(D().get("sagkol", "")) == String(p["id"]):
		D().erase("sagkol")
	if hain:
		var al := int(int(D().get("funds", 0)) * 0.3)
		D()["funds"] = int(D().get("funds", 0)) - al
		WorldPeople.log_event(p, Lang.f("akatsuki_ran_off_coffer", {"who": String(D()["name"])}))
		Hud.banner(L().t("$friends_betrayal$"), Lang.tf("akatsuki_took_ryo_coffer_night_fled_they", {"who": String(p["name"]), "n": al}), Color(0.95, 0.35, 0.3))
		D()["hain"] = String(p["id"])
		var vid := String(p.get("village", ""))
		if vid != "" and not D().has("baskin"):   # yerini köyüne satar
			D()["baskin"] = {"vid": vid, "t": Aging.clock() + GUN * 1.5, "n": 5}
	else:
		Hud.msg(Lang.tf("akatsuki_left_organization", {"who": String(p["name"])}), Color(0.95, 0.7, 0.6), 6.0)


## PlayerOrg.tick her gün çağırır
static func gun() -> void:
	var d := D()
	var ms: Array = PO().members()
	# ücret: kasada varsa ödenir, yoksa herkes küser
	var u := ucret()
	if int(d.get("funds", 0)) >= u:
		d["funds"] = int(d["funds"]) - u
	elif not ms.is_empty():
		for p in ms:
			OS_().bag(p, -4)
		Hud.msg(Lang.tf("akatsuki_there_no_money_coffer_wages_ryo", {"n": u}), Color(0.95, 0.65, 0.5), 6.0)
	var sif := (1 if not olan("sifaci").is_empty() else 0) + (1 if yapi("sifa") else 0)
	for p in ms:
		if WorldDay.hurt(p):
			p["hurt_t"] = float(p["hurt_t"]) - GUN * sif
		elif yapi("talim") and int(p["level"]) < int(Game.profile.get("level", 1)):
			p["level"] = int(p["level"]) + 1
	for eg in olan("egitmen"):
		for p in ms:
			if int(p["level"]) < int(eg["level"]) - 10:
				p["level"] = int(p["level"]) + 1
	if not olan("ulak").is_empty():
		haber_ekle(false)
	for vid in d.get("ajan", {}):
		_ajan_gun(String(vid))
	LazyFx.g("OrgAlim").gun()
	# en küskün üye: gider ya da kasayla kaçar
	for p in ms:
		if OS_().bag(p) <= 8 and String((d.get("duello", {}) as Dictionary).get("pid", "")) != String(p["id"]):
			_ayril(p, int(p["level"]) >= 60 and huy(p) != "sadik")
			break
	if not d.has("karar") and Aging.clock() >= float(d.get("karar_t", 0.0)) and ms.size() >= 2:
		var k := _karar_uret()
		if not k.is_empty():
			d["karar"] = k
			Hud.msg(L().t("$akatsuki_word_right_hand_matter_hideout_waiting$") if not sagkol().is_empty() else L().t("$akatsuki_matter_hideout_waiting_decision$"), Color(0.95, 0.85, 0.55), 6.0)
	_baskin_dogur()


# ------------------------------------------------------------------ ajanlar ve haber
static func ajan_yolla(pid: String, vid: String) -> void:
	(D().get_or_add("ajan", {}) as Dictionary)[vid] = {"id": pid, "t": Aging.clock(), "iz": 0}
	Hud.msg(Lang.tf("akatsuki_put_disguise_set_out_drop_village", {"who": String(WorldPeople.get_p(pid)["name"]), "village": WorldPeople.vname(vid)}), Color(0.85, 0.8, 1.0), 6.0)


static func ajan_cek(vid: String) -> void:
	(D()["ajan"] as Dictionary).erase(vid)


## Her gün: ajan haber yollar; uzun süre aynı köyde kalan ajanın izi birikir (panoda görünür), 10'da yakalanır. Geri çekmek senin kararın.
static func _ajan_gun(vid: String) -> void:
	var a: Dictionary = D()["ajan"][vid]
	if a.get("yakalandi", false):
		return
	a["iz"] = int(a.get("iz", 0)) + 1
	haber_ekle(false, vid)
	if int(a["iz"]) >= 10:
		a["yakalandi"] = true
		D().erase("isler")   # kurtarma işi panoya düşer
		var p: Dictionary = WorldPeople.get_p(String(a["id"]))
		Hud.banner(L().t("$akatsuki_agent_captured$"), Lang.tf("akatsuki_seized_they_must_freed_before_they", {"who": String(p["name"]), "village": WorldPeople.vname(vid)}), Color(0.95, 0.45, 0.35))


## Haber dünyanın gerçek kaydından: savaş niyeti, Akatsuki'nin hedefi, kuyruklunun yeri, Bingo'daki kaçağın yeri
static func haber_ekle(degerli: bool, vid := "") -> void:
	var h: Array = D().get_or_add("haber", [])
	var hav := []
	if WorldAkatsuki.exists():
		for k in (WorldAkatsuki.D().get("assign", {}) as Dictionary):
			hav.append({"tur": "aka", "canavar": String(WorldAkatsuki.D()["assign"][k]), "deger": 5000})
	for id in WorldAkatsuki._free_beasts():
		hav.append({"tur": "canavar", "canavar": String(id), "deger": 3000})
	for e in Missions._bingo()["list"]:
		if String(e.get("status", "")) == "alive" and Missions.bounty_trackable(int(e["id"])):
			hav.append({"tur": "kacak", "bid": int(e["id"]), "ad": String(e.get("name", e.get("alias", "?"))), "deger": 1500})
	var WR = LazyFx.g("WorldRelations")
	for v in ([vid] if vid in WorldPeople.MAJOR else WorldPeople.MAJOR):
		for q in WorldPeople.MAJOR:
			if q != v and int(WR.rel(v, q)) < -45:
				hav.append({"tur": "savas", "vid": v, "dusman": q, "deger": 4000})
	hav = hav.filter(func(x): return not h.any(func(y): return String(y["tur"]) == String(x["tur"]) and str(y.get("canavar", y.get("bid", y.get("vid", "")))) == str(x.get("canavar", x.get("bid", x.get("vid", ""))))))
	if hav.is_empty():
		return
	hav.sort_custom(func(a, b): return int(a["deger"]) > int(b["deger"]))
	h.append(hav[0] if degerli else hav.pick_random())
	while h.size() > 6:
		h.pop_front()


static func haber_yazi(x: Dictionary) -> String:
	match String(x["tur"]):
		"aka": return Lang.tf("akatsuki_akatsuki_team_after", {"beast": TailedBeasts._bname(String(x["canavar"]))})
		"canavar": return Lang.tf("akatsuki_den_known", {"beast": TailedBeasts._bname(String(x["canavar"]))})
		"kacak": return Lang.tf("akatsuki_hiding_place_wanted_known", {"who": String(x["ad"])})
		"savas": return Lang.tf("akatsuki_preparing_war_against", {"village": WorldPeople.vname(String(x["vid"])), "village2": WorldPeople.vname(String(x["dusman"]))})
	return ""


## Haberi kullan: haritada gerçek yer işaretlenir (savaş haberi: hedef köyü uyarmak = o köyle dostluk)
static func haber_kullan(x: Dictionary) -> void:
	(D()["haber"] as Array).erase(x)
	match String(x["tur"]):
		"kacak":
			Missions.track_bounty(int(x["bid"]))
		"savas":
			Kage.change_relation(String(x["dusman"]), 20)
			Hud.msg(Lang.tf("akatsuki_has_warned_border_watch_doubled_they", {"village": WorldPeople.vname(String(x["dusman"]))}), Color(0.8, 0.95, 0.8), 6.0)
		_:
			var w: Vector3 = TailedBeasts.where_is(String(x["canavar"]))
			if w != Vector3.INF:
				Game.profile["waypoint"] = [w.x, w.y, w.z, TailedBeasts._bname(String(x["canavar"]))]
				Game.profile["track"] = "waypoint"


static func haber_sat(x: Dictionary) -> void:
	(D()["haber"] as Array).erase(x)
	D()["funds"] = int(D().get("funds", 0)) + int(x["deger"])
	Sfx.play("coin")
	Hud.msg(Lang.tf("akatsuki_news_sold_ryo_into_coffer", {"n": int(x["deger"])}), Color(0.95, 0.85, 0.5))


## Ajan köyde gerçekten durur: oyuncu o köydeyken çay evinin önünde kılık değiştirmiş üye, [F] ile yüz yüze rapor
static func _ajan_sahne() -> void:
	var pl: Node3D = Game.player
	for vid in D().get("ajan", {}):
		var a: Dictionary = D()["ajan"][vid]
		var n = _ajan_npc.get(vid)
		var burada: bool = not a.get("yakalandi", false) and Vector2(float(OS_()._koy_xy(vid)[0]), float(OS_()._koy_xy(vid)[1])).distance_to(Game.to_map(pl.global_position)) < float(Game.village(vid).get("r", 200)) * 1.2
		if not burada:
			if is_instance_valid(n):
				n.queue_free()
				_ajan_npc.erase(vid)
			continue
		if is_instance_valid(n) or OS_()._icerde():
			continue
		var kapi := Vector3.INF
		for it in Interact.items:
			if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["teahouse", "ramen", "inn"] and (it["pos"] as Vector3).distance_to(pl.global_position) < 400.0:
				kapi = it["pos"]
				break
		if kapi == Vector3.INF:
			continue
		var p: Dictionary = WorldPeople.get_p(String(a["id"]))
		var v := Villager.new()
		v.role = "keeper"
		v.display_override = L().t("$akatsuki_traveller$")
		var lk: Dictionary = WorldPeople.look_of(p).duplicate()
		for k in ["set", "band", "band_style", "outer_style"]:
			lk.erase(k)
		v.look_extra = lk
		v.stay = true
		pl.get_tree().current_scene.add_child(v)
		var q: Vector3 = Missions.open_ground(kapi + (pl.global_position - kapi).normalized() * 4.0, 8.0)
		v.global_position = q
		v.home = q
		_ajan_npc[vid] = v
		Interact.add({"pos": q, "radius": 2.4, "kind": "porg_ajan", "vid": vid, "npc": v, "label": L().t("$akatsuki_sit_down_next_traveller$")})


static func ajan_konus(vid: String) -> void:
	var a: Dictionary = (D().get("ajan", {}) as Dictionary).get(vid, {})
	if a.is_empty():
		return
	var p: Dictionary = WorldPeople.get_p(String(a["id"]))
	var iz := int(a.get("iz", 0))
	var hal: String = L().t("$akatsuki_nobody_suspects_thing$") if iz < 4 else (L().t("$akatsuki_same_guard_has_sitting_same_table$") if iz < 8 else L().t("$akatsuki_theyre_breathing_down_neck_pull_out$"))
	var o := []
	if not a.get("yuzyuze", false):
		o.append({"label": L().t("$akatsuki_what_did_learn$"), "cb": func():
			a["yuzyuze"] = true
			haber_ekle(true, vid)
			var h: Array = D().get("haber", [])
			Hud.dialog(String(p["name"]), Lang.tf("akatsuki_turning_their_cup_they_whisper", {"x": (haber_yazi(h[-1]) if not h.is_empty() else "...")}), [])})
	o.append({"label": L().t("$akatsuki_job_done_return_hideout$"), "cb": func():
		ajan_cek(vid)
		OS_().bag(p, 6)
		Hud.dialog(String(p["name"]), L().t("$akatsuki_ill_pay_bill_leave_first$"), [])})
	o.append({"label": L().t("$akatsuki_careful$"), "cb": func(): pass})
	Hud.dialog(L().t("$akatsuki_traveller$"), hal, o)


# ------------------------------------------------------------------ sığınağa baskın
## Kime zarar verdiysen o gelir: köy seferleri ve ün düşmanlık biriktirir; haber (ulak / nöbetçi) baskından önce ulaşır
static func _uyari_sure() -> float:
	return (BASKIN_NOBET if not olan("nobetci").is_empty() else BASKIN_HABER) + (180.0 if yapi("kule") else 0.0)


static func _baskin_dogur() -> void:
	var d := D()
	if d.has("baskin") or OS_().un() < 60 or Missions.quiet():
		return
	d["kin"] = int(d.get("kin", 0)) + 1
	if int(d["kin"]) < 8:   # sekiz günde bir
		return
	d["kin"] = 0
	var vid := String(d.get("target", ""))
	if vid == "":
		vid = String(Orgs.flags().get("rogue_from", "")) if Orgs.is_rogue() else ""
	if vid == "":
		var kotu: Array = WorldPeople.MAJOR.filter(func(v): return v != Progress.home())
		kotu.sort_custom(func(a, b): return int(LazyFx.g("WorldRelations").rel(Progress.home(), a)) < int(LazyFx.g("WorldRelations").rel(Progress.home(), b)))
		vid = String(kotu[0])
	d["baskin"] = {"vid": vid, "t": Aging.clock() + _uyari_sure(), "n": 3 + OS_().rutbe()}
	var hp: Vector3 = Orgs.hideout_pos()
	Hud.banner(L().t("$akatsuki_hideout_will_raided$"), Lang.tf("akatsuki_sent_out_team_they_know_where", {"village": WorldPeople.vname(vid)}), Color(0.95, 0.45, 0.35))
	Game.profile["waypoint"] = [hp.x, hp.y, hp.z, L().t("$misc_organizations_hideout$")]
	Game.profile["track"] = "waypoint"


static func _baskin_tick() -> void:
	var d := D()
	if not d.has("baskin"):
		return
	var b: Dictionary = d["baskin"]
	var hp: Vector3 = Orgs.hideout_pos()
	var kim: String = String(b["ad"]) if b.has("ad") else WorldPeople.vname(String(b["vid"]))
	if _baskin.is_empty():
		if Aging.clock() < float(b["t"]):
			return
		if not OS_()._icerde() and Game.player.global_position.distance_to(hp) < 220.0:
			if Missions.quiet() and Missions.active().get("porg_is", "") == "":
				b["t"] = Aging.clock() + 30.0   # başka bir işin ortasındasın: kapıya biraz geç varırlar
			else:
				_baskin_kur(b, hp, kim)
			return
		if OS_()._icerde() and Interiors.inst.inside == "rogue_hideout":
			if not b.has("cagri"):
				b["cagri"] = true
				Hud.msg(L().t("$akatsuki_sentry_runs_theyre_gate$"), Color(1.0, 0.5, 0.4), 6.0)
			if Aging.clock() < float(b["t"]) + 60.0:
				return
		# yetişemedin: içeridekilerin gücü konuşur
		var biz := 0.0
		for p in OS_().bosta():
			biz += float(p["level"])
		var onlar := float(OS_().KISI_GUC[OS_().RK[OS_().rutbe()]]) * float(b["n"])
		d.erase("baskin")
		if biz >= onlar:
			d["un"] = OS_().un() + 12
			Hud.msg(Lang.tf("akatsuki_hideout_raided_but_people_drove_off", {"who": kim}), Color(0.8, 0.95, 0.8), 6.0)
		else:
			var al := int(int(d.get("funds", 0)) * 0.4)
			d["funds"] = int(d.get("funds", 0)) - al
			for p in OS_().bosta().slice(0, 2):
				p["hurt_t"] = Aging.clock() + OS_().YARA
			Hud.banner(L().t("$akatsuki_hideout_raided$"), Lang.tf("akatsuki_team_took_ryo_coffer_there_wounded", {"who": kim, "n": al}), Color(0.95, 0.35, 0.3))
		return
	var canli: Array = (_baskin["nodes"] as Array).filter(func(e): return is_instance_valid(e) and not e.is_dead())
	if canli.is_empty() or Game.player.is_dead():
		var ok: bool = canli.is_empty()
		for e in canli:
			e.queue_free()
		for e in _baskin["biz"]:
			var pid: String = String(e.get_meta("porg_uye", "")) if is_instance_valid(e) else ""
			if pid != "" and not OS_()._dusen.has(pid):   # ayakta kalan içeri döner; düşenin yarası hâlâ sarılabilir
				OS_()._gonder(pid)
		_baskin = {}
		d.erase("baskin")
		if ok:
			d["un"] = OS_().un() + 25
			for p in PO().members():
				OS_().bag(p, 6)
			Hud.banner(L().t("$kage_raid_repelled$"), Lang.tf("akatsuki_team_fell_gate_people_want_lift", {"who": kim}), Color(0.75, 0.95, 0.7))


static func _baskin_kur(b: Dictionary, hp: Vector3, kim: String) -> void:
	var nodes := []
	var biz := []
	var ag: Node3D = Orgs._hideout_node
	var on: Vector3 = ag.global_transform.basis.z.normalized() if is_instance_valid(ag) else Vector3.BACK
	var lv := int(OS_().KISI_GUC[OS_().RK[OS_().rutbe()]])
	var gercek: Array = WorldDay.war_party(String(b["vid"]), int(b["n"])) if String(b["vid"]) != "" else []
	for i in int(b["n"]):
		var e: Enemy
		if i < gercek.size():
			e = Kage._real_ninja(gercek[i], "enemy")
		else:
			var a: Dictionary = Enemy.archetype("rogue", i)
			a["respawn"] = false
			if String(b["vid"]) != "":
				a["look"] = Missions._uniform(a["look"], String(b["vid"]))
			Enemy.arm(a)
			LazyFx.g("Stats").npc_ninja(a, lv)
			e = Enemy.new()
			e.setup(a)
		Game.player.get_tree().current_scene.add_child(e)
		var q: Vector3 = Missions.open_ground(hp + on * 45.0 + Vector3(cos(i * 1.3), 0, sin(i * 1.3)) * 7.0, 15.0)
		e.global_position = q
		e.home = hp
		e.wander_to = hp + on * 6.0
		nodes.append(e)
	var i2 := 0
	for p in OS_().bosta().slice(0, 4):
		if Orgs._on_stage(String(p["id"])):
			continue
		var m: Enemy = OS_()._uye_dogur(String(p["id"]), hp + on * 5.0 + Vector3(cos(i2 * 1.6), 0, sin(i2 * 1.6)) * 4.0)
		OS_()._ekip[String(p["id"])] = m
		biz.append(m)
		i2 += 1
	_baskin = {"nodes": nodes, "biz": biz}
	Hud.banner(L().t("$kage_raid$"), Lang.tf("akatsuki_gate_hideout", {"who": kim}), Color(0.95, 0.3, 0.25))


# ------------------------------------------------------------------ darbeden sonra: tahta kim oturacak
static func tahta_kim(vid: String) -> void:
	var ms: Array = PO().members().filter(func(p): return not WorldDay.hurt(p))
	ms.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var o := []
	for p in ms.slice(0, 5):
		var pid := String(p["id"])
		o.append({"label": Lang.tf("akatsuki_power_loyalty", {"who": String(p["name"]), "n": int(p["level"]), "n2": OS_().bag(p)}), "cb": func(): PO().tahta(vid, pid)})
	var ic: Dictionary = WorldPeople.get_p(String(D().get("icerden", "")))
	if not ic.is_empty() and WorldPeople.alive(ic) and String(ic["village"]) == vid:
		var iid := String(ic["id"])
		o.append({"label": Lang.tf("akatsuki_child_village", {"who": String(ic["name"])}), "tip": L().t("$akatsuki_people_accept_them_they_pay_no$"), "cb": func(): PO().tahta(vid, iid)})
	if o.is_empty():
		PO().tahta(vid, "")
		return
	Hud.dialog(L().t("$akatsuki_seat_empty$"), Lang.tf("akatsuki_kage_has_fallen_their_knees_everyone", {"village": WorldPeople.vname(vid)}), o)


static func tick(dt: float) -> void:
	if Game.player == null or not is_instance_valid(Game.player):
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.5
	_ajan_sahne()
	_baskin_tick()


static func sifirla() -> void:
	_baskin = {}
	_ajan_npc.clear()
