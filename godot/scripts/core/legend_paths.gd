class_name LegendPaths
extends Node
## Efsane Yolları: kanon ninjaların imza teknikleri, dünyada saklı özgün ustalardan öğrenilir (kanon karakter yok).
## Hikâyeye bağlı değil, isteğe bağlı keşif içeriği:
##   söylenti (seviye gelince) → inini bul (yaklaşınca) → ustanın sınav görevi → yola katıl (pasif bonus + ilk teknik)
##   → teknikleri seviyeye göre ustadan öğren (Ryō; bazıları ayrı görev, karanlık olanlar köy itibarı düşürür).
## Teknik verisi: tools/build_data.py NEW_PATH / PATH_TAG ("path:<id>"), uygulamalar: PathJutsu.
## Profil: profile["paths"][id] = {"s": durum, "q": ""}  durum: 0 bilinmiyor, 1 söylenti, 2 in bulundu, 3 sınavda, 4 yolda

enum {UNKNOWN, RUMOR, FOUND, TRIAL, JOINED}

## Yol mekânlarındaki antrenman noktaları (PathLairs yazar): pid -> {"posts": [..], "weights": [..], "boulder": .., "pushup": ..}
static var drill_spots: Dictionary = {}
## Teknik öğrenme antrenmanları (ustanın gözetiminde, mekânda gerçek iş — tıkla-öğren değil):
## jid -> {"type": "hits"|"laps", "n": hedef, "time": süre (sn, 0 = süresiz), "weights": bacak ağırlıklı mı, "say": ustanın sözü}
const DRILLS := {
	"omote_renge": {"type": "hits", "n": 40, "time": 0.0, "say": "$paths_lotus_begins_with_sturdy_body$"},
	"ura_renge": {"type": "laps", "n": 3, "time": 0.0, "say": "$paths_reverse_lotus_demands_breath_that$"},
	"asakujaku": {"type": "hits", "n": 80, "time": 60.0, "say": "$paths_morning_peacock_rain_punches_eighty$"},
	"hirudora": {"type": "laps", "n": 5, "time": 0.0, "weights": true, "say": "$paths_daytime_tiger_gathers_everything_single$"},
	# Yılan Yolu: zehir (kanon: yılan ustaları zehre bağışık, yılanlardan zehir toplar)
	"jagei_jubaku": {"type": "collect", "n": 6, "time": 120.0, "item": "$paths_venom_sac$", "say": "$paths_shadow_snakes_feed_venom_collect$"},
	"hebi_bunshin_no_jutsu": {"type": "survive", "n": 20, "time": 0.0, "say": "$paths_body_that_sheds_its_skin$"},
	"sen_ei_tajashu": {"type": "survive", "n": 30, "time": 0.0, "say": "$paths_thousand_snakes_burst_from_arms$"},
	# Kurbağa Bilgesi Yolu: kurbağa yağı toplama, saç iğnesi talimi, diken kalkanıyla yağan silaha dayanma (savunma tekniği)
	"gamayudan": {"type": "collect", "n": 6, "time": 100.0, "item": "$paths_oil_gourd$", "color": Color(0.85, 0.55, 0.15), "say": "$paths_toad_oil_soul_fire_collect$"},
	"kebari_senbon": {"type": "hits", "n": 30, "time": 40.0, "say": "$paths_hair_becomes_needle_when_hardened$"},
	"hari_jizo": {"type": "survive", "n": 20, "time": 0.0, "rain": true, "say": "$paths_spike_guardian_doesnt_flee_meets$"},
	# Kâğıt Yolu (Konan): kâğıdı anlamak (figür katlama), dağılan kelebekleri toplamak, kanatla zirveye çıkmak, kâğıt mızrak
	"kami_bunshin": {"type": "tend", "n": 3, "dwell": 4.0, "spots": "mats", "item": "$paths_paper_figure$", "say": "$paths_paper_body_begins_with_understanding$"},
	"kami_chocho": {"type": "collect", "n": 8, "time": 60.0, "item": "kelebek", "look": "butterfly", "say": "$paths_my_paper_butterflies_scattered_wind$"},
	"kami_tsubasa": {"type": "tend", "n": 1, "dwell": 2.0, "spots": "top", "item": "zirve", "time": 90.0, "say": "$paths_wings_open_for_those_who$"},
	"kami_yari": {"type": "hits", "n": 30, "time": 40.0, "say": "$paths_paper_spear_hardened_chakra_thirty$"},
	# Şifacı Yolu (kanon: Mistik Avuç ölmek üzere olan balıkla öğrenilir — Sakura/Tsunade; zehir çekme yaralı başında; chakra neşteri hassas kesik)
	"shousen": {"type": "tend", "n": 3, "dwell": 4.0, "spots": "basins", "item": "$paths_fish$", "say": "$paths_mystic_palm_requires_patience_three$"},
	"saikan_chushutsu_no_jutsu": {"type": "tend", "n": 4, "dwell": 3.0, "spots": "patients", "item": "hasta", "say": "$paths_four_wounded_ward_were_poisoned$"},
	"chakura_no_mesu": {"type": "hits", "n": 30, "time": 45.0, "say": "$paths_chakra_scalpel_cuts_muscle_not$"},
	# Silah Yolu (kanon: Tenten'in hedef talimi, parşömene geri mühürlenen silahlar, yağan silahları okuyan göz)
	"buki_kuchiyose": {"type": "throws", "n": 24, "time": 60.0, "min_d": 8.0, "say": "$paths_weapon_from_scroll_only_as$"},
	"tesso_kusari": {"type": "collect", "n": 8, "time": 90.0, "item": "silah", "look": "weapon", "say": "$paths_weapons_from_yesterdays_training_still$"},
	# Patlayıcı Kil Yolu (kanon: kil avuçtaki ağızda chakrayla yoğrulur; C1 atılan küçük figürler; kuşun sırtında uçuş; gömülü mayınlar)
	"kibaku_nendo": {"type": "tend", "n": 3, "dwell": 4.0, "spots": "vats", "item": "$paths_clay_trough$", "say": "$paths_clay_just_mud_until_its$"},
	"shi_wan": {"type": "throws", "n": 20, "time": 60.0, "min_d": 8.0, "say": "$paths_c1_talks_from_afar_from$"},
	"kil_ucan_kus": {"type": "tend", "n": 1, "dwell": 2.0, "spots": "top", "item": "zirve", "time": 90.0, "say": "$paths_art_looked_at_from_above$"},
	"bakuha_jirai": {"type": "collect", "n": 8, "time": 90.0, "item": "$paths_clay_mine$", "color": Color(0.93, 0.9, 0.8), "say": "$paths_eight_mines_from_yesterdays_trial$"},
	# Toprak Kini Yolu (kanon: kara iplik kırbaç gibi savrulur ve bedeni diker; Domu deriyi taş yapar)
	"jiongu_ito_kirbac": {"type": "hits", "n": 30, "time": 45.0, "say": "$paths_before_thread_leaves_arm_arm$"},
	"doton_domu": {"type": "survive", "n": 20, "time": 0.0, "rain": true, "say": "$paths_stone_hardened_skin_doesnt_flee$"},
	"jiongu": {"type": "tend", "n": 3, "dwell": 4.0, "spots": "slabs", "item": "beden", "say": "$paths_stitching_three_bodies_morgue_half$"},
	# Uçan Yıldırım Yolu (kanon: işaretli kunai atılır, işarete ışınlanılır; hız her şeydir)
	"hiraishin_kunai": {"type": "throws", "n": 20, "time": 60.0, "min_d": 8.0, "say": "$paths_mark_where_kunai_fell_from$"},
	"hiraishingiri": {"type": "tend", "n": 8, "dwell": 1.0, "spots": "marks", "item": "$paths_mark$", "time": 50.0, "say": "$paths_there_eight_marks_courtyard_touch$"},
	"hiraishin_ranbu": {"type": "hits", "n": 40, "time": 40.0, "say": "$paths_one_who_teleports_strikes_one$"},
	"hiraishin_ni_no_dan": {"type": "survive", "n": 20, "time": 0.0, "rain": true, "say": "$paths_second_step_getting_behind_incoming$"},
	# Şimşek Kılıcı Yolu (kanon: Chidori hızla koşarak saplanır, kaya yarar; akım bedenden boşalır; iğne ve mızrak olur)
	"raiton_chidori": {"type": "hits", "n": 30, "time": 40.0, "say": "$paths_thousand_birds_split_rock_thirty$"},
	"chidori_nagashi": {"type": "survive", "n": 20, "time": 0.0, "rain": true, "say": "$paths_current_flows_out_body_not$"},
	"chidori_senbon": {"type": "throws", "n": 8, "time": 120.0, "min_d": 8.0, "say": "$paths_when_lightning_becomes_needle_stings$"},
	"chidori_eiso": {"type": "throws", "n": 6, "time": 120.0, "min_d": 8.0, "posts": "slabs", "board": false, "say": "$paths_spear_grows_its_tip_wherever$"},
	# Jashin Yolu (kanon: ayin kanla çizilen çemberde yapılır; tırpan ve geri çekilen kazık; bedeni ölmez)
	"jashin_sanjin_kama": {"type": "hits", "n": 30, "time": 45.0, "say": "$paths_three_mouths_open_three_wounds$"},
	"jashin_kazik": {"type": "throws", "n": 20, "time": 60.0, "min_d": 8.0, "say": "$paths_stake_thrown_sinks_pulled_back$"},
	"jashin_ketsueki": {"type": "collect", "n": 6, "time": 90.0, "item": "$paths_blood_vial$", "color": Color(0.75, 0.08, 0.1), "say": "$paths_ritual_isnt_done_without_blood$"},
	"jashin_fumetsu": {"type": "survive", "n": 20, "time": 0.0, "say": "$paths_pain_prayer_jashin_sama_stand$"},
	# Sekiz Kuyruk Yolu (kanon: Gerçekler Şelalesi'nin önünde meditasyon; lariat; yedi kılıç; ritim)
	"hachibi_murekkep": {"type": "tend", "n": 1, "dwell": 6.0, "spots": "island", "item": "meditasyon", "say": "$paths_sit_island_front_waterfall_yo$"},
	"hachibi_lariat": {"type": "hits", "n": 30, "time": 40.0, "say": "$paths_lariat_isnt_strike_arm_its$"},
	"hachibi_yedi_kilic": {"type": "collect", "n": 7, "time": 90.0, "item": "$paths_swordsmanship$", "look": "weapon", "say": "$paths_my_seven_swords_got_stuck$"},
	"takoashi_bunshin_no_jutsu": {"type": "laps", "n": 3, "time": 0.0, "say": "$paths_severed_arm_runs_so_run$"},
	# Mürekkep Yolu (kanon: Sai her şeyi parşömene çizer; mürekkep sisi; Kök eğitimi duygusuz ve hassas)
	"sumi_bunshin_no_jutsu": {"type": "tend", "n": 3, "dwell": 4.0, "spots": "desks", "item": "$paths_drawing$", "say": "$paths_there_three_half_finished_drawings$"},
	"choju_giga": {"type": "hits", "n": 30, "time": 45.0, "say": "$paths_beast_draw_strikes_as_fast$"},
	"sumigasumi_no_jutsu": {"type": "survive", "n": 20, "time": 0.0, "say": "$paths_ink_mist_chokes_one_who$"},
	"hoki_sumi_ryu": {"type": "collect", "n": 6, "time": 90.0, "item": "$paths_ink_pot$", "color": Color(0.12, 0.12, 0.18), "say": "$paths_great_drawing_needs_lot_ink$"},
	# Akasuna Kukla Yolu (kanon: kukla parçaları elde birleştirilir; ağızdan iğne; zehir sisi)
	"gishu_senbon": {"type": "throws", "n": 20, "time": 60.0, "min_d": 8.0, "say": "$paths_needle_puppets_arm_kills_from$"},
	"shikomi_shinshin_happa": {"type": "tend", "n": 3, "dwell": 4.0, "spots": "benches", "item": "$paths_puppet_part$", "say": "$paths_half_built_puppets_wait_at$"},
	"sasori_doku_kemuri": {"type": "survive", "n": 20, "time": 0.0, "say": "$paths_puppeteer_who_doesnt_know_their$"},
	"kugutsu_hiruko": {"type": "hits", "n": 40, "time": 50.0, "say": "$paths_armor_puppets_tail_never_stops$"},
	"tekkosen": {"type": "survive", "n": 20, "time": 0.0, "rain": true, "say": "$paths_iron_fan_only_serves_eye$"},
}
var drill := {}   # aktif antrenman: {pid, jid, type, n, c, t, time, center, ang, dummies}

