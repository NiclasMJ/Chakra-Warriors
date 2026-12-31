class_name FriendPlots
extends RefCounted
## Dostların büyük planları: her dostun gizli bir hevesi (Kage olmak, intikam, güç, para, barış...) ve sadakati vardır.
## Zaman zaman biri bir plan kurar; seni de dahil etmek isteyebilir. Seçimlerin: katıl / reddet / ihbar et.
## İyi ve kötü 32 senaryo; sonuçlar gerçek: darbe başarırsa dost Kage olur (başarısızsa ikiniz de kaçak), ihbar edersen tutuklanır,
## dövüş isteyen planlar yakınında gerçek bir çatışma başlatır, ihanet edenler seni satar...

## tür -> sonuç işleyicisi: coup (darbe), kage_bid (seçim kampanyası), fight (birlikte dövüş), crime (suç kazancı),
## donate (bağış/iyilik), defect (birlikte kaçış), diplomacy (barış), spy (casus ifşası), duel (onur düellosu), trap (tuzak: ihanet)
const SCENARIOS := [
	# --- kötü / karanlık
	{"id": "darbe", "kind": "coup", "good": false, "amb": ["kage", "$talk_power$"], "title": "$talk_midnight_coup$",
		"pitch": "$talk_kage_weakening_village_ive_talked$",
		"join": "$talk_i_knew_three_nights_from$", "refuse": "$talk_pity_this_conversation_never_happened$"},
	{"id": "konsey_suikast", "kind": "crime", "good": false, "amb": ["$talk_power$", "intikam"], "title": "$talk_council_assassination$",
		"pitch": "$talk_one_advisors_threw_my_family$",
		"join": "$talk_stay_quiet_leave_no_trace$", "refuse": "$talk_so_youre_just_like_them$"},
	{"id": "yasak_parsomen", "kind": "crime", "good": false, "amb": ["$talk_forbidden_knowledge$", "$talk_power$"], "title": "Yasak Parşömen",
		"pitch": "$talk_theres_sealed_scroll_archive_with$",
		"join": "$talk_archive_guard_changes_tomorrow_night$", "refuse": "$talk_coward_ill_do_alone$"},
	{"id": "kacakcilik", "kind": "crime", "good": false, "amb": ["zenginlik"], "title": "$talk_border_smuggling$",
		"pitch": "$talk_were_smuggling_weapons_across_border$", "join": "$talk_smart_choice$", "refuse": "$talk_okay_okay_forget$"},
	{"id": "birlikte_kac", "kind": "defect", "good": false, "amb": ["$talk_freedom$", "$talk_power$"], "title": "$talk_lets_leave_this_village$",
		"pitch": "$talk_this_village_keeps_us_chains$",
		"join": "$talk_midnight_at_west_gate$", "refuse": "$talk_then_stay_im_leaving$"},
	{"id": "kage_zehir", "kind": "coup", "good": false, "amb": ["kage"], "title": "$talk_poisoned_tea$",
		"pitch": "$talk_single_drop_kages_tea_no$",
		"join": "$talk_all_have_do_not_be$", "refuse": "$talk_pretend_never_heard_this$"},
	{"id": "cete_lideri", "kind": "crime", "good": false, "amb": ["zenginlik", "$talk_power$"], "title": "$talk_underground_gang$",
		"pitch": "$talk_im_setting_up_gang_collect$", "join": "$talk_welcome_partner$", "refuse": "$talk_youll_regret_this$"},
	{"id": "satis", "kind": "spy", "good": false, "amb": ["zenginlik"], "title": "$talk_selling_secrets$",
		"pitch": "$talk_another_village_paying_fortune_for$", "join": "$talk_meeting_place_inn_at_border$", "refuse": "$talk_shut_up_forget$"},
	{"id": "klan_intikam", "kind": "duel", "good": false, "amb": ["intikam", "$talk_clan_honour$"], "title": "$talk_blood_feud$",
		"pitch": "$talk_someone_from_rival_clan_crippled$", "join": "$talk_then_lets_go$", "refuse": "$talk_ill_fight_my_own_battles$"},
	{"id": "tuzak", "kind": "trap", "good": false, "amb": ["zenginlik", "$talk_power$"], "title": "$talk_hidden_treasure$",
		"pitch": "$talk_i_found_treasure_old_shelter$", "join": "$talk_come_alone$", "refuse": "$talk_as_wish$"},
	{"id": "kukla", "kind": "coup", "good": false, "amb": ["$talk_power$"], "title": "$talk_shadow_kage$",
		"pitch": "$talk_ill_become_new_kages_advisor$", "join": "$talk_gather_votes_ill_handle_rest$", "refuse": "$talk_well_see$"},
	{"id": "akatsuki_yol", "kind": "defect", "good": false, "amb": ["$talk_power$", "$talk_forbidden_knowledge$"], "title": "$talk_red_clouds$",
		"pitch": "$talk_ones_red_clouded_cloaks_contacted$", "join": "$talk_right_decision$", "refuse": "$talk_one_day_youll_understand$"},
	{"id": "hapis_kacir", "kind": "crime", "good": false, "amb": ["aile", "intikam"], "title": "$talk_prison_break$",
		"pitch": "$talk_they_arrested_my_brother_unjustly$", "join": "$talk_thank_truly$", "refuse": "$talk_so_my_brother_can_rot$"},
	{"id": "sahte_gorev", "kind": "trap", "good": false, "amb": ["intikam"], "title": "$talk_fake_mission$",
		"pitch": "$talk_i_got_secret_rank_mission$", "join": "$talk_lets_meet_at_old_bridge$", "refuse": "$talk_okay$"},
	{"id": "bijuu_avi", "kind": "fight", "good": false, "amb": ["$talk_power$"], "title": "$talk_beast_hunters$",
		"pitch": "$talk_i_know_where_jinchuriki_if$", "join": "$talk_get_ready_itll_be_rough$", "refuse": "$talk_youre_afraid_power$"},
	{"id": "rusvet", "kind": "crime", "good": false, "amb": ["zenginlik", "kage"], "title": "$talk_bribery_ring$",
		"pitch": "$talk_im_buying_votes_council_i$", "join": "$talk_keep_quiet$", "refuse": "$talk_loss$"},
	# --- iyi / onurlu
	{"id": "kage_kampanya", "kind": "kage_bid", "good": true, "amb": ["kage"], "title": "$talk_kage_candidacy$",
		"pitch": "$talk_i_want_become_kage_honestly$",
		"join": "$talk_this_road_easier_with$", "refuse": "$talk_i_understand_maybe_later$"},
	{"id": "yetimhane", "kind": "donate", "good": true, "amb": ["aile", "$talk_peace$"], "title": "$talk_war_orphans$",
		"pitch": "$talk_im_opening_home_for_children$", "join": "$talk_children_will_never_forget$", "refuse": "$talk_thats_okay_ill_still_try$"},
	{"id": "aile_koru", "kind": "fight", "good": true, "amb": ["aile"], "title": "$talk_protect_my_family$",
		"pitch": "$talk_bandits_threatening_my_familys_farm$", "join": "$talk_lets_go_right_now$", "refuse": "$talk_fine_ill_go$"},
	{"id": "baris_elcisi", "kind": "diplomacy", "good": true, "amb": ["$talk_peace$"], "title": "$talk_envoy_peace$",
		"pitch": "$talk_relations_with_neighbouring_village_bad$", "join": "$talk_together_we_can_prevent_war$", "refuse": "$talk_going_alone_risky_but_fine$"},
	{"id": "casus_ifsa", "kind": "spy", "good": true, "amb": ["$talk_clan_honour$", "$talk_peace$"], "title": "$talk_spy_village$",
		"pitch": "$talk_theres_spy_from_another_village$", "join": "$talk_lets_track_them_market_square$", "refuse": "$talk_then_ill_look_into_myself$"},
	{"id": "hoca_ol", "kind": "donate", "good": true, "amb": ["aile", "$talk_peace$"], "title": "$talk_teacher_for_academy$",
		"pitch": "$talk_i_want_train_new_generation$", "join": "$talk_next_generation_will_thank$", "refuse": "$talk_i_see$"},
	{"id": "kayip_baba", "kind": "fight", "good": true, "amb": ["aile"], "title": "$talk_missing_father$",
		"pitch": "$talk_my_father_didnt_come_back$", "join": "$talk_thank_lets_go$", "refuse": "$talk_okay_2$"},
	{"id": "klan_onur", "kind": "duel", "good": true, "amb": ["$talk_clan_honour$"], "title": "$talk_clan_honour_duel$",
		"pitch": "$talk_ill_fight_formal_duel_for$", "join": "$talk_with_my_courage_grows$", "refuse": "$talk_okay_3$"},
	{"id": "salgin", "kind": "donate", "good": true, "amb": ["$talk_peace$", "aile"], "title": "$talk_epidemic$",
		"pitch": "$talk_theres_epidemic_hamlet_we_need$", "join": "$talk_saved_lives$", "refuse": "$talk_ill_find_another_way$"},
	{"id": "eski_dost_kurtar", "kind": "fight", "good": true, "amb": ["intikam", "aile"], "title": "$talk_captive_friend$",
		"pitch": "$talk_my_teammate_hands_rogue_gang$", "join": "$talk_right_away$", "refuse": "$talk_fine_then$"},
	{"id": "yeni_teknik", "kind": "donate", "good": true, "amb": ["$talk_power$"], "title": "$talk_testing_new_technique$",
		"pitch": "$talk_im_developing_new_technique_if$", "join": "$talk_great_lets_train_together$", "refuse": "$talk_okay_4$"},
	{"id": "kage_koruma", "kind": "spy", "good": true, "amb": ["kage", "$talk_peace$"], "title": "$talk_coup_warning$",
		"pitch": "$talk_i_heard_some_jonin_planning$", "join": "$talk_well_protect_village_together$", "refuse": "$talk_ill_handle_myself$"},
	{"id": "sinir_koru", "kind": "fight", "good": true, "amb": ["$talk_peace$", "$talk_clan_honour$"], "title": "Sınır Karakolu",
		"pitch": "$talk_attack_border_post_expected_im$", "join": "$talk_shoulder_shoulder$", "refuse": "$talk_i_see$"},
	{"id": "bayram", "kind": "donate", "good": true, "amb": ["$talk_peace$", "aile"], "title": "$talk_village_festival$",
		"pitch": "$talk_im_organizing_festival_village_will$", "join": "$talk_everyone_will_be_so_happy$", "refuse": "$talk_thats_fine$"},
	{"id": "$talk_kacak_yakala$", "kind": "fight", "good": true, "amb": ["intikam", "$talk_clan_honour$"], "title": "$talk_rogue_hunt$",
		"pitch": "$talk_someone_from_our_clan_fled$", "join": "$talk_lets_go$", "refuse": "$talk_okay_3$"},
	{"id": "kage_secim_destek", "kind": "kage_bid", "good": true, "amb": ["kage", "$talk_peace$"], "title": "$talk_peoples_candidate$",
		"pitch": "$talk_villagers_want_put_me_forward$", "join": "$talk_together$", "refuse": "$talk_i_see$"},
]
const AMBITIONS := ["kage", "$talk_power$", "intikam", "zenginlik", "aile", "$talk_peace$", "$talk_forbidden_knowledge$", "$talk_clan_honour$", "$talk_freedom$"]


