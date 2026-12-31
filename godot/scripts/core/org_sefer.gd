extends RefCounted
## Örgüt seferleri (2026-12-25 kullanıcı: "organizasyon kurma... doğru düzgün hiçbirinin işlevi yok, yapılan her şeyi görelim, oynayalım;
## gerçek bir örgüt yönetiyor hissi olsun"). Eskiden örgüt 5 dakikada bir kasaya para ekler ve zar atardı. Artık her iş dünyada bir yerde:
##  · BAŞINA GEÇ: seçtiğin üyeler yanında yürür, işi birlikte yaparsınız (Missions görevi / gerçek kaçak / gerçek kuyruklu canavar / darbe).
##  · TAKIMI YOLLA: üyeler sığınaktan ayrılır, işin yerine gider. Oraya gidersen onları dövüşürken bulursun; gitmezsen güçleri konuşur (zar yok:
##    yetip yetmeyeceği yola çıkmadan yazar). Dönünce sağ kolun anlatır.
##  · DÜŞEN ÜYE: yere çöker, kan kaybeder. [F] ile yarasını sararsan sığınakta yatar; KAN süresinde kimse yetişmezse gerçekten ölür.
## Kayıt: porg = {isler, aktif, yolda, rapor, un, destek, iz, kapan, ...}
const RK := ["C", "B", "A", "S"]
const UN_ESIK := [0, 60, 180, 420]          # örgütün ünü -> gelen işin rütbesi
const KISI_GUC := {"C": 35, "B": 65, "A": 105, "S": 160}
const KALABALIK := {"C": 3, "B": 3, "A": 4, "S": 4}
const KASA := {"C": 1200, "B": 3500, "A": 9000, "S": 20000}
const UN := {"C": 10, "B": 18, "A": 30, "S": 50}
const EKIP_MAX := 3
const YENILE := 900.0      # işler bu kadar saatte bir yenilenir (dünya saati sn)
const KAN := 45.0          # düşen üyeye yetişme süresi
const YARA := 600.0        # sarılan üyenin sığınakta yattığı süre
const DARBE_DESTEK := 40   # darbe için hedef köyde gereken destek

static var _ekip := {}     # kişi -> sahnedeki üye (Enemy)
static var _dusen := {}    # kişi -> {"t", "item"}
static var _sahne := {}    # yoldaki takımın dövüşü: {"y", "biz", "onlar"}
static var _darbe := {}    # {"vid", "kage", "muhafiz"}
static var _t := 0.0


static func PO():
	return LazyFx.g("PlayerOrg")


static func D() -> Dictionary:
	return PO().D()


static func L():
	return LazyFx.g("Lang")


static func un() -> int:
	return int(D().get("un", 0))


static func rutbe() -> int:
	var r := 0
	for i in UN_ESIK.size():
		if un() >= int(UN_ESIK[i]):
			r = i
	return r


static func hq() -> Array:
	var m: Vector2 = Game.to_map(Orgs.hideout_pos())
	return [m.x, m.y]


static func aktif() -> Dictionary:
	return D().get("aktif", {})


static func _mesgul_ids() -> Array:
	var o: Array = (aktif().get("ids", []) as Array).duplicate()
	for y in D().get("yolda", []):
		o.append_array(y["ids"])
	for v in (D().get("ajan", {}) as Dictionary).values():
		o.append(String(v["id"]))
	return o


## Sefere çıkabilecek üyeler: yaralı, yolda ya da başka köyde ajan olmayan
static func bosta() -> Array:
	var m := _mesgul_ids()
	return PO().members().filter(func(p): return not String(p["id"]) in m and not WorldDay.hurt(p))


# ------------------------------------------------------------------ iş listesi
static func isler() -> Array:
	var d := D()
	var w: Dictionary = d.get("isler", {})
	if w.is_empty() or Aging.clock() >= float(w.get("t", 0.0)) or String(w.get("amac", "")) != String(d["goal"]):
		d["isler"] = {"t": Aging.clock() + YENILE, "amac": String(d["goal"]), "l": _uret(String(d["goal"]))}
	return d["isler"]["l"]


static func _is(tur: String, rk: String, yer: Array, ad: String, metin: String, arg := [], ek := {}) -> Dictionary:
	var o := {"id": "s%d_%d" % [int(Aging.clock()), randi() % 100000], "tur": tur, "rk": rk, "yer": yer, "ad": ad, "metin": metin, "arg": arg,
		"guc": int(KISI_GUC[rk]) * int(KALABALIK[rk]), "kasa": int(KASA[rk])}
	o.merge(ek, true)
	return o


static func adi(o: Dictionary) -> String:
	return L().t(String(o["ad"]))


static func yazi(o: Dictionary) -> String:
	return Lang.t(Lang.fmt(o["metin"], o["arg"]) if not (o["arg"] as Array).is_empty() else String(o["metin"]))


static func bolge(o: Dictionary) -> String:
	return L().t(Game.region_name(Game.from_map(Vector2(float(o["yer"][0]), float(o["yer"][1])))))   # cümlenin içine giriyor: kendisi çevrilmezse İngilizcede "Ateş Ülkesi" kalıyordu


static func _rk(i := -1) -> String:
	var r := rutbe()
	return RK[r] if i < 0 else RK[mini(i, r)]


static func _yer(kelime: Array, dmin: float, dmax: float) -> Array:
	var p = Missions._poi(kelime, hq(), dmax)
	return p if p != null else Missions._near_spot(hq(), dmin, dmax * 0.6, true)