const PATHS := {
	"yilan": {
		"name": "$paths_snake_path$", "icon": "seal", "color": Color(0.66, 0.52, 0.88),
		"style": "$paths_snake_hands_kusanagi_cursed_seal$",
		"site": {"country": "sound", "off": Vector2(-1900, 1300), "kind": "snake", "clear": 52.0, "place": "$paths_nukegara_no_ana_mountains_land_sound$"},
		"mentor": {"name": "Kuchinawa Sesshin", "title": "$paths_skin_tailor$",
			"look": {"gender": "m", "skin": Color(0.70, 0.62, 0.62), "hair": Color(0.5, 0.5, 0.48), "hair_style": "kel", "eye": Color(0.70, 0.28, 0.90),
				"top": Color(0.13, 0.11, 0.16), "top2": Color(0.78, 0.76, 0.73), "pants": Color(0.13, 0.14, 0.15), "outer_style": "haori_uzun", "outer": Color(0.22, 0.14, 0.32), "outer_accent": Color(0.80, 0.78, 0.75),
				"band": null, "vest": null, "age": "adult", "old": 1.0, "mus": 0.7, "beard": true, "face_mark": "kırışık", "whole": true}},
		"rumor_level": 52, "join_level": 60,
		"rumor": "$paths_people_speak_dried_up_well_misty$",
		"intro": "$paths_old_tailor_sticks_needle_into_edge$",
		"passive": {"poison_resist": 0.3, "speed": 0.04},
		"passive_desc": "$paths_poison_resistance_30_speed_4$",
		"order": ["sen_ei_jashu", "jagei_jubaku", "hebi_bunshin_no_jutsu", "sen_ei_tajashu", "kuchiyose_rashomon", "kusanagi_kuchi", "gogyo_fuin",
			"sen_ei_ranjashu", "ten_no_juin", "orochimaru_no_juinjutsu", "mandara_no_jin", "orochimaru_ryu_no_kawarimi_no_jutsu", "hakuja_sennin_modo", "juin_ni_no_dankai",
			"kuchiyose_sanju_rashomon", "yamata_no_jutsu", "kuchiyose_edo_tensei", "sojasosai_no_jutsu", "ribashiburu", "sennyu_no_jutsu", "satsui_no_shisen", "hebi_nyoro", "chakura_kyuin_jutsu", "jaguchi_shibari", "shikokujaijin", "hebi_saisetsugo", "hakuja_shintai", "soma_no_ko"],
		"quest": {"kusanagi_kuchi": "sword", "ten_no_juin": "curse"},
		"dark": {"ten_no_juin": 15, "juin_ni_no_dankai": 20, "kuchiyose_edo_tensei": 40, "sojasosai_no_jutsu": 30},
	},
	"silah": {
		"name": "$paths_weapon_master_path$", "icon": "sword", "color": Color(0.95, 0.6, 0.35),
		"style": "$paths_summoning_weapons_from_scrolls_wire$",
		"site": {"country": "fire", "off": Vector2(-2840, 1300), "kind": "forge", "clear": 62.0, "place": "$paths_tetsuyama_forge_hills_land_fire$"},
		"mentor": {"name": "Tetsuno Kanae", "title": "$paths_weapon_master_smith$",
			"look": {"gender": "f", "skin": Color(0.93, 0.78, 0.64), "hair": Color(0.28, 0.16, 0.1), "hair_style": "atkuyruğu", "eye": Color(0.35, 0.22, 0.12),
				"top": Color(0.82, 0.28, 0.22), "top2": Color(0.6, 0.18, 0.14), "pants": Color(0.18, 0.17, 0.2), "vest": Color(0.42, 0.28, 0.16),
				"band": Color(0.2, 0.2, 0.25), "age": "adult"}},
		"rumor_level": 18, "join_level": 24,
		"rumor": "$paths_hills_west_konoha_there_was$",
		"intro": "$paths_smith_sets_down_his_hammer$",
		"passive": {"throw_dmg": 0.3, "w_all": 0.12},
		"passive_desc": "$paths_throwing_damage_30_all_weapons$",
		"order": ["buki_kuchiyose", "tesso_kusari", "soshoryu", "tekkosen", "ito_buki_arashi", "kuchiyose_tetsuzan",
			"bashosen_kaze_no_maki", "bashosen_hi_no_maki", "bashosen_rai_no_maki", "bashosen_mizu_no_maki", "kaifujutsu_shuriken", "enbu_ni_no_dan", "sogu_tensasai"],
		"quest": {"soshoryu": "dragons", "bashosen_kaze_no_maki": "fan"},
		"dark": {},
	},
	"tip": {
		"name": "$paths_healer_path_medical_ninja$", "icon": "potion", "color": Color(0.45, 0.9, 0.6),
		"style": "$paths_healing_with_mystic_palm_chakra$",
		"site": {"country": "hotwater", "off": Vector2(900, -700), "kind": "clinic", "clear": 50.0, "place": "$paths_yuge_healing_temple_land_hot$"},
		"mentor": {"name": "Hōseki Rindō", "title": "$paths_master_healer$",
			"look": {"gender": "f", "skin": Color(0.96, 0.84, 0.72), "hair": Color(0.85, 0.75, 0.45), "hair_style": "atkuyruğu", "eye": Color(0.55, 0.4, 0.2),
				"top": Color(0.92, 0.92, 0.9), "top2": Color(0.45, 0.75, 0.55), "pants": Color(0.3, 0.32, 0.36), "band": Color(0.2, 0.2, 0.25), "age": "adult"}},
		"rumor_level": 22, "join_level": 28,
		"rumor": "$paths_land_hot_water_temple_whose$",
		"intro": "$paths_healer_warms_her_hands_with$",
		"passive": {"heal_power": 0.3, "chakra_regen": 0.15},
		"passive_desc": "$paths_healing_power_30_chakra_regeneration$",
		"order": ["shousen", "senpuku", "shikon_no_jutsu", "saikan_chushutsu_no_jutsu", "dokugiri", "ranshinsho", "chakura_no_mesu", "in_yu_shometsu", "sozo_saisei", "byakugo_no_in"],
		"quest": {"sozo_saisei": "seal", "byakugo_no_in": "store"},
		"dark": {},
	},
	"kapi": {
		"name": "$paths_eight_gates_path$", "icon": "hand", "color": Color(0.35, 0.85, 0.35),
		"style": "$paths_forcing_open_bodys_eight_chakra$",
		"site": {"country": "fire", "off": Vector2(1500, 900), "kind": "dojo", "clear": 50.0, "place": "$paths_seishun_dojo_mountains_land_fire$"},
		"mentor": {"name": "Kōtetsu Gōriki", "title": "$paths_taijutsu_master$",
			"look": {"gender": "m", "skin": Color(0.93, 0.78, 0.62), "hair": Color(0.08, 0.08, 0.1), "hair_style": "kase", "eye": Color(0.1, 0.1, 0.1),
				"top": Color(0.2, 0.5, 0.25), "top2": Color(0.2, 0.5, 0.25), "pants": Color(0.2, 0.5, 0.25), "vest": Color(0.38, 0.48, 0.28), "band": Color(0.75, 0.15, 0.15), "age": "adult"}},
		"rumor_level": 28, "join_level": 35,
		"rumor": "$paths_mountains_land_fire_there_was$",
		"intro": "$paths_master_stands_one_hand_flames$",
		"passive": {"gates": 0.3, "melee": 0.1},
		"passive_desc": "$paths_gate_mastery_30_stronger_less$",
		"order": ["omote_renge", "ura_renge", "hachimon_tonko_no_jin", "asakujaku", "hirudora", "sekizo", "yagai"],
		"quest": {"hachimon_tonko_no_jin": "gates", "yagai": "gates"},
		"dark": {},
	},
	"kagit": {
		"name": "$paths_paper_path$", "icon": "scroll", "color": Color(0.85, 0.82, 0.95),
		"style": "$paths_art_turning_body_paper_paper$",
		"site": {"country": "rain", "off": Vector2(-700, 600), "kind": "paper", "clear": 50.0, "place": "$paths_paper_flower_tower_land_rain$"},
		"mentor": {"name": "Shirobana Ayame", "title": "$paths_paper_master$",
			"look": {"gender": "f", "skin": Color(0.96, 0.88, 0.84), "hair": Color(0.45, 0.35, 0.65), "hair_style": "topuz", "eye": Color(0.85, 0.75, 0.4),
				"top": Color(0.15, 0.15, 0.2), "top2": Color(0.15, 0.15, 0.2), "pants": Color(0.15, 0.15, 0.2), "band": Color(0.3, 0.3, 0.35), "age": "adult"}},
		"rumor_level": 40, "join_level": 48,
		"rumor": "$paths_land_rain_there_lived_quiet$",
		"intro": "$paths_womans_body_scatters_into_paper$",
		"passive": {"jutsu": 0.1, "speed": 0.03},
		"passive_desc": "$paths_jutsu_power_10_speed_3$",
		"order": ["kami_bunshin", "kami_chocho", "kami_tsubasa", "shikigami_no_mai", "kami_yari", "kami_no_shisha_no_jutsu", "kami_shigure", "kami_chakuramu"],
		"quest": {"kami_no_shisha_no_jutsu": "sea"},
		"dark": {},
	},
	"gama": {
		"name": "$paths_toad_sage_path$", "icon": "seal", "color": Color(1.0, 0.6, 0.25),
		"style": "$paths_toad_oil_fire_battle_hair$",
		"site": {"country": "waterfall", "off": Vector2(500, -800), "kind": "toad", "clear": 50.0, "place": "$paths_mossy_toad_temple_land_waterfalls$"},
		"mentor": {"name": "Hōrō Gamasuke", "title": "$paths_wandering_toad_sage$",
			"look": {"gender": "m", "skin": Color(0.94, 0.8, 0.68), "hair": Color(0.92, 0.92, 0.9), "hair_style": "uzun", "eye": Color(0.3, 0.25, 0.2),
				"top": Color(0.3, 0.45, 0.3), "top2": Color(0.75, 0.2, 0.15), "pants": Color(0.3, 0.45, 0.3), "band": Color(0.85, 0.85, 0.82), "age": "adult", "face_mark": "yanak çizgisi"}},
		"rumor_level": 50, "join_level": 58,
		"rumor": "$paths_mossy_toad_temple_land_waterfalls_2$",
		"intro": "$paths_white_haired_man_looks_up$",
		"passive": {"chakra": 0.12, "hp": 0.06},
		"passive_desc": "$paths_chakra_12_health_6$",
		"order": ["gamayudan", "kebari_senbon", "ranjishigami_no_jutsu", "hari_jizo", "kuchiyose_gamaguchi_shibari", "katon_gamayu_endan", "senpo_kawazu_naki"],
		"quest": {"senpo_kawazu_naki": "sage"},
		"dark": {},
	},
	"kil": {
		"name": "$paths_explosive_clay_path$", "icon": "seal", "color": Color(0.95, 0.85, 0.6),
		"style": "$paths_chakra_kneaded_clay_with_mouths$",
		"site": {"country": "earth", "off": Vector2(-1200, -900), "kind": "clay", "clear": 50.0, "place": "$paths_clay_workshop_canyons_land_earth$"},
		"mentor": {"name": "Bakufū Gen", "title": "$paths_clay_artist$",
			"look": {"gender": "m", "skin": Color(0.95, 0.84, 0.72), "hair": Color(0.95, 0.85, 0.45), "hair_style": "uzun", "eye": Color(0.3, 0.45, 0.75),
				"top": Color(0.18, 0.18, 0.22), "top2": Color(0.75, 0.15, 0.15), "pants": Color(0.18, 0.18, 0.22), "band": Color(0.4, 0.35, 0.3), "age": "adult"}},
		"rumor_level": 42, "join_level": 50,
		"rumor": "$paths_explosions_were_heard_canyons_land$",
		"intro": "$paths_blond_man_kneads_clay_his$",
		"passive": {"jutsu": 0.12, "chakra": 0.05},
		"passive_desc": "$paths_jutsu_power_12_chakra_5$",
		"order": ["nendo_bunshin", "kibaku_nendo", "shi_wan", "bakuha_kibaku_te", "kil_ucan_kus", "ningyo_kibaku_nendo", "shi_tsu", "shi_tsu_hiko", "bakuha_jirai", "bakuha_rensa", "shi_suri", "shi_fo", "shi_o", "nendo_kawarimi", "kibaku_jirai", "shi_tsu_bakuretsu_hiryu"],
		"quest": {"shi_fo": "art", "shi_o": "art"},
		"dark": {"shi_o": 10},
	},
	"kakuzu": {
		"name": "$paths_path_earth_grudge$", "icon": "seal", "color": Color(0.35, 0.3, 0.28),
		"style": "$paths_black_threads_that_stitch_mend$",
		"site": {"country": "waterfall", "off": Vector2(-900, 700), "kind": "thread", "clear": 50.0, "place": "$paths_black_thread_graveyard_land_waterfalls$"},
		"mentor": {"name": "Kurogane Zeni", "title": "$paths_thread_master$",
			"look": {"gender": "m", "skin": Color(0.75, 0.6, 0.48), "hair": Color(0.1, 0.1, 0.12), "hair_style": "uzun", "eye": Color(0.3, 0.7, 0.3),
				"top": Color(0.2, 0.22, 0.2), "top2": Color(0.15, 0.15, 0.15), "pants": Color(0.2, 0.2, 0.2), "band": Color(0.4, 0.4, 0.42), "age": "adult"}},
		"rumor_level": 50, "join_level": 58,
		"rumor": "$paths_they_speak_old_mercenary_with$",
		"intro": "$paths_stitched_man_looks_at_as$",
		"passive": {"hp": 0.15, "def": 0.05},
		"passive_desc": "$paths_health_15_defense_5$",
		"order": ["jiongu_ito_kirbac", "doton_domu", "jiongu", "kakuzu_kalp_calma", "kakuzu_maske_katon", "kakuzu_maske_futon", "kakuzu_maske_raiton", "kakuzu_maske_suiton"],
		"quest": {"kakuzu_kalp_calma": "heart"},
		"dark": {"kakuzu_kalp_calma": 25},
	},
	"hiraishin": {
		"name": "$paths_flying_thunder_god_path$", "icon": "seal", "color": Color(1.0, 0.85, 0.3),
		"style": "$paths_marked_kunai_teleportation_blink_eye$",
		"site": {"country": "whirlpool", "off": Vector2(400, 300), "kind": "thunder", "clear": 50.0, "place": "$paths_lightning_seal_temple_whirlpool_ruins$"},
		"mentor": {"name": "Kōsoku Hayate", "title": "$appearance_yellow_flash$",
			"look": {"gender": "m", "skin": Color(0.95, 0.82, 0.7), "hair": Color(0.98, 0.85, 0.3), "hair_style": "diken", "eye": Color(0.25, 0.5, 0.85),
				"top": Color(0.25, 0.35, 0.25), "top2": Color(0.95, 0.95, 0.92), "pants": Color(0.15, 0.2, 0.35), "band": Color(0.15, 0.22, 0.55), "age": "adult"}},
		"rumor_level": 62, "join_level": 72,
		"rumor": "$paths_ruins_land_whirlpools_ninja_was$",
		"intro": "$paths_yellow_haired_man_smiles_one$",
		"passive": {"speed": 0.1, "seal_speed": 0.15},
		"passive_desc": "$paths_speed_10_seal_speed_15$",
		"order": ["hiraishin_kunai", "hiraishingiri", "hiraishin_ranbu", "hiraishin_ni_no_dan", "hiraishin_no_jutsu", "hiraishin_rasengan", "hiraishin_dorai"],
		"quest": {"hiraishin_no_jutsu": "marks"},
		"dark": {},
	},
	"chidori": {
		"name": "$paths_lightning_blade_path$", "icon": "sword", "color": Color(0.55, 0.75, 1.0),
		"style": "$paths_thousand_birds_chidori_lightning_hand$",
		"site": {"country": "iron", "off": Vector2(-500, 800), "kind": "chidori", "clear": 50.0, "place": "$paths_thousand_birds_cliff_land_iron$"},
		"mentor": {"name": "Raikō Shinobu", "title": "$paths_lightning_blade$",
			"look": {"gender": "m", "skin": Color(0.95, 0.84, 0.74), "hair": Color(0.08, 0.08, 0.12), "hair_style": "diken", "eye": Color(0.15, 0.15, 0.2),
				"top": Color(0.9, 0.9, 0.92), "top2": Color(0.3, 0.25, 0.45), "pants": Color(0.15, 0.15, 0.2), "band": null, "age": "adult"}},
		"rumor_level": 40, "join_level": 48,
		"rumor": "$paths_snowy_cliffs_land_iron_sound$",
		"intro": "$paths_black_haired_man_half_draws$",
		"passive": {"melee": 0.08, "el_raiton": 0.15},
		"passive_desc": "$paths_close_combat_8_raiton_power$",
		"order": ["raiton_chidori", "chidori_nagashi", "chidori_senbon", "chidori_eiso", "chidori_ranbu", "kusanagi_no_tsurugi_chidorigatana", "chidori_jinrai", "kirin"],
		"quest": {"kirin": "storm"},
		"dark": {},
	},
	"jashin": {
		"name": "$paths_jashin_path$", "icon": "seal", "color": Color(0.75, 0.1, 0.12),
		"style": "$paths_blood_rituals_curse_circle_with$",
		"site": {"country": "hotwater", "off": Vector2(-800, 900), "kind": "jashin", "clear": 50.0, "place": "$paths_bloody_ritual_temple_land_hot$"},
		"mentor": {"name": "Chimatsuri Ren", "title": "$paths_ritual_priest$",
			"look": {"gender": "m", "skin": Color(0.95, 0.88, 0.82), "hair": Color(0.85, 0.85, 0.9), "hair_style": "geriye", "eye": Color(0.7, 0.2, 0.55),
				"top": Color(0.12, 0.12, 0.14), "top2": Color(0.7, 0.1, 0.12), "pants": Color(0.12, 0.12, 0.14), "band": Color(0.35, 0.35, 0.38), "age": "adult"}},
		"rumor_level": 45, "join_level": 52,
		"rumor": "$paths_they_speak_immortal_priest_praying$",
		"intro": "$paths_priest_kisses_necklace_at_his$",
		"passive": {"hp": 0.1, "regen_hp": 0.5},
		"passive_desc": "$paths_health_10_health_regeneration_increases$",
		"order": ["jashin_sanjin_kama", "jashin_kazik", "jashin_ketsueki", "jujutsu_shiji_hyoketsu", "jashin_fumetsu", "jashin_kurban"],
		"quest": {"jujutsu_shiji_hyoketsu": "ritual"},
		"dark": {"jujutsu_shiji_hyoketsu": 20, "jashin_kurban": 20},
	},
	"hachibi": {
		"name": "$paths_eight_tails_path$", "icon": "seal", "color": Color(0.85, 0.5, 0.75),
		"style": "$paths_octopus_arms_ink_curtain_dance$",
		"site": {"country": "lightning", "off": Vector2(900, -900), "kind": "octo", "clear": 50.0, "place": "$paths_waterfall_tricks_truths_land_lightning$"},
		"mentor": {"name": "Hachiryū Biito", "title": "$paths_rhythm_master$",
			"look": {"gender": "m", "skin": Color(0.42, 0.3, 0.22), "hair": Color(0.92, 0.92, 0.9), "hair_style": "kisa", "eye": Color(0.15, 0.15, 0.15),
				"top": Color(0.9, 0.9, 0.88), "top2": Color(0.25, 0.25, 0.28), "pants": Color(0.2, 0.2, 0.22), "band": Color(0.15, 0.22, 0.55), "age": "adult"}},
		"rumor_level": 58, "join_level": 66,
		"rumor": "$paths_at_waterfall_land_lightning_there$",
		"intro": "$paths_big_man_keeps_beat_as$",
		"passive": {"melee": 0.1, "hp": 0.08},
		"passive_desc": "$paths_close_combat_10_health_8$",
		"order": ["hachibi_murekkep", "takoashi_bunshin_no_jutsu", "hachibi_lariat", "hachibi_ahtapot_kollari", "hachibi_yedi_kilic", "hachibi_kuyruk_zirhi", "hachibi_ahtapot_topu"],
		"quest": {"hachibi_ahtapot_topu": "falls"},
		"dark": {},
	},
	"sumi": {
		"name": "$paths_root_ink_path$", "icon": "scroll", "color": Color(0.55, 0.55, 0.62),
		"style": "$paths_ink_beasts_drawn_with_brush$",
		"site": {"country": "fire", "off": Vector2(1800, 2600), "kind": "ink", "clear": 48.0, "place": "$paths_ruined_root_outpost_forest_land$"},
		"mentor": {"name": "Sumizome Kōji", "title": "$paths_ink_master$",
			"look": {"gender": "m", "skin": Color(0.95, 0.9, 0.86), "hair": Color(0.06, 0.06, 0.08), "hair_style": "kisa", "eye": Color(0.08, 0.08, 0.1),
				"top": Color(0.12, 0.12, 0.14), "top2": Color(0.4, 0.4, 0.45), "pants": Color(0.12, 0.12, 0.14), "band": Color(0.2, 0.2, 0.22), "age": "adult"}},
		"rumor_level": 30, "join_level": 38,
		"rumor": "$paths_forest_land_fire_pale_man$",
		"intro": "$paths_pale_man_speaks_without_lifting$",
		"passive": {"chakra": 0.1, "jutsu": 0.05},
		"passive_desc": "$paths_chakra_10_jutsu_power_5$",
		"order": ["sumi_bunshin_no_jutsu", "sumigasumi_no_jutsu", "choju_giga", "sumi_nagashi", "hoki_sumi_ryu", "fuinjutsu_okutopasu_horudo", "choshin_giga", "hoki_sumi_tora", "hoki_sumi_tori"],
		"quest": {"choshin_giga": "god"},
		"dark": {},
	},
	"akasuna": {
		"name": "$paths_akasuna_puppet_path$", "icon": "seal", "color": Color(0.75, 0.3, 0.25),
		"style": "$paths_puppets_full_poisoned_weapons_chakra$",
		"site": {"country": "wind", "off": Vector2(2600, 1800), "kind": "puppet", "clear": 48.0, "place": "$paths_crimson_sand_workshop_land_wind$"},
		"mentor": {"name": "Akabane Sōen", "title": "$paths_puppet_master$",
			"look": {"gender": "m", "skin": Color(0.95, 0.85, 0.78), "hair": Color(0.65, 0.18, 0.14), "hair_style": "dağınık", "eye": Color(0.45, 0.35, 0.3),
				"top": Color(0.2, 0.18, 0.2), "top2": Color(0.55, 0.15, 0.15), "pants": Color(0.2, 0.18, 0.2), "band": Color(0.4, 0.4, 0.42), "age": "adult"}},
		"rumor_level": 48, "join_level": 56,
		"rumor": "$paths_crimson_sands_land_wind_there$",
		"intro": "$paths_young_looking_mans_eyes_lifeless$",
		"passive": {"jutsu": 0.08, "poison_resist": 0.3},
		"passive_desc": "$paths_jutsu_power_8_poison_resistance$",
		"order": ["gishu_senbon", "shikomi_shinshin_happa", "kugutsu_hiruko", "sasori_doku_kemuri", "kaen_hosha", "suiryu_hosha", "kugutsu_sandaime", "jikki_uematsu", "senju_sobu", "hitokugutsu", "akahigi_hyakki_no_soen"],
		"quest": {"kugutsu_sandaime": "kazekage", "hitokugutsu": "body"},
		"dark": {"hitokugutsu": 25},
	},
}
## Sıradaki yollar (ROADMAP): kurbağa sennin, kil sanatı, kukla ustası, Hiraishin, köpekbalığı...

