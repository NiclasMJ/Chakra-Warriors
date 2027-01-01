class_name MissionGen
extends RefCounted
## Rastgele görev üreteci: MissionLocal ile aynı kalıp biçiminde (Missions._from_spec adımlara çevirir) her panoda
## farklı işveren, hedef, eşya, düşman ve metinle görevler üretir. Kalıplar: collect, defend, camp, escort, rescue,
## patrol, duel, investigate, chase, stealth. Son görülen başlıklar (profil "mis_recent") tekrar edilmez.

const FIRST_M := ["Takeshi", "Jiro", "Kenji", "Haruto", "Daisuke", "Ryo", "Shota", "Yuto", "Kaito", "Isamu", "Tetsuo", "Goro", "Hideo", "Masaru", "Noboru", "Akio", "Benji", "Shin", "Toru", "Yasu"]
const FIRST_F := ["Aiko", "Emi", "Haruka", "Kaori", "Mika", "Nanami", "Rina", "Sakiko", "Tomoe", "Yumi", "Chiyo", "Fumiko", "Hoshi", "Kiku", "Natsu", "Ume", "Midori", "Sachi", "Akane", "Rei"]
const JOBS := ["$misc_farmer$", "$misc_fisher$", "$missions_merchant$", "$missions_blacksmith$", "$missions_potter$", "$missions_innkeeper$", "$missions_miller$", "$missions_forester$", "$friends_priest$", "$missions_healer$", "$value_tailor$", "$missions_cook$", "$missions_old_sage$", "$missions_clerk$", "$missions_carpenter$", "$missions_beekeeper$", "$missions_tea_master$", "$missions_bridge_keeper$", "$missions_peddler$", "$missions_headman$"]
const BANDITS := ["$missions_red_rag_gang$", "$missions_black_fox_raiders$", "$missions_iron_tooth_bandits$", "$missions_broken_sword_gang$", "$missions_night_crows$", "$missions_salt_road_bandits$", "$missions_yellow_dust_gang$", "$missions_bone_masks$", "$missions_mountain_wolves$", "$missions_rusty_chain_gang$"]
const ROGUES := ["$missions_rogue_chunin$", "$missions_ninja_for_hire$", "$missions_false_priest$", "$missions_poison_master$", "$missions_marauder_ninja$", "$missions_mercenary_swordsman$", "$missions_seal_thief$", "$missions_shadow_merchant$"]
const BOSS_T := ["$missions_one_eye$", "$missions_red_claw$", "$missions_old_wolf$", "$skills_tai1_name$", "$missions_silent$", "$missions_snake_tongue$", "$missions_black_raven$", "$missions_gold_tooth$", "$missions_broken_nose$", "$combat_storm$"]
const PLACES := ["$missions_mill$", "$missions_old_bridge$", "$missions_mountain_pass$", "$missions_forest_shrine$", "$missions_abandoned_mine$", "$missions_riverbank$", "$missions_rice_paddy$", "$missions_old_fort$", "$missions_bamboo_grove$", "$missions_inn_place$"]
const COLLECT := [
	["$missions_medicinal_herbs$", "şifalı ot", "$missions_hospital_has_run_out_medicine$"],
	["$missions_lost_letters$", "mektup", "$missions_postmans_bag_tore_storm_letters$"],
	["$missions_scattered_cargo$", "$missions_cargo_crate$", "$missions_overturned_carts_load_spilled_down$"],
	["$missions_wild_mushrooms$", "$missions_wild_mushroom$", "$missions_innkeeper_needs_wild_mushrooms_for$"],
	["$missions_wild_honey$", "$missions_honeycomb$", "$missions_beekeepers_hives_were_knocked_over$"],
	["$missions_river_stones$", "$missions_flat_river_stone$", "$missions_flat_stones_from_river_needed$"],
	["$missions_runaway_chickens$", "tavuk", "$missions_coop_door_was_left_open$"],
	["$missions_old_seal_tags$", "$missions_seal_tag$", "$missions_there_still_active_seal_tags$"],
	["$missions_bird_eggs$", "$missions_rare_bird_egg$", "$missions_scholar_studying_eggs_rare_birds$"],
	["$missions_lost_toys$", "$missions_wooden_toy$", "$missions_children_lost_their_wooden_toys$"],
	["$missions_paper_lanterns$", "$missions_paper_lantern$", "$missions_festival_lanterns_blew_away_wind$"],
	["$missions_tea_leaves$", "$missions_tea_leaf$", "$missions_tea_master_wants_wild_tea$"],
	["$missions_lost_kunai$", "$missions_old_kunai$", "$missions_rusty_kunai_need_collecting_from$"],
	["$missions_firewood_gathering$", "$missions_dry_firewood$", "$missions_winter_coming_elders_home_needs$"],
	["$missions_fishing_nets$", "$missions_fishing_net$", "$missions_storm_flung_fishing_nets_onto$"],
]
const DEFEND := [
	["$missions_farm_raid$", "$missions_raiding_farm_at_night_protect$"],
	["$missions_market_brawl$", "$missions_bullying_people_at_market_knocking$"],
	["$missions_bridge_defense$", "$missions_want_seize_bridge_connecting_village$"],
	["$missions_mill_siege$", "$missions_coming_loot_mills_flour_stores$"],
	["$missions_inn_raid$", "$missions_have_taken_haunting_roadside_inn$"],
	["$missions_temple_guard$", "$missions_have_their_eyes_temples_sacred$"],
	["$missions_harvest_festival$", "$missions_plan_cause_chaos_during_harvest$"],
	["$missions_mine_entrance$", "$missions_have_seized_miners_entrance_workers$"],
	["$missions_harbour_dock$", "$missions_preparing_attack_cargo_ships_at$"],
]
const CAMP := [
	["$missions_highwaymen$", "$missions_robbing_travellers_trade_road_break$"],
	["$missions_illegal_miners$", "$missions_digging_mountain_mine_without_permission$"],
	["$missions_counterfeit_mint$", "$missions_minting_fake_ryo_spreading_them$"],
	["$missions_illegal_weapons_cache$", "$missions_stockpiling_forbidden_weapons_camp$"],
	["$missions_raider_camp$", "$missions_who_have_been_raiding_nearby$"],
	["$missions_smuggler_camp$", "$missions_smuggling_goods_across_border_hiding$"],
	["$missions_ransomers$", "$missions_kidnapping_merchants_for_ransom_break$"],
	["$missions_old_fort_raiders$", "$missions_have_settled_abandoned_fort_spreading$"],
	["$missions_forest_arsonists$", "$missions_burning_forest_grab_land_cheap$"],
]
const ESCORT := [
	["$missions_merchant_caravan$", "$missions_merchant_carrying_goods_neighbouring_town$", "$missions_my_goods_valuable_keep_eyes$", "$missions_we_made_safe_sound_youve$"],
	["$missions_travelling_doctor$", "$missions_travelling_doctor_taking_medicine_village$", "$missions_if_medicine_doesnt_arrive_time$", "$missions_we_made_time_sick_will$"],
	["$missions_bridal_procession$", "$missions_heading_their_wedding_neighbouring_town$", "$missions_this_journey_most_important_day$", "$missions_will_come_my_wedding_too$"],
	["$missions_old_priest$", "$missions_old_priest_taking_sacred_scroll$", "$missions_this_scroll_has_been_protected$", "$missions_scroll_has_reached_its_place$"],
	["$missions_scholar_their_books$", "$missions_scholar_moving_their_rare_books$", "$missions_my_books_worth_more_than$", "$missions_knowledge_safe_thank_young_ninja$"],
	["$missions_travelling_theatre$", "$missions_travelling_theatre_troupe_its_leader$", "$missions_our_stage_costumes_cart_dont$", "$missions_front_row_ticket_tonights_show$"],
	["$missions_bridge_builder$", "$missions_bridge_builder_going_repair_collapsed$", "$missions_if_bridge_repaired_someone_will$", "$missions_bridge_will_stand_again_thanks$"],
	["$missions_envoys_letter$", "$missions_daimyos_envoy_carrying_secret_letter$", "$missions_dont_ask_whats_letter_just$", "$missions_mission_complete_daimyo_wont_forget$"],
]
const RESCUE := [
	# başlık, özet, köyde bekleyen yakını, kavuşunca rehinenin sözü, yakınının sözü, teşekkür
	["$missions_kidnapped_apprentice$", "$missions_blacksmiths_apprentice_was_kidnapped_by$", "$missions_blacksmith$", "$missions_master$", "$missions_kid_anvil_was_so_empty$", "$missions_brought_my_apprentice_back_alive$"],
	["$missions_missing_hunter$", "$missions_hunter_hasnt_returned_for_days$", "$missions_hunters_spouse$", "$missions_im_back_im_here$", "$missions_ive_been_waiting_at_door$", "$missions_brought_them_back_me_ive$"],
	["$missions_hostage_merchant$", "$missions_merchant_was_kidnapped_for_ransom$", "$missions_merchants_sibling$", "$missions_my_sibling$", "$missions_we_couldnt_raise_ransom_youre$", "$missions_money_we_set_aside_for$"],
	["$missions_kidnapped_healer$", "$missions_villages_only_healer_was_kidnapped$", "$missions_headman$", "$missions_headman_how_patients$", "$missions_our_healer_back_patients_waiting$", "$missions_if_village_had_lost_its$"],
	["$missions_missing_student$", "$missions_academy_student_went_out_for$", "$talk_academy_teacher$", "Sensei!", "$missions_little_rascal_no_more_sneaking$", "$missions_saved_my_student_teachers_took$"],
	["$missions_captive_reporter$", "$missions_travelling_reporter_was_captured_after$", "$missions_printer$", "$missions_boss_i_didnt_miss_story$", "$missions_forget_story_youre_alive$", "$missions_tomorrows_edition_will_open_with$"],
]
const CHASE := [
	["$missions_pickpocket$", "$missions_pickpocket_stole_purse_at_market$", "$missions_pickpocket$"],
	["$missions_escaped_prisoner$", "$missions_prisoner_has_escaped_from_their$", "$missions_fugitive_prisoner$"],
	["$missions_stolen_necklace$", "$missions_thief_snatched_heirloom_necklace$", "$missions_necklace_thief$"],
	["$missions_runaway_courier$", "$missions_courier_carrying_secret_message_trying$", "$missions_suspicious_courier$"],
	["$missions_ramen_thief$", "$missions_someone_snatched_ramen_shops_entire$", "$missions_recipe_thief$"],
]
const STEALTH := [
	["$missions_stolen_scroll$", "$missions_training_scroll_stolen_from_village$", "parşömen"],
	["$missions_secret_ledger$", "$missions_hiding_their_dirty_money_ledger$", "$missions_black_ledger$"],
	["$missions_seal_key$", "$missions_have_got_hold_old_seal$", "$missions_seal_key_2$"],
	["$missions_forged_documents$", "$missions_forging_travel_papers_bring_back$", "$missions_forged_document$"],
	["$missions_lost_map$", "$missions_map_showing_villages_secret_passages$", "$missions_secret_map$"],
]
const DUEL := [
	["$missions_dojo_challenge$", "$missions_dojo_master_challenging_villages_young$"],
	["$missions_wandering_ronin$", "$missions_masterless_samurai_looking_for_opponent$"],
	["$missions_gambling_den_bouncer$", "$missions_gambling_dens_bouncer_beats_up$"],
	["$missions_old_rival$", "$missions_old_rival_from_academy_wants$"],
	["$missions_tournament_final$", "$missions_strong_opponent_faces_town_tournament$"],
]
const INVEST := [
	["$missions_missing_rice_sacks$", "$missions_sacks_rice_disappear_from_granary$", "$missions_rice_trail$",
		["$missions_watchman_had_fallen_asleep_but$", "$missions_i_heard_whispers_bushes_at$"],
		[["$missions_bandits_mountains$", true], ["$missions_granary_owner_himself$", false], ["$missions_neighbouring_farmer$", false]]],
	["$missions_poisoned_well$", "$missions_village_well_has_been_poisoned$", "$missions_poison_bottle$",
		["$missions_i_saw_man_i_didnt$", "$missions_there_was_empty_bottle_by$"],
		[["$missions_poison_selling_gang$", true], ["$missions_master_who_dug_well$", false], ["$missions_wandering_priest$", false]]],
	["$missions_burned_stable$", "$missions_stable_was_set_fire_at$", "$missions_burnt_rag$",
		["$missions_before_fire_i_heard_horses$", "$missions_morning_i_found_oil_soaked$"],
		[["$missions_gang_demanding_protection_money$", true], ["$missions_stable_owners_son$", false], ["$combat_lightning$", false]]],
	["$missions_vanishing_travellers$", "$missions_travellers_who_come_inn_never$", "$missions_torn_travel_bag$",
		["$missions_carts_were_quietly_leaving_inn$", "$missions_innkeepers_new_helpers_have_very$"],
		[["$missions_gang_using_inn_as_front$", true], ["$missions_wolves$", false], ["$missions_travellers_left_their_own_will$", false]]],
]