static func _uret(amac: String) -> Array:
	var o := []
	var r2 := randi() % (rutbe() + 1)   # biri en yüksek rütbeden, öbürleri dağınık
	var hn: Dictionary = WorldPeople.get_p(String(D().get("hain", "")))
	if not hn.is_empty() and WorldPeople.alive(hn):
		o.append(_is("hain", _rk(), Missions._near_spot(hq(), 500, 1000, true), "$akatsuki_traitors_trail$", "$akatsuki_ran_off_coffer_hut_where_they$", [String(hn["name"])], {"kisi": String(hn["id"])}))
	for vid in (D().get("ajan", {}) as Dictionary):   # ajanı her örgüt yollayabilir: yakalanınca kurtarma işi hepsinde çıkar
		var a: Dictionary = D()["ajan"][vid]
		if a.get("yakalandi", false):
			var ap: Dictionary = WorldPeople.get_p(String(a["id"]))
			o.append(_is("ajan_kurtar", _rk(), Missions._near_spot(_koy_xy(String(vid)), 450, 800, true), "$akatsuki_captured_agent$", "$akatsuki_caught_taken_outpost_outside_village_questioning$", [String(ap.get("name", "?")), WorldPeople.vname(String(vid))], {"kisi": String(a["id"]), "vid": String(vid)}))
	match amac:
		"yohei":
			o.append(_is("kervan", _rk(), Missions._near_spot(hq(), 120, 260, true), "$akatsuki_caravan_contract$", "$akatsuki_merchant_taking_goods_next_settlement_there$"))
			o.append(_is("savunma", _rk(r2), _yer(["hamlet", "farm", "outpost"], 300, 1800), "$akatsuki_village_protection_contract$", "$akatsuki_small_village_tired_paying_tribute_gang$"))
			o.append(_is("in", _rk(), Missions._near_spot(hq(), 400, 900, true), "$akatsuki_clearing_out_gang$", "$akatsuki_den_highway_gang_has_found_merchants$"))
		"kariudo":
			o.append_array(_av_isleri())
		"kakurega":
			var k := _kovalanan(false)
			if not k.is_empty():
				o.append(k)
			o.append(_is("erzak", _rk(r2), Missions._near_spot(hq(), 250, 600, true), "$akatsuki_supply_cart$", "$akatsuki_many_mouths_hideout_few_sacks_cart$"))
			o.append(_is("izsilme", _rk(), Missions._near_spot(hq(), 300, 700, true), "$akatsuki_trackers$", "$akatsuki_hunter_nin_looking_way_hideout_find$"))
		"kekkei":
			var k2 := _kovalanan(true)
			if not k2.is_empty():
				o.append(k2)
			o.append(_is("goz", _rk(), Missions._near_spot(hq(), 400, 900, true), "$akatsuki_stolen_eye$", "$akatsuki_eye_dealer_sells_eyes_dug_out$"))
			o.append(_is("avci", _rk(r2), Missions._near_spot(hq(), 400, 900, true), "$akatsuki_bloodline_hunters$", "$akatsuki_gang_hunts_bloodline_carriers_has_camped$"))
		"joho":
			o.append(_is("belge", _rk(), Missions._near_spot(hq(), 400, 900, true), "$akatsuki_couriers_bag$", "$akatsuki_village_courier_spending_night_camp_take$"))
		"kakumei":
			var t := String(D().get("target", ""))
			if t != "":
				var vn := WorldPeople.vname(t)
				o.append(_is("bildiri", _rk(r2), Missions._near_spot(_koy_xy(t), 20, 60), "$akatsuki_night_leaflets$", "$akatsuki_put_up_leaflets_streets_night_let$", [vn], {"vid": t, "destek": 12}))
				var kus := _kuskun(t)
				if not kus.is_empty():
					o.append(_is("kuskun", _rk(r2), Missions._near_spot(_koy_xy(t), 420, 700, true), "$akatsuki_secret_meeting_2$", "$akatsuki_has_grown_cold_towards_village_agreed$", [String(kus["name"])], {"vid": t, "kisi": String(kus["id"]), "destek": 18}))
				o.append(_is("depo", _rk(), Missions._near_spot(_koy_xy(t), 420, 800, true), "$akatsuki_weapon_store$", "$akatsuki_weapons_guards_store_outside_village_stick$", [vn], {"vid": t, "destek": 10, "depo": true}))
	return o


static func _koy_xy(vid: String) -> Array:
	var v: Dictionary = Game.village(vid)
	return [float(v.get("x", 0.0)), float(v.get("y", 0.0))]


## Kovalanan gerçek kişi: kaçak ya da köyüne küskün; kan soyu istenirse gözü / kan sınırı olan
static func _kovalanan(kan: bool) -> Dictionary:
	var best := {}
	for p in WorldPeople.all().values():
		if not WorldPeople.alive(p) or p.get("porg", false) or p.get("missing", false) or WorldAkatsuki.is_member(p) or String(p.get("kage", "")) != "" or WorldDay.away(p):
			continue
		if WorldPeople._active.has(String(p["id"])) and Orgs._on_stage(String(p["id"])):
			continue
		if kan and int(ClanWorld.EYE_KIND.get(String(p.get("clan", "")), 0)) <= 0 and (p.get("nat", []) as Array).is_empty():
			continue
		if not (WorldPeople.is_rogue(p) or int(p.get("loyalty", 50)) < 35):
			continue
		if int(p["level"]) > PO().reach_lv():
			continue
		if best.is_empty() or int(p.get("loyalty", 50)) < int(best.get("loyalty", 50)):
			best = p
	if best.is_empty():
		return {}
	var vn := WorldPeople.vname(String(best["village"]))
	return _is("kovalanan", _rk(), Missions._near_spot(hq(), 350, 850, true), "$akatsuki_hunted_bloodline$" if kan else "$akatsuki_hunted_rogue$",
		"$akatsuki_running_their_life_people_who_want$" if kan else "$akatsuki_run_hunter_nin_right_behind_if$",
		[String(best["name"]), vn], {"kisi": String(best["id"]), "vid": String(best["village"])})


static func _kuskun(vid: String) -> Dictionary:
	var best := {}
	for p in WorldPeople.all().values():
		if String(p["village"]) != vid or not WorldPeople.alive(p) or WorldPeople.is_rogue(p) or p.get("porg", false) or p.get("missing", false) or String(p.get("kage", "")) != "" or WorldDay.away(p):
			continue
		if best.is_empty() or int(p.get("loyalty", 50)) < int(best.get("loyalty", 50)):
			best = p
	return best


# ------------------------------------------------------------------ kuyruklu canavar avı: iz -> kapan -> av
## Avlanabilenler: yalnız doğada, ininde olanlar. (Jinchūriki'nin içindeki canavar listede çıkıyordu: takım boş bir köy meydanına gidiyordu.)
static func av_adaylari() -> Array:
	return WorldAkatsuki._free_beasts().filter(func(id): return TailedBeasts.beast_state(String(id)) in ["wild", "free"])