## Yollara ait, veri dosyasında olmayan teknikler: Data.jutsu'ya yüklenir
const EXTRA_JUTSU := {
	"kami_chocho": {"name": "$paths_kami_chocho_paper_butterflies$", "cost": 30, "cd": 10, "element": "", "level": 12, "rank": 2, "tier": 3, "shape": "debuff", "learn": "path:kagit", "category": "ninjutsu",
		"seals": ["Tora", "Hitsuji"], "desc": "$paths_hundreds_paper_butterflies_torn_from$"},
	"kami_tsubasa": {"name": "$paths_kami_tsubasa_paper_wings$", "cost": 35, "cd": 25, "element": "", "level": 14, "rank": 2, "tier": 3, "shape": "transform", "learn": "path:kagit", "category": "ninjutsu",
		"seals": ["Tori"], "desc": "$paths_paper_wings_open_from_back$"},
	"kami_yari": {"name": "$paths_kami_yari_no_mori_forest$", "cost": 45, "cd": 14, "element": "", "level": 22, "rank": 3, "tier": 4, "shape": "spikes", "learn": "path:kagit", "category": "ninjutsu",
		"seals": ["I", "Tatsu"], "desc": "$paths_sharp_paper_spears_erupt_from$"},
	"hari_jizo": {"name": "$paths_ninpo_hari_jizo_spike_guardian$", "cost": 30, "cd": 16, "element": "", "level": 16, "rank": 2, "tier": 3, "shape": "buff", "learn": "path:gama", "category": "ninjutsu",
		"seals": ["Mi"], "desc": "$paths_hair_turns_into_spiked_cocoon$"},
	"katon_gamayu_endan": {"name": "$paths_katon_gamayu_kaen_toad_oil$", "cost": 50, "cd": 16, "element": "katon", "level": 26, "rank": 3, "tier": 4, "shape": "breath", "learn": "path:gama", "category": "ninjutsu",
		"seals": ["Mi", "Hitsuji", "Tora"], "desc": "$paths_toad_spews_oil_blow_fire$"},
	"shi_tsu_hiko": {"name": "$paths_shi_tsu_doragon_hiko_c2$", "cost": 60, "cd": 45, "element": "", "level": 24, "rank": 3, "tier": 4, "shape": "transform", "learn": "path:kil", "category": "ninjutsu",
		"seals": ["Tora", "Tatsu"], "desc": "$paths_giant_clay_dragon_kneaded_ride_top$"},
	"kil_ucan_kus": {"name": "$paths_kibaku_nendo_tori_clay_bird$", "cost": 40, "cd": 30, "element": "", "level": 16, "rank": 2, "tier": 3, "shape": "transform", "learn": "path:kil", "category": "ninjutsu",
		"seals": ["Tora"], "desc": "$paths_giant_clay_bird_kneaded_ride$"},
	"jiongu_ito_kirbac": {"name": "$paths_jiongu_ito_muchi_black_thread$", "cost": 26, "cd": 8, "element": "", "level": 14, "rank": 2, "tier": 3, "shape": "melee", "learn": "path:kakuzu", "category": "kinjutsu",
		"seals": [], "desc": "$paths_threaded_hand_dives_into_chest$"},
	"doton_domu": {"name": "Doton: Domu", "cost": 30, "cd": 20, "element": "doton", "level": 15, "rank": 2, "tier": 3, "shape": "buff", "learn": "path:kakuzu", "category": "ninjutsu",
		"seals": ["Ushi", "Tori"], "desc": "$paths_skin_darkens_hardens_like_stone$"},
	"kakuzu_maske_katon": { "dmg_k": 0.58,"name": "$paths_jiongu_katon_zukokku_fire_masked$", "cost": 45, "cd": 16, "element": "katon", "level": 18, "rank": 3, "tier": 4, "shape": "breath", "learn": "path:kakuzu", "category": "ninjutsu",
		"seals": [], "desc": "$paths_fire_masked_beast_emerges_from$"},
	"kakuzu_maske_futon": {"name": "$paths_jiongu_futon_atsugai_wind_masked$", "cost": 45, "cd": 16, "element": "fuuton", "level": 20, "rank": 3, "tier": 4, "shape": "beam", "learn": "path:kakuzu", "category": "ninjutsu",
		"seals": [], "desc": "$paths_wind_masked_beast_blows_compressed$"},
	"kakuzu_maske_raiton": {"name": "$paths_jiongu_raiton_gian_lightning_masked$", "cost": 45, "cd": 16, "element": "raiton", "level": 22, "rank": 3, "tier": 4, "shape": "beam", "learn": "path:kakuzu", "category": "ninjutsu",
		"seals": [], "desc": "$paths_lightning_masked_beast_fires_black$"},
	"kakuzu_maske_suiton": {"name": "$paths_jiongu_suiton_mizu_kiba_water$", "cost": 45, "cd": 16, "element": "suiton", "level": 24, "rank": 3, "tier": 4, "shape": "beam", "learn": "path:kakuzu", "category": "ninjutsu",
		"seals": [], "desc": "$paths_water_masked_beast_shoots_pressurized$"},
	"kakuzu_kalp_calma": {"name": "$paths_jiongu_shinzo_ubai_heart_theft$", "cost": 50, "cd": 40, "element": "", "level": 15, "rank": 2, "tier": 5, "shape": "melee", "learn": "path:kakuzu", "category": "kinjutsu",
		"seals": [], "desc": "$paths_threaded_hand_dives_into_chest$"},
	"hiraishin_kunai": {"name": "$paths_hiraishin_kunai_flying_thunder_god$", "cost": 20, "cd": 6, "element": "", "level": 16, "rank": 2, "tier": 3, "shape": "projectile", "learn": "path:hiraishin", "category": "ninjutsu",
		"seals": [], "desc": "$paths_sealed_three_pronged_kunai_flies_where$"},
	"hiraishin_ranbu": { "dmg_k": 1.3,"name": "$paths_hiraishin_ranbu_flying_thunder_god$", "cost": 40, "cd": 14, "element": "", "level": 20, "rank": 3, "tier": 4, "shape": "melee", "learn": "path:hiraishin", "category": "ninjutsu",
		"seals": [], "desc": "$paths_leap_between_surrounding_enemies_like$"},
	"hiraishin_rasengan": {"dmg_k": 0.55, "name": "$paths_hiraishin_rasengan_flying_thunder_god$", "cost": 50, "cd": 16, "element": "", "level": 26, "rank": 4, "tier": 5, "shape": "melee", "learn": "path:hiraishin", "category": "ninjutsu",
		"seals": [], "desc": "$paths_rasengan_kneaded_hand_teleport_behind$"},
	"chidori_ranbu": {"name": "$paths_chidori_ranbu_chidori_blade_dance$", "cost": 35, "cd": 12, "element": "raiton", "level": 20, "rank": 3, "tier": 4, "shape": "melee", "learn": "path:chidori", "category": "ninjutsu",
		"seals": [], "desc": "$paths_five_quick_cuts_with_chidori$"},
	"chidori_jinrai": { "dmg_k": 1.58,"name": "Chidori: Jinrai", "cost": 45, "cd": 16, "element": "raiton", "level": 24, "rank": 3, "tier": 4, "shape": "melee", "learn": "path:chidori", "category": "ninjutsu",
		"seals": [], "desc": "$paths_dash_forward_like_lightning_along$"},
	"jashin_sanjin_kama": { "need": "weapon:uc_tirpan", "dmg_k": 0.39,"name": "$paths_sanjin_no_ogama_three_bladed$", "cost": 25, "cd": 7, "element": "", "level": 16, "rank": 2, "tier": 3, "shape": "projectile", "learn": "path:jashin", "category": "taijutsu",
		"seals": [], "desc": "$paths_red_three_bladed_scythe_attached$"},
	"jashin_kazik": {"name": "$paths_jashin_kaeri_yari_retracting_stake$", "cost": 22, "cd": 6, "element": "", "level": 17, "rank": 2, "tier": 3, "shape": "projectile", "learn": "path:jashin", "category": "taijutsu",
		"seals": [], "desc": "$paths_black_stake_extending_from_arm$"},
	"jashin_ketsueki": { "need": "weapon:uc_tirpan","name": "$paths_jashin_chi_no_chikai_blood$", "cost": 20, "cd": 12, "element": "", "level": 18, "rank": 2, "tier": 3, "shape": "buff", "learn": "path:jashin", "category": "kinjutsu",
		"seals": [], "desc": "$paths_drink_own_blood_body_takes$"},
	"jashin_fumetsu": {"name": "$paths_jashin_fujimi_immortal_body$", "cost": 40, "cd": 60, "element": "", "level": 22, "rank": 3, "tier": 4, "shape": "buff", "learn": "path:jashin", "category": "kinjutsu",
		"seals": [], "desc": "$paths_jashins_grace_for_8_health$"},
	"jashin_kurban": { "need": "weapon:uc_tirpan","name": "$paths_jashin_ikenie_no_gi_sacrifice$", "cost": 55, "cd": 30, "element": "", "level": 26, "rank": 4, "tier": 5, "shape": "aoe", "learn": "path:jashin", "category": "kinjutsu",
		"seals": [], "desc": "$paths_giant_blood_circle_drawn_ground$"},
	"hachibi_murekkep": {"need": "jin:gyuki", "name": "$paths_hachibi_tako_sumi_ink_curtain$", "cost": 20, "cd": 10, "element": "", "level": 18, "rank": 2, "tier": 3, "shape": "aoe", "learn": "path:hachibi", "category": "ninjutsu",
		"seals": [], "desc": "$paths_black_ink_gushes_from_mouth$"},
	"hachibi_lariat": { "dmg_k": 0.57,"need": "jin:gyuki", "name": "$paths_biju_rariatto_tailed_lariat$", "cost": 35, "cd": 12, "element": "raiton", "level": 20, "rank": 3, "tier": 4, "shape": "melee", "learn": "path:hachibi", "category": "taijutsu",
		"seals": [], "desc": "$paths_double_lariat_with_lightning_arm$"},
	"hachibi_ahtapot_kollari": {"need": "jin:gyuki", "name": "$paths_takoashi_ude_octopus_arms$", "cost": 40, "cd": 14, "element": "", "level": 22, "rank": 3, "tier": 4, "shape": "aoe", "learn": "path:hachibi", "category": "ninjutsu",
		"seals": [], "desc": "$paths_giant_octopus_arms_from_back$"},
	"hachibi_yedi_kilic": { "need": "weapon:nanato", "dmg_k": 0.26,"name": "$paths_nanato_ranbu_seven_sword_dance$", "cost": 45, "cd": 16, "element": "", "level": 24, "rank": 3, "tier": 4, "shape": "melee", "learn": "path:hachibi", "category": "kenjutsu",
		"seals": [], "desc": "$paths_arms_armpits_mouth_whirlwind_dance$"},
	"hachibi_kuyruk_zirhi": {"need": "jin:gyuki", "name": "$paths_biju_koromo_tail_cloak$", "cost": 40, "cd": 40, "element": "", "level": 26, "rank": 4, "tier": 5, "shape": "mode", "learn": "path:hachibi", "category": "ninjutsu",
		"seals": [], "desc": "$paths_purple_chakra_cloak_eight_tails$"},
	"hachibi_ahtapot_topu": {"need": "jin:gyuki", "name": "$paths_hachibi_bijudama_eight_tails_ball$", "cost": 60, "cd": 30, "element": "", "level": 28, "rank": 4, "tier": 5, "shape": "projectile", "learn": "path:hachibi", "category": "ninjutsu",
		"seals": [], "desc": "$paths_black_purple_beast_ball_compressed$"},
}