static func pr() -> Dictionary:
	return Game.profile


## Dost için uygun bir senaryo: kötü senaryolar düşük sadakatli/karanlık hevesli dostlara, iyiler sadıklara
static func pick(f: Dictionary) -> Dictionary:
	var loyal = int(f.get("loyalty", 50))
	var amb = String(f.get("ambition", ""))
	# Kage'yi devirme / Kage adaylığı yalnız jōnin ve üstü için (kullanıcı: "geninler niye darbe planlıyor"; genin küçük planlar kurabilir)
	var senior = int(f.get("rank", 0)) >= 2
	# senin ailenden biri (kardeş, anne, baba) "babam / ağabeyim" diye kendi ailesinden söz eden senaryoyu almaz: o aile senin de ailen
	var is_kin = String(f.get("kin", "")) != ""
	var ok_kind = func(s: Dictionary) -> bool: return (senior or not String(s["kind"]) in ["coup", "kage_bid"]) and not (is_kin and _family_talk(s))
	var c = SCENARIOS.filter(func(s): return amb in s["amb"] and (s["good"] == (loyal >= 45)) and ok_kind.call(s))
	if c.is_empty():
		c = SCENARIOS.filter(func(s): return s["good"] == (loyal >= 45) and ok_kind.call(s))
	return c.pick_random() if not c.is_empty() else {}