static func _av_isleri() -> Array:
	var o := []
	var bid := String(D().get("hunt", ""))
	var serbest: Array = av_adaylari()
	if bid != "" and not bid in serbest and not (TailedBeasts.spawned.has(bid) and is_instance_valid(TailedBeasts.spawned[bid])):
		D()["hunt"] = ""   # hedef artık avlanamaz (bir köy mühürlemiş): yeni hedef seçilir
	if bid == "" or not bid in serbest:
		return o
	var w: Vector3 = TailedBeasts.where_is(bid)
	if w == Vector3.INF:
		return o
	var m: Vector2 = Game.to_map(w)
	var nm := TailedBeasts._bname(bid)
	var rk := "A" if rutbe() < 3 else "S"
	if not (D().get("iz", []) as Array).has(bid):
		o.append(_is("iz", "B", Missions._near_spot([m.x, m.y], 520, 700, true), "$akatsuki_tracking_2$", "$akatsuki_read_places_passed_through_fallen_trees$", [nm], {"canavar": bid}))
	elif not (D().get("kapan", []) as Array).has(bid):
		o.append(_is("kapan", "B", Missions._near_spot([m.x, m.y], 60, 90), "$akatsuki_chain_trap$", "$akatsuki_drive_four_seal_stakes_into_path$", [nm], {"canavar": bid}))
	var ka: Array = D().get("kapan", [])
	o.append(_is("av", rk, [m.x, m.y], "$akatsuki_great_hunt$", "$akatsuki_face_when_bring_down_will_place$", [nm, L().t("$akatsuki_trap_set$") if ka.has(bid) else L().t("$akatsuki_no_trap_set_beast_fights_full$")], {"canavar": bid, "guc": 900, "kasa": 0}))
	return o