static var lairs := {}   # yol id -> [x, y] harita noktası (ustanın önü)
static var _node: LegendPaths = null
var _t := 0.0


# ------------------------------------------------------------------ durum
static func pr() -> Dictionary:
	return Game.profile


static func st_of(pid: String) -> Dictionary:
	var p = pr()
	if p.is_empty():
		return {"s": UNKNOWN}
	if not p.has("paths"):
		p["paths"] = {}
	if not p["paths"].has(pid):
		p["paths"][pid] = {"s": UNKNOWN}
	return p["paths"][pid]


static func state(pid: String) -> int:
	return int(st_of(pid).get("s", UNKNOWN))


static func set_state(pid: String, s: int) -> void:
	var d = st_of(pid)
	if int(d.get("s", 0)) < s:
		d["s"] = s


## ------------------------------------------------------------------ ipucu (söylenti sistemi yok)
## Her yolun yalnız kısa bir ipucu var (ülke + yerin alameti). İn ancak keşfedilerek (45 m yakına gelince) bulunur.
const SIGNS := {"snake": "$paths_giant_shed_snake_skins_strewn_over$", "forge": "$paths_sparks_rising_from_hill_at$",
	"clinic": "$paths_hot_spring_whose_steam_smells$", "dojo": "$paths_counting_sounds_echoing_at_dawn$",
	"paper": "$paths_paper_leaves_fluttering_wind_tower$", "toad": "$paths_mossy_toad_statues_rock_that$",
	"clay": "$paths_blast_marks_canyon_walls_dried$", "thread": "$paths_dug_up_graves_black_threads$",
	"thunder": "$paths_ruins_bearing_old_whirlpool_seal$", "chidori": "$paths_split_rocks_struck_by_lightning$",
	"jashin": "$paths_triangular_rings_drawn_blood_ground$", "octo": "$paths_giant_sucker_marks_at_foot$",
	"ink": "$paths_ruined_outpost_animal_pictures_drawn$", "puppet": "$paths_puppet_limbs_half_buried_sand$"}


static func country_name(pid: String) -> String:
	var cid = String(PATHS[pid]["site"]["country"])
	for c in Game.world_info.get("countries", []):
		if c["id"] == cid:
			return String(c.get("name", cid))
	return cid


## Tek kısa ipucu: hangi ülkede, neye benzeyen bir yer (tam yer, ok, işaret yok — oyuncu kendisi bulur)
static func hint(pid: String) -> String:
	return Lang.f("paths_somewhere", {"pid": Lang.head(country_name(pid), " ("), "kind": SIGNS.get(String(PATHS[pid]["site"]["kind"]), "$paths_strange_tracks$")})


static func joined(pid: String) -> bool:
	return state(pid) >= JOINED


## Kan yatkınlığı: Namikaze soyu Uçan Yıldırım Yolu'na, Mitarashi soyu (Anko: Orochimaru'nun öğrencisi) Yılan Yolu'na erken çağrılır, sınavsız kabul edilir, yarı fiyata öğrenir, pasif 1.5 kat
const BLOOD := {"hiraishin": "namikaze", "yilan": "mitarashi"}


static func blood(pid: String) -> bool:
	return BLOOD.has(pid) and String(pr().get("clan", "")) == BLOOD[pid]


static func lv_need(pid: String, key: String) -> int:
	return int(PATHS[pid][key]) - (10 if blood(pid) else 0)   # kan yatkınlığı biraz erken açar


## Stats.skill eklentisi: katıldığın yolların pasif bonusları
static func passive(p: Dictionary, key: String) -> float:
	var v = 0.0
	var ps = p.get("paths", {})
	if not ps is Dictionary:
		return 0.0
	for pid in ps:
		if int(ps[pid].get("s", 0)) >= JOINED and PATHS.has(pid):
			v += float(PATHS[pid]["passive"].get(key, 0.0)) * (1.5 if BLOOD.has(pid) and String(p.get("clan", "")) == BLOOD[pid] else 1.0)
	return v


static func price(jid: String) -> int:
	var base = 100 + int(Data.jutsu.get(jid, {}).get("level", 1)) * 55
	var lp = String(Data.jutsu.get(jid, {}).get("learn", ""))
	if lp.begins_with("path:") and blood(lp.substr(5)):
		return base / 2
	return base


## Sıradaki adımın kısa metni (sekme ve diyalog)
static func next_step(pid: String) -> String:
	var P: Dictionary = PATHS[pid]
	match state(pid):
		UNKNOWN, RUMOR:
			return LazyFx.g("Lang").t("$paths_hint$") + LazyFx.g("Lang").t(hint(pid)) + " " + LazyFx.g("Lang").t("$paths_must_find_place_yourself$")
		FOUND:
			if int(pr().get("level", 1)) < lv_need(pid, "join_level"):
				return Lang.tf("paths_master_will_accept_when_reach", {"join_level": lv_need(pid, "join_level")})
			return Lang.tf("paths_talk_accept_their_trial", {"mentor": LazyFx.g("Lang").t(String(P["mentor"]["name"]))})
		TRIAL:
			return LazyFx.g("Lang").t("$paths_complete_masters_trial$")
	for jid in P["order"]:
		if not jid in pr().get("learned", []):
			var js: Dictionary = Data.jutsu.get(jid, {})
			var nm = Lang.head(String(Data.jutsu.get(jid, {}).get("name", jid)), " (")
			if not Mastery.sart_var(pr(), js):
				return Lang.tf("paths_next_technique", {"x": nm, "x2": Mastery.sart_yazi(js)})
			if pid in GUVENLI and guven(pid) < guven_gerek(pid, jid):
				return Lang.tf("paths_next_technique_do_jobs_mentor_trust", {"x": nm, "n": guven(pid), "n2": guven_gerek(pid, jid)})
			return Lang.tf("paths_return_master_ready_learn", {"who": nm})
	return LazyFx.g("Lang").t("$paths_have_learned_all_techniques_this$")


# ------------------------------------------------------------------ düğüm (keşif denetimi + görev kancası /root/LegendPaths)
static func node() -> LegendPaths:
	if _node == null or not is_instance_valid(_node):
		_node = LegendPaths.new()
		_node.name = "LegendPaths"
		var root = (Engine.get_main_loop() as SceneTree).root
		var old = root.get_node_or_null("LegendPaths")
		if old:
			old.queue_free()
			old.name = "LegendPaths_old"
		root.add_child.call_deferred(_node)
	return _node


func _process(dt: float) -> void:
	_drill_tick(dt)
	_usta_tick()
	_t -= dt
	if _t > 0.0 or Game.profile.is_empty() or Game.player == null or Game.paused:
		return
	_t = 2.0
	LazyFx.g("IniLab").tara()
	LazyFx.g("KokLab").tik()
	var lv = int(pr().get("level", 1))
	var told := false
	for pid in PATHS:
		var P: Dictionary = PATHS[pid]
		var s = state(pid)
		# güç yetince söylenti (v0.243'te yanlışlıkla silinmişti); aynı anda birden çok açılırsa 2 sn arayla tek tek duyurulur
		if pid == "yilan" and s == UNKNOWN:   # söylenti değil: köyde yakın çatıdan izleyen biri getirir haberi
			_gozcu_tick(lv)
			continue
		if s == UNKNOWN and not told and lv >= lv_need(pid, "rumor_level") and not Missions.quiet():
			set_state(pid, RUMOR)
			s = RUMOR
			told = true
			Hud.banner(LazyFx.g("Lang").t("$beasts_rumour$") + ": " + LazyFx.g("Lang").t(String(P["name"])).to_upper(), P["site"]["place"], P["color"])
			Hud.msg(LazyFx.g("Lang").t(String(P["rumor"])) + "  " + LazyFx.g("Lang").t("$paths_tab_paths$"), P["color"].lightened(0.3), 8.0)
		if s < FOUND and lairs.has(pid):
			var lp = Game.from_map(Vector2(lairs[pid][0], lairs[pid][1]))
			if Vector2(lp.x - Game.player.global_position.x, lp.z - Game.player.global_position.z).length() < 45.0:
				set_state(pid, FOUND)
				Hud.banner("$paths_hidden_place_found$", P["site"]["place"], P["color"])
				Hud.msg(Lang.f("paths_lives_here_talk_them_f", {"title": P["mentor"]["title"]}), P["color"].lightened(0.3), 5.0)
				if Game.profile.get("waypoint") is Array and Lang.src(String(Game.profile["waypoint"][3])) in [Lang.src(P["site"]["place"]), Lang.src(Lang.f("paths_search_area_of", {"name": P["name"]}))]:
					Game.profile.erase("waypoint")


## Görev kancası: Missions "LegendPaths.quest_done"
func quest_done(m: Dictionary, ok: bool) -> void:
	var pid: String = m.get("path", "")
	if pid == "" or not PATHS.has(pid):
		return
	var d = st_of(pid)
	d["q"] = ""
	if bool(d.get("son", false)):
		d["son"] = false
		if not ok:
			_son_ms = Time.get_ticks_msec()
			Hud.msg(LazyFx.g("Lang").t("$paths_sesshin_wiped_needle_clean_skin_can$"), Color(0.9, 0.7, 0.6), 5.0)
			return
		d["sahip"] = true
		d["guven"] = 100
		Hud.banner(LazyFx.g("Lang").t("$paths_needle_yours$"), LazyFx.g("Lang").t("$paths_new_owner_nukegara_no_ana$"), PATHS[pid]["color"])
		Sfx.play("levelup", null, 0.8)
		Game.save_soon()
		return
	if not ok:
		if int(d.get("s", 0)) == TRIAL:
			d["s"] = FOUND
		if m.has("guven"):
			guven_ekle(pid, -3)
		Hud.msg("$paths_master_silently_watched_failure_try$", Color(0.9, 0.7, 0.6))
		return
	var P: Dictionary = PATHS[pid]
	if m.get("trial", false):
		d["s"] = JOINED
		Hud.banner("$paths_joined_path$", "%s — %s" % [P["name"], P["passive_desc"]], P["color"])
		Sfx.play("levelup", null, 0.9)
		var first: String = P["order"][0]
		if not first in pr().get("learned", []):
			Progress.learn(first)
		if Game.player:
			Game.player.apply_profile_stats()
	if m.has("guven"):
		d["is_n"] = int(d.get("is_n", 0)) + 1
		guven_ekle(pid, int(m["guven"]))
	var jid: String = m.get("teach", "")
	if jid != "":
		_teach(pid, jid, true)
	Game.save_soon()


## Bu ustanın sınavı gerçekten elde mi (süren ya da araya giren iş yüzünden bekleyen görev)
static func _sinav_elde(pid: String) -> bool:
	for m in [Missions.active()] + (Game.profile.get("bekleyen_gorev", []) as Array):
		if String((m as Dictionary).get("path", "")) == pid:
			return true
	return false


# ------------------------------------------------------------------ usta diyaloğu
static func interact(it: Dictionary) -> void:
	var pid: String = it.get("path", "")
	if not PATHS.has(pid):
		return
	if it.get("gozcu", false):
		node().gozcu_konus()
		return
	if it.get("lab", false):
		LazyFx.g("IniLab").ac()
		return
	var P: Dictionary = PATHS[pid]
	var M: Dictionary = P["mentor"]
	set_state(pid, FOUND)
	var title = "%s — %s" % [M["name"], M["title"]]
	if pid == "yilan" and sahip():
		title = LazyFx.g("Lang").t("$paths_tailors_notes$")
	var lv = int(pr().get("level", 1))
	var s = state(pid)
	if s < JOINED and (s == TRIAL or String(st_of(pid).get("q", "")) != "") and not _sinav_elde(pid):
		st_of(pid)["s"] = FOUND   # sınav görevi bırakılmış / silinmiş: usta yeniden verir (eski kayıtlar da buradan kurtulur)
		st_of(pid)["q"] = ""
		s = FOUND
	if s < JOINED:
		if s == TRIAL or String(st_of(pid).get("q", "")) != "":
			Hud.dialog(title, "$paths_trial_isnt_over_keep_word$", [])
			return
		if lv < lv_need(pid, "join_level"):
			Hud.dialog(title, P["intro"] + Lang.f("paths_but_youre_still_far_too", {"join_level": lv_need(pid, "join_level")}), [])
			return
		if blood(pid):
			Hud.dialog(title, P["intro"] + "$paths_master_hesitates_for_moment_this$", [{"label": "$paths_join_path$", "cb": func():
				st_of(pid)["s"] = JOINED
				Hud.banner("$paths_joined_path_2$" + P["name"].to_upper(), "$paths_bloodline_affinity_half_price_passive$", P["color"])
				Game.save_soon()}])
			return
		var opts = []
		if Missions.active().is_empty():
			opts.append({"label": "$paths_accept_trial$", "cb": func():
				st_of(pid)["s"] = TRIAL
				st_of(pid)["q"] = "trial"
				Missions.accept(_quest(pid, "trial", ""))})
		Hud.dialog(title, P["intro"] + ("" if Missions.active().is_empty() else "$paths_finish_current_mission_first_2$"), opts)
		return
	# yolda: teknik öğretme
	var opts = []
	var learned: Array = pr().get("learned", [])
	var shown = 0
	var gv: bool = pid in GUVENLI
	if gv and guven(pid) < 100:
		opts.append({"label": Lang.tf("paths_take_job_mentor_trust_100", {"n": guven(pid)}), "cb": func():
			if not Missions.active().is_empty():
				Hud.msg("$paths_finish_current_mission_first$", Color(1, 0.7, 0.4))
				return
			_is_ver(pid)})
	if pid == "yilan" and guven(pid) >= 100 and not sahip():
		opts.append({"label": LazyFx.g("Lang").t("$paths_sit_last_stitch$"), "cb": func():
			if not Missions.active().is_empty():
				Hud.msg("$paths_finish_current_mission_first$", Color(1, 0.7, 0.4))
				return
			Hud.dialog(title, LazyFx.g("Lang").t("$paths_look_skin_behind_have_sewing_years$"), [
				{"label": LazyFx.g("Lang").t("$paths_will_not_have_skin_fight_death$"), "cb": func(): _son_dikis()}])})
	for jid in P["order"]:
		if jid in learned:
			continue
		var j: Dictionary = Data.jutsu.get(jid, {})
		var need: String = Mastery.sart_yazi(j)
		var nm = Lang.head(String(j.get("name", jid)), " (")
		var dark = int(P["dark"].get(jid, 0))
		var qk = String(P["quest"].get(jid, ""))
		var pc = 0 if gv else price(jid)
		var ucret = "" if gv else " (%d Ryō)" % pc
		var tag = (Lang.f("paths_dark_village_reputation", {"dark": dark})) if dark > 0 else ""
		var creq = canon_req(jid)
		if creq != "":   # kanon şartı (ör. yalnız Sekiz Kuyruk jinchūrikisi): usta öğretmez
			var cr = creq
			opts.append({"label": "%s — %s" % [nm, cr], "tip": j.get("desc", ""), "cb": func():
				Hud.msg(Lang.f("paths_this_technique_performed_with_beasts", {"text": cr}), Color(1, 0.7, 0.5))})
		elif not Mastery.sart_var(pr(), j):
			opts.append({"label": Lang.tf("paths_required", {"x": nm, "need": need}), "tip": j.get("desc", ""), "cb": func():
				Hud.msg(Lang.tf("paths_technique_requires", {"need": need}), Color(1, 0.7, 0.4))})
		elif gv and guven(pid) < guven_gerek(pid, jid):
			var gg = guven_gerek(pid, jid)
			opts.append({"label": Lang.tf("paths_needs_trust", {"x": nm, "n": gg}), "tip": j.get("desc", ""), "cb": func():
				Hud.msg(Lang.tf("paths_mentor_must_trust_more_before_showing", {"n": guven(pid), "n2": gg}), Color(1, 0.7, 0.4))})
		elif qk != "":
			var k = jid
			opts.append({"label": Lang.f("paths_special_trial", {"x": nm, "ucret": ucret, "tag": tag}), "tip": j.get("desc", ""), "cb": func():
				if not Missions.active().is_empty():
					Hud.msg("$paths_finish_current_mission_first$", Color(1, 0.7, 0.4))
					return
				if int(pr()["ryo"]) < pc:
					Hud.msg("$combat_not_enough_ryo$", Color(1, 0.5, 0.4))
					return
				Progress.add_ryo(-pc)
				st_of(pid)["q"] = k
				Missions.accept(_quest(pid, qk, k))})
		elif DRILLS.has(jid) and drill_spots.has(pid):
			var k3 = jid
			opts.append({"label": Lang.f("paths_training_3", {"x": nm, "ucret": ucret, "tag": tag}), "tip": j.get("desc", ""), "cb": func():
				if int(pr()["ryo"]) < pc:
					Hud.msg("$combat_not_enough_ryo$", Color(1, 0.5, 0.4))
					return
				Progress.add_ryo(-pc)
				node().start_drill(pid, k3)})
		else:
			var k2 = jid
			opts.append({"label": Lang.f("paths_learn", {"x": nm, "ucret": ucret, "tag": tag}), "tip": j.get("desc", ""), "cb": func():
				if int(pr()["ryo"]) < pc:
					Hud.msg("$combat_not_enough_ryo$", Color(1, 0.5, 0.4))
					return
				Progress.add_ryo(-pc)
				_teach(pid, k2, false)})
		shown += 1
		if shown >= 4:
			break
	var txt = "\"%s\"\n\n%s" % [["$paths_what_did_come_learn_today$", "$paths_no_new_techniques_without_practice$", "$paths_show_me_how_far_youve$"][lv % 3], next_step(pid)]
	if pid == "yilan" and sahip():
		txt = LazyFx.g("Lang").t("$paths_sesshins_patterns_notes_lie_table_can$") + "\n\n" + next_step(pid)
	elif opts.is_empty():
		txt = "$paths_have_learned_everything_i_can$"
	if pid == "yilan" and sahip():
		opts.append({"label": LazyFx.g("Lang").t("$paths_furnish_den$"), "cb": func(): LazyFx.g("EvEsya").ac()})
	Hud.dialog(title, txt, opts)


