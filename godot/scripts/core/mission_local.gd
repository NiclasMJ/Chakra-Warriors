class_name MissionLocal
extends RefCounted
## Köylere özgü görev havuzları (yerel renk). Her girdi bir kalıp (p) + metinlerdir; Missions._from_spec adımlara çevirir.
## Kalıplar: escort, camp, collect, defend, rescue, patrol, duel, investigate, chase, stealth
## r: rank, t: başlık, b: brifing, g: görevi veren, s1/s2: giverin repliği (başta/sonda), e: düşman türü, en: düşman adı, n: sayı

const POOL := {
	"konoha": [
		{"r": "D", "p": "collect", "t": "$missions_hokage_rock_cleaning$", "b": "$missions_birds_have_nested_giant_faces$", "g": "$missions_ishida_rock_caretaker$", "item": "$missions_birds_nest$", "n": 6, "s1": "$missions_there_nests_even_noses_know$", "s2": "$missions_spotless_hokage_would_be_grateful$"},
		{"r": "D", "p": "collect", "t": "$missions_academy_storeroom$", "b": "$missions_academys_training_kunai_scattered_all$", "g": "$missions_goro_academy_janitor$", "item": "$missions_training_kunai$", "n": 8, "s1": "$missions_students_throw_them_everywhere_8$", "s2": "$missions_okay_count_adds_up_were$"},
		{"r": "C", "p": "camp", "t": "$missions_forest_smugglers$", "b": "$missions_theres_gang_illegally_logging_land$", "g": "$missions_moku_forest_warden$", "e": "bandit", "en": "$missions_illegal_logger$", "n": 4, "s1": "$missions_these_trees_hundred_years_old$", "s2": "$missions_forest_can_breathe_again_will$"},
		{"r": "B", "p": "stealth", "t": "$missions_sound_spies$", "b": "$missions_spies_from_sound_village_copying$", "e": "oto", "item": "$missions_stolen_map$"},
		{"r": "A", "p": "duel", "t": "$missions_swordmasters_duel$", "b": "$missions_wandering_swordmaster_wants_fight_konohas$", "g": "$missions_hayabusa_foreign_swordsman$", "e": "samurai", "en": "$missions_swordmaster_hayabusa$", "hp": 900.0, "lv": 28, "s1": "$missions_lets_see_how_strong_land$", "s2": "$missions_my_sword_broken_but_my$"},
	],
	"suna": [
		{"r": "C", "p": "escort", "t": "$missions_desert_caravan$", "b": "$missions_caravan_carrying_water_spices_sets$", "npc": "$missions_rashid_caravan_leader$", "e": "bandit", "en": "$missions_sand_bandit$", "s1": "$missions_we_must_reach_oasis_before$", "s2": "$missions_oasis_without_this_journey_caravan$"},
		{"r": "B", "p": "rescue", "t": "$missions_lost_sandstorm$", "b": "$missions_expedition_team_lost_storm_being$", "hostage": "$missions_leyla_scout$", "kin": "$missions_harun_expedition_leader$", "k1": "$missions_commander$", "k2": "$missions_leyla_we_thought_storm_had$", "s2": "$missions_thanks_i_didnt_lose_another$", "e": "bandit", "en": "$missions_desert_raider$", "n": 4, "s": "$missions_water_these_bandits_caught_us$"},
		{"r": "C", "p": "investigate", "t": "$missions_puppet_workshop_thefts$", "b": "$missions_mechanical_puppet_parts_being_stolen$", "g": "$missions_master_puppeteer_sasago$", "w1": "$missions_kanta_apprentice$", "w1s": "$missions_at_night_i_heard_rope$", "w2": "$missions_bakir_watchman$", "w2s": "$missions_someone_leaving_by_west_gate$", "item": "$paths_puppet_part$", "c": [["$missions_parts_smugglers_canyon$", true], ["$missions_kanta_apprentice$", false], ["$missions_rival_puppeteer$", false]], "e": "bandit", "en": "$missions_parts_smuggler$", "n": 3},
		{"r": "C", "p": "camp", "t": "$missions_scorpion_nest_gang$", "b": "$missions_poison_dealers_nicknamed_scorpions_have$", "g": "$missions_nadia_healer$", "e": "rogue", "en": "$missions_scorpion_gang$", "n": 3, "s1": "$missions_their_poison_put_two_children$", "s2": "$missions_i_can_prepare_antidote_now$"},
		{"r": "D", "p": "defend", "t": "$missions_oasis_water_feud$", "b": "$missions_two_caravans_have_come_blows$", "g": "$missions_omar_oasis_keeper$", "e": "bandit", "en": "$missions_hired_thug$", "w": [2, 3], "s1": "$missions_water_belongs_everyone_but_these$", "s2": "$missions_theyve_calmed_down_water_will$"},
	],
	"kiri": [
		{"r": "C", "p": "defend", "t": "$missions_fishing_village_defense$", "b": "$missions_pirates_land_fishing_village_when$", "g": "$missions_umihiko_fishing_chief$", "e": "bandit", "en": "$missions_mist_pirate$", "w": [3, 3, 4], "s1": "$missions_when_mist_lifts_well_see$", "s2": "$missions_pirates_have_gone_back_sea$"},
		{"r": "B", "p": "stealth", "t": "$missions_pirate_treasure$", "b": "$missions_take_sea_chart_stolen_from$", "e": "bandit", "en": "$missions_pirate_lookout$", "item": "$missions_sea_chart$"},
		{"r": "B", "p": "escort", "t": "$missions_refugee_convoy$", "b": "$missions_family_forced_flee_because_their$", "npc": "$missions_yukiya_head_fleeing_family$", "e": "rogue", "en": "$missions_hunter_ninja$", "s1": "$missions_just_because_blood_we_were$", "s2": "$missions_harbour_new_life_we_will$"},
		{"r": "A", "p": "duel", "t": "$missions_swordsmans_trial$", "b": "$missions_kiris_legendary_swordsman_tradition_candidate$", "g": "$missions_shiomaru_former_swordsman$", "e": "kiri", "en": "$missions_shiomaru_former_swordsman$", "hp": 950.0, "lv": 30, "s1": "$missions_if_cant_hear_my_sword$", "s2": "$missions_saw_me_even_mist_youre$"},
		{"r": "C", "p": "patrol", "t": "$missions_mist_patrol$", "b": "$missions_when_mist_thickens_walk_route$", "e": "rogue", "en": "$missions_mist_ambusher$", "n": 2},
	],
	"kumo": [
		{"r": "C", "p": "patrol", "t": "$missions_cliff_patrol$", "b": "$missions_complete_patrol_route_kumos_steep$", "e": "iwa", "en": "$missions_iwa_spy$", "n": 2},
		{"r": "B", "p": "collect", "t": "$missions_thunderstorm_research$", "b": "$missions_researchers_want_charged_crystals_from$", "g": "$missions_ikazuchi_researcher$", "item": "$missions_lightning_crystal$", "n": 6, "ge": "rogue", "gn": 2, "s1": "$missions_storm_only_lasts_hour_we$", "s2": "$missions_magnificent_well_try_new_chakra$"},
		{"r": "A", "p": "camp", "t": "$missions_cloud_ruins_expedition$", "b": "$missions_rogue_ninja_searching_for_forbidden$", "g": "$missions_sora_archaeologist$", "e": "rogue", "en": "$missions_ruin_looter$", "n": 4, "boss": "$missions_kongo_looter_leader$", "s1": "$missions_if_seals_ruins_opened_itll$", "s2": "$missions_seals_intact_cloud_village_debt$"},
		{"r": "B", "p": "chase", "t": "$missions_rival_village_spy$", "b": "$missions_disguised_spy_at_market_stole$"},
	],
	"iwa": [
		{"r": "C", "p": "rescue", "t": "$missions_landslide_rescue$", "b": "$missions_landslide_has_trapped_mine_workers$", "hostage": "$missions_tetsuo_miner$", "kin": "$missions_kinu_miners_wife$", "k1": "Kinu!", "k2": "$missions_tetsuo_when_no_word_came$", "s2": "$missions_pulled_my_husband_out_from$", "e": "bandit", "en": "$missions_mine_looter$", "n": 4, "s": "$missions_rocks_fell_then_these_thugs$"},
		{"r": "C", "p": "camp", "t": "$missions_mine_bandits$", "b": "$missions_bandits_haunting_land_earths_mines$", "g": "$missions_gansuke_mine_foreman$", "e": "bandit", "en": "$missions_mine_bandit$", "n": 5, "s1": "$missions_three_carts_ore_missing_their$", "s2": "$missions_ore_back_youre_ninja_as$"},
		{"r": "B", "p": "investigate", "t": "$missions_explosive_clay_accident$", "b": "$missions_explosive_clay_blew_up_workshop$", "g": "$missions_bakuro_workshop_chief$", "w1": "$missions_nendo_journeyman$", "w1s": "$missions_before_explosion_someone_was_tampering$", "w2": "$missions_iwaki_watchman$", "w2s": "$missions_at_night_i_saw_tracks$", "item": "$missions_clay_fragment$", "c": [["$missions_hired_saboteurs$", true], ["$missions_nendo_journeyman$", false], ["$missions_just_accident$", false]], "e": "rogue", "en": "$missions_saboteur$", "n": 3},
		{"r": "A", "p": "defend", "t": "$missions_border_stone_fort_drill$", "b": "$missions_live_ammunition_drill_at_stone$", "g": "$missions_ganryu_fort_commander$", "e": "genin_rival", "en": "$missions_drill_soldier$", "w": [3, 4, 4], "s1": "$missions_nobody_goes_easy_this_drill$", "s2": "$missions_fort_stands_tsuchikage_will_smile$"},
	],
	"ame": [
		{"r": "C", "p": "investigate", "t": "$missions_orphan_gang$", "b": "$missions_rain_soaked_factory_city_gang$", "g": "$missions_kurokawa_factory_foreman$", "w1": "$missions_ame_street_kid$", "w1s": "$missions_we_only_steal_for_food$", "w2": "$missions_sabi_watchman$", "w2s": "$missions_beyond_canal_theres_tent_camp$", "item": "$missions_wet_receipt$", "c": [["$missions_smugglers_using_children$", true], ["$missions_orphans$", false], ["$missions_factory_workers$", false]], "e": "rogue", "en": "$missions_child_exploiter$", "n": 3},
		{"r": "B", "p": "stealth", "t": "$missions_tower_intrigue$", "b": "$missions_traitor_among_rain_villages_leaders$", "e": "rogue", "en": "$missions_traitor_guard$", "item": "$missions_secret_letter_2$"},
	],
	"nami": [
		{"r": "C", "p": "escort", "t": "$missions_bridge_builder$", "b": "$missions_bridge_builder_going_fetch_materials$", "npc": "$missions_kaiji_bridge_builder$", "e": "bandit", "en": "$missions_company_thug$", "s1": "$missions_when_this_bridge_finished_our$", "s2": "$missions_materials_here_bridge_will_salute$"},
		{"r": "B", "p": "camp", "t": "$missions_shipping_company_gangsters$", "b": "$missions_raid_weapons_store_gangster_company$", "g": "$missions_sanpei_dockworker$", "e": "rogue", "en": "$missions_company_mercenary$", "n": 4, "boss": "$missions_kurofune_company_boss$", "s1": "$missions_we_cant_fish_because_their$", "s2": "$missions_harbour_free_theres_fish_festival$"},
	],
	"taki": [
		{"r": "C", "p": "collect", "t": "Kahraman Suyu", "b": "$missions_hero_water_at_roots_sacred$", "g": "$missions_midori_tree_guardian$", "item": "$missions_hero_water$", "n": 5, "ge": "rogue", "gn": 2, "s1": "$missions_this_water_grants_great_power$", "s2": "$missions_water_safe_even_tree_seems$"},
		{"r": "B", "p": "defend", "t": "$missions_guarding_sacred_tree$", "b": "$missions_mercenary_ninja_who_want_hero$", "g": "$missions_seiryu_guard_commander$", "e": "rogue", "en": "$missions_mercenary_ninja$", "w": [3, 4], "s1": "$missions_if_tree_falls_taki_falls$", "s2": "$missions_roots_safe_taki_will_remember$"},
	],
	"yu": [
		{"r": "D", "p": "chase", "t": "$missions_hot_spring_peeper$", "b": "$missions_some_shameless_person_peeping_at$"},
		{"r": "C", "p": "escort", "t": "$missions_tourist_group$", "b": "$missions_wealthy_tourists_heading_up_hot$", "npc": "$missions_onsuke_tour_guide$", "e": "bandit", "en": "$missions_road_robber$", "s1": "$missions_our_guests_came_enjoy_hot$", "s2": "$missions_tourists_happy_tips_generous_hot$"},
	],
	"shimo": [
		{"r": "C", "p": "rescue", "t": "$missions_stranded_blizzard$", "b": "$missions_rescue_travellers_stranded_mountain_pass$", "hostage": "$missions_fuyuko_traveller$", "kin": "$missions_setsu_innkeeper$", "k1": "$missions_setsu_hearth_still_burning$", "k2": "$missions_fuyuko_when_pass_closed_i$", "s2": "$missions_theres_always_place_for_by$", "e": "bandit", "en": "$missions_snow_bandit$", "n": 3, "s": "$missions_i_cant_feel_my_hands$"},
	],
	"tani": [
		{"r": "C", "p": "camp", "t": "$missions_valley_raiders$", "b": "$missions_gang_that_looted_valley_villages$", "g": "$missions_headman_tanigawa$", "e": "bandit", "en": "$missions_valley_raider$", "n": 4, "s1": "$missions_they_took_everything_we_had$", "s2": "$missions_granaries_full_winter_doesnt_scare$"},
	],
	"uzushio": [
		{"r": "B", "p": "collect", "t": "$missions_whirlpool_ruins$", "b": "$missions_sealing_scrolls_being_looted_from$", "g": "$missions_uzuki_historian$", "item": "$missions_sealing_scroll$", "n": 5, "ge": "rogue", "gn": 3, "s1": "$missions_these_ruins_legacy_sealing_masters$", "s2": "$missions_scrolls_safe_spirit_whirlpool_lives$"},
	],
	"tetsu": [
		{"r": "B", "p": "duel", "t": "$missions_duel_honour$", "b": "$missions_samurai_claims_their_villages_honour$", "g": "$missions_kenshiro_samurai$", "e": "samurai", "en": "$missions_kenshiro_samurai$", "hp": 700.0, "lv": 22, "s1": "$missions_ninja_with_my_sword_ill$", "s2": "$missions_im_defeated_but_was_honourable$"},
		{"r": "C", "p": "escort", "t": "$missions_snowy_pass$", "b": "$missions_get_envoy_bound_for_land$", "npc": "$missions_fubuki_envoy$", "e": "bandit", "en": "$missions_pass_bandit$", "s1": "$missions_blizzards_this_pass_swallow_people$", "s2": "$missions_weve_reached_general_samurai_will$"},
	],
	"kusa": [
		{"r": "C", "p": "patrol", "t": "$missions_grass_border_patrol$", "b": "$missions_find_spies_hiding_kusas_tall$", "e": "oto", "en": "$missions_sound_scout$", "n": 2},
	],
	"oto": [
		{"r": "B", "p": "stealth", "t": "$missions_sound_laboratory$", "b": "$missions_steal_records_test_subjects_abducted$", "e": "oto", "en": "$missions_laboratory_guard$", "item": "$paths_experiment_record$"},
	],
	"hamlet": [
		{"r": "D", "p": "collect", "t": "$missions_rice_harvest$", "b": "$missions_help_villagers_with_harvest_their$", "g": "$missions_haru_villager$", "item": "$missions_bundle_rice$", "n": 8, "s1": "$missions_if_we_dont_gather_before$", "s2": "$missions_we_wont_go_hungry_this$"},
		{"r": "C", "p": "defend", "t": "$missions_hamlet_defense$", "b": "$missions_bandits_threatening_little_hamlet$", "g": "$missions_hamlet_elder$", "e": "bandit", "en": "Haydut", "w": [2, 3, 3], "s1": "$missions_we_have_no_fighters_ninja$", "s2": "$missions_children_safe_this_hamlet_wont$"},
	],
}