# ------------------------------------------------------------------ iş -> görev adımları
static func _gorev(o: Dictionary) -> Dictionary:
	var y: Array = o["yer"]
	var rk := String(o["rk"])
	var n := int(KALABALIK[rk])
	var ad := String(D()["name"])
	var m := {"rank": rk, "village": RogueJobs.BOARD, "giver": ad, "hook": "OrgSefer.done", "no_pay": true, "porg_is": String(o["id"]), "title": adi(o), "brief": yazi(o)}
	var kisi: Dictionary = WorldPeople.get_p(String(o.get("kisi", "")))
	match String(o["tur"]):
		"kervan":
			var son = Missions._poi(["hamlet", "inn", "town", "settlement"], y, 2200.0)
			if son == null or Vector2(son[0], son[1]).distance_to(Vector2(y[0], y[1])) < 250.0:
				son = Missions._near_spot(y, 450, 800, true)
			var t: Dictionary = Missions._npc("tuccar", ["$akatsuki_merchant_kinbei$", "$akatsuki_merchant_mosuke$", "$akatsuki_merchant_tatsugoro$"].pick_random(), "merchant")
			var kim := "bandit" if rk in ["C", "B"] else "rogue"
			m["steps"] = [
				{"kind": "talk", "at": y, "npc": t, "cart": true, "text": Lang.tf("missions_meet", {"who": L().t(String(t["name"]))}), "say": L().t("$akatsuki_so_organization_everyone_talks_about_im$")},
				{"kind": "escort", "npc_id": "tuccar", "from": y, "to": son, "ambush": [[0.3, kim, 3], [0.7, kim, n]], "text": L().t("$akatsuki_protect_caravan_people$")},
				{"kind": "talk", "npc_id": "tuccar", "pay": "pouch", "text": L().t("$akatsuki_collect_payment$"), "say": L().t("$akatsuki_not_single_sack_missing_now_hire$")}]
		"savunma":
			var e: Dictionary = Missions._npc("muhtar", ["$akatsuki_headman_yahei$", "$akatsuki_headman_otsune$", "$akatsuki_headman_denshichi$"].pick_random(), "elder")
			m["steps"] = [
				{"kind": "talk", "at": y, "npc": e, "text": Lang.tf("missions_talk", {"who": L().t(String(e["name"]))}), "say": L().t("$akatsuki_great_villages_didnt_even_answer_our$")},
				{"kind": "defend", "at": y, "enemy": "bandit" if rk in ["C", "B"] else "rogue", "waves": [n, n, n + 1], "barricade": true, "text": L().t("$akatsuki_keep_gang_out_village$")},
				{"kind": "talk", "npc_id": "muhtar", "pay": "pouch", "text": Lang.tf("missions_talk", {"who": L().t(String(e["name"]))}), "say": L().t("$akatsuki_children_painted_banner_door_what_we$")}]
		"in", "avci", "izsilme":
			var kim2: String = "bandit" if String(o["tur"]) == "in" and rk in ["C", "B"] else "rogue"
			var bas: String = {"in": "$akatsuki_gang_leader$", "avci": "$akatsuki_head_hunter$", "izsilme": "$akatsuki_head_tracker$"}[String(o["tur"])]
			var s := {"kind": "kill", "at": y, "enemy": kim2, "n": n, "camp": true, "boss": {"name": bas, "hp": 700.0, "level": int(KISI_GUC[rk]), "power": 2.2}, "text": L().t("$akatsuki_break_up_camp_take_down_leader$")}
			if String(o["tur"]) == "izsilme":
				s["uniform"] = String(Orgs.flags().get("rogue_from", Progress.home()))
				s["ename"] = "$talk_hunter_nin$"
			m["steps"] = [s, _don()]
		"hain":
			m["steps"] = [{"kind": "kill", "at": y, "enemy": "rogue", "n": 1, "boss": {"person": String(o["kisi"])}, "text": Lang.tf("akatsuki_find_settle_score", {"who": String(kisi.get("name", "?"))})}, _don()]
		"erzak":
			m["steps"] = [
				{"kind": "kill", "at": y, "enemy": "rogue", "n": n, "ename": "$akatsuki_store_guard$", "text": L().t("$akatsuki_take_out_guards_cart$")},
				{"kind": "collect", "at": y, "n": 4, "item": "herb", "work": "sack", "label": L().t("$akatsuki_shoulder_sack$"), "spread": 6, "text": L().t("$akatsuki_collect_sacks_4$")}, _don()]
		"kovalanan", "ajan_kurtar":
			var h: Dictionary = Missions._npc("kisi", String(kisi.get("name", "Kaçak")), "hostage")
			h["look"] = WorldPeople.look_of(kisi)
			var kv: bool = String(o["tur"]) == "ajan_kurtar"
			var uni := String(o.get("vid", ""))
			m["steps"] = [
				{"kind": "kill", "at": y, "enemy": "rogue", "n": n, "camp": true, "uniform": uni, "ename": "$missions_checkpoint_guard$" if kv else "$talk_hunter_nin$", "hostage": h, "text": Lang.tf("akatsuki_defeat_ones_holding", {"who": h["name"]})},
				{"kind": "talk", "npc_id": "kisi", "text": Lang.tf("akatsuki_untie", {"who": h["name"]}), "say": L().t("$akatsuki_didnt_say_word_knew_knew_would$" if kv else "$akatsuki_why_did_save_nobody_saves_anybody$"), "then": "follow"},
				{"kind": "goto", "at": hq(), "r": 16.0, "name": L().t("$menus_hideout$"), "text": Lang.tf("akatsuki_bring_hideout", {"who": h["name"]})}]
		"goz":
			m["steps"] = [{"kind": "stealth", "at": y, "enemy": "rogue", "n": n, "goal": L().t("$akatsuki_take_eye_jar$"), "text": L().t("$akatsuki_take_jar_without_being_noticed_stay$")}, _don()]
		"belge":
			m["steps"] = [{"kind": "stealth", "at": y, "enemy": "rogue", "n": n, "goal": L().t("$akatsuki_take_couriers_bag$"), "text": L().t("$akatsuki_take_couriers_bag_without_being_noticed$")}, _don()]
		"bildiri":
			m["steps"] = [
				{"kind": "goto", "at": y, "r": 30.0, "night": true, "name": WorldPeople.vname(String(o["vid"])), "text": L().t("$akatsuki_enter_village_night$")},
				{"kind": "points", "at": y, "n": 5, "spread": 45, "label": L().t("$akatsuki_put_up_leaflet$"), "text": L().t("$akatsuki_put_up_leaflets_walls_5$")}, _don()]
		"kuskun":
			var kn: Dictionary = Missions._npc("kuskun", String(kisi.get("name", "?")), "ninja")
			kn["look"] = WorldPeople.look_of(kisi)
			m["steps"] = [
				{"kind": "talk", "at": y, "night": true, "npc": kn, "text": Lang.tf("akatsuki_meet_secret", {"who": kn["name"]}), "say": L().t("$akatsuki_came_alone_im_not_selling_village$"),
					"choices": [
						{"label": L().t("$akatsuki_village_stays_yours_will_only_bring$"), "pass_flag": "kazandi", "reply": L().t("$akatsuki_then_ill_one_tell_who_stands$"), "reply_bad": L().t("$akatsuki_nice_words_but_eyes_say_something$")},
						{"label": L().t("$akatsuki_come_us_name_will_never_forgotten$"), "fight": true, "reply_bad": L().t("$akatsuki_name_want_home_wont_let_leave$")}]},
				{"kind": "kill", "at": y, "at_npc": "kuskun", "enemy": "rogue", "uniform": String(o["vid"]), "n": 2, "skip_if": "kazandi", "ename": "$akatsuki_village_ninja$", "text": L().t("$akatsuki_survive_ambush$")}, _don()]
		"depo":
			m["steps"] = [
				{"kind": "points", "at": y, "n": 4, "spread": 14, "label": L().t("$missions_f_stick_explosive_seal$"), "fx": "tag", "work": "tag", "camp": true, "guards": {"enemy": "rogue", "n": 3}, "text": L().t("$akatsuki_stick_tags_weapon_crates_4$")},
				{"kind": "goto", "at": Missions._near_spot(y, 70, 90), "r": 10.0, "name": L().t("$akatsuki_safe_distance$"), "boom": y, "text": L().t("$akatsuki_get_clear_set_off_tags$")}, _don()]
		"iz":
			m["steps"] = [{"kind": "collect", "at": y, "n": 3, "item": "herb", "work": "clue", "spread": 40, "clues": ["prints", "ash", "prints"], "finds": [L().t("$akatsuki_footprint_big_enough_hold_house$"), L().t("$akatsuki_soil_burnt_glass_tailed_beast_ball$"), L().t("$akatsuki_tracks_always_turn_back_same_pass$")], "label": L().t("$world_read_tracks$"), "text": L().t("$akatsuki_read_beasts_tracks_3$")}, _don()]
		"kapan":
			m["steps"] = [{"kind": "points", "at": y, "n": 4, "spread": 26, "label": L().t("$akatsuki_drive_seal_stake$"), "text": L().t("$akatsuki_drive_chained_seal_stakes_into_four$")}]
	return m


static func _don() -> Dictionary:
	return {"kind": "goto", "at": hq(), "r": 16.0, "name": L().t("$menus_hideout$"), "text": L().t("$akatsuki_return_hideout_people$")}


# ------------------------------------------------------------------ yola çıkış
## Yola çıkmadan görünen yargı (zar yok): takımın toplam gücü / işin gücü
static func oran(o: Dictionary, ids: Array) -> float:
	var s := 0.0
	for id in ids:
		var p: Dictionary = WorldPeople.get_p(String(id))
		s += float(p.get("level", 0)) * (1.1 if LazyFx.g("OrgHayat").gorev(p) == "akinci" else 1.0)
	return s / maxf(1.0, float(o["guc"]))


static func yargi(r: float) -> Array:
	if r >= 1.15:
		return [L().t("$akatsuki_strong_enough$"), Color(0.6, 0.9, 0.6)]
	if r >= 0.8:
		return [L().t("$akatsuki_edge_some_will_wounded$"), Color(0.95, 0.85, 0.5)]
	if r >= 0.5:
		return [L().t("$akatsuki_not_enough_theyll_come_back_empty$"), Color(0.95, 0.6, 0.45)]
	return [L().t("$akatsuki_youd_sending_them_die$"), Color(0.95, 0.35, 0.3)]