## Antrenman başlar: vuruşta kütüklere görünmez kukla konur (kütük zaten modelli), turda avlu merkezi etrafında açı izlenir
func start_drill(pid: String, jid: String) -> void:
	end_drill(false)
	var D: Dictionary = DRILLS[jid]
	var sp: Dictionary = drill_spots[pid]
	var M: Dictionary = PATHS[pid]["mentor"]
	drill = {"pid": pid, "jid": jid, "type": D["type"], "n": int(D["n"]), "c": 0, "t": 0.0, "time": float(D.get("time", 0.0)), "dummies": [],
		"weights": bool(D.get("weights", false)), "last_ang": 0.0, "acc": 0.0}
	var posts: Array = sp.get(String(D.get("posts", "posts")), sp.get("posts", []))
	var center = Vector3.ZERO
	for q in posts:
		center += q
	center /= maxf(1.0, posts.size())
	drill["center"] = center + Vector3(0, 0, 4.0)
	if D["type"] in ["collect", "survive", "throws"]:
		center = sp.get("center", Game.player.global_position)
		drill["center"] = center
	drill["rain"] = bool(D.get("rain", false))
	drill["min_d"] = float(D.get("min_d", 0.0))
	if D["type"] == "collect" and String(D.get("look", "")) == "weapon":
		# talimden kalan silahlar avluya eğik saplanmış: yaklaşınca toplanır (parşömene mühürlenir)
		var pj = LazyFx.g("PathJutsu").get_pinst()
		for k in int(D["n"]):
			var a = TAU * k / float(D["n"]) + randf_range(-0.3, 0.3)
			var q: Vector3 = center + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 11.0)
			q.y = Game.ground_height(q.x, q.z)
			var w = pj.mi_of(pj.weapon_mesh(LazyFx.g("PathJutsu").WEAPON_KINDS[k % LazyFx.g("PathJutsu").WEAPON_KINDS.size()]))
			get_tree().current_scene.add_child(w)
			w.global_position = q + Vector3.UP * 0.6
			w.rotation_degrees = Vector3(-90 + randf_range(-25, 25), randf() * 360.0, randf_range(-20, 20))   # ucu toprakta
			w.scale = Vector3.ONE * 2.0
			drill["dummies"].append(w)
	elif D["type"] == "tend":
		# her hedefin çevresinde yeşil halka: içinde durdukça dolar (çıkarsan sıfırlanır), dolunca şifa parıltısı + halka altın olur
		drill["tend"] = []
		for q in sp.get(String(D.get("spots", "")), []):
			var ring = MeshInstance3D.new()
			var tm3 = TorusMesh.new()
			tm3.inner_radius = 0.72
			tm3.outer_radius = 0.86   # yan yana sedirlerde halkalar iç içe geçmesin
			ring.mesh = tm3
			var rm3 = StandardMaterial3D.new()
			rm3.albedo_color = Color(0.45, 1.0, 0.6)
			rm3.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ring.material_override = rm3
			get_tree().current_scene.add_child(ring)
			ring.global_position = (q as Vector3) + Vector3.UP * 0.08
			drill["dummies"].append(ring)
			drill["tend"].append({"pos": q, "t": 0.0, "done": false, "ring": ring, "mat": rm3})
		drill["dwell"] = float(D.get("dwell", 3.0))
		drill["n"] = mini(int(D["n"]), (drill["tend"] as Array).size())
		if drill.has("center") and not (drill["tend"] as Array).is_empty():
			drill["center"] = drill["tend"][0]["pos"]
	elif D["type"] == "collect" and String(D.get("look", "")) == "butterfly":
		# rüzgârla dağılmış kâğıt kelebekler: avluda daireler çizip süzülür, kanat çırpar; yaklaşınca yakalanır
		for k in int(D["n"]):
			var a = TAU * k / float(D["n"])
			var q: Vector3 = center + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 12.0)
			q.y = Game.ground_height(q.x, q.z) + randf_range(0.9, 1.8)
			var bf = Node3D.new()
			for sd in [-1.0, 1.0]:
				var wing = MeshInstance3D.new()
				var qm = QuadMesh.new()
				qm.size = Vector2(0.32, 0.26)
				wing.mesh = qm
				var wm = StandardMaterial3D.new()
				wm.albedo_color = [Color(0.97, 0.96, 0.92), Color(0.75, 0.65, 0.95), Color(0.95, 0.75, 0.8)][k % 3]
				wm.cull_mode = BaseMaterial3D.CULL_DISABLED
				wm.emission_enabled = true
				wm.emission = wm.albedo_color * 0.4
				wing.material_override = wm
				wing.rotation_degrees = Vector3(-90, 0, 0)
				var hinge = Node3D.new()
				hinge.add_child(wing)
				wing.position = Vector3(sd * 0.16, 0, 0)
				bf.add_child(hinge)
				var ft = Game.safe_loops(hinge.create_tween())
				ft.tween_property(hinge, "rotation_degrees:z", sd * 55.0, 0.12)
				ft.tween_property(hinge, "rotation_degrees:z", -sd * 15.0, 0.12)
			get_tree().current_scene.add_child(bf)
			bf.global_position = q
			var ph = randf() * TAU
			var rr = randf_range(1.5, 3.0)
			var mt = Game.safe_loops(bf.create_tween())
			mt.tween_method(Combat.if_alive([bf], func(v: float):
				if is_instance_valid(bf):
					bf.global_position = q + Vector3(cos(v + ph) * rr, sin(v * 2.0) * 0.4, sin(v + ph) * rr)
					bf.rotation.y = -(v + ph)), 0.0, TAU, randf_range(5.0, 8.0))
			drill["dummies"].append(bf)
	elif D["type"] == "collect":
		# in çevresine dağılmış zehir keseleri (mor parlayan küçük keseler): yaklaşınca toplanır
		for k in int(D["n"]):
			var a = TAU * k / float(D["n"]) + randf_range(-0.3, 0.3)
			var q: Vector3 = Missions.open_ground(center + Vector3(cos(a), 0, sin(a)) * randf_range(9.0, 20.0), 8.0) + Vector3.UP * 0.3   # kaya/ağaç/yapı içine düşmesin
			var bag = MeshInstance3D.new()
			var sm = SphereMesh.new()
			sm.radius = 0.28
			sm.height = 0.46
			bag.mesh = sm
			var bm = StandardMaterial3D.new()
			var bc: Color = D.get("color", Color(0.6, 0.25, 0.85))   # antrenmana göre renk (zehir kesesi mor, yağ kabağı kehribar)
			bm.albedo_color = bc
			bm.emission_enabled = true
			bm.emission = bc.darkened(0.08)
			bm.emission_energy_multiplier = 1.4
			bag.material_override = bm
			get_tree().current_scene.add_child(bag)
			bag.global_position = q
			var bt = Game.safe_loops(bag.create_tween())
			bt.tween_property(bag, "position:y", q.y + 0.25, 0.8).set_trans(Tween.TRANS_SINE)
			bt.tween_property(bag, "position:y", q.y, 0.8).set_trans(Tween.TRANS_SINE)
			drill["dummies"].append(bag)
	elif D["type"] == "survive" and drill["rain"]:
		# silah yağmuru çemberi: yerde turuncu halka; kunailer _rain_tick ile gökten düşer
		var ring2 = MeshInstance3D.new()
		var tm2 = TorusMesh.new()
		tm2.inner_radius = 6.6
		tm2.outer_radius = 7.0
		ring2.mesh = tm2
		var rmat2 = StandardMaterial3D.new()
		rmat2.albedo_color = Color(0.95, 0.6, 0.3)
		rmat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring2.material_override = rmat2
		get_tree().current_scene.add_child(ring2)
		ring2.global_position = center + Vector3.UP * 0.1
		drill["dummies"].append(ring2)
		drill["rain_t"] = 1.0
	elif D["type"] == "survive":
		# zehirli mor sis alanı (yerde halka + yükselen zehir zerreleri); içinde durdukça can erir
		var ring = MeshInstance3D.new()
		var tm = TorusMesh.new()
		tm.inner_radius = 6.6
		tm.outer_radius = 7.0
		ring.mesh = tm
		var rmat = StandardMaterial3D.new()
		rmat.albedo_color = Color(0.7, 0.3, 1.0)
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rmat
		get_tree().current_scene.add_child(ring)
		ring.global_position = center + Vector3.UP * 0.1
		drill["dummies"].append(ring)
		var mist = FX.burst(center + Vector3.UP * 0.6, {"amount": 50, "life": 2.0, "tex": FX.tex_spark, "size": 0.5, "radius": 6.0, "vmin": 0.2, "vmax": 0.8,
			"dir": Vector3.UP, "spread": 20.0, "gravity": Vector3(0, 0.4, 0), "colors": [Color(0.75, 0.4, 1.0, 0.0), Color(0.7, 0.35, 1.0, 0.6), Color(0.5, 0.2, 0.8, 0.0)]})
		if mist:
			mist.one_shot = false
			drill["dummies"].append(mist)
	if D["type"] in ["hits", "throws"]:
		for q in posts:
			var d = LazyFx.g("TrainingDummy").new()
			d.set_meta("drill", true)
			if D["type"] == "throws":
				d.set_meta("drill_throw", true)   # hedef tahtası: yalnız atış sayılır
			d.max_hp = 1e9
			d.hp = 1e9
			get_tree().current_scene.add_child(d)
			d.global_position = (q as Vector3) + (Vector3(0, 1.3, 0) if D["type"] == "throws" else Vector3(0, 0, 1.0))
			d.vis.visible = false
			if D["type"] == "throws" and D.get("board", true):
				_target_board(d, Vector3(drill["center"]))   # 2026-12-14 kullanıcı: "nereye attığın belli değil": hedef görünmezdi
			drill["dummies"].append(d)
	else:
		var v = Game.player.global_position - Vector3(drill["center"])
		drill["last_ang"] = atan2(v.z, v.x)
		if drill["weights"]:
			Buffs.add("drill_weights", 9999.0, {"speed": 0.7, "_name": "$paths_leg_weights$", "_desc": "$paths_training_speed_30$"})
	# ustanın sözü birleştirilmeden önce çevrilir (tırnak içine alınınca çeviri eşleşmiyordu: İngilizce oyunda Türkçe kalıyordu);
	# altında ne yapılacağı adım adım yazar
	Hud.dialog("%s — %s" % [M["name"], M["title"]], "\"%s\"\n\n%s" % [LazyFx.g("Lang").t(String(D["say"])), _drill_how()], [])
	Hud.banner("$paths_training_2$", "%s: %s" % [LazyFx.g("Lang").t(String(Data.jutsu.get(jid, {}).get("name", jid))), _drill_count()], PATHS[pid]["color"])
	Hud.objective_progress(_drill_text())
	_drill_mark()


## Atış antrenmanı hedefi: direğe çakılı yuvarlak tahta, avluya bakar; halkalar boyalı ahşap
func _target_board(d: Node3D, center: Vector3) -> void:
	var b = MB.new()
	b.add("cyl", Vector3.ZERO, Vector3(1.0, 0.08, 1.0), Color(0.55, 0.4, 0.25), Vector3(90, 0, 0), 20)
	b.add("cyl", Vector3(0, 0, 0.045), Vector3(0.78, 0.012, 0.78), Color(0.92, 0.88, 0.78), Vector3(90, 0, 0), 20)
	b.add("cyl", Vector3(0, 0, 0.052), Vector3(0.56, 0.012, 0.56), Color(0.75, 0.15, 0.12), Vector3(90, 0, 0), 20)
	b.add("cyl", Vector3(0, 0, 0.059), Vector3(0.34, 0.012, 0.34), Color(0.92, 0.88, 0.78), Vector3(90, 0, 0), 20)
	b.add("cyl", Vector3(0, 0, 0.066), Vector3(0.14, 0.012, 0.14), Color(0.75, 0.15, 0.12), Vector3(90, 0, 0), 14)
	var mi = MeshInstance3D.new()
	mi.mesh = b.build(Props.toon())
	d.add_child(mi)
	var to := center - d.global_position
	to.y = 0.0
	if to.length() > 0.1:
		mi.global_basis = Basis.looking_at(-to.normalized(), Vector3.UP)


func _drill_count() -> String:
	var T = LazyFx.g("Lang")
	var D: Dictionary = DRILLS.get(String(drill["jid"]), {})
	var unit = {"hits": "$paths_hit$", "throws": "isabet", "tend": String(D.get("item", "")), "laps": "tur", "collect": String(D.get("item", "$paths_piece$")), "survive": "sn"}.get(String(drill["type"]), "")
	var tl = (Lang.tf("paths_s", {"time": int(maxf(0.0, float(drill["time"]) - float(drill["t"])))})) if float(drill["time"]) > 0.0 else ""
	return "%d / %d %s%s" % [int(drill["c"]), int(drill["n"]), T.t(String(unit)), tl]