static func _rand(a: Array, rng: RandomNumberGenerator):
	return a[rng.randi() % a.size()]


static func _person(rng: RandomNumberGenerator) -> String:
	return "%s %s" % [_rand(JOBS, rng), _rand(FIRST_M if rng.randf() < 0.5 else FIRST_F, rng)]


## Cümle içindeki çete adı ("the Night Crows are robbing..."); tek dövüşçünün adı ayrı anahtar
static func _many(en: String) -> String:
	return en.left(-1) + "_many$" if en.begins_with("$") else en.replace("missions_agent", "missions_agent_many")


## Ad listesindeki kişinin cinsiyetiyle birlikte (cümlede he / she)
static func person_of(nm: String) -> String:
	return Lang.who({"name": nm, "gender": "f" if nm in FIRST_F else ("m" if nm in FIRST_M else "")})


static func _name(rng: RandomNumberGenerator) -> String:
	return _rand(FIRST_M if rng.randf() < 0.5 else FIRST_F, rng)


## Rütbeye uygun düşman türü ve adı
static func _foe(r: String, here: String, rng: RandomNumberGenerator) -> Array:
	match r:
		"D":
			return ["bandit", "$missions_thug$"]
		"C":
			return ["bandit", _rand(BANDITS, rng)] if rng.randf() < 0.7 else ["rogue", _rand(ROGUES, rng)]
		"B":
			if rng.randf() < 0.35:
				var fv = _rand(["oto", "kumo", "kiri", "iwa", "suna"].filter(func(x): return x != here), rng)
				return [fv, Lang.f("missions_agent", {"suna": {"oto": "$missions_sound$", "kumo": "$missions_cloud$", "kiri": "$menus_mist$", "iwa": "$missions_stone$", "suna": "$missions_sand$"}[fv]})]
			return ["rogue", _rand(ROGUES, rng)] if rng.randf() < 0.6 else ["bandit", _rand(BANDITS, rng)]
	if rng.randf() < 0.3:
		return ["rogue", "$missions_mercenary_ninja$"]
	return ["rogue", _rand(ROGUES, rng)]