static func _cikar(o: Dictionary) -> void:
	var it: Dictionary = D().get("isler", {})   # iş panosu hiç açılmadan (darbe, haber) yola çıkılmış olabilir: liste daha yok
	if it.has("l"):
		it["l"] = (it["l"] as Array).filter(func(x): return String(x["id"]) != String(o["id"]))


## Sen de gidiyorsun: üyeler yanında. Dönen yazı boş değilse gidilemiyor.
static func basina_gec(o: Dictionary, ids: Array) -> String:
	if not aktif().is_empty() or not Missions.active().is_empty():
		return L().t("$family_finish_what_youre_doing_first$")
	if Missions.quiet():
		return L().t("$akatsuki_cant_set_out_right_now$")
	_cikar(o)
	D()["aktif"] = {"is": o, "ids": ids.duplicate(), "t": Aging.clock()}
	var w: Vector3 = Game.from_map(Vector2(float(o["yer"][0]), float(o["yer"][1])))
	if String(o["tur"]) in ["av", "darbe"]:   # gerçek canavar / gerçek köy: görev adımı değil, dünyanın kendisi
		Game.profile["waypoint"] = [w.x, w.y, w.z, adi(o)]
		Game.profile["track"] = "waypoint"
		Hud.banner(adi(o).to_upper(), yazi(o), Color(0.95, 0.75, 0.45))
	else:
		Missions.accept(_gorev(o))
	return ""


static func yolla(o: Dictionary, ids: Array) -> String:
	if ids.is_empty():
		return L().t("$akatsuki_who_going_pick_least_one_member$")
	_cikar(o)
	var yol := Vector2(float(o["yer"][0]), float(o["yer"][1])).distance_to(Vector2(hq()[0], hq()[1]))
	var sure := clampf(180.0 + yol * 0.25, 240.0, 900.0)
	(D().get_or_add("yolda", []) as Array).append({"is": o, "ids": ids.duplicate(), "t0": Aging.clock(), "t1": Aging.clock() + sure})
	var ad: String = " & ".join(PackedStringArray(ids.map(func(x): return String(WorldPeople.get_p(String(x)).get("name", "?")))))
	return Lang.tf("akatsuki_set_out_go_there_youll_find", {"who": ad, "x": adi(o), "x2": bolge(o)})


# ------------------------------------------------------------------ yanındaki üyeler
static func _icerde() -> bool:
	return Interiors.inst != null and (Interiors.inst.inside != "" or Interiors.inst.busy)


static func _uye_dogur(pid: String, at: Vector3) -> Enemy:
	var e: Enemy = Kage._real_ninja(WorldPeople.get_p(pid), "player")
	e.set_meta("porg_uye", pid)
	e.set_meta("spare", true)   # düşünce ölmez, çöker: kan kaybı başlar
	Game.player.get_tree().current_scene.add_child(e)
	var q: Vector3 = Missions.open_ground(at, 10.0)
	e.global_position = q
	e.home = q
	WorldPeople._active[pid] = weakref(e)
	return e


static func _ekip_tick(dt: float) -> void:
	var a := aktif()
	if a.is_empty():
		if not LazyFx.g("OrgHayat")._baskin.is_empty():   # sığınak savunması: üyeler kapıda dövüşüyor
			_dusen_tick(dt)
		elif _sahne.is_empty() and not _ekip.is_empty():
			_dusen_tick(dt)   # iş bitti ama düşen hâlâ yerde: kan kaybı sürer (sayaç duruyordu, üye sonsuza dek diz çökük kalıyordu)
			_ekip_sal()
		return
	if _icerde() or Game.player == null or Game.player.is_dead():
		return
	var pl: Node3D = Game.player
	var yuru := []
	var i := 0
	for id in a["ids"]:
		var pid := String(id)
		i += 1
		var p: Dictionary = WorldPeople.get_p(pid)
		if p.is_empty() or not WorldPeople.alive(p) or WorldDay.hurt(p):
			continue
		if not is_instance_valid(_ekip.get(pid)):
			var arka: Vector3 = -pl.face_dir() * 5.0 + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 2.0
			_ekip[pid] = _uye_dogur(pid, pl.global_position + arka)
			continue
		if not _dusen.has(pid):
			yuru.append(_ekip[pid])
	if not yuru.is_empty():
		Exams.follow_player(yuru)
	_dusen_tick(dt)


## Düşen üye: yere çöker, KAN sn içinde yarası sarılmazsa ölür (gizli zar yok, gözünün önünde)
static func _dusen_tick(dt: float) -> void:
	for pid in _ekip.keys():
		var e = _ekip[pid]
		if not is_instance_valid(e):
			continue
		if not _dusen.has(pid) and float(e.hp) <= float(e.max_hp) * 0.055:
			e.team = "neutral"
			e.target = null
			e.model.play("kneel", 0.2, 1.0, true)
			var it := {"pos": e.global_position, "radius": 2.6, "kind": "porg_sar", "pid": pid, "label": Lang.tf("akatsuki_bandage", {"display_name": String(e.display_name)})}
			Interact.add(it)
			_dusen[pid] = {"t": KAN, "item": it}
			Hud.msg(Lang.tf("akatsuki_down_they_will_die_unless_bandage", {"display_name": String(e.display_name)}), Color(1.0, 0.45, 0.4), 6.0)
		elif _dusen.has(pid):
			var r: Dictionary = _dusen[pid]
			r["t"] = float(r["t"]) - dt
			r["item"]["pos"] = e.global_position
			if float(r["t"]) <= 0.0:
				_kalk(pid)
				e.remove_meta("spare")
				e.take_hit({"dmg": e.max_hp, "attacker": null})
				_kayip(WorldPeople.get_p(pid), Lang.tf("akatsuki_died_expedition", {"who": String(D()["name"])}))


static func _kalk(pid: String) -> void:
	if _dusen.has(pid):
		Interact.items.erase(_dusen[pid]["item"])
		_dusen.erase(pid)


static func sar(pid: String) -> void:
	if not _dusen.has(pid):
		return
	_kalk(pid)
	var p: Dictionary = WorldPeople.get_p(pid)
	p["hurt_t"] = Aging.clock() + YARA
	bag(p, 12)
	Sfx.play("cloth", Game.player.global_position)
	Hud.msg(Lang.tf("akatsuki_didnt_leave_wont_forget_they_will", {"who": String(p["name"])}), Color(0.75, 0.95, 0.75), 6.0)
	_gonder(pid)