## Antrenmanın adım adım tarifi (2026-12-10 kullanıcı: "ne yapması, nereye gitmesi gerektiği adım adım yazmıyor, tahmin ediyorsun"):
## her türün kuralı kodun gerçekten saydığı şeyden yazılır (mesafe, halka, süre, sıfırlanma)
func _drill_how() -> String:
	var T = LazyFx.g("Lang")
	var D: Dictionary = DRILLS.get(String(drill["jid"]), {})
	var out := ""
	if Interiors.inst and Interiors.inst.inside != "":
		out = T.t("$paths_1_go_outside_first_training$") + "\n"
	match String(drill["type"]):
		"hits":
			out += T.t("$paths_go_training_posts_marked_by$")
		"throws":
			if String(drill["jid"]) == "chidori_eiso":
				out += Lang.tf("paths_use_technique_from_distance_holed", {"who": T.t(String(Data.jutsu.get("chidori_eiso", {}).get("name", "")))})
			elif String(drill["jid"]) in ["chidori_senbon", "shi_wan", "gishu_senbon", "jashin_kazik"]:
				# tekniğin kendisiyle yapılan atış antrenmanı: yazı tekniği söyler (kunai demez)
				out += Lang.tf("paths_use_technique_round_target_boards", {"who": T.t(String(Data.jutsu.get(String(drill["jid"]), {}).get("name", "")))})
			else:
				out += T.t("$paths_throw_kunai_shuriken_at_target$")
			if float(drill.get("min_d", 0.0)) > 0.0:
				out += " " + (Lang.tf("paths_stay_at_least_metres_away", {"min_d": int(ceil(float(drill["min_d"])))}))
		"laps":
			out += T.t("$paths_run_laps_around_yard_marked$")
			if drill.get("weights", false):
				out += " " + T.t("$paths_leg_weights_run_slower$")
		"tend":
			out += Lang.tf("paths_step_into_green_ring_marked", {"dwell": int(ceil(float(drill.get("dwell", 3.0))))})
		"collect":
			out += T.t("$paths_walk_glowing_objects_scattered_around$")
		"survive":
			if drill.get("rain", false):
				out += T.t("$paths_step_into_orange_ring_marked$")
			else:
				out += T.t("$paths_step_into_purple_ring_marked$")
	if float(drill["time"]) > 0.0:
		out += " " + T.t("$paths_finish_before_time_runs_out$")
	else:
		out += " " + T.t("$paths_no_time_limit_if_go$")
	return out


func _drill_text() -> String:
	return _drill_how() + "\n" + _drill_count()


## Ok antrenmanın gerçek hedefini gösterir: en yakın kütük / tahta / toplanacak nesne / dolmamış halka; koşu ve dayanmada avlu
func _drill_mark() -> void:
	if drill.is_empty() or Game.player == null:
		return
	var pp: Vector3 = Game.player.global_position
	var best: Vector3 = drill["center"]
	var bd := 1e9
	match String(drill["type"]):
		"hits", "throws", "collect":
			for d in drill["dummies"]:
				if is_instance_valid(d) and d is Node3D and (d as Node3D).visible and (d.has_meta("drill") or drill["type"] == "collect"):
					var dd: float = (d as Node3D).global_position.distance_to(pp)
					if dd < bd:
						bd = dd
						best = (d as Node3D).global_position
		"tend":
			for td in drill["tend"]:
				if not td["done"] and (td["pos"] as Vector3).distance_to(pp) < bd:
					bd = (td["pos"] as Vector3).distance_to(pp)
					best = td["pos"]
	if not drill.has("prev_track"):
		drill["prev_track"] = Game.profile.get("track", "")
		drill["prev_wp"] = Game.profile.get("waypoint", null)
	var wp = Game.profile.get("waypoint", null)
	if wp is Array and wp.size() >= 3 and Vector3(wp[0], wp[1], wp[2]).distance_to(best) < 0.4 and String(Game.profile.get("track", "")) == "waypoint":
		return
	Game.profile["waypoint"] = [best.x, best.y, best.z, Lang.tf("paths_training", {"who": LazyFx.g("Lang").t(String(Data.jutsu.get(String(drill["jid"]), {}).get("name", "")))}), "keep"]
	Game.profile["track"] = "waypoint"


## Kukla vuruşu (Progress.on_dummy_hit çağırır)
func on_drill_hit(d: Node) -> void:
	if drill.is_empty() or not d.has_meta("drill") or not drill["type"] in ["hits", "throws"]:
		return
	if float(drill.get("min_d", 0.0)) > 0.0 and Game.player:
		var dd = Game.player.global_position - (d as Node3D).global_position
		if Vector2(dd.x, dd.z).length() < float(drill["min_d"]):
			Combat.popup_text((d as Node3D).global_position + Vector3.UP * 2.4, "$paths_too_close_back_off$", Color(1, 0.7, 0.4))
			return
	drill["c"] = int(drill["c"]) + 1
	Hud.objective_progress(_drill_text())
	if int(drill["c"]) >= int(drill["n"]):
		end_drill(true)


func _drill_tick(dt: float) -> void:
	if drill.is_empty() or Game.player == null:
		return
	if Interiors.inst and Interiors.inst.inside != "":
		return   # usta içeride (laboratuvar) anlattı: antrenman dışarıda, çıkana kadar sayaç bekler
	drill["t"] = float(drill["t"]) + dt
	if int(drill["t"] * 2.0) != int((float(drill["t"]) - dt) * 2.0):
		_drill_mark()
	var c: Vector3 = drill["center"]
	var pp = Game.player.global_position
	if Vector2(pp.x - c.x, pp.z - c.z).length() > 45.0:
		Hud.msg("$paths_left_training_master_shook_his$", Color(1, 0.6, 0.45))
		end_drill(false)
		return
	if float(drill["time"]) > 0.0 and float(drill["t"]) > float(drill["time"]):
		Hud.msg("$paths_times_up_again_youth_never$", Color(1, 0.6, 0.45))
		end_drill(false)
		return
	if drill["type"] == "laps":
		var v = pp - c
		var a = atan2(v.z, v.x)
		var da = wrapf(a - float(drill["last_ang"]), -PI, PI)
		drill["last_ang"] = a
		if Vector2(v.x, v.z).length() > 7.0:   # koşu izinde (avlunun kenarı)
			drill["acc"] = float(drill["acc"]) + da
		var laps = int(absf(float(drill["acc"])) / TAU)
		if laps != int(drill["c"]):
			drill["c"] = laps
			Hud.objective_progress(_drill_text())
			if laps >= int(drill["n"]):
				end_drill(true)
	elif drill["type"] == "tend":
		for td in drill["tend"]:
			if td["done"]:
				continue
			var q: Vector3 = td["pos"]
			if Vector2(pp.x - q.x, pp.z - q.z).length() < 1.1:
				td["t"] = float(td["t"]) + dt
				(td["mat"] as StandardMaterial3D).albedo_color = Color(0.45, 1.0, 0.6).lerp(Color(1.0, 0.95, 0.5), clampf(float(td["t"]) / float(drill["dwell"]), 0.0, 1.0))
				if int(float(td["t"]) * 4.0) != int((float(td["t"]) - dt) * 4.0):
					FX.burst(q + Vector3.UP * 0.9, {"amount": 6, "life": 0.7, "size": 0.18, "radius": 0.3, "vmin": 0.4, "vmax": 1.0, "dir": Vector3.UP, "spread": 30.0,
						"colors": [Color(0.5, 1.0, 0.6, 1.0), Color(0.4, 0.9, 0.5, 0.0)]})   # avuçtan yeşil chakra
				Hud.objective_progress("%s  —  %d%%" % [_drill_text(), int(100.0 * float(td["t"]) / float(drill["dwell"]))])
				if float(td["t"]) >= float(drill["dwell"]):
					td["done"] = true
					(td["mat"] as StandardMaterial3D).albedo_color = Color(1.0, 0.85, 0.35)
					FX.burst(q + Vector3.UP, {"amount": 30, "life": 1.0, "size": 0.3, "radius": 0.5, "vmin": 1.0, "vmax": 3.0, "dir": Vector3.UP, "spread": 50.0,
						"colors": [Color(0.6, 1.0, 0.7, 1.0), Color(0.4, 0.9, 0.5, 0.0)]})
					Sfx.play("heal", q, 1.1, 0.6)
					drill["c"] = int(drill["c"]) + 1
					Hud.objective_progress(_drill_text())
					if int(drill["c"]) >= int(drill["n"]):
						end_drill(true)
						return
			elif float(td["t"]) > 0.0:
				td["t"] = 0.0   # ayrıldın: chakra dağıldı, baştan
				(td["mat"] as StandardMaterial3D).albedo_color = Color(0.45, 1.0, 0.6)
				Hud.msg("$paths_left_chakra_scattered_start_over$", Color(1, 0.7, 0.5))
	elif drill["type"] == "collect":
		for bag in drill["dummies"]:
			if is_instance_valid(bag) and bag.visible and bag.global_position.distance_to(pp + Vector3.UP * 0.5) < 1.6:
				bag.visible = false
				drill["c"] = int(drill["c"]) + 1
				Sfx.play("pickup", pp, 1.2, 0.6)
				Hud.objective_progress(_drill_text())
				if int(drill["c"]) >= int(drill["n"]):
					end_drill(true)
					return
	elif drill["type"] == "survive":
		var inside = Vector2(pp.x - c.x, pp.z - c.z).length() < 6.8
		if not inside:
			if float(drill["c"]) > 0.0:
				Hud.msg("$paths_left_mist_start_over$", Color(1, 0.6, 0.45))
			drill["c"] = 0
			drill["acc"] = 0.0
		else:
			drill["acc"] = float(drill["acc"]) + dt
			if drill.get("rain", false):
				_rain_tick(dt, c, pp)
			else:
				Game.player.hp = maxf(1.0, Game.player.hp - Game.player.max_hp * 0.012 * dt * (1.0 - passive(pr(), "poison_resist")))   # zehir yavaşça yakar (asla öldürmez)
			if int(drill["acc"]) != int(drill["c"]):
				drill["c"] = int(drill["acc"])
				Hud.objective_progress(_drill_text())
			if int(drill["c"]) >= int(drill["n"]):
				LazyFx.g("Mastery").gain(pr(), "dayaniklilik", 1.5)
				end_drill(true)
				return
	if drill.is_empty():
		return
	if drill["type"] in ["hits", "throws"] and int(drill["t"] * 4.0) % 4 == 0:
		Hud.objective_progress(_drill_text())


## Tekkōsen antrenmanı: usta çemberin içine kunai yağdırır. Düşüş noktası yerde kırmızı işaretle 0.45 sn önceden görünür
## (gelen silahı okuyan göz); işaretin üstünde kalan isabet alır (öldürmez). Saplanan kunailer biraz kalır.
func _rain_tick(dt: float, c: Vector3, pp: Vector3) -> void:
	drill["rain_t"] = float(drill.get("rain_t", 0.0)) - dt
	if float(drill["rain_t"]) > 0.0:
		return
	drill["rain_t"] = randf_range(0.28, 0.45)
	# yarısı oyuncunun ayağına, yarısı çemberde rastgele
	var q: Vector3
	if randf() < 0.5:
		q = pp + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0))
	else:
		var a = randf() * TAU
		q = c + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, 6.5)
	q.y = Game.ground_height(q.x, q.z)
	var mark = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.75
	cm.bottom_radius = 0.75
	cm.height = 0.02
	mark.mesh = cm
	var mm = StandardMaterial3D.new()
	mm.albedo_color = Color(1.0, 0.25, 0.15, 0.55)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.material_override = mm
	get_tree().current_scene.add_child(mark)
	mark.global_position = q + Vector3.UP * 0.05
	var pj = LazyFx.g("PathJutsu").get_pinst()
	var k = pj.mi_of(pj.weapon_mesh("kunai"))
	get_tree().current_scene.add_child(k)
	k.scale = Vector3.ONE * 1.4
	k.global_position = q + Vector3(randf_range(-2, 2), 14.0, randf_range(-2, 2))
	k.rotation_degrees = Vector3(-90, randf() * 360.0, 0)   # uç aşağı
	var tw = k.create_tween()
	tw.tween_interval(0.45)
	tw.tween_property(k, "global_position", q + Vector3.UP * 0.3, 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(mark):
			mark.queue_free()
		Sfx.play("hit", q, randf_range(1.3, 1.6), 0.35)
		FX.dust(q, 0.25)
		var pl = Game.player
		if pl and not drill.is_empty() and Vector2(pl.global_position.x - q.x, pl.global_position.z - q.z).length() < 0.9:
			pl.hp = maxf(1.0, pl.hp - pl.max_hp * 0.06)   # antrenman: acıtır ama öldürmez
			Combat.popup_text(pl.global_position + Vector3.UP * 2.2, "$paths_see_incoming_weapon$", Color(1, 0.5, 0.35)))
	tw.tween_interval(1.6)
	tw.tween_callback(k.queue_free)


func end_drill(ok: bool) -> void:
	if drill.is_empty():
		return
	for d in drill.get("dummies", []):
		if is_instance_valid(d):
			d.queue_free()
	Buffs.remove("drill_weights")
	var pid = String(drill["pid"])
	var jid = String(drill["jid"])
	if drill.has("prev_track"):   # ok antrenmandan önce neyi gösteriyorsa ona döner
		Game.profile["track"] = drill["prev_track"]
		if drill["prev_wp"] == null:
			Game.profile.erase("waypoint")
		else:
			Game.profile["waypoint"] = drill["prev_wp"]
	drill = {}
	Hud.objective_progress("")
	if ok:
		Hud.banner("$paths_training_complete$", "$paths_master_eyes_brimming_gave_thumbs$", PATHS[pid]["color"])
		_teach(pid, jid, false)


## Kanon şartı: "jin:<bijū>" — yalnız o kuyruklu canavarın jinchūrikisi öğrenir/kullanır. "" = şart yok ya da karşılanıyor
## Tekniği özel sınavla öğreten yolun adı ("" = yok): jutsu ekranı nereye gidileceğini söylesin
static func quest_path_name(jid: String) -> String:
	for pid in PATHS:
		if jid in PATHS[pid]["order"]:
			return String(PATHS[pid]["name"])
	return ""


static func canon_req(jid: String) -> String:
	var need = String(Data.jutsu.get(jid, {}).get("need", ""))
	var jin = TailedBeasts.player_jinchuriki()
	if need == "jin:any" or need == "beast":   # kuyruklu canavar chakrası: herhangi bir jinchūriki
		if jin == "":
			return "$paths_jinchuriki_only_2$"
	elif need.begins_with("jin:"):
		var b = need.substr(4)
		if jin != b:
			return Lang.f("paths_jinchuriki_only", {"gyuki": ("$combat_eight_tails$" if b == "gyuki" else b.capitalize())})
	return ""


static func _teach(pid: String, jid: String, from_quest: bool) -> void:
	var P: Dictionary = PATHS[pid]
	if jid in pr().get("learned", []):
		return
	Progress.learn(jid)
	if jid.begins_with("bashosen_") and not "bashosen" in LazyFx.g("Gear").owned_ids(pr()):
		LazyFx.g("Gear").grant(pr(), "bashosen")
		Hud.msg("$paths_bashosen_yours_now_equip_fan$", Color(1, 0.6, 0.6), 5.0)
	if jid == "hachibi_yedi_kilic" and not "nanato" in LazyFx.g("Gear").owned_ids(pr()):
		LazyFx.g("Gear").grant(pr(), "nanato")   # B'nin yedi kılıcı: toplama talimini bitirene verilir (Akurobatto stili)
		Hud.msg("$paths_nanato_yours_now_equip_seven$", Color(1, 0.4, 0.4), 5.0)
	if pid == "kapi" and not "gates" in pr().get("skills", []):
		pr()["skills"].append("gates")   # Sekiz Kapı modu (B) bu yolla açılır
		Hud.msg(Lang.tf("paths_eight_gates_opened_force_gates", {"gates": Keys.name("gates")}), Color(0.5, 1, 0.5))
	var dark = int(P["dark"].get(jid, 0))
	if dark > 0:
		Missions._rep(Progress.home(), -dark)
		Hud.msg(Lang.f("paths_learned_forbidden_art_village_watches", {"dark": dark}), Color(0.85, 0.5, 0.9), 5.0)
	if Game.player:
		FX.aura(Game.player, P["color"], 1.4)
	Sfx.play("levelup", null, 1.2, 0.6)
	if not from_quest:
		Game.save_soon()


# ------------------------------------------------------------------ güven (Yılan Yolu): teknikler parayla değil ustanın işleriyle açılır
const GUVENLI := ["yilan"]
const GUVEN_IS := {"is_malzeme": 6, "is_parsomen": 8, "is_yakala": 10}


static func guven_gerek(pid: String, jid: String) -> int:
	var o: Array = PATHS[pid]["order"]
	return int(round(maxf(0.0, float(o.find(jid))) * 100.0 / maxf(1.0, o.size() - 1.0)))