const FAMILY_WORDS := ["babam", "annem", "ağabeyim", "ablam", "kardeşim", "dedem", "ninem", "amcam", "dayım", "teyzem", "halam"]
static func _family_talk(s: Dictionary) -> bool:
	var t := Lang.src(String(s.get("pitch", "")) + " " + String(s.get("join", "")) + " " + String(s.get("refuse", ""))).to_lower()
	for w in FAMILY_WORDS:
		if t.contains(w):
			return true
	return false


## Plan başlar: dostun seninle konuşmak istediği bir şey olur (yanına gidip konuşunca seçenek çıkar)
static func start(id: String) -> void:
	var f: Dictionary = Friends.all()[id]
	var sc = pick(f)
	if sc.is_empty():
		return
	f["plot"] = {"id": sc["id"], "stage": "pitch", "t": Time.get_unix_time_from_system()}
	Friends.log_event(f, "$talk_hatching_plan$")
	Hud.msg(Lang.f("talk_wants_talk_secret_tab_relationships", {"who": Lang.who(f)}), Color(0.95, 0.85, 0.55), 6.0)


static func scenario(id: String) -> Dictionary:
	for s in SCENARIOS:
		if s["id"] == id:
			return s
	return {}


## Konuşma seçeneği: plan anlatılır, katıl / reddet / ihbar et
static func option(fid: String) -> Array:
	var f: Dictionary = Friends.all().get(fid, {})
	var p: Dictionary = f.get("plot", {})
	if p.is_empty() or String(p.get("stage", "")) != "pitch":
		return []
	var sc = scenario(String(p["id"]))
	if sc.is_empty():
		return []
	if String(sc["kind"]) in ["coup", "kage_bid"] and int(f.get("rank", 0)) < 2:   # eski kayıtta genin darbe planı: düşer
		f.erase("plot")
		return []
	return [{"label": "$talk_theres_something_i_need_talk$", "cb": func():
		var ch = [{"label": "$talk_im_2$", "cb": func():
				if String(sc["kind"]) in ["defect", "coup"]:
					Orgs.ihanet_sor("$talk_means_betraying_village_if_comes_out$", "$talk_yes_im$", func(): _resolve(fid, "join"))
				else:
					_resolve(fid, "join")},
			{"label": "$talk_no_its_not_for_me$", "cb": func(): _resolve(fid, "refuse")}]
		if not sc["good"]:
			ch.append({"label": "$talk_report_this_kage$", "cb": func(): _resolve(fid, "report")})
		Hud.dialog("%s — %s" % [f["name"], sc["title"]], String(sc["pitch"]), ch)}]