## Üye sahneden çekilir: sığınağa doğru yürüyüp gözden kaybolur
static func _gonder(pid: String) -> void:
	var e = _ekip.get(pid)
	_ekip.erase(pid)
	WorldPeople._active.erase(pid)
	if not is_instance_valid(e):
		return
	e.team = "neutral"
	var yon: Vector3 = Orgs.hideout_pos() - e.global_position
	yon.y = 0.0
	e.home = e.global_position + yon.limit_length(60.0)
	e.wander_to = e.home
	Game.player.get_tree().create_timer(9.0, false).timeout.connect(func():
		if is_instance_valid(e):
			e.queue_free())


static func _ekip_sal() -> void:
	for pid in _ekip.keys():
		if not _dusen.has(pid):
			_gonder(String(pid))


static func _kayip(p: Dictionary, neden: String) -> void:
	if p.is_empty() or not String(p["id"]) in (D()["members"] as Array).map(func(x): return String(x)):   # zaten kaybedilmiş: ikinci kez yası tutulmaz
		return
	if WorldPeople.alive(p):
		WorldPeople._die(p, neden)
	(D().get_or_add("anma", []) as Array).append(String(p["name"]))   # sığınaktaki anma duvarı
	(D()["members"] as Array).erase(String(p["id"]))
	for q in PO().members():
		bag(q, -6)


## Bağlılık 0-100 (başta 55)
static func bag(p: Dictionary, n := 0) -> int:
	var v := clampi(int(p.get("porg_bag", 55)) + n, 0, 100)
	p["porg_bag"] = v
	return v


# ------------------------------------------------------------------ sonuç
## Missions kancası ("OrgSefer.done")
static func done(m: Dictionary, ok: bool) -> void:
	var a := aktif()
	if a.is_empty() or String(a["is"]["id"]) != String(m.get("porg_is", "")):
		return
	var kaz: bool = ok
	if String(a["is"]["tur"]) == "kuskun" and not m.get("flags", {}).get("kazandi", false):
		kaz = false
	bitir(a["is"], a["ids"], kaz, true)
	D().erase("aktif")


static func bitir(o: Dictionary, ids: Array, ok: bool, lider: bool) -> void:
	var d := D()
	var adlar := []
	for id in ids:
		var p: Dictionary = WorldPeople.get_p(String(id))
		if p.is_empty() or not WorldPeople.alive(p):
			continue
		adlar.append(String(p["name"]))
		bag(p, (6 if lider else 4) if ok else -4)
		if ok:
			p["level"] = int(p["level"]) + 1   # sefer gören pişer
	if ok:
		var py: Array = LazyFx.g("OrgHayat").PAY[LazyFx.g("OrgHayat").pay_i()]   # ganimetin üyelere giden kısmı
		var kasaya := int(int(o["kasa"]) * (1.0 - float(py[1])))
		d["funds"] = int(d.get("funds", 0)) + kasaya
		for id in ids:
			var pq: Dictionary = WorldPeople.get_p(String(id))
			if not pq.is_empty() and int(o["kasa"]) > 0:
				bag(pq, int(py[2]))
		var iki: Array = d.get("ikili", [])   # toplantıda "birlikte gideceksiniz" denen küsler
		if iki.size() == 2 and iki[0] in ids and iki[1] in ids:
			for id in iki:
				bag(WorldPeople.get_p(String(id)), 12)
			d.erase("ikili")
			Hud.msg(Lang.tf("akatsuki_laughed_together_first_time_way_back", {"who": String(WorldPeople.get_p(String(iki[0]))["name"]), "who2": String(WorldPeople.get_p(String(iki[1]))["name"])}), Color(0.8, 0.95, 0.8), 6.0)
		d["un"] = un() + int(UN[String(o["rk"])])
		d["basari"] = int(d.get("basari", 0)) + 1
		_ozel(o)
	else:
		d["un"] = maxi(0, un() - 6)
	var giren := int(int(o["kasa"]) * (1.0 - float(LazyFx.g("OrgHayat").PAY[LazyFx.g("OrgHayat").pay_i()][1]))) if ok else 0
	(d.get_or_add("rapor", []) as Array).append({"ad": String(o["ad"]), "ok": ok, "kim": adlar, "kasa": giren, "lider": lider})
	if ok and lider:
		Hud.banner(L().t("$akatsuki_expedition_complete$"), Lang.tf("akatsuki_ryo_went_into_coffer_name_spreading", {"x": adi(o), "n": giren, "who": String(d["name"])}), Color(0.95, 0.8, 0.5))
	Game.save_soon()


## İşin kendine özgü sonucu
static func _ozel(o: Dictionary) -> void:
	var d := D()
	var p: Dictionary = WorldPeople.get_p(String(o.get("kisi", "")))
	match String(o["tur"]):
		"kovalanan":
			if not p.is_empty() and WorldPeople.alive(p):
				if not WorldPeople.is_rogue(p):
					WorldPeople.defect(p, Lang.f("akatsuki_took_refuge_organization_saved_them", {"who": String(d["name"])}))
				if PO().members().size() < PO().MAX:
					p["porg"] = true
					bag(p, 20)
					(d["members"] as Array).append(String(p["id"]))
					WorldPeople.log_event(p, Lang.f("misc_joined_organization", {"text": String(d["name"])}))
				else:
					(d.get_or_add("siginan", []) as Array).append(String(p["id"]))
		"ajan_kurtar":
			(d["ajan"] as Dictionary).erase(String(o["vid"]))
			if not p.is_empty():
				p["hurt_t"] = Aging.clock() + YARA
				bag(p, 25)
		"goz":
			for vid in ["konoha", "kiri", "kumo"]:   # gözün sahibi klan hangi köydeyse teşekkür oradan gelir
				if ClanWorld.EYE_KIND.keys().any(func(c): return WorldPeople.clan_alive(String(c), vid) > 0):
					Missions._rep(vid, 15)
					break
		"hain":
			d.erase("hain")
			for q in PO().members():
				bag(q, 5)
		"belge":
			LazyFx.g("OrgHayat").haber_ekle(true)
		"bildiri", "kuskun", "depo":
			d["destek"] = clampi(int(d.get("destek", 0)) + int(o["destek"]), 0, 100)
			if o.get("depo", false):
				d["depo"] = int(d.get("depo", 0)) + 1
			if String(o["tur"]) == "kuskun" and not p.is_empty():
				d["icerden"] = String(p["id"])
				p["loyalty"] = mini(int(p.get("loyalty", 50)), 10)
			Hud.msg(Lang.tf("akatsuki_support_100", {"village": WorldPeople.vname(String(o["vid"])), "n": int(d["destek"])}), Color(0.95, 0.8, 0.5), 6.0)
		"iz":
			(d.get_or_add("iz", []) as Array).append(String(o["canavar"]))
			d.erase("isler")
		"kapan":
			(d.get_or_add("kapan", []) as Array).append(String(o["canavar"]))
			d["kapan_yer"] = o["yer"]
			d.erase("isler")