## Eski kayıt: öğrenilmiş en ileri tekniğin istediği güvenle başlar (kazanılmış yol geri alınmaz)
static func guven(pid: String) -> int:
	var d = st_of(pid)
	if not d.has("guven"):
		var g := 0
		for jid in PATHS[pid]["order"]:
			if jid in pr().get("learned", []):
				g = maxi(g, guven_gerek(pid, jid))
		d["guven"] = g
	return int(d["guven"])


static func guven_ekle(pid: String, n: int) -> void:
	var g := clampi(guven(pid) + n, 0, 100)
	st_of(pid)["guven"] = g
	Hud.msg(Lang.tf("paths_mentors_trust_100", {"n": g}), PATHS[pid]["color"].lightened(0.3) if n > 0 else Color(1, 0.6, 0.5), 4.0)


## Keşif: Güç yetince köydeki yakın bir çatıda kuyunun gözcüsü belirir; konuşulursa arama bölgesi haritaya işlenir.
## Oyuncu 90 m uzaklaşırsa gider, köyde yeniden belirir (kayda yalnız konuşma geçer).
var _gozcu: Node3D = null
var _gozcu_it := {}
var _gozcu_ara := 0.0      # bundan önce yeni gözcü belirmez
var _gozcu_yazi := 0       # bu oturumda kaç kez haber verildi


func _gozcu_sil() -> void:
	if is_instance_valid(_gozcu):
		_gozcu.queue_free()
	_gozcu = null
	Interact.items.erase(_gozcu_it)
	_gozcu_it = {}


func _gozcu_tick(lv: int) -> void:
	var pp: Vector3 = Game.player.global_position
	if is_instance_valid(_gozcu):
		if pp.distance_to(_gozcu.global_position) > 90.0 or Missions.quiet():
			_gozcu_sil()
		return
	if Game.now() < _gozcu_ara:
		return
	if lv < lv_need("yilan", "rumor_level") or Missions.quiet() or (Interiors.inst and Interiors.inst.inside != "") or String(LazyFx.g("VillageFall").vid_at(pp, 1.0)) == "":
		return
	var at := cati_bul(pp)
	if at == Vector3.INF:
		return
	var lk: Dictionary = CharacterModel.default_look()
	lk.merge({"gender": "f", "skin": Color(0.5, 0.36, 0.27), "hair": Color(0.2, 0.33, 0.3), "hair_style": "kisa", "eye": Color(0.95, 0.62, 0.15), "top": Color(0.24, 0.27, 0.26),
		"top2": Color(0.74, 0.69, 0.56), "pants": Color(0.15, 0.16, 0.17), "band": null, "vest": null, "age": "adult"}, true)
	var m := CharacterModel.new()
	get_tree().current_scene.add_child(m)
	m.setup(lk)
	m.global_position = at
	m.rotation.y = atan2(-(pp.x - at.x), -(pp.z - at.z))
	m.play("idle", 0.0)
	_gozcu = m
	_gozcu_it = {"pos": at, "radius": 3.0, "kind": "path_mentor", "label": "$paths_talk_one_watching$", "path": "yilan", "gozcu": true}
	Interact.items.append(_gozcu_it)
	_gozcu_ara = Game.now() + 900.0   # köyde dolaşırken her 90 m'de silinip yeniden doğuyor, yazı üst üste çıkıyordu
	if _gozcu_yazi < 2:
		_gozcu_yazi += 1
		Hud.msg(LazyFx.g("Lang").t("$paths_pair_amber_eyes_watching_nearby_roof$"), Color(0.95, 0.75, 0.4), 7.0)


## Oyuncunun 14-45 m çevresinde, zeminden 3.5-16 m yüksekte, üstü açık ve düze yakın çatı noktası
func cati_bul(pp: Vector3) -> Vector3:
	var sp := Game.player.get_world_3d().direct_space_state
	for k in 48:
		var a := randf() * TAU
		var r := randf_range(14.0, 45.0)
		var q := pp + Vector3(cos(a) * r, 0, sin(a) * r)
		var g: float = Game.terrain_height(q.x, q.z)
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, g + 40.0, q.z), Vector3(q.x, g + 2.0, q.z), 1))
		if not h.is_empty() and h["normal"].y > 0.8 and h["position"].y - g > 3.5 and h["position"].y - g < 16.0:
			return h["position"]
	return Vector3.INF


func gozcu_konus() -> void:
	Hud.dialog(LazyFx.g("Lang").t("$paths_lookout_well$"), LazyFx.g("Lang").t("$paths_so_noticed_most_never_do_master$"), [
		{"label": LazyFx.g("Lang").t("$paths_mark_well_map$"), "cb": func():
			set_state("yilan", RUMOR)
			if lairs.has("yilan"):   # Yollar sekmesindeki arama bölgesiyle aynı hesap
				var hh := absi(hash("yilan"))
				var ang := float(hh % 360) * PI / 180.0
				var dist := 50.0 + float((hh / 360) % 40)
				var wp = Game.from_map(Vector2(float(lairs["yilan"][0]) + cos(ang) * dist, float(lairs["yilan"][1]) + sin(ang) * dist))
				Game.profile["waypoint"] = [wp.x, wp.y, wp.z, Lang.f("paths_search_area_of", {"name": PATHS["yilan"]["name"]})]
				Game.profile["track"] = "waypoint"
			_gozcu_sil()
			Game.save_soon()}])


## Son dikiş: güven dolunca usta dev derinin eksik parçası olarak oyuncuyu ister -> ölümüne dövüş; kazanan inin sahibi
static func sahip() -> bool:
	return bool(st_of("yilan").get("sahip", false))


## Şu anki usta: Ironman'de kaybeden karakterin yüzünü Sesshin taşır
static func usta() -> Dictionary:
	var M: Dictionary = (PATHS["yilan"]["mentor"] as Dictionary).duplicate(true)
	var y = st_of("yilan").get("yuz")
	if y is Dictionary and not (y as Dictionary).is_empty():
		M["look"] = (y as Dictionary).duplicate(true)
		M["look"]["whole"] = true
	return M


static func son_dikiste() -> bool:
	var d = st_of("yilan")
	return bool(d.get("son", false)) or Time.get_ticks_msec() - int(_son_ms) < 60000


static var _son_ms := -100000


static func yuzunu_al(lk: Dictionary, ad: String) -> void:
	var d = st_of("yilan")
	d["yuz"] = lk
	d["yuz_ad"] = ad
	d["son"] = false
	_son_ms = -100000


static func _son_dikis() -> void:
	var d = st_of("yilan")
	var q := _quest("yilan", "son", "")
	var js := []
	for jid in PATHS["yilan"]["order"]:
		if Data.jutsu.has(jid) and int(Data.jutsu[jid].get("level", 1)) <= 110 and canon_req(jid) == "" and float(Data.jutsu[jid].get("dmg_k", 0.0)) > 0.0:
			js.append(jid)
	var b: Dictionary = q["steps"][0]["boss"]
	var lk: Dictionary = CharacterModel.default_look()
	lk.merge(usta()["look"], true)
	lk.erase("whole")
	b["look"] = lk
	b["jutsu"] = js.slice(-5)
	d["son"] = true
	d["q"] = "son"
	Missions.accept(q)
	if Interiors.inst and Interiors.inst.inside == "snake_lab":
		Interiors.inst.exit()


func _usta_tick() -> void:
	if not bool(st_of("yilan").get("son", false)) or not is_inside_tree():
		return
	for e in Missions.step_nodes:
		if is_instance_valid(e) and e is Enemy and e.has_meta("soyun") and e.model and not st_of("yilan").has("yuz"):
			LazyFx.g("YilanIni").sakal_tak(e.model)
		if is_instance_valid(e) and e is Enemy and not e.dead and int(e.get_meta("soyun", 0)) > 0 and e.hp < e.max_hp * 0.35:
			e.set_meta("soyun", int(e.get_meta("soyun")) - 1)
			e.hp = minf(e.max_hp, e.hp + e.max_hp * 0.3)
			LazyFx.g("YilanIni").soyun(e)
			Hud.msg(LazyFx.g("Lang").t("$paths_sesshin_shed_old_skin_came_out$"), Color(0.9, 0.75, 0.5), 3.0)


## Ustanın sıradaki işi: üç tür dönüşümlü (kayıtta sayılır)
static func _is_ver(pid: String) -> void:
	var d = st_of(pid)
	var k: String = GUVEN_IS.keys()[int(d.get("is_n", 0)) % GUVEN_IS.size()]
	var q := _quest(pid, k, "")
	q["guven"] = GUVEN_IS[k]
	d["q"] = k
	Missions.accept(q)


# ------------------------------------------------------------------ görevler (Missions adım türleri)
static func _near(at: Array, d: float) -> Array:
	var a = randf() * TAU
	return [float(at[0]) + cos(a) * d, float(at[1]) + sin(a) * d]