## Bir köy panosu için n görev kalıbı (MissionLocal biçimi)
static func specs(here: String, ranks: Array, n: int) -> Array:
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var recent: Array = Game.profile.get("mis_recent", [])
	var out = []
	var tries = 0
	while out.size() < n and tries < n * 8:
		tries += 1
		var r: String = _rand(ranks, rng)
		var sp = _one(here, r, rng)
		if sp.is_empty() or sp["t"] in recent or out.any(func(x): return x["t"] == sp["t"]):
			continue
		out.append(sp)
	return out


## Rütbeye göre çıkabilen görev kalıpları (zaman atlama da buradan okur)
const PATS := {"D": ["collect", "collect", "defend", "chase"], "C": ["collect", "defend", "camp", "escort", "rescue", "patrol", "chase", "investigate", "duel"],
	"B": ["camp", "escort", "rescue", "stealth", "investigate", "defend", "duel", "patrol"], "A": ["camp", "escort", "stealth", "defend", "duel", "rescue"],
	"S": ["camp", "stealth"]}


static func _one(here: String, r: String, rng: RandomNumberGenerator) -> Dictionary:
	var pats: Array = PATS[r]
	var p: String = _rand(pats, rng)
	var foe = _foe(r, here, rng)
	var giver = _person(rng)
	var sp = {"r": r, "p": p, "e": foe[0], "en": foe[1], "g": giver}
	var gang := _many(String(foe[1]))
	match p:
		"collect":
			var c: Array = _rand(COLLECT, rng)
			sp.merge({"t": c[0], "b": c[2], "item": c[1], "n": rng.randi_range(4, 8),   # 2026-12-05 kullanıcı: tek parçalık D-rank geri alındı, yerde ne kadarsa toplanır
				"s1": Lang.f("missions_youd_better_hurry_little", {"text": c[2]}), "s2": "$missions_brought_them_all_great_well$"})
			if r != "D":
				sp["ge"] = foe[0]
				sp["gn"] = 2 + (1 if r == "B" else 0)
				sp["b"] += Lang.f("missions_roaming_area_be_careful", {"gang": gang})
		"defend":
			var d: Array = _rand(DEFEND, rng)
			var w = {"D": [2], "C": [3, 3], "B": [3, 4, 4], "A": [4, 4, 5], "S": [5, 5, 6]}[r]
			sp.merge({"t": d[0], "b": Lang.fmt(d[1], gang), "w": w, "s1": Lang.f("missions_please_help", {"gang": (Lang.fmt(d[1], gang))}), "s2": "$missions_theyre_gone_without_would_all$"})
		"camp":
			var cp: Array = _rand(CAMP, rng)
			sp.merge({"t": cp[0], "b": Lang.fmt(cp[1], gang), "n": {"C": 4, "B": 5, "A": 6, "S": 7}.get(r, 4),
				"s1": Lang.f("missions_their_camp_must_be_near", {"rng": _rand(PLACES, rng)}), "s2": "$missions_they_wont_dare_come_around$"})
			if r in ["B", "A", "S"]:
				sp["boss"] = _rand(BOSS_T, rng)   # yalnız lakap: "Tek Göz Mühür" gibi yarım çete adı iki dilde de anlamsızdı
		"escort":
			var es: Array = _rand(ESCORT, rng)
			var who = _name(rng)
			sp.merge({"t": es[0], "b": Lang.fmt(es[1], who), "npc": who, "s1": es[2], "s2": es[3]})
		"rescue":
			var rs: Array = _rand(RESCUE, rng)
			var h = _name(rng)
			sp.merge({"t": rs[0], "b": Lang.fmt(rs[1], h) + Lang.f("missions_camp_where_theyre_held_near", {"rng": _rand(PLACES, rng)}), "hostage": h, "kin": "%s %s" % [rs[2], _name(rng)], "k1": rs[3], "k2": rs[4], "s2": rs[5], "n": {"C": 3, "B": 4, "A": 5}.get(r, 4),
				"s": "$missions_came_untie_ropes_lets_get$"})
		"patrol":
			sp.merge({"t": Lang.f("missions_patrol", {"rng": Lang.cap(String(_rand(PLACES, rng)))}), "b": Lang.f("missions_suspicious_tracks_have_been_seen", {"rng": _rand(PLACES, rng)}),
				"n": 2 + (1 if r == "B" else 0)})
		"chase":
			var ch: Array = _rand(CHASE, rng)
			sp.merge({"t": ch[0], "b": Lang.fmt(ch[1], _name(rng)), "en": ch[2]})
		"stealth":
			var st: Array = _rand(STEALTH, rng)
			sp.merge({"t": st[0], "b": Lang.fmt(st[1], gang), "item": st[2]})
		"duel":
			var du: Array = _rand(DUEL, rng)
			var opp = "%s %s" % [_rand(["$kage_master$", "Rōnin", "$missions_bouncer$", "$missions_youngster$", "$missions_swordsman$"], rng), _name(rng)]
			sp.merge({"t": du[0], "b": du[1], "g": opp, "en": opp, "e": "rogue",
				"hp": {"C": 450.0, "B": 700.0, "A": 1000.0}.get(r, 700.0), "lv": {"C": 14, "B": 22, "A": 32}.get(r, 22),
				"s1": "$missions_so_youre_one_who_accepted$", "s2": "$missions_i_lost_but_fought_well$"})
		"investigate":
			var iv: Array = _rand(INVEST, rng)
			sp.merge({"t": iv[0], "b": iv[1], "g": giver, "w1": _person(rng), "w1s": iv[3][0], "w2": _person(rng), "w2s": iv[3][1], "c": iv[4], "item": iv[2],
				"n": 3 + (1 if r == "B" else 0)})
	return sp


## Alınan görevin başlığını "son görülenler"e ekle (tekrar gelmesin)
static func remember(title: String) -> void:
	var p = Game.profile
	if p.is_empty():
		return
	if not p.has("mis_recent"):
		p["mis_recent"] = []
	var rc: Array = p["mis_recent"]
	rc.append(title)
	while rc.size() > 25:
		rc.pop_front()