# ------------------------------------------------------------------ gerçek canavar avı
static func _av_tick() -> void:
	var a := aktif()
	if a.is_empty() or String(a["is"]["tur"]) != "av":
		return
	var bid := String(a["is"]["canavar"])
	var st := TailedBeasts.beast_state(bid)
	if st in ["sealed_jar", "sealed_player", "ms_bound"]:
		bitir(a["is"], a["ids"], true, true)
		D().erase("aktif")
		D()["hunt"] = ""
		(D().get("kapan", []) as Array).erase(bid)
		(D().get("iz", []) as Array).erase(bid)
		return
	var b = TailedBeasts.spawned.get(bid)
	if not is_instance_valid(b) and not st in ["wild", "free"]:   # sen yoldayken başkası mühürledi
		Hud.msg(Lang.tf("akatsuki_no_longer_there_someone_sealed_before", {"beast": TailedBeasts._bname(bid)}), Color(1.0, 0.7, 0.45), 6.0)
		bitir(a["is"], a["ids"], false, true)
		D().erase("aktif")
		D()["hunt"] = ""
		return
	if not is_instance_valid(b) or not b.aggro or b.subdued:
		return
	# kapan: canavar kazıkların arasındayken ayakta kalan her avcı bir zincir tutar; saldırıları seyrekleşir
	if not (D().get("kapan", []) as Array).has(bid):
		return
	var ky: Array = D().get("kapan_yer", [0, 0])
	if Game.to_map(b.global_position).distance_to(Vector2(float(ky[0]), float(ky[1]))) > 110.0:
		return
	var tutan := 0
	for pid in _ekip:
		if is_instance_valid(_ekip[pid]) and not _dusen.has(pid):
			tutan += 1
	if tutan > 0:
		b.atk_cd = float(b.atk_cd) + 0.5 * 0.22 * tutan
		LazyFx.g("OrgFx").zincir(b, _ekip.values().filter(func(e): return is_instance_valid(e)))


# ------------------------------------------------------------------ darbe: köyde gerçek savaş
static func darbe_isi() -> Dictionary:
	var t := String(D().get("target", ""))
	if t == "":
		return {}
	var at: Vector3 = LazyFx.g("VillageFall").flag_pos(t)
	var m: Vector2 = Game.to_map(at)
	return _is("darbe", "S", [m.x, m.y], "$akatsuki_coup$", "$akatsuki_bring_down_kage_door_their_office$", [WorldPeople.vname(t)], {"vid": t, "guc": PO()._need(t), "kasa": 0})


static func _darbe_tick() -> void:
	var a := aktif()
	if a.is_empty() or String(a["is"]["tur"]) != "darbe":
		return
	var vid := String(a["is"]["vid"])
	var at: Vector3 = LazyFx.g("VillageFall").flag_pos(vid)
	var pl: Node3D = Game.player
	if _darbe.is_empty():
		if _icerde() or pl.global_position.distance_to(at) > 55.0:
			return
		var n := clampi(int(round(lerpf(9.0, 3.0, float(D().get("destek", 0)) / 100.0))) - int(D().get("depo", 0)), 2, 9)
		var muh := []
		for p in WorldDay.war_party(vid, n, false):
			var e: Enemy = Kage._real_ninja(p, "enemy")
			e.set_meta("spare", true)   # köyü yöneteceksin: muhafız diz çöker, katliam yok
			e.set_meta("village_guard", vid)
			pl.get_tree().current_scene.add_child(e)
			var q: Vector3 = Missions.open_ground(at + Vector3(cos(muh.size() * 0.9) * 9.0, 0, sin(muh.size() * 0.9) * 9.0), 15.0)
			e.global_position = q
			e.home = q
			muh.append(e)
		var k: Enemy = Orgs.kage_fighter(vid)
		k.set_meta("spare", true)
		k.global_position = Missions.open_ground(at, 10.0)
		k.home = k.global_position
		_darbe = {"vid": vid, "kage": k, "muhafiz": muh}
		Hud.boss_bar(k)
		Hud.banner(L().t("$clans_coup_banner$"), Lang.tf("akatsuki_front_kage_office_guards", {"village": WorldPeople.vname(vid), "kage": Kage.kage_name(vid), "n": muh.size()}), Color(0.95, 0.35, 0.3))
		return
	if pl.is_dead():
		_darbe_son(false)
		return
	for e in _darbe["muhafiz"]:
		if is_instance_valid(e) and not e.is_dead() and e.team == "enemy" and float(e.hp) <= float(e.max_hp) * 0.055:
			e.team = "neutral"   # silahını bıraktı
			e.target = null
	var kg = _darbe["kage"]
	if not is_instance_valid(kg) or kg.is_dead() or float(kg.hp) <= float(kg.max_hp) * 0.055:
		_darbe_son(true)