static func _resolve(fid: String, choice: String) -> void:
	var f: Dictionary = Friends.all()[fid]
	var sc = scenario(String(f["plot"]["id"]))
	f["plot"]["stage"] = "done"
	var name = String(f["name"])
	var vid = String(f.get("village", Progress.home()))
	match choice:
		"refuse":
			Hud.dialog(name, String(sc["refuse"]), [])
			Friends.add_bond(fid, -6 if not sc["good"] else -2)
			# reddedilen karanlık plan bazen yine de olur (onsuz)
			if not sc["good"] and randf() < 0.5:
				_outcome(fid, sc, false)
		"report":
			Friends.add_bond(fid, -100, true)
			f["status"] = "hapiste"
			f["party"] = false
			Friends.log_event(f, Lang.f("talk_arrested_because_reported_them", {"title": sc["title"]}))
			Missions._rep(vid, 30)
			Progress.add_ryo(500 + int(pr().get("level", 1)) * 30)
			Hud.banner("$talk_reported$", Lang.f("talk_reported_plan_kage_they_were", {"text": Lang.who(f)}), Color(0.7, 0.85, 1.0))
		"join":
			Hud.dialog(name, String(sc["join"]), [])
			Friends.add_bond(fid, 8 if sc["good"] else 5)
			Friends.log_event(f, Lang.f("talk_joined_their_plan", {"title": sc["title"]}))
			_outcome(fid, sc, true)