static func _quest(pid: String, kind: String, teach: String) -> Dictionary:
	var at: Array = lairs.get(pid, [Game.to_map(Game.player.global_position).x, Game.to_map(Game.player.global_position).y])
	var base = {"rank": "B", "village": Progress.home(), "hook": "LegendPaths.quest_done", "path": pid, "teach": teach, "trial": kind == "trial"}
	var q = {}
	match pid + ":" + kind:
		"kil:trial":
			q = {"title": "$paths_proof_art$", "rank": "C",
				"brief": "$paths_artist_wants_collect_kneadable_clay$",
				"steps": [
					{"kind": "collect", "at": _near(at, 280.0), "item": "$paths_chakra_clay$", "n": 6, "spread": 32, "text": "$paths_collect_chakra_clay_from_canyon$"},
					{"kind": "defend", "at": at, "enemy": "bandit", "waves": [3, 3], "text": "$paths_repel_bandits_attacking_workshop$"}]}
		"kil:art":
			q = {"title": "$paths_final_work_art$", "rank": "A",
				"brief": "$paths_old_stone_fortress_must_be$",
				"steps": [
					{"kind": "track", "from": at, "to": _near(at, 900.0), "text": "$paths_go_stone_fortress$"},
					{"kind": "kill", "at": _near(at, 900.0), "enemy": "rogue", "n": 4, "camp": true, "boss": {"name": "$paths_stone_guardian_ganseki$", "hp": 3200.0, "level": 30, "power": 2.6}, "text": "$paths_defeat_fortress_guards$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_clay_workshop$", "text": "$paths_return_workshop$"}]}
		"kakuzu:trial":
			q = {"title": "$paths_price_bounty$", "rank": "C",
				"brief": "$paths_thread_master_wants_bring_three$",
				"steps": [
					{"kind": "kill", "at": _near(at, 450.0), "enemy": "rogue", "n": 3, "camp": true, "text": "$paths_hunt_bounty_fugitives$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_black_thread_graveyard$", "text": "$paths_bring_bounty_master$"}]}
		"kakuzu:heart":
			q = {"title": "$paths_fifth_heart$", "rank": "A",
				"brief": "$paths_steal_heart_must_tear_out$",
				"steps": [
					{"kind": "track", "from": at, "to": _near(at, 800.0), "text": "$paths_track_lightning_ninja$"},
					{"kind": "kill", "at": _near(at, 800.0), "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "Raijin Kogane", "hp": 3400.0, "level": 31, "power": 2.7}, "text": "$paths_defeat_opponent$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_black_thread_graveyard$", "text": "$paths_return_graveyard$"}]}
		"hiraishin:trial":
			q = {"title": "$paths_marks_yellow_flash$", "rank": "C",
				"brief": "$paths_master_has_stuck_sealed_kunai$",
				"steps": [
					{"kind": "collect", "at": _near(at, 320.0), "item": "$paths_sealed_kunai$", "n": 6, "spread": 40, "text": "$paths_collect_sealed_kunai_6$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_lightning_seal_temple$", "text": "$paths_return_temple$"}]}
		"hiraishin:marks":
			q = {"title": "$paths_space_time_formula$", "rank": "A",
				"brief": "$paths_for_true_teleportation_write_formula$",
				"steps": [
					{"kind": "points", "at": _near(at, 40.0), "n": 5, "spread": 18, "label": "$paths_f_write_seal_formula$", "fx": "seal", "text": "$paths_write_formula_five_seal_stones$"},
					{"kind": "defend", "at": at, "enemy": "rogue", "waves": [3, 4], "text": "$paths_repel_those_who_come_steal$"}]}
		"chidori:trial":
			q = {"title": "$paths_trial_sharpness$", "rank": "C",
				"brief": "$paths_master_wants_defeat_fugitive_samurai$",
				"steps": [
					{"kind": "kill", "at": _near(at, 420.0), "enemy": "samurai", "n": 4, "camp": true, "text": "$paths_defeat_fugitive_samurai$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_thousand_birds_cliff$", "text": "$paths_return_cliff$"}]}
		"chidori:storm":
			q = {"title": "$paths_dragon_sky$", "rank": "A",
				"brief": "$paths_kirin_needs_natural_storm_heat$",
				"steps": [
					{"kind": "points", "at": _near(at, 60.0), "n": 5, "spread": 24, "label": "$paths_f_heat_clouds_at_peak$", "fx": "seal", "text": "$paths_heat_clouds_five_peaks_5$"},
					{"kind": "defend", "at": at, "enemy": "rogue", "waves": [3, 4], "text": "$paths_repel_those_disrupting_storm$"}]}
		"jashin:trial":
			q = {"title": "$paths_first_sacrifice$", "rank": "C",
				"brief": "$paths_priest_wants_sacrifice_heathen_mercenaries$",
				"steps": [
					{"kind": "defend", "at": at, "enemy": "bandit", "waves": [3, 4], "text": "$paths_repel_those_attacking_temple$"},
					{"kind": "collect", "at": _near(at, 200.0), "item": "$paths_blood_vial$", "n": 4, "spread": 24, "text": "$paths_collect_blood_vials_for_ritual$"}]}
		"jashin:ritual":
			q = {"title": "$paths_curse_circle$", "rank": "A",
				"brief": "$paths_blood_strong_opponent_needed_for$",
				"steps": [
					{"kind": "track", "from": at, "to": _near(at, 850.0), "text": "$paths_track_sacrifice$"},
					{"kind": "kill", "at": _near(at, 850.0), "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$paths_silver_guardian_asuka$", "hp": 3300.0, "level": 31, "power": 2.6}, "text": "$paths_defeat_sacrifice$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_bloody_ritual_temple$", "text": "$paths_return_circle$"}]}
		"hachibi:trial":
			q = {"title": "$paths_find_rhythm$", "rank": "C",
				"brief": "$paths_master_wants_play_five_rhythm$",
				"steps": [
					{"kind": "points", "at": _near(at, 50.0), "n": 5, "spread": 20, "label": "$paths_f_play_rhythm_stone$", "fx": "seal", "text": "$paths_play_five_rhythm_stones_5$"},
					{"kind": "kill", "at": _near(at, 380.0), "enemy": "bandit", "n": 4, "camp": true, "text": "$paths_drive_off_bandits_breaking_rhythm$"}]}
		"hachibi:falls":
			q = {"title": "$paths_waterfall_truths$", "rank": "A",
				"brief": "$paths_for_beast_ball_must_face$",
				"steps": [
					{"kind": "goto", "at": _near(at, 120.0), "r": 10.0, "name": "$paths_under_waterfall$", "text": "$paths_go_under_waterfall$"},
					{"kind": "kill", "at": _near(at, 120.0), "enemy": "rogue", "n": 2, "camp": true, "boss": {"name": "$paths_dark_self$", "hp": 3600.0, "level": 32, "power": 2.8}, "text": "$paths_defeat_dark_self$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_waterfall$", "text": "$paths_return_master$"}]}
		"sumi:trial":
			q = {"title": "$paths_steady_hand$", "rank": "C",
				"brief": "$paths_master_wants_collect_old_root$",
				"steps": [
					{"kind": "collect", "at": _near(at, 240.0), "item": "$paths_root_scroll$", "n": 6, "spread": 30, "text": "$paths_collect_scattered_root_scrolls_6$"},
					{"kind": "defend", "at": at, "enemy": "rogue", "waves": [2, 3], "text": "$paths_repel_fugitive_agents_after_scrolls$"}]}
		"sumi:god":
			q = {"title": "$paths_gods_drawing$", "rank": "A",
				"brief": "$paths_giant_ink_figure_needs_sealed$",
				"steps": [
					{"kind": "track", "from": at, "to": _near(at, 850.0), "text": "$paths_track_fugitive_commander$"},
					{"kind": "kill", "at": _near(at, 850.0), "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$paths_root_commander_kurosen$", "hp": 2800.0, "level": 26, "power": 2.5}, "text": "$paths_defeat_fugitive_root_commander$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_ruined_root_outpost$", "text": "$paths_return_master_with_brush$"}]}
		"akasuna:trial":
			q = {"title": "$paths_speed_hand$", "rank": "C",
				"brief": "$paths_master_wants_collect_old_puppet$",
				"steps": [
					{"kind": "collect", "at": _near(at, 260.0), "item": "$paths_puppet_part$", "n": 6, "spread": 32, "text": "$paths_collect_puppet_parts_buried_sand$"},
					{"kind": "defend", "at": at, "enemy": "bandit", "waves": [2, 3], "text": "$paths_repel_bandits_attacking_workshop$"}]}
		"akasuna:kazekage":
			q = {"title": "$paths_lost_kazekage$", "rank": "A",
				"brief": "$paths_trail_was_found_caravan_carrying$",
				"steps": [
					{"kind": "track", "from": at, "to": _near(at, 900.0), "text": "$paths_track_caravan$"},
					{"kind": "kill", "at": _near(at, 900.0), "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$paths_fugitive_puppeteer_kugiri$", "hp": 3000.0, "level": 30, "power": 2.6}, "text": "$paths_defeat_fugitive_puppeteer$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_crimson_sand_workshop$", "text": "$paths_return_master_with_scroll$"}]}
		"akasuna:body":
			q = {"title": "$paths_eternal_art$", "rank": "S",
				"brief": "$paths_human_puppet_needs_body_strong$",
				"steps": [
					{"kind": "track", "from": at, "to": _near(at, 1000.0), "text": "$paths_track_bounty_fugitive$"},
					{"kind": "kill", "at": _near(at, 1000.0), "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$paths_red_scorpion_roshi$", "hp": 4200.0, "level": 34, "power": 3.0}, "text": "$paths_defeat_fugitive$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_crimson_sand_workshop$", "text": "$paths_bring_body_workshop$"}]}
		"kagit:trial":
			q = {"title": "$paths_patience_paper$", "rank": "C",
				"brief": "$paths_master_wants_collect_hundred_paper$",
				"steps": [
					{"kind": "collect", "at": _near(at, 260.0), "item": "$paths_paper_crane$", "n": 6, "spread": 34, "text": "$paths_collect_scattered_paper_cranes_6$"},
					{"kind": "defend", "at": at, "enemy": "bandit", "waves": [2, 3], "text": "$paths_repel_bandits_attacking_tower$"}]}
		"kagit:sea":
			q = {"title": "$paths_sea_paper$", "rank": "A",
				"brief": "$paths_forbidden_seal_paper_needed_for$",
				"steps": [
					{"kind": "track", "from": at, "to": _near(at, 900.0), "text": "$paths_track_fugitive_paper_master$"},
					{"kind": "kill", "at": _near(at, 900.0), "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$paths_black_origami_shiga$", "hp": 3000.0, "level": 30, "power": 2.6}, "text": "$paths_defeat_fugitive_paper_master$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_paper_flower_tower$", "text": "$paths_return_master_with_seal_paper$"}]}
		"gama:trial":
			q = {"title": "$paths_eye_toad$", "rank": "C",
				"brief": "$paths_sage_wants_find_lost_young$",
				"steps": [
					{"kind": "collect", "at": _near(at, 300.0), "item": "$paths_lost_toad$", "n": 5, "spread": 30, "text": "$paths_find_lost_toads_5$"},
					{"kind": "kill", "at": _near(at, 420.0), "enemy": "oto", "n": 3, "camp": true, "text": "$paths_scatter_toad_hunters$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_toad_temple$", "text": "$paths_return_temple$"}]}
		"gama:sage":
			q = {"title": "$paths_voice_nature$", "rank": "A",
				"brief": "$paths_carry_song_toad_elders_must$",
				"steps": [
					{"kind": "points", "at": _near(at, 40.0), "n": 5, "spread": 16, "label": "$paths_f_meditate_mossy_stone$", "fx": "seal", "text": "$paths_meditate_five_mossy_stones_5$"},
					{"kind": "defend", "at": at, "enemy": "rogue", "waves": [3, 4], "text": "$paths_repel_those_who_interrupt_meditation$"}]}
		"tip:trial":
			q = {"title": "$paths_healers_trial$", "rank": "C",
				"brief": "$paths_wounded_caravan_ambushed_mountain_road$",
				"steps": [
					{"kind": "kill", "at": _near(at, 380.0), "enemy": "bandit", "n": 4, "camp": true, "text": "$paths_scatter_bandits_raiding_caravan$"},
					{"kind": "collect", "at": _near(at, 200.0), "item": "$paths_healing_herb$", "n": 5, "spread": 24, "text": "$paths_collect_healing_herbs_5$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_yuge_healing_temple$", "text": "$paths_return_master_with_herbs$"}]}
		"tip:seal":
			q = {"title": "$paths_creation_seal$", "rank": "A",
				"brief": "$paths_creation_rebirth_needs_seal_that$",
				"steps": [
					{"kind": "points", "at": _near(at, 40.0), "n": 5, "spread": 16, "label": "$paths_f_give_chakra_healing_stone$", "fx": "seal", "text": "$paths_awaken_five_healing_stones_5$"},
					{"kind": "defend", "at": at, "enemy": "rogue", "waves": [3, 4], "text": "$paths_repel_attackers_while_guarding_seal$"}]}
		"tip:store":
			q = {"title": "$paths_seal_brow$", "rank": "S",
				"brief": "$paths_byakugo_seal_demands_storing_chakra_single$",
				"steps": [
					{"kind": "points", "at": _near(at, 45.0), "n": 6, "spread": 18, "label": "$paths_gather_chakra_brow$", "fx": "seal", "text": "$paths_gather_chakra_six_healing_stones_6$"},
					{"kind": "defend", "at": at, "enemy": "rogue", "waves": [3, 4, 4], "text": "$paths_fend_off_attackers_until_seal_closes$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_yuge_healing_temple$", "text": "$paths_return_master$"}]}
		"kapi:trial":
			q = {"title": "$paths_trial_youth$", "rank": "C",
				"brief": "$paths_master_wants_run_top_mountain$",
				"steps": [
					{"kind": "goto", "at": _near(at, 600.0), "r": 14.0, "name": "$paths_mountain_top$", "text": "$paths_run_top_mountain$"},
					{"kind": "kill", "at": _near(at, 600.0), "enemy": "bandit", "n": 5, "camp": true, "text": "$paths_scatter_bandit_gang$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_seishun_dojo$", "text": "$paths_run_back_dojo$"}]}
		"kapi:gates":
			var cliff = _near(at, 900.0)
			q = {"title": "$paths_price_gates$", "rank": "A",
				"brief": "$paths_opening_gates_tears_body_apart$",
				"steps": [
					{"kind": "goto", "at": cliff, "r": 14.0, "name": "$paths_waterfall$", "text": "$paths_go_under_waterfall$"},
					{"kind": "kill", "at": cliff, "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$paths_iron_fist_gozan$", "hp": 2400.0, "level": 26, "power": 2.6}, "text": "$paths_defeat_iron_fist$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_seishun_dojo$", "text": "$paths_return_dojo$"}]}
		"yilan:trial":
			var den = _near(at, 420.0)
			q = {"title": "$paths_snakes_trial$", "rank": "B",
				"brief": "$paths_master_wants_follow_trail_shedding$",
				"steps": [
					{"kind": "track", "from": at, "to": den, "text": "$paths_track_shedding_giant_snake$"},
					{"kind": "kill", "at": den, "enemy": "oto", "n": 4, "camp": true, "boss": {"name": "$paths_poison_fang_koja$", "hp": 900.0, "level": 14, "power": 1.8}, "text": "$paths_scatter_den_sound_ninja$"},
					{"kind": "collect", "at": _near(at, 160.0), "item": "$paths_snake_scale$", "n": 5, "spread": 24, "text": "$paths_collect_shed_snake_scales_5$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "Nukegara no Ana", "text": "$paths_return_master_with_scales$"}]}
		"yilan:son":
			q = {"title": "$paths_last_stitch$", "rank": "S",
				"brief": "$paths_last_piece_great_skin_sesshin_waits$",
				"steps": [
					{"kind": "kill", "at": at, "enemy": "rogue", "n": 1, "boss": {"name": "Kuchinawa Sesshin", "hp": 7000.0, "level": 115, "power": 3.2, "soyun": 2}, "text": "$paths_defeat_kuchinawa_sesshin$"}]}
		"yilan:is_malzeme":
			q = {"title": "$paths_tailors_materials$", "rank": "C",
				"brief": "$paths_sesshin_sewing_new_skin_wants_bitter$",
				"steps": [
					{"kind": "collect", "at": _near(at, 260.0), "item": "$paths_bitter_resin$", "n": 6, "spread": 30, "text": "$paths_gather_bitter_resin_slope_6$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "Nukegara no Ana", "text": "$paths_take_resin_tailor$"}]}
		"yilan:is_parsomen":
			q = {"title": "$paths_lost_sewing_patterns$", "rank": "B",
				"brief": "$paths_sesshins_old_pattern_scrolls_have_fallen$",
				"steps": [
					{"kind": "collect", "at": _near(at, 520.0), "item": "$paths_pattern_scroll$", "n": 2, "spread": 36, "guard": {"enemy": "rogue", "n": 4}, "text": "$paths_recover_pattern_scrolls_2$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "Nukegara no Ana", "text": "$paths_take_scrolls_tailor$"}]}
		"yilan:is_yakala":
			q = {"title": "$paths_secret_well$", "rank": "B",
				"brief": "$paths_rogue_looking_buyer_wells_location_sesshin$",
				"steps": [
					{"kind": "kill", "at": _near(at, 600.0), "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$paths_loose_tongued_tobei$", "hp": 1500.0, "level": 20, "power": 2.0}, "text": "$paths_defeat_tobei_gang$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "Nukegara no Ana", "text": "$paths_return_tailor$"}]}
		"yilan:sword":
			var shrine = _near(at, 650.0)
			q = {"title": "$paths_swords_nest$", "rank": "A",
				"brief": "$paths_mate_kusanagi_hidden_stomach_sword$",
				"steps": [
					{"kind": "goto", "at": shrine, "r": 14.0, "name": "$paths_abandoned_temple$", "text": "$paths_go_abandoned_temple$"},
					{"kind": "kill", "at": shrine, "enemy": "rogue", "n": 3, "camp": true, "boss": {"name": "$paths_sword_swallowing_guardian$", "hp": 1600.0, "level": 22, "power": 2.2}, "text": "$paths_defeat_sword_swallowing_guardian$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "Nukegara no Ana", "text": "$paths_return_master_with_sword$"}]}
		"yilan:curse":
			q = {"title": "$paths_price_curse$", "rank": "A",
				"brief": "$paths_cursed_seal_does_not_awaken$",
				"steps": [
					{"kind": "points", "at": _near(at, 40.0), "n": 5, "spread": 16, "label": "$paths_f_awaken_seal_stone$", "fx": "seal", "text": "$paths_awaken_five_seal_stones_5$"},
					{"kind": "defend", "at": at, "enemy": "rogue", "waves": [3, 3, 4], "text": "$paths_repel_fugitive_ninja_drawn_by$"}]}
		"silah:trial":
			q = {"title": "$paths_smiths_trial$", "rank": "C",
				"brief": "$paths_smith_wants_ore_from_old$",
				"steps": [
					{"kind": "collect", "at": _near(at, 220.0), "item": "$paths_iron_ore$", "n": 6, "spread": 30, "guard": {"enemy": "bandit", "n": 3}, "text": "$paths_collect_iron_ore_from_old$"},
					{"kind": "defend", "at": at, "enemy": "bandit", "waves": [2, 3], "text": "$paths_repel_bandits_attacking_forge$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_tetsuyama_forge$", "text": "$paths_return_master$"}]}
		"silah:dragons":
			q = {"title": "$paths_scrolls_twin_dragons$", "rank": "B",
				"brief": "$paths_two_main_scrolls_soshoryu_were$",
				"steps": [
					{"kind": "collect", "at": _near(at, 520.0), "item": "$paths_dragon_scroll$", "n": 2, "spread": 40, "guard": {"enemy": "rogue", "n": 4}, "text": "$paths_find_stolen_twin_dragon_scrolls$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_tetsuyama_forge$", "text": "$paths_bring_scrolls_master$"}]}
		"silah:fan":
			var far = _near(at, 1300.0)
			q = {"title": "$paths_legendary_fan$", "rank": "A",
				"brief": "$paths_sage_six_paths_treasure_fan$",
				"steps": [
					{"kind": "track", "from": at, "to": far, "text": "$paths_follow_road_mountain_pass_old$"},
					{"kind": "kill", "at": far, "enemy": "samurai", "n": 4, "camp": true, "boss": {"name": "$paths_fan_guardian_hokaze$", "hp": 3500.0, "level": 32, "power": 2.6}, "text": "$paths_defeat_fan_guardian$"},
					{"kind": "goto", "at": at, "r": 9.0, "name": "$paths_tetsuyama_forge$", "text": "$paths_return_master_with_fan$"}]}
	base.merge(q, true)
	return base


# ------------------------------------------------------------------ dünyaya yerleştirme (World.build -> Sites)
static func build_all(parent: Node3D) -> void:
	node()
	for pid in PATHS:
		var s: Dictionary = PATHS[pid]["site"]
		var c = {}
		for cc in Game.world_info["countries"]:
			if cc["id"] == s["country"]:
				c = cc
		if c.is_empty():
			continue
		var p = Game.saha_yeri(Vector2(float(c["x"]), float(c["y"])) + s["off"])
		# kara olmalı: denizdeyse ülke merkezine doğru kaydır
		for k in 6:
			if Game.terrain_height(p.x, -p.y) > 2.0:
				break
			p = p.lerp(Vector2(float(c["x"]), float(c["y"])), 0.3)
		var base = Game.terrain_height(p.x, -p.y)
		var b = Builder.new(parent, p.x, p.y, base, "Yol_%s" % pid)
		b.view_dist = 1800.0
		Roadside._add_clear(p.x, p.y, float(s.get("clear", 46.0)))   # inin çevresinde orman/ot açıklığı
		var front = LazyFx.g("PathLairs").build(String(s["kind"]), b, pid, p, base)
		b.finish()
		lairs[pid] = [p.x, p.y + front]   # ustanın önü (yerel kuzey = harita +y)


static func _mentor(b: Builder, pid: String, at: Vector3, yaw: float) -> void:
	var M: Dictionary = PATHS[pid]["mentor"]
	var look = CharacterModel.default_look()
	look.merge(M["look"], true)
	var m = CharacterModel.new()
	b.root.add_child(m)
	m.setup(look)
	m.global_position = b.w(at)
	m.rotation.y = yaw   # PI: yüzü güneye, meydana dönük
	m.play("idle", 0.0)
	var nl = Label3D.new()
	nl.text = "%s\n%s" % [M["name"], M["title"]]
	nl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nl.font_size = 34
	nl.outline_size = 8
	nl.pixel_size = 0.0045
	nl.modulate = PATHS[pid]["color"].lightened(0.35)
	nl.visibility_range_end = 26.0
	m.add_child(nl)
	nl.position = Vector3(0, 2.25, 0)