static func _darbe_son(ok: bool) -> void:
	var a := aktif()
	var vid := String(_darbe["vid"])
	for e in (_darbe["muhafiz"] as Array) + [_darbe["kage"]]:
		if is_instance_valid(e) and not e.is_dead():
			e.team = "neutral"
			e.target = null
			var en = e
			Game.player.get_tree().create_timer(6.0).timeout.connect(func():
				if is_instance_valid(en):
					en.queue_free())
	_darbe = {}
	Orgs.village_pardon(vid)
	D().erase("aktif")
	if ok:
		LazyFx.g("OrgHayat").tahta_kim(vid)   # kim oturacak: sen seçersin
		D()["destek"] = 0
		D()["depo"] = 0
	else:
		D()["destek"] = maxi(0, int(D().get("destek", 0)) - 30)
		Hud.banner(L().t("$clans_coup_suppressed$"), Lang.tf("akatsuki_kage_office_still_stands_supporters_village", {"village": WorldPeople.vname(vid)}), Color(0.9, 0.3, 0.25))
	bitir(a["is"], a["ids"], ok, true)


# ------------------------------------------------------------------ yoldaki takımlar
static func _yolda_tick(dt: float) -> void:
	var yl: Array = D().get("yolda", [])
	for y in yl.duplicate():
		var o: Dictionary = y["is"]
		if _sahne.get("y") == y:
			_sahne_tick(dt)
			continue
		var at: Vector3 = Game.from_map(Vector2(float(o["yer"][0]), float(o["yer"][1])))
		at.y = Game.ground_height(at.x, at.z)
		var gec := (Aging.clock() - float(y["t0"])) / maxf(1.0, float(y["t1"]) - float(y["t0"]))
		# iş başında yakalarsan (yolun 1/4'ünden sonra oradalar): dövüş gözünün önünde, sen de katılabilirsin
		if _sahne.is_empty() and gec > 0.25 and not _icerde() and not Missions.quiet() and Game.player.global_position.distance_to(at) < 130.0:
			_sahne_kur(y, at)
			continue
		if Aging.clock() >= float(y["t1"]):
			var r := oran(o, y["ids"])
			var ids: Array = y["ids"]
			if r < 1.15 and not ids.is_empty():
				var zayif: Dictionary = WorldPeople.get_p(String(ids[-1]))
				if r < 0.5:
					_kayip(zayif, Lang.tf("akatsuki_died_expedition", {"who": String(D()["name"])}))
				else:
					zayif["hurt_t"] = Aging.clock() + YARA
			yl.erase(y)
			bitir(o, ids, r >= 0.8, false)
			Hud.msg(Lang.tf("akatsuki_team_back_theyll_tell_about_hideout", {"x": adi(o)}), Color(0.95, 0.8, 0.5), 6.0)


static func _sahne_kur(y: Dictionary, at: Vector3) -> void:
	var o: Dictionary = y["is"]
	var biz := {}
	var i := 0
	for id in y["ids"]:
		var p: Dictionary = WorldPeople.get_p(String(id))
		if not p.is_empty() and WorldPeople.alive(p):
			biz[String(id)] = _uye_dogur(String(id), at + Vector3(cos(i * 2.1) * 4.0, 0, sin(i * 2.1) * 4.0))
			i += 1
	var onlar := []
	for k in int(KALABALIK[String(o["rk"])]):
		var a: Dictionary = Enemy.archetype("bandit" if String(o["rk"]) == "C" else "rogue", k)
		a["respawn"] = false
		Enemy.arm(a)
		LazyFx.g("Stats").npc_ninja(a, int(KISI_GUC[String(o["rk"])]))
		var e := Enemy.new()
		e.setup(a)
		Game.player.get_tree().current_scene.add_child(e)
		var q: Vector3 = Missions.open_ground(at + Vector3(cos(k * 1.6) * 9.0, 0, sin(k * 1.6) * 9.0), 15.0)
		e.global_position = q
		e.home = at
		e.wander_to = at
		onlar.append(e)
	_sahne = {"y": y, "biz": biz, "onlar": onlar, "at": at}
	_ekip.merge(biz)
	Hud.msg(Lang.tf("akatsuki_people_here_fight_goes", {"x": adi(o)}), Color(0.95, 0.8, 0.5), 5.0)


static func _sahne_tick(dt: float) -> void:
	var onlar: Array = (_sahne["onlar"] as Array).filter(func(e): return is_instance_valid(e) and not e.is_dead())
	var y: Dictionary = _sahne["y"]
	_dusen_tick(dt)
	var ayakta := 0
	for pid in _sahne["biz"]:
		if is_instance_valid(_ekip.get(pid)) and not _dusen.has(pid):
			ayakta += 1
	var ara: float = Game.player.global_position.distance_to(_sahne["at"])
	var uzak: bool = ara > 220.0
	# herkes düştü ama sen oradasın: dövüş senin elinde sürer (düşmanlar gözünün önünde yok oluyordu)
	var basinda: bool = ara < 70.0 and not Game.player.is_dead()
	if not onlar.is_empty() and (ayakta > 0 or basinda) and not uzak:
		return
	if uzak and ayakta > 0 and not onlar.is_empty():   # sen ayrıldın: iş yine takımın gücüyle biter (ayakta kimse yoksa iş kaybedildi)
		for e in onlar:
			e.queue_free()
		for pid in _sahne["biz"]:
			_kalk(String(pid))
			_gonder(String(pid))
		_sahne = {}
		return
	(D()["yolda"] as Array).erase(y)
	for e in onlar:
		e.queue_free()
	for pid in _sahne["biz"]:
		if not _dusen.has(pid):
			_gonder(String(pid))
	_sahne = {}
	bitir(y["is"], y["ids"], onlar.is_empty(), false)
	if onlar.is_empty():
		Hud.msg(L().t("$akatsuki_people_straightened_up_when_they_saw$"), Color(0.8, 0.95, 0.8), 5.0)


static func tick(dt: float) -> void:
	if Game.player == null or not is_instance_valid(Game.player):
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.5
	var a := aktif()
	# görev sekmeden bırakıldıysa (Missions.abandon kancayı çağırmaz) sefer de kapanır
	if not a.is_empty() and not String(a["is"]["tur"]) in ["av", "darbe"] and String(Missions.active().get("porg_is", "")) != String(a["is"]["id"]):
		bitir(a["is"], a["ids"], false, true)
		D().erase("aktif")
	_ekip_tick(0.5)
	_av_tick()
	_darbe_tick()
	_yolda_tick(0.5)


## Oturum kapanınca sahne kayıtları temizlenir
static func sifirla() -> void:
	_ekip.clear()
	_dusen.clear()
	_sahne = {}
	_darbe = {}