## Sonuç (bazıları anında, dövüş isteyenler yakınında çatışma başlatır)
static func _outcome(fid: String, sc: Dictionary, joined: bool) -> void:
	var f: Dictionary = Friends.all()[fid]
	var name = String(f["name"])
	var vid = String(f.get("village", Progress.home()))
	var lv = int(pr().get("level", 1))
	match String(sc["kind"]):
		"coup":
			var ok = randf() < (0.55 if joined else 0.3) + int(f.get("rank", 0)) * 0.08
			if ok:
				f["rank"] = 3
				Kage.force_successor(vid, fid, Lang.f("talk_seized_power_midnight_coup", {"text": name}))
				if joined:
					Missions._rep(vid, 20)
					Progress.add_ryo(2000 + lv * 80)
			else:
				f["status"] = "kaçak"
				f["party"] = false
				Friends.log_event(f, "$talk_coup_failed_they_fled$")
				Hud.banner("$clans_coup_suppressed$", Lang.f("talk_coup_failed_they_fled_village", {"text": Lang.who(f)}), Color(1, 0.45, 0.4))
				if joined:
					Hud.msg("$talk_part_coup_has_come_light$", Color(1, 0.4, 0.35), 5.0)
					Crime.commit(Crime.OUTLAW_AT, "$talk_took_part_coup_attempt$", Game.player.global_position)
		"kage_bid":
			if joined:
				Missions._rep(vid, 10)
				f["kage_bid"] = true
				f["rank"] = maxi(int(f.get("rank", 0)), 3)
				if randf() < 0.5:
					Kage.force_successor(vid, fid, Lang.f("talk_council_people_chose_as_new", {"text": name}))
				else:
					Hud.msg(Lang.f("talk_candidacy_has_gained_strength_they", {"text": name}), Color(0.6, 1.0, 0.75), 5.0)
		"crime":
			if joined:
				Progress.add_ryo(800 + lv * 60)
				if randf() < 0.45:
					Crime.commit(45, Lang.f("talk_got_involved_crime_with", {"text": name}), Game.player.global_position)
				else:
					Hud.msg("$talk_job_went_clean_nobody_noticed$", Color(0.8, 0.8, 0.6))
			elif randf() < 0.4:
				f["status"] = "hapiste"
				Friends.log_event(f, Lang.f("talk_caught", {"title": sc["title"]}))
				Hud.msg(Lang.f("talk_was_caught_arrested_over", {"text": name, "title": sc["title"]}), Color(0.9, 0.7, 0.5), 5.0)
		"defect":
			if joined:
				Friends.log_event(f, "$talk_fled_village_with$")
				f["status"] = "kaçak"
				Orgs.defect()
				f["party"] = true
			else:
				var ff = Friends.inst()
				if ff:
					ff._defect(fid)
		"donate":
			if joined:
				var cost = 300 + lv * 20
				if int(pr().get("ryo", 0)) >= cost:
					Progress.add_ryo(-cost)
					Missions._rep(vid, 15)
					Friends.add_bond(fid, 6)
					Hud.msg(Lang.f("talk_donated_ryo_15_reputation", {"cost": cost}), Color(0.6, 1.0, 0.75))
				else:
					Hud.msg("$talk_didnt_have_enough_money_but$", Color(0.8, 0.9, 0.7))
					Missions._rep(vid, 5)
		"diplomacy":
			var others = Kage.GREAT.filter(func(x): return x != Progress.home())
			var o = String(others.pick_random())
			Kage.change_relation(o, 25 if joined else 8)
			Hud.msg(Lang.f("talk_tensions_eased_between", {"who": Game.village(Progress.home()).get("name", ""), "who2": Game.village(o).get("name", o)}), Color(0.6, 0.9, 1.0), 5.0)
		"spy":
			if sc["good"]:
				var ff = Friends.inst()
				if joined and ff:
					ff.ambush(fid, "rogue", 3, "$talk_village_spy$", true)
			elif joined:
				Progress.add_ryo(1500 + lv * 50)
				Kage.change_relation(Kage.GREAT.filter(func(x): return x != Progress.home()).pick_random(), -10)
				Crime.commit(40, "$talk_sold_villages_secrets$", Game.player.global_position)
		"fight", "duel":
			var ff = Friends.inst()
			if joined and ff:
				ff.ambush(fid, "bandit" if sc["good"] else "rogue", 3 if String(sc["kind"]) == "fight" else 1, sc["title"], true)
		"trap":
			# tuzak: dost seni ıssız bir yere çağırıp üstüne çökmek istiyordu
			var ff = Friends.inst()
			if joined and ff:
				Hud.msg("$talk_somethings_going_wrong$", Color(1, 0.5, 0.45))
				ff.betray_attack(fid)
