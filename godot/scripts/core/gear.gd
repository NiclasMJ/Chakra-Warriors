class_name Gear
extends RefCounted
const WH = preload("res://scripts/core/weapon_holders.gd")
const STRIKER = preload("res://scripts/core/striker_sets.gd")   # Shinobi Striker kostüm setleri (tools/gen_striker_sets.py)
## Ekipman: kafa, yüz, üst/alt kıyafet, ayak, yelek, dış giysi, kol, sırt, sağ el / sol el silahı.
## profile["gear"] = sahip olunan parçalar [{uid, id, c1, c2}], profile["equip"] = {yuva: uid}

const SLOTS := [["kafa", "$gear_head$"], ["sag_goz", "$gear_right_eye$"], ["sol_goz", "$gear_left_eye$"], ["set", "$gear_outfit_set$"], ["sirt", "$menus_back$"], ["sag", "$menus_weapon$"]]   # yüz eşyaları (maske, gözlük) Kafa yuvasında
## Eski tek tek kıyafet yuvaları (artık kıyafetler set olarak giyilir; bu yuvalardaki parçalar iç içe geçiyordu)
const OLD_CLOTH_SLOTS := ["govde", "bacak", "ayak", "zirh", "dis", "kol", "sol"]

## Kıyafet setleri: parçaları (eski kıyafet eşyaları) birlikte, uyumlu renklerle giyilir — iç içe geçmez.
## "parts": [eşya, c1, c2]. Kullanıcı yeni kıyafet örnekleri gönderecek; şimdilik birkaç temel set.
const SETS := {
	# Başlangıç + köy genini kıyafetleri (2026-12-24, kendi tasarımımız): modeli hazır dosyada (data/el_bl, SetEl.HAZIR), ayakkabısı modelin içinde
	"genin_hayate": {"name": "Hayate Dōgi", "slot": "set", "price": 250, "rank": 0, "sex": "m", "desc": "$gear_sleeveless_grey_green_crossover_dogi_over$", "stats": {"def": 5, "hp": 10, "speed": 0.03}, "c1": Color(0.300, 0.400, 0.395), "c2": Color(0.175, 0.185, 0.205), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"genin_yamaji": {"name": "Yamaji Hanten", "slot": "set", "price": 250, "rank": 0, "sex": "m", "desc": "$gear_open_rust_coloured_hanten_dark_undershirt$", "stats": {"def": 6, "hp": 20}, "c1": Color(0.520, 0.245, 0.140), "c2": Color(0.215, 0.200, 0.185), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"genin_tetsuji": {"name": "Tetsuji Shōzoku", "slot": "set", "price": 250, "rank": 0, "sex": "m", "desc": "$gear_high_collared_short_sleeved_top_wide$", "stats": {"def": 7, "hp": 10}, "c1": Color(0.415, 0.395, 0.345), "c2": Color(0.155, 0.160, 0.180), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"genin_ginrei": {"name": "Ginrei Haori", "slot": "set", "price": 250, "rank": 0, "sex": "m", "desc": "$gear_long_sleeveless_grey_haori_over_navy$", "stats": {"def": 5, "chakra": 20}, "c1": Color(0.560, 0.570, 0.600), "c2": Color(0.140, 0.145, 0.175), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"genin_arashi": {"name": "Arashi Happi", "slot": "set", "price": 250, "rank": 0, "sex": "m", "desc": "$gear_dark_green_crossover_top_mustard_neck$", "stats": {"def": 4, "speed": 0.05}, "c1": Color(0.235, 0.305, 0.250), "c2": Color(0.270, 0.285, 0.235), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"genin_sakuya": {"name": "Sakuya Kosode", "slot": "set", "price": 250, "rank": 0, "sex": "f", "desc": "$gear_dusty_rose_wide_sleeved_short_kosode$", "stats": {"def": 5, "chakra": 20}, "c1": Color(0.560, 0.300, 0.345), "c2": Color(0.150, 0.140, 0.165), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"genin_tsubame": {"name": "Tsubame Dōgi", "slot": "set", "price": 250, "rank": 0, "sex": "f", "desc": "$gear_sleeveless_high_collared_navy_top_cream$", "stats": {"def": 4, "speed": 0.05}, "c1": Color(0.215, 0.275, 0.420), "c2": Color(0.150, 0.155, 0.175), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"genin_kaede": {"name": "Kaede Hanten", "slot": "set", "price": 250, "rank": 0, "sex": "f", "desc": "$gear_short_orange_brown_open_jacket_over$", "stats": {"def": 6, "hp": 20}, "c1": Color(0.640, 0.350, 0.140), "c2": Color(0.235, 0.195, 0.170), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"genin_mizuki": {"name": "Mizuki Shōzoku", "slot": "set", "price": 250, "rank": 0, "sex": "f", "desc": "$gear_long_crossover_tunic_side_slits_narrow$", "stats": {"def": 7, "hp": 10}, "c1": Color(0.330, 0.440, 0.430), "c2": Color(0.150, 0.165, 0.190), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"genin_suzume": {"name": "Suzume Haori", "slot": "set", "price": 250, "rank": 0, "sex": "f", "desc": "$gear_light_lilac_open_haori_over_dark$", "stats": {"def": 5, "hp": 10, "speed": 0.03}, "c1": Color(0.600, 0.545, 0.690), "c2": Color(0.165, 0.155, 0.185), "feet": "yalin", "parts": [["sandalet", Color(0.165, 0.205, 0.370), Color(0.900, 0.880, 0.810)]]},
	"set_genin": {"feet": "yalin", "name": "Genin Kunrengi", "slot": "set", "price": 150, "rank": 0, "desc": "$gear_orange_black_training_jacket_navy$",
		"stats": {"def": 5, "hp": 10, "speed": 0.03}, "c1": Color(0.95, 0.5, 0.12), "c2": Color(0.12, 0.12, 0.14),
		"parts": [["sandalet", Color(0.15, 0.2, 0.33), Color(0.92, 0.92, 0.9)]]},
	"set_shinobi": {"feet": "yalin", "name": "Shinobi Shōzoku", "slot": "set", "price": 200, "rank": 0, "desc": "$gear_navy_long_sleeved_shirt_ninja$",
		"stats": {"def": 6, "melee": 0.03, "speed": 0.03}, "c1": Color(0.15, 0.2, 0.33), "c2": Color(0.12, 0.12, 0.14),
		"parts": [["sandalet", Color(0.12, 0.12, 0.14), Color(0.92, 0.92, 0.9)]]},
	"set_uchiha": {"feet": "yalin", "name": "Uchiha Shōzoku", "slot": "set", "price": 300, "rank": 0, "clan": "uchiha", "desc": "$gear_high_collared_navy_top_with$",
		"stats": {"def": 6, "chakra": 15, "melee": 0.04}, "c1": Color(0.13, 0.15, 0.26), "c2": Color(0.13, 0.15, 0.26),
		"parts": [["sandalet", Color(0.12, 0.12, 0.14), Color(0.92, 0.92, 0.9)]]},
	"set_suna": {"feet": "yalin", "name": "Suna Tabi Shōzoku", "slot": "set", "price": 350, "rank": 1, "desc": "$gear_sand_coloured_high_collared_shirt$",
		"stats": {"def": 6, "hp": 20, "speed": 0.02}, "c1": Color(0.8, 0.7, 0.5), "c2": Color(0.55, 0.3, 0.2),
		"parts": [["sandalet", Color(0.3, 0.22, 0.16), Color(0.85, 0.8, 0.7)]]},
	"set_anbu": {"feet": "yalin", "name": "ANBU Shōzoku", "slot": "set", "price": 0, "rank": 4, "desc": "$gear_dark_shirt_trousers_metal_chest$",
		"stats": {"def": 18, "speed": 0.05, "melee": 0.05}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.85, 0.85, 0.82),
		"parts": [["sandalet", Color(0.12, 0.12, 0.14), Color(0.92, 0.92, 0.9)]]},
	# --- köy chūnin / jōnin setleri (kaynak: set1.png Konoha, sunaset.png Suna, mistset.png Kiri)
	# Konoha ve Suna'nın kendi tasarımımız takımları (2026-12-25, plan/blender/kiyafet/y_koy.py): köyün chūnin / jōnin'i ve terfi bunları giyer
	"set_kogarashi": {"feet": "yalin", "name": "Kogarashi Dōfuku", "slot": "set", "price": 700, "rank": 2, "village": "konoha", "desc": "$gear_short_chestnut_jacket_amber_edging_dark$",
		"stats": {"def": 14, "hp": 25, "speed": 0.03}, "c1": Color(0.43, 0.215, 0.165), "c2": Color(0.19, 0.18, 0.19), "parts": [["sandalet", Color(0.215, 0.15, 0.125), Color(0.83, 0.79, 0.70)]]},
	"set_kuretake": {"feet": "yalin", "name": "Kuretake Nagagi", "slot": "set", "price": 1400, "rank": 3, "village": "konoha", "desc": "$gear_long_ink_purple_slit_coat_short$",
		"boost": {"katon": 0.10}, "resist": {"katon": 0.10}, "stats": {"def": 17, "hp": 30, "chakra": 25, "melee": 0.04}, "c1": Color(0.215, 0.185, 0.29), "c2": Color(0.15, 0.145, 0.175), "parts": [["sandalet", Color(0.135, 0.125, 0.175), Color(0.48, 0.47, 0.50)]]},
	"set_shamal": {"feet": "yalin", "name": "Sunaarashi Dōgi", "slot": "set", "price": 700, "rank": 2, "village": "suna", "desc": "$gear_indigo_short_sleeved_top_wide_sand$",
		"stats": {"def": 13, "hp": 30, "speed": 0.03}, "c1": Color(0.2, 0.285, 0.42), "c2": Color(0.69, 0.6, 0.455), "parts": [["sandalet", Color(0.33, 0.215, 0.15), Color(0.56, 0.42, 0.30)]]},
	"set_hakusa": {"feet": "yalin", "name": "Hakusa Nagagi", "slot": "set", "price": 1400, "rank": 3, "village": "suna", "desc": "$gear_long_bone_white_slit_coat_turquoise$",
		"boost": {"fuuton": 0.05, "doton": 0.05}, "resist": {"fuuton": 0.05, "doton": 0.05}, "stats": {"def": 16, "hp": 35, "chakra": 25, "melee": 0.04}, "c1": Color(0.78, 0.725, 0.62), "c2": Color(0.285, 0.215, 0.18), "parts": [["sandalet", Color(0.3, 0.2, 0.15), Color(0.56, 0.42, 0.30)]]},
	"set_chunin": {"feet": "yalin", "name": "Konoha Chūnin Shōzoku", "slot": "set", "price": 600, "rank": 2, "village": "konoha", "desc": "$gear_navy_high_collared_shirt_trousers$",
		"stats": {"def": 14, "hp": 25, "speed": 0.03}, "c1": Color(0.12, 0.15, 0.3), "c2": Color(0.12, 0.15, 0.3),
		"parts": [["sandalet", Color(0.12, 0.15, 0.3), Color(0.92, 0.92, 0.9)]]},
	"set_jonin": {"feet": "yalin", "name": "Konoha Jōnin Shōzoku", "slot": "set", "price": 1200, "rank": 3, "village": "konoha", "desc": "$gear_fingerless_gloves_over_chunin_outfit$",
		"boost": {"katon": 0.10}, "resist": {"katon": 0.10}, "stats": {"def": 17, "hp": 30, "chakra": 25, "melee": 0.04}, "c1": Color(0.12, 0.15, 0.3), "c2": Color(0.12, 0.15, 0.3),
		"parts": [["sandalet", Color(0.12, 0.15, 0.3), Color(0.92, 0.92, 0.9)]]},
	"set_suna_chunin": {"feet": "yalin", "name": "Suna Chūnin Shōzoku", "slot": "set", "price": 600, "rank": 2, "village": "suna", "desc": "$gear_dark_shirt_trousers_brown_tactical$",
		"stats": {"def": 13, "hp": 30, "speed": 0.03}, "c1": Color(0.1, 0.1, 0.16), "c2": Color(0.1, 0.1, 0.16),
		"parts": [["sandalet", Color(0.08, 0.08, 0.1), Color(0.92, 0.92, 0.9)]]},
	"set_suna_jonin": {"feet": "yalin", "name": "Suna Jōnin Shōzoku", "slot": "set", "price": 1200, "rank": 3, "village": "suna", "desc": "$gear_suna_outfit_darker_vest_fingerless$",
		"boost": {"fuuton": 0.05, "doton": 0.05}, "resist": {"fuuton": 0.05, "doton": 0.05}, "stats": {"def": 16, "hp": 35, "chakra": 25, "melee": 0.04}, "c1": Color(0.1, 0.1, 0.16), "c2": Color(0.1, 0.1, 0.16),
		"parts": [["sandalet", Color(0.08, 0.08, 0.1), Color(0.92, 0.92, 0.9)]]},
	"set_kiri_chunin": {"feet": "yalin", "name": "Kiri Chūnin Shōzoku", "slot": "set", "price": 600, "rank": 2, "village": "kiri", "desc": "$gear_black_shirt_trousers_lilac_plated$",
		"stats": {"def": 14, "chakra": 25}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.08, 0.08, 0.1),
		"parts": [["sandalet", Color(0.08, 0.08, 0.1), Color(0.92, 0.92, 0.9)]]},
	"set_kiri_jonin": {"feet": "yalin", "name": "Kiri Jōnin Shōzoku", "slot": "set", "price": 1200, "rank": 3, "village": "kiri", "desc": "$gear_kiri_outfit_darker_vest_suiton$",
		"boost": {"suiton": 0.10}, "resist": {"suiton": 0.10}, "stats": {"def": 17, "chakra": 35, "hp": 20}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.08, 0.08, 0.1),
		"parts": [["sandalet", Color(0.08, 0.08, 0.1), Color(0.92, 0.92, 0.9)]]},
	"set_kumo_chunin": {"feet": "yalin", "name": "Kumo Chūnin Shōzoku", "slot": "set", "price": 600, "rank": 2, "village": "kumo", "desc": "$gear_navy_shirt_trousers_white_one$",
		"stats": {"def": 13, "melee": 0.06, "speed": 0.03}, "c1": Color(0.1, 0.12, 0.25), "c2": Color(0.1, 0.12, 0.25),
		"parts": [["sandalet", Color(0.08, 0.08, 0.1), Color(0.92, 0.92, 0.9)]]},
	"set_kumo_jonin": {"feet": "yalin", "name": "Kumo Jōnin Shōzoku", "slot": "set", "price": 1200, "rank": 3, "village": "kumo", "desc": "$gear_same_as_kumo_chunin_outfit$",
		"boost": {"fuuton": 0.05, "raiton": 0.05}, "resist": {"fuuton": 0.05, "raiton": 0.05}, "stats": {"def": 16, "melee": 0.08, "hp": 25}, "c1": Color(0.1, 0.12, 0.25), "c2": Color(0.1, 0.12, 0.25),
		"parts": [["sandalet", Color(0.08, 0.08, 0.1), Color(0.92, 0.92, 0.9)]]},
	"set_iwa_chunin": {"feet": "yalin", "name": "Iwa Chūnin Shōzoku", "slot": "set", "price": 600, "rank": 2, "village": "iwa", "desc": "$gear_one_sleeved_red_top_trousers$",
		"stats": {"def": 15, "hp": 30, "speed": -0.01}, "c1": Color(0.72, 0.16, 0.2), "c2": Color(0.72, 0.16, 0.2),
		"parts": [["sandalet", Color(0.08, 0.08, 0.1), Color(0.3, 0.3, 0.33)]]},
	"set_iwa_jonin": {"feet": "yalin", "name": "Iwa Jōnin Shōzoku", "slot": "set", "price": 1200, "rank": 3, "village": "iwa", "desc": "$gear_iwa_outfit_darker_vest_fingerless$",
		"boost": {"doton": 0.10}, "resist": {"doton": 0.10}, "stats": {"def": 18, "hp": 35, "chakra": 20}, "c1": Color(0.66, 0.14, 0.18), "c2": Color(0.66, 0.14, 0.18),
		"parts": [["sandalet", Color(0.08, 0.08, 0.1), Color(0.3, 0.3, 0.33)]]},
	"set_akatsuki": {"feet": "yalin", "name": "Akatsuki Shōzoku", "slot": "set", "price": 0, "rank": 3, "desc": "$gear_high_collared_black_cloak_with$",
		"stats": {"def": 12, "chakra": 30}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.8, 0.1, 0.12),
		"parts": [["sandalet", Color(0.4, 0.3, 0.45), Color(0.92, 0.92, 0.9)]]},
	"set_tabibito": {"feet": "yalin", "name": "Tabibito Shōzoku", "slot": "set", "price": 250, "rank": 0, "desc": "$gear_piped_tunic_wrapped_trousers_travel$",
		"stats": {"def": 6, "hp": 15, "speed": 0.04}, "c1": Color(0.55, 0.42, 0.3), "c2": Color(0.3, 0.22, 0.16),
		"parts": [["ayak_014", Color(0.3, 0.24, 0.18), Color(0.8, 0.75, 0.65)]]},
	"set_iryonin": {"feet": "yalin", "name": "Iryō-nin Shōzoku", "slot": "set", "price": 300, "rank": 1, "desc": "$gear_light_high_collared_shirt_ninja$",
		"stats": {"def": 6, "chakra": 30, "hp": 10}, "c1": Color(0.86, 0.84, 0.78), "c2": Color(0.65, 0.2, 0.2),
		"parts": [["sandalet", Color(0.2, 0.22, 0.28), Color(0.92, 0.92, 0.9)]]},
	"set_kenpo": {"feet": "yalin", "name": "Kenpō Dōgi", "slot": "set", "price": 280, "rank": 0, "desc": "$gear_white_fighting_gi_wide_legged$",
		"stats": {"def": 5, "melee": 0.07, "speed": 0.03}, "c1": Color(0.94, 0.93, 0.9), "c2": Color(0.2, 0.2, 0.22),
		"parts": [["tabi", Color(0.15, 0.15, 0.17), null]]},
	"set_kenshi": {"feet": "yalin", "name": "Kenshi Shōzoku", "slot": "set", "price": 400, "rank": 1, "desc": "$gear_kimono_top_obi_hakama_metal$",
		"stats": {"def": 8, "melee": 0.06, "hp": 15}, "c1": Color(0.2, 0.24, 0.36), "c2": Color(0.75, 0.7, 0.6),
		"parts": [["zori", Color(0.7, 0.6, 0.42), null]]},
	"set_joki": {"feet": "yalin", "name": "$gear_joki_yoroi_outfit$", "slot": "set", "price": 900, "rank": 2, "desc": "$gear_from_hans_clothing_red_segmented$",
		"stats": {"hp": 30, "speed": -0.02}, "c1": Color(0.45, 0.14, 0.16), "c2": Color(0.3, 0.3, 0.28),
		"parts": [["tabi", Color(0.14, 0.14, 0.16), null]]},
	"set_samurai": {"feet": "yalin", "name": "Samurai Yoroi", "slot": "set", "price": 700, "rank": 2, "desc": "$gear_chainmail_shirt_hakama_light_samurai$",
		"stats": {"def": 18, "hp": 30, "speed": -0.03}, "c1": Color(0.3, 0.3, 0.32), "c2": Color(0.2, 0.2, 0.22),
		"parts": [["tabi", Color(0.16, 0.17, 0.2), null]]},
	"set_sengoku": {"feet": "yalin", "name": "Sengoku Musha", "slot": "set", "price": 900, "rank": 3, "desc": "$gear_long_sleeved_shirt_crimson_hakama$",
		"stats": {"def": 20, "hp": 35, "melee": 0.04, "speed": -0.04}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.12, 0.12, 0.14),
		"parts": [["tabi", Color(0.12, 0.1, 0.1), null]]},
	"set_rengo": {"feet": "yalin", "name": "Shinobi Rengō Shōzoku", "slot": "set", "price": 1500, "rank": 2, "desc": "$gear_common_uniform_fourth_great_ninja$",
		"stats": {"def": 15, "hp": 30, "chakra": 20}, "c1": Color(0.11, 0.13, 0.21), "c2": Color(0.11, 0.13, 0.21),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_keimu": {"feet": "yalin", "name": "Keimu Butai Shōzoku", "slot": "set", "price": 900, "rank": 2, "clan": "uchiha", "village": "konoha", "desc": "$gear_konoha_military_police_uniform_high$",
		"stats": {"def": 13, "chakra": 20, "melee": 0.04}, "c1": Color(0.1, 0.12, 0.2), "c2": Color(0.1, 0.12, 0.2),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_oto": {"feet": "yalin", "name": "Oto Shōzoku", "slot": "set", "price": 420, "rank": 1, "desc": "$gear_otogakure_ninja_clothing_light_tunic_marked$",
		"stats": {"def": 7, "speed": 0.02, "chakra": 10}, "c1": Color(0.77, 0.62, 0.42), "c2": Color(0.77, 0.62, 0.42),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_aburame": {"feet": "yalin", "name": "Aburame Gaitō", "slot": "set", "price": 500, "rank": 0, "clan": "aburame", "desc": "$gear_aburame_clans_long_hooded_green$",
		"stats": {"def": 8, "chakra": 25}, "c1": Color(0.45, 0.52, 0.36), "c2": Color(0.45, 0.52, 0.36),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_shugonin": {"name": "Shugonin Jūnishi Shōzoku", "slot": "set", "price": 2400, "rank": 3, "village": "konoha", "desc": "$gear_twelve_guardian_ninja_land_fire$",
		"stats": {"def": 15, "chakra": 45}, "c1": Color(0.24, 0.24, 0.27), "c2": Color(0.24, 0.24, 0.27),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kaguya": {"feet": "yalin", "name": "Kaguya Shōzoku", "slot": "set", "price": 450, "rank": 1, "clan": "kaguya", "desc": "$gear_light_grey_kimono_kaguya_clan$",
		"stats": {"def": 8, "hp": 20, "melee": 0.05}, "c1": Color(0.72, 0.73, 0.78), "c2": Color(0.72, 0.73, 0.78),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_oto_yonin": {"feet": "yalin", "name": "Oto no Yonin Shōzoku", "slot": "set", "price": 1300, "rank": 2, "desc": "$gear_outfit_otogakures_elite_four_light$",
		"stats": {"def": 12, "speed": 0.03, "chakra": 25}, "c1": Color(0.77, 0.71, 0.59), "c2": Color(0.77, 0.71, 0.59),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_taki": {"feet": "yalin", "name": "Taki Shōzoku", "slot": "set", "price": 520, "rank": 1, "desc": "$gear_sea_blue_outfit_takigakure_ninja$",
		"stats": {"def": 8, "hp": 20, "speed": 0.02}, "c1": Color(0.2, 0.45, 0.47), "c2": Color(0.2, 0.45, 0.47),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_uzushio": {"feet": "yalin", "name": "Uzushio Yoroi", "slot": "set", "price": 1100, "rank": 1, "clan": "uzumaki", "desc": "$gear_uzumaki_clans_old_battle_armour$",
		"stats": {"def": 14, "hp": 35, "chakra": 20}, "c1": Color(0.2, 0.15, 0.13), "c2": Color(0.2, 0.15, 0.13),
		"parts": [["zori", Color(0.2, 0.16, 0.12), Color(0.6, 0.15, 0.13)]]},
	"set_jinmon": {"feet": "yalin", "name": "Jinmon Butai Shōzoku", "slot": "set", "price": 2200, "rank": 3, "village": "konoha", "desc": "$gear_konoha_interrogation_torture_force_grey$",
		"stats": {"def": 16, "chakra": 30, "hp": 25}, "c1": Color(0.3, 0.31, 0.36), "c2": Color(0.3, 0.31, 0.36),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kusa": {"feet": "yalin", "name": "Kusa Shōzoku", "slot": "set", "price": 520, "rank": 2, "desc": "$gear_grass_green_vested_uniform_kusagakure$",
		"stats": {"def": 11, "hp": 20, "chakra": 15}, "c1": Color(0.17, 0.22, 0.15), "c2": Color(0.17, 0.22, 0.15),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kusa_jonin": {"feet": "yalin", "name": "$gear_kusa_jonin_uniform$", "slot": "set", "price": 1200, "rank": 3, "village": "kusa", "desc": "$gear_dark_olive_kimono_jacket_thick$",
		"stats": {"def": 18, "hp": 35, "chakra": 20}, "c1": Color(0.3, 0.33, 0.25), "c2": Color(0.9, 0.89, 0.84),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kusa_osa": {"feet": "yalin", "name": "Kusa no Osa Haori", "slot": "set", "price": 3200, "rank": 4, "village": "kusa", "desc": "$gear_dark_green_haori_kusagakures_leader$",
		"stats": {"def": 20, "hp": 40, "chakra": 40}, "c1": Color(0.18, 0.29, 0.17), "c2": Color(0.92, 0.91, 0.86),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_ame_jonin": {"feet": "yalin", "name": "$gear_ame_jonin_uniform$", "slot": "set", "price": 1200, "rank": 3, "village": "ame", "desc": "$gear_calf_length_grey_green_cloak$",
		"stats": {"def": 18, "hp": 35, "chakra": 20}, "c1": Color(0.36, 0.4, 0.35), "c2": Color(0.72, 0.67, 0.54),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_ame_osa": {"feet": "yalin", "name": "$gear_ame_no_osa_coat$", "slot": "set", "price": 3200, "rank": 4, "village": "ame", "desc": "$gear_high_collared_dark_coat_amegakures$",
		"stats": {"def": 20, "hp": 40, "chakra": 40}, "c1": Color(0.17, 0.19, 0.22), "c2": Color(0.79, 0.8, 0.82),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_taki_jonin": {"feet": "yalin", "name": "$gear_taki_jonin_uniform$", "slot": "set", "price": 1200, "rank": 3, "village": "taki", "desc": "$gear_open_grey_olive_jacket_dark$",
		"stats": {"def": 18, "hp": 35, "chakra": 20}, "c1": Color(0.44, 0.45, 0.4), "c2": Color(0.27, 0.29, 0.23),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_taki_osa": {"feet": "yalin", "name": "Taki no Osa Haori", "slot": "set", "price": 3200, "rank": 4, "village": "taki", "desc": "$gear_hooded_maroon_haori_takigakures_leader$",
		"stats": {"def": 20, "hp": 40, "chakra": 40}, "c1": Color(0.48, 0.15, 0.13), "c2": Color(0.85, 0.84, 0.63),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_oto_jonin": {"feet": "yalin", "name": "$gear_oto_jonin_uniform$", "slot": "set", "price": 1200, "rank": 3, "village": "oto", "desc": "$gear_open_sided_grey_lilac_tabard$",
		"stats": {"def": 18, "hp": 35, "chakra": 20}, "c1": Color(0.62, 0.6, 0.66), "c2": Color(0.11, 0.11, 0.13),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_oto_osa": {"feet": "yalin", "name": "$gear_oto_no_osa_robe$", "slot": "set", "price": 3200, "rank": 4, "village": "oto", "desc": "$gear_ankle_length_hooded_dark_robe$",
		"stats": {"def": 20, "hp": 40, "chakra": 40}, "c1": Color(0.16, 0.13, 0.19), "c2": Color(0.77, 0.74, 0.81),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_yu_jonin": {"feet": "yalin", "name": "Yu Jōnin Happi", "slot": "set", "price": 1200, "rank": 3, "village": "yu", "desc": "$gear_navy_happi_coat_yugakures_jonin$",
		"stats": {"def": 18, "hp": 35, "chakra": 20}, "c1": Color(0.15, 0.19, 0.31), "c2": Color(0.33, 0.34, 0.36),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_yu_osa": {"feet": "yalin", "name": "Yu no Osa Haori", "slot": "set", "price": 3200, "rank": 4, "village": "yu", "desc": "$gear_outfit_yugakures_leader_long_tea_brown$",
		"stats": {"def": 20, "hp": 40, "chakra": 40}, "c1": Color(0.42, 0.29, 0.19), "c2": Color(0.13, 0.2, 0.35),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_shimo_jonin": {"feet": "yalin", "name": "$gear_shimo_jonin_uniform$", "slot": "set", "price": 1200, "rank": 3, "village": "shimo", "desc": "$gear_fur_collared_quilted_grey_blue$",
		"stats": {"def": 18, "hp": 35, "chakra": 20}, "c1": Color(0.35, 0.42, 0.49), "c2": Color(0.12, 0.14, 0.19),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_shimo_osa": {"feet": "yalin", "name": "$gear_shimo_no_osa_coat$", "slot": "set", "price": 3200, "rank": 4, "village": "shimo", "desc": "$gear_shimogakures_leaders_silver_kaftan_fur$",
		"stats": {"def": 20, "hp": 40, "chakra": 40}, "c1": Color(0.12, 0.17, 0.27), "c2": Color(0.83, 0.85, 0.88),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_tani_jonin": {"feet": "yalin", "name": "$gear_tani_jonin_uniform$", "slot": "set", "price": 1200, "rank": 3, "village": "tani", "desc": "$gear_side_slit_ochre_long_vest$",
		"stats": {"def": 18, "hp": 35, "chakra": 20}, "c1": Color(0.66, 0.51, 0.31), "c2": Color(0.23, 0.17, 0.12),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_tani_osa": {"feet": "yalin", "name": "Tani no Osa Kaftan", "slot": "set", "price": 3200, "rank": 4, "village": "tani", "desc": "$gear_tanigakures_leaders_heavy_brown_kaftan$",
		"stats": {"def": 20, "hp": 40, "chakra": 40}, "c1": Color(0.29, 0.19, 0.13), "c2": Color(0.69, 0.54, 0.32),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_heimin_m": {"feet": "yalin", "name": "Heimin Kosode", "slot": "set", "price": 120, "rank": 0, "civ": true, "desc": "$gear_hip_length_kosode_village_men$",
		"stats": {"hp": 5}, "c1": Color(0.31, 0.38, 0.47), "c2": Color(0.22, 0.21, 0.18),
		"parts": [["sandalet", Color(0.45, 0.34, 0.22), Color(0.85, 0.82, 0.74)]]},
	"set_heimin_f": {"feet": "yalin", "name": "Heimin Kimono", "slot": "set", "price": 160, "rank": 0, "sex": "f", "civ": true, "desc": "$gear_moss_green_calf_length_kimono_worn$",
		"stats": {"hp": 5}, "c1": Color(0.54, 0.29, 0.35), "c2": Color(0.85, 0.70, 0.35),
		"parts": [["sandalet", Color(0.45, 0.34, 0.22), Color(0.85, 0.82, 0.74)]]},
	"set_shonin": {"feet": "yalin", "name": "Shōnin Shōzoku", "slot": "set", "price": 220, "rank": 0, "civ": true, "desc": "$gear_merchants_mustard_kosode_brick_red_apron$",
		"stats": {"hp": 5}, "c1": Color(0.35, 0.31, 0.25), "c2": Color(0.16, 0.21, 0.31),
		"parts": [["sandalet", Color(0.45, 0.34, 0.22), Color(0.85, 0.82, 0.74)]]},
	"set_hyakusho": {"feet": "yalin", "name": "Hyakushō Noragi", "slot": "set", "price": 100, "rank": 0, "civ": true, "desc": "$gear_farmers_short_sleeved_work_top_raw$",
		"stats": {"hp": 5}, "c1": Color(0.42, 0.45, 0.35), "c2": Color(0.29, 0.27, 0.22),
		"parts": [["sandalet", Color(0.45, 0.34, 0.22), Color(0.85, 0.82, 0.74)]]},
	"set_rodosha": {"feet": "yalin", "name": "Rōdōsha Happi", "slot": "set", "price": 140, "rank": 0, "civ": true, "desc": "$gear_workers_open_brick_red_happi_black$",
		"stats": {"hp": 5}, "c1": Color(0.18, 0.23, 0.36), "c2": Color(0.15, 0.15, 0.16),
		"parts": [["sandalet", Color(0.45, 0.34, 0.22), Color(0.85, 0.82, 0.74)]]},
	"set_kodomo": {"feet": "yalin", "name": "Kodomo Kosode", "slot": "set", "price": 80, "rank": 0, "civ": true, "desc": "$gear_childs_short_sleeved_sea_green_kosode$",
		"stats": {"hp": 5}, "c1": Color(0.76, 0.42, 0.23), "c2": Color(0.24, 0.26, 0.31),
		"parts": [["sandalet", Color(0.45, 0.34, 0.22), Color(0.85, 0.82, 0.74)]]},
	"set_rojin": {"feet": "yalin", "name": "Rōjin Kimono", "slot": "set", "price": 180, "rank": 0, "civ": true, "desc": "$gear_calf_length_slate_grey_kimono_elderly$",
		"stats": {"hp": 5}, "c1": Color(0.29, 0.27, 0.25), "c2": Color(0.16, 0.16, 0.15),
		"parts": [["sandalet", Color(0.45, 0.34, 0.22), Color(0.85, 0.82, 0.74)]]},
	"set_kizoku": {"feet": "yalin", "name": "Kizoku Shōzoku", "slot": "set", "price": 900, "rank": 0, "civ": true, "desc": "$gear_nobles_pine_green_silk_kimono_copper$",
		"stats": {"hp": 5}, "c1": Color(0.29, 0.16, 0.35), "c2": Color(0.12, 0.14, 0.21),
		"parts": [["sandalet", Color(0.45, 0.34, 0.22), Color(0.85, 0.82, 0.74)]]},
	"set_yu": {"feet": "yalin", "name": "Yu Shōzoku", "slot": "set", "price": 520, "rank": 2, "desc": "$gear_warm_red_vested_uniform_yugakure$",
		"stats": {"def": 11, "hp": 20, "chakra": 15}, "c1": Color(0.24, 0.17, 0.15), "c2": Color(0.24, 0.17, 0.15),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_shimo": {"feet": "yalin", "name": "Shimo Shōzoku", "slot": "set", "price": 520, "rank": 2, "desc": "$gear_cold_grey_blue_vested_uniform$",
		"stats": {"def": 11, "hp": 20, "chakra": 15}, "c1": Color(0.2, 0.24, 0.3), "c2": Color(0.2, 0.24, 0.3),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_tani": {"feet": "yalin", "name": "Tani Shōzoku", "slot": "set", "price": 520, "rank": 2, "desc": "$gear_earth_coloured_vested_uniform_tanigakure$",
		"stats": {"def": 11, "hp": 20, "chakra": 15}, "c1": Color(0.23, 0.2, 0.17), "c2": Color(0.23, 0.2, 0.17),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_yamanaka": {"feet": "yalin", "name": "Yamanaka Shōzoku", "slot": "set", "price": 1100, "rank": 1, "clan": "yamanaka", "desc": "$gear_sleeveless_long_red_top_yamanaka$",
		"stats": {"def": 10, "chakra": 35}, "c1": Color(0.12, 0.14, 0.24), "c2": Color(0.12, 0.14, 0.24),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kurama": {"feet": "yalin", "name": "Kurama Shōzoku", "slot": "set", "price": 800, "rank": 0, "clan": "kurama", "desc": "$gear_light_grey_kimono_kurama_clan$",
		"stats": {"def": 6, "chakra": 40}, "c1": Color(0.68, 0.71, 0.76), "c2": Color(0.68, 0.71, 0.76),
		"parts": [["tabi", Color(0.92, 0.92, 0.9), null]]},
	"set_chinoike": {"feet": "yalin", "name": "Chinoike Shōzoku", "slot": "set", "price": 750, "rank": 1, "clan": "chinoike", "desc": "$gear_chinoike_clans_grey_travelling_clothes$",
		"stats": {"def": 8, "chakra": 25, "speed": 0.02}, "c1": Color(0.44, 0.45, 0.47), "c2": Color(0.44, 0.45, 0.47),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_iburi": {"feet": "yalin", "name": "Iburi Shōzoku", "slot": "set", "price": 350, "rank": 0, "clan": "iburi", "desc": "$gear_iburi_clans_patched_plain_peasant$",
		"stats": {"def": 4, "hp": 15, "speed": 0.03}, "c1": Color(0.45, 0.37, 0.27), "c2": Color(0.45, 0.37, 0.27),
		"parts": [["zori", Color(0.3, 0.24, 0.16), Color(0.5, 0.42, 0.3)]]},
	"set_funato": {"feet": "yalin", "name": "Funato Shōzoku", "slot": "set", "price": 800, "rank": 1, "clan": "funato", "desc": "$gear_white_robe_with_blue_piping$",
		"stats": {"def": 8, "chakra": 25, "hp": 15}, "c1": Color(0.86, 0.87, 0.88), "c2": Color(0.86, 0.87, 0.88),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_hagoromo": {"feet": "yalin", "name": "Yotabi Shōzoku", "slot": "set", "price": 800, "rank": 1, "clan": "hagoromo", "desc": "$gear_coat_night_travellers_night_violet_fading$",
		"stats": {"def": 7, "chakra": 30}, "c1": Color(0.2, 0.2, 0.24), "c2": Color(0.2, 0.2, 0.24),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_oinin": {"feet": "yalin", "name": "Oinin Shōzoku", "slot": "set", "price": 1700, "rank": 3, "village": "kiri", "desc": "$gear_dark_kimono_kirigakure_hunter_nin$",
		"stats": {"def": 12, "speed": 0.04, "chakra": 20}, "c1": Color(0.3, 0.31, 0.27), "c2": Color(0.3, 0.31, 0.27),
		"parts": [["zori", Color(0.2, 0.16, 0.12), Color(0.5, 0.42, 0.3)]]},
	"set_konoha_eski": {"feet": "yalin", "name": "Kyū Konoha Shōzoku", "slot": "set", "price": 900, "rank": 2, "village": "konoha", "desc": "$gear_light_khaki_vest_konohas_old$",
		"stats": {"def": 12, "hp": 25, "chakra": 15}, "c1": Color(0.12, 0.14, 0.24), "c2": Color(0.12, 0.14, 0.24),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_iwa_eski": {"feet": "yalin", "name": "Kyū Iwa Shōzoku", "slot": "set", "price": 900, "rank": 2, "village": "iwa", "desc": "$gear_iwagakures_old_war_vest_grey$",
		"stats": {"def": 13, "hp": 30}, "c1": Color(0.25, 0.22, 0.2), "c2": Color(0.25, 0.22, 0.2),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_sansho": {"feet": "yalin", "name": "Sanshō Yoroi", "slot": "set", "price": 2600, "rank": 3, "village": "ame", "desc": "$gear_grey_clothes_land_rains_old$",
		"stats": {"def": 17, "hp": 45, "chakra": 20}, "c1": Color(0.42, 0.42, 0.42), "c2": Color(0.42, 0.42, 0.42),
		"parts": [["deri_cizme", Color(0.3, 0.26, 0.22), null]]},
	"set_kumo_uta": {"feet": "yalin", "name": "Raiun Shōzoku", "slot": "set", "price": 1900, "rank": 3, "village": "kumo", "desc": "$gear_sleeveless_top_kumos_flashy_warriors$",
		"stats": {"def": 13, "hp": 35, "melee": 0.06}, "c1": Color(0.33, 0.36, 0.27), "c2": Color(0.33, 0.36, 0.27),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kumo_kenshi": {"feet": "yalin", "name": "Kumo Kenshi Shōzoku", "slot": "set", "price": 1300, "rank": 2, "village": "kumo", "desc": "$gear_sleeveless_dark_top_kumo_swordsmen$",
		"stats": {"def": 11, "speed": 0.03, "melee": 0.05}, "c1": Color(0.2, 0.2, 0.22), "c2": Color(0.2, 0.2, 0.22),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kumo_kunoichi": {"feet": "yalin", "name": "Kumo Kunoichi Shōzoku", "slot": "set", "price": 1100, "rank": 2, "village": "kumo", "sex": "f", "desc": "$gear_short_grey_dress_kumo_kunoichi$",
		"stats": {"def": 9, "speed": 0.04, "chakra": 20}, "c1": Color(0.5, 0.5, 0.53), "c2": Color(0.5, 0.5, 0.53),
		"parts": [["deri_cizme", Color(0.3, 0.3, 0.33), null]]},
	"set_aogiri": {"feet": "yalin", "name": "Aogiri Gaitō", "slot": "set", "price": 2100, "rank": 3, "village": "kiri", "desc": "$gear_long_sea_green_coat_kiri$",
		"stats": {"def": 13, "chakra": 40}, "c1": Color(0.1, 0.3, 0.33), "c2": Color(0.1, 0.3, 0.33),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_iwa_kunoichi": {"feet": "yalin", "name": "Iwa Kunoichi Shōzoku", "slot": "set", "price": 1000, "rank": 2, "village": "iwa", "sex": "f", "desc": "$gear_brown_vest_iwa_kunoichi_red$",
		"stats": {"def": 10, "hp": 20, "speed": 0.03}, "c1": Color(0.55, 0.2, 0.17), "c2": Color(0.55, 0.2, 0.17),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kuro_iryo": {"feet": "yalin", "name": "Yakusō Kimono", "slot": "set", "price": 900, "rank": 1, "sex": "f", "desc": "$gear_field_medics_outfit_plain_black_kimono$",
		"stats": {"def": 6, "chakra": 35, "hp": 15}, "c1": Color(0.09, 0.09, 0.11), "c2": Color(0.09, 0.09, 0.11),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_uzumaki_haha": {"feet": "yalin", "name": "Uzumaki Kateigi", "slot": "set", "price": 500, "rank": 0, "clan": "uzumaki", "sex": "f", "desc": "$gear_home_clothes_uzumaki_women_long$",
		"stats": {"hp": 25, "chakra": 25}, "c1": Color(0.9, 0.87, 0.76), "c2": Color(0.9, 0.87, 0.76),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_tetsu_sho": {"feet": "yalin", "name": "Tetsu Shōgun Yoroi", "slot": "set", "price": 2600, "rank": 3, "desc": "$gear_dark_green_armour_land_iron$",
		"stats": {"def": 18, "hp": 40, "melee": 0.05}, "c1": Color(0.16, 0.26, 0.2), "c2": Color(0.16, 0.26, 0.2),
		"parts": [["zori", Color(0.2, 0.16, 0.12), Color(0.6, 0.15, 0.13)]]},
	"set_taka_kunoichi": {"feet": "yalin", "name": "Hayabusa Shōzoku", "slot": "set", "price": 1000, "rank": 1, "sex": "f", "desc": "$gear_falconer_trackers_outfit_plain_moss_green$",
		"stats": {"def": 8, "chakra": 30}, "c1": Color(0.62, 0.54, 0.72), "c2": Color(0.62, 0.54, 0.72),
		"parts": [["deri_cizme", Color(0.16, 0.15, 0.15), null]]},
	"set_taka_kenshi": {"feet": "yalin", "name": "Mizukiri Shōzoku", "slot": "set", "price": 1000, "rank": 1, "clan": "hozuki", "desc": "$gear_sleeveless_purple_top_hozuki_swordsmen$",
		"stats": {"def": 8, "speed": 0.03, "melee": 0.05}, "c1": Color(0.5, 0.34, 0.62), "c2": Color(0.5, 0.34, 0.62),
		"parts": [["sandalet", Color(0.42, 0.32, 0.2), Color(0.92, 0.92, 0.9)]]},
	"set_nidaime_koromo": {"feet": "yalin", "name": "Oboro Koromo", "slot": "set", "price": 2300, "rank": 3, "village": "kiri", "desc": "$gear_striped_grey_robe_kiri_elders$",
		"stats": {"def": 12, "chakra": 50}, "c1": Color(0.62, 0.63, 0.66), "c2": Color(0.62, 0.63, 0.66),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_uzushio_hime": {"feet": "yalin", "name": "Uzushio Hime Kimono", "slot": "set", "price": 1400, "rank": 1, "clan": "uzumaki", "sex": "f", "desc": "$gear_white_kimono_uzumaki_ladies_sea$",
		"stats": {"def": 7, "chakra": 45}, "c1": Color(0.92, 0.91, 0.87), "c2": Color(0.92, 0.91, 0.87),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kumo_kyodai": {"feet": "yalin", "name": "Kinrai Shōzoku", "slot": "set", "price": 1900, "rank": 3, "village": "kumo", "desc": "$gear_white_top_purple_collar_hakama$",
		"stats": {"def": 14, "hp": 35, "chakra": 25}, "c1": Color(0.9, 0.9, 0.88), "c2": Color(0.9, 0.9, 0.88),
		"parts": [["zori", Color(0.2, 0.16, 0.12), Color(0.4, 0.3, 0.6)]]},
	"set_kiri_kenshi": {"feet": "yalin", "name": "Kiri Kenshi Shōzoku", "slot": "set", "price": 1300, "rank": 2, "village": "kiri", "desc": "$gear_sleeveless_black_top_kiri_swordsmen$",
		"stats": {"def": 10, "speed": 0.03, "melee": 0.05}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.12, 0.12, 0.14),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kurosuki": {"feet": "yalin", "name": "Kurokumo Shōzoku", "slot": "set", "price": 850, "rank": 1, "clan": "kurosuki", "desc": "$gear_storm_navy_vest_short_front_two$",
		"stats": {"def": 9, "hp": 20, "chakra": 20}, "c1": Color(0.82, 0.81, 0.78), "c2": Color(0.82, 0.81, 0.78),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kiri_kunoichi": {"feet": "yalin", "name": "Kiri Kunoichi Shōzoku", "slot": "set", "price": 1200, "rank": 2, "village": "kiri", "sex": "f", "desc": "$gear_vertically_striped_olive_tunic_kiri$",
		"stats": {"def": 9, "speed": 0.04, "melee": 0.04}, "c1": Color(0.42, 0.38, 0.22), "c2": Color(0.42, 0.38, 0.22),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kiri_atki": {"feet": "yalin", "name": "Kiri Atki Shōzoku", "slot": "set", "price": 1500, "rank": 3, "village": "kiri", "desc": "$gear_plain_light_top_thick_scarf$",
		"stats": {"def": 11, "chakra": 35, "hp": 20}, "c1": Color(0.5, 0.54, 0.6), "c2": Color(0.5, 0.54, 0.6),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_suna_rojo": {"feet": "yalin", "name": "Suna Rōjo Shōzoku", "slot": "set", "price": 1500, "rank": 3, "village": "suna", "sex": "f", "desc": "$gear_long_grey_clothes_sunas_elder$",
		"stats": {"def": 9, "chakra": 45}, "c1": Color(0.55, 0.5, 0.58), "c2": Color(0.55, 0.5, 0.58),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_shakunetsu": {"feet": "yalin", "name": "Shakunetsu Shōzoku", "slot": "set", "price": 1200, "rank": 2, "village": "suna", "sex": "f", "desc": "$gear_scorching_sand_kunoichis_outfit_dark_halter$",
		"stats": {"def": 9, "chakra": 30, "speed": 0.03}, "c1": Color(0.14, 0.14, 0.17), "c2": Color(0.14, 0.14, 0.17),
		"parts": [["deri_cizme", Color(0.16, 0.16, 0.18), null]]},
	"set_yogan": {"feet": "yalin", "name": "Yōgan Shōzoku", "slot": "set", "price": 1800, "rank": 3, "village": "iwa", "desc": "$gear_lilac_clothes_lava_masters_dark$",
		"stats": {"def": 15, "hp": 35, "melee": 0.04}, "c1": Color(0.6, 0.2, 0.42), "c2": Color(0.6, 0.2, 0.42),
		"parts": [["deri_cizme", Color(0.3, 0.24, 0.16), null]]},
	"set_awa": {"feet": "yalin", "name": "Awa Kimono", "slot": "set", "price": 1100, "rank": 1, "desc": "$gear_long_light_blue_clothes_wandering$",
		"stats": {"def": 6, "chakra": 40, "speed": 0.02}, "c1": Color(0.68, 0.78, 0.88), "c2": Color(0.68, 0.78, 0.88),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_nanao": {"feet": "yalin", "name": "Takigasumi Shōzoku", "slot": "set", "price": 800, "rank": 1, "village": "taki", "sex": "f", "desc": "$gear_light_wear_waterfall_kunoichi_water_green$",
		"stats": {"def": 6, "speed": 0.05, "chakra": 15}, "c1": Color(0.612, 0.769, 0.682), "c2": Color(0.122, 0.310, 0.298),
		"parts": [["sandalet", Color(0.271, 0.180, 0.133), Color(0.557, 0.416, 0.294)]]},
	"set_nekomata": {"feet": "yalin", "name": "Nekomata Shōzoku", "slot": "set", "price": 1200, "rank": 2, "village": "kumo", "sex": "f", "desc": "$gear_dark_purple_collared_top_olive$",
		"stats": {"def": 10, "speed": 0.03, "melee": 0.04}, "c1": Color(0.2, 0.18, 0.3), "c2": Color(0.2, 0.18, 0.3),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_genso": {"feet": "yalin", "name": "Genso Shōzoku", "slot": "set", "price": 1400, "rank": 2, "sex": "f", "desc": "$gear_dress_bandages_worn_by_genjutsu$",
		"stats": {"def": 7, "chakra": 40}, "c1": Color(0.92, 0.92, 0.9), "c2": Color(0.92, 0.92, 0.9),
		"parts": [["sandalet", Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9)]]},
	"set_kage_no": {"feet": "yalin", "name": "Kage no Shinobi", "slot": "set", "price": 450, "rank": 1, "desc": "$gear_shadow_ninja_top_black_tactical$",
		"stats": {"def": 7, "speed": 0.06}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.18, 0.18, 0.2),
		"parts": [["siyah_tabi", Color(0.08, 0.08, 0.1), null]]},
	"set_ame": {"feet": "yalin", "name": "Ame Shōzoku", "slot": "set", "price": 500, "rank": 2, "desc": "$gear_grey_long_sleeved_shirt_trousers$",
		"stats": {"def": 12, "hp": 20, "chakra": 15}, "c1": Color(0.32, 0.34, 0.38), "c2": Color(0.32, 0.34, 0.38),
		"parts": [["ayak_014", Color(0.22, 0.22, 0.25), Color(0.6, 0.6, 0.62)]]},
	"set_ne": {"feet": "yalin", "name": "Ne Shōzoku", "slot": "set", "price": 850, "rank": 3, "desc": "$gear_black_shirt_trousers_root_unit$",
		"stats": {"def": 15, "speed": 0.05, "melee": 0.04}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.1, 0.1, 0.12),
		"parts": [["sandalet", Color(0.08, 0.08, 0.1), Color(0.9, 0.9, 0.88)]]},
	"set_soryo": {"feet": "yalin", "name": "Sōryo Shōzoku", "slot": "set", "price": 350, "rank": 1, "desc": "$gear_monks_top_loose_trousers_kesa$",
		"stats": {"def": 7, "chakra": 35, "hp": 10}, "c1": Color(0.85, 0.82, 0.72), "c2": Color(0.6, 0.4, 0.2),
		"parts": [["zori", Color(0.7, 0.6, 0.42), null]]},
	"set_ronin": {"feet": "yalin", "name": "Rōnin Shōzoku", "slot": "set", "price": 200, "rank": 0, "desc": "$gear_patched_shirt_trousers_torn_travelling$",
		"stats": {"def": 6, "melee": 0.05, "hp": 10}, "c1": Color(0.4, 0.36, 0.3), "c2": Color(0.3, 0.26, 0.2),
		"parts": [["ayak_014", Color(0.3, 0.24, 0.18), Color(0.75, 0.7, 0.6)]]},
	"set_yuki_tabi": {"feet": "yalin", "name": "Yuki Tabi Shōzoku", "slot": "set", "price": 450, "rank": 1, "desc": "$gear_leather_jacket_wrapped_trousers_night$",
		"stats": {"def": 10, "hp": 30, "speed": -0.01}, "c1": Color(0.36, 0.26, 0.2), "c2": Color(0.8, 0.78, 0.74),
		"parts": [["ayak_010", Color(0.4, 0.32, 0.26), Color(0.9, 0.9, 0.88)]]},
	"set_matsuri": {"feet": "yalin", "name": "Matsuri Yukata", "slot": "set", "price": 150, "rank": 0, "desc": "$gear_striped_yukata_straw_zori_for$",
		"stats": {"def": 2, "chakra": 10, "speed": 0.02}, "c1": Color(0.28, 0.36, 0.62), "c2": Color(0.9, 0.86, 0.78),
		"parts": [["zori", Color(0.7, 0.6, 0.42), null]]},
	"set_goken": {"feet": "yalin", "name": "Gōken Shōzoku", "slot": "set", "price": 50, "rank": 0, "agirlik": true, "desc": "$gear_green_sleeveless_jumpsuit_wrapped_forearms$",
		"stats": {"def": 3, "melee": 0.03}, "c1": Color(0.16, 0.36, 0.2), "c2": Color(0.16, 0.36, 0.2),
		"parts": [["sandalet", Color(0.18, 0.2, 0.3), Color(0.92, 0.92, 0.9)]]},
	"set_kurenai_kenpo": {"feet": "yalin", "name": "Akai Kenpō Shōzoku", "slot": "set", "price": 380, "rank": 1, "desc": "$gear_crimson_fighting_jacket_black_tactical$",
		"stats": {"def": 7, "melee": 0.06, "speed": 0.03}, "c1": Color(0.7, 0.14, 0.14), "c2": Color(0.12, 0.12, 0.14),
		"parts": [["ayak_005", Color(0.18, 0.15, 0.14), Color(0.6, 0.55, 0.5)]]},
	"set_sennin_shugyo": {"feet": "yalin", "name": "Sennin Shugyō Shōzoku", "slot": "set", "price": 950, "rank": 3, "desc": "$gear_long_sleeved_shirt_ninja_trousers$",
		"stats": {"def": 12, "chakra": 45, "hp": 25}, "c1": Color(0.85, 0.48, 0.15), "c2": Color(0.12, 0.12, 0.14),
		"parts": [["sandalet", Color(0.12, 0.12, 0.14), Color(0.92, 0.92, 0.9)]]},
	"set_kage": {"feet": "yalin", "name": "Kage Shōzoku", "slot": "set", "price": 0, "rank": 6, "desc": "$gear_white_robe_village_leader$",
		"stats": {"def": 16, "chakra": 50, "hp": 30}, "c1": Color(0.95, 0.95, 0.92), "c2": Color(0.8, 0.2, 0.15),
		"parts": [["sandalet", Color(0.12, 0.12, 0.14), Color(0.92, 0.92, 0.9)]]},
	"set_hokage": {"feet": "yalin", "name": "Hokage Shōzoku", "slot": "set", "price": 4000, "rank": 6, "desc": "$gear_ceremonial_garb_land_fires_leader$",
		"stats": {"def": 16, "chakra": 50, "hp": 30}, "c1": Color(0.95, 0.95, 0.92), "c2": Color(0.80, 0.14, 0.12),
		"parts": [["zori", Color(0.25, 0.2, 0.16), Color(0.92, 0.92, 0.9)]]},
	"set_kazekage": {"feet": "yalin", "name": "Kazekage Shōzoku", "slot": "set", "price": 4000, "rank": 6, "desc": "$gear_ceremonial_garb_land_winds_leader$",
		"stats": {"def": 16, "chakra": 50, "hp": 30}, "c1": Color(0.95, 0.95, 0.92), "c2": Color(0.16, 0.45, 0.38),
		"parts": [["zori", Color(0.25, 0.2, 0.16), Color(0.92, 0.92, 0.9)]]},
	"set_mizukage": {"feet": "yalin", "name": "Mizukage Shōzoku", "slot": "set", "price": 4000, "rank": 6, "desc": "$gear_ceremonial_garb_land_waters_leader$",
		"stats": {"def": 16, "chakra": 50, "hp": 30}, "c1": Color(0.95, 0.95, 0.92), "c2": Color(0.18, 0.38, 0.75),
		"parts": [["zori", Color(0.25, 0.2, 0.16), Color(0.92, 0.92, 0.9)]]},
	"set_raikage": {"feet": "yalin", "name": "Raikage Shōzoku", "slot": "set", "price": 4000, "rank": 6, "desc": "$gear_clothing_land_lightnings_leader_short$",
		"stats": {"def": 16, "chakra": 50, "hp": 30}, "c1": Color(0.95, 0.95, 0.92), "c2": Color(0.95, 0.78, 0.16),
		"parts": [["zori", Color(0.25, 0.2, 0.16), Color(0.92, 0.92, 0.9)]]},
	"set_tsuchikage": {"feet": "yalin", "name": "Tsuchikage Shōzoku", "slot": "set", "price": 4000, "rank": 6, "desc": "$gear_ceremonial_garb_land_earths_leader$",
		"stats": {"def": 16, "chakra": 50, "hp": 30}, "c1": Color(0.95, 0.95, 0.92), "c2": Color(0.50, 0.30, 0.20),
		"parts": [["zori", Color(0.25, 0.2, 0.16), Color(0.92, 0.92, 0.9)]]},
	"set_anbu_konoha": {"feet": "yalin", "name": "$gear_anbu_shozoku_night$", "slot": "set", "price": 3200, "rank": 4, "desc": "$gear_anbus_classic_night_outfit_sleeveless$",
		"stats": {"def": 18, "speed": 0.05, "melee": 0.05}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.82, 0.82, 0.8),
		"parts": [["tabi", Color(0.1, 0.1, 0.12), null]]},
	"set_anbu_kaptan": {"feet": "yalin", "name": "$gear_anbu_shozoku_captain$", "slot": "set", "price": 3800, "rank": 4, "desc": "$gear_anbu_squad_captains_outfit_dark$",
		"stats": {"def": 20, "speed": 0.04, "chakra": 30}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.85, 0.85, 0.82),
		"parts": [["sandalet", Color(0.12, 0.12, 0.14), Color(0.92, 0.92, 0.9)]]},
	"set_anbu_yami": {"feet": "yalin", "name": "ANBU Shōzoku: Yami", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_sleeveless_black_turtleneck_plain_grey$",
		"stats": {"def": 18, "speed": 0.06, "melee": 0.05}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.08, 0.08, 0.1),
		"parts": [["anbu_ayak_diz", Color(0.08, 0.08, 0.1), Color(0.93, 0.93, 0.92)]]},
	"set_anbu_kasumi": {"feet": "yalin", "name": "ANBU Shōzoku: Kasumi", "slot": "set", "price": 3600, "rank": 4, "desc": "$gear_dark_purple_sleeveless_top_grey$",
		"stats": {"def": 17, "speed": 0.07, "chakra": 25}, "c1": Color(0.13, 0.11, 0.18), "c2": Color(0.16, 0.14, 0.22),
		"parts": [["anbu_ayak_bant", Color(0.14, 0.12, 0.2), Color(0.93, 0.93, 0.92)]]},
	"set_anbu_wakate": {"feet": "yalin", "name": "ANBU Shōzoku: Wakate", "slot": "set", "price": 3000, "rank": 4, "desc": "$gear_young_anbus_outfit_short_sleeved$",
		"stats": {"def": 15, "speed": 0.08, "melee": 0.04}, "c1": Color(0.18, 0.15, 0.24), "c2": Color(0.2, 0.17, 0.27),
		"parts": [["anbu_ayak_sargi", Color(0.15, 0.13, 0.2), Color(0.93, 0.93, 0.92)]]},
	"set_anbu_byakue": {"feet": "yalin", "name": "ANBU Shōzoku: Byakue", "slot": "set", "price": 3600, "rank": 4, "desc": "$gear_long_white_anbu_coat_loose$",
		"stats": {"def": 16, "chakra": 40, "speed": 0.04}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.12, 0.12, 0.18),
		"parts": [["anbu_ayak_sargi", Color(0.1, 0.1, 0.14), Color(0.13, 0.12, 0.2)]]},
	"set_anbu_kiri": {"feet": "yalin", "name": "ANBU Shōzoku: Kiri", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_kirigakure_anbu_uniform_long_charcoal$",
		"stats": {"def": 19, "chakra": 20, "speed": 0.04}, "c1": Color(0.5, 0.5, 0.52), "c2": Color(0.21, 0.21, 0.23),
		"parts": [["sandalet", Color(0.12, 0.12, 0.13), Color(0.26, 0.26, 0.28)]]},
	"set_anbu_kumo": {"feet": "yalin", "name": "ANBU Shōzoku: Kumo", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_kumogakure_raiun_butai_uniform_dark$",
		"stats": {"def": 18, "speed": 0.06, "melee": 0.03}, "c1": Color(0.9, 0.9, 0.87), "c2": Color(0.1, 0.11, 0.15),
		"parts": [["sandalet", Color(0.1, 0.11, 0.15), Color(0.9, 0.9, 0.87)]]},
	"set_anbu_iwa": {"feet": "yalin", "name": "ANBU Shōzoku: Iwa", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_iwagakure_ganpeki_butai_uniform_red$",
		"stats": {"def": 23, "hp": 30}, "c1": Color(0.36, 0.17, 0.13), "c2": Color(0.2, 0.15, 0.12),
		"parts": [["sandalet", Color(0.16, 0.12, 0.1), Color(0.72, 0.66, 0.54)]]},
	"set_anbu_kusa": {"feet": "yalin", "name": "ANBU Shōzoku: Kusa", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_kusagakure_tenro_shu_uniform_dark$",
		"stats": {"def": 17, "speed": 0.07}, "c1": Color(0.32, 0.4, 0.24), "c2": Color(0.16, 0.19, 0.13),
		"parts": [["sandalet", Color(0.16, 0.19, 0.13), Color(0.32, 0.4, 0.24)]]},
	"set_anbu_ame": {"feet": "yalin", "name": "ANBU Shōzoku: Ame", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_amegakure_kirisame_butai_uniform_long$",
		"stats": {"def": 19, "chakra": 30}, "c1": Color(0.3, 0.31, 0.36), "c2": Color(0.16, 0.16, 0.19),
		"parts": [["sandalet", Color(0.16, 0.16, 0.19), Color(0.3, 0.31, 0.36)]]},
	"set_anbu_oto": {"feet": "yalin", "name": "ANBU Shōzoku: Oto", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_otogakure_uniform_camouflage_tunic_thick$",
		"stats": {"def": 16, "melee": 0.06}, "c1": Color(0.62, 0.6, 0.66), "c2": Color(0.17, 0.16, 0.2),
		"parts": [["sandalet", Color(0.17, 0.16, 0.2), Color(0.62, 0.6, 0.66)]]},
	"set_anbu_taki": {"feet": "yalin", "name": "ANBU Shōzoku: Taki", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_takigakure_uniform_dark_navy_suit$",
		"stats": {"def": 17, "chakra": 25}, "c1": Color(0.2, 0.5, 0.52), "c2": Color(0.1, 0.15, 0.2),
		"parts": [["sandalet", Color(0.1, 0.15, 0.2), Color(0.2, 0.5, 0.52)]]},
	"set_anbu_yu": {"feet": "yalin", "name": "ANBU Shōzoku: Yu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_yugakure_uniform_beige_quilted_vest$",
		"stats": {"def": 18, "hp": 25}, "c1": Color(0.72, 0.62, 0.46), "c2": Color(0.22, 0.17, 0.14),
		"parts": [["sandalet", Color(0.22, 0.17, 0.14), Color(0.72, 0.62, 0.46)]]},
	"set_anbu_shimo": {"feet": "yalin", "name": "ANBU Shōzoku: Shimo", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_shimogakure_uniform_long_padded_coat$",
		"stats": {"def": 20, "hp": 20}, "c1": Color(0.42, 0.5, 0.58), "c2": Color(0.18, 0.21, 0.26),
		"parts": [["sandalet", Color(0.18, 0.21, 0.26), Color(0.42, 0.5, 0.58)]]},
	"set_anbu_tani": {"feet": "yalin", "name": "ANBU Shōzoku: Tani", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_tanigakure_uniform_ochre_bands_spiraling$",
		"stats": {"def": 19, "speed": 0.04}, "c1": Color(0.7, 0.5, 0.3), "c2": Color(0.28, 0.2, 0.14),
		"parts": [["sandalet", Color(0.28, 0.2, 0.14), Color(0.7, 0.5, 0.3)]]},
	"set_anbu_suna_2": {"feet": "yalin", "name": "ANBU Shōzoku: Suna Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_suna_anbu_uniform_scout_version$",
		"stats": {"def": 19, "speed": 0.05, "melee": 0.04}, "c1": Color(0.4, 0.36, 0.24), "c2": Color(0.09, 0.09, 0.1),
		"parts": [["sandalet", Color(0.09, 0.09, 0.1), Color(0.86, 0.84, 0.78)]]},
	"set_anbu_suna_3": {"feet": "yalin", "name": "ANBU Shōzoku: Suna Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_suna_anbu_uniform_captain_version$",
		"stats": {"def": 19, "speed": 0.05, "melee": 0.04}, "c1": Color(0.4, 0.36, 0.24), "c2": Color(0.09, 0.09, 0.1),
		"parts": [["sandalet", Color(0.09, 0.09, 0.1), Color(0.86, 0.84, 0.78)]]},
	"set_anbu_kiri_2": {"feet": "yalin", "name": "ANBU Shōzoku: Kiri Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_kiri_anbu_uniform_scout_version$",
		"stats": {"def": 19, "chakra": 20, "speed": 0.04}, "c1": Color(0.5, 0.5, 0.52), "c2": Color(0.21, 0.21, 0.23),
		"parts": [["sandalet", Color(0.12, 0.12, 0.13), Color(0.26, 0.26, 0.28)]]},
	"set_anbu_kiri_3": {"feet": "yalin", "name": "ANBU Shōzoku: Kiri Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_kiri_anbu_uniform_captain_version$",
		"stats": {"def": 19, "chakra": 20, "speed": 0.04}, "c1": Color(0.5, 0.5, 0.52), "c2": Color(0.21, 0.21, 0.23),
		"parts": [["sandalet", Color(0.12, 0.12, 0.13), Color(0.26, 0.26, 0.28)]]},
	"set_anbu_kumo_2": {"feet": "yalin", "name": "ANBU Shōzoku: Kumo Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_kumo_anbu_uniform_scout_version$",
		"stats": {"def": 18, "speed": 0.06, "melee": 0.03}, "c1": Color(0.9, 0.9, 0.87), "c2": Color(0.1, 0.11, 0.15),
		"parts": [["sandalet", Color(0.1, 0.11, 0.15), Color(0.9, 0.9, 0.87)]]},
	"set_anbu_kumo_3": {"feet": "yalin", "name": "ANBU Shōzoku: Kumo Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_kumo_anbu_uniform_captain_version$",
		"stats": {"def": 18, "speed": 0.06, "melee": 0.03}, "c1": Color(0.9, 0.9, 0.87), "c2": Color(0.1, 0.11, 0.15),
		"parts": [["sandalet", Color(0.1, 0.11, 0.15), Color(0.9, 0.9, 0.87)]]},
	"set_anbu_iwa_2": {"feet": "yalin", "name": "ANBU Shōzoku: Iwa Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_iwa_anbu_uniform_scout_version$",
		"stats": {"def": 23, "hp": 30}, "c1": Color(0.36, 0.17, 0.13), "c2": Color(0.2, 0.15, 0.12),
		"parts": [["sandalet", Color(0.16, 0.12, 0.1), Color(0.72, 0.66, 0.54)]]},
	"set_anbu_iwa_3": {"feet": "yalin", "name": "ANBU Shōzoku: Iwa Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_iwa_anbu_uniform_captain_version$",
		"stats": {"def": 23, "hp": 30}, "c1": Color(0.36, 0.17, 0.13), "c2": Color(0.2, 0.15, 0.12),
		"parts": [["sandalet", Color(0.16, 0.12, 0.1), Color(0.72, 0.66, 0.54)]]},
	"set_anbu_kusa_2": {"feet": "yalin", "name": "ANBU Shōzoku: Kusa Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_kusa_anbu_uniform_scout_version$",
		"stats": {"def": 17, "speed": 0.07}, "c1": Color(0.32, 0.4, 0.24), "c2": Color(0.16, 0.19, 0.13),
		"parts": [["sandalet", Color(0.16, 0.19, 0.13), Color(0.32, 0.4, 0.24)]]},
	"set_anbu_kusa_3": {"feet": "yalin", "name": "ANBU Shōzoku: Kusa Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_kusa_anbu_uniform_captain_version$",
		"stats": {"def": 17, "speed": 0.07}, "c1": Color(0.32, 0.4, 0.24), "c2": Color(0.16, 0.19, 0.13),
		"parts": [["sandalet", Color(0.16, 0.19, 0.13), Color(0.32, 0.4, 0.24)]]},
	"set_anbu_ame_2": {"feet": "yalin", "name": "ANBU Shōzoku: Ame Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_ame_anbu_uniform_scout_version$",
		"stats": {"def": 19, "chakra": 30}, "c1": Color(0.3, 0.31, 0.36), "c2": Color(0.16, 0.16, 0.19),
		"parts": [["sandalet", Color(0.16, 0.16, 0.19), Color(0.3, 0.31, 0.36)]]},
	"set_anbu_ame_3": {"feet": "yalin", "name": "ANBU Shōzoku: Ame Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_ame_anbu_uniform_captain_version$",
		"stats": {"def": 19, "chakra": 30}, "c1": Color(0.3, 0.31, 0.36), "c2": Color(0.16, 0.16, 0.19),
		"parts": [["sandalet", Color(0.16, 0.16, 0.19), Color(0.3, 0.31, 0.36)]]},
	"set_anbu_oto_2": {"feet": "yalin", "name": "ANBU Shōzoku: Oto Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_oto_anbu_uniform_scout_version$",
		"stats": {"def": 16, "melee": 0.06}, "c1": Color(0.62, 0.6, 0.66), "c2": Color(0.17, 0.16, 0.2),
		"parts": [["sandalet", Color(0.17, 0.16, 0.2), Color(0.62, 0.6, 0.66)]]},
	"set_anbu_oto_3": {"feet": "yalin", "name": "ANBU Shōzoku: Oto Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_oto_anbu_uniform_captain_version$",
		"stats": {"def": 16, "melee": 0.06}, "c1": Color(0.62, 0.6, 0.66), "c2": Color(0.17, 0.16, 0.2),
		"parts": [["sandalet", Color(0.17, 0.16, 0.2), Color(0.62, 0.6, 0.66)]]},
	"set_anbu_taki_2": {"feet": "yalin", "name": "ANBU Shōzoku: Taki Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_taki_anbu_uniform_scout_version$",
		"stats": {"def": 17, "chakra": 25}, "c1": Color(0.2, 0.5, 0.52), "c2": Color(0.1, 0.15, 0.2),
		"parts": [["sandalet", Color(0.1, 0.15, 0.2), Color(0.2, 0.5, 0.52)]]},
	"set_anbu_taki_3": {"feet": "yalin", "name": "ANBU Shōzoku: Taki Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_taki_anbu_uniform_captain_version$",
		"stats": {"def": 17, "chakra": 25}, "c1": Color(0.2, 0.5, 0.52), "c2": Color(0.1, 0.15, 0.2),
		"parts": [["sandalet", Color(0.1, 0.15, 0.2), Color(0.2, 0.5, 0.52)]]},
	"set_anbu_yu_2": {"feet": "yalin", "name": "ANBU Shōzoku: Yu Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_yu_anbu_uniform_scout_version$",
		"stats": {"def": 18, "hp": 25}, "c1": Color(0.72, 0.62, 0.46), "c2": Color(0.22, 0.17, 0.14),
		"parts": [["sandalet", Color(0.22, 0.17, 0.14), Color(0.72, 0.62, 0.46)]]},
	"set_anbu_yu_3": {"feet": "yalin", "name": "ANBU Shōzoku: Yu Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_yu_anbu_uniform_captain_version$",
		"stats": {"def": 18, "hp": 25}, "c1": Color(0.72, 0.62, 0.46), "c2": Color(0.22, 0.17, 0.14),
		"parts": [["sandalet", Color(0.22, 0.17, 0.14), Color(0.72, 0.62, 0.46)]]},
	"set_anbu_shimo_2": {"feet": "yalin", "name": "ANBU Shōzoku: Shimo Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_shimo_anbu_uniform_scout_version$",
		"stats": {"def": 20, "hp": 20}, "c1": Color(0.42, 0.5, 0.58), "c2": Color(0.18, 0.21, 0.26),
		"parts": [["sandalet", Color(0.18, 0.21, 0.26), Color(0.42, 0.5, 0.58)]]},
	"set_anbu_shimo_3": {"feet": "yalin", "name": "ANBU Shōzoku: Shimo Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_shimo_anbu_uniform_captain_version$",
		"stats": {"def": 20, "hp": 20}, "c1": Color(0.42, 0.5, 0.58), "c2": Color(0.18, 0.21, 0.26),
		"parts": [["sandalet", Color(0.18, 0.21, 0.26), Color(0.42, 0.5, 0.58)]]},
	"set_anbu_tani_2": {"feet": "yalin", "name": "ANBU Shōzoku: Tani Teisatsu", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_tani_anbu_uniform_scout_version$",
		"stats": {"def": 19, "speed": 0.04}, "c1": Color(0.7, 0.5, 0.3), "c2": Color(0.28, 0.2, 0.14),
		"parts": [["sandalet", Color(0.28, 0.2, 0.14), Color(0.7, 0.5, 0.3)]]},
	"set_anbu_tani_3": {"feet": "yalin", "name": "ANBU Shōzoku: Tani Taichō", "slot": "set", "price": 4200, "rank": 4, "desc": "$gear_tani_anbu_uniform_captain_version$",
		"stats": {"def": 19, "speed": 0.04}, "c1": Color(0.7, 0.5, 0.3), "c2": Color(0.28, 0.2, 0.14),
		"parts": [["sandalet", Color(0.28, 0.2, 0.14), Color(0.7, 0.5, 0.3)]]},
	"set_anbu_suna": {"feet": "yalin", "name": "ANBU Shōzoku: Suna", "slot": "set", "price": 3400, "rank": 4, "desc": "$gear_sunagakure_anbu_uniform_sleeveless_dark$",
		"stats": {"def": 19, "speed": 0.05, "melee": 0.04}, "c1": Color(0.4, 0.36, 0.24), "c2": Color(0.09, 0.09, 0.1),
		"parts": [["sandalet", Color(0.09, 0.09, 0.1), Color(0.86, 0.84, 0.78)]]},
}

const KAGE_SETS := ["set_hokage", "set_kazekage", "set_mizukage", "set_raikage", "set_tsuchikage"]
const KAGE_HATS := ["kage_sapkasi", "hokage_sapkasi", "kazekage_sapkasi", "mizukage_sapkasi", "raikage_sapkasi", "tsuchikage_sapkasi"]
const KAGE_VID := {"set_hokage": "konoha", "set_kazekage": "suna", "set_mizukage": "kiri", "set_raikage": "kumo", "set_tsuchikage": "iwa",
	"hokage_sapkasi": "konoha", "ss_sari_simsek": "konoha", "hokage_haori": "konoha", "kazekage_sapkasi": "suna", "mizukage_sapkasi": "kiri", "raikage_sapkasi": "kumo", "tsuchikage_sapkasi": "iwa"}


## Rütbe eşyası satılabilir/takılabilir mi: ANBU setleri ANBU+ ; Kage setleri/şapkaları yalnız Kage. Köy şartı yok (kullanıcı 2026-12-24)
static func rank_gear_ok(id: String) -> bool:
	if Game.profile.is_empty():
		return false
	var r = eff_rank(Game.profile)
	if id in ANBU_SETS or id == "set_anbu" or ANBU_VID.has(id):
		return r >= 4
	if id in KAGE_SETS or id in KAGE_HATS or id == "set_kage":
		return r >= 6
	return true


const ANBU_SETS := ["set_anbu_konoha", "set_anbu_kaptan", "set_anbu_yami", "set_anbu_kasumi", "set_anbu_wakate", "set_anbu_byakue", "set_anbu_suna", "set_anbu_kiri", "set_anbu_kumo", "set_anbu_iwa", "set_anbu_kusa", "set_anbu_ame", "set_anbu_oto", "set_anbu_taki", "set_anbu_yu", "set_anbu_shimo", "set_anbu_tani", "set_anbu_suna_2", "set_anbu_suna_3", "set_anbu_kiri_2", "set_anbu_kiri_3", "set_anbu_kumo_2", "set_anbu_kumo_3", "set_anbu_iwa_2", "set_anbu_iwa_3", "set_anbu_kusa_2", "set_anbu_kusa_3", "set_anbu_ame_2", "set_anbu_ame_3", "set_anbu_oto_2", "set_anbu_oto_3", "set_anbu_taki_2", "set_anbu_taki_3", "set_anbu_yu_2", "set_anbu_yu_3", "set_anbu_shimo_2", "set_anbu_shimo_3", "set_anbu_tani_2", "set_anbu_tani_3"]
## Köye özel ANBU takımları: yalnız o köyün ANBU'su giyer, o köyün ANBU'ları bunu giyer
const ANBU_VID := {"set_anbu_suna": "suna", "suna_hannya": "suna", "suna_anbu_maske": "suna", "set_anbu_kiri": "kiri", "kiri_anbu_maske": "kiri", "set_anbu_kumo": "kumo", "kumo_anbu_maske": "kumo", "kumo_anbu_kaptan": "kumo", "set_anbu_iwa": "iwa", "iwa_anbu_maske": "iwa", "iwa_anbu_kaptan": "iwa", "set_anbu_kusa": "kusa", "kusa_anbu_maske": "kusa", "set_anbu_ame": "ame", "ame_anbu_maske": "ame", "set_anbu_oto": "oto", "oto_anbu_maske": "oto", "set_anbu_taki": "taki", "taki_anbu_maske": "taki", "set_anbu_yu": "yu", "yu_anbu_maske": "yu", "set_anbu_shimo": "shimo", "shimo_anbu_maske": "shimo", "set_anbu_tani": "tani", "tani_anbu_maske": "tani", "set_anbu_suna_2": "suna", "set_anbu_suna_3": "suna", "set_anbu_kiri_2": "kiri", "set_anbu_kiri_3": "kiri", "set_anbu_kumo_2": "kumo", "set_anbu_kumo_3": "kumo", "set_anbu_iwa_2": "iwa", "set_anbu_iwa_3": "iwa", "set_anbu_kusa_2": "kusa", "set_anbu_kusa_3": "kusa", "set_anbu_ame_2": "ame", "set_anbu_ame_3": "ame", "set_anbu_oto_2": "oto", "set_anbu_oto_3": "oto", "set_anbu_taki_2": "taki", "set_anbu_taki_3": "taki", "set_anbu_yu_2": "yu", "set_anbu_yu_3": "yu", "set_anbu_shimo_2": "shimo", "set_anbu_shimo_3": "shimo", "set_anbu_tani_2": "tani", "set_anbu_tani_3": "tani", "suna_anbu_sasori": "suna", "kiri_anbu_same": "kiri", "kumo_anbu_kumo": "kumo", "iwa_anbu_yama": "iwa", "kusa_anbu_kamakiri": "kusa", "kusa_anbu_hozuki": "kusa", "ame_anbu_sansho": "ame", "ame_anbu_kasa": "ame", "oto_anbu_hebi": "oto", "oto_anbu_ju": "oto", "taki_anbu_kabuto": "taki", "taki_anbu_nami": "taki", "yu_anbu_tanuki": "yu", "yu_anbu_kappa": "yu", "shimo_anbu_usagi": "shimo", "shimo_anbu_yuki": "shimo", "tani_anbu_washi": "tani", "tani_anbu_tokage": "tani"}
const SHOP_SETS := ["set_suna_rojo", "set_shakunetsu", "set_yogan", "set_awa", "set_nanao", "set_nekomata", "set_genso", "set_taka_kunoichi", "set_taka_kenshi", "set_nidaime_koromo", "set_uzushio_hime", "set_kumo_kyodai", "set_kiri_kenshi", "set_kurosuki", "set_kiri_kunoichi", "set_kiri_atki", "set_sansho", "set_kumo_uta", "set_kumo_kenshi", "set_kumo_kunoichi", "set_aogiri", "set_iwa_kunoichi", "set_kuro_iryo", "set_uzumaki_haha", "set_tetsu_sho", "set_yamanaka", "set_kurama", "set_chinoike", "set_iburi", "set_funato", "set_hagoromo", "set_oinin", "set_konoha_eski", "set_iwa_eski", "set_oto_yonin", "set_taki", "set_uzushio", "set_jinmon", "set_kusa", "set_yu", "set_shimo", "set_tani", "set_rengo", "set_keimu", "set_oto", "set_aburame", "set_shugonin", "set_kaguya", "set_joki", "set_goken", "set_genin", "set_shinobi", "set_chunin", "set_suna_chunin", "set_kiri_chunin", "set_kumo_chunin", "set_iwa_chunin", "set_uchiha", "set_suna", "set_tabibito", "set_iryonin", "set_kenpo", "set_kenshi", "set_samurai", "set_sengoku", "set_kage_no", "set_ame", "set_soryo", "set_ronin", "set_yuki_tabi", "set_matsuri", "set_kurenai_kenpo", "set_ne", "set_sennin_shugyo"]
## Köylerin jōnin ve lider kıyafetleri: terfide bedava verilir, her köyde satın da alınır (eskiden fiyatsızdı, başka köyünki alınamıyordu)
const VILLAGE_SETS := ["set_kogarashi", "set_kuretake", "set_shamal", "set_hakusa", "set_jonin", "set_suna_jonin", "set_kiri_jonin", "set_kumo_jonin", "set_iwa_jonin", "set_kusa_jonin", "set_kusa_osa", "set_ame_jonin", "set_ame_osa", "set_taki_jonin", "set_taki_osa", "set_oto_jonin", "set_oto_osa", "set_yu_jonin", "set_yu_osa", "set_shimo_jonin", "set_shimo_osa", "set_tani_jonin", "set_tani_osa"]
## Boş bırakılamayan yuvalar (çıplak kalınmaz)
const REQUIRED := ["govde", "bacak", "ayak"]

## stats: def (hasar azaltma puanı), hp, chakra, speed (oran), melee (oran)
## silah: dmg (oran), reach (m), style: blade | dual | sword | heavy | staff | chain | sickle | claw | fan | fist
const ITEMS := {
	# --- kafa
	"alin_koruyucu": {"name": "$gear_forehead_protector$", "slot": "kafa", "price": 0, "rank": 1, "desc": "$gear_villages_symbol_given_when_become$", "stats": {"def": 2}, "look": {"band_style": "head"}, "c1": Color(0.15, 0.22, 0.55)},
	"alin_boyun": {"name": "$gear_forehead_protector_neck$", "slot": "kafa", "price": 0, "rank": 1, "desc": "$gear_tie_forehead_protector_around_neck$", "stats": {"def": 2}, "look": {"band_style": "neck"}, "c1": Color(0.15, 0.22, 0.55)},
	"bandana": {"name": "$gear_bandana_forehead_protector$", "slot": "kafa", "price": 260, "rank": 1, "desc": "$gear_cloth_wrapped_over_top_head$", "stats": {"def": 3}, "look": {"head_style": "bandana", "band_style": "none"}, "c1": Color(0.15, 0.22, 0.55)},
	"kasa": {"name": "$gear_straw_hat_kasa$", "slot": "kafa", "price": 120, "rank": 0, "desc": "$gear_wide_brimmed_travellers_hat_protects$", "stats": {"def": 1, "chakra": 10}, "look": {"head_style": "kasa"}, "c1": Color(0.78, 0.66, 0.42)},
	"kapuson": {"name": "$gear_cloth_hood$", "slot": "kafa", "price": 150, "rank": 0, "desc": "$gear_hood_covering_head_neck_choice$", "stats": {"def": 2, "speed": 0.02}, "look": {"head_style": "kapuson"}, "c1": Color(0.22, 0.2, 0.24)},
	"kafa_bandaji": {"name": "$gear_head_bandage$", "slot": "kafa", "price": 40, "rank": 0, "desc": "$gear_bandage_wrapped_around_forehead_bears$", "stats": {"hp": 10}, "look": {"head_style": "bandaj"}, "c1": Color(0.92, 0.9, 0.86)},
	# --- yüz
	"bez_maske": {"name": "$gear_cloth_mask$", "slot": "yuz", "price": 90, "rank": 0, "desc": "$gear_covers_lower_half_face_neck$", "stats": {"def": 1, "chakra": 10}, "look": {"face_style": "cloth"}, "c1": Color(0.15, 0.15, 0.2)},
	"anbu_maske": {"name": "$gear_anbu_mask_cat$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_cat_mask_secret_units$", "stats": {"def": 6, "melee": 0.05}, "look": {"face_style": "anbu_kedi"}, "c1": Color(0.95, 0.95, 0.95)},
	"anbu_kurt": {"name": "$misc_anbu_mask_wolf$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_wolf_mask_hunters_instinct$", "stats": {"def": 5, "melee": 0.08}, "look": {"face_style": "anbu_kurt"}, "c1": Color(0.95, 0.95, 0.95)},
	"anbu_kus": {"name": "$gear_anbu_mask_bird$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_beaked_bird_mask_speed_reconnaissance$", "stats": {"def": 5, "speed": 0.05}, "look": {"face_style": "anbu_kus"}, "c1": Color(0.95, 0.95, 0.95)},
	"anbu_ayi": {"name": "$misc_anbu_mask_bear$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_round_eared_bear_mask_endurance$", "stats": {"def": 8, "hp": 30}, "look": {"face_style": "anbu_ayi"}, "c1": Color(0.95, 0.95, 0.95)},
	"boenkyo_goz": {"name": "$gear_boenkyo_eye_scope$", "slot": "yuz", "price": 520, "rank": 1, "desc": "$gear_small_scope_that_sits_over$", "stats": {}, "look": {"face_style": "boenkyo"}, "c1": Color(0.47, 0.47, 0.53)},
	"kitsune_maske": {"name": "$gear_kitsune_mask$", "slot": "yuz", "price": 420, "rank": 1, "desc": "$gear_festival_fox_mask_hides_identity$", "stats": {"def": 2, "chakra": 15}, "look": {"face_style": "kitsune"}, "c1": Color(0.95, 0.95, 0.95)},
	"tengu_maske": {"name": "$misc_tengu_mask$", "slot": "yuz", "price": 650, "rank": 2, "desc": "$gear_long_nosed_mountain_spirit_mask$", "stats": {"def": 3, "speed": 0.04}, "look": {"face_style": "tengu"}, "c1": Color(0.75, 0.12, 0.1)},
	"oni_maske": {"name": "$misc_oni_mask$", "slot": "yuz", "price": 800, "rank": 2, "desc": "$gear_samurai_demon_face_armor_frightens$", "stats": {"def": 5, "melee": 0.04}, "look": {"face_style": "oni"}, "c1": Color(0.2, 0.2, 0.22)},
	"gaz_maskesi": {"name": "$gear_gas_mask$", "slot": "yuz", "price": 380, "rank": 1, "desc": "$gear_filtered_mask_against_poisonous_clouds$", "stats": {"def": 3, "hp": 15}, "look": {"face_style": "gas"}, "c1": Color(0.2, 0.22, 0.2)},
	"gozluk": {"name": "$gear_ninja_goggles$", "slot": "yuz", "price": 140, "rank": 0, "desc": "$gear_protects_eyes_from_wind_sandstorms$", "stats": {"speed": 0.02, "chakra": 5}, "look": {"face_style": "goggles"}, "c1": Color(0.95, 0.55, 0.15)},
	# --- üst
	"tisort": {"name": "$appearance_short_sleeved_t_shirt$", "slot": "govde", "price": 40, "rank": 0, "desc": "$gear_light_comfortable$", "stats": {"speed": 0.03}, "look": {"top_style": "tisort"}, "c1": Color(0.75, 0.2, 0.25), "c2": Color(0.12, 0.12, 0.14)},
	"kivrik_gomlek": {"name": "$gear_rolled_sleeve_ninja_shirt$", "slot": "govde", "price": 120, "rank": 0, "desc": "$gear_classic_shinobi_shirt_with_sleeves$", "stats": {"def": 2, "speed": 0.01}, "look": {"top_style": "uzun", "sleeve_roll": true}, "c1": Color(0.15, 0.2, 0.33), "c2": Color(0.12, 0.12, 0.14)},
	"uzun_gomlek": {"name": "$appearance_long_sleeved_ninja_shirt$", "slot": "govde", "price": 120, "rank": 0, "desc": "$gear_classic_shinobi_shirt$", "stats": {"def": 2}, "look": {"top_style": "uzun"}, "c1": Color(0.15, 0.2, 0.33), "c2": Color(0.12, 0.12, 0.14)},
	"ceket": {"name": "$appearance_zip_up_jacket$", "slot": "govde", "price": 200, "rank": 0, "desc": "$gear_two_tone_high_collared_training$", "stats": {"def": 3, "hp": 10}, "look": {"top_style": "ceket"}, "c1": Color(0.95, 0.5, 0.12), "c2": Color(0.12, 0.12, 0.14)},
	"yakali": {"name": "$appearance_high_collared_shirt$", "slot": "govde", "price": 180, "rank": 0, "desc": "$gear_short_sleeved_with_wrist_wraps$", "stats": {"def": 2, "chakra": 15}, "look": {"top_style": "yakali"}, "c1": Color(0.15, 0.2, 0.33), "c2": Color(0.12, 0.12, 0.14)},
	"zirhli_gomlek": {"name": "$gear_chainmail_shirt$", "slot": "govde", "price": 450, "rank": 1, "desc": "$gear_long_sleeved_shirt_fine_chain$", "stats": {"def": 6, "speed": -0.02}, "look": {"top_style": "uzun", "top_pattern": 1}, "c1": Color(0.2, 0.22, 0.24), "c2": Color(0.12, 0.12, 0.14)},
	"file_atlet": {"name": "$gear_mesh_undershirt$", "slot": "govde", "price": 160, "rank": 0, "desc": "$gear_short_sleeved_mesh_undershirt_light$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "tisort", "top_pattern": 1}, "c1": Color(0.15, 0.15, 0.17), "c2": Color(0.12, 0.12, 0.14)},
	"kolsuz_yakali": {"name": "$gear_sleeveless_collared_shirt$", "slot": "govde", "price": 150, "rank": 0, "desc": "$gear_sleeveless_high_necked_fighting_shirt$", "stats": {"melee": 0.06}, "look": {"top_style": "kolsuz"}, "c1": Color(0.85, 0.82, 0.75), "c2": Color(0.12, 0.12, 0.14)},
	"sargili_kolsuz": {"name": "$gear_wrapped_warrior_top$", "slot": "govde", "price": 220, "rank": 0, "desc": "$gear_sleeveless_top_with_bandaged_forearms$", "stats": {"melee": 0.08, "def": 1}, "look": {"top_style": "kolsuz", "arm_wraps": true}, "c1": Color(0.2, 0.38, 0.22), "c2": Color(0.12, 0.12, 0.14)},
	"kimono_ust": {"name": "$gear_kimono_top_obi$", "slot": "govde", "price": 300, "rank": 0, "desc": "$gear_cross_collared_wide_sleeved_top$", "stats": {"chakra": 25}, "look": {"top_style": "kimono"}, "c1": Color(0.3, 0.32, 0.5), "c2": Color(0.75, 0.2, 0.25)},
	# --- alt
	"ninja_pant": {"name": "$appearance_ninja_trousers$", "slot": "bacak", "price": 100, "rank": 0, "desc": "$gear_wrapped_at_calves_doesnt_restrict$", "stats": {"def": 2}, "look": {"pants_style": "ninja"}, "c1": Color(0.15, 0.2, 0.33)},
	"sort": {"name": "$appearance_below_knee_shorts$", "slot": "bacak", "price": 80, "rank": 0, "desc": "$gear_light_slightly_increases_run_speed$", "stats": {"speed": 0.04}, "look": {"pants_style": "sort"}, "c1": Color(0.15, 0.15, 0.17)},
	"sivil_pant": {"name": "$appearance_long_trousers$", "slot": "bacak", "price": 40, "rank": 0, "desc": "$gear_civilian_clothing$", "stats": {}, "look": {"pants_style": "sivil"}, "c1": Color(0.35, 0.3, 0.28)},
	"sargili_pant": {"name": "$appearance_wrapped_trousers$", "slot": "bacak", "price": 160, "rank": 0, "desc": "$gear_tightly_wrapped_below_knee_sharper$", "stats": {"melee": 0.05, "speed": 0.02}, "look": {"pants_style": "sargi"}, "c1": Color(0.12, 0.12, 0.14)},
	"hakama": {"name": "Hakama", "slot": "bacak", "price": 340, "rank": 1, "desc": "$gear_loose_pleated_wide_legged_trousers$", "stats": {"def": 3, "chakra": 10}, "look": {"holster": false, "pants_style": "sivil", "hakama": true}, "c1": Color(0.18, 0.18, 0.24)},
	# --- ayak
	"sandalet": {"name": "$gear_ninja_sandals$", "slot": "ayak", "price": 60, "rank": 0, "desc": "$gear_open_toed_shinobi_sandals_calf$", "stats": {"speed": 0.03}, "look": {"foot_style": "shinobi"}, "c1": Color(0.15, 0.2, 0.32), "c2": Color(0.92, 0.92, 0.9)},
	"takviyeli_sandalet": {"name": "$gear_reinforced_sandals$", "slot": "ayak", "price": 260, "rank": 1, "desc": "$gear_metal_soled_harder_kicks$", "stats": {"def": 2, "melee": 0.06}, "look": {"foot_style": "sandal"}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.92, 0.92, 0.9)},
	"tabi": {"name": "$gear_tabi_shoes$", "slot": "ayak", "price": 180, "rank": 0, "desc": "$gear_silent_ninja_shoes_that_wrap$", "stats": {"speed": 0.05}, "look": {"foot_style": "tabi"}, "c1": Color(0.12, 0.12, 0.15), "c2": Color(0.92, 0.92, 0.9)},
	"zori": {"name": "$gear_straw_zori$", "slot": "ayak", "price": 30, "rank": 0, "desc": "$gear_straw_thong_sandals_civilian_wear$", "stats": {}, "look": {"foot_style": "zori"}, "c1": Color(0.78, 0.68, 0.45), "c2": Color(0.92, 0.92, 0.9)},
	# --- yelek / zırh
	"chunin_yelek": {"name": "$gear_konoha_tactical_vest$", "slot": "zirh", "price": 0, "rank": 2, "desc": "$gear_scroll_pocketed_vest_chunin_jonin$", "stats": {"def": 10, "hp": 20}, "look": {"vest_style": 0}, "c1": Color(0.38, 0.48, 0.28)},
	"suna_yelek": {"name": "$gear_sand_village_vest$", "slot": "zirh", "price": 850, "rank": 2, "desc": "$gear_beige_vest_with_strap_across$", "stats": {"def": 9, "speed": 0.03}, "look": {"vest_style": 1}, "c1": Color(0.72, 0.62, 0.45)},
	"kiri_yelek": {"name": "$gear_mist_village_vest$", "slot": "zirh", "price": 850, "rank": 2, "desc": "$gear_horizontally_stitched_waterproof_vest$", "stats": {"def": 9, "chakra": 20}, "look": {"vest_style": 2}, "c1": Color(0.45, 0.52, 0.46)},
	"kumo_yelek": {"name": "$gear_cloud_village_vest$", "slot": "zirh", "price": 850, "rank": 2, "desc": "$gear_light_one_strap_vest$", "stats": {"def": 8, "melee": 0.06}, "look": {"vest_style": 3}, "c1": Color(0.85, 0.85, 0.82)},
	"iwa_yelek": {"name": "$gear_rock_village_vest$", "slot": "zirh", "price": 850, "rank": 2, "desc": "$gear_red_vest_with_one_armored$", "stats": {"def": 12, "speed": -0.02}, "look": {"vest_style": 4}, "c1": Color(0.62, 0.18, 0.15)},
	"anbu_plaka": {"name": "$gear_anbu_chest_plate$", "slot": "zirh", "price": 0, "rank": 4, "desc": "$gear_plain_light_metal_chest_plate$", "stats": {"def": 12, "speed": 0.04}, "look": {"vest_style": 12}, "c1": Color(0.74, 0.72, 0.78)},
	"anbu_kol_uzun": {"name": "$gear_anbu_long_arm_guards$", "slot": "kol", "price": 0, "rank": 4, "desc": "$gear_black_arm_warmers_past_elbow$", "stats": {"def": 4}, "look": {"anbu_arm": "uzun", "anbu_band": 1}, "c1": Color(0.74, 0.72, 0.78)},
	"anbu_kol_uzun_cift": {"name": "$gear_anbu_long_arm_guards_banded$", "slot": "kol", "price": 0, "rank": 4, "desc": "$gear_black_arm_warmers_past_elbow_2$", "stats": {"def": 4}, "look": {"anbu_arm": "uzun", "anbu_band": 2}, "c1": Color(0.72, 0.7, 0.76)},
	"anbu_kol_kisa": {"name": "$gear_anbu_short_arm_guards$", "slot": "kol", "price": 0, "rank": 4, "desc": "$gear_metal_plates_over_black_wraps$", "stats": {"def": 3}, "look": {"anbu_arm": "kisa"}, "c1": Color(0.72, 0.7, 0.76)},
	"anbu_atki": {"name": "$gear_anbu_scarf_waist_cloth$", "slot": "dis", "price": 0, "rank": 4, "desc": "$gear_scarf_wrapped_around_neck_cloth$", "stats": {"speed": 0.02}, "look": {"outer_style": "atki", "anbu_tasset": true}, "c1": Color(0.2, 0.42, 0.45)},
	"anbu_beyaz_palto": {"name": "$gear_anbu_white_coat$", "slot": "dis", "price": 0, "rank": 4, "desc": "$gear_long_white_coat_closed_front$", "stats": {"def": 6, "chakra": 30}, "look": {"outer_style": "anbu_palto"}, "c1": Color(0.9, 0.88, 0.84)},
	"anbu_ayak_diz": {"name": "$gear_anbu_leg_warmers$", "slot": "ayak", "price": 0, "rank": 4, "desc": "$gear_black_warmers_from_knee_ankle$", "stats": {"speed": 0.05}, "look": {"foot_style": "shinobi", "anbu_leg": "diz"}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.93, 0.93, 0.92)},
	"anbu_ayak_bant": {"name": "$gear_anbu_banded_greaves$", "slot": "ayak", "price": 0, "rank": 4, "desc": "$gear_dark_segmented_greaves_wrapping_calves$", "stats": {"speed": 0.05}, "look": {"foot_style": "tabi", "anbu_leg": "bant"}, "c1": Color(0.14, 0.12, 0.2), "c2": Color(0.93, 0.93, 0.92)},
	"anbu_ayak_sargi": {"name": "$gear_anbu_wrapped_sandals$", "slot": "ayak", "price": 0, "rank": 4, "desc": "$gear_calf_wraps_shinobi_sandals$", "stats": {"speed": 0.05}, "look": {"foot_style": "shinobi"}, "c1": Color(0.12, 0.12, 0.16), "c2": Color(0.93, 0.93, 0.92)},
	"anbu_zirh": {"name": "$gear_anbu_armor$", "slot": "zirh", "price": 0, "rank": 4, "desc": "$gear_light_metal_chest_plate_shoulder$", "stats": {"def": 14, "speed": 0.03}, "look": {"vest_style": 5}, "c1": Color(0.75, 0.75, 0.78)},
	"samuray_zirh": {"name": "$gear_light_samurai_armor$", "slot": "zirh", "price": 1400, "rank": 3, "desc": "$gear_lamellar_breastplate_pauldrons_heavy_but$", "stats": {"def": 18, "hp": 40, "speed": -0.05}, "look": {"vest_style": 6}, "c1": Color(0.35, 0.2, 0.18)},
	"sengoku_kizil": {"name": "Sengoku Yoroi: Akane", "slot": "zirh", "price": 2600, "rank": 3, "desc": "$gear_layered_lamellar_armor_warring_states$", "stats": {"def": 24, "hp": 60, "speed": -0.06}, "look": {"holster": false, "vest_style": 6, "armor_style": "sengoku"}, "c1": Color(0.55, 0.14, 0.11)},
	"sengoku_kizil_kara": {"name": "Sengoku Yoroi: Uchiha", "slot": "zirh", "price": 2800, "rank": 3, "desc": "$gear_crimson_lacquered_breastplate_gathered_purple$", "stats": {"def": 24, "hp": 50, "melee": 0.04, "speed": -0.06}, "look": {"holster": false, "vest_style": 6, "armor_style": "sengoku", "armor_plates": Color(0.14, 0.13, 0.17), "armor_frill": Color(0.55, 0.45, 0.78)}, "c1": Color(0.55, 0.14, 0.11)},
	"sengoku_lacivert": {"name": "Sengoku Yoroi: Ruri", "slot": "zirh", "price": 2600, "rank": 3, "desc": "$gear_navy_lacquered_plates_silver_lacing$", "stats": {"def": 22, "chakra": 40, "speed": -0.05}, "look": {"holster": false, "vest_style": 6, "armor_style": "sengoku"}, "c1": Color(0.16, 0.22, 0.38)},
	"sengoku_kara": {"name": "Sengoku Yoroi: Shikkoku", "slot": "zirh", "price": 2600, "rank": 3, "desc": "$gear_charcoal_black_plates_dark_red$", "stats": {"def": 23, "melee": 0.06, "speed": -0.05}, "look": {"holster": false, "vest_style": 6, "armor_style": "sengoku"}, "c1": Color(0.15, 0.14, 0.15)},
	"sengoku_kahve": {"name": "Sengoku Yoroi: Kogecha", "slot": "zirh", "price": 2600, "rank": 3, "desc": "$gear_earth_brown_lacquer_bronze_lacing$", "stats": {"def": 25, "hp": 40, "speed": -0.06}, "look": {"holster": false, "vest_style": 6, "armor_style": "sengoku"}, "c1": Color(0.4, 0.27, 0.17)},
	"deri_yelek": {"name": "$gear_leather_vest$", "slot": "zirh", "price": 350, "rank": 1, "desc": "$gear_thick_vest_favoured_by_mercenaries$", "stats": {"def": 6}, "look": {"vest_style": 0}, "c1": Color(0.4, 0.3, 0.2)},
	# --- dış giysi
	"kage_cubbesi": {"name": "$gear_kage_robe$", "slot": "dis", "price": 0, "rank": 6, "desc": "$gear_village_leaders_white_robe_villages$", "stats": {"def": 10, "chakra": 60, "hp": 40}, "look": {"outer_style": "palto"}, "c1": Color(0.96, 0.95, 0.92)},
	"kage_sapkasi": {"name": "$gear_kage_hat$", "slot": "kafa", "price": 1500, "rank": 6, "desc": "$gear_wide_brimmed_ceremonial_hat_with$", "stats": {"def": 4, "chakra": 30}, "look": {"head_style": "kage"}, "c1": Color(0.95, 0.94, 0.9)},
	"akatsuki_sapkasi": {"name": "$gear_akatsuki_hat$", "slot": "kafa", "price": 900, "rank": 0, "desc": "$gear_pointed_straw_hat_white_paper$", "stats": {"def": 3, "speed": 0.02}, "look": {"head_style": "akatsuki"}, "c1": Color(0.78, 0.63, 0.46)},
	"hiruzen_migferi": {"name": "$appearance_war_helmet_hiruzen$", "slot": "kafa", "price": 1400, "rank": 0, "desc": "$gear_white_war_helmet_metal_plate$", "stats": {"def": 9, "hp": 25, "speed": -0.02}, "look": {"head_style": "miğfer"}, "c1": Color(0.93, 0.93, 0.92)},
	"orgu_bere": {"name": "$gear_knit_beanie$", "slot": "kafa", "price": 80, "rank": 0, "desc": "$gear_soft_knit_beanie_that_hugs$", "stats": {"hp": 10}, "look": {"head_style": "bere"}, "c1": Color(0.25, 0.22, 0.22)},
	"ichiraku_kepi": {"name": "$gear_ichiraku_cap$", "slot": "kafa", "price": 60, "rank": 0, "desc": "$gear_ramen_chefs_flat_topped_black$", "stats": {"chakra": 10}, "look": {"head_style": "teuchi"}, "c1": Color(0.08, 0.08, 0.12)},
	"bas_ortusu": {"name": "$gear_headscarf$", "slot": "kafa", "price": 60, "rank": 0, "desc": "$gear_cloth_wrapped_over_top_head_2$", "stats": {"hp": 8}, "look": {"head_style": "basortusu"}, "c1": Color(0.12, 0.13, 0.22)},
	"sargi_kep": {"name": "$gear_wrapped_cap$", "slot": "kafa", "price": 120, "rank": 0, "desc": "$gear_white_cloth_wrap_around_head$", "stats": {"hp": 10}, "look": {"head_style": "iwabe"}, "c1": Color(0.93, 0.93, 0.92)},
	"uyku_kepi": {"name": "$gear_sleeping_cap$", "slot": "kafa", "price": 90, "rank": 0, "desc": "$gear_dark_cap_with_white_rolled$", "stats": {"chakra": 8}, "look": {"head_style": "uyku"}, "c1": Color(0.16, 0.17, 0.3)},
	"samuray_basligi": {"name": "$gear_samurai_headgear$", "slot": "kafa", "price": 600, "rank": 0, "desc": "$gear_black_skullcap_with_crest_forehead$", "stats": {"def": 4, "melee": 0.02}, "look": {"head_style": "samuray_s"}, "c1": Color(0.08, 0.08, 0.1)},
	"samuray_bandi": {"name": "$gear_samurai_headband$", "slot": "kafa", "price": 450, "rank": 0, "desc": "$gear_wide_dark_band_over_forehead$", "stats": {"def": 3, "speed": 0.02}, "look": {"head_style": "samuray_k"}, "c1": Color(0.15, 0.17, 0.3)},
	"kurbaga_basligi": {"name": "$gear_toad_hood$", "slot": "kafa", "price": 150, "rank": 0, "desc": "$gear_big_toad_hood_that_leaves$", "stats": {"hp": 15}, "look": {"head_style": "kurbaga"}, "c1": Color(0.2, 0.2, 0.3)},
	"han_sapkasi": {"name": "$gear_straw_travellers_hat$", "slot": "kafa", "price": 500, "rank": 0, "desc": "$gear_wide_grey_straw_cone_purple$", "stats": {"def": 3, "hp": 20}, "look": {"head_style": "han"}, "c1": Color(0.48, 0.42, 0.66)},
	"kardan_adam": {"name": "$gear_snowman_head$", "slot": "kafa", "price": 100, "rank": 0, "desc": "$gear_snowball_covering_whole_head_coal$", "stats": {"hp": 5}, "look": {"head_style": "kardan"}, "c1": Color(0.97, 0.97, 0.98)},
	"gelin_duvagi": {"name": "$gear_bridal_veil$", "slot": "kafa", "price": 300, "rank": 0, "desc": "$gear_green_knit_cap_beige_veil$", "stats": {"chakra": 20}, "look": {"head_style": "gelin"}, "c1": Color(0.86, 0.8, 0.66)},
	"hokage_sapkasi": {"name": "$gear_hokage_hat$", "slot": "kafa", "price": 1500, "rank": 6, "desc": "$gear_red_hokage_hat_white_wedge$", "stats": {"def": 4, "chakra": 30}, "look": {"head_style": "kage", "kage_vid": "konoha"}, "c1": Color(0.95, 0.94, 0.9)},
	"kazekage_sapkasi": {"name": "$gear_kazekage_hat$", "slot": "kafa", "price": 1500, "rank": 6, "desc": "$gear_green_kazekage_hat_front_white$", "stats": {"def": 4, "chakra": 30}, "look": {"head_style": "kage", "kage_vid": "suna"}, "c1": Color(0.95, 0.94, 0.9)},
	"mizukage_sapkasi": {"name": "$gear_mizukage_hat$", "slot": "kafa", "price": 1500, "rank": 6, "desc": "$gear_navy_mizukage_hat_front_white$", "stats": {"def": 4, "chakra": 30}, "look": {"head_style": "kage", "kage_vid": "kiri"}, "c1": Color(0.95, 0.94, 0.9)},
	"raikage_sapkasi": {"name": "$gear_raikage_hat$", "slot": "kafa", "price": 1500, "rank": 6, "desc": "$gear_mustard_yellow_raikage_hat_front$", "stats": {"def": 4, "chakra": 30}, "look": {"head_style": "kage", "kage_vid": "kumo"}, "c1": Color(0.95, 0.94, 0.9)},
	"tsuchikage_sapkasi": {"name": "$gear_tsuchikage_hat$", "slot": "kafa", "price": 1500, "rank": 6, "desc": "$gear_brown_tsuchikage_hat_front_white$", "stats": {"def": 4, "chakra": 30}, "look": {"head_style": "kage", "kage_vid": "iwa"}, "c1": Color(0.95, 0.94, 0.9)},
	"jonin_komutan_paltosu": {"name": "$gear_jonin_commanders_haori$", "slot": "dis", "price": 0, "rank": 3, "desc": "$gear_green_grey_haori_given_jonin$", "stats": {"def": 6, "chakra": 25}, "look": {"outer_style": "haori"}, "c1": Color(0.3, 0.38, 0.3)},
	"kok_maskesi": {"name": "$misc_root_unit_mask$", "slot": "yuz", "price": 0, "rank": 4, "desc": "$gear_expressionless_white_mask_root_ne$", "stats": {"def": 6, "speed": 0.04}, "look": {"face_style": "anbu_kus"}, "c1": Color(0.88, 0.88, 0.86)},
	"seyahat_pelerini": {"name": "$gear_travel_cloak$", "slot": "dis", "price": 280, "rank": 0, "desc": "$gear_thick_travellers_cloak_that_reaches$", "stats": {"def": 3, "hp": 15}, "look": {"outer_style": "pelerin"}, "c1": Color(0.4, 0.32, 0.24)},
	"kisa_pelerin": {"name": "$gear_short_cape_scarf$", "slot": "dis", "price": 220, "rank": 0, "desc": "$gear_cape_falling_from_shoulders_down$", "stats": {"def": 2, "speed": 0.02}, "look": {"outer_style": "kisa"}, "c1": Color(0.6, 0.15, 0.15)},
	"uzun_palto": {"name": "$gear_commanders_coat$", "slot": "dis", "price": 1100, "rank": 3, "desc": "$gear_long_open_fronted_coat_with$", "stats": {"def": 6, "chakra": 30}, "look": {"outer_style": "palto"}, "c1": Color(0.9, 0.9, 0.88)},
	"haori": {"name": "Haori", "slot": "dis", "price": 420, "rank": 1, "desc": "$gear_wide_sleeved_overcoat_reaching_hips$", "stats": {"chakra": 20, "def": 2}, "look": {"outer_style": "haori"}, "c1": Color(0.15, 0.15, 0.2)},
	"atki": {"name": "$gear_long_scarf$", "slot": "dis", "price": 70, "rank": 0, "desc": "$gear_scarf_wrapped_around_neck_with$", "stats": {"speed": 0.01}, "look": {"outer_style": "atki"}, "c1": Color(0.75, 0.2, 0.25)},
	# --- kol / koruma
	"kolluk": {"name": "$gear_metal_arm_guards$", "slot": "kol", "price": 200, "rank": 0, "desc": "$gear_metal_plated_guard_wrapping_forearm$", "stats": {"def": 4}, "look": {"guards": "kol"}, "c1": Color(0.55, 0.58, 0.62)},
	"eldiven": {"name": "$gear_fingerless_gloves$", "slot": "kol", "price": 90, "rank": 0, "desc": "$gear_metal_plate_back_hand_fingers$", "stats": {"melee": 0.05}, "look": {"gloves": true}, "c1": Color(0.12, 0.12, 0.14)},
	"agirlikli_tozluk": {"name": "$gear_weighted_leg_warmers$", "slot": "kol", "price": 0, "rank": 0, "desc": "$gear_orange_leg_warmers_wrapping_shins$", "stats": {}, "look": {"leg_warmers": Color(0.96, 0.58, 0.16)}, "c1": Color(0.96, 0.58, 0.16)},
	"turuncu_boyunluk": {"name": "$gear_orange_neck_guard$", "slot": "kol", "price": 0, "rank": 0, "desc": "$gear_thick_segmented_orange_neck_guard$", "stats": {}, "look": {"neck_warmer": Color(0.96, 0.6, 0.18)}, "c1": Color(0.96, 0.6, 0.18)},
	"kol_sargisi": {"name": "$gear_arm_wraps$", "slot": "kol", "price": 30, "rank": 0, "desc": "$gear_bandages_wrapping_forearms$", "stats": {"melee": 0.03}, "look": {"arm_wraps": true}, "c1": Color(0.92, 0.92, 0.9)},
	"bacak_koruma": {"name": "$gear_shin_guards$", "slot": "kol", "price": 180, "rank": 0, "desc": "$gear_metal_plate_wrapping_shin$", "stats": {"def": 3, "melee": 0.03}, "look": {"guards": "bacak"}, "c1": Color(0.55, 0.58, 0.62)},
	"iwa_pant": {"name": "$gear_iwa_flapped_trousers$", "slot": "bacak", "price": 0, "rank": 1, "desc": "$gear_trousers_with_dark_flap_hanging$", "stats": {"def": 2}, "look": {"pants_style": "ninja", "pants_flap": Color(0.48, 0.07, 0.1)}, "c1": Color(0.72, 0.16, 0.2)},
	"kiri_koruma": {"name": "$gear_kiri_guards$", "slot": "kol", "price": 0, "rank": 1, "desc": "$gear_striped_arm_guards_from_elbow$", "stats": {"def": 3}, "look": {"guards": "ikisi", "guard_long": true, "guard_stripes": Color(0.86, 0.92, 1.0)}, "c1": Color(0.6, 0.72, 0.9)},
	"kumo_kaval": {"name": "$gear_kumo_shin_guards$", "slot": "kol", "price": 0, "rank": 1, "desc": "$gear_white_shin_guards$", "stats": {"def": 2}, "look": {"guards": "bacak", "guard_stripes": Color(0.72, 0.1, 0.12), "knee_wraps": true}, "c1": Color(0.86, 0.84, 0.82)},
	"tam_koruma": {"name": "$gear_full_guard_set$", "slot": "kol", "price": 520, "rank": 1, "desc": "$gear_arm_guards_gloves_shin_guards$", "stats": {"def": 8, "melee": 0.05, "speed": -0.02}, "look": {"guards": "ikisi", "gloves": true}, "c1": Color(0.45, 0.47, 0.52)},
	# --- sırt / bel
	"kum_kabagi": {"name": "$gear_sand_gourd$", "slot": "sirt", "price": 900, "rank": 2, "desc": "$gear_giant_gourd_carried_back_sabaku$", "stats": {"def": 4, "chakra": 25}, "look": {"back_item": "kabak"}, "c1": Color(0.7, 0.5, 0.35)},
	"sake_kabagi": {"name": "$gear_sake_gourd$", "slot": "sirt", "price": 60, "rank": 0, "desc": "$gear_small_gourd_flask_worn_at$", "stats": {"hp": 10}, "look": {"back_item": "sake"}, "c1": Color(0.75, 0.5, 0.25)},
	"dev_parsomen": {"name": "$gear_giant_scroll$", "slot": "sirt", "price": 300, "rank": 1, "desc": "$gear_summoning_scroll_carried_back_store$", "stats": {"chakra": 35}, "look": {"back_item": "parsomen"}, "c1": Color(0.85, 0.78, 0.6)},
	"sirt_shuriken": {"name": "$gear_back_shuriken$", "slot": "sirt", "price": 350, "rank": 1, "desc": "$gear_giant_folding_shuriken_carried_back$", "stats": {"melee": 0.05, "def": 1}, "look": {"back_item": "shuriken"}, "c1": Color(0.45, 0.48, 0.52)},
	"kilic_kini": {"name": "$gear_back_sword_sheath$", "slot": "sirt", "price": 120, "rank": 0, "desc": "$gear_sword_sheath_worn_diagonally$", "stats": {"melee": 0.03}, "look": {"back_item": "kin"}, "c1": Color(0.15, 0.12, 0.12)},
	"sirt_cantasi": {"name": "$gear_backpack$", "slot": "sirt", "price": 100, "rank": 0, "desc": "$gear_supply_pack_bedroll_for_long$", "stats": {"hp": 20}, "look": {"back_item": "canta"}, "c1": Color(0.4, 0.33, 0.22)},
	"aletli_kemer": {"name": "$gear_tool_belt$", "slot": "sirt", "price": 150, "rank": 0, "desc": "$gear_four_tool_pouches_scroll_holder$", "stats": {"def": 1, "chakra": 10}, "look": {"back_item": "kemer"}, "c1": Color(0.3, 0.24, 0.16)},
	# ================================================================ genişletilmiş gardırop
	# --- kafa
	"hachimaki": {"name": "Hachimaki", "slot": "kafa", "price": 60, "rank": 0, "desc": "$gear_band_resolve_tied_tightly_around$", "stats": {"melee": 0.03}, "look": {"head_style": "hachimaki"}, "c1": Color(0.95, 0.94, 0.9)},
	"hachimaki_kizil": {"name": "$gear_crimson_hachimaki$", "slot": "kafa", "price": 90, "rank": 0, "desc": "$gear_red_headband_those_who_have$", "stats": {"melee": 0.04}, "look": {"head_style": "hachimaki"}, "c1": Color(0.78, 0.12, 0.12)},
	"haydut_bandana": {"name": "$gear_bandit_bandana$", "slot": "kafa", "price": 50, "rank": 0, "desc": "$gear_coarse_cloth_tied_around_head$", "stats": {"def": 1, "speed": 0.01}, "look": {"head_style": "basortu"}, "c1": Color(0.55, 0.2, 0.15)},
	"col_sarigi": {"name": "$gear_desert_turban$", "slot": "kafa", "price": 180, "rank": 0, "desc": "$gear_sand_coloured_turban_wrapped_layers$", "stats": {"def": 2, "hp": 15}, "look": {"head_style": "sarik"}, "c1": Color(0.85, 0.76, 0.58)},
	"jingasa": {"name": "Jingasa", "slot": "kafa", "price": 240, "rank": 1, "desc": "$gear_flat_lacquered_soldiers_hat_with$", "stats": {"def": 4}, "look": {"head_style": "jingasa"}, "c1": Color(0.16, 0.14, 0.14)},
	"kabuto": {"name": "$gear_samurai_kabuto$", "slot": "kafa", "price": 1300, "rank": 3, "desc": "$gear_war_helmet_with_layered_neck$", "stats": {"def": 10, "hp": 30, "speed": -0.03}, "look": {"head_style": "kabuto"}, "c1": Color(0.22, 0.2, 0.22)},
	"kabuto_kizil": {"name": "$gear_crimson_lacquered_kabuto$", "slot": "kafa", "price": 1600, "rank": 3, "desc": "$gear_red_lacquered_helmet_commanders$", "stats": {"def": 11, "hp": 35, "speed": -0.03}, "look": {"head_style": "kabuto", "crest": "kuwagata"}, "c1": Color(0.55, 0.1, 0.1)},
	"tengai": {"name": "Tengai", "slot": "kafa", "price": 220, "rank": 0, "desc": "$gear_deep_straw_basket_hat_that$", "stats": {"def": 2, "chakra": 25}, "look": {"head_style": "tengai", "band_style": "none"}, "c1": Color(0.72, 0.6, 0.38)},
	"golge_kapuson": {"name": "$gear_shadow_hood$", "slot": "kafa", "price": 380, "rank": 1, "desc": "$gear_dark_deep_hood_favoured_by$", "stats": {"def": 2, "speed": 0.04}, "look": {"head_style": "kapuson", "hood": "derin"}, "c1": Color(0.1, 0.1, 0.12)},
	"col_kapusonu": {"name": "$gear_desert_hood$", "slot": "kafa", "price": 160, "rank": 0, "desc": "$gear_light_sand_coloured_hood$", "stats": {"def": 2, "hp": 10}, "look": {"head_style": "kapuson", "hood": "hafif"}, "c1": Color(0.78, 0.68, 0.5)},
	"neko_zukin": {"name": "Neko Zukin", "slot": "kafa", "price": 320, "rank": 0, "desc": "$gear_black_hood_with_two_cat$", "stats": {"def": 2, "chakra": 15}, "look": {"head_style": "neko_zukin"}, "c1": Color(0.09, 0.09, 0.11)},
	"fukumen_zukin": {"name": "Fukumen Zukin", "slot": "kafa", "price": 380, "rank": 1, "desc": "$gear_tight_hood_around_head_cover$", "stats": {"def": 3, "speed": 0.02}, "look": {"head_style": "fukumen", "hood": "hafif"}, "c1": Color(0.2, 0.22, 0.28)},
	"sarashi_bo": {"name": "Sarashi Bōshi", "slot": "kafa", "price": 260, "rank": 0, "desc": "$gear_thick_cloth_wrapped_tightly_over$", "stats": {"def": 2, "chakra": 10}, "look": {"head_style": "sarashi_bo", "band_style": "none"}, "c1": Color(0.68, 0.66, 0.6)},
	"sarashi_zukin": {"name": "Sarashi Zukin", "slot": "kafa", "price": 340, "rank": 1, "desc": "$gear_bandages_wrapped_layer_layer_around$", "stats": {"def": 3, "hp": 15}, "look": {"head_style": "sarashi_zukin", "band_style": "none"}, "c1": Color(0.78, 0.77, 0.72)},
	"kami_hana": {"name": "Kami no Hana", "slot": "kafa", "price": 180, "rank": 0, "desc": "$gear_folded_paper_flower_worn_at$", "stats": {"chakra": 20}, "look": {"head_style": "kami_hana"}, "c1": Color(0.82, 0.86, 0.96)},
	"gama_hitai": {"name": "Gama Hitaiate", "slot": "kafa", "price": 520, "rank": 2, "desc": "$gear_two_horned_metal_forehead_plate$", "stats": {"def": 3, "chakra": 30}, "look": {"head_style": "gama_hitai", "band_style": "none"}, "c1": Color(0.55, 0.13, 0.13)},
	"tetsu_kabuto": {"name": "Tetsu no Kabuto", "slot": "kafa", "price": 1100, "rank": 2, "desc": "$gear_helmet_land_iron_samurai_large$", "stats": {"def": 8, "hp": 25, "speed": -0.02}, "look": {"head_style": "tetsu_kabuto"}, "c1": Color(0.66, 0.62, 0.67)},
	"tsuno_kabuto": {"name": "Tsuno Kabuto", "slot": "kafa", "price": 1500, "rank": 3, "desc": "$gear_horned_helmet_land_iron_officers$", "stats": {"def": 9, "hp": 30, "speed": -0.02}, "look": {"head_style": "tsuno_kabuto"}, "c1": Color(0.66, 0.62, 0.67)},
	"daimyo_kanmuri": {"name": "Daimyō Kanmuri", "slot": "kafa", "price": 1800, "rank": 0, "desc": "$gear_ceremonial_headgear_daimyo_navy_headscarf$", "stats": {"chakra": 35, "hp": 10}, "look": {"head_style": "daimyo_kanmuri", "band_style": "none"}, "c1": Color(0.12, 0.14, 0.3)},
	"kozan_kabuto": {"name": "Kōzan Kabuto", "slot": "kafa", "price": 240, "rank": 0, "desc": "$gear_miners_hard_helmet_dark_stripe$", "stats": {"def": 4, "hp": 10}, "look": {"head_style": "kozan_kabuto"}, "c1": Color(0.9, 0.86, 0.74)},
	"tsuri_boshi": {"name": "Tsuri Bōshi", "slot": "kafa", "price": 110, "rank": 0, "desc": "$gear_soft_brimmed_cloth_fishermans_hat$", "stats": {"hp": 10, "speed": 0.01}, "look": {"head_style": "tsuribo", "band_style": "none"}, "c1": Color(0.93, 0.93, 0.9)},
	"shudo_zukin": {"name": "Shūdō Zukin", "slot": "kafa", "price": 280, "rank": 0, "desc": "$gear_white_hood_around_head_that$", "stats": {"hp": 10, "chakra": 15}, "look": {"head_style": "shudo", "band_style": "none"}, "c1": Color(0.86, 0.86, 0.88)},
	"okina_zukin": {"name": "Okina Zukin", "slot": "kafa", "price": 200, "rank": 0, "desc": "$gear_flat_topped_cream_cloth_headwear$", "stats": {"chakra": 20}, "look": {"head_style": "okina", "band_style": "none"}, "c1": Color(0.9, 0.85, 0.7)},
	"mekakushi_hotai": {"name": "Mekakushi Hōtai", "slot": "kafa", "price": 360, "rank": 1, "desc": "$gear_bandages_covering_whole_head_dark$", "stats": {"def": 2, "hp": 20}, "look": {"head_style": "mekakushi", "band_style": "none"}, "c1": Color(0.8, 0.81, 0.8)},
	"megane": {"name": "Megane", "slot": "yuz", "price": 260, "rank": 0, "desc": "$gear_round_glasses_thin_wire_lenses$", "stats": {"chakra": 12}, "look": {"face_style": "megane"}, "c1": Color(0.14, 0.13, 0.13)},
	"katamen_fukumen": {"name": "Katamen Fukumen", "slot": "yuz", "price": 340, "rank": 1, "desc": "$gear_cloth_falling_from_headband_over$", "stats": {"def": 2, "chakra": 8}, "look": {"face_style": "katamen_fukumen"}, "c1": Color(0.86, 0.82, 0.74)},
	"fuin_gantai": {"name": "Fūin Gantai", "slot": "yuz", "price": 520, "rank": 2, "desc": "$gear_black_eye_patch_reaching_temple$", "stats": {"chakra": 20}, "look": {"face_style": "fuin_gantai"}, "c1": Color(0.07, 0.07, 0.09)},
	"katame_hotai": {"name": "Katame Hōtai", "slot": "yuz", "price": 180, "rank": 0, "desc": "$gear_bandage_covering_one_eye_wound$", "stats": {"def": 1, "hp": 10}, "look": {"face_style": "katame_hotai"}, "c1": Color(0.92, 0.89, 0.81)},
	"yirtik_kasa": {"name": "$gear_torn_travellers_kasa$", "slot": "kafa", "price": 70, "rank": 0, "desc": "$gear_old_straw_hat_with_frayed$", "stats": {"def": 1}, "look": {"head_style": "kasa_y"}, "c1": Color(0.48, 0.4, 0.28)},
	"cizik_alin": {"name": "$gear_slashed_forehead_protector$", "slot": "kafa", "price": 0, "rank": 1, "desc": "$gear_plate_those_who_turned_their$", "stats": {"def": 2, "melee": 0.04}, "look": {"band_style": "slashed"}, "c1": Color(0.2, 0.2, 0.24)},
	# --- yüz
	"mempo": {"name": "Mempo", "slot": "yuz", "price": 700, "rank": 2, "desc": "$gear_samurais_toothed_moustached_iron_lower$", "stats": {"def": 5, "hp": 20}, "look": {"face_style": "mempo"}, "c1": Color(0.2, 0.18, 0.2)},
	"mempo_kizil": {"name": "$gear_crimson_mempo$", "slot": "yuz", "price": 900, "rank": 3, "desc": "$gear_frightening_red_lacquered_face_armor$", "stats": {"def": 6, "melee": 0.04}, "look": {"face_style": "mempo"}, "c1": Color(0.6, 0.1, 0.1)},
	"goz_bandi": {"name": "$gear_eyepatch$", "slot": "yuz", "price": 40, "rank": 0, "desc": "$gear_black_eyepatch_left_over_from$", "stats": {"melee": 0.02}, "look": {"face_style": "goz_bandi"}, "c1": Color(0.1, 0.1, 0.1)},
	"col_pecesi": {"name": "$gear_desert_veil$", "slot": "yuz", "price": 110, "rank": 0, "desc": "$gear_thin_cloth_covering_nose_mouth$", "stats": {"def": 1, "hp": 10}, "look": {"face_style": "pece"}, "c1": Color(0.82, 0.74, 0.58)},
	"kizil_maske": {"name": "$gear_red_cloth_mask$", "slot": "yuz", "price": 120, "rank": 0, "desc": "$gear_red_cloth_wrapped_around_lower$", "stats": {"def": 1, "speed": 0.02}, "look": {"face_style": "cloth"}, "c1": Color(0.55, 0.1, 0.12)},
	"anbu_tilki": {"name": "$gear_anbu_mask_fox$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_pointed_snout_fox_mask_cunning$", "stats": {"def": 5, "chakra": 30}, "look": {"face_style": "anbu_tilki"}, "c1": Color(0.95, 0.95, 0.95)},
	"anbu_kaplan": {"name": "$gear_anbu_mask_tiger$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_striped_tiger_mask_aggression$", "stats": {"def": 5, "melee": 0.08}, "look": {"face_style": "anbu_kaplan"}, "c1": Color(0.95, 0.95, 0.95)},
	"anbu_yilan": {"name": "$gear_anbu_mask_snake$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_snake_mask_with_green_stripe$", "stats": {"def": 4, "speed": 0.06}, "look": {"face_style": "anbu_yilan"}, "c1": Color(0.95, 0.95, 0.95)},
	"suna_hannya": {"name": "$gear_anbu_mask_suna_hannya$", "slot": "yuz", "price": 1100, "rank": 4, "desc": "$gear_mask_suna_anbu_captain_maroon$", "stats": {"def": 6, "melee": 0.07}, "look": {"face_style": "suna_hannya"}, "c1": Color(0.95, 0.95, 0.95)},
	"kiri_anbu_maske": {"name": "$gear_anbu_mask_kiri$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_kiri_anbu_mask_curved_eye$", "stats": {"def": 5, "chakra": 15}, "look": {"face_style": "kiri_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"kumo_anbu_maske": {"name": "$gear_anbu_mask_kumo$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_kumo_anbu_mask_cloud_curl$", "stats": {"def": 5, "speed": 0.05}, "look": {"face_style": "kumo_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"kumo_anbu_kaptan": {"name": "$gear_anbu_mask_kumo_captain$", "slot": "yuz", "price": 1100, "rank": 4, "desc": "$gear_kumo_anbu_captains_mask_cloud$", "stats": {"def": 6, "speed": 0.06}, "look": {"face_style": "kumo_anbu_kaptan"}, "c1": Color(0.95, 0.95, 0.95)},
	"iwa_anbu_maske": {"name": "$gear_anbu_mask_iwa$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_iwa_anbu_stone_mask_heavy$", "stats": {"def": 7, "hp": 20}, "look": {"face_style": "iwa_anbu"}, "c1": Color(0.74, 0.7, 0.62)},
	"iwa_anbu_kaptan": {"name": "$gear_anbu_mask_iwa_captain$", "slot": "yuz", "price": 1100, "rank": 4, "desc": "$gear_iwa_anbu_captains_stone_mask$", "stats": {"def": 8, "hp": 30}, "look": {"face_style": "iwa_anbu_kaptan"}, "c1": Color(0.74, 0.7, 0.62)},
	"kusa_anbu_maske": {"name": "$gear_anbu_mask_kusa$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_kusa_anbu_mask_three_green$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "kusa_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"ame_anbu_maske": {"name": "$gear_anbu_mask_ame$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_ame_anbu_mask_round_goggle$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "ame_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"oto_anbu_maske": {"name": "$gear_anbu_mask_oto$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_oto_anbu_mask_musical_note$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "oto_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"taki_anbu_maske": {"name": "$gear_anbu_mask_taki$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_taki_anbu_mask_three_blue$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "taki_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"yu_anbu_maske": {"name": "$gear_anbu_mask_yu$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_yu_anbu_mask_hot_spring$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "yu_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"shimo_anbu_maske": {"name": "$gear_anbu_mask_shimo$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_shimo_anbu_mask_snowflake_forehead$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "shimo_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"tani_anbu_maske": {"name": "$gear_anbu_mask_tani$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_tani_anbu_mask_sandstone_layer$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "tani_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"suna_anbu_sasori": {"name": "$gear_anbu_mask_suna_sasori$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_suna_anbu_mask_red_scorpion$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "suna_anbu_sasori"}, "c1": Color(0.95, 0.95, 0.95)},
	"kiri_anbu_same": {"name": "$gear_anbu_mask_kiri_same$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_kiri_anbu_mask_shark_gill$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "kiri_anbu_same"}, "c1": Color(0.95, 0.95, 0.95)},
	"kumo_anbu_kumo": {"name": "$gear_anbu_mask_kumo_raiun$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_kumo_anbu_mask_spiral_storm$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "kumo_anbu_kumo"}, "c1": Color(0.95, 0.95, 0.95)},
	"iwa_anbu_yama": {"name": "$gear_anbu_mask_iwa_yama$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_iwa_anbu_mask_three_peaked$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "iwa_anbu_yama"}, "c1": Color(0.95, 0.95, 0.95)},
	"kusa_anbu_kamakiri": {"name": "$gear_anbu_mask_kusa_kamakiri$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_kusa_anbu_mask_mantis_big$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "kusa_anbu_kamakiri"}, "c1": Color(0.95, 0.95, 0.95)},
	"kusa_anbu_hozuki": {"name": "$gear_anbu_mask_kusa_hozuki$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_kusa_anbu_mask_orange_hozuki$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "kusa_anbu_hozuki"}, "c1": Color(0.95, 0.95, 0.95)},
	"ame_anbu_sansho": {"name": "$gear_anbu_mask_ame_sanshouo$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_ame_anbu_mask_salamander_spotted$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "ame_anbu_sansho"}, "c1": Color(0.95, 0.95, 0.95)},
	"ame_anbu_kasa": {"name": "$gear_anbu_mask_ame_kasa$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_ame_anbu_mask_umbrella_forehead$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "ame_anbu_kasa"}, "c1": Color(0.95, 0.95, 0.95)},
	"oto_anbu_hebi": {"name": "$gear_anbu_mask_oto_hebi$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_oto_anbu_mask_snake_purple$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "oto_anbu_hebi"}, "c1": Color(0.95, 0.95, 0.95)},
	"oto_anbu_ju": {"name": "$gear_anbu_mask_oto_juin$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_oto_anbu_mask_three_tomoe$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "oto_anbu_ju"}, "c1": Color(0.95, 0.95, 0.95)},
	"taki_anbu_kabuto": {"name": "$gear_anbu_mask_taki_kabutomushi$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_taki_anbu_mask_rhinoceros_beetle$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "taki_anbu_kabuto"}, "c1": Color(0.95, 0.95, 0.95)},
	"taki_anbu_nami": {"name": "$gear_anbu_mask_taki_nami$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_taki_anbu_mask_curling_waves$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "taki_anbu_nami"}, "c1": Color(0.95, 0.95, 0.95)},
	"yu_anbu_tanuki": {"name": "$gear_anbu_mask_yu_tanuki$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_yu_anbu_mask_raccoon_dog$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "yu_anbu_tanuki"}, "c1": Color(0.95, 0.95, 0.95)},
	"yu_anbu_kappa": {"name": "$gear_anbu_mask_yu_kappa$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_yu_anbu_mask_water_imp$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "yu_anbu_kappa"}, "c1": Color(0.95, 0.95, 0.95)},
	"shimo_anbu_usagi": {"name": "$gear_anbu_mask_shimo_yuki_usagi$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_shimo_anbu_mask_snow_hare$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "shimo_anbu_usagi"}, "c1": Color(0.95, 0.95, 0.95)},
	"shimo_anbu_yuki": {"name": "$gear_anbu_mask_shimo_yuki_onna$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_shimo_anbu_mask_snow_woman$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "shimo_anbu_yuki"}, "c1": Color(0.95, 0.95, 0.95)},
	"tani_anbu_washi": {"name": "$gear_anbu_mask_tani_washi$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_tani_anbu_mask_vulture_hooked$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "tani_anbu_washi"}, "c1": Color(0.95, 0.95, 0.95)},
	"tani_anbu_tokage": {"name": "$gear_anbu_mask_tani_tokage$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_tani_anbu_mask_lizard_scales$", "stats": {"def": 5, "chakra": 10}, "look": {"face_style": "tani_anbu_tokage"}, "c1": Color(0.95, 0.95, 0.95)},
	"suna_anbu_maske": {"name": "$gear_anbu_mask_suna$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_mask_suna_anbu_narrow_slanted$", "stats": {"def": 5, "speed": 0.05}, "look": {"face_style": "suna_anbu"}, "c1": Color(0.95, 0.95, 0.95)},
	"anbu_maymun": {"name": "$gear_anbu_mask_monkey$", "slot": "yuz", "price": 900, "rank": 4, "desc": "$gear_eared_monkey_mask_agility$", "stats": {"def": 4, "speed": 0.05, "melee": 0.03}, "look": {"face_style": "anbu_maymun"}, "c1": Color(0.95, 0.95, 0.95)},
	"yuz_001": {"removed": true, "name": "$misc_anbu_mask_wolf$", "slot": "yuz", "price": 120, "rank": 3, "desc": "$gear_anbu_mask_wolf_hides_identity$", "stats": {"def": 2}, "look": {"face_style": "anbu_kurt"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_002": {"name": "$misc_anbu_mask_owl$", "slot": "yuz", "price": 145, "rank": 3, "desc": "$gear_anbu_mask_owl_hides_identity$", "stats": {"chakra": 15}, "look": {"face_style": "anbu_baykus"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_003": {"removed": true, "name": "$misc_anbu_mask_bear$", "slot": "yuz", "price": 170, "rank": 3, "desc": "$gear_anbu_mask_bear_hides_identity$", "stats": {"def": 1, "speed": 0.02}, "look": {"face_style": "anbu_ayi"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_004": {"name": "$misc_anbu_mask_eagle$", "slot": "yuz", "price": 195, "rank": 3, "desc": "$gear_anbu_mask_eagle_hides_identity$", "stats": {"melee": 0.04}, "look": {"face_style": "anbu_kartal"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_005": {"name": "$misc_anbu_mask_rabbit$", "slot": "yuz", "price": 220, "rank": 3, "desc": "$gear_anbu_mask_rabbit_hides_identity$", "stats": {"hp": 15}, "look": {"face_style": "anbu_tavsan"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_006": {"name": "$misc_anbu_mask_deer$", "slot": "yuz", "price": 245, "rank": 3, "desc": "$gear_anbu_mask_deer_hides_identity$", "stats": {"def": 3}, "look": {"face_style": "anbu_geyik"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_007": {"name": "$misc_anbu_mask_turtle$", "slot": "yuz", "price": 270, "rank": 3, "desc": "$gear_anbu_mask_turtle_hides_identity$", "stats": {"def": 2}, "look": {"face_style": "anbu_kaplumbaga"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_008": {"name": "$misc_anbu_mask_bat$", "slot": "yuz", "price": 295, "rank": 3, "desc": "$gear_anbu_mask_bat_hides_identity$", "stats": {"chakra": 15}, "look": {"face_style": "anbu_yarasa"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_009": {"name": "$misc_anbu_mask_frog$", "slot": "yuz", "price": 320, "rank": 3, "desc": "$gear_anbu_mask_toad_hides_identity$", "stats": {"def": 1, "speed": 0.02}, "look": {"face_style": "anbu_kurbaga"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_010": {"name": "$misc_anbu_mask_dragon$", "slot": "yuz", "price": 345, "rank": 3, "desc": "$gear_anbu_mask_dragon_hides_identity$", "stats": {"melee": 0.04}, "look": {"face_style": "anbu_ejder"}, "c1": Color(0.95, 0.95, 0.92)},
	"yuz_011": {"removed": true, "name": "$misc_oni_mask$", "slot": "yuz", "price": 370, "rank": 0, "desc": "$gear_oni_mask_hides_identity$", "stats": {"hp": 15}, "look": {"face_style": "oni"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_012": {"name": "$misc_hannya_mask$", "slot": "yuz", "price": 395, "rank": 0, "desc": "$gear_hannya_mask_hides_identity$", "stats": {"def": 3}, "look": {"face_style": "hannya"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_013": {"removed": true, "name": "$misc_tengu_mask$", "slot": "yuz", "price": 420, "rank": 0, "desc": "$gear_tengu_mask_hides_identity$", "stats": {"def": 2}, "look": {"face_style": "tengu"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_014": {"name": "$misc_festival_fox_mask$", "slot": "yuz", "price": 445, "rank": 0, "desc": "$gear_festival_fox_mask_hides_identity_2$", "stats": {"chakra": 15}, "look": {"face_style": "kitsune_festival"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_015": {"name": "$misc_okame_mask$", "slot": "yuz", "price": 470, "rank": 0, "desc": "$gear_okame_mask_hides_identity$", "stats": {"def": 1, "speed": 0.02}, "look": {"face_style": "okame"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_016": {"removed": true, "name": "$misc_root_unit_mask$", "slot": "yuz", "price": 495, "rank": 0, "desc": "$gear_root_unit_mask_hides_identity$", "stats": {"melee": 0.04}, "look": {"face_style": "kok_maskesi"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_017": {"name": "Tobi no Kamen", "slot": "yuz", "price": 520, "rank": 0, "desc": "$gear_tobis_orange_mask_single_hole$", "stats": {"hp": 15}, "look": {"face_style": "spiral_maske"}, "c1": Color(0.96, 0.53, 0.12)},
	"shima_kamen": {"name": "Shima no Kamen", "slot": "yuz", "price": 600, "rank": 1, "desc": "$gear_yellow_mask_masked_man_wore$", "stats": {"chakra": 15}, "look": {"face_style": "shima_kamen"}, "c1": Color(0.95, 0.73, 0.2)},
	"uzu_kamen": {"name": "Uzu no Kamen", "slot": "yuz", "price": 700, "rank": 1, "desc": "$gear_masked_mans_mask_from_night$", "stats": {"def": 2, "hp": 10}, "look": {"face_style": "uzu_kamen"}, "c1": Color(0.6, 0.45, 0.38)},
	"rinne_kamen": {"name": "Rinne no Kamen", "slot": "yuz", "price": 1200, "rank": 3, "desc": "$gear_white_mask_fourth_great_ninja$", "stats": {"def": 3, "chakra": 20}, "look": {"face_style": "rinne_kamen"}, "c1": Color(0.93, 0.92, 0.89)},
	"rinne_kamen_ware": {"name": "Wareta Rinne no Kamen", "slot": "yuz", "price": 1000, "rank": 3, "desc": "$gear_cracked_war_mask_cracks_spread$", "stats": {"def": 2, "chakra": 20}, "look": {"face_style": "rinne_kamen_ware"}, "c1": Color(0.93, 0.92, 0.89)},
	"rinne_kamen_zen": {"name": "$gear_rinne_no_kamen_full_head$", "slot": "yuz", "price": 1300, "rank": 3, "desc": "$gear_full_head_version_war_mask$", "stats": {"def": 3, "chakra": 20}, "look": {"face_style": "rinne_kamen_zen"}, "c1": Color(0.93, 0.92, 0.89)},
	"yuz_018": {"name": "$misc_mist_hunter_nin_mask$", "slot": "yuz", "price": 545, "rank": 0, "desc": "$gear_mist_hunter_nin_mask_hides$", "stats": {"def": 3}, "look": {"face_style": "avci_maske"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_019": {"name": "$misc_rain_gas_mask$", "slot": "yuz", "price": 570, "rank": 0, "desc": "$gear_rain_gas_mask_hides_identity$", "stats": {"def": 2}, "look": {"face_style": "gaz_maskesi"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_020": {"name": "$misc_samurai_breathing_mask$", "slot": "yuz", "price": 595, "rank": 0, "desc": "$gear_samurai_breathing_mask_hides_identity$", "stats": {"chakra": 15}, "look": {"face_style": "solunum_maskesi"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_021": {"name": "$misc_lower_face_bandage$", "slot": "yuz", "price": 620, "rank": 1, "desc": "$gear_lower_face_bandage_hides_identity$", "stats": {"def": 1, "speed": 0.02}, "look": {"face_style": "bandaj_alt"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_022": {"name": "$misc_full_face_wrap$", "slot": "yuz", "price": 645, "rank": 1, "desc": "$gear_full_face_wrap_hides_identity$", "stats": {"melee": 0.04}, "look": {"face_style": "tam_bandaj"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_023": {"name": "$misc_round_dark_glasses$", "slot": "yuz", "price": 670, "rank": 1, "desc": "$gear_round_dark_goggles_hides_identity$", "stats": {"hp": 15}, "look": {"face_style": "yuvarlak_gozluk"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_024": {"name": "$misc_orange_protective_goggles$", "slot": "yuz", "price": 695, "rank": 1, "desc": "$gear_orange_protective_goggles_hides_identity$", "stats": {"def": 3}, "look": {"face_style": "koruyucu_gozluk"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_025": {"name": "$misc_visor_glasses$", "slot": "yuz", "price": 720, "rank": 1, "desc": "$gear_visor_goggles_hides_identity$", "stats": {"def": 2}, "look": {"face_style": "vizor"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_026": {"name": "$misc_iron_half_mask$", "slot": "yuz", "price": 745, "rank": 1, "desc": "$gear_iron_half_mask_hides_identity$", "stats": {"chakra": 15}, "look": {"face_style": "demir_yarim_maske"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_027": {"name": "$misc_war_paint$", "slot": "yuz", "price": 770, "rank": 1, "desc": "$gear_war_paint_hides_identity$", "stats": {"def": 1, "speed": 0.02}, "look": {"face_style": "savas_boyasi"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_028": {"name": "$misc_high_collared_veil$", "slot": "yuz", "price": 795, "rank": 1, "desc": "$gear_high_collar_veil_hides_identity$", "stats": {"melee": 0.04}, "look": {"face_style": "yuksek_pece"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_029": {"name": "$misc_monocle$", "slot": "yuz", "price": 820, "rank": 1, "desc": "$gear_monocle_hides_identity$", "stats": {"hp": 15}, "look": {"face_style": "tek_mercek"}, "c1": Color(0.20, 0.20, 0.24)},
	"yuz_030": {"name": "$misc_bone_skull_mask$", "slot": "yuz", "price": 845, "rank": 1, "desc": "$gear_bone_skull_mask_hides_identity$", "stats": {"def": 3}, "look": {"face_style": "kemik_maske"}, "c1": Color(0.20, 0.20, 0.24)},
	# --- üst
	"gi_beyaz": {"name": "$gear_white_fighting_gi$", "slot": "govde", "price": 160, "rank": 0, "desc": "$gear_wide_v_necked_taijutsu_gi$", "stats": {"melee": 0.06}, "look": {"top_style": "gi"}, "c1": Color(0.94, 0.93, 0.9), "c2": Color(0.85, 0.84, 0.8)},
	"gi_siyah": {"name": "$gear_black_fighting_gi$", "slot": "govde", "price": 200, "rank": 0, "desc": "$gear_dark_gi_night_training$", "stats": {"melee": 0.07}, "look": {"top_style": "gi"}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.55, 0.1, 0.1)},
	"kesis_ustu": {"name": "$gear_monks_top$", "slot": "govde", "price": 140, "rank": 0, "desc": "$gear_saffron_coloured_cross_collared_temple$", "stats": {"chakra": 25}, "look": {"top_style": "gi"}, "c1": Color(0.9, 0.55, 0.15), "c2": Color(0.7, 0.35, 0.1)},
	"arma_gomlek": {"name": "$gear_crested_high_collared_shirt$", "slot": "govde", "price": 340, "rank": 1, "desc": "$gear_long_sleeved_high_collared_clan$", "stats": {"def": 3, "chakra": 20}, "look": {"top_style": "yakali_uzun", "top_pattern": 5}, "c1": Color(0.12, 0.13, 0.2), "c2": Color(0.85, 0.15, 0.15)},
	"uchiha_yakali": {"name": "$gear_uchiha_high_collar$", "slot": "govde", "price": 220, "rank": 0, "clan": "uchiha", "desc": "$gear_short_sleeved_high_collared_navy$", "stats": {"def": 2, "chakra": 15}, "look": {"top_style": "yakali", "top_pattern": 7}, "c1": Color(0.1, 0.12, 0.22), "c2": Color(0.1, 0.12, 0.22)},
	"uchiha_uzun": {"name": "$gear_uchiha_long_sleeve$", "slot": "govde", "price": 300, "rank": 1, "clan": "uchiha", "desc": "$gear_long_sleeved_black_clan_shirt$", "stats": {"def": 3, "chakra": 25}, "look": {"top_style": "yakali_uzun", "top_pattern": 7}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.08, 0.08, 0.1)},
	"uchiha_beyaz": {"name": "$gear_uchiha_white_collar$", "slot": "govde", "price": 340, "rank": 1, "clan": "uchiha", "desc": "$gear_open_collared_white_clan_top$", "stats": {"def": 2, "chakra": 30}, "look": {"top_style": "kolsuz_yakali", "top_pattern": 7}, "c1": Color(0.94, 0.93, 0.9), "c2": Color(0.94, 0.93, 0.9)},
	"uchiha_polis": {"name": "$gear_uchiha_police_uniform$", "slot": "govde", "price": 520, "rank": 2, "clan": "uchiha", "desc": "$gear_dark_grey_green_collared_uniform$", "stats": {"def": 6, "hp": 25}, "look": {"top_style": "yakali_uzun", "top_pattern": 7}, "c1": Color(0.2, 0.25, 0.24), "c2": Color(0.2, 0.25, 0.24)},
	"uchiha_kolluk": {"name": "$gear_uchiha_arm_warmers$", "slot": "kol", "price": 120, "rank": 0, "clan": "uchiha", "desc": "$gear_dark_arm_warmers_reaching_from$", "stats": {"melee": 0.04, "throw_dmg": 0.04}, "look": {"arm_wraps": true, "gloves": false}, "c1": Color(0.1, 0.1, 0.14)},
	"uchiha_haori": {"name": "$gear_uchiha_clan_haori$", "slot": "dis", "price": 900, "rank": 2, "clan": "uchiha", "desc": "$gear_long_black_haori_clan_elders$", "stats": {"chakra": 40, "def": 4}, "look": {"outer_style": "haori_uzun", "outer_pattern": 1}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.8, 0.1, 0.1)},
	"beyaz_arma": {"name": "$gear_white_clan_robe_shirt$", "slot": "govde", "price": 360, "rank": 1, "desc": "$gear_pale_lilac_white_noble_clan$", "stats": {"def": 2, "chakra": 30}, "look": {"top_style": "yakali_uzun", "top_pattern": 6}, "c1": Color(0.92, 0.9, 0.95), "c2": Color(0.55, 0.5, 0.7)},
	"cizgili_tisort": {"name": "$gear_striped_t_shirt$", "slot": "govde", "price": 60, "rank": 0, "desc": "$gear_comfortable_horizontally_striped_t_shirt$", "stats": {"speed": 0.03}, "look": {"top_style": "tisort", "top_pattern": 2}, "c1": Color(0.85, 0.85, 0.82), "c2": Color(0.2, 0.3, 0.55)},
	"denizci_ust": {"name": "$gear_striped_long_sleeve$", "slot": "govde", "price": 110, "rank": 0, "desc": "$gear_striped_shirt_harbour_villages$", "stats": {"def": 1, "hp": 10}, "look": {"top_style": "uzun", "top_pattern": 2}, "c1": Color(0.9, 0.9, 0.88), "c2": Color(0.15, 0.25, 0.45)},
	"panel_ceket": {"name": "$gear_side_panel_training_jacket$", "slot": "govde", "price": 260, "rank": 0, "desc": "$gear_zip_up_jacket_with_stripes$", "stats": {"def": 3, "speed": 0.03}, "look": {"top_style": "ceket", "top_pattern": 3}, "c1": Color(0.2, 0.35, 0.6), "c2": Color(0.95, 0.75, 0.2)},
	"kizil_ceket": {"name": "$gear_crimson_fighting_jacket$", "slot": "govde", "price": 260, "rank": 0, "desc": "$gear_high_collared_jacket_with_red$", "stats": {"def": 3, "melee": 0.04}, "look": {"top_style": "ceket", "top_pattern": 3}, "c1": Color(0.7, 0.12, 0.12), "c2": Color(0.1, 0.1, 0.12)},
	"atlet": {"name": "$appearance_tank_top$", "slot": "govde", "price": 30, "rank": 0, "desc": "$gear_strappy_tank_top_with_bare$", "stats": {"speed": 0.04}, "look": {"top_style": "atlet"}, "c1": Color(0.9, 0.9, 0.88), "c2": Color(0.9, 0.9, 0.88)},
	"tek_kol_ust": {"name": "$gear_one_sleeved_battle_top$", "slot": "govde", "price": 230, "rank": 1, "desc": "$gear_asymmetric_cut_with_one_bare$", "stats": {"melee": 0.06, "speed": 0.02}, "look": {"top_style": "tek_kol"}, "c1": Color(0.22, 0.24, 0.28), "c2": Color(0.22, 0.24, 0.28)},
	"yamali_gomlek": {"name": "$gear_patched_shirt$", "slot": "govde", "price": 20, "rank": 0, "desc": "$gear_worn_out_shirt_held_together$", "stats": {"hp": 5}, "look": {"top_style": "uzun", "top_pattern": 4}, "c1": Color(0.48, 0.38, 0.28), "c2": Color(0.48, 0.38, 0.28)},
	"yamali_kolsuz": {"name": "$gear_torn_sleeveless_top$", "slot": "govde", "price": 20, "rank": 0, "desc": "$gear_rough_patched_top_with_torn$", "stats": {"melee": 0.03}, "look": {"top_style": "kolsuz", "top_pattern": 4}, "c1": Color(0.4, 0.34, 0.26), "c2": Color(0.4, 0.34, 0.26)},
	"file_kolsuz": {"name": "$gear_mesh_sleeveless$", "slot": "govde", "price": 140, "rank": 0, "desc": "$gear_sleeveless_mesh_undershirt$", "stats": {"def": 2, "speed": 0.03}, "look": {"top_style": "kolsuz", "top_pattern": 1}, "c1": Color(0.15, 0.15, 0.17), "c2": Color(0.15, 0.15, 0.17)},
	"biyeli_kimono": {"name": "$gear_piped_kimono$", "slot": "govde", "price": 420, "rank": 1, "desc": "$gear_noble_kimono_with_contrasting_piping$", "stats": {"chakra": 35}, "look": {"top_style": "kimono", "top_pattern": 6}, "c1": Color(0.2, 0.22, 0.35), "c2": Color(0.85, 0.75, 0.45)},
	"yukata": {"name": "$gear_striped_yukata$", "slot": "govde", "price": 160, "rank": 0, "desc": "$gear_light_summer_kimono_for_festival$", "stats": {"hp": 10}, "look": {"top_style": "kimono", "top_pattern": 2}, "c1": Color(0.9, 0.88, 0.82), "c2": Color(0.25, 0.35, 0.6)},
	"tunik": {"name": "$gear_piped_tunic$", "slot": "govde", "price": 150, "rank": 0, "desc": "$gear_long_sleeved_travellers_tunic_with$", "stats": {"def": 1, "chakra": 10}, "look": {"top_style": "uzun", "top_pattern": 6}, "c1": Color(0.45, 0.32, 0.22), "c2": Color(0.75, 0.6, 0.35)},
	"deri_ceket": {"name": "$gear_leather_jacket$", "slot": "govde", "price": 280, "rank": 1, "desc": "$gear_thick_high_collared_leather_mercenary$", "stats": {"def": 5, "speed": -0.01}, "look": {"top_style": "ceket"}, "c1": Color(0.38, 0.25, 0.15), "c2": Color(0.22, 0.15, 0.1)},
	"golge_ust": {"name": "$gear_shadow_ninja_top$", "slot": "govde", "price": 320, "rank": 2, "desc": "$gear_long_sleeved_high_collared_jet$", "stats": {"def": 2, "speed": 0.05}, "look": {"top_style": "yakali_uzun"}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.08, 0.08, 0.1)},
	"ust_001": {"name": "$gear_black_belted_t_shirt$", "slot": "govde", "price": 80, "rank": 0, "desc": "$gear_belted_t_shirt_navy_accents$", "stats": {"def": 2}, "look": {"top_style": "tisort", "top_pattern": 8}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.12, 0.16, 0.34)},
	"ust_002": {"name": "$gear_grey_pinstriped_collared_shirt$", "slot": "govde", "price": 86, "rank": 0, "desc": "$gear_pinstriped_collared_shirt_brown_accents$", "stats": {"speed": 0.03}, "look": {"top_style": "yakali", "top_pattern": 9}, "c1": Color(0.45, 0.45, 0.48), "c2": Color(0.42, 0.28, 0.18)},
	"ust_003": {"name": "$gear_turquoise_checked_gi$", "slot": "govde", "price": 92, "rank": 0, "desc": "$gear_checked_gi_pink_accents$", "stats": {"chakra": 15}, "look": {"top_style": "gi", "top_pattern": 10}, "c1": Color(0.20, 0.70, 0.70), "c2": Color(0.92, 0.55, 0.65)},
	"ust_004": {"name": "$gear_green_two_tone_one_sleeved$", "slot": "govde", "price": 98, "rank": 0, "desc": "$gear_two_tone_one_sleeved_top$", "stats": {"melee": 0.05}, "look": {"top_style": "tek_kol", "top_pattern": 11}, "c1": Color(0.20, 0.45, 0.25), "c2": Color(0.72, 0.12, 0.12)},
	"ust_005": {"name": "$gear_olive_chest_banded_jacket$", "slot": "govde", "price": 104, "rank": 0, "desc": "$gear_chest_banded_jacket_grey_accents$", "stats": {"hp": 15}, "look": {"top_style": "ceket", "top_pattern": 12}, "c1": Color(0.40, 0.42, 0.22), "c2": Color(0.45, 0.45, 0.48)},
	"ust_006": {"name": "$gear_navy_polka_dot_kimono$", "slot": "govde", "price": 110, "rank": 0, "desc": "$gear_polka_dot_kimono_olive_accents$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "kimono", "top_pattern": 13}, "c1": Color(0.12, 0.16, 0.34), "c2": Color(0.40, 0.42, 0.22)},
	"ust_007": {"name": "$gear_gold_zigzag_hem_tank_top$", "slot": "govde", "price": 116, "rank": 0, "desc": "$gear_zigzag_hem_tank_top_white$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "atlet", "top_pattern": 14}, "c1": Color(0.85, 0.68, 0.25), "c2": Color(0.92, 0.92, 0.90)},
	"ust_008": {"name": "$gear_white_flame_hem_long_sleeved$", "slot": "govde", "price": 122, "rank": 0, "desc": "$gear_flame_hem_long_sleeved_shirt$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "uzun", "top_pattern": 15}, "c1": Color(0.92, 0.92, 0.90), "c2": Color(0.40, 0.22, 0.55)},
	"ust_009": {"name": "$gear_brown_cloud_pattern_sleeveless_top$", "slot": "govde", "price": 128, "rank": 0, "desc": "$gear_cloud_pattern_sleeveless_top_maroon$", "stats": {"speed": 0.04}, "look": {"top_style": "kolsuz", "top_pattern": 16}, "c1": Color(0.42, 0.28, 0.18), "c2": Color(0.45, 0.08, 0.12)},
	"ust_010": {"name": "$gear_charcoal_symbol_print_high_neck$", "slot": "govde", "price": 134, "rank": 0, "desc": "$gear_symbol_print_high_neck_top$", "stats": {"def": 4}, "look": {"top_style": "yakali_uzun", "top_pattern": 17}, "c1": Color(0.20, 0.20, 0.22), "c2": Color(0.10, 0.10, 0.12)},
	"ust_011": {"name": "$gear_pink_camouflage_collared_shirt$", "slot": "govde", "price": 140, "rank": 0, "desc": "$gear_camouflage_collared_shirt_maroon_accents$", "stats": {"def": 2}, "look": {"top_style": "yakali", "top_pattern": 19}, "c1": Color(0.92, 0.55, 0.65), "c2": Color(0.45, 0.08, 0.12)},
	"ust_012": {"name": "$gear_orange_diamond_pattern_gi$", "slot": "govde", "price": 146, "rank": 0, "desc": "$gear_diamond_pattern_gi_black_accents$", "stats": {"speed": 0.03}, "look": {"top_style": "gi", "top_pattern": 20}, "c1": Color(0.95, 0.50, 0.12), "c2": Color(0.10, 0.10, 0.12)},
	"ust_013": {"name": "$gear_maroon_contrast_collar_one_sleeved$", "slot": "govde", "price": 152, "rank": 0, "desc": "$gear_contrast_collar_one_sleeved_top$", "stats": {"chakra": 15}, "look": {"top_style": "tek_kol", "top_pattern": 21}, "c1": Color(0.45, 0.08, 0.12), "c2": Color(0.20, 0.45, 0.25)},
	"ust_014": {"name": "$gear_crimson_gradient_jacket$", "slot": "govde", "price": 158, "rank": 0, "desc": "$gear_gradient_jacket_gold_accents$", "stats": {"melee": 0.05}, "look": {"top_style": "ceket", "top_pattern": 22}, "c1": Color(0.72, 0.12, 0.12), "c2": Color(0.85, 0.68, 0.25)},
	"ust_015": {"name": "$gear_sky_blue_cross_strapped_kimono$", "slot": "govde", "price": 164, "rank": 0, "desc": "$gear_cross_strapped_kimono_charcoal_accents$", "stats": {"hp": 15}, "look": {"top_style": "kimono", "top_pattern": 23}, "c1": Color(0.35, 0.60, 0.90), "c2": Color(0.20, 0.20, 0.22)},
	"ust_016": {"name": "$gear_white_sleeve_striped_tank_top$", "slot": "govde", "price": 170, "rank": 0, "desc": "$gear_sleeve_striped_tank_top_orange$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "atlet", "top_pattern": 24}, "c1": Color(0.92, 0.92, 0.90), "c2": Color(0.95, 0.50, 0.12)},
	"ust_017": {"name": "$gear_brown_shuriken_crest_long_sleeved$", "slot": "govde", "price": 176, "rank": 0, "desc": "$gear_shuriken_crest_long_sleeved_shirt$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "uzun", "top_pattern": 25}, "c1": Color(0.42, 0.28, 0.18), "c2": Color(0.35, 0.60, 0.90)},
	"ust_018": {"name": "$gear_charcoal_leaf_crest_sleeveless_top$", "slot": "govde", "price": 182, "rank": 0, "desc": "$gear_leaf_crest_sleeveless_top_turquoise$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "kolsuz", "top_pattern": 26}, "c1": Color(0.20, 0.20, 0.22), "c2": Color(0.20, 0.70, 0.70)},
	"ust_019": {"name": "$gear_purple_wave_pattern_high_neck$", "slot": "govde", "price": 188, "rank": 0, "desc": "$gear_wave_pattern_high_neck_top$", "stats": {"speed": 0.04}, "look": {"top_style": "yakali_uzun", "top_pattern": 27}, "c1": Color(0.40, 0.22, 0.55), "c2": Color(0.12, 0.16, 0.34)},
	"ust_020": {"name": "$gear_pink_belted_long_sleeved_shirt$", "slot": "govde", "price": 194, "rank": 0, "desc": "$gear_belted_long_sleeved_shirt_sky$", "stats": {"def": 4}, "look": {"top_style": "uzun", "top_pattern": 8}, "c1": Color(0.92, 0.55, 0.65), "c2": Color(0.35, 0.60, 0.90)},
	"ust_021": {"name": "$gear_orange_pinstriped_sleeveless_top$", "slot": "govde", "price": 200, "rank": 0, "desc": "$gear_pinstriped_sleeveless_top_turquoise_accents$", "stats": {"def": 2}, "look": {"top_style": "kolsuz", "top_pattern": 9}, "c1": Color(0.95, 0.50, 0.12), "c2": Color(0.20, 0.70, 0.70)},
	"ust_022": {"name": "$gear_maroon_checked_high_neck_top$", "slot": "govde", "price": 206, "rank": 0, "desc": "$gear_checked_high_neck_top_navy$", "stats": {"speed": 0.03}, "look": {"top_style": "yakali_uzun", "top_pattern": 10}, "c1": Color(0.45, 0.08, 0.12), "c2": Color(0.12, 0.16, 0.34)},
	"ust_023": {"name": "$gear_crimson_two_tone_t_shirt$", "slot": "govde", "price": 212, "rank": 0, "desc": "$gear_two_tone_t_shirt_brown$", "stats": {"chakra": 15}, "look": {"top_style": "tisort", "top_pattern": 11}, "c1": Color(0.72, 0.12, 0.12), "c2": Color(0.42, 0.28, 0.18)},
	"ust_024": {"name": "$gear_sky_blue_chest_banded_collared$", "slot": "govde", "price": 218, "rank": 0, "desc": "$gear_chest_banded_collared_shirt_pink$", "stats": {"melee": 0.05}, "look": {"top_style": "yakali", "top_pattern": 12}, "c1": Color(0.35, 0.60, 0.90), "c2": Color(0.92, 0.55, 0.65)},
	"ust_025": {"name": "$gear_black_polka_dot_gi$", "slot": "govde", "price": 224, "rank": 0, "desc": "$gear_polka_dot_gi_crimson_accents$", "stats": {"hp": 15}, "look": {"top_style": "gi", "top_pattern": 13}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.72, 0.12, 0.12)},
	"ust_026": {"name": "$gear_turquoise_flame_hem_jacket$", "slot": "govde", "price": 230, "rank": 0, "desc": "$gear_flame_hem_jacket_olive_accents$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "ceket", "top_pattern": 15}, "c1": Color(0.20, 0.70, 0.70), "c2": Color(0.40, 0.42, 0.22)},
	"ust_027": {"name": "$gear_green_cloud_pattern_kimono$", "slot": "govde", "price": 236, "rank": 0, "desc": "$gear_cloud_pattern_kimono_white_accents$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "kimono", "top_pattern": 16}, "c1": Color(0.20, 0.45, 0.25), "c2": Color(0.92, 0.92, 0.90)},
	"ust_028": {"name": "$gear_olive_symbol_print_tank_top$", "slot": "govde", "price": 242, "rank": 0, "desc": "$gear_symbol_print_tank_top_purple$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "atlet", "top_pattern": 17}, "c1": Color(0.40, 0.42, 0.22), "c2": Color(0.40, 0.22, 0.55)},
	"ust_029": {"name": "$gear_navy_swirl_pattern_long_sleeved$", "slot": "govde", "price": 248, "rank": 0, "desc": "$gear_swirl_pattern_long_sleeved_shirt$", "stats": {"speed": 0.04}, "look": {"top_style": "uzun", "top_pattern": 18}, "c1": Color(0.12, 0.16, 0.34), "c2": Color(0.40, 0.42, 0.22)},
	"ust_030": {"name": "$gear_gold_camouflage_sleeveless_top$", "slot": "govde", "price": 254, "rank": 0, "desc": "$gear_camouflage_sleeveless_top_white_accents$", "stats": {"def": 4}, "look": {"top_style": "kolsuz", "top_pattern": 19}, "c1": Color(0.85, 0.68, 0.25), "c2": Color(0.92, 0.92, 0.90)},
	"ust_031": {"name": "$gear_crimson_diamond_pattern_high_neck$", "slot": "govde", "price": 260, "rank": 0, "desc": "$gear_diamond_pattern_high_neck_top$", "stats": {"def": 2}, "look": {"top_style": "yakali_uzun", "top_pattern": 20}, "c1": Color(0.72, 0.12, 0.12), "c2": Color(0.40, 0.22, 0.55)},
	"ust_032": {"name": "$gear_sky_blue_contrast_collar_t$", "slot": "govde", "price": 266, "rank": 0, "desc": "$gear_contrast_collar_t_shirt_maroon$", "stats": {"speed": 0.03}, "look": {"top_style": "tisort", "top_pattern": 21}, "c1": Color(0.35, 0.60, 0.90), "c2": Color(0.45, 0.08, 0.12)},
	"ust_033": {"name": "$gear_grey_cross_strapped_gi$", "slot": "govde", "price": 272, "rank": 0, "desc": "$gear_cross_strapped_gi_green_accents$", "stats": {"chakra": 15}, "look": {"top_style": "gi", "top_pattern": 23}, "c1": Color(0.45, 0.45, 0.48), "c2": Color(0.20, 0.45, 0.25)},
	"ust_034": {"name": "$gear_turquoise_sleeve_striped_one_sleeved$", "slot": "govde", "price": 278, "rank": 0, "desc": "$gear_sleeve_striped_one_sleeved_top$", "stats": {"melee": 0.05}, "look": {"top_style": "tek_kol", "top_pattern": 24}, "c1": Color(0.20, 0.70, 0.70), "c2": Color(0.85, 0.68, 0.25)},
	"ust_035": {"name": "$gear_green_shuriken_crest_jacket$", "slot": "govde", "price": 284, "rank": 0, "desc": "$gear_shuriken_crest_jacket_charcoal_accents$", "stats": {"hp": 15}, "look": {"top_style": "ceket", "top_pattern": 25}, "c1": Color(0.20, 0.45, 0.25), "c2": Color(0.20, 0.20, 0.22)},
	"ust_036": {"name": "$gear_olive_leaf_crest_kimono$", "slot": "govde", "price": 290, "rank": 0, "desc": "$gear_leaf_crest_kimono_orange_accents$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "kimono", "top_pattern": 26}, "c1": Color(0.40, 0.42, 0.22), "c2": Color(0.95, 0.50, 0.12)},
	"ust_037": {"name": "$gear_navy_wave_pattern_tank_top$", "slot": "govde", "price": 296, "rank": 0, "desc": "$gear_wave_pattern_tank_top_sky$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "atlet", "top_pattern": 27}, "c1": Color(0.12, 0.16, 0.34), "c2": Color(0.35, 0.60, 0.90)},
	"ust_038": {"name": "$gear_gold_belted_jacket$", "slot": "govde", "price": 302, "rank": 0, "desc": "$gear_belted_jacket_charcoal_accents$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "ceket", "top_pattern": 8}, "c1": Color(0.85, 0.68, 0.25), "c2": Color(0.20, 0.20, 0.22)},
	"ust_039": {"name": "$gear_white_pinstriped_kimono$", "slot": "govde", "price": 308, "rank": 0, "desc": "$gear_pinstriped_kimono_orange_accents$", "stats": {"speed": 0.04}, "look": {"top_style": "kimono", "top_pattern": 9}, "c1": Color(0.92, 0.92, 0.90), "c2": Color(0.95, 0.50, 0.12)},
	"ust_040": {"name": "$gear_brown_checked_tank_top$", "slot": "govde", "price": 314, "rank": 0, "desc": "$gear_checked_tank_top_sky_blue$", "stats": {"def": 4}, "look": {"top_style": "atlet", "top_pattern": 10}, "c1": Color(0.42, 0.28, 0.18), "c2": Color(0.35, 0.60, 0.90)},
	"ust_041": {"name": "$gear_charcoal_two_tone_long_sleeved$", "slot": "govde", "price": 320, "rank": 0, "desc": "$gear_two_tone_long_sleeved_shirt$", "stats": {"def": 2}, "look": {"top_style": "uzun", "top_pattern": 11}, "c1": Color(0.20, 0.20, 0.22), "c2": Color(0.20, 0.70, 0.70)},
	"ust_042": {"name": "$gear_purple_chest_banded_sleeveless_top$", "slot": "govde", "price": 326, "rank": 0, "desc": "$gear_chest_banded_sleeveless_top_navy$", "stats": {"speed": 0.03}, "look": {"top_style": "kolsuz", "top_pattern": 12}, "c1": Color(0.40, 0.22, 0.55), "c2": Color(0.12, 0.16, 0.34)},
	"ust_043": {"name": "$gear_pink_polka_dot_high_neck$", "slot": "govde", "price": 332, "rank": 0, "desc": "$gear_polka_dot_high_neck_top$", "stats": {"chakra": 15}, "look": {"top_style": "yakali_uzun", "top_pattern": 13}, "c1": Color(0.92, 0.55, 0.65), "c2": Color(0.42, 0.28, 0.18)},
	"ust_044": {"name": "$gear_orange_zigzag_hem_t_shirt$", "slot": "govde", "price": 338, "rank": 0, "desc": "$gear_zigzag_hem_t_shirt_pink$", "stats": {"melee": 0.05}, "look": {"top_style": "tisort", "top_pattern": 14}, "c1": Color(0.95, 0.50, 0.12), "c2": Color(0.92, 0.55, 0.65)},
	"ust_045": {"name": "$gear_maroon_flame_hem_collared_shirt$", "slot": "govde", "price": 344, "rank": 0, "desc": "$gear_flame_hem_collared_shirt_crimson$", "stats": {"hp": 15}, "look": {"top_style": "yakali", "top_pattern": 15}, "c1": Color(0.45, 0.08, 0.12), "c2": Color(0.72, 0.12, 0.12)},
	"ust_046": {"name": "$gear_navy_cloud_pattern_gi$", "slot": "govde", "price": 470, "rank": 1, "desc": "$gear_cloud_pattern_gi_grey_accents$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "gi", "top_pattern": 16}, "c1": Color(0.12, 0.16, 0.34), "c2": Color(0.45, 0.45, 0.48)},
	"ust_047": {"name": "$gear_gold_symbol_print_one_sleeved$", "slot": "govde", "price": 476, "rank": 1, "desc": "$gear_symbol_print_one_sleeved_top$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "tek_kol", "top_pattern": 17}, "c1": Color(0.85, 0.68, 0.25), "c2": Color(0.40, 0.42, 0.22)},
	"ust_048": {"name": "$gear_white_swirl_pattern_jacket$", "slot": "govde", "price": 482, "rank": 1, "desc": "$gear_swirl_pattern_jacket_crimson_accents$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "ceket", "top_pattern": 18}, "c1": Color(0.92, 0.92, 0.90), "c2": Color(0.72, 0.12, 0.12)},
	"ust_049": {"name": "$gear_brown_camouflage_kimono$", "slot": "govde", "price": 488, "rank": 1, "desc": "$gear_camouflage_kimono_grey_accents$", "stats": {"speed": 0.04}, "look": {"top_style": "kimono", "top_pattern": 19}, "c1": Color(0.42, 0.28, 0.18), "c2": Color(0.45, 0.45, 0.48)},
	"ust_050": {"name": "$gear_charcoal_diamond_pattern_tank_top$", "slot": "govde", "price": 494, "rank": 1, "desc": "$gear_diamond_pattern_tank_top_olive$", "stats": {"def": 4}, "look": {"top_style": "atlet", "top_pattern": 20}, "c1": Color(0.20, 0.20, 0.22), "c2": Color(0.40, 0.42, 0.22)},
	"ust_051": {"name": "$gear_purple_contrast_collar_long_sleeved$", "slot": "govde", "price": 500, "rank": 1, "desc": "$gear_contrast_collar_long_sleeved_shirt$", "stats": {"def": 2}, "look": {"top_style": "uzun", "top_pattern": 21}, "c1": Color(0.40, 0.22, 0.55), "c2": Color(0.92, 0.92, 0.90)},
	"ust_052": {"name": "$gear_pink_gradient_sleeveless_top$", "slot": "govde", "price": 506, "rank": 1, "desc": "$gear_gradient_sleeveless_top_purple_accents$", "stats": {"speed": 0.03}, "look": {"top_style": "kolsuz", "top_pattern": 22}, "c1": Color(0.92, 0.55, 0.65), "c2": Color(0.40, 0.22, 0.55)},
	"ust_053": {"name": "$gear_orange_cross_strapped_high_neck$", "slot": "govde", "price": 512, "rank": 1, "desc": "$gear_cross_strapped_high_neck_top$", "stats": {"chakra": 15}, "look": {"top_style": "yakali_uzun", "top_pattern": 23}, "c1": Color(0.95, 0.50, 0.12), "c2": Color(0.45, 0.08, 0.12)},
	"ust_054": {"name": "$gear_maroon_sleeve_striped_t_shirt$", "slot": "govde", "price": 518, "rank": 1, "desc": "$gear_sleeve_striped_t_shirt_black$", "stats": {"melee": 0.05}, "look": {"top_style": "tisort", "top_pattern": 24}, "c1": Color(0.45, 0.08, 0.12), "c2": Color(0.10, 0.10, 0.12)},
	"ust_055": {"name": "$gear_crimson_shuriken_crest_collared_shirt$", "slot": "govde", "price": 524, "rank": 1, "desc": "$gear_shuriken_crest_collared_shirt_green$", "stats": {"hp": 15}, "look": {"top_style": "yakali", "top_pattern": 25}, "c1": Color(0.72, 0.12, 0.12), "c2": Color(0.20, 0.45, 0.25)},
	"ust_056": {"name": "$gear_sky_blue_leaf_crest_gi$", "slot": "govde", "price": 530, "rank": 1, "desc": "$gear_leaf_crest_gi_gold_accents$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "gi", "top_pattern": 26}, "c1": Color(0.35, 0.60, 0.90), "c2": Color(0.85, 0.68, 0.25)},
	"ust_057": {"name": "$gear_black_wave_pattern_one_sleeved$", "slot": "govde", "price": 536, "rank": 1, "desc": "$gear_wave_pattern_one_sleeved_top$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "tek_kol", "top_pattern": 27}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.20, 0.20, 0.22)},
	"ust_058": {"name": "$gear_grey_belted_collared_shirt$", "slot": "govde", "price": 542, "rank": 1, "desc": "$gear_belted_collared_shirt_green_accents$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "yakali", "top_pattern": 8}, "c1": Color(0.45, 0.45, 0.48), "c2": Color(0.20, 0.45, 0.25)},
	"ust_059": {"name": "$gear_turquoise_pinstriped_gi$", "slot": "govde", "price": 548, "rank": 1, "desc": "$gear_pinstriped_gi_gold_accents$", "stats": {"speed": 0.04}, "look": {"top_style": "gi", "top_pattern": 9}, "c1": Color(0.20, 0.70, 0.70), "c2": Color(0.85, 0.68, 0.25)},
	"ust_060": {"name": "$gear_green_checked_one_sleeved_top$", "slot": "govde", "price": 554, "rank": 1, "desc": "$gear_checked_one_sleeved_top_charcoal$", "stats": {"def": 4}, "look": {"top_style": "tek_kol", "top_pattern": 10}, "c1": Color(0.20, 0.45, 0.25), "c2": Color(0.20, 0.20, 0.22)},
	"ust_061": {"name": "$gear_olive_two_tone_jacket$", "slot": "govde", "price": 560, "rank": 1, "desc": "$gear_two_tone_jacket_orange_accents$", "stats": {"def": 2}, "look": {"top_style": "ceket", "top_pattern": 11}, "c1": Color(0.40, 0.42, 0.22), "c2": Color(0.95, 0.50, 0.12)},
	"ust_062": {"name": "$gear_orange_chest_banded_kimono$", "slot": "govde", "price": 566, "rank": 1, "desc": "$gear_chest_banded_kimono_sky_blue$", "stats": {"speed": 0.03}, "look": {"top_style": "kimono", "top_pattern": 12}, "c1": Color(0.95, 0.50, 0.12), "c2": Color(0.35, 0.60, 0.90)},
	"ust_063": {"name": "$gear_maroon_polka_dot_tank_top$", "slot": "govde", "price": 572, "rank": 1, "desc": "$gear_polka_dot_tank_top_turquoise$", "stats": {"chakra": 15}, "look": {"top_style": "atlet", "top_pattern": 13}, "c1": Color(0.45, 0.08, 0.12), "c2": Color(0.20, 0.70, 0.70)},
	"ust_064": {"name": "$gear_crimson_zigzag_hem_long_sleeved$", "slot": "govde", "price": 578, "rank": 1, "desc": "$gear_zigzag_hem_long_sleeved_shirt$", "stats": {"melee": 0.05}, "look": {"top_style": "uzun", "top_pattern": 14}, "c1": Color(0.72, 0.12, 0.12), "c2": Color(0.12, 0.16, 0.34)},
	"ust_065": {"name": "$gear_sky_blue_flame_hem_sleeveless$", "slot": "govde", "price": 584, "rank": 1, "desc": "$gear_flame_hem_sleeveless_top_brown$", "stats": {"hp": 15}, "look": {"top_style": "kolsuz", "top_pattern": 15}, "c1": Color(0.35, 0.60, 0.90), "c2": Color(0.42, 0.28, 0.18)},
	"ust_066": {"name": "$gear_black_cloud_pattern_high_neck$", "slot": "govde", "price": 590, "rank": 1, "desc": "$gear_cloud_pattern_high_neck_top$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "yakali_uzun", "top_pattern": 16}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.92, 0.55, 0.65)},
	"ust_067": {"name": "$gear_grey_symbol_print_t_shirt$", "slot": "govde", "price": 596, "rank": 1, "desc": "$gear_symbol_print_t_shirt_crimson$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "tisort", "top_pattern": 17}, "c1": Color(0.45, 0.45, 0.48), "c2": Color(0.72, 0.12, 0.12)},
	"ust_068": {"name": "$gear_turquoise_swirl_pattern_collared_shirt$", "slot": "govde", "price": 602, "rank": 1, "desc": "$gear_swirl_pattern_collared_shirt_brown$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "yakali", "top_pattern": 18}, "c1": Color(0.20, 0.70, 0.70), "c2": Color(0.42, 0.28, 0.18)},
	"ust_069": {"name": "$gear_green_camouflage_gi$", "slot": "govde", "price": 608, "rank": 1, "desc": "$gear_camouflage_gi_pink_accents$", "stats": {"speed": 0.04}, "look": {"top_style": "gi", "top_pattern": 19}, "c1": Color(0.20, 0.45, 0.25), "c2": Color(0.92, 0.55, 0.65)},
	"ust_070": {"name": "$gear_olive_diamond_pattern_one_sleeved$", "slot": "govde", "price": 614, "rank": 1, "desc": "$gear_diamond_pattern_one_sleeved_top$", "stats": {"def": 4}, "look": {"top_style": "tek_kol", "top_pattern": 20}, "c1": Color(0.40, 0.42, 0.22), "c2": Color(0.72, 0.12, 0.12)},
	"ust_071": {"name": "$gear_navy_contrast_collar_jacket$", "slot": "govde", "price": 620, "rank": 1, "desc": "$gear_contrast_collar_jacket_grey_accents$", "stats": {"def": 2}, "look": {"top_style": "ceket", "top_pattern": 21}, "c1": Color(0.12, 0.16, 0.34), "c2": Color(0.45, 0.45, 0.48)},
	"ust_072": {"name": "$gear_gold_gradient_kimono$", "slot": "govde", "price": 626, "rank": 1, "desc": "$gear_gradient_kimono_olive_accents$", "stats": {"speed": 0.03}, "look": {"top_style": "kimono", "top_pattern": 22}, "c1": Color(0.85, 0.68, 0.25), "c2": Color(0.40, 0.42, 0.22)},
	"ust_073": {"name": "$gear_brown_sleeve_striped_long_sleeved$", "slot": "govde", "price": 632, "rank": 1, "desc": "$gear_sleeve_striped_long_sleeved_shirt$", "stats": {"chakra": 15}, "look": {"top_style": "uzun", "top_pattern": 24}, "c1": Color(0.42, 0.28, 0.18), "c2": Color(0.40, 0.22, 0.55)},
	"ust_074": {"name": "$gear_charcoal_shuriken_crest_sleeveless_top$", "slot": "govde", "price": 638, "rank": 1, "desc": "$gear_shuriken_crest_sleeveless_top_maroon$", "stats": {"melee": 0.05}, "look": {"top_style": "kolsuz", "top_pattern": 25}, "c1": Color(0.20, 0.20, 0.22), "c2": Color(0.45, 0.08, 0.12)},
	"ust_075": {"name": "$gear_purple_leaf_crest_high_neck$", "slot": "govde", "price": 644, "rank": 1, "desc": "$gear_leaf_crest_high_neck_top$", "stats": {"hp": 15}, "look": {"top_style": "yakali_uzun", "top_pattern": 26}, "c1": Color(0.40, 0.22, 0.55), "c2": Color(0.10, 0.10, 0.12)},
	"ust_076": {"name": "$gear_pink_wave_pattern_t_shirt$", "slot": "govde", "price": 650, "rank": 1, "desc": "$gear_wave_pattern_t_shirt_green$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "tisort", "top_pattern": 27}, "c1": Color(0.92, 0.55, 0.65), "c2": Color(0.20, 0.45, 0.25)},
	"ust_077": {"name": "$gear_green_belted_sleeveless_top$", "slot": "govde", "price": 656, "rank": 1, "desc": "$gear_belted_sleeveless_top_maroon_accents$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "kolsuz", "top_pattern": 8}, "c1": Color(0.20, 0.45, 0.25), "c2": Color(0.45, 0.08, 0.12)},
	"ust_078": {"name": "$gear_olive_pinstriped_high_neck_top$", "slot": "govde", "price": 662, "rank": 1, "desc": "$gear_pinstriped_high_neck_top_black$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "yakali_uzun", "top_pattern": 9}, "c1": Color(0.40, 0.42, 0.22), "c2": Color(0.10, 0.10, 0.12)},
	"ust_079": {"name": "$gear_navy_checked_t_shirt$", "slot": "govde", "price": 668, "rank": 1, "desc": "$gear_checked_t_shirt_green_accents$", "stats": {"speed": 0.04}, "look": {"top_style": "tisort", "top_pattern": 10}, "c1": Color(0.12, 0.16, 0.34), "c2": Color(0.20, 0.45, 0.25)},
	"ust_080": {"name": "$gear_white_chest_banded_gi$", "slot": "govde", "price": 674, "rank": 1, "desc": "$gear_chest_banded_gi_charcoal_accents$", "stats": {"def": 4}, "look": {"top_style": "gi", "top_pattern": 12}, "c1": Color(0.92, 0.92, 0.90), "c2": Color(0.20, 0.20, 0.22)},
	"ust_081": {"name": "$gear_brown_polka_dot_one_sleeved$", "slot": "govde", "price": 800, "rank": 2, "desc": "$gear_polka_dot_one_sleeved_top$", "stats": {"def": 2}, "look": {"top_style": "tek_kol", "top_pattern": 13}, "c1": Color(0.42, 0.28, 0.18), "c2": Color(0.95, 0.50, 0.12)},
	"ust_082": {"name": "$gear_charcoal_zigzag_hem_jacket$", "slot": "govde", "price": 806, "rank": 2, "desc": "$gear_zigzag_hem_jacket_sky_blue$", "stats": {"speed": 0.03}, "look": {"top_style": "ceket", "top_pattern": 14}, "c1": Color(0.20, 0.20, 0.22), "c2": Color(0.35, 0.60, 0.90)},
	"ust_083": {"name": "$gear_purple_flame_hem_kimono$", "slot": "govde", "price": 812, "rank": 2, "desc": "$gear_flame_hem_kimono_turquoise_accents$", "stats": {"chakra": 15}, "look": {"top_style": "kimono", "top_pattern": 15}, "c1": Color(0.40, 0.22, 0.55), "c2": Color(0.20, 0.70, 0.70)},
	"ust_084": {"name": "$gear_pink_cloud_pattern_tank_top$", "slot": "govde", "price": 818, "rank": 2, "desc": "$gear_cloud_pattern_tank_top_navy$", "stats": {"melee": 0.05}, "look": {"top_style": "atlet", "top_pattern": 16}, "c1": Color(0.92, 0.55, 0.65), "c2": Color(0.12, 0.16, 0.34)},
	"ust_085": {"name": "$gear_orange_symbol_print_long_sleeved$", "slot": "govde", "price": 824, "rank": 2, "desc": "$gear_symbol_print_long_sleeved_shirt$", "stats": {"hp": 15}, "look": {"top_style": "uzun", "top_pattern": 17}, "c1": Color(0.95, 0.50, 0.12), "c2": Color(0.42, 0.28, 0.18)},
	"ust_086": {"name": "$gear_maroon_swirl_pattern_sleeveless_top$", "slot": "govde", "price": 830, "rank": 2, "desc": "$gear_swirl_pattern_sleeveless_top_turquoise$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "kolsuz", "top_pattern": 18}, "c1": Color(0.45, 0.08, 0.12), "c2": Color(0.20, 0.70, 0.70)},
	"ust_087": {"name": "$gear_crimson_camouflage_high_neck_top$", "slot": "govde", "price": 836, "rank": 2, "desc": "$gear_camouflage_high_neck_top_navy$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "yakali_uzun", "top_pattern": 19}, "c1": Color(0.72, 0.12, 0.12), "c2": Color(0.12, 0.16, 0.34)},
	"ust_088": {"name": "$gear_sky_blue_diamond_pattern_t$", "slot": "govde", "price": 842, "rank": 2, "desc": "$gear_diamond_pattern_t_shirt_brown$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "tisort", "top_pattern": 20}, "c1": Color(0.35, 0.60, 0.90), "c2": Color(0.42, 0.28, 0.18)},
	"ust_089": {"name": "$gear_black_contrast_collar_collared_shirt$", "slot": "govde", "price": 848, "rank": 2, "desc": "$gear_contrast_collar_collared_shirt_pink$", "stats": {"speed": 0.04}, "look": {"top_style": "yakali", "top_pattern": 21}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.92, 0.55, 0.65)},
	"ust_090": {"name": "$gear_grey_gradient_gi$", "slot": "govde", "price": 854, "rank": 2, "desc": "$gear_gradient_gi_crimson_accents$", "stats": {"def": 4}, "look": {"top_style": "gi", "top_pattern": 22}, "c1": Color(0.45, 0.45, 0.48), "c2": Color(0.72, 0.12, 0.12)},
	"ust_091": {"name": "$gear_turquoise_cross_strapped_one_sleeved$", "slot": "govde", "price": 860, "rank": 2, "desc": "$gear_cross_strapped_one_sleeved_top$", "stats": {"def": 2}, "look": {"top_style": "tek_kol", "top_pattern": 23}, "c1": Color(0.20, 0.70, 0.70), "c2": Color(0.45, 0.45, 0.48)},
	"ust_092": {"name": "$gear_purple_sleeve_striped_jacket$", "slot": "govde", "price": 866, "rank": 2, "desc": "$gear_sleeve_striped_jacket_olive_accents$", "stats": {"speed": 0.03}, "look": {"top_style": "ceket", "top_pattern": 24}, "c1": Color(0.40, 0.22, 0.55), "c2": Color(0.40, 0.42, 0.22)},
	"ust_093": {"name": "$gear_pink_shuriken_crest_kimono$", "slot": "govde", "price": 872, "rank": 2, "desc": "$gear_shuriken_crest_kimono_white_accents$", "stats": {"chakra": 15}, "look": {"top_style": "kimono", "top_pattern": 25}, "c1": Color(0.92, 0.55, 0.65), "c2": Color(0.92, 0.92, 0.90)},
	"ust_094": {"name": "$gear_orange_leaf_crest_tank_top$", "slot": "govde", "price": 878, "rank": 2, "desc": "$gear_leaf_crest_tank_top_purple$", "stats": {"melee": 0.05}, "look": {"top_style": "atlet", "top_pattern": 26}, "c1": Color(0.95, 0.50, 0.12), "c2": Color(0.40, 0.22, 0.55)},
	"ust_095": {"name": "$gear_crimson_belted_kimono$", "slot": "govde", "price": 884, "rank": 2, "desc": "$gear_belted_kimono_white_accents$", "stats": {"hp": 15}, "look": {"top_style": "kimono", "top_pattern": 8}, "c1": Color(0.72, 0.12, 0.12), "c2": Color(0.92, 0.92, 0.90)},
	"ust_096": {"name": "$gear_sky_blue_pinstriped_tank_top$", "slot": "govde", "price": 890, "rank": 2, "desc": "$gear_pinstriped_tank_top_purple_accents$", "stats": {"def": 3, "speed": 0.02}, "look": {"top_style": "atlet", "top_pattern": 9}, "c1": Color(0.35, 0.60, 0.90), "c2": Color(0.40, 0.22, 0.55)},
	"ust_097": {"name": "$gear_black_checked_long_sleeved_shirt$", "slot": "govde", "price": 896, "rank": 2, "desc": "$gear_checked_long_sleeved_shirt_maroon$", "stats": {"chakra": 20, "def": 1}, "look": {"top_style": "uzun", "top_pattern": 10}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.45, 0.08, 0.12)},
	"ust_098": {"name": "$gear_grey_two_tone_sleeveless_top$", "slot": "govde", "price": 902, "rank": 2, "desc": "$gear_two_tone_sleeveless_top_black$", "stats": {"melee": 0.04, "hp": 10}, "look": {"top_style": "kolsuz", "top_pattern": 11}, "c1": Color(0.45, 0.45, 0.48), "c2": Color(0.10, 0.10, 0.12)},
	"ust_099": {"name": "$gear_turquoise_chest_banded_high_neck$", "slot": "govde", "price": 908, "rank": 2, "desc": "$gear_chest_banded_high_neck_top$", "stats": {"speed": 0.04}, "look": {"top_style": "yakali_uzun", "top_pattern": 12}, "c1": Color(0.20, 0.70, 0.70), "c2": Color(0.20, 0.45, 0.25)},
	"ust_100": {"name": "$gear_green_polka_dot_t_shirt$", "slot": "govde", "price": 914, "rank": 2, "desc": "$gear_polka_dot_t_shirt_gold$", "stats": {"def": 4}, "look": {"top_style": "tisort", "top_pattern": 13}, "c1": Color(0.20, 0.45, 0.25), "c2": Color(0.85, 0.68, 0.25)},
	# --- alt
	"bol_pantolon": {"name": "$appearance_wide_legged_trousers$", "slot": "bacak", "price": 120, "rank": 0, "desc": "$gear_trousers_that_balloon_at_calves$", "stats": {"def": 2, "speed": 0.02}, "look": {"pants_style": "bol"}, "c1": Color(0.25, 0.28, 0.35)},
	"col_salvari": {"name": "$gear_desert_trousers$", "slot": "bacak", "price": 140, "rank": 0, "desc": "$gear_loose_sand_coloured_trousers_keep$", "stats": {"hp": 15}, "look": {"pants_style": "bol"}, "c1": Color(0.8, 0.7, 0.5)},
	"kapri": {"name": "$appearance_capris$", "slot": "bacak", "price": 70, "rank": 0, "desc": "$gear_light_trousers_ending_at_mid$", "stats": {"speed": 0.03}, "look": {"pants_style": "kapri"}, "c1": Color(0.3, 0.3, 0.33)},
	"kisa_sort": {"name": "$appearance_short_shorts$", "slot": "bacak", "price": 50, "rank": 0, "desc": "$gear_above_knee_shorts_legs_free$", "stats": {"speed": 0.05}, "look": {"pants_style": "kisa_sort"}, "c1": Color(0.18, 0.18, 0.2)},
	"yamali_pant": {"name": "$gear_patched_trousers$", "slot": "bacak", "price": 15, "rank": 0, "desc": "$gear_worn_trousers_with_patched_knees$", "stats": {}, "look": {"pants_style": "sivil"}, "c1": Color(0.38, 0.32, 0.25)},
	"kot_panelli_pant": {"name": "$gear_baggy_pants_with_denim_panels$", "slot": "bacak", "price": 220, "rank": 0, "desc": "$gear_loose_trousers_gathered_at_calves$", "stats": {"speed": 0.03}, "look": {"pants_style": "bol", "pants_pattern": 13}, "c1": Color(0.12, 0.17, 0.4), "c2": Color(0.36, 0.52, 0.78)},
	"kot_panelli_pant_biye": {"name": "$gear_piped_pants_with_denim_panels$", "slot": "bacak", "price": 260, "rank": 1, "desc": "$gear_loose_trousers_denim_panel_at$", "stats": {"melee": 0.03}, "look": {"pants_style": "bol", "pants_pattern": 13, "pants_pipe": Color(0.88, 0.7, 0.2)}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.75, 0.12, 0.12)},
	"bol_serit": {"name": "$gear_side_striped_loose_trousers$", "slot": "bacak", "price": 160, "rank": 0, "desc": "$gear_loose_trousers_gathered_at_calves_2$", "stats": {"speed": 0.03}, "look": {"pants_style": "bol", "pants_pattern": 1}, "c1": Color(0.92, 0.92, 0.9), "c2": Color(0.1, 0.1, 0.12)},
	"bol_pant_cep": {"name": "$gear_baggy_pants_with_thigh_pockets$", "slot": "bacak", "price": 160, "rank": 0, "desc": "$gear_loose_trousers_gathered_at_calves_3$", "stats": {"def": 2, "speed": 0.02}, "look": {"pants_style": "bol", "holster": true}, "c1": Color(0.3, 0.26, 0.24)},
	"bol_pant_balon": {"name": "$gear_baggy_pants_with_balloon_pattern$", "slot": "bacak", "price": 190, "rank": 0, "desc": "$gear_loose_trousers_gathered_at_calves_4$", "stats": {"speed": 0.03}, "look": {"pants_style": "bol", "pants_pattern": 14, "holster": true}, "c1": Color(0.12, 0.16, 0.42), "c2": Color(0.85, 0.22, 0.22)},
	"bol_pant_serit_cep": {"name": "$gear_striped_thigh_pocket_loose_trousers$", "slot": "bacak", "price": 190, "rank": 0, "desc": "$gear_loose_trousers_gathered_at_calves_5$", "stats": {"def": 2}, "look": {"pants_style": "bol", "pants_pattern": 1, "holster": true}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.92, 0.72, 0.2)},
	"etek_mini": {"name": "$gear_short_skirt$", "slot": "bacak", "price": 180, "rank": 0, "desc": "$gear_line_skirt_ending_at_mid$", "stats": {"speed": 0.03}, "look": {"pants_style": "sort", "skirt": 1}, "c1": Color(0.7, 0.2, 0.25)},
	"etek_diz": {"name": "$gear_knee_length_skirt$", "slot": "bacak", "price": 200, "rank": 0, "desc": "$gear_pleated_skirt_reaching_knee$", "stats": {"chakra": 10}, "look": {"pants_style": "sort", "skirt": 2}, "c1": Color(0.3, 0.32, 0.5)},
	"etek_uzun": {"name": "$gear_long_skirt$", "slot": "bacak", "price": 240, "rank": 0, "desc": "$gear_wide_skirt_reaching_ankles$", "stats": {"chakra": 15}, "look": {"pants_style": "sivil", "skirt": 3}, "c1": Color(0.85, 0.85, 0.82)},
	"kizil_hakama": {"name": "$gear_crimson_hakama$", "slot": "bacak", "price": 380, "rank": 1, "desc": "$gear_red_hakama_shrine_guards$", "stats": {"def": 3, "chakra": 15}, "look": {"pants_style": "sivil", "hakama": true}, "c1": Color(0.65, 0.12, 0.12)},
	"siyah_pant": {"name": "$gear_black_tactical_pants$", "slot": "bacak", "price": 180, "rank": 1, "desc": "$gear_dark_trousers_wrapped_at_calves$", "stats": {"def": 2, "speed": 0.03}, "look": {"pants_style": "ninja"}, "c1": Color(0.1, 0.1, 0.12)},
	"alt_001": {"name": "$gear_black_side_striped_ninja_trousers$", "slot": "bacak", "price": 60, "rank": 0, "desc": "$gear_side_striped_ninja_trousers_white$", "stats": {"def": 2}, "look": {"pants_style": "ninja", "pants_pattern": 1}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.90, 0.90, 0.88)},
	"alt_002": {"name": "$gear_brown_knee_padded_wrapped_trousers$", "slot": "bacak", "price": 72, "rank": 0, "desc": "$gear_knee_padded_wrapped_trousers_navy$", "stats": {"speed": 0.03}, "look": {"pants_style": "sargi", "pants_pattern": 2}, "c1": Color(0.42, 0.28, 0.18), "c2": Color(0.12, 0.16, 0.34)},
	"alt_003": {"name": "$gear_crimson_camouflage_short_shorts$", "slot": "bacak", "price": 84, "rank": 0, "desc": "$gear_camouflage_short_shorts_purple_details$", "stats": {"hp": 10}, "look": {"pants_style": "kisa_sort", "pants_pattern": 3}, "c1": Color(0.65, 0.12, 0.12), "c2": Color(0.38, 0.22, 0.50)},
	"alt_004": {"name": "$gear_sand_checked_long_trousers$", "slot": "bacak", "price": 96, "rank": 0, "desc": "$gear_checked_long_trousers_olive_details$", "stats": {"def": 1, "speed": 0.02}, "look": {"pants_style": "sivil", "pants_pattern": 4}, "c1": Color(0.78, 0.68, 0.48), "c2": Color(0.40, 0.42, 0.22)},
	"alt_005": {"name": "$gear_grey_pinstriped_capris$", "slot": "bacak", "price": 108, "rank": 0, "desc": "$gear_pinstriped_capris_brown_details$", "stats": {"melee": 0.04}, "look": {"pants_style": "kapri", "pants_pattern": 5}, "c1": Color(0.45, 0.45, 0.48), "c2": Color(0.42, 0.28, 0.18)},
	"alt_006": {"name": "$gear_olive_two_tone_below_knee$", "slot": "bacak", "price": 120, "rank": 0, "desc": "$gear_two_tone_below_knee_shorts$", "stats": {"def": 2}, "look": {"pants_style": "sort", "pants_pattern": 6}, "c1": Color(0.40, 0.42, 0.22), "c2": Color(0.78, 0.68, 0.48)},
	"alt_007": {"name": "$gear_purple_cuff_banded_wide_legged$", "slot": "bacak", "price": 132, "rank": 0, "desc": "$gear_cuff_banded_wide_legged_trousers$", "stats": {"speed": 0.03}, "look": {"pants_style": "bol", "pants_pattern": 7}, "c1": Color(0.38, 0.22, 0.50), "c2": Color(0.65, 0.12, 0.12)},
	"alt_008": {"name": "$gear_navy_patched_ninja_trousers$", "slot": "bacak", "price": 144, "rank": 0, "desc": "$gear_patched_ninja_trousers_brown_details$", "stats": {"hp": 10}, "look": {"pants_style": "ninja", "pants_pattern": 8}, "c1": Color(0.12, 0.16, 0.34), "c2": Color(0.42, 0.28, 0.18)},
	"alt_009": {"name": "$gear_white_cargo_pocket_wrapped_trousers$", "slot": "bacak", "price": 156, "rank": 0, "desc": "$gear_cargo_pocket_wrapped_trousers_black$", "stats": {"def": 1, "speed": 0.02}, "look": {"pants_style": "sargi", "pants_pattern": 9}, "c1": Color(0.90, 0.90, 0.88), "c2": Color(0.10, 0.10, 0.12)},
	"alt_010": {"name": "$gear_orange_spiral_wrapped_short_shorts$", "slot": "bacak", "price": 168, "rank": 0, "desc": "$gear_spiral_wrapped_short_shorts_purple$", "stats": {"melee": 0.04}, "look": {"pants_style": "kisa_sort", "pants_pattern": 10}, "c1": Color(0.92, 0.50, 0.14), "c2": Color(0.38, 0.22, 0.50)},
	"alt_011": {"name": "$gear_black_flame_cuff_long_trousers$", "slot": "bacak", "price": 180, "rank": 0, "desc": "$gear_flame_cuff_long_trousers_white$", "stats": {"def": 2}, "look": {"pants_style": "sivil", "pants_pattern": 11}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.90, 0.90, 0.88)},
	"alt_012": {"name": "$gear_brown_polka_dot_capris$", "slot": "bacak", "price": 192, "rank": 0, "desc": "$gear_polka_dot_capris_navy_details$", "stats": {"speed": 0.03}, "look": {"pants_style": "kapri", "pants_pattern": 12}, "c1": Color(0.42, 0.28, 0.18), "c2": Color(0.12, 0.16, 0.34)},
	"alt_013": {"name": "$gear_crimson_side_striped_below_knee$", "slot": "bacak", "price": 204, "rank": 1, "desc": "$gear_side_striped_below_knee_shorts$", "stats": {"hp": 10}, "look": {"pants_style": "sort", "pants_pattern": 1}, "c1": Color(0.65, 0.12, 0.12), "c2": Color(0.38, 0.22, 0.50)},
	"alt_014": {"name": "$gear_sand_knee_padded_wide_legged$", "slot": "bacak", "price": 216, "rank": 1, "desc": "$gear_knee_padded_wide_legged_trousers$", "stats": {"def": 1, "speed": 0.02}, "look": {"pants_style": "bol", "pants_pattern": 2}, "c1": Color(0.78, 0.68, 0.48), "c2": Color(0.40, 0.42, 0.22)},
	"alt_015": {"name": "$gear_grey_camouflage_ninja_trousers$", "slot": "bacak", "price": 228, "rank": 1, "desc": "$gear_camouflage_ninja_trousers_brown_details$", "stats": {"melee": 0.04}, "look": {"pants_style": "ninja", "pants_pattern": 3}, "c1": Color(0.45, 0.45, 0.48), "c2": Color(0.42, 0.28, 0.18)},
	"alt_016": {"name": "$gear_olive_checked_wrapped_trousers$", "slot": "bacak", "price": 240, "rank": 1, "desc": "$gear_checked_wrapped_trousers_sand_details$", "stats": {"def": 2}, "look": {"pants_style": "sargi", "pants_pattern": 4}, "c1": Color(0.40, 0.42, 0.22), "c2": Color(0.78, 0.68, 0.48)},
	"alt_017": {"name": "$gear_purple_pinstriped_short_shorts$", "slot": "bacak", "price": 252, "rank": 1, "desc": "$gear_pinstriped_short_shorts_crimson_details$", "stats": {"speed": 0.03}, "look": {"pants_style": "kisa_sort", "pants_pattern": 5}, "c1": Color(0.38, 0.22, 0.50), "c2": Color(0.65, 0.12, 0.12)},
	"alt_018": {"name": "$gear_navy_two_tone_long_trousers$", "slot": "bacak", "price": 264, "rank": 1, "desc": "$gear_two_tone_long_trousers_brown$", "stats": {"hp": 10}, "look": {"pants_style": "sivil", "pants_pattern": 6}, "c1": Color(0.12, 0.16, 0.34), "c2": Color(0.42, 0.28, 0.18)},
	"alt_019": {"name": "$gear_white_cuff_banded_capris$", "slot": "bacak", "price": 276, "rank": 1, "desc": "$gear_cuff_banded_capris_black_details$", "stats": {"def": 1, "speed": 0.02}, "look": {"pants_style": "kapri", "pants_pattern": 7}, "c1": Color(0.90, 0.90, 0.88), "c2": Color(0.10, 0.10, 0.12)},
	"alt_020": {"name": "$gear_orange_patched_below_knee_shorts$", "slot": "bacak", "price": 288, "rank": 1, "desc": "$gear_patched_below_knee_shorts_purple$", "stats": {"melee": 0.04}, "look": {"pants_style": "sort", "pants_pattern": 8}, "c1": Color(0.92, 0.50, 0.14), "c2": Color(0.38, 0.22, 0.50)},
	# --- ayak
	"deri_cizme": {"name": "$gear_leather_boots$", "slot": "ayak", "price": 220, "rank": 0, "desc": "$gear_thick_boots_reaching_up_calf$", "stats": {"def": 3}, "look": {"foot_style": "cizme"}, "c1": Color(0.28, 0.2, 0.14), "c2": Color(0.28, 0.2, 0.14)},
	"zirhli_cizme": {"name": "$gear_armored_boots$", "slot": "ayak", "price": 520, "rank": 2, "desc": "$gear_heavy_metal_plated_boots$", "stats": {"def": 6, "speed": -0.02}, "look": {"foot_style": "cizme"}, "c1": Color(0.35, 0.36, 0.4), "c2": Color(0.35, 0.36, 0.4)},
	"yuksek_sandal": {"name": "$gear_knee_wrapped_sandals$", "slot": "ayak", "price": 140, "rank": 0, "desc": "$gear_bandaged_sandals_wrapping_leg_up$", "stats": {"speed": 0.04, "melee": 0.02}, "look": {"foot_style": "yuksek_sandal"}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.92, 0.92, 0.9)},
	"siyah_tabi": {"name": "$gear_black_tabi$", "slot": "ayak", "price": 220, "rank": 1, "desc": "$gear_dark_tabi_for_silent_steps$", "stats": {"speed": 0.06}, "look": {"foot_style": "tabi"}, "c1": Color(0.06, 0.06, 0.08), "c2": Color(0.92, 0.92, 0.9)},
	"ayak_001": {"name": "$gear_toe_capped_ninja_sandals$", "slot": "ayak", "price": 60, "rank": 0, "desc": "$gear_metal_toe_cap_adds_power$", "stats": {"melee": 0.03}, "look": {"foot_style": "sandal", "foot_pattern": 1}, "c1": Color(0.12, 0.14, 0.30), "c2": Color(0.70, 0.72, 0.76)},
	"ayak_002": {"name": "$gear_contrast_soled_tabi$", "slot": "ayak", "price": 78, "rank": 0, "desc": "$gear_silent_tabi_wrapping_foot_with$", "stats": {"speed": 0.03}, "look": {"foot_style": "tabi", "foot_pattern": 7}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.85, 0.82, 0.75)},
	"ayak_003": {"name": "$gear_cross_laced_tabi$", "slot": "ayak", "price": 96, "rank": 0, "desc": "$gear_white_tabi_cross_laced_up$", "stats": {"speed": 0.02, "def": 1}, "look": {"foot_style": "tabi", "foot_pattern": 2}, "c1": Color(0.90, 0.90, 0.88), "c2": Color(0.15, 0.15, 0.18)},
	"ayak_004": {"name": "$gear_leather_ankle_boots$", "slot": "ayak", "price": 114, "rank": 0, "desc": "$gear_soft_leather_boots_that_wrap$", "stats": {"def": 2}, "look": {"foot_style": "bilek_bot", "foot_pattern": 0}, "c1": Color(0.38, 0.25, 0.15), "c2": Color(0.20, 0.14, 0.10)},
	"ayak_005": {"name": "$gear_laced_ankle_boots$", "slot": "ayak", "price": 132, "rank": 0, "desc": "$gear_light_boots_cross_laced_at$", "stats": {"speed": 0.03}, "look": {"foot_style": "bilek_bot", "foot_pattern": 2}, "c1": Color(0.15, 0.15, 0.17), "c2": Color(0.85, 0.85, 0.80)},
	"ayak_006": {"name": "$gear_riveted_ankle_boots$", "slot": "ayak", "price": 150, "rank": 0, "desc": "$gear_sturdy_boots_with_metal_rivets$", "stats": {"def": 3}, "look": {"foot_style": "bilek_bot", "foot_pattern": 8}, "c1": Color(0.20, 0.18, 0.16), "c2": Color(0.60, 0.60, 0.62)},
	"ayak_007": {"name": "$gear_tall_boots$", "slot": "ayak", "price": 168, "rank": 0, "desc": "$gear_warrior_boots_with_crimson_band$", "stats": {"def": 2, "hp": 10}, "look": {"foot_style": "cizme", "foot_pattern": 3}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.55, 0.12, 0.12)},
	"ayak_008": {"name": "$gear_striped_boots$", "slot": "ayak", "price": 186, "rank": 0, "desc": "$gear_horizontally_striped_travelling_boots$", "stats": {"speed": 0.02, "def": 1}, "look": {"foot_style": "cizme", "foot_pattern": 4}, "c1": Color(0.25, 0.30, 0.45), "c2": Color(0.85, 0.85, 0.82)},
	"ayak_009": {"name": "$gear_knee_boots$", "slot": "ayak", "price": 204, "rank": 0, "desc": "$gear_tall_black_boots_reaching_knee$", "stats": {"def": 3}, "look": {"foot_style": "diz_cizme", "foot_pattern": 0}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.30, 0.30, 0.33)},
	"ayak_010": {"name": "$gear_fur_trimmed_snow_boots$", "slot": "ayak", "price": 222, "rank": 0, "desc": "$gear_fur_lined_boots_land_snows$", "stats": {"def": 3, "hp": 15}, "look": {"foot_style": "diz_cizme", "foot_pattern": 6}, "c1": Color(0.45, 0.35, 0.25), "c2": Color(0.90, 0.88, 0.84)},
	"ayak_011": {"name": "$gear_laced_knee_boots$", "slot": "ayak", "price": 240, "rank": 1, "desc": "$gear_long_boots_laced_up_knee$", "stats": {"def": 2, "speed": 0.02}, "look": {"foot_style": "diz_cizme", "foot_pattern": 2}, "c1": Color(0.30, 0.20, 0.12), "c2": Color(0.12, 0.10, 0.08)},
	"ayak_012": {"name": "$gear_samurai_armored_greaves$", "slot": "ayak", "price": 258, "rank": 1, "desc": "$gear_samurai_greaves_that_protect_shin$", "stats": {"def": 5, "speed": -0.02}, "look": {"foot_style": "zirhli_tozluk", "foot_pattern": 5}, "c1": Color(0.25, 0.12, 0.10), "c2": Color(0.60, 0.60, 0.62)},
	"ayak_013": {"name": "$gear_riveted_armored_greaves$", "slot": "ayak", "price": 276, "rank": 1, "desc": "$gear_heavy_iron_riveted_greaves$", "stats": {"def": 6, "speed": -0.03}, "look": {"foot_style": "zirhli_tozluk", "foot_pattern": 8}, "c1": Color(0.15, 0.15, 0.18), "c2": Color(0.55, 0.55, 0.60)},
	"ayak_014": {"name": "$gear_wrapped_travelling_boots$", "slot": "ayak", "price": 294, "rank": 1, "desc": "$gear_leather_boots_bandaged_up_calf$", "stats": {"speed": 0.03, "hp": 10}, "look": {"foot_style": "sargili_bot", "foot_pattern": 0}, "c1": Color(0.40, 0.32, 0.22), "c2": Color(0.90, 0.88, 0.82)},
	"ayak_015": {"name": "$gear_crimson_wrapped_boots$", "slot": "ayak", "price": 312, "rank": 1, "desc": "$gear_black_boots_with_crimson_wraps$", "stats": {"melee": 0.04}, "look": {"foot_style": "sargili_bot", "foot_pattern": 7}, "c1": Color(0.10, 0.10, 0.12), "c2": Color(0.65, 0.10, 0.10)},
	"ayak_016": {"name": "$gear_toe_capped_knee_boots$", "slot": "ayak", "price": 330, "rank": 1, "desc": "$gear_tall_boots_with_metal_covered$", "stats": {"def": 4}, "look": {"foot_style": "diz_cizme", "foot_pattern": 1}, "c1": Color(0.20, 0.22, 0.28), "c2": Color(0.70, 0.72, 0.76)},
	"ayak_017": {"name": "$gear_striped_high_sandals$", "slot": "ayak", "price": 348, "rank": 1, "desc": "$gear_striped_sandals_tied_up_calf$", "stats": {"speed": 0.04}, "look": {"foot_style": "yuksek_sandal", "foot_pattern": 4}, "c1": Color(0.15, 0.18, 0.35), "c2": Color(0.90, 0.90, 0.88)},
	"ayak_018": {"name": "$gear_straw_zori_2$", "slot": "ayak", "price": 366, "rank": 2, "desc": "$gear_traditional_zori_with_straw_soles$", "stats": {"chakra": 10}, "look": {"foot_style": "zori", "foot_pattern": 7}, "c1": Color(0.80, 0.70, 0.45), "c2": Color(0.30, 0.20, 0.12)},
	"ayak_019": {"name": "$gear_fur_ankle_boots$", "slot": "ayak", "price": 384, "rank": 2, "desc": "$gear_winter_boots_with_fur_lined$", "stats": {"hp": 15}, "look": {"foot_style": "bilek_bot", "foot_pattern": 6}, "c1": Color(0.30, 0.22, 0.16), "c2": Color(0.90, 0.88, 0.84)},
	"ayak_020": {"name": "$gear_metal_plated_boots$", "slot": "ayak", "price": 402, "rank": 2, "desc": "$gear_anbu_boots_with_metal_plates$", "stats": {"def": 4, "speed": 0.01}, "look": {"foot_style": "cizme", "foot_pattern": 5}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.60, 0.60, 0.62)},
	# --- yelek / zırh
	"kok_yelek": {"name": "$gear_root_unit_vest$", "slot": "zirh", "price": 0, "rank": 4, "desc": "$gear_jet_black_secret_unit_vest$", "stats": {"def": 11, "speed": 0.04}, "look": {"vest_style": 7}, "c1": Color(0.1, 0.1, 0.12)},
	"zincir_yelek": {"name": "$gear_chainmail_vest$", "slot": "zirh", "price": 600, "rank": 1, "desc": "$gear_metal_vest_woven_ring_by$", "stats": {"def": 9, "speed": -0.02}, "look": {"vest_style": 8}, "c1": Color(0.55, 0.57, 0.6)},
	"kayis_kosum": {"name": "$gear_strap_harness$", "slot": "zirh", "price": 90, "rank": 0, "desc": "$gear_crossed_leather_straps_chest_waist$", "stats": {"def": 2, "melee": 0.03}, "look": {"vest_style": 9}, "c1": Color(0.35, 0.24, 0.15)},
	"deri_pul_zirh": {"name": "$gear_leather_scale_armor$", "slot": "zirh", "price": 720, "rank": 2, "desc": "$gear_light_armor_covered_rows_leather$", "stats": {"def": 11, "hp": 20, "speed": -0.02}, "look": {"vest_style": 10}, "c1": Color(0.42, 0.28, 0.18)},
	"gogus_plakasi": {"name": "$gear_chest_plate$", "slot": "zirh", "price": 480, "rank": 1, "desc": "$gear_light_metal_plate_covering_only$", "stats": {"def": 7, "speed": 0.01}, "look": {"vest_style": 11}, "c1": Color(0.6, 0.62, 0.66)},
	"lamel_gogus": {"name": "$gear_shoulderless_lamellar_breastplate$", "slot": "zirh", "price": 900, "rank": 2, "desc": "$gear_grey_horizontal_lamellar_armor_covering$", "stats": {"def": 12, "hp": 25, "speed": -0.02}, "look": {"vest_style": 6, "no_pads": true}, "c1": Color(0.72, 0.72, 0.76)},
	"lake_zirh": {"name": "$gear_crimson_lacquered_armor$", "slot": "zirh", "price": 1800, "rank": 3, "desc": "$gear_red_lacquered_lamellar_armor_with$", "stats": {"def": 20, "hp": 45, "speed": -0.05}, "look": {"vest_style": 6}, "c1": Color(0.55, 0.1, 0.1)},
	"ame_yelek": {"name": "$gear_rain_village_vest$", "slot": "zirh", "price": 700, "rank": 2, "desc": "$gear_grey_vest_with_moisture_proof$", "stats": {"def": 8, "chakra": 15}, "look": {"vest_style": 2}, "c1": Color(0.45, 0.48, 0.52)},
	"jonin_koyu": {"name": "$gear_night_tactical_vest$", "slot": "zirh", "price": 900, "rank": 2, "desc": "$gear_dark_olive_vest_with_scroll$", "stats": {"def": 10, "speed": 0.02}, "look": {"vest_style": 0}, "c1": Color(0.2, 0.26, 0.18)},
	# --- dış giysi
	"ciplak": {"name": "$gear_shirtless$", "slot": "govde", "price": 0, "rank": 0, "desc": "$gear_nothing_worn_top$", "stats": {}, "look": {"top_style": "yok"}, "c1": Color(0.9, 0.75, 0.6)},
	"keiko_gi": {"name": "$gear_keiko_gi_top$", "slot": "govde", "price": 220, "rank": 0, "desc": "$gear_wide_short_sleeved_white_training$", "stats": {"melee": 0.05, "speed": 0.02}, "look": {"top_style": "gi", "wide_sleeve": true, "kg": {"inner": Color(0.62, 0.8, 0.95), "tasuki": Color(0.96, 0.76, 0.16)}}, "c1": Color(0.96, 0.96, 0.97), "c2": Color(0.9, 0.9, 0.92)},
	"keiko_gi_kirmizi": {"name": "$gear_keiko_gi_top_red_collar$", "slot": "govde", "price": 220, "rank": 0, "desc": "$gear_wide_short_sleeved_white_training_2$", "stats": {"melee": 0.03, "chakra": 15}, "look": {"top_style": "gi", "wide_sleeve": true, "kg": {"inner": Color(0.6, 0.1, 0.14), "tasuki": Color(0.96, 0.76, 0.16)}}, "c1": Color(0.96, 0.96, 0.97), "c2": Color(0.9, 0.9, 0.92)},
	"genis_kol_kimono_fiyonk": {"name": "$gear_wide_short_sleeved_kimono_bow$", "slot": "govde", "price": 230, "rank": 0, "desc": "$gear_white_kimono_top_with_wide$", "stats": {"melee": 0.04, "chakra": 10}, "look": {"top_style": "gi", "wide_sleeve": true, "kg": {"inner": Color(0.75, 0.15, 0.2), "no_tasuki": true}, "front_bow": Color(0.72, 0.2, 0.42)}, "c1": Color(0.96, 0.95, 0.95), "c2": Color(0.9, 0.9, 0.92)},
	"keiko_hakama": {"name": "$gear_training_hakama$", "slot": "bacak", "price": 300, "rank": 0, "desc": "$gear_high_waisted_wide_legged_hakama$", "stats": {"def": 3, "melee": 0.03}, "look": {"pants_style": "kisa_sort", "hakama": true, "hakama_cut": "genis", "pants_pattern": 22}, "c1": Color(0.12, 0.22, 0.7), "c2": Color(0.96, 0.96, 0.97)},
	"pilili_etek": {"name": "$gear_pleated_hakama_skirt$", "slot": "bacak", "price": 260, "rank": 0, "desc": "$gear_high_waisted_pleated_short_skirt$", "stats": {"speed": 0.04}, "look": {"pants_style": "kisa_sort", "pleat_skirt": true, "pants_pattern": 23}, "c1": Color(0.7, 0.1, 0.12), "c2": Color(0.96, 0.96, 0.97)},
	"tabi_zori": {"name": "$gear_tabi_zori$", "slot": "ayak", "price": 90, "rank": 0, "desc": "$gear_white_tabi_socks_up_calf$", "stats": {"speed": 0.03}, "look": {"foot_style": "tabi", "foot_pattern": 12, "anbu_leg": "corap_kisa"}, "c1": Color(0.96, 0.96, 0.97), "c2": Color(0.15, 0.25, 0.7)},
	"tabi_zori_uzun": {"name": "$gear_over_knee_tabi_zori$", "slot": "ayak", "price": 110, "rank": 0, "desc": "$gear_white_over_knee_socks_with$", "stats": {"speed": 0.04}, "look": {"foot_style": "tabi", "foot_pattern": 12, "anbu_leg": "corap_dz"}, "c1": Color(0.96, 0.96, 0.97), "c2": Color(0.7, 0.1, 0.12)},
	"kolsuz_fermuar": {"name": "$gear_diagonal_zip_sleeveless_top$", "slot": "govde", "price": 110, "rank": 0, "desc": "$gear_high_collared_sleeveless_top_zip$", "stats": {"speed": 0.03, "melee": 0.03}, "look": {"top_style": "kolsuz", "top_pattern": 36}, "c1": Color(0.7, 0.12, 0.14), "c2": Color(0.7, 0.12, 0.14)},
	"dirseklik": {"name": "$gear_elbow_guards$", "slot": "kol", "price": 70, "rank": 0, "desc": "$gear_cloth_guard_wrapping_elbow$", "stats": {"def": 2}, "look": {"elbow_pads": Color(0.92, 0.72, 0.8)}, "c1": Color(0.92, 0.72, 0.8)},
	"mini_etek": {"name": "$gear_miniskirt$", "slot": "bacak", "price": 140, "rank": 0, "desc": "$gear_line_short_skirt_ending_above$", "stats": {"speed": 0.04}, "look": {"pants_style": "kisa_sort", "skirt": 1}, "c1": Color(0.35, 0.22, 0.15)},
	"isikli_tulum": {"name": "$gear_glowing_line_bodysuit_top$", "slot": "govde", "price": 260, "rank": 0, "desc": "$gear_tight_black_bodysuit_top_glowing$", "stats": {"speed": 0.05}, "look": {"top_style": "yakali_uzun", "top_pattern": 39}, "c1": Color(0.07, 0.07, 0.09), "c2": Color(0.07, 0.07, 0.09)},
	"isikli_pant": {"name": "$gear_glowing_line_bodysuit_bottoms$", "slot": "bacak", "price": 200, "rank": 0, "desc": "$gear_tight_black_bodysuit_bottoms_glowing$", "stats": {"speed": 0.04}, "look": {"pants_style": "sivil", "pants_pattern": 27}, "c1": Color(0.07, 0.07, 0.09), "c2": Color(1.0, 0.86, 0.95)},
	"chunin_yelek_acik": {"name": "$gear_konoha_tactical_vest_open$", "slot": "zirh", "price": 0, "rank": 2, "desc": "$gear_chunin_jonin_vest_left_unzipped$", "stats": {"def": 9, "hp": 20, "speed": 0.02}, "look": {"vest_style": 0, "vest_open": true, "waist_belt": Color(0.75, 0.12, 0.14)}, "c1": Color(0.45, 0.6, 0.4)},
	"file_kollu_tisort": {"name": "$gear_mesh_cuffed_t_shirt_shawl$", "slot": "govde", "price": 160, "rank": 0, "desc": "$gear_short_sleeved_black_bodysuit_top$", "stats": {"def": 2, "chakra": 15}, "look": {"top_style": "tisort", "top_pattern": 41, "drape_sash": Color(0.9, 0.88, 0.82)}, "c1": Color(0.14, 0.1, 0.12), "c2": Color(0.14, 0.1, 0.12)},
	"kisa_kimono_haku": {"name": "$gear_white_piped_short_kimono$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_short_blue_kimono_reaching_thigh$", "stats": {"chakra": 25, "speed": 0.04}, "look": {"outer_style": "kisa_kimono", "outer_pattern": 0, "holster": false, "kk": {"obi": Color(0.4, 0.28, 0.18), "collar": Color(0.95, 0.95, 0.94), "sleeve": Color(0.95, 0.95, 0.94)}}, "c1": Color(0.14, 0.2, 0.5), "c2": Color(0.14, 0.2, 0.5)},
	"cizgili_hakama": {"name": "$gear_striped_hakama$", "slot": "bacak", "price": 340, "rank": 0, "desc": "$gear_dark_hakama_with_fine_vertical$", "stats": {"def": 3}, "look": {"pants_style": "sivil", "hakama": true, "pants_pattern": 5}, "c1": Color(0.24, 0.24, 0.26), "c2": Color(0.12, 0.12, 0.13)},
	"yakali_uzun_cizgi": {"name": "$gear_striped_high_collar_bodysuit_top$", "slot": "govde", "price": 120, "rank": 0, "desc": "$gear_long_sleeved_high_collared_bodysuit$", "stats": {"def": 2}, "look": {"top_style": "yakali_uzun", "top_pattern": 9}, "c1": Color(0.23, 0.2, 0.19), "c2": Color(0.14, 0.12, 0.12)},
	"uzun_balikci": {"name": "$gear_long_turtleneck_sweater_gi_vest$", "slot": "govde", "price": 260, "rank": 0, "desc": "$gear_red_turtleneck_sweater_reaching_thigh$", "stats": {"def": 4, "hp": 30}, "look": {"top_style": "yakali_uzun", "top_pattern": 2, "gi_yelek": Color(0.5, 0.5, 0.52), "sweater_hem": Color(0.7, 0.12, 0.2)}, "c1": Color(0.7, 0.12, 0.2), "c2": Color(0.6, 0.1, 0.17)},
	"kimono_genis_kol": {"name": "$gear_wide_sleeved_kimono_bow$", "slot": "govde", "price": 260, "rank": 0, "desc": "$gear_kimono_top_with_very_wide$", "stats": {"chakra": 25}, "look": {"top_style": "kimono", "wide_sleeve_long": true, "front_bow": Color(0.96, 0.92, 0.75)}, "c1": Color(0.92, 0.62, 0.22), "c2": Color(0.96, 0.92, 0.75)},
	"buyuk_parsomen": {"name": "$gear_giant_scroll$", "slot": "kol", "price": 400, "rank": 2, "desc": "$gear_giant_sealing_scroll_tied_horizontally$", "stats": {"chakra": 40}, "look": {"back_scroll": true}, "c1": Color(0.94, 0.94, 0.96)},
	"zirh_onluk": {"name": "$gear_armor_apron_rope_belt$", "slot": "kol", "price": 300, "rank": 1, "desc": "$gear_laced_olive_green_armor_apron$", "stats": {"def": 5}, "look": {"holster": false, "armor_apron": Color(0.45, 0.5, 0.42)}, "c1": Color(0.45, 0.5, 0.42)},
	"file_ninja_pant": {"name": "$gear_ninja_trousers_with_mesh_stockings$", "slot": "bacak", "price": 120, "rank": 0, "desc": "$gear_ninja_trousers_ending_at_calf$", "stats": {"def": 2, "speed": 0.02}, "look": {"pants_style": "ninja", "leg_fishnet": true}, "c1": Color(0.15, 0.15, 0.3)},
	"uzun_robe": {"name": "$gear_open_front_long_robe$", "slot": "dis", "price": 520, "rank": 2, "desc": "$gear_dark_green_robe_reaching_ankles$", "stats": {"chakra": 35, "def": 4}, "look": {"outer_style": "uzun_robe", "outer_pattern": 0, "holster": false}, "c1": Color(0.1, 0.16, 0.12), "c2": Color(0.1, 0.16, 0.12)},
	"uzun_robe_obili": {"name": "$gear_long_tied_sash_open_front$", "slot": "dis", "price": 520, "rank": 2, "desc": "$gear_dark_green_robe_reaching_ankles$", "stats": {"chakra": 35, "def": 4}, "look": {"robe_obi_col": Color(0.92, 0.45, 0.12), "outer_style": "uzun_robe", "outer_pattern": 0, "holster": false}, "c1": Color(0.1, 0.16, 0.12), "c2": Color(0.1, 0.16, 0.12)},
	"uzun_robe_capraz": {"name": "$gear_cross_sash_open_front_robe$", "slot": "dis", "price": 520, "rank": 2, "desc": "$gear_long_open_front_robe_reaching$", "stats": {"chakra": 35, "def": 4}, "look": {"robe_sash_diag": true, "outer_style": "uzun_robe", "outer_pattern": 0, "holster": false}, "c1": Color(0.1, 0.16, 0.12), "c2": Color(0.1, 0.16, 0.12)},
	"buyuk_kapusonlu": {"name": "$gear_loose_hoodie$", "slot": "dis", "price": 240, "rank": 0, "desc": "$gear_loose_yellow_hoodie_reaching_thigh$", "stats": {"hp": 25}, "look": {"outer_style": "buyuk_kapusonlu", "outer_pattern": 0, "holster": false}, "c1": Color(0.96, 0.82, 0.42), "c2": Color(0.96, 0.82, 0.42)},
	"yaprak_etek": {"name": "$gear_layered_leaf_skirt$", "slot": "bacak", "price": 160, "rank": 0, "desc": "$gear_light_blue_jagged_layer_top$", "stats": {"speed": 0.04}, "look": {"pants_style": "kisa_sort", "petal_skirt": {"a": Color(0.75, 0.88, 0.95), "b": Color(0.95, 0.55, 0.62)}}, "c1": Color(0.15, 0.15, 0.17)},
	"hinata_ceket_acik": {"name": "$gear_loose_hooded_jacket_open$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_unzipped_lavender_white_hooded_jacket$", "stats": {"chakra": 20, "speed": 0.03}, "look": {"outer_style": "hinata_ceket", "outer_pattern": 31, "hc_open": true}, "c1": Color(0.62, 0.58, 0.85), "c2": Color(0.95, 0.95, 0.96)},
	"file_sutyen": {"name": "$gear_mesh_top$", "slot": "govde", "price": 90, "rank": 0, "desc": "$gear_mesh_top_wrapping_chest_midriff$", "stats": {"speed": 0.04}, "look": {"top_style": "kolsuz", "top_pattern": 43}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.12, 0.12, 0.14)},
	"kot_sort": {"name": "$gear_belted_denim_shorts$", "slot": "bacak", "price": 110, "rank": 0, "desc": "$gear_blue_denim_shorts_with_rolled$", "stats": {"speed": 0.04}, "look": {"pants_style": "kisa_sort", "waist_belt": Color(0.12, 0.16, 0.32)}, "c1": Color(0.22, 0.4, 0.68)},
	"cizgili_kolsuz": {"name": "$gear_striped_sleeveless_top_wide_obi$", "slot": "govde", "price": 160, "rank": 0, "desc": "$gear_vertically_striped_high_collared_sleeveless$", "stats": {"chakra": 20, "speed": 0.03}, "look": {"top_style": "kolsuz", "top_pattern": 9, "wide_obi": Color(0.24, 0.2, 0.36)}, "c1": Color(0.8, 0.75, 0.92), "c2": Color(0.62, 0.55, 0.8)},
	"savas_ceketi_kisa_kol": {"name": "$gear_elbow_sleeved_battle_jacket$", "slot": "dis", "price": 220, "rank": 0, "desc": "$gear_plain_dark_battle_jacket_with$", "stats": {"def": 3, "hp": 15}, "look": {"outer_style": "kisa_kollu_kazak", "outer_pattern": 0, "holster": false, "kazak_plain": true}, "c1": Color(0.14, 0.14, 0.24), "c2": Color(0.14, 0.14, 0.24)},
	"kisa_kollu_kazak": {"name": "$gear_short_sleeved_sweater$", "slot": "dis", "price": 200, "rank": 0, "desc": "$gear_wide_necked_pink_sweater_reaching$", "stats": {"hp": 20}, "look": {"outer_style": "kisa_kollu_kazak", "outer_pattern": 0, "holster": false}, "c1": Color(0.95, 0.75, 0.82), "c2": Color(0.95, 0.75, 0.82)},
	"cizgili_uzun_etek_kapri": {"name": "$gear_striped_long_skirt_capris$", "slot": "bacak", "price": 180, "rank": 0, "desc": "$gear_grey_line_skirt_with_pink$", "stats": {"chakra": 15}, "look": {"pants_style": "kapri", "long_skirt": Color(0.86, 0.85, 0.86)}, "c1": Color(0.24, 0.24, 0.28)},
	"gelinlik": {"name": "$gear_black_wedding_gown$", "slot": "dis", "price": 900, "rank": 0, "desc": "$gear_floor_length_two_tone_black$", "stats": {"chakra": 40, "hp": 20}, "look": {"outer_style": "gelinlik", "outer_pattern": 0, "holster": false}, "c1": Color(0.14, 0.1, 0.18), "c2": Color(0.14, 0.1, 0.18)},
	"hiruzen_aks": {"name": "$gear_pauldrons_armored_bracer$", "slot": "kol", "price": 220, "rank": 3, "desc": "$gear_grey_pauldrons_both_shoulders_greenish$", "stats": {"def": 4}, "look": {"hiruzen_aks": Color(0.6, 0.62, 0.66)}, "c1": Color(0.6, 0.62, 0.66)},
	"gi_file_kol": {"name": "$gear_mesh_sleeved_gi_top$", "slot": "govde", "price": 140, "rank": 0, "desc": "$gear_black_gi_top_with_elbow$", "stats": {"def": 2, "melee": 0.03}, "look": {"top_style": "uzun", "top_pattern": 45, "leg_fishnet": true}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.1, 0.1, 0.12)},
	"sarma_mini": {"name": "$gear_short_wrap_skirt$", "slot": "dis", "price": 160, "rank": 0, "desc": "$gear_plain_purple_wrap_skirt_ending$", "stats": {"speed": 0.04}, "look": {"outer_style": "sarma_mini", "outer_pattern": 33, "holster": true}, "c1": Color(0.4, 0.2, 0.55), "c2": Color(0.4, 0.2, 0.55)},
	"karin_sargi_ust": {"name": "$gear_sleeveless_crop_top_belly_wrap$", "slot": "govde", "price": 110, "rank": 0, "desc": "$gear_high_necked_sleeveless_purple_crop$", "stats": {"speed": 0.03}, "look": {"top_style": "kolsuz", "top_pattern": 32, "belly_wraps": Color(0.94, 0.94, 0.92), "waist_belt": Color(0.2, 0.28, 0.6)}, "c1": Color(0.4, 0.2, 0.55), "c2": Color(0.4, 0.2, 0.55)},
	"inojin_ceket": {"name": "$gear_strapped_short_jacket$", "slot": "dis", "price": 220, "rank": 0, "desc": "$gear_short_sleeved_black_jacket_ending$", "stats": {"speed": 0.04, "chakra": 10}, "look": {"outer_style": "inojin_ceket", "outer_pattern": 0, "holster": true}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.1, 0.1, 0.12)},
	"isshiki_palto": {"name": "$gear_high_collared_white_coat$", "slot": "dis", "price": 900, "rank": 2, "desc": "$gear_open_white_coat_reaching_knee$", "stats": {"chakra": 45, "def": 3}, "look": {"outer_style": "isshiki_palto", "outer_pattern": 0, "holster": false}, "c1": Color(0.93, 0.93, 0.95), "c2": Color(0.62, 0.08, 0.14)},
	"itachi_tunik": {"name": "$gear_short_sleeved_tunic_sash$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_boxy_short_sleeved_tunic_reaching$", "stats": {"speed": 0.04, "chakra": 15}, "look": {"outer_style": "itachi_tunik", "outer_pattern": 0, "holster": false}, "c1": Color(0.2, 0.3, 0.55), "c2": Color(0.2, 0.3, 0.55)},
	"edo_cubbe": {"name": "$gear_hooded_zip_robe$", "slot": "dis", "price": 520, "rank": 2, "desc": "$gear_burgundy_robe_reaching_calf_khaki$", "stats": {"chakra": 35, "def": 3}, "look": {"outer_style": "edo_cubbe", "outer_pattern": 0, "holster": false}, "c1": Color(0.4, 0.08, 0.14), "c2": Color(0.7, 0.62, 0.45)},
	"kolsuz_trench": {"name": "$gear_sleeveless_long_trench_coat$", "slot": "dis", "price": 320, "rank": 0, "desc": "$gear_sleeveless_navy_trench_coat_reaching$", "stats": {"def": 4, "speed": 0.02}, "look": {"outer_style": "kolsuz_trench", "outer_pattern": 0, "holster": true}, "c1": Color(0.12, 0.2, 0.3), "c2": Color(0.12, 0.2, 0.3)},
	"jigen_cubbe": {"name": "$gear_striped_long_robe_sash$", "slot": "dis", "price": 1200, "rank": 3, "desc": "$gear_white_robe_reaching_ankles_opening$", "stats": {"chakra": 50, "def": 4}, "look": {"outer_style": "jigen_cubbe", "outer_pattern": 0, "holster": false}, "c1": Color(0.93, 0.93, 0.92), "c2": Color(0.08, 0.08, 0.1)},
	"sennin_yelek": {"name": "$gear_spotted_long_vest$", "slot": "dis", "price": 700, "rank": 2, "desc": "$gear_open_sleeveless_red_vest_reaching$", "stats": {"chakra": 35, "def": 4}, "look": {"outer_style": "sennin_yelek", "outer_pattern": 0, "holster": false}, "c1": Color(0.66, 0.12, 0.14), "c2": Color(0.95, 0.8, 0.25)},
	"kaguya_kimono": {"name": "$gear_bell_sleeved_floor_kimono$", "slot": "dis", "price": 1500, "rank": 3, "desc": "$gear_floor_length_white_kimono_with$", "stats": {"chakra": 60}, "look": {"outer_style": "kaguya_kimono", "outer_pattern": 0, "holster": false}, "c1": Color(0.95, 0.94, 0.92), "c2": Color(0.95, 0.94, 0.92)},
	"rokudaime_cubbe": {"name": "$gear_sixth_kage_robe$", "slot": "dis", "price": 0, "rank": 6, "desc": "$gear_closed_off_white_robe_reaching$", "stats": {"def": 10, "chakra": 60, "hp": 40}, "look": {"outer_style": "rokudaime_cubbe", "outer_pattern": 0, "holster": false}, "c1": Color(0.9, 0.9, 0.88), "c2": Color(0.9, 0.9, 0.88)},
	"kawaki_palto": {"name": "$gear_sleeveless_long_coat_collared$", "slot": "dis", "price": 420, "rank": 1, "desc": "$gear_open_sleeveless_blue_coat_reaching$", "stats": {"def": 4, "speed": 0.02}, "look": {"outer_style": "kawaki_palto", "outer_pattern": 0, "holster": true}, "c1": Color(0.16, 0.3, 0.6), "c2": Color(0.5, 0.65, 0.85)},
	"kawaki_okul": {"name": "$gear_sleeveless_flared_coat$", "slot": "dis", "price": 380, "rank": 0, "desc": "$gear_open_sleeveless_blue_coat_flaring$", "stats": {"def": 4, "speed": 0.02}, "look": {"outer_style": "kawaki_okul", "outer_pattern": 0, "holster": true}, "c1": Color(0.2, 0.36, 0.6), "c2": Color(0.5, 0.65, 0.85)},
	"kawaki_ruro": {"name": "$gear_sleeveless_travellers_vest_scarf$", "slot": "dis", "price": 220, "rank": 0, "desc": "$gear_open_sleeveless_dark_purple_vest$", "stats": {"def": 3, "speed": 0.03}, "look": {"outer_style": "kawaki_ruro", "outer_pattern": 0, "holster": true}, "c1": Color(0.22, 0.2, 0.32), "c2": Color(0.3, 0.22, 0.4)},
	"kukla_onluk": {"name": "$gear_waist_apron_straps$", "slot": "dis", "price": 240, "rank": 0, "desc": "$gear_black_apron_from_waist_thigh$", "stats": {"def": 3, "chakra": 15}, "look": {"outer_style": "kukla_onluk", "outer_pattern": 0, "holster": false}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.55, 0.1, 0.16)},
	"kaguya_cubbe": {"name": "$gear_floor_length_open_white_robe$", "slot": "dis", "price": 1500, "rank": 3, "desc": "$gear_pure_white_robe_falling_from$", "stats": {"chakra": 60}, "look": {"outer_style": "kaguya_cubbe", "outer_pattern": 0, "holster": false}, "c1": Color(0.96, 0.96, 0.95), "c2": Color(0.96, 0.96, 0.95)},
	"haku_yukata": {"name": "$gear_swirl_spotted_yukata$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_pale_pink_yukata_reaching_below$", "stats": {"chakra": 25}, "look": {"outer_style": "haku_yukata", "outer_pattern": 0, "holster": false}, "c1": Color(0.95, 0.86, 0.87), "c2": Color(0.85, 0.35, 0.35)},
	"savas_cubbe": {"name": "$gear_high_collared_battle_robe$", "slot": "dis", "price": 900, "rank": 2, "desc": "$gear_dark_robe_reaching_calf_opening$", "stats": {"chakra": 40, "def": 5}, "look": {"outer_style": "savas_cubbe", "outer_pattern": 0, "holster": false}, "c1": Color(0.16, 0.18, 0.38), "c2": Color(0.16, 0.18, 0.38)},
	"savas_cubbe_obi": {"name": "$gear_young_warriors_robe_with_obi$", "slot": "dis", "price": 700, "rank": 1, "desc": "$gear_purple_robe_reaching_calf_wide$", "stats": {"chakra": 35, "def": 4}, "look": {"outer_style": "savas_cubbe", "outer_pattern": 0, "holster": false, "robe_obi": Color(0.6, 0.58, 0.62)}, "c1": Color(0.4, 0.3, 0.5), "c2": Color(0.4, 0.3, 0.5)},
	"mei_elbise": {"name": "$gear_slit_long_blue_dress$", "slot": "dis", "price": 800, "rank": 2, "desc": "$gear_off_shoulder_blue_dress_reaching$", "stats": {"chakra": 40}, "look": {"outer_style": "mei_elbise", "outer_pattern": 0, "holster": false}, "c1": Color(0.12, 0.3, 0.8), "c2": Color(0.12, 0.3, 0.8)},
	"savas_cubbe_kurucu": {"name": "$gear_crimson_striped_founders_robe$", "slot": "dis", "price": 900, "rank": 2, "desc": "$gear_high_collared_black_robe_reaching$", "stats": {"chakra": 45, "def": 4}, "look": {"outer_style": "savas_cubbe", "outer_pattern": 0, "holster": false, "robe_obi": Color(0.26, 0.28, 0.34), "robe_stripe": Color(0.75, 0.1, 0.12)}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.08, 0.08, 0.1)},
	"hokage_haori": {"name": "$gear_fourth_hokage_haori$", "slot": "dis", "price": 1400, "rank": 6, "desc": "$gear_open_white_haori_reaching_knee$", "stats": {"chakra": 45, "def": 4}, "look": {"outer_style": "hokage_haori", "outer_pattern": 2, "holster": true}, "c1": Color(0.94, 0.93, 0.9), "c2": Color(0.85, 0.18, 0.12)},
	"alev_haori": {"name": "$gear_flame_hemmed_short_sleeved_haori$", "slot": "dis", "price": 1400, "rank": 3, "desc": "$gear_open_white_haori_reaching_knee$", "stats": {"chakra": 45, "def": 4}, "look": {"outer_style": "hokage_haori", "outer_pattern": 2, "holster": true}, "c1": Color(0.94, 0.93, 0.9), "c2": Color(0.85, 0.18, 0.12)},
	"bel_ceket": {"name": "$gear_jacket_tied_at_waist$", "slot": "dis", "price": 120, "rank": 0, "desc": "$gear_orange_tracksuit_jacket_tied_around$", "stats": {"speed": 0.04}, "look": {"outer_style": "bel_ceket", "outer_pattern": 0, "holster": false}, "c1": Color(0.95, 0.45, 0.2), "c2": Color(0.95, 0.45, 0.2)},
	"yilan_tunik": {"name": "$gear_short_sleeved_tunic_twisted_belt$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_short_sleeved_cream_tunic_reaching$", "stats": {"chakra": 25}, "look": {"outer_style": "itachi_tunik", "outer_pattern": 0, "holster": false, "tunic_belt": Color(0.45, 0.3, 0.7), "tunic_emblem": Color(0.96, 0.96, 0.96)}, "c1": Color(0.9, 0.86, 0.74), "c2": Color(0.9, 0.86, 0.74)},
	"cin_elbise": {"name": "$gear_ringed_chinese_dress$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_red_chinese_dress_reaching_knee$", "stats": {"speed": 0.04, "hp": 10}, "look": {"outer_style": "cin_elbise", "outer_pattern": 0, "holster": true}, "c1": Color(0.7, 0.1, 0.18), "c2": Color(0.7, 0.1, 0.18)},
	"denizci_elbise": {"name": "$gear_sailor_collar_mini_dress$", "slot": "dis", "price": 240, "rank": 0, "desc": "$gear_line_dress_reaching_mid_thigh$", "stats": {"speed": 0.05, "chakra": 10}, "look": {"outer_style": "sarada_elbise", "outer_pattern": 0, "holster": false, "sailor": Color(0.95, 0.95, 0.96), "sailor_tie": Color(0.45, 0.2, 0.55), "robe_obi": Color(0.45, 0.32, 0.72)}, "c1": Color(0.74, 0.66, 0.9), "c2": Color(0.74, 0.66, 0.9)},
	"kol_isitici": {"name": "$gear_long_arm_warmers$", "slot": "kol", "price": 70, "rank": 0, "desc": "$gear_plain_black_knitted_arm_warmers$", "stats": {"def": 1, "speed": 0.02}, "look": {"guards": "kol", "guard_long": true, "guard_upper": true}, "c1": Color(0.12, 0.12, 0.14)},
	"yakali_fermuar": {"name": "$gear_white_collared_zip_sleeveless_top$", "slot": "govde", "price": 120, "rank": 0, "desc": "$gear_sleeveless_top_reaching_hips_folded$", "stats": {"speed": 0.03, "chakra": 10}, "look": {"top_style": "kolsuz", "zip_collar": Color(0.95, 0.95, 0.96)}, "c1": Color(0.78, 0.72, 0.9), "c2": Color(0.78, 0.72, 0.9)},
	"burgu_ip": {"name": "$gear_twisted_rope_belt$", "slot": "kol", "price": 60, "rank": 0, "desc": "$gear_thick_twisted_purple_rope_wrapped$", "stats": {"def": 1, "chakra": 8}, "look": {"rope_belt": Color(0.48, 0.32, 0.72)}, "c1": Color(0.48, 0.32, 0.72)},
	"sargili_elbise_obi": {"name": "$gear_wrap_sashed_v_neck_mini$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_dark_purple_sleeveless_v_neck$", "stats": {"speed": 0.04, "chakra": 15}, "look": {"outer_style": "sarada_elbise", "outer_pattern": 0, "holster": true, "robe_obi": Color(0.78, 0.76, 0.92), "robe_obi2": Color(0.3, 0.12, 0.28)}, "c1": Color(0.2, 0.14, 0.24), "c2": Color(0.2, 0.14, 0.24)},
	"motorcu_ceket": {"name": "$gear_biker_jacket$", "slot": "govde", "price": 260, "rank": 0, "desc": "$gear_diagonal_zip_jacket_reaching_waist$", "stats": {"def": 3, "speed": 0.03}, "look": {"top_style": "uzun", "biker": Color(0.72, 0.73, 0.76)}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.12, 0.12, 0.14)},
	"sarada_elbise": {"name": "$gear_v_neck_sleeveless_mini_dress$", "slot": "dis", "price": 220, "rank": 0, "desc": "$gear_sleeveless_line_dress_reaching_mid$", "stats": {"speed": 0.05}, "look": {"outer_style": "sarada_elbise", "outer_pattern": 0, "holster": true}, "c1": Color(0.3, 0.55, 0.85), "c2": Color(0.3, 0.55, 0.85)},
	"kolsuz_mini_obi": {"name": "$gear_sleeveless_double_breasted_mini_dress$", "slot": "dis", "price": 240, "rank": 0, "desc": "$gear_sleeveless_crimson_wrap_front_dress$", "stats": {"speed": 0.04, "melee": 0.03}, "look": {"outer_style": "sarada_elbise", "outer_pattern": 0, "holster": true, "robe_obi": Color(0.08, 0.08, 0.1)}, "c1": Color(0.55, 0.1, 0.14), "c2": Color(0.55, 0.1, 0.14)},
	"gezgin_palto": {"name": "$gear_high_collared_travellers_coat$", "slot": "dis", "price": 420, "rank": 1, "desc": "$gear_closed_grey_coat_reaching_knee$", "stats": {"def": 4, "speed": 0.03}, "look": {"outer_style": "gezgin_palto", "outer_pattern": 0, "holster": false}, "c1": Color(0.3, 0.3, 0.32), "c2": Color(0.3, 0.3, 0.32)},
	"bel_ortusu_mikoshi": {"name": "$gear_festival_waist_cloth_gold_rope$", "slot": "dis", "price": 320, "rank": 0, "desc": "$gear_crimson_cloth_wrapped_from_waist$", "stats": {"melee": 0.05, "def": 3}, "look": {"outer_style": "bel_ortusu", "outer_pattern": 0, "holster": false, "rope": Color(0.85, 0.65, 0.25), "rope_cross": true, "wristband": Color(0.1, 0.1, 0.12)}, "c1": Color(0.7, 0.12, 0.12), "c2": Color(0.7, 0.12, 0.12)},
	"kolsuz_mini_obi_kizil": {"name": "$gear_wrap_tunic_dress_crimson_sash$", "slot": "dis", "price": 220, "rank": 0, "desc": "$gear_pale_pink_wrap_front_tunic$", "stats": {"speed": 0.04}, "look": {"outer_style": "sarada_elbise", "outer_pattern": 0, "holster": true, "robe_obi": Color(0.7, 0.2, 0.22)}, "c1": Color(0.92, 0.82, 0.86), "c2": Color(0.92, 0.82, 0.86)},
	"yagura_ortu": {"name": "$gear_hood_wrapped_waist_cloth$", "slot": "dis", "price": 650, "rank": 2, "desc": "$gear_thick_moss_green_hood_falling$", "stats": {"chakra": 35, "def": 4}, "look": {"outer_style": "yagura_ortu", "outer_pattern": 0, "holster": false, "sash": Color(0.2, 0.5, 0.42)}, "c1": Color(0.36, 0.42, 0.2), "c2": Color(0.36, 0.42, 0.2)},
	"tisort_file_kol": {"name": "$gear_mesh_sleeved_t_shirt$", "slot": "govde", "price": 90, "rank": 0, "desc": "$gear_t_shirt_with_plain_body$", "stats": {"speed": 0.03}, "look": {"top_style": "tisort", "top_pattern": 44}, "c1": Color(0.3, 0.3, 0.42), "c2": Color(0.3, 0.3, 0.42)},
	"kolsuz_ust": {"name": "$gear_wide_strap_sleeveless_top$", "slot": "govde", "price": 60, "rank": 0, "desc": "$gear_plain_sleeveless_top_with_wide$", "stats": {"speed": 0.03, "melee": 0.02}, "look": {"top_style": "kolsuz"}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.1, 0.1, 0.12)},
	"onu_sarkan_atki": {"name": "$gear_front_hanging_scarf$", "slot": "dis", "price": 70, "rank": 0, "desc": "$gear_white_scarf_wrapped_around_neck$", "stats": {"speed": 0.01}, "look": {"outer_style": "atki", "scarf_front_tail": true}, "c1": Color(0.9, 0.9, 0.92), "c2": Color(0.9, 0.9, 0.92)},
	"cizgili_isitici": {"name": "$gear_striped_arm_warmers_leg_wraps$", "slot": "kol", "price": 90, "rank": 0, "desc": "$gear_striped_knitted_arm_warmers_from$", "stats": {"def": 2, "speed": 0.02}, "look": {"guards": "ikisi", "guard_long": true, "guard_ankle": true, "guard_stripes": Color(0.45, 0.52, 0.7)}, "c1": Color(0.66, 0.74, 0.9)},
	"salvar": {"name": "$gear_shalwar$", "slot": "bacak", "price": 140, "rank": 0, "desc": "$gear_wide_trousers_loose_from_thigh$", "stats": {"speed": 0.03, "def": 2}, "look": {"pants_style": "bol", "bol_full": true}, "c1": Color(0.88, 0.58, 0.14)},
	"yakali_sade": {"name": "$gear_high_collared_short_sleeved_shirt$", "slot": "govde", "price": 160, "rank": 0, "desc": "$gear_plain_short_sleeved_shirt_with$", "stats": {"def": 2, "chakra": 10}, "look": {"top_style": "yakali", "no_wraps": true}, "c1": Color(0.15, 0.15, 0.22), "c2": Color(0.15, 0.15, 0.22)},
	"alcak_sandalet": {"name": "$gear_unwrapped_ninja_sandals$", "slot": "ayak", "price": 50, "rank": 0, "desc": "$gear_low_open_toed_ninja_sandals$", "stats": {"speed": 0.04}, "look": {"foot_style": "sandal", "foot_pattern": 13}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.12, 0.12, 0.14)},
	"bilek_bot_kisa": {"name": "$gear_open_toed_short_ankle_boots$", "slot": "ayak", "price": 110, "rank": 0, "desc": "$gear_short_open_toed_boots_with$", "stats": {"speed": 0.04}, "look": {"foot_style": "shinobi", "anbu_leg": "bilek_konc", "foot_pattern": 13, "no_wraps": true}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.12, 0.12, 0.14)},
	"uzun_kolluk_duz": {"name": "$gear_long_plain_arm_guards$", "slot": "kol", "price": 80, "rank": 0, "desc": "$gear_plain_cloth_arm_guards_reaching$", "stats": {"def": 2, "speed": 0.02}, "look": {"guards": "kol", "guard_long": true, "guard_upper": true}, "c1": Color(0.95, 0.95, 0.95)},
	"plakali_kemer": {"name": "$gear_plated_red_belt$", "slot": "kol", "price": 60, "rank": 0, "desc": "$gear_red_cloth_belt_at_waist$", "stats": {"def": 1}, "look": {"waist_belt": Color(0.66, 0.12, 0.14)}, "c1": Color(0.66, 0.12, 0.14)},
	"zori_sade": {"name": "$gear_unwrapped_zori$", "slot": "ayak", "price": 30, "rank": 0, "desc": "$gear_thong_zori_bare_calves$", "stats": {}, "look": {"foot_style": "zori", "foot_pattern": 13}, "c1": Color(0.42, 0.29, 0.17), "c2": Color(0.42, 0.29, 0.17)},
	"siyah_obi_kemer": {"name": "$gear_tied_black_sash$", "slot": "kol", "price": 50, "rank": 0, "desc": "$gear_black_sash_at_waist$", "stats": {"def": 1}, "look": {"waist_belt": Color(0.1, 0.1, 0.12)}, "c1": Color(0.1, 0.1, 0.12)},
	"kirmizi_kol_bandi": {"name": "$gear_red_armband$", "slot": "kol", "price": 30, "rank": 0, "desc": "$gear_red_cloth_band_left_upper$", "stats": {}, "look": {"armband": Color(0.72, 0.12, 0.14)}, "c1": Color(0.72, 0.12, 0.14)},
	"acik_kemer": {"name": "$gear_plated_light_brown_belt$", "slot": "kol", "price": 50, "rank": 0, "desc": "$gear_light_brown_belt_at_waist$", "stats": {"def": 1}, "look": {"waist_belt": Color(0.78, 0.7, 0.54)}, "c1": Color(0.78, 0.7, 0.54)},
	"gri_boyunluk": {"name": "$gear_grey_neck_guard$", "slot": "kol", "price": 40, "rank": 0, "desc": "$gear_thick_grey_neck_guard_wrapping$", "stats": {}, "look": {"neck_warmer": Color(0.55, 0.55, 0.58)}, "c1": Color(0.55, 0.55, 0.58)},
	"beyaz_kusak": {"name": "$gear_wide_white_sash$", "slot": "kol", "price": 40, "rank": 0, "desc": "$gear_wide_white_sash_at_waist$", "stats": {"def": 1}, "look": {"waist_belt": Color(0.9, 0.9, 0.9)}, "c1": Color(0.9, 0.9, 0.9)},
	"capraz_haori": {"name": "$gear_cross_collared_short_kimono_jacket$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_closed_cross_collared_short_black$", "stats": {"chakra": 20, "hp": 10}, "look": {"outer_style": "capraz_haori", "outer_pattern": 0, "holster": false}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.78, 0.7, 0.2)},
	"capraz_haori_uzun": {"name": "$gear_cross_collared_long_kimono_jacket$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_closed_cross_collared_black_jacket$", "stats": {"chakra": 20, "hp": 10}, "look": {"outer_style": "capraz_haori", "capraz_long": true, "outer_pattern": 0, "holster": false}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.78, 0.7, 0.2)},
	"sargi_etek": {"name": "$gear_banded_wrap_skirt_waist_bag$", "slot": "bacak", "price": 220, "rank": 0, "desc": "$gear_wrap_skirt_wide_light_blue$", "stats": {"chakra": 10, "speed": 0.03}, "look": {"pants_style": "kisa_sort", "skirt": 2, "skirt_y": 0.74, "skirt_wrap": Color(0.08, 0.08, 0.1), "skirt_under": Color(0.1, 0.18, 0.42), "skirt_pouch": Color(0.4, 0.22, 0.32)}, "c1": Color(0.6, 0.72, 0.85)},
	"diz_alti_corap": {"name": "$gear_below_knee_socks_sandals$", "slot": "ayak", "price": 90, "rank": 0, "desc": "$gear_black_socks_ending_just_below$", "stats": {"speed": 0.04}, "look": {"foot_style": "shinobi", "foot_pattern": 13, "anbu_leg": "corap_diz", "no_wraps": true}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.1, 0.1, 0.12)},
	"koji_ceket": {"name": "$gear_buckle_strap_high_collared_jacket$", "slot": "dis", "price": 420, "rank": 1, "desc": "$gear_closed_jacket_reaching_waist_dark$", "stats": {"def": 4, "chakra": 20}, "look": {"outer_style": "koji_ceket", "outer_pattern": 0, "holster": false}, "c1": Color(0.5, 0.12, 0.16), "c2": Color(0.5, 0.12, 0.16)},
	"ip_kemer_atki": {"name": "$gear_twisted_rope_belt_wrapped_scarf$", "slot": "kol", "price": 160, "rank": 1, "desc": "$gear_thick_twisted_red_rope_belt$", "stats": {"def": 2, "melee": 0.04}, "look": {"bee_kit": Color(0.58, 0.1, 0.12)}, "c1": Color(0.58, 0.1, 0.12)},
	"yeni_yelek": {"name": "$gear_new_generation_konoha_vest$", "slot": "zirh", "price": 900, "rank": 2, "desc": "$gear_collarless_pocketless_green_vest_with$", "stats": {"def": 8, "chakra": 10}, "look": {"vest_style": 13}, "c1": Color(0.42, 0.62, 0.42)},
	"bacak_kilifi": {"name": "$gear_thigh_holster$", "slot": "kol", "price": 40, "rank": 0, "desc": "$gear_kunai_holster_with_white_straps$", "stats": {"melee": 0.02}, "look": {"holster": true}, "c1": Color(0.15, 0.17, 0.3)},
	"biyeli_ceket": {"name": "$gear_navy_piped_boxy_jacket$", "slot": "govde", "price": 220, "rank": 0, "desc": "$gear_plain_grey_green_jacket_reaching$", "stats": {"def": 3, "hp": 10}, "look": {"top_style": "uzun", "front_trim": Color(0.15, 0.16, 0.34)}, "c1": Color(0.66, 0.69, 0.63), "c2": Color(0.66, 0.69, 0.63)},
	"tam_kol_sargisi": {"name": "$gear_full_arm_wraps$", "slot": "kol", "price": 40, "rank": 0, "desc": "$gear_white_bandages_wrapping_both_arms$", "stats": {"melee": 0.04}, "look": {"arm_wraps": true, "arm_wraps_full": true}, "c1": Color(0.94, 0.94, 0.92)},
	"rikudo_cubbe_madara": {"name": "$gear_rikudo_robe_sashless$", "slot": "dis", "price": 950, "rank": 2, "desc": "$gear_sashless_white_robe_reaching_ankles$", "stats": {"chakra": 55, "def": 4}, "look": {"outer_style": "rikudo_cubbe", "outer_pattern": 39, "holster": false, "robe_madara": true}, "c1": Color(0.93, 0.93, 0.95), "c2": Color(0.93, 0.93, 0.95)},
	"savas_cubbe_kayis": {"name": "$gear_strapped_battle_robe$", "slot": "dis", "price": 950, "rank": 2, "desc": "$gear_high_collared_navy_robe_reaching$", "stats": {"chakra": 40, "def": 6}, "look": {"outer_style": "savas_cubbe", "outer_pattern": 0, "holster": false, "robe_strap": Color(0.32, 0.2, 0.14)}, "c1": Color(0.12, 0.14, 0.34), "c2": Color(0.12, 0.14, 0.34)},
	"file_tayt_sort": {"name": "$gear_short_shorts_mesh_leggings$", "slot": "bacak", "price": 110, "rank": 0, "desc": "$gear_dark_shorts_ending_at_mid$", "stats": {"speed": 0.04}, "look": {"pants_style": "kisa_sort", "leg_fishnet": true, "holster": false}, "c1": Color(0.12, 0.14, 0.28)},
	"hitai_kemer": {"name": "$gear_forehead_protector_belt$", "slot": "kol", "price": 60, "rank": 0, "desc": "$gear_dark_grey_cloth_belt_tied$", "stats": {"def": 1}, "look": {"waist_belt": Color(0.24, 0.24, 0.27)}, "c1": Color(0.24, 0.24, 0.27)},
	"plaka_zirh": {"name": "$gear_grey_plate_armor$", "slot": "kol", "price": 700, "rank": 2, "desc": "$gear_separate_chest_plates_two_belly$", "stats": {"def": 8}, "look": {"plate_armor": Color(0.74, 0.74, 0.78)}, "c1": Color(0.74, 0.74, 0.78)},
	"genis_obi_mavi": {"name": "$gear_wide_light_blue_obi$", "slot": "kol", "price": 50, "rank": 0, "desc": "$gear_wide_light_blue_sash_wrapped$", "stats": {"def": 1}, "look": {"wide_obi": Color(0.62, 0.74, 0.86)}, "c1": Color(0.62, 0.74, 0.86)},
	"duz_yelek": {"name": "$gear_pocketless_zip_vest$", "slot": "zirh", "price": 200, "rank": 0, "desc": "$gear_plain_pocketless_vest_full_length$", "stats": {"def": 3, "speed": 0.02}, "look": {"vest_style": 14}, "c1": Color(0.9, 0.52, 0.16)},
	"tisort_girdap": {"name": "$gear_swirl_print_nindo_t_shirt$", "slot": "govde", "price": 90, "rank": 0, "desc": "$gear_black_t_shirt_with_coloured$", "stats": {"hp": 10}, "look": {"top_style": "tisort", "top_pattern": 46}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.86, 0.24, 0.55)},
	"yakali_dugme": {"name": "$gear_frog_button_high_collared_shirt$", "slot": "govde", "price": 160, "rank": 0, "desc": "$gear_short_sleeved_high_collared_off$", "stats": {"def": 2, "chakra": 10}, "look": {"top_style": "yakali", "top_pattern": 47}, "c1": Color(0.92, 0.9, 0.85), "c2": Color(0.92, 0.9, 0.85)},
	"beyaz_plakali_kemer": {"name": "$gear_plated_white_belt$", "slot": "kol", "price": 50, "rank": 0, "desc": "$gear_white_cloth_belt_at_waist$", "stats": {"def": 1}, "look": {"waist_belt": Color(0.92, 0.92, 0.92)}, "c1": Color(0.92, 0.92, 0.92)},
	"ohnoki_pelerin": {"name": "$gear_framed_panel_cape$", "slot": "kol", "price": 900, "rank": 2, "desc": "$gear_thick_red_collar_cape_shoulders$", "stats": {"def": 5, "chakra": 30}, "look": {"ohnoki_cape": Color(0.56, 0.68, 0.38)}, "c1": Color(0.56, 0.68, 0.38)},
	"magatama_dizisi": {"name": "$gear_collar_magatama_string$", "slot": "kol", "price": 400, "rank": 2, "desc": "$gear_six_black_magatama_around_collar$", "stats": {"chakra": 25}, "look": {"magatama": Color(0.08, 0.08, 0.1)}, "c1": Color(0.08, 0.08, 0.1)},
	"burgu_ip_kusak": {"name": "$gear_thick_twisted_rope_belt$", "slot": "kol", "price": 80, "rank": 0, "desc": "$gear_thick_twisted_purple_rope_wrapped_2$", "stats": {"def": 1, "chakra": 10}, "look": {"rope_belt": Color(0.48, 0.32, 0.72), "tunic_long": true}, "c1": Color(0.48, 0.32, 0.72)},
	"cin_kuyruk": {"name": "$gear_tailed_sleeveless_chinese_top$", "slot": "dis", "price": 320, "rank": 0, "desc": "$gear_sleeveless_high_collared_chinese_top$", "stats": {"speed": 0.04, "chakra": 15}, "look": {"outer_style": "cin_kuyruk", "outer_pattern": 0, "holster": false}, "c1": Color(0.56, 0.1, 0.16), "c2": Color(0.56, 0.1, 0.16)},
	"genis_obi_kizil": {"name": "$gear_crimson_wrap_sash$", "slot": "kol", "price": 50, "rank": 0, "desc": "$gear_wide_crimson_sash_wrapped_twice$", "stats": {"def": 1}, "look": {"wide_obi": Color(0.7, 0.2, 0.24)}, "c1": Color(0.7, 0.2, 0.24)},
	"genis_obi_mor": {"name": "$gear_wide_purple_sash$", "slot": "kol", "price": 50, "rank": 0, "desc": "$gear_wide_dark_purple_sash_wrapped$", "stats": {"def": 1}, "look": {"wide_obi": Color(0.32, 0.2, 0.36)}, "c1": Color(0.32, 0.2, 0.36)},
	"kalin_boyun_atki": {"name": "$gear_thick_neck_scarf$", "slot": "kol", "price": 60, "rank": 0, "desc": "$gear_thick_scarf_wrapped_up_chin$", "stats": {"def": 1}, "look": {"neck_scarf": Color(0.16, 0.3, 0.28)}, "c1": Color(0.16, 0.3, 0.28)},
	"krem_boyun_atki": {"name": "$gear_cream_neck_scarf$", "slot": "kol", "price": 60, "rank": 0, "desc": "$gear_thick_scarf_wrapped_up_chin$", "stats": {"def": 1}, "look": {"neck_scarf": Color(0.84, 0.8, 0.7)}, "c1": Color(0.84, 0.8, 0.7)},
	"zeytin_boyun_atki": {"name": "$gear_olive_neck_scarf$", "slot": "kol", "price": 60, "rank": 0, "desc": "$gear_thick_scarf_wrapped_up_chin$", "stats": {"def": 1}, "look": {"neck_scarf": Color(0.42, 0.45, 0.26)}, "c1": Color(0.42, 0.45, 0.26)},
	"kurk_yaka": {"name": "$gear_fur_collar$", "slot": "kol", "price": 120, "rank": 1, "desc": "$gear_thick_white_fur_collar_spreading$", "stats": {"def": 2, "hp": 10}, "look": {"fur_scarf": Color(0.95, 0.95, 0.94)}, "c1": Color(0.95, 0.95, 0.94)},
	"genis_obi_lacivert": {"name": "$gear_wide_navy_sash$", "slot": "kol", "price": 50, "rank": 0, "desc": "$gear_wide_navy_sash_wrapped_around$", "stats": {"def": 1}, "look": {"wide_obi": Color(0.14, 0.16, 0.3)}, "c1": Color(0.14, 0.16, 0.3)},
	"ince_kemer_mor": {"name": "$gear_thin_purple_belt$", "slot": "kol", "price": 40, "rank": 0, "desc": "$gear_thin_purple_belt_with_silver$", "stats": {"def": 1}, "look": {"waist_belt": Color(0.36, 0.26, 0.5)}, "c1": Color(0.36, 0.26, 0.5)},
	"sarashi_bant": {"name": "$gear_sarashi_waist_wrap$", "slot": "kol", "price": 40, "rank": 0, "desc": "$gear_grey_sarashi_bandage_wrapping_belly$", "stats": {"def": 1}, "look": {"wide_obi": Color(0.6, 0.6, 0.63)}, "c1": Color(0.6, 0.6, 0.63)},
	"capraz_kayis": {"name": "$gear_cross_strap_pouch$", "slot": "kol", "price": 70, "rank": 0, "desc": "$gear_dark_strap_running_from_left$", "stats": {"def": 1}, "look": {"cross_strap": Color(0.22, 0.2, 0.22)}, "c1": Color(0.22, 0.2, 0.22)},
	"kol_askisi": {"name": "$gear_white_arm_sling$", "slot": "kol", "price": 20, "rank": 0, "desc": "$gear_white_cloth_sling_crossing_from$", "stats": {}, "look": {"cross_strap": Color(0.92, 0.92, 0.9)}, "c1": Color(0.92, 0.92, 0.9)},
	"cizgili_kapri": {"name": "$gear_vertically_striped_loose_capris$", "slot": "bacak", "price": 110, "rank": 0, "desc": "$gear_loose_capris_gathered_at_calf$", "stats": {"speed": 0.03}, "look": {"pants_style": "kapri", "pants_pattern": 29}, "c1": Color(0.96, 0.92, 0.92), "c2": Color(0.86, 0.5, 0.58)},
	"kol_alin_bandi": {"name": "$gear_forehead_protector_arm$", "slot": "kol", "price": 40, "rank": 0, "desc": "$gear_dark_cloth_band_with_metal$", "stats": {"def": 1}, "look": {"armband": Color(0.2, 0.2, 0.24), "armband_plate": true}, "c1": Color(0.2, 0.2, 0.24)},
	"deri_omuzluk": {"name": "$gear_diagonal_leather_pauldron$", "slot": "kol", "price": 90, "rank": 0, "desc": "$gear_wide_brown_leather_pauldron_from$", "stats": {"def": 2}, "look": {"cross_strap": Color(0.36, 0.22, 0.14), "cross_strap_w": 0.075, "cross_strap_short": true}, "c1": Color(0.36, 0.22, 0.14)},
	"cepli_gomlek": {"name": "$gear_pocketed_work_shirt_neckerchief$", "slot": "govde", "price": 140, "rank": 0, "desc": "$gear_short_sleeved_shirt_with_two$", "stats": {"def": 2, "chakra": 10}, "look": {"top_style": "yakali", "chest_pockets": true, "neck_scarf": Color(0.55, 0.78, 0.92), "waist_belt": Color(0.12, 0.1, 0.1)}, "c1": Color(0.2, 0.35, 0.72), "c2": Color(0.2, 0.35, 0.72)},
	"kabarik_bluz": {"name": "$gear_high_necked_puffy_blouse$", "slot": "dis", "price": 320, "rank": 0, "desc": "$gear_loose_white_blouse_with_tall$", "stats": {"chakra": 30}, "look": {"outer_style": "kabarik_bluz", "outer_pattern": 0, "holster": false}, "c1": Color(0.96, 0.96, 0.97), "c2": Color(0.96, 0.96, 0.97)},
	"gezegen_sort": {"name": "$gear_planet_print_high_waisted_shorts$", "slot": "bacak", "price": 120, "rank": 0, "desc": "$gear_black_high_waisted_short_shorts$", "stats": {"speed": 0.04}, "look": {"pants_style": "kisa_sort", "pants_pattern": 30}, "c1": Color(0.16, 0.16, 0.18), "c2": Color(0.4, 0.75, 0.65)},
	"kurbaga_kigurumi": {"name": "$gear_frog_costume$", "slot": "dis", "price": 500, "rank": 0, "desc": "$gear_puffy_green_frog_suit_covering$", "stats": {"hp": 40}, "look": {"outer_style": "kurbaga_kigurumi", "outer_pattern": 0, "holster": false}, "c1": Color(0.32, 0.68, 0.3), "c2": Color(0.32, 0.68, 0.3)},
	"file_bant_ust": {"name": "$gear_mesh_banded_crop_top_armband$", "slot": "govde", "price": 120, "rank": 0, "desc": "$gear_strappy_white_crop_top_with$", "stats": {"speed": 0.04}, "look": {"top_style": "kolsuz", "top_pattern": 40, "armband": Color(0.15, 0.2, 0.4), "armband_side": -1.0}, "c1": Color(0.96, 0.96, 0.96), "c2": Color(0.96, 0.96, 0.96)},
	"seytan_kapuson": {"name": "$gear_studded_cropped_hoodie$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_red_hoodie_ending_above_waist$", "stats": {"melee": 0.05, "speed": 0.03}, "look": {"outer_style": "seytan_kapuson", "outer_pattern": 0, "holster": false}, "c1": Color(0.72, 0.12, 0.14), "c2": Color(0.72, 0.12, 0.14)},
	"civili_sort": {"name": "$gear_studded_knee_shorts$", "slot": "bacak", "price": 90, "rank": 0, "desc": "$gear_shorts_reaching_knee_row_studs$", "stats": {"speed": 0.03}, "look": {"pants_style": "kisa_sort", "pants_pattern": 28}, "c1": Color(0.72, 0.12, 0.14)},
	"danzo_ortu": {"name": "$gear_beige_cloth_wrapped_arm$", "slot": "dis", "price": 420, "rank": 3, "desc": "$gear_large_beige_cloth_wrapped_diagonally$", "stats": {"chakra": 30, "def": 4}, "look": {"outer_style": "danzo_ortu", "outer_pattern": 0, "holster": false, "kok_reisi": Color(0.62, 0.55, 0.75)}, "c1": Color(0.9, 0.85, 0.72), "c2": Color(0.9, 0.85, 0.72)},
	"delta_elbise": {"name": "$gear_off_shoulder_balloon_sleeved_dress$", "slot": "dis", "price": 380, "rank": 0, "desc": "$gear_high_collared_pale_blue_mini$", "stats": {"chakra": 30, "speed": 0.03}, "look": {"outer_style": "delta_elbise", "outer_pattern": 0, "holster": false}, "c1": Color(0.45, 0.6, 0.66), "c2": Color(0.45, 0.6, 0.66)},
	"cizgili_kisa": {"name": "$gear_striped_short_tights$", "slot": "bacak", "price": 90, "rank": 0, "desc": "$gear_black_pink_striped_short_tights$", "stats": {"speed": 0.03}, "look": {"pants_style": "kisa_sort", "pants_pattern": 29}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.85, 0.45, 0.55)},
	"cizgili_tayt": {"name": "$gear_striped_leggings$", "slot": "bacak", "price": 90, "rank": 0, "desc": "$gear_black_pink_vertically_striped_leggings$", "stats": {"speed": 0.03}, "look": {"pants_style": "sivil", "pants_pattern": 29}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.85, 0.45, 0.55)},
	"uzun_cizme_beyaz": {"name": "$gear_thigh_high_boots$", "slot": "ayak", "price": 220, "rank": 0, "desc": "$gear_open_toed_white_boots_reaching$", "stats": {"speed": 0.03, "def": 2}, "look": {"foot_style": "shinobi", "anbu_leg": "cizme_ust"}, "c1": Color(0.94, 0.94, 0.96), "c2": Color(0.94, 0.94, 0.96)},
	"kutlama_kimono": {"name": "$gear_celebration_kimono$", "slot": "dis", "price": 900, "rank": 2, "desc": "$gear_red_flame_patterned_kimono_reaching$", "stats": {"chakra": 40, "def": 5}, "look": {"outer_style": "kutlama_kimono", "outer_pattern": 41, "holster": false, "fur_scarf": Color(0.95, 0.95, 0.94)}, "c1": Color(0.78, 0.14, 0.12), "c2": Color(0.18, 0.3, 0.7)},
	"bulut_hakama": {"name": "$gear_cloud_pattern_hakama$", "slot": "bacak", "price": 340, "rank": 0, "desc": "$gear_navy_hakama_reaching_ankles_silver$", "stats": {"def": 3}, "look": {"pants_style": "sivil", "hakama": true, "pants_pattern": 26}, "c1": Color(0.16, 0.22, 0.55), "c2": Color(0.78, 0.8, 0.86)},
	"kolsuz_kimono": {"name": "$gear_sleeveless_kimono_top_obi$", "slot": "dis", "price": 240, "rank": 0, "desc": "$gear_sleeveless_white_kimono_top_reaching$", "stats": {"hp": 25, "chakra": 10}, "look": {"outer_style": "kolsuz_kimono", "outer_pattern": 37, "holster": false}, "c1": Color(0.96, 0.96, 0.96), "c2": Color(0.96, 0.96, 0.96)},
	"takim_yelek": {"name": "$gear_suit_vest_tie$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_black_suit_vest_reaching_below$", "stats": {"chakra": 20, "def": 2}, "look": {"outer_style": "takim_yelek", "outer_pattern": 42, "holster": false}, "c1": Color(0.14, 0.14, 0.17), "c2": Color(0.62, 0.5, 0.78)},
	"can_manset_gomlek": {"name": "$gear_bell_cuffed_shirt_trouser_cuffs$", "slot": "govde", "price": 220, "rank": 0, "desc": "$gear_dark_high_collared_shirt_wide$", "stats": {"speed": 0.03}, "look": {"top_style": "yakali_uzun", "bell_cuffs": Color(0.68, 0.56, 0.82)}, "c1": Color(0.16, 0.16, 0.2), "c2": Color(0.16, 0.16, 0.2)},
	"shimenawa_ip": {"name": "$gear_shimenawa_bow$", "slot": "kol", "price": 200, "rank": 0, "desc": "$gear_big_bow_thick_twisted_white$", "stats": {"def": 2, "chakra": 15}, "look": {"shimenawa": Color(0.95, 0.94, 0.9)}, "c1": Color(0.95, 0.94, 0.9)},
	"uzun_trench": {"name": "$gear_long_trench_coat$", "slot": "dis", "price": 380, "rank": 0, "desc": "$gear_open_light_brown_trench_coat$", "stats": {"def": 4, "speed": 0.03}, "look": {"outer_style": "uzun_trench", "outer_pattern": 0, "holster": false}, "c1": Color(0.85, 0.75, 0.58), "c2": Color(0.85, 0.75, 0.58)},
	"file_govde": {"name": "$gear_fishnet_bodysuit_belt_necklace$", "slot": "govde", "price": 160, "rank": 0, "desc": "$gear_mesh_bodysuit_covering_torso_legs$", "stats": {"speed": 0.04, "def": 2}, "look": {"top_style": "tisort", "top_pattern": 1, "leg_fishnet": true, "waist_belt": Color(0.12, 0.1, 0.1), "necklace": Color(0.75, 0.12, 0.14)}, "c1": Color(0.3, 0.26, 0.22), "c2": Color(0.3, 0.26, 0.22)},
	"kaval_sandalet": {"name": "$gear_shin_guard_sandals$", "slot": "ayak", "price": 140, "rank": 0, "desc": "$gear_open_toed_navy_sandals_light$", "stats": {"def": 3, "speed": 0.02}, "look": {"foot_style": "shinobi", "guards": "bacak", "acc": Color(0.85, 0.78, 0.7)}, "c1": Color(0.15, 0.2, 0.35), "c2": Color(0.15, 0.2, 0.35)},
	"jonin_aks": {"name": "$gear_jonin_wraps_cloth$", "slot": "kol", "price": 160, "rank": 3, "desc": "$gear_white_wrap_bands_upper_arms$", "stats": {"chakra": 20, "def": 2}, "look": {"jonin_aks": Color(0.94, 0.94, 0.92), "fire_sash": Color(0.75, 0.85, 0.95)}, "c1": Color(0.94, 0.94, 0.92)},
	"rikudo_cubbe": {"name": "$gear_rikudo_robe$", "slot": "dis", "price": 900, "rank": 2, "desc": "$gear_high_collared_white_robe_reaching$", "stats": {"chakra": 50, "def": 4}, "look": {"outer_style": "rikudo_cubbe", "outer_pattern": 39, "holster": false}, "c1": Color(0.93, 0.93, 0.95), "c2": Color(0.93, 0.93, 0.95)},
	"yirtik_esofman": {"name": "$gear_torn_tracksuit_jacket$", "slot": "dis", "price": 200, "rank": 0, "desc": "$gear_open_torn_black_tracksuit_jacket$", "stats": {"speed": 0.05, "melee": 0.03}, "look": {"outer_style": "yirtik_esofman", "outer_pattern": 40, "holster": false}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.78, 0.14, 0.2)},
	"yirtik_esofman_iki": {"name": "$gear_torn_two_tone_jacket$", "slot": "dis", "price": 200, "rank": 0, "desc": "$gear_open_torn_tracksuit_jacket_with$", "stats": {"speed": 0.05, "melee": 0.03}, "look": {"outer_style": "yirtik_esofman", "jacket_lower": Color(0.92, 0.52, 0.14), "outer_pattern": 40, "holster": false}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.78, 0.14, 0.2)},
	"esofman_alti_bant": {"name": "$gear_banded_tracksuit_bottoms$", "slot": "bacak", "price": 90, "rank": 0, "desc": "$gear_black_tracksuit_bottoms_ending_below$", "stats": {"speed": 0.03}, "look": {"pants_style": "kapri", "pants_pattern": 25}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.78, 0.14, 0.2)},
	"gunes_kimono": {"name": "$gear_sun_kimono$", "slot": "dis", "price": 640, "rank": 1, "desc": "$gear_orange_celebration_kimono_with_left$", "stats": {"chakra": 40, "hp": 20}, "look": {"outer_style": "gunes_kimono", "outer_pattern": 38, "holster": false, "gk": {"cloth": Color(0.8, 0.12, 0.12)}}, "c1": Color(0.95, 0.68, 0.2), "c2": Color(0.85, 0.42, 0.1)},
	"gunes_kimono_beyaz": {"name": "$gear_sun_kimono_twentieth_year$", "slot": "dis", "price": 640, "rank": 1, "desc": "$gear_orange_kimono_with_left_shoulder$", "stats": {"chakra": 30, "speed": 0.04}, "look": {"outer_style": "gunes_kimono", "outer_pattern": 38, "holster": false, "gk": {"cloth": Color(0.92, 0.9, 0.96), "knot": Color(0.95, 0.8, 0.3)}}, "c1": Color(0.92, 0.48, 0.18), "c2": Color(0.75, 0.25, 0.1)},
	"genis_gomlek": {"name": "$gear_loose_wide_collared_shirt$", "slot": "dis", "price": 220, "rank": 0, "desc": "$gear_loose_black_shirt_reaching_hips$", "stats": {"chakra": 20}, "look": {"outer_style": "genis_gomlek", "outer_pattern": 0, "holster": false}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.1, 0.1, 0.12)},
	"kuyruklu_ceket": {"name": "$gear_tailcoat$", "slot": "dis", "price": 320, "rank": 0, "desc": "$gear_light_yellow_jacket_open_at$", "stats": {"chakra": 25, "def": 2}, "look": {"outer_style": "kuyruklu_ceket", "outer_pattern": 0, "holster": false}, "c1": Color(0.9, 0.82, 0.55), "c2": Color(0.9, 0.82, 0.55)},
	"v_tulum": {"name": "$gear_deep_v_neck_bodysuit_top$", "slot": "govde", "price": 120, "rank": 0, "desc": "$gear_long_sleeved_bodysuit_top_with$", "stats": {"def": 2, "chakra": 10}, "look": {"top_style": "uzun", "top_pattern": 37, "necklace": Color(0.8, 0.82, 0.85)}, "c1": Color(0.12, 0.16, 0.3), "c2": Color(0.12, 0.16, 0.3)},
	"kisa_kimono": {"name": "$gear_short_kimono$", "slot": "dis", "price": 280, "rank": 0, "desc": "$gear_short_navy_kimono_reaching_mid$", "stats": {"chakra": 20, "speed": 0.04}, "look": {"outer_style": "kisa_kimono", "outer_pattern": 37, "holster": false}, "c1": Color(0.18, 0.3, 0.75), "c2": Color(0.18, 0.3, 0.75)},
	"cin_ust": {"name": "$gear_chinese_style_top$", "slot": "govde", "price": 160, "rank": 0, "desc": "$gear_high_collared_white_top_red$", "stats": {"melee": 0.04, "speed": 0.03}, "look": {"top_style": "uzun", "cin_ust": Color(0.78, 0.14, 0.14)}, "c1": Color(0.96, 0.96, 0.95), "c2": Color(0.96, 0.96, 0.95)},
	"panel_etek": {"name": "$gear_slit_panel_skirt$", "slot": "dis", "price": 180, "rank": 0, "desc": "$gear_short_skirt_slit_both_sides$", "stats": {"speed": 0.05}, "look": {"outer_style": "panel_etek", "outer_pattern": 0}, "c1": Color(0.92, 0.72, 0.8), "c2": Color(0.92, 0.72, 0.8)},
	"uzun_panel_ust": {"name": "$gear_slit_long_top$", "slot": "dis", "price": 240, "rank": 0, "desc": "$gear_sleeveless_slit_top_reaching_thigh$", "stats": {"speed": 0.04, "chakra": 10}, "look": {"outer_style": "uzun_panel_ust", "outer_pattern": 36}, "c1": Color(0.85, 0.3, 0.3), "c2": Color(0.85, 0.3, 0.3)},
	"bel_ortusu": {"name": "$gear_waist_cloth_rope_belt$", "slot": "dis", "price": 320, "rank": 0, "desc": "$gear_navy_cloth_wrapped_from_waist$", "stats": {"melee": 0.05, "def": 3}, "look": {"outer_style": "bel_ortusu", "outer_pattern": 0, "holster": false, "rope": Color(0.55, 0.45, 0.82), "wristband": Color(0.14, 0.16, 0.36)}, "c1": Color(0.16, 0.18, 0.42), "c2": Color(0.16, 0.18, 0.42)},
	"kolsuz_palto": {"name": "$gear_sleeveless_coat$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_light_blue_sleeveless_coat_reaching$", "stats": {"speed": 0.04, "def": 3}, "look": {"outer_style": "kolsuz_palto", "outer_pattern": 0, "holster": false}, "c1": Color(0.7, 0.8, 0.92), "c2": Color(0.7, 0.8, 0.92)},
	"onluk_elbise": {"name": "$gear_long_pinafore_dress$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_sleeveless_green_pinafore_dress_with$", "stats": {"hp": 30}, "look": {"outer_style": "onluk_elbise", "outer_pattern": 0, "holster": false, "bangle": Color(0.08, 0.08, 0.1)}, "c1": Color(0.15, 0.3, 0.2), "c2": Color(0.15, 0.3, 0.2)},
	"iki_ton_kimono": {"name": "$gear_two_tone_kimono_top$", "slot": "dis", "price": 340, "rank": 0, "desc": "$gear_thigh_length_kimono_top_white$", "stats": {"chakra": 25, "speed": 0.03}, "look": {"outer_style": "iki_ton_kimono", "outer_pattern": 34, "holster": false}, "c1": Color(0.15, 0.45, 0.8), "c2": Color(0.86, 0.9, 0.94)},
	"turuncu_ceket": {"name": "$gear_orange_tracksuit_jacket$", "slot": "dis", "price": 280, "rank": 0, "desc": "$gear_zipped_up_orange_black_tracksuit$", "stats": {"hp": 20, "speed": 0.04}, "look": {"outer_style": "turuncu_ceket", "outer_pattern": 35, "holster": true}, "c1": Color(0.95, 0.52, 0.12), "c2": Color(0.12, 0.12, 0.16)},
	"turuncu_ceket_genc": {"name": "$gear_yoked_orange_tracksuit_jacket$", "slot": "dis", "price": 280, "rank": 0, "desc": "$gear_zipped_up_orange_black_tracksuit$", "stats": {"hp": 20, "speed": 0.04}, "look": {"outer_style": "turuncu_ceket", "jacket_yoke": Color(0.16, 0.3, 0.66), "outer_pattern": 35, "holster": true}, "c1": Color(0.95, 0.52, 0.12), "c2": Color(0.12, 0.12, 0.16)},
	"turuncu_ceket_serit": {"name": "$gear_striped_orange_tracksuit_jacket$", "slot": "dis", "price": 280, "rank": 0, "desc": "$gear_zipped_up_orange_black_tracksuit$", "stats": {"hp": 20, "speed": 0.04}, "look": {"outer_style": "turuncu_ceket", "jacket_stripes": Color(0.08, 0.08, 0.1), "outer_pattern": 35, "holster": true}, "c1": Color(0.95, 0.52, 0.12), "c2": Color(0.12, 0.12, 0.16)},
	"kisa_bolero": {"name": "$gear_short_bolero_jacket$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_open_navy_purple_jacket_ending$", "stats": {"chakra": 20, "speed": 0.04}, "look": {"outer_style": "kisa_bolero", "outer_pattern": 0, "holster": true}, "c1": Color(0.14, 0.14, 0.26), "c2": Color(0.14, 0.14, 0.26)},
	"fermuarli_gomlek": {"name": "$gear_zip_high_collared_shirt$", "slot": "govde", "price": 110, "rank": 0, "desc": "$gear_long_sleeved_high_collared_shirt$", "stats": {"def": 2}, "look": {"top_style": "yakali_uzun", "top_pattern": 35}, "c1": Color(0.95, 0.95, 0.95), "c2": Color(0.95, 0.95, 0.95)},
	"yilan_cubbe": {"name": "$gear_hooded_long_robe$", "slot": "dis", "price": 480, "rank": 0, "desc": "$gear_dark_red_robe_reaching_ankles$", "stats": {"chakra": 30, "def": 3}, "look": {"outer_style": "yilan_cubbe", "outer_pattern": 0, "holster": false, "lining": Color(0.55, 0.6, 0.55)}, "c1": Color(0.4, 0.08, 0.12), "c2": Color(0.55, 0.6, 0.55)},
	"algi_ceket": {"name": "$gear_belted_long_jacket$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_narrow_long_high_collared_jacket$", "stats": {"chakra": 20, "speed": 0.03}, "look": {"outer_style": "algi_ceket", "outer_pattern": 0, "holster": false}, "c1": Color(0.72, 0.62, 0.85), "c2": Color(0.72, 0.62, 0.85)},
	"sargi_elbise": {"name": "$gear_wrap_dress$", "slot": "dis", "price": 360, "rank": 0, "desc": "$gear_short_dress_made_white_wrap$", "stats": {"chakra": 25, "speed": 0.03}, "look": {"outer_style": "sargi_elbise", "outer_pattern": 0, "holster": false}, "c1": Color(0.95, 0.95, 0.94), "c2": Color(0.1, 0.08, 0.1)},
	"tek_kol_file": {"name": "$gear_one_sleeved_mesh_top$", "slot": "govde", "price": 140, "rank": 0, "desc": "$gear_top_with_mesh_body_only$", "stats": {"chakra": 15, "speed": 0.02}, "look": {"top_style": "tek_kol", "top_pattern": 34}, "c1": Color(0.66, 0.13, 0.16), "c2": Color(0.66, 0.13, 0.16)},
	"boyun_atki": {"name": "$gear_neck_scarf_armband$", "slot": "kol", "price": 80, "rank": 0, "desc": "$gear_blue_scarf_wrapped_around_neck$", "stats": {"chakra": 10}, "look": {"neck_scarf": Color(0.15, 0.5, 0.85), "armband": Color(0.7, 0.1, 0.12)}, "c1": Color(0.15, 0.5, 0.85)},
	"corap_bot": {"name": "$gear_boots_with_long_socks$", "slot": "ayak", "price": 120, "rank": 0, "desc": "$gear_dark_over_knee_socks_open$", "stats": {"speed": 0.04}, "look": {"foot_style": "shinobi", "foot_pattern": 11, "anbu_leg": "corap_dz"}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.18, 0.14, 0.12)},
	"hinata_ceket": {"name": "$gear_loose_hooded_jacket$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_loose_jacket_with_lavender_front$", "stats": {"chakra": 20, "def": 3}, "look": {"outer_style": "hinata_ceket", "outer_pattern": 31}, "c1": Color(0.62, 0.58, 0.85), "c2": Color(0.95, 0.95, 0.96)},
	"kirpik_kapusonlu": {"name": "$gear_cropped_hoodie$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_short_sleeved_pink_hoodie_ending$", "stats": {"speed": 0.04, "chakra": 10}, "look": {"outer_style": "kirpik_kapusonlu", "outer_pattern": 32, "holster": false, "under_band": Color(0.55, 0.42, 0.72)}, "c1": Color(0.9, 0.78, 0.9), "c2": Color(0.9, 0.78, 0.9)},
	"yirtmacli_etek": {"name": "$gear_slit_skirt$", "slot": "dis", "price": 220, "rank": 0, "desc": "$gear_purple_above_knee_skirt_slit$", "stats": {"speed": 0.05}, "look": {"outer_style": "yirtmacli_etek", "outer_pattern": 0}, "c1": Color(0.45, 0.2, 0.62), "c2": Color(0.45, 0.2, 0.62)},
	"sargi_etek_uzun": {"name": "$gear_long_wrap_skirt$", "slot": "dis", "price": 220, "rank": 0, "desc": "$gear_purple_wrap_skirt_reaching_mid$", "stats": {"chakra": 20}, "look": {"outer_style": "sargi_etek_uzun", "outer_pattern": 33, "holster": false}, "c1": Color(0.42, 0.2, 0.6), "c2": Color(0.42, 0.2, 0.6)},
	"kisa_ust_dugme": {"name": "$gear_buttoned_crop_top$", "slot": "govde", "price": 90, "rank": 0, "desc": "$gear_sleeveless_high_necked_buttoned_crop$", "stats": {"speed": 0.03}, "look": {"top_style": "kolsuz", "top_pattern": 32}, "c1": Color(0.45, 0.2, 0.62), "c2": Color(0.45, 0.2, 0.62)},
	"kisa_ust_yaka": {"name": "$gear_split_collar_crop_top$", "slot": "govde", "price": 90, "rank": 0, "desc": "$gear_sleeveless_crop_top_with_split$", "stats": {"speed": 0.03}, "look": {"top_style": "kolsuz", "top_pattern": 33}, "c1": Color(0.42, 0.2, 0.6), "c2": Color(0.42, 0.2, 0.6)},
	"file_dizlik": {"name": "$gear_fishnet_elbow_knee_guards$", "slot": "kol", "price": 120, "rank": 0, "desc": "$gear_mesh_guards_wrapping_elbows_knees$", "stats": {"def": 2, "speed": 0.02}, "look": {"net_pads": true}, "c1": Color(0.6, 0.6, 0.64)},
	"sort_kapakli": {"name": "$gear_flap_shorts$", "slot": "bacak", "price": 80, "rank": 0, "desc": "$gear_khaki_short_shorts_tasselled_brown$", "stats": {"speed": 0.03}, "look": {"pants_style": "kisa_sort", "pants_pattern": 24}, "c1": Color(0.75, 0.68, 0.48), "c2": Color(0.42, 0.26, 0.16)},
	"diz_cizme_acik": {"name": "$gear_open_toed_knee_boots$", "slot": "ayak", "price": 160, "rank": 0, "desc": "$gear_soft_knee_high_boots_with$", "stats": {"speed": 0.03, "def": 1}, "look": {"foot_style": "shinobi", "anbu_leg": "diz_konc"}, "c1": Color(0.3, 0.18, 0.36), "c2": Color(0.3, 0.18, 0.36)},
	"bilek_bot_acik": {"name": "$gear_open_toed_ankle_boots$", "slot": "ayak", "price": 110, "rank": 0, "desc": "$gear_open_toed_boots_with_thick$", "stats": {"speed": 0.04}, "look": {"foot_style": "shinobi", "anbu_leg": "bilek_konc"}, "c1": Color(0.45, 0.45, 0.5), "c2": Color(0.45, 0.45, 0.5)},
	"esofman_ceket": {"name": "$gear_tracksuit_jacket$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_open_black_tracksuit_jacket_high$", "stats": {"speed": 0.05}, "look": {"outer_style": "esofman_ceket", "outer_pattern": 30, "holster": true}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.85, 0.3, 0.42)},
	"kisa_haori": {"name": "$gear_short_wide_sleeved_jacket$", "slot": "dis", "price": 240, "rank": 0, "desc": "$gear_open_green_jacket_covering_hips$", "stats": {"hp": 25, "def": 2}, "look": {"outer_style": "kisa_haori", "outer_pattern": 0, "holster": false}, "c1": Color(0.15, 0.42, 0.2), "c2": Color(0.15, 0.42, 0.2)},
	"kizil_palto": {"name": "$gear_crimson_double_breasted_coat$", "slot": "dis", "price": 520, "rank": 0, "desc": "$gear_high_collared_crimson_double_breasted$", "stats": {"def": 6, "chakra": 15}, "look": {"outer_style": "kizil_palto", "outer_pattern": 0, "holster": false}, "c1": Color(0.55, 0.1, 0.16), "c2": Color(0.07, 0.07, 0.09)},
	"tisort_biye": {"name": "$gear_piped_t_shirt$", "slot": "govde", "price": 60, "rank": 0, "desc": "$gear_white_t_shirt_with_dark$", "stats": {"speed": 0.02}, "look": {"top_style": "tisort", "top_pattern": 30}, "c1": Color(0.95, 0.95, 0.95), "c2": Color(0.1, 0.1, 0.12)},
	"tisort_amblem": {"name": "$gear_emblem_t_shirt_belt$", "slot": "govde", "price": 110, "rank": 0, "desc": "$gear_off_white_t_shirt_with$", "stats": {"hp": 20}, "look": {"top_style": "tisort", "top_pattern": 31, "waist_belt": Color(0.72, 0.16, 0.18)}, "c1": Color(0.9, 0.9, 0.88), "c2": Color(0.55, 0.12, 0.14)},
	"onluk": {"name": "$gear_medics_apron$", "slot": "dis", "price": 400, "rank": 0, "desc": "$gear_sleeveless_high_collared_white_apron$", "stats": {"hp": 20, "chakra": 15}, "look": {"outer_style": "onluk", "outer_pattern": 28, "holster": false, "nd": {"belt": Color(0.75, 0.12, 0.14), "cuff_line": Color(0.75, 0.12, 0.14)}}, "c1": Color(0.95, 0.95, 0.96), "c2": Color(0.62, 0.1, 0.14)},
	"onluk_bahar": {"name": "$gear_medics_apron_spring$", "slot": "dis", "price": 440, "rank": 1, "desc": "$gear_sleeveless_high_collared_blue_green$", "stats": {"hp": 30}, "look": {"outer_style": "onluk", "outer_pattern": 29, "holster": false, "nd": {"belt": Color(0.96, 0.96, 0.95), "belt_edge": Color(0.95, 0.82, 0.25), "cuff_line": Color(0.2, 0.62, 0.55), "hearts": true, "btn": Color(0.95, 0.95, 0.95)}}, "c1": Color(0.3, 0.68, 0.66), "c2": Color(0.95, 0.82, 0.25)},
	"corap_sandalet": {"name": "$gear_open_shoes_with_socks$", "slot": "ayak", "price": 120, "rank": 0, "desc": "$gear_thin_white_over_knee_socks$", "stats": {"speed": 0.04}, "look": {"foot_style": "shinobi", "foot_pattern": 11, "anbu_leg": "corap"}, "c1": Color(0.7, 0.1, 0.12), "c2": Color(0.96, 0.96, 0.97)},
	"hirka": {"name": "$gear_ribbed_cardigan$", "slot": "dis", "price": 360, "rank": 0, "desc": "$gear_open_front_baggy_cardigan_covering$", "stats": {"hp": 15, "def": 2}, "look": {"outer_style": "hirka", "outer_pattern": 0, "holster": false, "hk": {"rib": true}}, "c1": Color(0.9, 0.9, 0.92), "c2": Color(0.9, 0.9, 0.92)},
	"hirka_duz": {"name": "$gear_plain_cardigan$", "slot": "dis", "price": 360, "rank": 1, "desc": "$gear_open_front_baggy_cardigan_with$", "stats": {"speed": 0.03, "def": 2}, "look": {"outer_style": "hirka", "outer_pattern": 0, "holster": false, "hk": {"rib": false}}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.08, 0.08, 0.1)},
	"hirka_kisa": {"name": "$gear_high_collar_short_jacket$", "slot": "dis", "price": 360, "rank": 1, "desc": "$gear_open_front_baggy_cardigan_with_2$", "stats": {"speed": 0.03, "def": 2}, "look": {"outer_style": "hirka", "hirka_short": true, "outer_pattern": 0, "holster": false, "hk": {"rib": false}}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.08, 0.08, 0.1)},
	"boncuk_tisort": {"name": "$gear_bead_print_t_shirt$", "slot": "govde", "price": 90, "rank": 0, "desc": "$gear_long_cut_t_shirt_strand$", "stats": {"chakra": 10}, "look": {"top_style": "tisort", "top_pattern": 28}, "c1": Color(0.2, 0.7, 0.85), "c2": Color(0.1, 0.3, 0.7)},
	"yildiz_tisort": {"name": "$gear_star_print_t_shirt$", "slot": "govde", "price": 90, "rank": 0, "desc": "$gear_long_cut_white_t_shirt$", "stats": {"chakra": 10}, "look": {"top_style": "tisort", "top_pattern": 29}, "c1": Color(0.94, 0.94, 0.96), "c2": Color(0.1, 0.1, 0.12)},
	"kapri_yildiz": {"name": "$gear_star_capris$", "slot": "bacak", "price": 120, "rank": 0, "desc": "$gear_mid_calf_capris_with_white$", "stats": {"speed": 0.03}, "look": {"pants_style": "kapri", "pants_pattern": 21}, "c1": Color(0.15, 0.15, 0.55), "c2": Color(0.95, 0.95, 0.97)},
	"acik_bot": {"name": "$gear_open_toe_boots$", "slot": "ayak", "price": 110, "rank": 0, "desc": "$gear_calf_high_boots_with_open$", "stats": {"speed": 0.04}, "look": {"foot_style": "shinobi", "anbu_leg": "isitici", "foot_pattern": 3}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.55, 0.56, 0.58)},
	"acik_bot_yildiz": {"name": "$gear_star_open_boots$", "slot": "ayak", "price": 130, "rank": 0, "desc": "$gear_black_open_toe_boots_toe$", "stats": {"speed": 0.04}, "look": {"foot_style": "shinobi", "anbu_leg": "isitici", "foot_pattern": 10}, "c1": Color(0.08, 0.08, 0.1), "c2": Color(0.15, 0.2, 0.6)},
	"uzun_ceket": {"name": "$gear_long_zip_jacket$", "slot": "dis", "price": 520, "rank": 0, "desc": "$gear_knee_length_black_jacket_with$", "stats": {"def": 5, "speed": 0.02}, "look": {"outer_style": "uzun_ceket", "outer_pattern": 25, "holster": false}, "c1": Color(0.09, 0.09, 0.11), "c2": Color(0.62, 0.66, 0.9)},
	"uzun_ceket_hava": {"name": "$gear_long_jacket_air$", "slot": "dis", "price": 580, "rank": 1, "desc": "$gear_long_white_brown_jacket_yellow$", "stats": {"speed": 0.05}, "look": {"outer_style": "uzun_ceket", "outer_pattern": 26, "holster": false, "uc": {"collar": Color(0.62, 0.5, 0.42), "zip": Color(0.92, 0.75, 0.2)}}, "c1": Color(0.95, 0.94, 0.92), "c2": Color(0.48, 0.38, 0.32)},
	"uzun_ceket_bahar": {"name": "$gear_long_jacket_spring$", "slot": "dis", "price": 580, "rank": 1, "desc": "$gear_long_green_jacket_with_white$", "stats": {"hp": 25}, "look": {"outer_style": "uzun_ceket", "outer_pattern": 27, "holster": false, "uc": {"collar": Color(0.93, 0.95, 0.96), "waist": Color(0.95, 0.85, 0.35)}}, "c1": Color(0.2, 0.62, 0.48), "c2": Color(0.9, 0.85, 0.2)},
	"kayisli_cizme": {"name": "$gear_strapped_long_boots$", "slot": "ayak", "price": 200, "rank": 0, "desc": "$gear_knee_high_boots_with_calf$", "stats": {"speed": 0.03, "def": 2}, "look": {"foot_style": "diz_cizme", "foot_pattern": 9}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.2, 0.2, 0.24)},
	"omuz_kazak": {"name": "$gear_off_shoulder_sweater$", "slot": "dis", "price": 320, "rank": 0, "desc": "$gear_short_cream_sweater_reaching_waist$", "stats": {"chakra": 15, "speed": 0.02}, "look": {"outer_style": "omuz_kazak", "outer_pattern": 0, "holster": false}, "c1": Color(0.95, 0.93, 0.9), "c2": Color(0.95, 0.93, 0.9)},
	"omuz_kazak_baklava": {"name": "$gear_off_shoulder_sweater_diamond$", "slot": "dis", "price": 380, "rank": 1, "desc": "$gear_short_red_sweater_with_diamond$", "stats": {"hp": 20}, "look": {"outer_style": "omuz_kazak", "outer_pattern": 23, "holster": false, "sw": {"rib": Color(0.95, 0.94, 0.92)}}, "c1": Color(0.7, 0.12, 0.12), "c2": Color(0.7, 0.12, 0.12)},
	"omuz_kazak_kultur": {"name": "$gear_off_shoulder_sweater_culture$", "slot": "dis", "price": 380, "rank": 1, "desc": "$gear_short_navy_sweater_with_knit$", "stats": {"chakra": 25}, "look": {"outer_style": "omuz_kazak", "outer_pattern": 24, "holster": false}, "c1": Color(0.12, 0.18, 0.5), "c2": Color(0.12, 0.18, 0.5)},
	"dar_pant_ekose": {"name": "$gear_plaid_tight_pants$", "slot": "bacak", "price": 140, "rank": 0, "desc": "$gear_ankle_length_tight_plaid_pants$", "stats": {"speed": 0.02}, "look": {"pants_style": "sivil", "pants_pattern": 20}, "c1": Color(0.12, 0.18, 0.5), "c2": Color(0.3, 0.38, 0.7)},
	"kapusonlu": {"name": "$gear_hoodie$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_baggy_black_hoodie_drawstrings_ribbed$", "stats": {"speed": 0.03, "hp": 10}, "look": {"outer_style": "kapusonlu", "outer_pattern": 0, "yh": {"logo": Color(0.75, 0.15, 0.15), "wristband": Color(0.88, 0.28, 0.5)}}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.1, 0.1, 0.12)},
	"kapusonlu_ruh": {"name": "$gear_hoodie_spirit$", "slot": "dis", "price": 360, "rank": 1, "desc": "$gear_red_hoodie_with_white_body$", "stats": {"melee": 0.04}, "look": {"outer_style": "kapusonlu", "outer_pattern": 22, "yh": {"hood": Color(0.78, 0.12, 0.12), "pocket_trim": Color(0.95, 0.78, 0.15), "logo": Color(0.95, 0.85, 0.3), "wristband": Color(0.1, 0.1, 0.12), "rib": Color(0.78, 0.12, 0.12)}}, "c1": Color(0.95, 0.95, 0.94), "c2": Color(0.95, 0.95, 0.94)},
	"kapusonlu_ayi": {"name": "$gear_hoodie_polar_bear$", "slot": "dis", "price": 360, "rank": 1, "desc": "$gear_light_blue_hoodie_bear_face$", "stats": {"hp": 25}, "look": {"outer_style": "kapusonlu", "outer_pattern": 20, "yh": {"logo": Color(0.95, 0.97, 1.0), "wristband": Color(0.45, 0.75, 0.9), "rib": Color(0.95, 0.97, 1.0)}}, "c1": Color(0.4, 0.72, 0.92), "c2": Color(0.4, 0.72, 0.92)},
	"kapusonlu_kedi": {"name": "$gear_cat_sweater$", "slot": "dis", "price": 360, "rank": 1, "desc": "$gear_green_sweater_yellow_black_stripe$", "stats": {"speed": 0.04}, "look": {"outer_style": "kapusonlu", "outer_pattern": 21, "yh": {"hood": Color(0.6, 0.6, 0.62), "logo": Color(0.85, 0.3, 0.3), "rib": Color(0.15, 0.45, 0.2)}}, "c1": Color(0.2, 0.55, 0.25), "c2": Color(0.2, 0.55, 0.25)},
	"jogger_cep": {"name": "$gear_pocket_joggers$", "slot": "bacak", "price": 150, "rank": 0, "desc": "$gear_baggy_jogger_pants_tucked_into$", "stats": {"speed": 0.04}, "look": {"pants_style": "kapri", "holster": true}, "c1": Color(0.92, 0.92, 0.9)},
	"spor_bot": {"name": "$gear_high_sport_boots$", "slot": "ayak", "price": 140, "rank": 0, "desc": "$gear_calf_high_lace_up_sport$", "stats": {"speed": 0.04}, "look": {"foot_style": "cizme", "foot_pattern": 7}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.95, 0.95, 0.95)},
	"bol_pant_baklava": {"name": "$gear_baggy_pants_with_diamond_pattern$", "slot": "bacak", "price": 180, "rank": 0, "desc": "$gear_white_baggy_pants_rows_diamonds$", "stats": {"def": 2}, "look": {"pants_style": "kapri", "pants_pattern": 18, "holster": true}, "c1": Color(0.95, 0.97, 1.0), "c2": Color(0.45, 0.75, 0.9)},
	"bol_pant_kedi": {"name": "$gear_cat_face_baggy_pants$", "slot": "bacak", "price": 180, "rank": 0, "desc": "$gear_black_baggy_pants_upper_part$", "stats": {"speed": 0.03}, "look": {"pants_style": "kapri", "pants_pattern": 19, "holster": true}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.5, 0.5, 0.52)},
	"flamingo_elbise": {"name": "$gear_flamingo_dress$", "slot": "dis", "price": 420, "rank": 0, "desc": "$gear_short_summer_dress_with_bare$", "stats": {"speed": 0.04, "hp": 10}, "look": {"outer_style": "flamingo_elbise", "outer_pattern": 19, "holster": false, "fe": {"band_a": Color(0.85, 0.3, 0.4), "band_b": Color(0.97, 0.9, 0.92)}}, "c1": Color(0.97, 0.95, 0.95), "c2": Color(0.95, 0.42, 0.55)},
	"sisme_yelek": {"name": "$gear_puffer_vest$", "slot": "dis", "price": 380, "rank": 0, "desc": "$gear_open_front_sleeveless_puffer_vest$", "stats": {"hp": 20}, "look": {"outer_style": "sisme_yelek", "outer_pattern": 0, "by": {"drawstring": Color(0.9, 0.9, 0.88)}}, "c1": Color(0.95, 0.55, 0.2), "c2": Color(0.95, 0.55, 0.2)},
	"sisme_yelek_denizci": {"name": "$gear_puffer_vest_sailor$", "slot": "dis", "price": 440, "rank": 1, "desc": "$gear_puffer_vest_with_red_white$", "stats": {"hp": 25}, "look": {"outer_style": "sisme_yelek", "outer_pattern": 17, "by": {"collar": Color(0.12, 0.25, 0.7), "pockets": Color(0.15, 0.3, 0.8), "anchor": Color(0.12, 0.25, 0.7), "drawstring": Color(0.9, 0.9, 0.88)}}, "c1": Color(0.95, 0.95, 0.95), "c2": Color(0.85, 0.15, 0.15)},
	"sisme_yelek_gok": {"name": "$gear_puffer_vest_sky_blue$", "slot": "dis", "price": 440, "rank": 1, "desc": "$gear_yellow_white_sleeveless_hooded_vest$", "stats": {"speed": 0.04}, "look": {"outer_style": "sisme_yelek", "outer_pattern": 18, "by": {"collar": Color(0.95, 0.95, 0.94), "hood": Color(0.98, 0.82, 0.15), "drawstring": Color(0.9, 0.9, 0.88)}}, "c1": Color(0.98, 0.82, 0.15), "c2": Color(0.96, 0.96, 0.95)},
	"terlik": {"name": "$gear_flip_flops$", "slot": "ayak", "price": 40, "rank": 0, "desc": "$gear_beach_slippers_no_calf_wrap$", "stats": {"speed": 0.02}, "look": {"foot_style": "terlik", "holster": false}, "c1": Color(0.15, 0.2, 0.4), "c2": Color(0.15, 0.2, 0.4)},
	"sort_cicek": {"name": "$gear_hibiscus_shorts$", "slot": "bacak", "price": 120, "rank": 0, "desc": "$gear_above_knee_shorts_hibiscus_flowers$", "stats": {"speed": 0.04}, "look": {"pants_style": "kisa_sort", "pants_pattern": 15}, "c1": Color(0.95, 0.95, 0.93)},
	"sort_serit": {"name": "$gear_striped_shorts$", "slot": "bacak", "price": 120, "rank": 0, "desc": "$gear_above_knee_shorts_wide_sky$", "stats": {"speed": 0.04}, "look": {"pants_style": "kisa_sort", "pants_pattern": 16}, "c1": Color(0.95, 0.95, 0.95), "c2": Color(0.45, 0.75, 0.9)},
	"sort_gok": {"name": "$gear_sky_shorts$", "slot": "bacak", "price": 120, "rank": 0, "desc": "$gear_above_knee_shorts_sky_pattern$", "stats": {"speed": 0.04}, "look": {"pants_style": "kisa_sort", "pants_pattern": 17}, "c1": Color(0.3, 0.6, 0.9)},
	"suna_tunik": {"name": "$gear_sand_tunic$", "slot": "dis", "price": 430, "rank": 0, "desc": "$gear_baggy_sleeveless_pale_yellow_tunic$", "stats": {"hp": 20, "def": 3}, "look": {"outer_style": "suna_tunik", "outer_pattern": 0, "st": {"scarf": Color(0.93, 0.93, 0.92), "strap": Color(0.46, 0.43, 0.4), "belt": Color(0.52, 0.5, 0.48)}}, "c1": Color(0.86, 0.82, 0.66), "c2": Color(0.86, 0.82, 0.66)},
	"suna_tunik_balon": {"name": "$gear_sand_tunic_balloons$", "slot": "dis", "price": 500, "rank": 1, "desc": "$gear_blue_tunic_with_water_balloon$", "stats": {"chakra": 25}, "look": {"outer_style": "suna_tunik", "outer_pattern": 15, "st": {"scarf": Color(0.12, 0.16, 0.45), "strap": Color(0.94, 0.94, 0.92), "strap_dots": Color(0.85, 0.25, 0.25), "loops": Color(0.95, 0.75, 0.2), "belt": Color(0.94, 0.94, 0.92), "belt_stripe": Color(0.35, 0.85, 0.85), "buckle": Color(0.95, 0.75, 0.2)}}, "c1": Color(0.15, 0.3, 0.75), "c2": Color(0.15, 0.3, 0.75)},
	"suna_tunik_kabile": {"name": "$gear_sand_tunic_tribal$", "slot": "dis", "price": 500, "rank": 1, "desc": "$gear_purple_tunic_with_yellow_triangle$", "stats": {"melee": 0.04}, "look": {"outer_style": "suna_tunik", "outer_pattern": 16, "st": {"scarf": Color(0.1, 0.1, 0.12), "scarf_trim": Color(0.92, 0.72, 0.2), "strap": Color(0.92, 0.72, 0.2), "loops": Color(0.25, 0.15, 0.1), "belt": Color(0.92, 0.72, 0.2), "belt_diamond": Color(0.3, 0.15, 0.45), "buckle": Color(0.85, 0.62, 0.15)}}, "c1": Color(0.38, 0.16, 0.55), "c2": Color(0.92, 0.72, 0.2)},
	"kaya_gi": {"name": "$gear_rock_gi$", "slot": "dis", "price": 450, "rank": 0, "desc": "$gear_sleeveless_red_gi_with_crossed$", "stats": {"melee": 0.04, "def": 3}, "look": {"outer_style": "kaya_gi", "outer_pattern": 14, "rg": {"shawl": Color(0.14, 0.11, 0.1), "obi": Color(0.1, 0.1, 0.12), "pouch": Color(0.36, 0.27, 0.18)}}, "c1": Color(0.45, 0.1, 0.14), "c2": Color(0.92, 0.72, 0.12)},
	"kaya_gi_kurtarici": {"name": "$gear_rock_gi_rescuer$", "slot": "dis", "price": 520, "rank": 1, "desc": "$gear_orange_white_gi_dark_shawl$", "stats": {"hp": 25}, "look": {"outer_style": "kaya_gi", "outer_pattern": 14, "rg": {"shawl": Color(0.12, 0.12, 0.13), "obi": Color(0.1, 0.1, 0.12), "obi_band": Color(0.95, 0.95, 0.93), "pouch": Color(0.92, 0.92, 0.9), "chevron": Color(0.9, 0.45, 0.15), "armband": Color(0.95, 0.95, 0.93)}}, "c1": Color(0.92, 0.38, 0.12), "c2": Color(0.92, 0.38, 0.12)},
	"kaya_gi_postaci": {"name": "$gear_rock_gi_postman$", "slot": "dis", "price": 520, "rank": 1, "desc": "$gear_blue_gi_white_shawl_collar$", "stats": {"speed": 0.05}, "look": {"outer_style": "kaya_gi", "outer_pattern": 14, "rg": {"shawl": Color(0.92, 0.92, 0.92), "obi": Color(0.1, 0.1, 0.12), "pouch": Color(0.15, 0.3, 0.7), "tags": true}}, "c1": Color(0.15, 0.36, 0.8), "c2": Color(0.15, 0.36, 0.8)},
	"file_corapli_kapri": {"name": "$gear_below_knee_pants_with_fishnet$", "slot": "bacak", "price": 180, "rank": 0, "desc": "$gear_pants_ending_just_below_knee$", "stats": {"speed": 0.04}, "look": {"pants_style": "sort", "leg_fishnet": true, "holster": true}, "c1": Color(0.6, 0.15, 0.2)},
	"bulut_etek": {"name": "$gear_cloud_wrap_skirt$", "slot": "dis", "price": 420, "rank": 0, "desc": "$gear_high_waisted_red_wrap_skirt$", "stats": {"speed": 0.03, "chakra": 10}, "look": {"outer_style": "bulut_etek", "outer_pattern": 11, "bk": {"scarf": Color(0.9, 0.9, 0.87), "belt": Color(0.88, 0.88, 0.86), "trim": Color(0.96, 0.96, 0.94)}}, "c1": Color(0.66, 0.12, 0.12), "c2": Color(0.96, 0.96, 0.94)},
	"bulut_etek_toprak": {"name": "$gear_cloud_wrap_skirt_earth$", "slot": "dis", "price": 480, "rank": 1, "desc": "$gear_black_wrap_skirt_green_zigzag$", "stats": {"hp": 20}, "look": {"outer_style": "bulut_etek", "outer_pattern": 13, "bk": {"scarf": Color(0.88, 0.88, 0.86), "belt": Color(0.12, 0.45, 0.38), "belt_pattern": Color(0.85, 0.9, 0.88), "top_trim": false, "wrist_mark": Color(0.2, 0.6, 0.5)}}, "c1": Color(0.14, 0.11, 0.1), "c2": Color(0.2, 0.6, 0.5)},
	"bulut_etek_yildiz": {"name": "$gear_cloud_wrap_skirt_constellation$", "slot": "dis", "price": 480, "rank": 1, "desc": "$gear_navy_wrap_skirt_constellation_print$", "stats": {"chakra": 25}, "look": {"outer_style": "bulut_etek", "outer_pattern": 12, "bk": {"scarf": Color(0.25, 0.65, 0.85), "scarf_star": Color(0.92, 0.95, 1.0), "belt": Color(0.45, 0.72, 0.9), "top_trim": false}}, "c1": Color(0.12, 0.18, 0.55), "c2": Color(0.8, 0.9, 1.0)},
	"kiri_tunik": {"name": "$gear_mist_tunic$", "slot": "dis", "price": 480, "rank": 0, "desc": "$gear_purple_tunic_with_vertical_seams$", "stats": {"speed": 0.04, "def": 3}, "look": {"outer_style": "kiri_tunik", "outer_pattern": 9, "kt": {"strap": Color(0.48, 0.66, 0.2), "belt": Color(0.48, 0.66, 0.2), "pouch": Color(0.24, 0.19, 0.36)}}, "c1": Color(0.66, 0.6, 0.82), "c2": Color(0.16, 0.13, 0.26)},
	"kiri_tunik_beyaz": {"name": "$gear_mist_tunic_white$", "slot": "dis", "price": 560, "rank": 1, "desc": "$gear_two_tone_white_grey_tunic$", "stats": {"def": 5}, "look": {"outer_style": "kiri_tunik", "outer_pattern": 10, "kt": {"collar": Color(0.9, 0.9, 0.9), "snap": Color(0.3, 0.3, 0.32), "strap": Color(0.12, 0.12, 0.14), "buckle": Color(0.92, 0.78, 0.15), "belt": Color(0.92, 0.92, 0.9), "pouch": Color(0.9, 0.9, 0.9), "checker": Color(0.1, 0.1, 0.12)}}, "c1": Color(0.92, 0.92, 0.9), "c2": Color(0.6, 0.6, 0.62)},
	"kiri_tunik_siyah": {"name": "$gear_mist_tunic_black$", "slot": "dis", "price": 560, "rank": 1, "desc": "$gear_two_tone_black_grey_tunic$", "stats": {"melee": 0.04, "def": 3}, "look": {"outer_style": "kiri_tunik", "outer_pattern": 10, "kt": {"collar": Color(0.1, 0.1, 0.12), "strap": Color(0.1, 0.1, 0.12), "buckle": Color(0.92, 0.78, 0.15), "belt": Color(0.92, 0.92, 0.9), "pouch": Color(0.9, 0.9, 0.9), "checker": Color(0.1, 0.1, 0.12)}}, "c1": Color(0.12, 0.12, 0.14), "c2": Color(0.6, 0.6, 0.62)},
	"acik_ceket_duz": {"name": "$gear_plain_light_shirt$", "slot": "dis", "price": 300, "rank": 0, "desc": "$gear_open_front_unprinted_short_sleeved$", "stats": {"speed": 0.03}, "look": {"outer_style": "acik_ceket", "outer_pattern": 0, "jk": {"patch": Color(0.25, 0.2, 0.37), "shirt": Color(0.11, 0.11, 0.13), "belt": Color(0.11, 0.11, 0.13), "plate": Color(0.68, 0.7, 0.74), "bag": Color(0.11, 0.11, 0.13)}}, "c1": Color(0.25, 0.2, 0.37), "c2": Color(0.18, 0.14, 0.27)},
	"acik_ceket": {"name": "$gear_leaf_pattern_short_jacket$", "slot": "dis", "price": 450, "rank": 0, "desc": "$gear_open_front_short_jacket_reaching$", "stats": {"speed": 0.03, "def": 3}, "look": {"outer_style": "acik_ceket", "outer_pattern": 7, "jk": {"patch": Color(0.72, 0.12, 0.12), "shirt": Color(0.62, 0.63, 0.66), "belt": Color(0.94, 0.94, 0.92), "plate": Color(0.92, 0.92, 0.9), "bag": Color(0.18, 0.3, 0.2)}}, "c1": Color(0.72, 0.84, 0.78), "c2": Color(0.24, 0.42, 0.3)},
	"acik_ceket_matador": {"name": "$gear_matador_short_jacket$", "slot": "dis", "price": 520, "rank": 1, "desc": "$gear_black_short_jacket_three_gold$", "stats": {"melee": 0.04, "def": 3}, "look": {"outer_style": "acik_ceket", "outer_pattern": 0, "jk": {"patch": Color(0.88, 0.7, 0.2), "cuff_stripes": Color(0.88, 0.7, 0.2), "shirt": Color(0.1, 0.1, 0.12), "belt": Color(0.88, 0.7, 0.2), "belt_plates": Color(0.7, 0.52, 0.12), "buckle": Color(0.7, 0.52, 0.12), "plate": Color(0.72, 0.12, 0.12), "bag": Color(0.12, 0.12, 0.14), "boot_band": Color(0.88, 0.7, 0.2)}}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.1, 0.1, 0.12)},
	"acik_ceket_kot": {"name": "$gear_cowboy_denim_jacket$", "slot": "dis", "price": 520, "rank": 1, "desc": "$gear_stitched_short_denim_jacket_with$", "stats": {"hp": 20, "def": 3}, "look": {"outer_style": "acik_ceket", "outer_pattern": 0, "jk": {"patch": Color(0.72, 0.12, 0.12), "pockets": true, "shirt": Color(0.9, 0.78, 0.2), "belt": Color(0.4, 0.24, 0.14), "buckle": Color(0.62, 0.58, 0.5), "plate": Color(0.4, 0.24, 0.14), "bag": Color(0.45, 0.3, 0.16), "bag_star": Color(0.95, 0.95, 0.92), "boot_studs": Color(0.78, 0.72, 0.55)}}, "c1": Color(0.18, 0.35, 0.72), "c2": Color(0.18, 0.35, 0.72)},
	"akatsuki_pelerini": {"name": "$gear_red_cloud_cloak$", "slot": "dis", "price": 0, "rank": 3, "desc": "$gear_high_collared_black_cloak_akatsuki$", "stats": {"def": 10, "chakra": 50, "hp": 40}, "look": {"outer_style": "org_pelerin", "outer_pattern": 6}, "c1": Color(0.13, 0.14, 0.26), "c2": Color(0.72, 0.07, 0.14)},
	# köye özel Jōnin kıyafetleri (terfide verilir)
	"konoha_jonin": {"name": "$gear_konoha_jonin_haori$", "slot": "dis", "price": 0, "rank": 3, "desc": "$gear_short_green_grey_haori_konoha$", "stats": {"def": 6, "chakra": 30, "speed": 0.02}, "look": {"outer_style": "haori", "outer_pattern": 1}, "c1": Color(0.32, 0.4, 0.28), "c2": Color(0.75, 0.2, 0.15)},
	"suna_jonin": {"name": "$gear_suna_jonin_cloak$", "slot": "dis", "price": 0, "rank": 3, "desc": "$gear_beige_cloak_shoulder_strap_that$", "stats": {"def": 6, "hp": 30, "speed": 0.02}, "look": {"outer_style": "kisa", "outer_pattern": 1}, "c1": Color(0.78, 0.68, 0.5), "c2": Color(0.45, 0.35, 0.25)},
	"kiri_jonin": {"name": "$gear_kiri_jonin_scarf_coat$", "slot": "dis", "price": 0, "rank": 3, "desc": "$gear_blue_grey_coat_with_thick$", "stats": {"def": 6, "chakra": 40}, "look": {"outer_style": "palto", "outer_pattern": 1}, "c1": Color(0.36, 0.44, 0.5), "c2": Color(0.2, 0.25, 0.35)},
	"kumo_jonin": {"name": "$gear_kumo_jonin_belt_cloak$", "slot": "dis", "price": 0, "rank": 3, "desc": "$gear_cloud_villages_short_white_cloak$", "stats": {"def": 5, "melee": 0.08}, "look": {"outer_style": "kisa", "outer_pattern": 2}, "c1": Color(0.9, 0.9, 0.86), "c2": Color(0.85, 0.72, 0.25)},
	"iwa_jonin": {"name": "$gear_iwa_jonin_red_haori$", "slot": "dis", "price": 0, "rank": 3, "desc": "$gear_brown_red_haori_with_one$", "stats": {"def": 9, "hp": 30, "speed": -0.01}, "look": {"outer_style": "haori", "outer_pattern": 1}, "c1": Color(0.45, 0.28, 0.2), "c2": Color(0.62, 0.18, 0.15)},
	"org_pelerini": {"name": "$gear_crimson_crescent_cloak$", "slot": "dis", "price": 0, "rank": 3, "desc": "$gear_long_high_collared_cloak_with$", "stats": {"def": 8, "chakra": 40, "hp": 30}, "look": {"outer_style": "org_pelerin", "outer_pattern": 3}, "c1": Color(0.08, 0.08, 0.12), "c2": Color(0.75, 0.1, 0.12)},
	"panco": {"name": "$gear_poncho$", "slot": "dis", "price": 150, "rank": 0, "desc": "$gear_wide_raincoat_reaching_from_shoulders$", "stats": {"def": 2, "hp": 15}, "look": {"outer_style": "panco", "outer_pattern": 1}, "c1": Color(0.45, 0.35, 0.25), "c2": Color(0.7, 0.3, 0.15)},
	"yirtik_pelerin": {"name": "$gear_tattered_travelers_cloak$", "slot": "dis", "price": 90, "rank": 0, "desc": "$gear_old_cloak_with_holes_hem$", "stats": {"def": 2, "speed": 0.02}, "look": {"outer_style": "yirtik", "outer_pattern": 5}, "c1": Color(0.3, 0.27, 0.24)},
	"jinbaori": {"name": "Jinbaori", "slot": "dis", "price": 900, "rank": 2, "desc": "$gear_sleeveless_battle_robe_with_side$", "stats": {"def": 6, "hp": 30}, "look": {"outer_style": "jinbaori", "outer_pattern": 1}, "c1": Color(0.15, 0.15, 0.22), "c2": Color(0.85, 0.68, 0.25)},
	"kesis_cubbesi": {"name": "$combat_monks_robe$", "slot": "dis", "price": 260, "rank": 0, "desc": "$gear_temple_robe_with_sleeves_reaching$", "stats": {"chakra": 40}, "look": {"outer_style": "cuppe", "outer_pattern": 1}, "c1": Color(0.3, 0.28, 0.35), "c2": Color(0.9, 0.55, 0.15)},
	"kesa": {"name": "Kesa", "slot": "dis", "price": 120, "rank": 0, "desc": "$gear_monks_drape_running_diagonally_from$", "stats": {"chakra": 25}, "look": {"outer_style": "kesa"}, "c1": Color(0.62, 0.18, 0.1)},
	"uzun_haori": {"name": "$gear_long_haori$", "slot": "dis", "price": 480, "rank": 1, "desc": "$gear_plain_colored_long_haori_reaching$", "stats": {"chakra": 30, "def": 3}, "look": {"outer_style": "haori_uzun", "outer_pattern": 0, "open_gap": 0.075}, "c1": Color(0.18, 0.42, 0.24), "c2": Color(0.18, 0.42, 0.24)},
	"sennin_haorisi": {"name": "$gear_long_haori_with_flame_hem$", "slot": "dis", "price": 1400, "rank": 3, "desc": "$gear_long_haori_reaching_knees_with$", "stats": {"chakra": 45, "def": 4}, "look": {"outer_style": "haori_uzun", "outer_pattern": 2}, "c1": Color(0.9, 0.88, 0.84), "c2": Color(0.8, 0.15, 0.1)},
	"bantli_palto": {"name": "$gear_banded_commander_coat$", "slot": "dis", "price": 1200, "rank": 3, "desc": "$gear_long_coat_whose_hem_ends$", "stats": {"def": 6, "chakra": 35}, "look": {"outer_style": "palto", "outer_pattern": 1}, "c1": Color(0.2, 0.22, 0.28), "c2": Color(0.85, 0.65, 0.2)},
	"mino": {"name": "$gear_straw_raincoat_mino$", "slot": "dis", "price": 80, "rank": 0, "desc": "$gear_coarse_raincoat_woven_from_straw$", "stats": {"def": 2, "hp": 20}, "look": {"outer_style": "mino", "outer_pattern": 4}, "c1": Color(0.68, 0.58, 0.36)},
	"gece_pelerini": {"name": "$gear_night_cloak$", "slot": "dis", "price": 520, "rank": 2, "desc": "$gear_closed_dark_cloak_reaching_wrists$", "stats": {"def": 4, "speed": 0.03}, "look": {"outer_style": "org_pelerin", "outer_pattern": 1}, "c1": Color(0.1, 0.1, 0.12), "c2": Color(0.25, 0.25, 0.3)},
	# --- kol / koruma
	"omuz_zirhi": {"name": "$gear_shoulder_armor$", "slot": "kol", "price": 300, "rank": 1, "desc": "$gear_layered_plate_worn_one_shoulder$", "stats": {"def": 5}, "look": {"guards": "omuz"}, "c1": Color(0.5, 0.52, 0.56)},
	"dizlik": {"name": "$gear_knee_guards$", "slot": "kol", "price": 120, "rank": 0, "desc": "$gear_hard_pad_protecting_knees$", "stats": {"def": 3, "melee": 0.02}, "look": {"guards": "dizlik"}, "c1": Color(0.3, 0.3, 0.32)},
	"agir_zirh": {"name": "$gear_heavy_armor_set$", "slot": "kol", "price": 950, "rank": 2, "desc": "$gear_two_shoulder_pieces_knee_guards$", "stats": {"def": 10, "hp": 30, "speed": -0.04}, "look": {"guards": "agir", "gloves": true}, "c1": Color(0.4, 0.42, 0.46)},
	"uzun_sargi_eldiven": {"name": "$gear_wrapped_gloves$", "slot": "kol", "price": 110, "rank": 0, "desc": "$gear_fingerless_gloves_forearm_wrap_together$", "stats": {"melee": 0.06}, "look": {"gloves": true, "arm_wraps": true}, "c1": Color(0.15, 0.15, 0.17)},
	# --- sırt / bel
	"tespih": {"name": "$gear_giant_prayer_beads$", "slot": "sirt", "price": 200, "rank": 0, "desc": "$gear_large_wooden_prayer_bead_string$", "stats": {"chakra": 30}, "look": {"back_item": "tespih"}, "c1": Color(0.35, 0.22, 0.12)},
	"sirt_sepeti": {"name": "$gear_back_basket$", "slot": "sirt", "price": 60, "rank": 0, "desc": "$gear_woven_back_basket_merchants_travelers$", "stats": {"hp": 25}, "look": {"back_item": "sepet"}, "c1": Color(0.7, 0.58, 0.35)},
	"bel_parsomenleri": {"name": "$gear_waist_scrolls$", "slot": "sirt", "price": 260, "rank": 1, "desc": "$gear_summoning_scrolls_carried_both_sides$", "stats": {"chakra": 25}, "look": {"back_item": "bel_parsomen"}, "c1": Color(0.88, 0.82, 0.65)},
	"bel_cantasi": {"name": "$gear_waist_pouch_set$", "slot": "sirt", "price": 130, "rank": 0, "desc": "$gear_side_pocket_rear_pouch_hanging$", "stats": {"def": 1, "hp": 10}, "look": {"back_item": "kemer_canta"}, "c1": Color(0.3, 0.26, 0.2)},
	"sashimono": {"name": "$gear_sashimono_banner$", "slot": "sirt", "price": 400, "rank": 2, "desc": "$gear_samurai_unit_banner_worn_back$", "stats": {"def": 2, "hp": 20}, "look": {"back_item": "sashimono"}, "c1": Color(0.55, 0.12, 0.12)},
	"ip_kangali": {"name": "$gear_rope_coil$", "slot": "sirt", "price": 25, "rank": 0, "desc": "$gear_sturdy_rope_carried_at_waist$", "stats": {"speed": 0.01}, "look": {"back_item": "ip_kangal"}, "c1": Color(0.7, 0.62, 0.45)},
	"sirt_001": {"name": "$misc_giant_war_fan$", "slot": "sirt", "price": 80, "rank": 0, "desc": "$gear_giant_war_fan_carried_back$", "stats": {"def": 2}, "look": {"back_item": "dev_yelpaze"}, "c1": Color(0.42, 0.30, 0.18)},
	"sirt_002": {"name": "$misc_back_kunai_sheath_set$", "slot": "sirt", "price": 95, "rank": 0, "desc": "$gear_back_kunai_sheath_set_carried$", "stats": {"melee": 0.04}, "look": {"back_item": "kunai_kilif_seti"}, "c1": Color(0.15, 0.15, 0.18)},
	"sirt_003": {"name": "$misc_crossed_twin_katana$", "slot": "sirt", "price": 110, "rank": 0, "desc": "$gear_crossed_twin_katana_carried_back$", "stats": {"chakra": 15}, "look": {"back_item": "ikiz_katana"}, "c1": Color(0.55, 0.15, 0.12)},
	"sirt_004": {"name": "Nodachi", "slot": "sirt", "price": 125, "rank": 0, "desc": "$gear_nodachi_carried_back_waist$", "stats": {"hp": 15}, "look": {"back_item": "nodachi"}, "c1": Color(0.20, 0.30, 0.55)},
	"sirt_005": {"name": "$misc_wide_cutting_blade$", "slot": "sirt", "price": 140, "rank": 0, "desc": "$gear_wide_cutting_blade_carried_back$", "stats": {"speed": 0.02}, "look": {"back_item": "genis_kesici"}, "c1": Color(0.30, 0.42, 0.25)},
	"sirt_006": {"name": "$misc_wrapped_giant_blade$", "slot": "sirt", "price": 155, "rank": 0, "desc": "$gear_wrapped_giant_blade_carried_back$", "stats": {"def": 1, "chakra": 10}, "look": {"back_item": "sargili_kilic"}, "c1": Color(0.75, 0.65, 0.45)},
	"sirt_007": {"name": "$misc_waist_kusarigama$", "slot": "sirt", "price": 170, "rank": 0, "desc": "$gear_waist_kusarigama_carried_back_waist$", "stats": {"melee": 0.03, "def": 1}, "look": {"back_item": "kusarigama_bel"}, "c1": Color(0.45, 0.30, 0.55)},
	"sirt_008": {"name": "$misc_bo_staff$", "slot": "sirt", "price": 185, "rank": 0, "desc": "$gear_bo_staff_carried_back_waist$", "stats": {"def": 2}, "look": {"back_item": "bo_asa"}, "c1": Color(0.60, 0.60, 0.62)},
	"sirt_009": {"name": "Naginata", "slot": "sirt", "price": 200, "rank": 0, "desc": "$gear_naginata_carried_back_waist$", "stats": {"melee": 0.04}, "look": {"back_item": "naginata"}, "c1": Color(0.42, 0.30, 0.18)},
	"sirt_010": {"name": "$misc_bow_quiver$", "slot": "sirt", "price": 215, "rank": 0, "desc": "$gear_bow_quiver_carried_back_waist$", "stats": {"chakra": 15}, "look": {"back_item": "yay_sadak"}, "c1": Color(0.15, 0.15, 0.18)},
	"sirt_011": {"name": "$misc_puppet_bundle$", "slot": "sirt", "price": 230, "rank": 0, "desc": "$gear_puppet_bundle_carried_back_waist$", "stats": {"hp": 15}, "look": {"back_item": "kukla_bohca"}, "c1": Color(0.55, 0.15, 0.12)},
	"sirt_012": {"name": "$misc_triple_scroll_rack$", "slot": "sirt", "price": 245, "rank": 0, "desc": "$gear_triple_scroll_rack_carried_back$", "stats": {"speed": 0.02}, "look": {"back_item": "uc_parsomen"}, "c1": Color(0.20, 0.30, 0.55)},
	"sirt_013": {"name": "$misc_horizontal_summoning_scroll$", "slot": "sirt", "price": 260, "rank": 0, "desc": "$gear_horizontal_summoning_scroll_carried_back$", "stats": {"def": 1, "chakra": 10}, "look": {"back_item": "yatay_parsomen"}, "c1": Color(0.30, 0.42, 0.25)},
	"sirt_014": {"name": "$misc_toad_wallet$", "slot": "sirt", "price": 275, "rank": 0, "desc": "$gear_toad_wallet_carried_back_waist$", "stats": {"melee": 0.03, "def": 1}, "look": {"back_item": "kurbaga_cuzdan"}, "c1": Color(0.75, 0.65, 0.45)},
	"sirt_015": {"name": "$misc_twin_water_flasks$", "slot": "sirt", "price": 290, "rank": 0, "desc": "$gear_twin_water_flasks_carried_back$", "stats": {"def": 2}, "look": {"back_item": "ikiz_matara"}, "c1": Color(0.45, 0.30, 0.55)},
	"sirt_016": {"name": "$misc_medic_ninja_case$", "slot": "sirt", "price": 305, "rank": 0, "desc": "$gear_medic_ninja_case_carried_back$", "stats": {"melee": 0.04}, "look": {"back_item": "ilac_kutusu"}, "c1": Color(0.60, 0.60, 0.62)},
	"sirt_017": {"name": "$misc_straw_sleeping_roll$", "slot": "sirt", "price": 320, "rank": 0, "desc": "$gear_straw_sleeping_roll_carried_back$", "stats": {"chakra": 15}, "look": {"back_item": "hasir_rulo"}, "c1": Color(0.42, 0.30, 0.18)},
	"sirt_018": {"name": "$misc_waist_flute$", "slot": "sirt", "price": 335, "rank": 0, "desc": "$gear_waist_flute_carried_back_waist$", "stats": {"hp": 15}, "look": {"back_item": "flut_kemer"}, "c1": Color(0.15, 0.15, 0.18)},
	"sirt_019": {"name": "$misc_bone_sword$", "slot": "sirt", "price": 350, "rank": 0, "desc": "$gear_bone_sword_carried_back_waist$", "stats": {"speed": 0.02}, "look": {"back_item": "kemik_kilic"}, "c1": Color(0.55, 0.15, 0.12)},
	"sirt_020": {"name": "$misc_war_axe$", "slot": "sirt", "price": 365, "rank": 0, "desc": "$gear_war_axe_carried_back_waist$", "stats": {"def": 1, "chakra": 10}, "look": {"back_item": "savas_baltasi"}, "c1": Color(0.20, 0.30, 0.55)},
	"sirt_021": {"name": "$misc_upright_ninjato$", "slot": "sirt", "price": 380, "rank": 1, "desc": "$gear_upright_ninjato_carried_back_waist$", "stats": {"melee": 0.03, "def": 1}, "look": {"back_item": "ninjato"}, "c1": Color(0.30, 0.42, 0.25)},
	"sirt_022": {"name": "Tetsubō", "slot": "sirt", "price": 395, "rank": 1, "desc": "$gear_tetsubo_carried_back_waist$", "stats": {"def": 2}, "look": {"back_item": "tetsubo"}, "c1": Color(0.75, 0.65, 0.45)},
	"sirt_023": {"name": "$misc_shuriken_pouches$", "slot": "sirt", "price": 410, "rank": 1, "desc": "$gear_shuriken_pouches_carried_back_waist$", "stats": {"melee": 0.04}, "look": {"back_item": "shuriken_kesesi"}, "c1": Color(0.45, 0.30, 0.55)},
	"sirt_024": {"name": "$misc_explosive_tag_belt$", "slot": "sirt", "price": 425, "rank": 1, "desc": "$gear_explosive_tag_belt_carried_back$", "stats": {"chakra": 15}, "look": {"back_item": "etiket_kemeri"}, "c1": Color(0.60, 0.60, 0.62)},
	"sirt_025": {"name": "$misc_waist_lantern$", "slot": "sirt", "price": 440, "rank": 1, "desc": "$gear_waist_lantern_carried_back_waist$", "stats": {"hp": 15}, "look": {"back_item": "fener"}, "c1": Color(0.42, 0.30, 0.18)},
	"sirt_026": {"name": "$misc_wooden_shield$", "slot": "sirt", "price": 455, "rank": 1, "desc": "$gear_wooden_shield_carried_back_waist$", "stats": {"speed": 0.02}, "look": {"back_item": "ahsap_kalkan"}, "c1": Color(0.15, 0.15, 0.18)},
	"sirt_027": {"name": "$misc_twin_fuma_shuriken$", "slot": "sirt", "price": 470, "rank": 1, "desc": "$gear_twin_fuma_shuriken_carried_back$", "stats": {"def": 1, "chakra": 10}, "look": {"back_item": "ikiz_fuma"}, "c1": Color(0.55, 0.15, 0.12)},
	"sirt_028": {"name": "$misc_monks_staff_shakujo$", "slot": "sirt", "price": 485, "rank": 1, "desc": "$gear_monks_staff_shakujo_carried_back$", "stats": {"melee": 0.03, "def": 1}, "look": {"back_item": "shakujo"}, "c1": Color(0.20, 0.30, 0.55)},
	"sirt_029": {"name": "$misc_nobori_banner$", "slot": "sirt", "price": 500, "rank": 1, "desc": "$gear_nobori_banner_carried_back_waist$", "stats": {"def": 2}, "look": {"back_item": "nobori"}, "c1": Color(0.30, 0.42, 0.25)},
	"sirt_030": {"name": "$misc_crystal_ball_case$", "slot": "sirt", "price": 515, "rank": 1, "desc": "$gear_crystal_ball_case_carried_back$", "stats": {"melee": 0.04}, "look": {"back_item": "kristal_kure"}, "c1": Color(0.75, 0.65, 0.45)},
	"sirt_031": {"name": "$misc_twin_tonfa$", "slot": "sirt", "price": 530, "rank": 1, "desc": "$gear_twin_tonfa_carried_back_waist$", "stats": {"chakra": 15}, "look": {"back_item": "ikiz_tonfa"}, "c1": Color(0.45, 0.30, 0.55)},
	"sirt_032": {"name": "$misc_waist_iron_fan$", "slot": "sirt", "price": 545, "rank": 1, "desc": "$gear_waist_iron_fan_carried_back$", "stats": {"hp": 15}, "look": {"back_item": "tessen_bel"}, "c1": Color(0.60, 0.60, 0.62)},
	"sirt_033": {"name": "$misc_manriki_chain$", "slot": "sirt", "price": 560, "rank": 1, "desc": "$gear_manriki_chain_carried_back_waist$", "stats": {"speed": 0.02}, "look": {"back_item": "manriki"}, "c1": Color(0.42, 0.30, 0.18)},
	"sirt_034": {"name": "$misc_twin_gourd_flasks$", "slot": "sirt", "price": 575, "rank": 1, "desc": "$gear_twin_gourd_flasks_carried_back$", "stats": {"def": 1, "chakra": 10}, "look": {"back_item": "ikiz_kabak"}, "c1": Color(0.15, 0.15, 0.18)},
	"sirt_035": {"name": "$misc_furoshiki_bundle$", "slot": "sirt", "price": 590, "rank": 1, "desc": "$gear_furoshiki_bundle_carried_back_waist$", "stats": {"melee": 0.03, "def": 1}, "look": {"back_item": "furoshiki"}, "c1": Color(0.55, 0.15, 0.12)},
	"sirt_036": {"name": "$misc_map_tube$", "slot": "sirt", "price": 605, "rank": 1, "desc": "$gear_map_tube_carried_back_waist$", "stats": {"def": 2}, "look": {"back_item": "harita_tupu"}, "c1": Color(0.20, 0.30, 0.55)},
	"sirt_037": {"name": "$misc_messenger_bird_cage$", "slot": "sirt", "price": 620, "rank": 1, "desc": "$gear_messenger_bird_cage_carried_back$", "stats": {"melee": 0.04}, "look": {"back_item": "kus_kafesi"}, "c1": Color(0.30, 0.42, 0.25)},
	"sirt_038": {"name": "$misc_tasseled_sword$", "slot": "sirt", "price": 635, "rank": 1, "desc": "$gear_tasseled_sword_carried_back_waist$", "stats": {"chakra": 15}, "look": {"back_item": "puskullu_kilic"}, "c1": Color(0.75, 0.65, 0.45)},
	"sirt_039": {"name": "$misc_fan_arrayed_kunai$", "slot": "sirt", "price": 650, "rank": 1, "desc": "$gear_fan_arrayed_kunai_carried_back$", "stats": {"hp": 15}, "look": {"back_item": "kunai_yelpaze"}, "c1": Color(0.45, 0.30, 0.55)},
	"sirt_040": {"name": "$misc_armored_back_plate$", "slot": "sirt", "price": 665, "rank": 1, "desc": "$gear_armored_back_plate_carried_back$", "stats": {"speed": 0.02}, "look": {"back_item": "sirt_plakasi"}, "c1": Color(0.60, 0.60, 0.62)},
	"sirt_041": {"name": "$misc_animal_tooth_necklace$", "slot": "sirt", "price": 680, "rank": 2, "desc": "$gear_animal_tooth_necklace_carried_back$", "stats": {"def": 1, "chakra": 10}, "look": {"back_item": "dis_kolye"}, "c1": Color(0.42, 0.30, 0.18)},
	"sirt_042": {"name": "$misc_bell_belt$", "slot": "sirt", "price": 695, "rank": 2, "desc": "$gear_bell_belt_carried_back_waist$", "stats": {"melee": 0.03, "def": 1}, "look": {"back_item": "can_kemeri"}, "c1": Color(0.15, 0.15, 0.18)},
	"sirt_043": {"name": "$misc_twin_kama$", "slot": "sirt", "price": 710, "rank": 2, "desc": "$gear_twin_kama_carried_back_waist$", "stats": {"def": 2}, "look": {"back_item": "ikiz_kama"}, "c1": Color(0.55, 0.15, 0.12)},
	"sirt_044": {"name": "$misc_arrow_quiver$", "slot": "sirt", "price": 725, "rank": 2, "desc": "$gear_arrow_quiver_carried_back_waist$", "stats": {"melee": 0.04}, "look": {"back_item": "sadak"}, "c1": Color(0.20, 0.30, 0.55)},
	"sirt_045": {"name": "$misc_war_hammer$", "slot": "sirt", "price": 740, "rank": 2, "desc": "$gear_war_hammer_carried_back_waist$", "stats": {"chakra": 15}, "look": {"back_item": "savas_cekici"}, "c1": Color(0.30, 0.42, 0.25)},
	"sirt_046": {"name": "$misc_waist_fox_mask$", "slot": "sirt", "price": 755, "rank": 2, "desc": "$gear_waist_fox_mask_carried_back$", "stats": {"hp": 15}, "look": {"back_item": "tilki_maske_bel"}, "c1": Color(0.75, 0.65, 0.45)},
	"sirt_047": {"name": "$misc_ink_brush_case$", "slot": "sirt", "price": 770, "rank": 2, "desc": "$gear_ink_brush_case_carried_back$", "stats": {"speed": 0.02}, "look": {"back_item": "murekkep_kutusu"}, "c1": Color(0.45, 0.30, 0.55)},
	"sirt_048": {"name": "$misc_chakra_blades_at_waist$", "slot": "sirt", "price": 785, "rank": 2, "desc": "$gear_waist_chakra_blades_carried_back$", "stats": {"def": 1, "chakra": 10}, "look": {"back_item": "chakra_bicaklari"}, "c1": Color(0.60, 0.60, 0.62)},
	"sirt_049": {"name": "$misc_chain_wrapped_around_waist$", "slot": "sirt", "price": 800, "rank": 2, "desc": "$gear_chain_wrapped_around_waist_carried$", "stats": {"melee": 0.03, "def": 1}, "look": {"back_item": "zincir_bel"}, "c1": Color(0.42, 0.30, 0.18)},
	"sirt_050": {"name": "$misc_bamboo_flask$", "slot": "sirt", "price": 815, "rank": 2, "desc": "$gear_bamboo_flask_carried_back_waist$", "stats": {"def": 2}, "look": {"back_item": "bambu_matara"}, "c1": Color(0.15, 0.15, 0.18)},
	"sirt_051": {"name": "$gear_nuno_maki_binding_cloth$", "slot": "sirt", "price": 620, "rank": 1, "desc": "$gear_sunas_giant_cloth_roll_used$", "stats": {}, "look": {"back_item": "nuno_maki"}, "c1": Color(0.95, 0.92, 0.8)},
	"chakura_yoroi": {"name": "Chakura no Yoroi", "slot": "sirt", "price": 4800, "rank": 4, "desc": "$gear_yin_yang_crystal_armour_rig$", "stats": {"chakra": 30}, "look": {"back_item": "chakura_yoroi"}, "c1": Color(0.58, 0.59, 0.63)},
	"shodai_kubikazari": {"name": "Shodai Hokage no Kubikazari", "slot": "sirt", "price": 0, "rank": 4, "legend": true, "desc": "$gear_first_hokages_chakra_crystal_necklace$", "stats": {"chakra": 20}, "look": {"back_item": "shodai_kubikazari"}, "c1": Color(0.3, 0.72, 0.72)},
	# --- silahlar (el = iki ele de takılabilir)
	"kunai": {"name": "Kunai", "slot": "el", "price": 30, "rank": 0, "desc": "$gear_every_ninjas_close_combat_blade$", "stats": {}, "weapon": {"hit": 4.5, "dmg": 1.15, "reach": 0.15, "style": "blade"}, "c1": Color(0.6, 0.62, 0.66)},
	"altin_kunai": {"removed": true, "name": "$gear_chakra_metal_kunai$", "slot": "el", "price": 600, "rank": 2, "desc": "$gear_kunai_special_metal_that_can$", "stats": {"chakra": 15}, "weapon": {"hit": 5, "dmg": 1.35, "reach": 0.2, "style": "blade"}, "c1": Color(0.85, 0.7, 0.3)},
	"patlayici_kunai": {"removed": true, "name": "$gear_tagged_kunai$", "slot": "el", "price": 260, "rank": 1, "desc": "$gear_kunai_with_explosive_tag_wrapped$", "stats": {}, "weapon": {"hit": 5, "dmg": 1.3, "reach": 0.15, "style": "blade"}, "c1": Color(0.6, 0.62, 0.66)},
	"zincirli_kunai": {"name": "$gear_chained_kunai$", "slot": "el", "price": 300, "rank": 1, "desc": "$gear_kunai_with_chain_tied_its$", "stats": {}, "weapon": {"hit": 5, "dmg": 1.2, "reach": 0.6, "style": "blade"}, "c1": Color(0.6, 0.62, 0.66)},
	"senbon": {"name": "$gear_senbon_needles$", "slot": "el", "price": 120, "rank": 0, "desc": "$gear_thin_needles_held_fanned_between$", "stats": {"speed": 0.02}, "weapon": {"hit": 4.5, "dmg": 1.1, "reach": 0.1, "style": "dual", "ranged": true}, "c1": Color(0.75, 0.77, 0.8)},
	"uchiha_gunbai": {"name": "Uchiha Gunbai", "skin": true, "slot": "sag", "price": 0, "rank": 1, "clan": "uchiha", "base": "gunbai",
		"desc": "$gear_uchiha_family_war_fan_kind$",
		"stats": {"def": 6, "chakra": 10}, "weapon": {"hit": 5.0, "dmg": 1.45, "reach": 1.0, "style": "fan", "special": "gust", "boost": {"katon": 0.05}}, "c1": Color(0.22, 0.22, 0.25)},
	"hakko_chakura_to": {"name": "Hakkō Chakura Tō", "skin": true, "slot": "el", "price": 1400, "rank": 1, "clan": "hatake", "base": "tanto",
		"desc": "$gear_white_light_chakra_sabre_straight$",
		"stats": {"melee": 0.06, "chakra": 10}, "weapon": {"hit": 5, "dmg": 1.5, "reach": 0.4, "style": "blade"}, "c1": Color(0.92, 0.94, 0.98)},
	"mateki": {"name": "Mateki", "slot": "sag", "price": 650, "rank": 1, "desc": "$gear_demonic_flute_genjutsu_flute_otogakure$", "stats": {"chakra": 20}, "weapon": {"hit": 4.4, "dmg": 1.15, "reach": 0.35, "style": "blade"}, "c1": Color(0.88, 0.86, 0.94)},
	"tanto": {"name": "Tantō", "slot": "el", "price": 320, "rank": 1, "desc": "$gear_short_sword_fast_sharp$", "stats": {}, "weapon": {"hit": 5, "dmg": 1.35, "reach": 0.35, "style": "blade"}, "c1": Color(0.75, 0.77, 0.8)},
	"ikiz_hancer": {"removed": true, "name": "$gear_dagger$", "slot": "el", "price": 240, "rank": 0, "desc": "$gear_short_dagger_balanced_be_carried$", "stats": {"speed": 0.02}, "weapon": {"hit": 5, "dmg": 1.25, "reach": 0.25, "style": "dual"}, "c1": Color(0.7, 0.72, 0.76)},
	"kama": {"name": "$gear_o_kama_sickle$", "slot": "sag", "price": 1400, "rank": 2, "desc": "$gear_long_handled_red_black_scythe$", "stats": {"melee": 0.05}, "weapon": {"hit": 6.5, "dmg": 1.75, "reach": 1.3, "style": "heavy"}, "c1": Color(0.7, 0.72, 0.76)},
	"pence": {"name": "$gear_claw$", "slot": "el", "price": 400, "rank": 1, "desc": "$gear_claws_with_three_long_blades$", "stats": {"melee": 0.08}, "weapon": {"hit": 5, "dmg": 1.3, "reach": 0.45, "style": "claw"}, "c1": Color(0.6, 0.62, 0.66)},
	"musta": {"name": "$gear_knuckle_blade$", "slot": "el", "price": 450, "rank": 1, "desc": "$gear_blade_with_finger_guard_wind$", "stats": {"melee": 0.1}, "weapon": {"hit": 5, "dmg": 1.3, "reach": 0.25, "style": "blade"}, "c1": Color(0.55, 0.57, 0.6)},
	"chakra_bicak": {"name": "$gear_chakura_chakra_blades$", "slot": "el", "price": 1100, "rank": 3, "desc": "$gear_pair_knuckle_blades_slipped_over$", "stats": {"melee": 0.12, "chakra": 15}, "weapon": {"hit": 6, "dmg": 1.55, "reach": 0.3, "style": "dual"}, "c1": Color(0.55, 0.8, 1.0)},
	"tonfa": {"name": "Tonfa", "slot": "el", "price": 220, "rank": 0, "desc": "$gear_pair_defensive_sticks_both_hands$", "stats": {"def": 4}, "weapon": {"hit": 5, "dmg": 1.25, "reach": 0.35, "style": "dual"}, "c1": Color(0.35, 0.25, 0.15)},
	"wakizashi": {"name": "Wakizashi", "slot": "el", "price": 520, "rank": 1, "desc": "$gear_medium_length_side_sword_suited$", "stats": {}, "weapon": {"hit": 5.5, "dmg": 1.45, "reach": 0.55, "style": "sword"}, "c1": Color(0.78, 0.8, 0.84)},
	"katana": {"name": "Katana", "slot": "sag", "price": 900, "rank": 2, "desc": "$gear_long_sword_wide_cuts_high$", "stats": {"speed": -0.02}, "weapon": {"hit": 6.5, "dmg": 1.7, "reach": 0.9, "style": "sword"}, "c1": Color(0.78, 0.8, 0.84)},
	"nodachi": {"name": "Nodachi", "slot": "sag", "price": 1500, "rank": 3, "desc": "$gear_giant_sword_as_tall_as$", "stats": {"speed": -0.05}, "weapon": {"hit": 7.5, "dmg": 2.1, "reach": 1.3, "style": "heavy"}, "c1": Color(0.75, 0.77, 0.8)},
	"savas_cekici": {"name": "$misc_war_hammer$", "slot": "sag", "price": 1200, "rank": 2, "desc": "$gear_long_handled_iron_hammer_crushes$", "stats": {"speed": -0.06, "def": 2}, "weapon": {"hit": 7, "dmg": 2.0, "reach": 0.9, "style": "heavy"}, "c1": Color(0.4, 0.4, 0.42)},
	# Maymun Kral'ın dönüştüğü asa (yalnız çağrı süresince elde): vuruşta uzar
	"kongo_asa": {"name": "$gear_adamantine_staff_kongo_nyoi$", "slot": "sag", "price": 0, "rank": 4, "desc": "$gear_unbreakable_staff_monkey_king_turned$", "stats": {"def": 6, "melee": 0.15}, "weapon": {"hit": 7.5, "dmg": 2.1, "reach": 1.9, "style": "staff", "special": "extend"}, "c1": Color(0.12, 0.12, 0.14)},
	"bo": {"name": "$gear_bo_staff$", "slot": "sag", "price": 180, "rank": 0, "desc": "$gear_long_wooden_staff_wide_strike$", "stats": {"def": 2}, "weapon": {"hit": 5, "dmg": 1.3, "reach": 1.0, "style": "staff"}, "c1": Color(0.45, 0.32, 0.2)},
	"mizrak": {"name": "$gear_yari_spear$", "slot": "sag", "price": 650, "rank": 2, "desc": "$gear_long_two_handed_spear_from$", "stats": {"def": 1}, "weapon": {"hit": 6.0, "dmg": 1.55, "reach": 1.5, "style": "staff"}, "c1": Color(0.75, 0.77, 0.8)},
	"shakujo": {"name": "$gear_shakujo_monks_staff$", "slot": "sag", "price": 720, "rank": 2, "desc": "$gear_long_ringed_monks_staff_with$", "stats": {"def": 1, "melee": 0.02}, "weapon": {"hit": 5.6, "dmg": 1.45, "reach": 1.3, "style": "staff"}, "c1": Color(0.86, 0.66, 0.2)},
	"yumi": {"name": "$gear_yumi_longbow$", "slot": "sag", "price": 820, "rank": 1, "desc": "$gear_long_red_lacquered_bow_with$", "stats": {"speed": 0.02}, "weapon": {"hit": 6.0, "dmg": 1.5, "reach": 0.2, "style": "staff", "ranged": true}, "c1": Color(0.43, 0.12, 0.08)},
	"arbalet": {"name": "$gear_oyumi_crossbow$", "slot": "sag", "price": 1350, "rank": 2, "desc": "$gear_heavy_shoulder_fired_crossbow_long$", "stats": {"def": 1}, "weapon": {"hit": 7.5, "dmg": 1.75, "reach": 0.3, "style": "staff", "ranged": true}, "c1": Color(0.36, 0.23, 0.14)},
	"fukiya": {"name": "$gear_fukiya_blowpipe$", "slot": "sag", "price": 520, "rank": 1, "desc": "$gear_thin_lacquered_pipe_silently_blows$", "stats": {"speed": 0.03}, "weapon": {"hit": 4.2, "dmg": 1.05, "reach": 0.1, "style": "staff", "ranged": true}, "c1": Color(0.5, 0.12, 0.13)},
	"sapan": {"name": "$gear_pachinko_slingshot$", "slot": "sag", "price": 110, "rank": 0, "desc": "$gear_slingshot_with_wooden_fork_leather$", "stats": {"speed": 0.03}, "weapon": {"hit": 3.4, "dmg": 0.9, "reach": 0.1, "style": "blade", "ranged": true}, "c1": Color(0.42, 0.28, 0.16)},
	"amagasa": {"name": "$gear_amagasa_battle_umbrella$", "slot": "sag", "price": 620, "rank": 1, "desc": "$gear_oiled_paper_umbrella_amegakure_ninja$", "stats": {"speed": 0.03}, "weapon": {"hit": 4.8, "dmg": 1.25, "reach": 1.0, "style": "staff"}, "c1": Color(0.35, 0.34, 0.22)},
	"sasumata": {"name": "$gear_sasumata_fork_catcher$", "slot": "sag", "price": 780, "rank": 2, "desc": "$gear_long_handled_iron_fork_with$", "stats": {"def": 1}, "weapon": {"hit": 5.4, "dmg": 1.4, "reach": 1.6, "style": "staff"}, "c1": Color(0.24, 0.25, 0.31)},
	"konbo": {"name": "$gear_kyodai_konbo_giant_club$", "slot": "sag", "price": 1350, "rank": 2, "desc": "$gear_spiked_eyed_seashell_head_wrapped$", "stats": {"speed": -0.05}, "weapon": {"hit": 6.8, "dmg": 1.9, "reach": 0.8, "style": "heavy"}, "c1": Color(0.56, 0.49, 0.62)},
	"kanabo": {"name": "$gear_kanabo_iron_club$", "slot": "sag", "price": 1500, "rank": 3, "desc": "$gear_knobbed_iron_club_nearly_person$", "stats": {"speed": -0.07}, "weapon": {"hit": 7.4, "dmg": 2.05, "reach": 1.1, "style": "heavy"}, "c1": Color(0.5, 0.5, 0.53)},
	"ono": {"name": "$gear_ono_battle_axe$", "slot": "sag", "price": 1250, "rank": 2, "desc": "$gear_giant_long_handled_axe_with$", "stats": {"speed": -0.05}, "weapon": {"hit": 6.9, "dmg": 1.95, "reach": 1.1, "style": "heavy"}, "c1": Color(0.27, 0.28, 0.27)},
	"tate": {"name": "$gear_tate_battle_shield$", "slot": "el", "price": 640, "rank": 1, "desc": "$gear_wooden_shield_with_iron_rim$", "stats": {"speed": -0.02}, "weapon": {"hit": 4.6, "dmg": 1.2, "reach": 0.45, "style": "claw"}, "c1": Color(0.5, 0.36, 0.22)},
	"katar": {"name": "$gear_kataru_punch_dagger$", "slot": "el", "price": 600, "rank": 1, "desc": "$gear_twin_daggers_whose_h_shaped$", "stats": {"speed": 0.04}, "weapon": {"hit": 5.2, "dmg": 1.35, "reach": 0.35, "style": "dual"}, "c1": Color(0.74, 0.76, 0.8)},
	"bilek_senbon": {"name": "$gear_senbon_hasshaki_wrist_launcher$", "slot": "sag", "price": 1200, "rank": 2, "desc": "$gear_five_barrelled_rig_strapped_forearm$", "stats": {"speed": 0.03}, "weapon": {"hit": 5.0, "dmg": 1.2, "reach": 0.1, "style": "dual", "ranged": true}, "c1": Color(0.52, 0.54, 0.6)},
	"kyomei_supika": {"name": "Kyōmei Supīkā", "slot": "sag", "price": 1500, "rank": 2, "desc": "$gear_perforated_metal_bracer_worn_forearm$", "stats": {"chakra": 15}, "weapon": {"hit": 5.2, "dmg": 1.3, "reach": 0.25, "style": "dual"}, "c1": Color(0.72, 0.68, 0.76)},
	"natato": {"name": "$gear_natato_folding_cleaver$", "slot": "sag", "price": 0, "rank": 3, "legend": true, "desc": "$gear_giant_cleaver_that_folds_lengthwise$", "stats": {"melee": 0.08}, "weapon": {"hit": 7.0, "dmg": 1.95, "reach": 1.25, "style": "heavy"}, "c1": Color(0.27, 0.27, 0.29)},
	"oni_kote": {"name": "$gear_oni_no_kote_iron_gauntlet$", "slot": "el", "price": 0, "rank": 3, "legend": true, "desc": "$gear_giant_iron_shell_worn_one$", "stats": {"melee": 0.07}, "weapon": {"hit": 5.6, "dmg": 1.5, "reach": 0.55, "style": "claw"}, "c1": Color(0.72, 0.72, 0.78)},
	"kunai_to": {"name": "$gear_kunai_sword_kunai$", "slot": "sag", "price": 900, "rank": 2, "desc": "$gear_sword_length_curved_single_edged$", "stats": {"speed": 0.02}, "weapon": {"hit": 5.6, "dmg": 1.5, "reach": 0.9, "style": "sword"}, "c1": Color(0.3, 0.3, 0.33)},
	"kaeri_yari": {"name": "$gear_kaeri_yari_retractable_spear$", "slot": "el", "price": 0, "rank": 3, "legend": true, "desc": "$gear_short_black_cylinder_that_instantly$", "stats": {"speed": 0.03}, "weapon": {"hit": 5.2, "dmg": 1.4, "reach": 1.1, "style": "blade"}, "c1": Color(0.11, 0.11, 0.13)},
	"kusari_fundo": {"name": "Kusari-fundo (Manriki)", "slot": "sag", "price": 520, "rank": 1, "desc": "$gear_short_chain_with_iron_weights$", "stats": {"speed": 0.03}, "weapon": {"hit": 4.8, "dmg": 1.25, "reach": 0.9, "style": "chain"}, "c1": Color(0.24, 0.25, 0.28)},
	"kurosawa": {"name": "Kurosawa", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_famous_sword_land_iron_long$", "stats": {"melee": 0.08}, "weapon": {"hit": 7.5, "dmg": 1.9, "reach": 0.75, "style": "sword"}, "c1": Color(0.82, 0.68, 0.34)},
	"tekko": {"name": "Tekkō", "slot": "el", "price": 420, "rank": 1, "desc": "$gear_studded_iron_knuckles_worn_both$", "stats": {"melee": 0.06}, "weapon": {"hit": 4.9, "dmg": 1.2, "reach": 0.1, "style": "claw"}, "c1": Color(0.33, 0.34, 0.37)},
	"joki_ocak": {"name": "$gear_joki_no_yoroi_steam_boiler$", "slot": "sirt", "price": 1800, "rank": 3, "desc": "$gear_steam_boiler_worn_back_canon$", "stats": {"melee": 0.04}, "look": {"back_item": "joki_ocak"}, "c1": Color(0.45, 0.12, 0.14)},
	"shinobigote": {"name": "$gear_shinobigote_cartridge_gauntlet$", "slot": "el", "price": 2600, "rank": 3, "desc": "$gear_scientific_ninja_tool_worn_right$", "stats": {}, "weapon": {"hit": 5.4, "dmg": 1.4, "reach": 0.3, "style": "claw", "ranged": true}, "c1": Color(0.78, 0.8, 0.84)},
	"katoringu": {"name": "$gear_katoringu_fire_spitting_rotary_gun$", "slot": "sag", "price": 3000, "rank": 3, "desc": "$gear_heavy_rotary_barrel_scientific_tool$", "stats": {"speed": -0.08}, "weapon": {"hit": 6.4, "dmg": 1.7, "reach": 0.5, "style": "heavy", "ranged": true}, "c1": Color(0.2, 0.19, 0.2)},
	"nunoboko": {"name": "Nunoboko no Ken", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_double_helix_sword_born_from$", "stats": {"melee": 0.1}, "weapon": {"hit": 8.6, "dmg": 2.4, "reach": 1.6, "style": "heavy"}, "c1": Color(0.05, 0.05, 0.06)},
	"flail": {"name": "Rensa-tsuchi (Flail)", "slot": "sag", "price": 880, "rank": 2, "desc": "$gear_short_handle_chain_spiked_iron$", "stats": {"melee": 0.05}, "weapon": {"hit": 6.4, "dmg": 1.65, "reach": 0.5, "style": "chain"}, "c1": Color(0.17, 0.17, 0.2)},
	"kusari_fubo": {"name": "Kusari Fūbō", "slot": "sag", "price": 980, "rank": 2, "desc": "$gear_short_stick_with_chained_weights$", "stats": {"speed": 0.03}, "weapon": {"hit": 5.2, "dmg": 1.3, "reach": 0.4, "style": "chain"}, "c1": Color(0.45, 0.16, 0.2)},
	"cift_tirpan": {"name": "$gear_futaba_gama_twin_bladed_scythe$", "slot": "sag", "price": 1700, "rank": 3, "desc": "$gear_light_scythe_with_two_crescent$", "stats": {"speed": 0.02}, "weapon": {"hit": 6.2, "dmg": 1.6, "reach": 0.9, "style": "heavy"}, "c1": Color(0.44, 0.13, 0.16)},
	"nester": {"name": "$gear_mesu_scalpel$", "slot": "el", "price": 380, "rank": 1, "desc": "$gear_surgical_scalpels_both_hands_little$", "stats": {"speed": 0.05}, "weapon": {"hit": 3.6, "dmg": 0.95, "reach": 0.05, "style": "dual"}, "c1": Color(0.8, 0.82, 0.86)},
	"kunai_hasshaki": {"name": "$gear_kunai_hasshaki_hand_launcher$", "slot": "sag", "price": 1500, "rank": 2, "desc": "$gear_two_handed_rapid_kunai_launcher$", "stats": {"speed": -0.01}, "weapon": {"hit": 6.0, "dmg": 1.4, "reach": 0.3, "style": "staff", "ranged": true}, "c1": Color(0.55, 0.47, 0.27)},
	"enmaku_kote": {"name": "$gear_enmaku_kote_eight_barrels$", "slot": "sag", "price": 1400, "rank": 2, "desc": "$gear_eight_barrels_right_arm_with$", "stats": {"chakra": 15}, "weapon": {"hit": 5.0, "dmg": 1.3, "reach": 0.1, "style": "dual", "ranged": true}, "c1": Color(0.16, 0.18, 0.25)},
	"igne_tufegi": {"name": "$gear_chusha_ju_needle_rifle$", "slot": "sag", "price": 980, "rank": 2, "desc": "$gear_scoped_laser_sighted_tube_konoha$", "stats": {}, "weapon": {"hit": 5.2, "dmg": 1.35, "reach": 0.2, "style": "staff", "ranged": true}, "c1": Color(0.25, 0.26, 0.31)},
	"dako": {"name": "Dakō", "slot": "sag", "price": 1450, "rank": 2, "desc": "$gear_ios_cross_tipped_prototype_spear$", "stats": {"speed": 0.02}, "weapon": {"hit": 5.8, "dmg": 1.5, "reach": 1.2, "style": "chain"}, "c1": Color(0.17, 0.18, 0.25)},
	"tsurukame": {"name": "Tsurukame", "slot": "el", "price": 1700, "rank": 2, "desc": "$gear_ios_turtle_shell_shield_fully$", "stats": {"speed": -0.05}, "weapon": {"hit": 5.0, "dmg": 1.3, "reach": 0.45, "style": "claw"}, "c1": Color(0.2, 0.55, 0.45)},
	"jidanda": {"name": "Jidanda", "slot": "sag", "price": 2600, "rank": 3, "desc": "$gear_ios_giant_spiked_ball_filled$", "stats": {"speed": -0.09}, "weapon": {"hit": 8.0, "dmg": 2.1, "reach": 1.0, "style": "heavy"}, "c1": Color(0.26, 0.27, 0.32)},
	"hasami_kote": {"name": "$gear_hasami_kote_giant_shears$", "slot": "sag", "price": 1250, "rank": 2, "desc": "$gear_giant_shears_strapped_right_arm$", "stats": {"melee": 0.06}, "weapon": {"hit": 6.2, "dmg": 1.65, "reach": 0.9, "style": "claw"}, "c1": Color(0.1, 0.1, 0.12)},
	"soha_kote": {"name": "$gear_soha_kote_twin_blade_bracers$", "slot": "el", "price": 760, "rank": 1, "desc": "$gear_sharp_bracers_worn_both_forearms$", "stats": {"speed": 0.02}, "weapon": {"hit": 4.8, "dmg": 1.3, "reach": 0.3, "style": "claw"}, "c1": Color(0.78, 0.79, 0.81)},
	"doriru_ude": {"name": "$gear_doriru_ude_drill_arm$", "slot": "sag", "price": 2400, "rank": 3, "desc": "$gear_spinning_drill_hand_worn_arm$", "stats": {"melee": 0.08, "speed": -0.03}, "weapon": {"hit": 7.4, "dmg": 1.9, "reach": 0.8, "style": "claw"}, "c1": Color(0.34, 0.31, 0.26)},
	"kajiki_mori": {"name": "$gear_kajiki_mori_marlin_harpoon$", "slot": "sag", "price": 0, "rank": 3, "legend": true, "desc": "$gear_roped_living_harpoon_canon_isari$", "stats": {"chakra": 20}, "weapon": {"hit": 6.6, "dmg": 1.75, "reach": 1.5, "style": "staff"}, "c1": Color(0.52, 0.12, 0.16)},
	"ei_yumi": {"name": "$gear_ei_yumi_stingray_bow$", "slot": "sag", "price": 0, "rank": 3, "legend": true, "desc": "$gear_stingray_shaped_bow_that_fires$", "stats": {"chakra": 15}, "weapon": {"hit": 5.6, "dmg": 1.45, "reach": 0.2, "style": "blade", "ranged": true}, "c1": Color(0.52, 0.54, 0.58)},
	"hono_ken": {"name": "Honō no Ken", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_fire_sword_takumi_village_releases$", "stats": {"melee": 0.06}, "weapon": {"hit": 7.2, "dmg": 1.85, "reach": 0.8, "style": "sword", "boost": {"katon": 0.15}}, "c1": Color(0.27, 0.28, 0.29)},
	"gariando": {"name": "Gariantō", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_three_pronged_sword_with_wire$", "stats": {"speed": 0.03}, "weapon": {"hit": 6.6, "dmg": 1.7, "reach": 0.6, "style": "sword"}, "c1": Color(0.25, 0.32, 0.78)},
	"fujaku": {"name": "Fujaku Hishō Shōken", "slot": "el", "price": 0, "rank": 4, "legend": true, "desc": "$gear_takumi_made_twin_short_swords$", "stats": {"speed": 0.06, "chakra": 20}, "weapon": {"hit": 5.6, "dmg": 1.45, "reach": 0.3, "style": "dual", "boost": {"fuuton": 0.15}, "fuuton_cost": 0.55}, "c1": Color(0.62, 0.78, 0.9)},
	"mugen_kogai": {"name": "Mugen Kōgai", "slot": "sirt", "price": 0, "rank": 4, "legend": true, "desc": "$gear_tiger_faced_breastplate_absorbs_chakra$", "stats": {"chakra": 30}, "look": {"back_item": "mugen_kogai"}, "c1": Color(0.93, 0.93, 0.92)},
	"kuwa": {"name": "$gear_kuwa_hoe$", "slot": "sag", "price": 240, "rank": 0, "desc": "$gear_long_handled_field_hoe_with$", "stats": {}, "weapon": {"hit": 5.2, "dmg": 1.35, "reach": 1.0, "style": "heavy"}, "c1": Color(0.47, 0.34, 0.21)},
	"naitosodo": {"name": "Naitosōdo", "slot": "sag", "price": 1500, "rank": 2, "desc": "$gear_european_short_sword_with_golden$", "stats": {"speed": 0.02}, "weapon": {"hit": 5.8, "dmg": 1.55, "reach": 0.8, "style": "sword"}, "c1": Color(0.8, 0.82, 0.85)},
	"hiraki_tate": {"name": "$gear_hiraki_date_opening_shield$", "slot": "sag", "price": 1250, "rank": 2, "desc": "$gear_bracer_when_closed_segmented_shield$", "stats": {}, "weapon": {"hit": 4.8, "dmg": 1.25, "reach": 0.35, "style": "claw"}, "c1": Color(0.86, 0.84, 0.88)},
	"nobi_ude": {"name": "$gear_nobi_ude_extending_arm$", "slot": "sag", "price": 1700, "rank": 2, "desc": "$gear_steam_powered_giant_mechanical_hand$", "stats": {"speed": -0.04}, "weapon": {"hit": 5.8, "dmg": 1.55, "reach": 0.4, "style": "claw"}, "c1": Color(0.46, 0.47, 0.52)},
	"sekka_kote": {"name": "$gear_sekka_kote_petrifying_gauntlet$", "slot": "sag", "price": 0, "rank": 3, "legend": true, "desc": "$gear_eye_gauntlet_opens_turns_what$", "stats": {"chakra": 15}, "weapon": {"hit": 5.4, "dmg": 1.4, "reach": 0.3, "style": "claw"}, "c1": Color(0.3, 0.24, 0.42)},
	"tenro_doriru": {"name": "$gear_tenro_doriru_arm_drill$", "slot": "el", "price": 1500, "rank": 2, "desc": "$gear_spinning_drills_worn_both_forearms$", "stats": {"melee": 0.05, "speed": -0.02}, "weapon": {"hit": 6.0, "dmg": 1.55, "reach": 0.6, "style": "claw"}, "c1": Color(0.62, 0.64, 0.68)},
	"ryujin": {"name": "$gear_ryujin_dragon_blade$", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_lets_use_five_natures_with$", "stats": {"chakra": 30}, "weapon": {"hit": 6.2, "dmg": 1.75, "reach": 0.8, "style": "blade"}, "c1": Color(0.56, 0.68, 0.76)},
	"jo": {"name": "Jō", "slot": "sag", "price": 140, "rank": 0, "desc": "$gear_straight_oak_stick_shorter_than$", "stats": {"speed": 0.03}, "weapon": {"hit": 4.3, "dmg": 1.05, "reach": 0.5, "style": "staff"}, "c1": Color(0.56, 0.42, 0.27)},
	"chakra_oltasi": {"name": "Chakura Tsurizao", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_red_fishing_rod_woven_from$", "stats": {"chakra": 25}, "weapon": {"hit": 6.0, "dmg": 1.55, "reach": 0.5, "style": "staff"}, "c1": Color(0.72, 0.1, 0.16)},
	"kamci": {"name": "$gear_whip$", "slot": "sag", "price": 480, "rank": 1, "desc": "$gear_long_braided_whip_with_leather$", "stats": {"speed": 0.05}, "weapon": {"hit": 4.8, "dmg": 1.2, "reach": 1.7, "style": "chain"}, "c1": Color(0.3, 0.18, 0.1)},
	"sansetsukon": {"name": "$gear_sansetsukon_three_section_staff$", "slot": "sag", "price": 720, "rank": 2, "desc": "$gear_three_wooden_sticks_joined_by$", "stats": {"def": 1}, "weapon": {"hit": 5.6, "dmg": 1.45, "reach": 1.2, "style": "chain"}, "c1": Color(0.5, 0.3, 0.16)},
	"nunchaku": {"name": "Nunchaku", "slot": "sag", "price": 550, "rank": 1, "desc": "$gear_two_hard_wooden_sticks_joined$", "stats": {"speed": 0.06}, "weapon": {"hit": 5.0, "dmg": 1.25, "reach": 0.7, "style": "chain"}, "c1": Color(0.45, 0.18, 0.1)},
	"johyo": {"name": "$gear_johyo_rope_dart$", "slot": "sag", "price": 700, "rank": 1, "desc": "$gear_long_rope_with_bamboo_handle$", "stats": {"speed": 0.04}, "weapon": {"hit": 5.0, "dmg": 1.25, "reach": 1.6, "style": "chain"}, "c1": Color(0.68, 0.62, 0.3)},
	"kusarigama": {"name": "Kusarigama", "slot": "sag", "price": 1400, "rank": 2, "desc": "$gear_hanzo_style_chain_sickle_long$", "stats": {"melee": 0.05}, "weapon": {"hit": 5.8, "dmg": 1.5, "reach": 1.3, "style": "chain"}, "c1": Color(0.2, 0.17, 0.29)},
	"el_shuriken": {"removed": true, "name": "$gear_giant_shuriken$", "slot": "sag", "price": 700, "rank": 2, "desc": "$gear_giant_four_armed_shuriken_held$", "stats": {}, "weapon": {"hit": 6, "dmg": 1.6, "reach": 0.8, "style": "heavy"}, "c1": Color(0.5, 0.52, 0.56)},
	"yagura_sopa": {"name": "$gear_yaguras_hooked_staff$", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_long_staff_mizukage_sanbis_host$", "stats": {"chakra": 30, "def": 3}, "weapon": {"hit": 6, "dmg": 1.6, "reach": 1.3, "style": "staff", "special": "pull"}, "c1": Color(0.18, 0.2, 0.26)},
	"temari_ogi": {"name": "Temari no Ōōgi", "slot": "sag", "price": 0, "rank": 2, "legend": true, "desc": "$gear_wind_masters_giant_folding_iron$", "stats": {"chakra": 30}, "weapon": {"hit": 6.0, "dmg": 1.6, "reach": 1.2, "style": "fan", "boost": {"fuuton": 0.10}}, "c1": Color(0.93, 0.87, 0.74)},
	"yelpaze": {"name": "$gear_war_fan$", "slot": "sag", "price": 700, "rank": 2, "desc": "$gear_large_iron_fan_strengthens_fuuton$", "stats": {"chakra": 30}, "weapon": {"hit": 5.5, "dmg": 1.4, "reach": 0.8, "style": "fan"}, "c1": Color(0.85, 0.82, 0.75)},
	# --- gözler (goz = sağ/sol göz yuvasına takılır; satılmaz). Örnek başına "lvl" (tomoe 1-3) ve "origin" (dogustan/nakil)
	"goz_sharingan": {"name": "Sharingan", "slot": "goz", "price": 0, "rank": 0, "desc": "$gear_uchihas_copying_eye_copies_techniques$", "stats": {"melee": 0.05, "chakra": 10}, "eye": {"kind": 1, "name": "Sharingan"}, "c1": Color(0.8, 0.05, 0.08)},
	"goz_mangekyo": {"name": "Mangekyō Sharingan", "slot": "goz", "price": 0, "rank": 0, "desc": "$gear_kaleidoscope_eye_awakened_through_great$", "stats": {"melee": 0.1, "chakra": 30}, "eye": {"kind": 4, "name": "Mangekyō Sharingan"}, "c1": Color(0.8, 0.05, 0.08)},
	"goz_ems": {"name": "$menus_eternal_mangekyo_sharingan$", "slot": "goz", "price": 0, "rank": 0, "desc": "$gear_born_from_two_mangekyo_fused$", "stats": {"melee": 0.15, "chakra": 50}, "eye": {"kind": 5, "name": "$eyes_eternal_mangekyo$"}, "c1": Color(0.8, 0.05, 0.08)},
	"goz_rinnegan": {"name": "Rinnegan", "slot": "goz", "price": 0, "rank": 0, "desc": "$gear_legendary_ringed_eye_power_six$", "stats": {"melee": 0.22, "chakra": 150, "def": 6, "hp": 80, "speed": 0.03}, "eye": {"kind": 6, "name": "Rinnegan"}, "c1": Color(0.6, 0.5, 0.85)},
	"goz_byakugan": {"name": "Byakugan", "slot": "goz", "price": 0, "rank": 0, "desc": "$gear_hyugas_all_seeing_white_eye$", "stats": {"melee": 0.08, "def": 2}, "eye": {"kind": 2, "name": "Byakugan"}, "c1": Color(0.9, 0.9, 0.96)},
	"goz_ketsuryugan": {"name": "Ketsuryūgan", "slot": "goz", "price": 0, "rank": 0, "desc": "$gear_blood_red_eye_chinoike_genjutsu$", "stats": {"chakra": 20, "melee": 0.05}, "eye": {"kind": 3, "name": "Ketsuryūgan"}, "c1": Color(0.7, 0.08, 0.1)},
	"goz_tenseigan": {"name": "Tenseigan", "slot": "goz", "price": 0, "rank": 0, "desc": "$gear_eye_that_shines_like_moonlight$", "stats": {"chakra": 60, "def": 4}, "eye": {"kind": 7, "name": "Tenseigan"}, "c1": Color(0.55, 0.75, 1.0)},
	"goz_jogan": {"name": "Jōgan", "slot": "goz", "price": 0, "rank": 0, "desc": "$gear_mysterious_eye_that_sees_unseen$", "stats": {"chakra": 40, "speed": 0.04}, "eye": {"kind": 8, "name": "Jōgan"}, "c1": Color(0.45, 0.65, 1.0)},
	# --- efsanevi silahlar (satılmaz: S/A görevleri ve boss ödülü). special: vuruş yeteneği
	"kubikiribocho": {"name": "Kubikiribōchō", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_giant_cleaver_among_seven_swordsmen$", "stats": {"hp": 40, "speed": -0.06}, "weapon": {"hit": 8.5, "dmg": 2.4, "reach": 1.3, "style": "heavy", "special": "lifesteal"}, "c1": Color(0.78, 0.8, 0.84)},
	"samehada": {"name": "Samehada", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_living_sword_covered_scales_wrapped$", "stats": {"chakra": 60, "speed": -0.05}, "weapon": {"hit": 7.5, "dmg": 2.2, "reach": 1.2, "style": "heavy", "special": "drain", "boost": {"suiton": 0.10}}, "c1": Color(0.25, 0.32, 0.5)},
	"nanato": {"name": "$gear_nanato_killer_bs_seven_swords$", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_killer_bs_seven_thin_swords$", "stats": {"speed": 0.06}, "weapon": {"hit": 6.0, "dmg": 1.9, "reach": 1.1, "style": "sword"}, "c1": Color(0.75, 0.1, 0.12)},
	"kokuto": {"name": "$gear_kokuto_black_sword$", "slot": "sag", "price": 0, "rank": 3, "legend": true, "desc": "$gear_katana_with_darkened_non_reflective$", "stats": {"speed": 0.03}, "weapon": {"hit": 6.0, "dmg": 1.7, "reach": 0.9, "style": "sword"}, "c1": Color(0.12, 0.12, 0.14)},
	"shichiseiken": {"name": "$gear_shichiseiken_seven_star_sword$", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_treasure_sage_six_paths_sword$", "stats": {"chakra": 40, "speed": -0.04}, "weapon": {"hit": 7.5, "dmg": 2.1, "reach": 1.3, "style": "heavy"}, "c1": Color(0.84, 0.89, 0.95)},
	"kokinjo": {"name": "$gear_kokinjo_golden_rope$", "slot": "sirt", "price": 0, "rank": 4, "legend": true, "desc": "$gear_treasure_sage_six_paths_thick$", "stats": {"chakra": 30}, "look": {"back_item": "kokinjo"}, "c1": Color(0.98, 0.82, 0.3)},
	"benihisago": {"name": "$gear_benihisago_crimson_gourd$", "slot": "sirt", "price": 0, "rank": 4, "legend": true, "desc": "$gear_treasure_sage_six_paths_gourd$", "stats": {"chakra": 30}, "look": {"back_item": "benihisago"}, "c1": Color(0.66, 0.1, 0.16)},
	"kohaku": {"name": "$gear_kohaku_no_johei_amber_purifying$", "slot": "sirt", "price": 0, "rank": 4, "legend": true, "desc": "$gear_treasure_sage_six_paths_earthen$", "stats": {"chakra": 30}, "look": {"back_item": "kohaku"}, "c1": Color(0.82, 0.46, 0.18)},
	"kiba": {"name": "$gear_kiba_twin_lightning_blades$", "slot": "el", "price": 0, "rank": 4, "legend": true, "desc": "$gear_twin_lightning_blades_seven_swordsmen$", "stats": {"speed": 0.04}, "weapon": {"hit": 6.5, "dmg": 1.8, "reach": 0.8, "style": "sword", "special": "raiton"}, "c1": Color(0.95, 0.85, 0.35)},
	"hiramekarei": {"name": "Hiramekarei", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_wide_two_handled_sword_stores$", "stats": {"chakra": 40}, "weapon": {"hit": 7.5, "dmg": 2.1, "reach": 1.7, "style": "heavy", "special": "extend"}, "c1": Color(0.3, 0.45, 0.75)},
	"shibuki": {"name": "Shibuki", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_sword_wrapped_thick_purple_scroll$", "stats": {"def": 2}, "weapon": {"hit": 7, "dmg": 2.0, "reach": 1.1, "style": "heavy", "special": "explode"}, "c1": Color(0.85, 0.8, 0.65)},
	"nuibari": {"name": "Nuibari", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_giant_needle_sword_with_wire$", "stats": {"speed": 0.05}, "weapon": {"hit": 6.5, "dmg": 1.7, "reach": 1.6, "style": "staff", "special": "pull"}, "c1": Color(0.8, 0.82, 0.86)},
	"kabutowari": {"name": "Kabutowari", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_axe_right_hand_hammer_left$", "stats": {"def": 4, "speed": -0.06}, "weapon": {"hit": 8, "dmg": 2.3, "reach": 1.0, "style": "heavy", "special": "armor_break"}, "c1": Color(0.45, 0.45, 0.48)},
	"chokuto": {"name": "$gear_kusanagi_style_chokuto$", "slot": "sag", "price": 0, "rank": 3, "legend": true, "desc": "$gear_straight_ninjato_sasuke_carried_after$", "stats": {"speed": 0.04, "melee": 0.1}, "weapon": {"hit": 7, "dmg": 1.95, "reach": 1.0, "style": "sword", "special": "flow"}, "c1": Color(0.85, 0.87, 0.9)},
	"raijin": {"name": "$gear_raijin_sword$", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_edge_made_pure_lightning_chakra$", "stats": {"chakra": 30}, "weapon": {"hit": 7, "dmg": 2.0, "reach": 1.2, "style": "sword", "special": "raiton"}, "c1": Color(1.0, 0.9, 0.3)},
	"ruzgar_bicak": {"name": "$gear_futon_chakura_wind_chakra_blade$", "slot": "el", "price": 0, "rank": 3, "legend": true, "desc": "$gear_translucent_light_blade_made_only$", "stats": {"melee": 0.12}, "weapon": {"hit": 6.5, "dmg": 1.75, "reach": 0.8, "style": "blade", "special": "wind"}, "c1": Color(0.55, 1.0, 0.75)},
	"fuma_shuriken": {"name": "Fūma Shuriken", "slot": "sag", "price": 0, "rank": 3, "legend": true, "desc": "$gear_shuriken_with_four_sickle_blades$", "stats": {"speed": 0.02}, "weapon": {"hit": 7, "dmg": 1.9, "reach": 1.1, "style": "heavy", "special": "wind", "ranged": true}, "c1": Color(0.55, 0.57, 0.62)},
	"kyodai_shuriken": {"name": "Kyodai Shuriken", "slot": "sag", "price": 2400, "rank": 3, "desc": "$gear_giant_four_cornered_shuriken_bigger$", "stats": {"def": 2}, "weapon": {"hit": 9, "dmg": 2.3, "reach": 1.4, "style": "heavy", "ranged": true}, "c1": Color(0.22, 0.21, 0.2)},
	"fuma_makimono": {"name": "Kuchiyose Fūma", "slot": "sag", "price": 2000, "rank": 3, "desc": "$gear_summoning_scroll_when_opened_three$", "stats": {"chakra": 20}, "weapon": {"hit": 6, "dmg": 1.6, "reach": 0.6, "style": "heavy", "ranged": true}, "c1": Color(0.92, 0.88, 0.76)},
	"bashosen": {"name": "Bashōsen", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_treasure_fan_sage_six_paths$", "stats": {"chakra": 40}, "weapon": {"hit": 5.5, "dmg": 1.5, "reach": 0.9, "style": "fan"}, "c1": Color(0.72, 0.1, 0.2)},
	"gunbai": {"name": "$gear_gunbai_war_fan$", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_giant_round_iron_fan_its$", "stats": {"def": 10, "chakra": 20}, "weapon": {"hit": 6.5, "dmg": 1.8, "reach": 1.1, "style": "fan", "special": "gust", "boost": {"katon": 0.10}}, "c1": Color(0.75, 0.15, 0.15)},
	"uc_tirpan": {"name": "$gear_three_bladed_scythe$", "slot": "sag", "price": 0, "rank": 4, "legend": true, "desc": "$gear_giant_red_three_bladed_scythe$", "stats": {"melee": 0.1}, "weapon": {"hit": 7.5, "dmg": 2.15, "reach": 1.4, "style": "heavy"}, "c1": Color(0.75, 0.12, 0.12)},
	"kusanagi": {"name": "Kusanagi no Tsurugi", "slot": "el", "price": 3400, "rank": 3, "desc": "$gear_straight_sword_with_no_guard$", "stats": {"melee": 0.08, "speed": 0.04}, "weapon": {"hit": 6.0, "dmg": 1.5, "reach": 0.6, "style": "blade"}, "c1": Color(0.78, 0.8, 0.84)},
	"homatsu_kiseru": {"name": "$gear_homatsu_kiseru_bubble_pipe$", "slot": "el", "price": 2600, "rank": 3, "desc": "$gear_bamboo_bubble_pipe_utakatas_style$", "stats": {"chakra": 25}, "weapon": {"hit": 4.0, "dmg": 1.2, "reach": 0.4, "style": "staff", "boost": {"suiton": 0.10}}, "c1": Color(0.82, 0.72, 0.5)},
	"hiraishin_kunai": {"name": "Hiraishin Kunai", "slot": "el", "price": 3200, "rank": 3, "desc": "$gear_three_pronged_kunai_wrapped_with$", "stats": {"speed": 0.06, "melee": 0.06}, "weapon": {"hit": 5.5, "dmg": 1.4, "reach": 0.3, "style": "blade", "special": "hiraishin"}, "c1": Color(0.95, 0.85, 0.3)},
	"raikage_kote": {"name": "Raikage no Kote", "slot": "el", "price": 0, "rank": 4, "legend": true, "desc": "$gear_thick_golden_bracers_fourth_raikage$", "stats": {"melee": 0.1, "def": 4}, "weapon": {"hit": 6.5, "dmg": 1.75, "reach": 0.3, "style": "dual", "special": "raiton", "boost": {"raiton": 0.10}}, "c1": Color(0.84, 0.72, 0.42)},
	"sai": {"name": "Sai", "slot": "el", "price": 380, "rank": 1, "desc": "$gear_two_handed_three_pronged_defensive$", "stats": {"def": 3}, "weapon": {"hit": 5, "dmg": 1.25, "reach": 0.2, "style": "dual"}, "c1": Color(0.7, 0.72, 0.76)},
}

## Efsanevi silahlar (dükkânda yok; A/S görevleri, boss düşürmesi)
const LEGENDARY := ["chakra_oltasi", "sekka_kote", "ryujin", "hono_ken", "gariando", "fujaku", "mugen_kogai", "kajiki_mori", "ei_yumi", "kurosawa", "natato", "oni_kote", "nanato", "kokuto", "shichiseiken", "kokinjo", "benihisago", "kohaku", "yagura_sopa", "kubikiribocho", "samehada", "kiba", "hiramekarei", "shibuki", "nuibari", "kabutowari", "chokuto", "raijin", "ruzgar_bicak", "fuma_shuriken", "gunbai", "bashosen", "uc_tirpan"]


static func random_legendary() -> String:
	# Sis'in Yedi Kılıcı ganimet olarak düşmez: sahibini yenerek alınır (Swordsmen)
	return LEGENDARY.filter(func(x): return not x in MistSwords.IDS and not WH.INFO.has(x) and not x in ["nanato", "kokinjo", "benihisago", "kohaku"]).pick_random()   # Nanatō yalnız Hachibi yolunun talimiyle   # sahibi olan efsane silahlar da yalnız sahibinden düşer

## Mağazada satılanlar
const SHOP_CLOTHES := ["chakura_yoroi", "boenkyo_goz", "yuz_017", "shima_kamen", "uzu_kamen", "rinne_kamen", "rinne_kamen_ware", "rinne_kamen_zen", "joki_ocak", "uchiha_yakali", "uchiha_uzun", "uchiha_beyaz", "uchiha_polis", "uchiha_kolluk", "uchiha_haori", "kitsune_maske", "tengu_maske", "oni_maske", "kum_kabagi", "sirt_051", "sake_kabagi", "tisort", "uzun_gomlek", "ceket", "yakali", "kolsuz_yakali", "sargili_kolsuz", "file_atlet", "zirhli_gomlek", "kimono_ust",
	"ninja_pant", "sort", "sivil_pant", "sargili_pant", "hakama", "sandalet", "takviyeli_sandalet", "tabi", "zori",
	"tetsu_kabuto", "tsuno_kabuto", "daimyo_kanmuri", "kozan_kabuto", "tsuri_boshi", "shudo_zukin", "okina_zukin", "mekakushi_hotai", "megane", "katamen_fukumen", "fuin_gantai", "katame_hotai", "neko_zukin", "fukumen_zukin", "sarashi_bo", "sarashi_zukin", "kami_hana", "gama_hitai", "kasa", "kapuson", "kafa_bandaji", "bandana", "bez_maske", "gozluk", "gaz_maskesi", "anbu_maske", "anbu_kurt", "anbu_kus", "anbu_ayi",
	"deri_yelek", "suna_yelek", "kiri_yelek", "kumo_yelek", "iwa_yelek", "samuray_zirh",
	"atki", "kisa_pelerin", "seyahat_pelerini", "haori", "uzun_palto",
	"kol_sargisi", "eldiven", "kolluk", "bacak_koruma", "tam_koruma", "aletli_kemer", "kilic_kini", "sirt_cantasi", "dev_parsomen", "sirt_shuriken",
	# genişletilmiş gardırop
	"hachimaki", "hachimaki_kizil", "haydut_bandana", "col_sarigi", "jingasa", "kabuto", "tengai", "golge_kapuson", "col_kapusonu", "yirtik_kasa",
	"mempo", "goz_bandi", "col_pecesi", "kizil_maske", "anbu_tilki", "anbu_kaplan", "anbu_yilan", "anbu_maymun",
	"gi_beyaz", "gi_siyah", "kesis_ustu", "arma_gomlek", "beyaz_arma", "cizgili_tisort", "denizci_ust", "panel_ceket", "kizil_ceket", "atlet", "tek_kol_ust",
	"yamali_gomlek", "yamali_kolsuz", "file_kolsuz", "biyeli_kimono", "yukata", "tunik", "deri_ceket", "golge_ust",
	"bol_pantolon", "col_salvari", "kapri", "kisa_sort", "yamali_pant", "kizil_hakama", "siyah_pant",
	"deri_cizme", "zirhli_cizme", "yuksek_sandal", "siyah_tabi",
	"zincir_yelek", "kayis_kosum", "deri_pul_zirh", "gogus_plakasi", "ame_yelek", "jonin_koyu",
	"panco", "yirtik_pelerin", "jinbaori", "kesis_cubbesi", "kesa", "bantli_palto", "mino", "gece_pelerini",
	"omuz_zirhi", "dizlik", "agir_zirh", "uzun_sargi_eldiven", "tespih", "sirt_sepeti", "bel_parsomenleri", "bel_cantasi", "sashimono", "ip_kangali"]
const SHOP_WEAPONS := ["mateki", "sai", "kunai", "senbon", "tonfa", "bo", "tanto", "kama", "zincirli_kunai", "pence", "musta",
	"wakizashi", "katana", "yelpaze", "kusarigama", "johyo", "nunchaku", "mizrak", "shakujo", "jo", "tenro_doriru", "kuwa", "naitosodo", "hiraki_tate", "nobi_ude", "hasami_kote", "soha_kote", "doriru_ude", "igne_tufegi", "dako", "tsurukame", "jidanda", "kunai_hasshaki", "enmaku_kote", "nester", "flail", "kusari_fubo", "cift_tirpan", "shinobigote", "katoringu", "tekko", "kusari_fundo", "kunai_to", "ono", "tate", "katar", "amagasa", "sasumata", "konbo", "kanabo", "yumi", "arbalet", "fukiya", "sapan", "bilek_senbon", "kyomei_supika", "kamci", "sansetsukon", "savas_cekici", "chakra_bicak", "nodachi", "kyodai_shuriken", "fuma_makimono"]
## Sadece görev ödülü olarak düşen (dükkânda satılmayan) parçalar dahil ödül havuzu
const REWARD_POOL := ["kafa_bandaji", "gozluk", "kasa", "kapuson", "atki", "kol_sargisi", "eldiven", "kolluk", "bacak_koruma", "tabi", "hakama",
	"kisa_pelerin", "haori", "dev_parsomen", "sirt_shuriken", "senbon", "kama", "pence", "zincirli_kunai", "wakizashi",
	"suna_yelek", "kiri_yelek", "kumo_yelek", "iwa_yelek", "chakra_bicak", "nodachi", "samuray_zirh", "uzun_palto", "anbu_kurt", "anbu_kus", "anbu_ayi",
	"hachimaki_kizil", "jingasa", "kabuto", "kabuto_kizil", "mempo", "mempo_kizil", "golge_kapuson", "arma_gomlek", "beyaz_arma", "golge_ust", "panel_ceket",
	"siyah_pant", "kizil_hakama", "zirhli_cizme", "siyah_tabi", "zincir_yelek", "deri_pul_zirh", "lake_zirh", "jonin_koyu", "jinbaori", "sennin_haorisi",
	"bantli_palto", "gece_pelerini", "omuz_zirhi", "agir_zirh", "bel_parsomenleri", "sashimono", "anbu_tilki", "anbu_kaplan", "anbu_yilan", "anbu_maymun",
	"org_pelerini", "kok_yelek", "cizik_alin"]


## Görev ödülü: rütbeye uygun rastgele parça (yoksa "")
static func random_reward(rank: int) -> String:
	var pool = REWARD_POOL.filter(func(id): return int(ITEMS[id].get("rank", 0)) <= rank and not is_legacy_piece(id))   # eski tek parça kıyafetler (pantolon, ayakkabı...) ödül olmaz
	return pool.pick_random() if not pool.is_empty() else ""


## Benzersiz (nadir/efsane "u_…") eşyanın taban kimliği: kombo/animasyon, silah şartlı jutsu, düşman anahtar kombosu
## tabana göre çalışır (efsane sürüm gelince düz vuruş genel kombosuna dönüyordu)
static func base_id(id: String) -> String:
	if id.begins_with("u_"):
		return String(_custom().get(id, {}).get("base", id))
	return id


## Aynı karakterin aynı kıyafeti iki kez vardı (kanon set + Shinobi Striker kopyası): kopya kaldırıldı, eski kimlik kalan sete gider
## (kayıtlardaki çanta / takılı eşya _migrate_sets ile çevrilir; NPC görünüşlerindeki eski set_id SetEl ve item() üstünden çözülür)
const MERGED_SETS := {"ss_kopuk": "set_awa", "ss_yedi_kanat": "set_nanao", "ss_lav_zirh": "set_yogan", "ss_kedi_alev": "set_nekomata",
	"ss_genjutsu_sargi": "set_genso", "ss_algi": "set_taka_kunoichi", "ss_onluk": "set_uzumaki_haha", "ss_demir_dovme": "set_kumo_uta",
	"ss_buhar_zirh": "set_joki", "ss_anbu_kapuson": "set_anbu_byakue", "ss_bilge_palto": "set_sennin_shugyo", "ss_genc_canavar": "set_goken",
	"ss_kaplumbaga": "set_kiri_atki"}
## Oyundan kaldırılan setler (Striker plaj / mayo setleri, kullanıcı isteği 2026-11-25): kimlik -> satış fiyatı.
## Kayıtta varsa yarı fiyatına satılır (_migrate_sets); eski NPC görünüşünde kalmışsa temel set (REMOVED_TO) gibi kurulur.
const REMOVED_SETS := {"ss_sahil": 900, "ss_sahil_hibiskus": 900, "ss_sahil_denizci": 900, "ss_sahil_gok": 900, "ss_sahil_flamingo": 900,
	# 2026-12-28 kullanıcı listesi: 44 Striker / kostüm seti oyundan kaldırıldı
	"ss_antrenman": 900, "ss_antrenman_geishun": 900, "ss_bulut_striker": 900, "ss_bulut_striker_toprak": 900, "ss_bulut_striker_yildiz": 900, "ss_genclik": 900, "ss_genclik_ayi": 900, "ss_genclik_kedi": 900, "ss_genclik_ruh": 900, "ss_gosterisli": 900, "ss_gosterisli_bahar": 900, "ss_gosterisli_hava": 900, "ss_gunesi": 900, "ss_harika": 900, "ss_harika_yildiz": 900, "ss_iryo_hemsire": 900, "ss_iryo_hemsire_bahar": 900, "ss_kara_palto": 1500, "ss_kaya_striker": 900, "ss_kaya_striker_kurtarici": 900, "ss_kaya_striker_postaci": 900, "ss_kum_striker": 900, "ss_kum_striker_balon": 900, "ss_kum_striker_kabile": 900, "ss_kurbaga": 900, "ss_kutlama": 1500, "ss_kuyruklu_beyaz": 1500, "ss_mevsim": 900, "ss_ninja_yolu_tisort": 500, "ss_samuray_kuro": 1500, "ss_simsek_kiyafet": 1500, "ss_sis_striker": 900, "ss_sis_striker_beyaz": 900, "ss_sis_striker_siyah": 900, "ss_siyah_tulum": 1500, "ss_tatli": 900, "ss_tatli_baklava": 900, "ss_tatli_kultur": 900, "ss_yaprak_striker": 900, "ss_yaprak_striker_kovboy": 900, "ss_yaprak_striker_matador": 900, "ss_yaz": 1500, "ss_yelpaze_zirh": 1500, "ss_yirminci": 900,
	# 2026-12-28 temizlik
	"ss_aka_kappa": 1800, "ss_midori_hirosode": 1800, "ss_cha_kunoichi": 1800, "ss_kuro_udewa": 1800, "ss_midori_dogubukuro": 1800, "ss_kiiro_kegawa": 1800, "ss_hai_kunoichi": 1800, "ss_sumire_seifuku": 1800, "ss_kuro_akamaki": 1800, "ss_kuro_kugutsu_ko": 1200,
	# 2026-12-28 temizlik 3
	"set_kazekiri": 1500,   # 2026-12-29 kullanıcı: oyundan kaldırıldı
	"ss_kurbaga_bilge": 1500, "ss_kurbaga_bilge2": 1500, "ss_yilan_cubbe": 250, "ss_tavsan_tanri": 900, "ss_tavsan_tanri2": 1500, "ss_maskeli_genc": 1500, "ss_alti_yol": 1500, "ss_kod": 1500, "ss_seytan": 900, "ss_delta": 900, "ss_denki": 900}
const REMOVED_TO := "set_shinobi"
## Aynı adlı ve aynı görünüşlü yüz eşyası kopyaları (dükkândaki asılları kalır)
const MERGED_ITEMS := {"yuz_001": "anbu_kurt", "yuz_003": "anbu_ayi", "yuz_011": "oni_maske", "yuz_013": "tengu_maske", "yuz_016": "kok_maskesi"}


static func item(id: String) -> Dictionary:
	if MERGED_SETS.has(id):
		id = String(MERGED_SETS[id])
	elif REMOVED_SETS.has(id):
		id = REMOVED_TO
	if ITEMS.has(id):
		return ITEMS[id]
	if SETS.has(id):
		return SETS[id]
	if STRIKER.SETS.has(id):
		return STRIKER.SETS[id]
	if id.begins_with("modw_"):   # oyuncunun kendi silahı
		return LazyFx.g("Modlar").silah(id)
	if id.begins_with("mod_"):   # oyuncunun kendi kıyafeti
		return LazyFx.g("KiyafetMod").item(id)
	if id.begins_with("set_v_"):   # köy sivil setleri
		return load("res://scripts/core/village_wear.gd").SETS.get(id, {})
	if id.begins_with("u_"):
		return _custom().get(id, {})
	return {}


## Kendi modeli olan özel silah ("skin": true, ör. Hakkō Chakura Tō): kombo/kın/tutuş tabanınki (tantō), yalnız görünen model kendisi.
## Benzersiz sürümü ("Kan Kızılı Hakkō Chakura Tō" = u_…) de aynı modeli taşır. Yoksa "".
static func skin_id(id: String) -> String:
	var cur = id
	for _k in 3:
		if cur.begins_with("modw_") or (ITEMS.has(cur) and bool(ITEMS[cur].get("skin", false))):
			return cur
		var it: Dictionary = item(cur)
		if not it.has("base") or String(it["base"]) == cur:
			return ""
		cur = String(it["base"])
	return ""


## Görünüm/kın için taban eşya: benzersiz eşyalar ("Ay Işığı Katana" = u_...) modeli bulunamayıp kısa bıçağa düşüyordu.
## Eski kayıtlarda taban kaydı yoksa addan bulunur (ön ek + taban adı) ve saklanır.
static func visual_id(id: String) -> String:
	if id.begins_with("modw_"):
		return visual_id(String(item(id)["base"]))
	if not id.begins_with("u_"):
		return String(ITEMS.get(id, {}).get("base", id))   # özel silah: taban modelin görünüşü (Hakkō Chakura Tō = tantō)
	var it: Dictionary = item(id)
	if it.has("base"):
		return visual_id(String(it["base"])) if ITEMS.has(String(it["base"])) or String(it["base"]).begins_with("modw_") else String(it["base"])   # taban da özel silahsa onun tabanı (Hakkō -> tantō); eskiden model bulunamayıp düz kutu çıkıyordu
	var best = ""
	for k in ITEMS:
		var nm = String(ITEMS[k].get("name", ""))
		if nm != "" and Lang.src(String(it.get("name", ""))).ends_with(" " + Lang.src(nm)) and ITEMS[k].get("slot", "") == it.get("slot", "") and nm.length() > best.length():
			best = k
	if best != "":
		it["base"] = best
		return best
	return id


# ------------------------------------------------------------------ benzersiz (rastgele üretilmiş) eşyalar ve dönen dükkân stoku
## Kayıtta saklanır (profile.custom_items): id -> eşya sözlüğü (Color'lar hex)
static var _ccache := {}   # çalışma zamanı kopyaları (renkler Color); kayıtta hex kalır
static func _custom() -> Dictionary:
	var pr = Game.profile
	if pr.is_empty():
		return {}
	if not pr.has("custom_items"):
		pr["custom_items"] = {}
	var cm: Dictionary = pr["custom_items"]
	for k in cm:
		if not _ccache.has(k):
			var it: Dictionary = (cm[k] as Dictionary).duplicate(true)
			for ck in ["c1", "c2"]:
				if it.get(ck) is String:
					it[ck] = Color.html(it[ck])
			if String(it.get("name", "")).contains(" (Beyaz Işık Chakra Kılıcı)"):   # eski uzun ad UI'da taşıyordu (romaji kuralı)
				it["name"] = String(it["name"]).replace(" (Beyaz Işık Chakra Kılıcı)", "")
				cm[k]["name"] = it["name"]
			_ccache[k] = it
	return _ccache


const U_PREFIX := {"w": ["$gear_blood_crimson$", "$gear_storm_cutter$", "$gear_silent_shadow$", "$gear_dragon_fang$", "$gear_moonlight$", "$clans_black_lightning$", "$gear_sand_whisper$", "$gear_mist_phantom$", "$gear_rock_breaker$", "$gear_wind_scream$"],
	"c": ["$gear_master_weaver$", "$gear_soul_sealed$", "$gear_night_hunter$", "$gear_war_master$", "$gear_ancient_clan$", "$gear_storm_wanderer$", "$gear_shadow_veiled$", "$gear_red_lotus$", "$skills_sur_can2_name$", "$gear_white_crane$"]}
const U_EXTRA := ["def", "hp", "chakra", "speed", "melee"]


## Taban eşyadan benzersiz bir sürüm üretir: güçlü istatistikler, ek özellik, özel ad ve renk (tier 3 nadir, 4 efsane)
static func make_unique(base_id: String, kind: String, seed_v: int) -> String:
	var b: Dictionary = ITEMS.get(base_id, {})
	if b.is_empty():
		return ""
	var id = "u_%d" % (absi(seed_v) % 100000000)
	if _custom().has(id):
		return id
	var cm: Dictionary = Game.profile["custom_items"]
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_v
	var tier = 4 if rng.randf() < 0.25 else 3
	var it: Dictionary = b.duplicate(true)
	var k = (1.5 if tier == 3 else 2.2) + rng.randf() * 0.5
	var st: Dictionary = (it.get("stats", {}) as Dictionary).duplicate()
	for s in st:
		st[s] = float(st[s]) * k
	var ex = U_EXTRA[rng.randi() % U_EXTRA.size()]
	st[ex] = float(st.get(ex, 0.0)) + {"def": 4.0, "hp": 30.0, "chakra": 30.0, "speed": 0.03, "melee": 0.06}[ex] * (1.0 if tier == 3 else 1.8)
	it["stats"] = st
	if it.has("weapon"):
		var w: Dictionary = (it["weapon"] as Dictionary).duplicate()
		w["dmg"] = float(w.get("dmg", 1.0)) * (1.2 + rng.randf() * (0.2 if tier == 3 else 0.45))
		it["weapon"] = w
	it["base"] = base_id
	var pre = U_PREFIX[kind][rng.randi() % U_PREFIX[kind].size()]
	it["name"] = "%s %s" % [pre, b["name"]]
	it["desc"] = Lang.f("gear_unique", {"desc": b.get("desc", ""), "tier": "$gear_rare_item$" if tier == 3 else "$gear_legendary_item$", "text": "$gear_same_one_will_never_drop$"})
	it["price"] = int(maxf(400.0, float(b.get("price", 300))) * (4.0 if tier == 3 else 9.0))
	it["unique"] = tier
	it["rank"] = mini(int(b.get("rank", 0)), 2)
	var hue = rng.randf()
	it["c1"] = Color.from_hsv(hue, rng.randf_range(0.35, 0.8), rng.randf_range(0.25, 0.85)).to_html(false)
	it["c2"] = Color.from_hsv(fmod(hue + 0.5, 1.0), 0.7, 0.75).to_html(false)
	cm[id] = it
	_ccache.erase(id)
	return id


## Dükkân stoku: her 10 dakikada (gerçek zaman) köye göre değişen rastgele seçim + 2 benzersiz eşya
const TEMEL_SILAH := ["kunai", "tanto", "wakizashi", "katana"]
static func shop_stock(kind: String, vid: String) -> Array:
	var pool: Array = SHOP_WEAPONS if kind == "w" else SHOP_CLOTHES.filter(func(i): return not String(item(i).get("slot", "")) in OLD_CLOTH_SLOTS) + SHOP_SETS + START_SETS + STRIKER.SHOP.filter(func(i): return sex_ok(i, String(Game.profile.get("look", {}).get("gender", "m"))))
	var period = int(Time.get_unix_time_from_system() / 600.0)   # 10 dakikada bir yeni stok (30 dk boyunca hep aynı mallar görünüyordu)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%d|%s" % [kind, vid, period, String(Game.profile.get("name", ""))])
	var picks = pool.duplicate()
	if kind == "c":   # alınamayacak (cinsiyet / rütbe) mallar raftaki yeri doldurmasın; başka köylerin kıyafetleri de rafta döner
		var me: Dictionary = Game.profile
		var gn = str((me.get("look", {}) as Dictionary).get("gender", me.get("gender", "m")))
		picks = (picks + VILLAGE_SETS + KAGE_SETS + ANBU_SETS + KAGE_HATS).filter(func(i): return rank_gear_ok(i) and sex_ok(i, gn))   # klan ve köy şartı oyuncu için yok
	for i in range(picks.size() - 1, 0, -1):
		var j = rng.randi() % (i + 1)
		var t = picks[i]; picks[i] = picks[j]; picks[j] = t
	var out = picks.slice(0, mini(picks.size(), 10 if kind == "w" else 16))
	if kind == "w":   # temel silahlar her dükkânda hep rafta, en başta (2026-12-30 oyuncu: kılıç ararken hep nunçaku çıkıyordu)
		out = TEMEL_SILAH + out.filter(func(i): return not i in TEMEL_SILAH) + LazyFx.g("Modlar").silah_raf()
	if kind == "c":   # ANBU setleri yalnız ANBU'ya, Kage seti/şapkası yalnız o köyün Kage'sine (rütbesiz satılıyordu)
		for sid in KAGE_SETS + ANBU_SETS + KAGE_HATS:   # kendi köyününkiler her zaman rafta
			if rank_gear_ok(sid) and not sid in out and String(ANBU_VID.get(sid, KAGE_VID.get(sid, Progress.home()))) == Progress.home():
				out.append(sid)
		out.append_array(LazyFx.g("KiyafetMod").raf(str(((Game.profile as Dictionary).get("look", {}) as Dictionary).get("gender", Game.profile.get("gender", "m")))))   # oyuncunun kendi kıyafetleri hep rafta
	var bought: Array = Game.profile.get("unique_bought", [])
	for u in 2:
		var uid = make_unique(String(picks[(u * 7 + 3) % picks.size()]), kind, int(rng.randi()))
		if uid != "" and not uid in bought:
			out.insert(0, uid)
	return out


## Eski tek tek kıyafet yuvasının parçası mı (üst, pantolon, ayakkabı, yelek, dış giysi, kolluk): artık yalnız setlerin
## iç parçası; envantere eşya olarak girmez (grant reddeder, eski kayıtlardakiler satılıp Ryō'ya çevrilir)
static func is_legacy_piece(id: String) -> bool:
	return String(item(id).get("slot", "")) in OLD_CLOTH_SLOTS


static func fits(id: String, slot: String) -> bool:
	var s: String = item(id).get("slot", "")
	return s == slot or (s == "el" and slot == "sag") or (s == "goz" and slot in ["sag_goz", "sol_goz"]) or (s == "yuz" and slot == "kafa")


static func _hex(c) -> String:
	return Color(c).to_html(false)


## Envantere parça ekler, uid döner
static func grant(p: Dictionary, id: String, equip_slot := "", c1 = null, c2 = null, extra := {}) -> int:
	var it = item(id)
	if it.is_empty() or is_legacy_piece(id):
		return -1
	var uid = int(p.get("gear_uid", 0)) + 1
	p["gear_uid"] = uid
	if String(it.get("slot", "")) == "set":
		# set varsayılanları: üst giysinin ve pantolonun kendi renkleri
		for pt in it.get("parts", []):
			var psl = String(item(String(pt[0])).get("slot", ""))
			if psl == "govde" and c1 == null:
				c1 = pt[1] if pt[1] != null else item(String(pt[0])).get("c1", Color.WHITE)
			elif psl == "bacak" and c2 == null:
				c2 = pt[1] if pt[1] != null else item(String(pt[0])).get("c1", Color.WHITE)
	var g = {"uid": uid, "id": id, "c1": _hex(c1 if c1 != null else it.get("c1", Color.WHITE)), "c2": _hex(c2 if c2 != null else it.get("c2", it.get("c1", Color.WHITE)))}
	g.merge(extra, true)
	p["gear"].append(g)
	if equip_slot != "":
		p["equip"][equip_slot] = uid
	if p == Game.profile:
		teach_weapon_arts(p, id)
		grant_companions(p, id)
	return uid


## Kanon takım: silahla birlikte taşınan araçlar (Shichiseiken -> Kōkinjō, Benihisago, Kohaku no Jōhei; Hōken -> takımı).
## Silah hangi yoldan gelirse gelsin (sahibini yenmek, görev, eski kayıt) eşlikçileri de çantaya girer; çantanda olan ya da
## bir dostuna / örgüt üyene verdiğin araç yeniden verilmez.
## Kanon takım hazineleri (Kin / Gin: Shichiseiken + Kōkinjō + Benihisago + Kohaku) bir bütündür (2026-12-10 Discord: "birine sahipsen
## hepsi garanti olsun; mirasta biri kayboldu"): takımdan biri sende (ya da senin verdiğin birinde) ise eksikler her yüklemede çantana
## tamamlanır. Başkasına verdiğin parça kopyalanmaz.
static func complete_treasures(p: Dictionary) -> void:
	var own: Array = owned_ids(p)
	for wid in WH.INFO:
		var grp: Array = [String(wid)]
		for x in WH.INFO[wid].get("set", []):
			grp.append(String(x))
		if grp.size() < 2:
			continue
		var have := false
		for g in grp:
			if g in own or LazyFx.g("Friends").given_away(g):
				have = true
				break
		if not have:
			continue
		for g2 in grp:
			if not g2 in own and not LazyFx.g("Friends").given_away(g2):
				grant(p, g2)
				own = owned_ids(p)   # kılıç verilince ek parçaları da kendiliğinden gelir


static func grant_companions(p: Dictionary, id: String) -> void:
	if not WH.INFO.has(id):
		return
	for x in WH.INFO[id].get("set", []):
		var xs := String(x)
		if xs in owned_ids(p) or LazyFx.g("Friends").given_away(xs):
			continue
		grant(p, xs)


## Kılıca özgü teknikler (learn "weapon:<id>"): o kılıç ele geçince öğrenilir (Samehada, Kiba, Hiramekarei...)
static func teach_weapon_arts(p: Dictionary, id: String) -> void:
	for jid in Data.jutsu:
		var j = Data.jutsu[jid]
		if not j is Dictionary or String(j.get("learn", "")) != "weapon:" + id or jid in p.get("learned", []):
			continue
		Progress.learn(jid, false)
		Hud.msg(Lang.f("gear_new_technique_with", {"who": String(item(id).get("name", id)), "who2": String(j.get("name", jid))}), Color(0.85, 0.9, 1.0))


## Kuşanılı silah kimlikleri (sağ/sol el, sırt)
## Sahip olunan tüm eşya kimlikleri (kuşanılmamışlar dahil)
static func owned_ids(p: Dictionary) -> Array:
	var out = []
	for g in p.get("gear", []):
		out.append(String(g.get("id", "")))
	return out


static func held_ids(p: Dictionary) -> Array:
	var out = []
	for slot in p.get("equip", {}):
		var g = find(p, p["equip"][slot])
		if not g.is_empty():
			out.append(base_id(String(g["id"])))
	return out


static func find(p: Dictionary, uid) -> Dictionary:
	for g in p.get("gear", []):
		if int(g["uid"]) == int(uid):
			return g
	return {}


## Bu eşya bir yuvada takılı mı? (kayıttan gelen uid'ler float olur: `int in [float]` Godot'ta false döner)
static func is_equipped(p: Dictionary, g: Dictionary) -> bool:
	for s in p.get("equip", {}):
		if int(p["equip"][s]) == int(g.get("uid", -1)):
			return true
	return false


## Göz yuvası boşaltıldı (çıkarma / yok etme / İzanagi bedeli): o göz artık kapalı durur, kan süzülür, ekranın o yarısı kararır
static func eye_gone_mark(p: Dictionary, slot: String) -> void:
	if not p.has("eye_gone"):
		p["eye_gone"] = {}
	p["eye_gone"][slot] = true


## [sağ göz yok mu, sol göz yok mu] (yuvası boş ve göz çıkarılmış)
static func eyes_gone(p: Dictionary) -> Array:
	var gone: Dictionary = p.get("eye_gone", {})
	return [bool(gone.get("sag_goz", false)) and equipped(p, "sag_goz").is_empty(), bool(gone.get("sol_goz", false)) and equipped(p, "sol_goz").is_empty()]


static func equipped(p: Dictionary, slot: String) -> Dictionary:
	return find(p, p.get("equip", {}).get(slot, -1))


## Yuvaya uyan tüm eşyalar; şartı tutmayanlar da listelenir (kilitli gösterilir, takılamaz)
static func owned_for(p: Dictionary, slot: String) -> Array:
	var out = []
	for g in p.get("gear", []):
		if fits(g["id"], slot):
			out.append(g)
	return out


## Geçerli rütbe: kaçakta köy rütbesi donmuş kalır, Bingo Kitabı sınıfı eşdeğer sayılır (C→Genin, B→Chunin, A→Jonin, S→Kage:
## S-rank kaçak Kage seviyesinde sayılır, ANBU/Kage eşyalarını takabilir)
static func eff_rank(p: Dictionary) -> int:
	var r = int(p.get("rank", 0))
	if Orgs.is_rogue() and (Game.profile.is_empty() or p == Game.profile):
		r = maxi(r, [1, 2, 3, 6, 6][clampi(Orgs.rogue_rank(), 0, 4)])
	return r


## Klan kıyafeti: üstünde klan arması olan set yalnız o klanın üyesinde (oyuncu + NPC). Verideki "clan" alanı ya da adı klan adıyla
## başlayan set (Uchiha Ryokō, Uchiha Gusoku, Uzumaki Kamen...).
static func clan_req(id: String) -> String:
	if CLAN_SETS.has(id):
		return String(CLAN_SETS[id])
	var it = item(id)
	if String(it.get("clan", "")) != "":
		return String(it["clan"])
	if String(it.get("slot", "")) == "set" and String(it.get("name", "")).begins_with("Uchiha "):
		return "uchiha"
	return ""


## Üstünde klan arması taşıyan setler (adı klan adıyla başlamayanlar): yelpaze = Uchiha, 食 = Akimichi, sırtta girdap = Uzumaki,
## kol alevi = Hyūga, zırh arması = Senju
const CLAN_SETS := {"ss_gozluk_genc": "uchiha", "ss_savas_reisi_genc": "uchiha", "ss_savas_reisi3": "uchiha",
	"ss_yemek": "akimichi", "ss_turuncu_esofman": "uzumaki",
	"ss_lavanta_ceket": "hyuga", "ss_acik_ceket": "hyuga", "ss_orman_zirh": "senju"}


## Silahta rütbe şartı YOK, yalnız güç (kullanıcı 2026-12-30). Verideki "rank" silahın sınıfı olarak kalır (ödül / dükkân kademesi),
## takma şartı onun güç karşılığıdır.
const SILAH_GUC := [0, 15, 30, 90, 120]
static func silah_mi(it: Dictionary) -> bool:
	return String(it.get("slot", "")) == "sag"


static func guc_req(it: Dictionary) -> int:
	var lv := int(it.get("level", 0))
	return maxi(lv, int(SILAH_GUC[clampi(int(it.get("rank", 0)), 0, SILAH_GUC.size() - 1)])) if silah_mi(it) else lv


## Takma şartı karşılanmıyorsa nedenini döndürür ("Chunin rütbesi gerekli"); karşılanıyorsa ""
static func req_text(id: String, p: Dictionary) -> String:
	var it = item(id)
	if not sex_ok(id, str((p.get("look", {}) as Dictionary).get("gender", p.get("gender", "m")))):
		return Lang.f("gear_only_can_wear_this", {"erkekler": ("$gear_women$" if str(it.get("sex", "")) == "f" else "erkekler")})
	var need = int(it.get("rank", 0))
	if need > eff_rank(p) and not silah_mi(it):
		return Lang.f("gear_requires_rank", {"ranks": Data.RANKS[mini(need, Data.RANKS.size() - 1)]})
	# köy şartı OYUNCU için yok (kullanıcı 2026-12-24); NPC'ler kendi köyünün kıyafetini giymeye devam eder
	if KAGE_VID.has(id) and (int(p.get("rank", 0)) < 6 or Orgs.is_rogue()):
		return "$gear_only_kage_can_wear$"   # kaçak S sınıfı Kage sayılmaz: gerçek Kage olmalı
	# klan şartı OYUNCU için yok (kullanıcı 2026-12-10: "oyuncu istediğini giysin"); NPC kıyafet seçimi clan_req ile süzülmeye devam eder
	var lv = guc_req(it)
	if lv > int(p.get("level", 1)):
		return Lang.f("gear_power_required", {"level": lv})
	return ""


## Eşyanın şartlarının kısa özeti (şart yoksa ""): kartlarda her zaman gösterilir
static func req_summary(id: String) -> String:
	var it = item(id)
	var parts = []
	if KAGE_VID.has(id):
		parts.append(Lang.f("gear_rank", {"rank": Data.RANKS[6]}))
	elif int(it.get("rank", 0)) > 0 and not silah_mi(it):
		parts.append(Lang.f("gear_rank", {"rank": Data.RANKS[mini(int(it["rank"]), Data.RANKS.size() - 1)]}))
	if guc_req(it) > 0:
		parts.append(Lang.f("menus_power_4", {"level": guc_req(it)}))
	return ("$gear_required$" + ", ".join(parts)) if not parts.is_empty() else ""


static func is_eye(id: String) -> bool:
	return String(item(id).get("slot", "")) == "goz"


## Eski kayıtlar / yeni karakter: görünümden başlangıç ekipmanı üretir
static func ensure(p: Dictionary) -> void:
	if p.has("gear") and p.has("equip"):
		if String(p.get("clan", "")) == "uchiha" and not p.get("flags", {}).get("uchiha_gunbai", false):
			p["flags"] = p.get("flags", {})
			p["flags"]["uchiha_gunbai"] = true
			if not (p["gear"] as Array).any(func(g): return String(g.get("id", "")) == "uchiha_gunbai"):
				grant(p, "uchiha_gunbai")   # eski Uchiha kaydı: aile gunbai'si bir kez çantaya
		if is_same(p, Game.profile):
			complete_treasures(p)
		var ch = _migrate_sets(p)
		if _ensure_eyes(p) or ch:
			apply_look(p)
		return
	p["gear"] = []
	p["equip"] = {}
	var L: Dictionary = p.get("look", {})
	var sd: Array = L.get("set_dye", ["", ""])   # yaratıcıda seçilen üst / alt rengi: elle yapılmış sette boya olarak kalır
	grant(p, _starter_set(p), "set", L.get("top", null), L.get("pants", null), {"dyed_c1": sd.size() > 0 and String(sd[0]) != "", "dyed_c2": sd.size() > 1 and String(sd[1]) != ""})
	# silahsız başlanır (kunai silah dükkânında); Shiranui ailesi senbon iğneleriyle (Genma)
	if String(p.get("clan", "")) == "shiranui":
		grant(p, "senbon", "sag")
		grant(p, "amagasa")   # ikinci aile silahı: senbon şemsiyesi (çantada; isteyen Ekipman'dan onu kuşanır)
		p["flags"] = p.get("flags", {})
		p["flags"]["shiranui_kasa"] = true
	# Hatake: Hakkō Chakura Tō aile yadigârı (kanon: Sakumo'dan Kakashi'ye) — başlangıçta verilir, dükkânda satılmaz
	if String(p.get("clan", "")) == "hatake":
		grant(p, "hakko_chakura_to", "sag")
	# Uchiha: aile gunbai'si yadigâr (dükkânda yok); kuşanılmadan çantada başlar (akademi öğrencisi yumrukla dövüşür)
	if String(p.get("clan", "")) == "uchiha":
		grant(p, "uchiha_gunbai")
	p["flags"] = p.get("flags", {})
	p["flags"]["hatake_kit"] = true
	if L.get("band") != null:
		grant(p, "alin_koruyucu", "kafa", L["band"])   # boyunda takmak artık takılış seçeneği (tek eşya)
	_ensure_eyes(p)
	apply_look(p)


## Karakter yaratıcıdaki önizleme: setin parçalarını görünüme yazar (kıyafet artık sadece set)
## 2026-12-24 kullanıcı: başlangıçta yalnız bu 5 erkek + 5 kadın kıyafeti seçilir; eskiler ve seçilmeyenler dükkânın dönen listesinde
const START_SETS := ["genin_hayate", "genin_yamaji", "genin_tetsuji", "genin_ginrei", "genin_arashi", "genin_sakuya", "genin_tsubame", "genin_kaede", "genin_mizuki", "genin_suzume"]


## Set bu cinsiyete uygun mu ("sex": "f"/"m"; boş = herkes)
static func sex_ok(id: String, gender: String) -> bool:
	var sx = String(item(id).get("sex", ""))
	return sx == "" or sx == gender


## Karakter yaratmada seçilebilen setler, cinsiyete göre
static func start_sets(gender: String, clan := "") -> Array:
	return START_SETS.filter(func(i): return sex_ok(i, gender))   # oyuncu: klan şartı yok (clan bağımsız)
## Dükkân önizlemesi: oyuncunun kopyası bu eşyayı giymiş hâlde (asıl kayda dokunmaz)
static func try_on_look(id: String) -> Dictionary:
	var pr: Dictionary = Game.profile
	var p: Dictionary = pr.duplicate()
	p["look"] = (pr["look"] as Dictionary).duplicate(true)
	p["gear"] = (pr.get("gear", []) as Array).duplicate(true)
	p["equip"] = (pr.get("equip", {}) as Dictionary).duplicate(true)
	# eşya oyunda hangi yuvaya takılıyorsa denerken de oraya takılır (2026-12-25 oyuncu: "maskeye basıyorum, görünmüyor": maske eski
	# yüz yuvasına konuyordu, o yuva kaldırılmıştı; silahlar da öyle)
	var sl := ""
	for s in SLOTS:
		if fits(id, s[0]):
			sl = s[0]
			break
	if sl != "":
		if p.get("hide_look") is Dictionary:   # görünüşü gizlenmiş yuva denerken görünür
			p["hide_look"] = (p["hide_look"] as Dictionary).duplicate()
			(p["hide_look"] as Dictionary).erase(sl)
		grant(p, id, sl)
		apply_look(p)
	var L: Dictionary = p["look"]
	if Game.player:
		L["age"] = Game.player.age_for_rank(int(pr.get("rank", 0)))
	Aging.dress_player(L)
	L["own_hair"] = true
	return L


## Kendi başlığı olan set (yüzü tamamen örten kıyafetler: başlık kıyafetle birlikte tasarlandı): takılı kafa eşyası çizilmez,
## setin başlığı çizilir. Alın bandı varsa plaka giyenin kendi köyünün sembolü (look.village), kaçakta çizik
static func set_head(L: Dictionary, sid: String) -> void:
	if String(item(sid).get("feet", "")) != "":
		L["foot_style"] = String(item(sid)["feet"])   # yalınayak set
	var sh: Dictionary = item(sid).get("head", {})
	if sh.is_empty():
		return
	var slashed: bool = String(L.get("band_style", "")) == "slashed"
	L["head_style"] = sh.get("head_style")
	L["headgear"] = sh.get("c", Color(0.2, 0.2, 0.22))
	if sh.get("face_style") != null or L.get("face_style") == null:
		L["face_style"] = sh.get("face_style")   # takılı yüz eşyası (maske) setin yüzsüz başlığıyla silinmez (2026-12-16 Discord)
	if sh.get("face_style") != null:
		L["facegear"] = sh.get("c", Color(0.2, 0.2, 0.22))
	if sh.has("hood"):
		L["hood"] = sh["hood"]
	if bool(sh.get("band", false)):
		L["band"] = L["band"] if L.get("band") is Color else Color(0.15, 0.22, 0.55)
		if sh.get("band_c") is Color:
			L["band"] = sh["band_c"]   # setin kendi bant rengi (Mū: siyah)
		L["band_style"] = "slashed" if slashed else "head"
		L["band_wear"] = String(sh.get("band_wear", "alin"))   # setin kendi takılışı (Kankurō çocuk: kulaklı başlık)
	else:
		L["band"] = null
		L["band_style"] = "none"
		L["band_wear"] = null


static func has_set_head(sid: String) -> bool:
	return not (item(sid).get("head", {}) as Dictionary).is_empty()


static func preview_set_look(L: Dictionary, sid: String) -> void:
	L["set_id"] = sid
	for pt in item(sid).get("parts", []):
		var pit = item(String(pt[0]))
		if pit.is_empty():
			continue
		for k in pit.get("look", {}):
			L[k] = pit["look"][k]
		var c1: Color = pt[1] if pt[1] != null else pit.get("c1", Color.WHITE)
		var c2: Color = pt[2] if pt[2] != null else pit.get("c2", c1)
		match String(pit["slot"]):
			"govde":
				L["top"] = c1; L["top2"] = c2
			"bacak":
				L["pants"] = c1
				L["pants2"] = c2
			"ayak":
				L["sandal"] = c1; L["wraps"] = c2
			"zirh":
				L["vest"] = c1
			"dis":
				L["outer"] = c1
				L["outer_accent"] = c2
				if not c2.is_equal_approx(c1):
					L["outer2"] = c2
			"kol":
				L["acc"] = c1
	set_head(L, sid)


## Köyün kendi ANBU takımı (Discord Regulus 2026-12-09: Oto ANBU'suna Konoha tasarımı veriliyordu); yoksa genel takım
static func anbu_set_of(vid: String) -> String:
	for k in ANBU_VID:
		if String(ANBU_VID[k]) == vid and String(k).begins_with("set_anbu_") and SETS.has(k):
			return String(k)
	return "set_anbu"


static func _starter_set(p: Dictionary) -> String:
	var chosen = String(p.get("look", {}).get("start_set", ""))
	if chosen != "" and (SETS.has(chosen) or STRIKER.SETS.has(chosen)) and int(p.get("rank", 0)) < 2:   # oyuncu: klan şartı yok
		return chosen
	if String(p.get("clan", "")) == "uchiha":
		return "set_uchiha"
	if int(p.get("rank", 0)) >= 4:
		return anbu_set_of(String(p.get("village", "konoha")))
	var vil = String(p.get("village", "konoha"))
	var vk = {"suna": "suna_", "kiri": "kiri_", "kumo": "kumo_", "iwa": "iwa_"}.get(vil, "")
	if int(p.get("rank", 0)) >= 3:
		return "set_%sjonin" % vk
	if int(p.get("rank", 0)) >= 2:
		return "set_%schunin" % vk
	if String(p.get("village", "")) == "suna":
		return "set_suna"
	return "set_genin"


## Eski kayıt: tek tek kıyafet yuvaları (iç içe geçiyordu) -> başlangıç seti; sol el boşaltılır
static func _migrate_sets(p: Dictionary) -> bool:
	var eq: Dictionary = p.get("equip", {})
	var had = false
	# "Alın Koruyucu (Boyunda)" artık ayrı eşya değil, takılış seçeneği: takılıysa alın koruyucuya çevrilip takılış boyun olur,
	# takılı değilse çantadan kalkar (ikinci bir alın koruyucu olmasın)
	var gl: Array = p.get("gear", [])
	for gi in range(gl.size() - 1, -1, -1):
		var g: Dictionary = gl[gi]
		if String(g.get("id", "")) != "alin_boyun":
			continue
		had = true
		if eq.has("kafa") and int(eq["kafa"]) == int(g.get("uid", -1)):
			g["id"] = "alin_koruyucu"
			p["band_wear"] = "boyun"
			for gj in range(gl.size() - 1, -1, -1):   # diğer (takılı olmayan) alın koruyucu kopyası silinir
				if gj != gi and String(gl[gj].get("id", "")) == "alin_koruyucu":
					gl.remove_at(gj)
					break
		else:
			gl.remove_at(gi)
	# birleştirilen kopya setler (MERGED_SETS): eski kimlik kalan sete çevrilir; ikisi birden varsa takılı olmayan kopya çantadan kalkar
	var worn: Array = eq.values().map(func(u): return int(u))
	for gi in range(gl.size() - 1, -1, -1):
		var g: Dictionary = gl[gi]
		var old_id := String(g.get("id", ""))
		if not MERGED_SETS.has(old_id) and not MERGED_ITEMS.has(old_id):
			continue
		had = true
		var new_id := String(MERGED_SETS.get(old_id, MERGED_ITEMS.get(old_id, old_id)))
		var twin := -1
		for gj in gl.size():
			if gj != gi and String(gl[gj].get("id", "")) == new_id:
				twin = gj
				break
		if twin < 0:
			g["id"] = new_id
		elif int(g.get("uid", -2)) in worn:
			g["id"] = new_id
			gl.remove_at(twin)
		else:
			gl.remove_at(gi)
	if eq.has("yuz"):   # yüz yuvası kaldırıldı: kafa boşsa oraya taşınır
		if not eq.has("kafa"):
			eq["kafa"] = eq["yuz"]
		eq.erase("yuz")
		had = true
	for sl in OLD_CLOTH_SLOTS:
		if eq.has(sl):
			eq.erase(sl)
			had = true
	# çantada kalan eski tek parça kıyafetler (pantolon, ayakkabı, eldiven...) yarı fiyatına satılır; bir kez haber verilir
	var sold := 0
	var ryo := 0
	for gi in range(gl.size() - 1, -1, -1):
		var gid = String(gl[gi].get("id", ""))
		if is_legacy_piece(gid):
			ryo += int(int(item(gid).get("price", 0)) * 0.5)
			sold += 1
			gl.remove_at(gi)
	if sold > 0:
		p["ryo"] = int(p.get("ryo", 0)) + ryo
		p["_legacy_sold"] = [sold, ryo]   # main.gd oyuna girince mesajı gösterip siler
		had = true
	# kaldırılan setler (plaj / mayo): yarı fiyatına satılır, takılıysa çıkarılır (aşağıda başlangıç seti giydirilir); bir kez haber verilir
	var rs := 0
	var rr := 0
	for gi in range(gl.size() - 1, -1, -1):
		var gid := String(gl[gi].get("id", ""))
		if not REMOVED_SETS.has(gid):
			continue
		if int(eq.get("set", -1)) == int(gl[gi].get("uid", -2)):
			eq.erase("set")
		rr += int(int(REMOVED_SETS[gid]) * 0.5)
		rs += 1
		gl.remove_at(gi)
	if rs > 0:
		p["ryo"] = int(p.get("ryo", 0)) + rr
		p["_removed_sold"] = [rs, rr]   # main.gd oyuna girince mesajı gösterip siler
		had = true
	# 2026-12-09 (Discord Regulus): "Çıkar" her basışta yeni bir set kopyası veriyordu -> eldeki aynı kimlikli, takılı olmayan,
	# rengi de aynı birebir kopyalar silinir; set yuvası boşsa önce çantadaki başlangıç seti (yoksa herhangi bir set) giydirilir
	var seen_set := {}
	for gi in range(gl.size() - 1, -1, -1):
		var g: Dictionary = gl[gi]
		if String(item(String(g.get("id", ""))).get("slot", "")) != "set" or int(g.get("uid", -2)) in worn:
			continue
		var key := "%s|%s|%s" % [String(g.get("id", "")), String(g.get("c1", "")), String(g.get("c2", ""))]
		if seen_set.has(key):
			gl.remove_at(gi)
			had = true
		else:
			seen_set[key] = true
	if not eq.has("set"):
		var st := _starter_set(p)
		var pick := -1
		for g in gl:
			if String(item(String(g.get("id", ""))).get("slot", "")) == "set" and (pick < 0 or String(g.get("id", "")) == st):
				pick = int(g.get("uid", -1))
				if String(g.get("id", "")) == st:
					break
		if pick >= 0:
			eq["set"] = pick
		else:
			var L: Dictionary = p.get("look", {})
			grant(p, st, "set", L.get("top", null), L.get("top2", null))
		had = true
	return had


## Doğuştan klan gözleri (eski kayıtlar dahil bir kez verilir)
static func _ensure_eyes(p: Dictionary) -> bool:
	var eid = {"uchiha": "goz_sharingan", "hyuga": "goz_byakugan", "chinoike": "goz_ketsuryugan", "otsutsuki": "goz_byakugan"}.get(String(p.get("clan", "")), "")
	# eski kayıt: uyuyan Sharingan -> doğrudan ver (1 tomoe)
	var dormant = String(p.get("flags", {}).get("dormant_eye", ""))
	if dormant != "":
		p["flags"].erase("dormant_eye")
		grant(p, dormant, "sag_goz", null, null, {"lvl": 1, "origin": "dogustan"})
		grant(p, dormant, "sol_goz", null, null, {"lvl": 1, "origin": "dogustan"})
		return true
	if eid == "" or p.get("flags", {}).get("born_eyes", false):
		return false
	for g in p["gear"]:
		if item(g["id"]).get("slot", "") == "goz":
			return false
	grant(p, eid, "sag_goz", null, null, {"lvl": 1, "origin": "dogustan"})
	grant(p, eid, "sol_goz", null, null, {"lvl": 1, "origin": "dogustan"})
	if not p.has("flags"):
		p["flags"] = {}
	p["flags"]["born_eyes"] = true
	return true


## Takılı parçalardan görünüm sözlüğünü yeniden kurar
## Görünüşü gizlenebilen yuvalar: eşya takılı kalır, statları sayılır; yalnız modelde çizilmez (profil "hide_look")
const HIDE_SLOTS := ["sirt", "kafa"]   # görünüşü gizlenebilen yuvalar (kafa: alın koruyucu/bant — statlar sayılır)


## Kafa yuvasının görünüşü bant için gizlenmişken takılan maske görünür (gizleme bant içindi)
static func maske_goster(p: Dictionary, slot: String, id: String) -> void:
	if String(item(id).get("slot", "")) == "yuz" and p.get("hide_look") is Dictionary:
		(p["hide_look"] as Dictionary).erase(slot)


static func look_hidden(p: Dictionary, slot: String) -> bool:
	return slot in HIDE_SLOTS and bool((p.get("hide_look", {}) as Dictionary).get(slot, false))


## Oyuncunun VRoid yüz ayarı kayda kalıcı yazılır (2026-12-14 kullanıcı: "saçı değişirsen yüz de değişiyor"): VRoid'den önce
## yaratılan karakterde yüz her model kurulumunda yeniden türetiliyordu, yüz kimliği kayıtta yoksa her seferinde rastgeleydi.
## Bugüne kadar görünen yüzle aynı tohum (CharacterModel._vr_seed) kullanılır.
static func ensure_vr(L: Dictionary) -> void:
	if not CharacterModel.VROID_ON or L.get("no_vr", false) or L.get("vr") is Dictionary:
		return
	if int(L.get("face_id", -1)) < 0:
		L["face_id"] = absi(hash(str(L.get("face")) + str(L.get("name", "")))) % 64
	var sd := "%s|%s|%s|%s" % [L.get("age_seed", ""), L.get("face_id", ""), L.get("name", ""), L.get("gender", "m")]
	L["vr"] = load("res://scripts/actors/vroid_face.gd").random_vr(sd, String(L.get("gender", "m")))


static func apply_look(p: Dictionary) -> void:
	for g0 in p.get("gear", []):   # oyundan kaldırılan Dev Shuriken: eldeki kopyalar Kyodai Shuriken'e döner
		if String(g0.get("id", "")) == "el_shuriken":
			g0["id"] = "kyodai_shuriken"
		elif String(g0.get("id", "")) in ["altin_kunai", "patlayici_kunai"]:   # oyundan kaldırıldı: düz kunaiye döner
			g0["id"] = "kunai"
		elif String(g0.get("id", "")) == "ikiz_hancer":   # oyundan kaldırıldı: tantoya döner
			g0["id"] = "tanto"
	var L: Dictionary = p["look"]
	ensure_vr(L)
	# Kage seti giyiliyse şapka o köyün renginde/kanjisinde (Kazekage seti -> yeşil şapka, rüzgâr)
	L["kage_vid"] = {"set_hokage": "konoha", "set_kazekage": "suna", "set_mizukage": "kiri", "set_raikage": "kumo", "set_tsuchikage": "iwa"}.get(String(equipped(p, "set").get("id", "")), null)
	for k in ["band", "vest", "mask", "weapon_r", "weapon_l", "head_style", "face_style", "outer_style", "back_item", "guards", "eye_r", "eye_l", "hood", "crest", "leg_warmers", "neck_warmer", "anbu_arm", "anbu_band", "anbu_leg", "anbu_tasset"]:
		L[k] = null
	L["band_style"] = "none"
	# çıkarılmış göz (2026-11-28): yuvası boş VE daha önce bir göz çıkarılmışsa o göz kapalı + kanlı; yeni göz takılınca işaret kalkar
	var gone: Dictionary = p.get("eye_gone", {})
	for es in [["sag_goz", "eye_gone_r"], ["sol_goz", "eye_gone_l"]]:
		if not equipped(p, es[0]).is_empty():
			gone.erase(es[0])
		L[es[1]] = bool(gone.get(es[0], false))
	L["band_wear"] = null
	L["gloves"] = false
	L["arm_wraps"] = false
	L["top_pattern"] = 0
	L["hakama"] = false
	L["skirt"] = 0
	L["jk"] = null
	L["kt"] = null
	L["bk"] = null
	L["rg"] = null
	L["st"] = null
	L["by"] = null
	L["fe"] = null
	L["yh"] = null
	L["sw"] = null
	L["set_id"] = null
	L["uc"] = null
	L["hk"] = null
	L["nd"] = null
	L["kg"] = null
	L["sleeve_roll"] = false
	L["guard_long"] = false
	L["waist_belt"] = null
	L["under_band"] = null
	L["net_pads"] = false
	L["neck_scarf"] = null
	L["armband"] = null
	L["lining"] = null
	L["bangle"] = null
	L["elbow_pads"] = null
	L["rope"] = null
	L["wristband"] = null
	L["necklace"] = null
	L["cin_ust"] = null
	L["gk"] = null
	L["jonin_aks"] = null
	L["fire_sash"] = null
	L["fur_scarf"] = null
	L["bell_cuffs"] = null
	L["shimenawa"] = null
	L["kok_reisi"] = null
	L["chest_pockets"] = false
	L["armband_side"] = 1.0
	L["vest_open"] = false
	L["gi_yelek"] = null
	L["sweater_hem"] = null
	L["wide_sleeve_long"] = false
	L["front_bow"] = null
	L["back_scroll"] = false
	L["armor_apron"] = null
	L["hc_open"] = false
	L["petal_skirt"] = null
	L["long_skirt"] = null
	L["wide_obi"] = null
	L["hiruzen_aks"] = null
	L["belly_wraps"] = null
	L["tunic_belt"] = null
	L["robe_obi"] = null
	L["sash"] = null
	L["bee_kit"] = null
	L["front_trim"] = null
	L["arm_wraps_full"] = null
	L["robe_madara"] = null
	L["robe_strap"] = null
	L["plate_armor"] = null
	L["capraz_long"] = null
	L["jacket_stripes"] = null
	L["jacket_lower"] = null
	L["jacket_yoke"] = null
	L["hirka_short"] = null
	L["ohnoki_cape"] = null
	L["magatama"] = null
	L["rope_belt"] = null
	L["tunic_long"] = null
	L["rope_cross"] = null
	L["cross_strap"] = null
	L["armband_plate"] = null
	L["cross_strap_w"] = null
	L["cross_strap_short"] = null
	L["skirt_wrap"] = null
	L["skirt_y"] = null
	L["skirt_under"] = null
	L["skirt_pouch"] = null
	L["guard_upper"] = null
	L["no_wraps"] = null
	L["bol_full"] = null
	L["guard_ankle"] = null
	L["scarf_front_tail"] = null
	L["robe_stripe"] = null
	L["drape_sash"] = null
	L["kk"] = null
	L["hakama_cut"] = null
	L["pleat_skirt"] = false
	L["wide_sleeve"] = false
	L["holster"] = null   # önceki setin kılıflık ayarı sonrakine geçmesin
	L["leg_fishnet"] = false
	L["pants_pipe"] = null
	L["vest_style"] = 0
	L["foot_style"] = "sandal"
	L["outer_pattern"] = 0
	L["outer_accent"] = null
	L["outer2"] = null
	L["wear"] = 0.0
	L["rope_belt"] = false
	L["guard_stripes"] = null
	L["knee_wraps"] = false
	L["pants_flap"] = null
	# önceki setin zırhı / desenleri sıfırlanır (Sengoku zırhı başka sete geçince üstte kalıyordu)
	L["armor_style"] = null
	L["armor_plates"] = null
	L["sailor"] = null
	L["biker"] = null
	L["robe_obi_col"] = null
	L["open_gap"] = null
	L["robe_sash_diag"] = null
	L["kazak_plain"] = null
	L["no_pads"] = null
	L["robe_obi2"] = null
	L["tunic_emblem"] = null
	L["zip_collar"] = null
	L["sailor_tie"] = null
	L["armor_frill"] = null
	L["pants_pattern"] = 0
	L["foot_pattern"] = 0
	var wear: Array = []   # [yuva, eşya, c1, c2, kayıt]
	var sg0: Dictionary = equipped(p, "set")
	var set_hd: String = String(item(String(sg0.get("id", ""))).get("base", sg0.get("id", ""))) if not sg0.is_empty() else ""
	var own_head: bool = set_hd != "" and has_set_head(set_hd)
	for s in SLOTS:
		var g0 = equipped(p, s[0])
		if g0.is_empty():
			continue
		var it0 = item(g0["id"])
		if it0.is_empty():
			continue
		if own_head and s[0] == "kafa" and String(it0.get("slot", "")) != "yuz":
			continue   # set kendi başlığını getirir: kafa eşyası görünmez (statı sayılır). Yüz eşyası (maske, gözlük) görünür:
			# 2026-12-16 Discord: başlıklı sette Shima / Tobi / ANBU maskesi hiç görünmüyordu
		if String(it0.get("slot", "")) == "set":
			L["set_id"] = String(it0.get("base", g0["id"]))
			# elle yapılmış set boyası: seçilen üst / alt renk + eşyanın varsayılanı (fark varsa kıyafetin ana renkleri çevrilir)
			L["set_dye"] = [String(g0.get("c1", "")) if g0.get("dyed_c1", false) else "", String(g0.get("c2", "")) if g0.get("dyed_c2", false) else ""]
			# set renkleri: c1 = ÜST (üst giysi), c2 = ALT (pantolon); diğer parçalar setin kendi renkleriyle
			for pt in it0.get("parts", []):
				var pit = item(String(pt[0]))
				if pit.is_empty():
					continue
				var psl = String(pit["slot"])
				var pc1: Color = pt[1] if pt[1] != null else pit.get("c1", Color.WHITE)
				var pc2: Color = pt[2] if pt[2] != null else pit.get("c2", pc1)
				if psl == "govde":
					pc1 = Color.html(g0["c1"])
				elif psl == "bacak":
					pc1 = Color.html(g0["c2"])
				wear.append([psl, pit, pc1, pc2, g0])
		else:
			wear.append([s[0], it0, Color.html(g0["c1"]), Color.html(g0["c2"]), g0])
	for wr in wear:
		if look_hidden(p, String(wr[0])):
			continue   # görünüş gizli: model çizmez (statlar Gear.stat ile ayrıca sayılır)
		var s = [wr[0]]
		var it: Dictionary = wr[1]
		var g: Dictionary = wr[4]
		var c1: Color = wr[2]; var c2: Color = wr[3]
		for k in it.get("look", {}):
			# iki parça aynı bayrağı açabilir (ör. kol sargısı + sargılı üst): açık olan kalsın
			if it["look"][k] is bool and L.get(k) == true:
				continue
			L[k] = it["look"][k]
		var islot: String = it["slot"] if not it["slot"] in ["el", "goz"] else s[0]
		match islot:
			"kafa":
				if it["look"].get("band_style", "none") != "none":
					L["band"] = c1
					L["band_wear"] = String(p.get("band_wear", "alin"))   # oyuncunun seçtiği takılış (ekipman > kafa > Takılış)
				if it["look"].has("head_style"):
					L["headgear"] = c1
					if it["look"]["head_style"] == "bandana":
						L["band"] = c1
			"yuz":
				L["facegear"] = c1
			"govde":
				L["top"] = c1
				L["top2"] = c2
				L["sleeves"] = it["look"]["top_style"] not in ["tisort", "kolsuz"]
			"bacak":
				L["pants"] = c1
				L["pants2"] = c2
			"ayak":
				L["sandal"] = c1
				L["wraps"] = c2
			"zirh":
				L["vest"] = c1
			"dis":
				L["outer"] = c1
				if it.has("c2"):
					L["outer_accent"] = c2
					if not (it["c2"] as Color).is_equal_approx(c1):
						L["outer2"] = c2
			"kol":
				L["acc"] = c1
			"sirt":
				L["backc"] = c1
			"sag_goz", "sol_goz":
				L["eye_r" if s[0] == "sag_goz" else "eye_l"] = {"kind": int(it["eye"]["kind"]), "lvl": int(g.get("lvl", 3)), "id": g["id"], "origin": g.get("origin", "dogustan")}
			"sag":
				L["weapon_r"] = visual_id(g["id"])
				L["weapon_skin_r"] = skin_id(g["id"])
			"sol":
				L["weapon_l"] = visual_id(g["id"])
				L["weapon_skin_l"] = skin_id(g["id"])
	if set_hd != "":
		set_head(L, set_hd)   # setin kendi başlığı / yalınayak
	# kaçak ninja: alın bandının sembolü çizik
	# köyden bant takılı değilken / kaçarken ayrıldıysa bandı henüz çizilmemiştir: Ekipman > kafa > "Sembolü çiz" (Discord 2026-12-29)
	if p.get("flags", {}).get("rogue", false) and p["flags"].get("band_cizik", true) and L.get("band") != null and String(L.get("band_style", "none")) != "none":
		L["band_style"] = "slashed"
	L["plaka_cizik"] = bool(p.get("flags", {}).get("rogue", false)) and bool(p["flags"].get("band_cizik", true))   # kıyafetteki plaka da (kural 29)


## Takılı parçaların toplam istatistiği
static func stat(p: Dictionary, key: String) -> float:
	var v = 0.0
	for s in SLOTS:
		var g = equipped(p, s[0])
		if not g.is_empty():
			v += float(item(g["id"]).get("stats", {}).get(key, 0.0))
	return v


## Sağ el (yoksa sol el) silahı: {dmg, reach, style}
## Savaşçının giydiği kıyafet seti (oyuncu: Kıyafet Seti yuvası; AI: görünümündeki set_id)
static func set_of(actor) -> Dictionary:
	if actor is Player:
		var g = equipped(Game.profile, "set")
		return {} if g.is_empty() else item(String(g["id"]))
	var lk = actor.get("look") if actor != null and is_instance_valid(actor) else null
	if lk is Dictionary and lk.get("set_id") != null:
		return item(String(lk["set_id"]))
	return {}


## Element güçlendirmesi (silah + set) ve element direnci (set) — oyuncu ve AI aynı kural
static func elem_boost(actor, el: String) -> float:
	if el == "":
		return 0.0
	return float(weapon_of(actor).get("boost", {}).get(el, 0.0)) + float(set_of(actor).get("boost", {}).get(el, 0.0))


static func elem_resist(actor, el: String) -> float:
	if el == "":
		return 0.0
	return 0.0   # element direnci (alınan hasar indirimi) kaldırıldı — kullanıcı 2026-11-16


## Oyuncu ve AI aynı kural: savaşçının elindeki silahın verisi (yoksa yumruk)
static func weapon_of(actor) -> Dictionary:
	if actor is Player:
		return weapon(Game.profile)
	var lk = actor.get("look") if actor != null and is_instance_valid(actor) else null
	if lk is Dictionary:
		var wid = lk.get("weapon_r")
		if wid != null and String(wid) != "" and item(String(wid)).has("weapon"):
			if actor.has_meta("limbs") and String(item(String(wid))["weapon"].get("style", "")) in ["heavy", "staff", "dual"] and LazyFx.g("Limbs").no_two_hand(actor):
				return {"dmg": 1.0, "reach": 0.0, "style": "fist"}   # tek kolla iki elli silah tutulmaz (oyuncuyla aynı)
			return item(String(wid))["weapon"]
	return {"dmg": 1.0, "reach": 0.0, "style": "fist"}


static func weapon(p: Dictionary) -> Dictionary:
	for s in ["sag", "sol"]:
		var g = equipped(p, s)
		if not g.is_empty() and item(g["id"]).has("weapon"):
			if p.has("limbs") and String(item(g["id"])["weapon"].get("style", "")) in ["heavy", "staff", "dual"] and LazyFx.g("Limbs").no_two_hand_p(p):
				return {"dmg": 1.0, "reach": 0.0, "style": "fist"}   # kopan / kırık kol: iki elli silah tutulmaz
			var w: Dictionary = item(g["id"])["weapon"].duplicate()
			# iki elde de silah varsa küçük bonus
			var other = equipped(p, "sol" if s == "sag" else "sag")
			if not other.is_empty() and item(other["id"]).has("weapon"):
				w["dmg"] = float(w["dmg"]) + 0.15
			return w
	return {"dmg": 1.0, "reach": 0.0, "style": "fist"}


static func stats_text(id: String) -> String:
	var it = item(id)
	var parts = []
	var names = {"def": "$gear_defense$", "hp": "$gear_health$", "chakra": "Chakra", "speed": "$combat_speed$", "melee": "$misc_melee$"}
	for k in it.get("stats", {}):
		if k == "def" or not names.has(k):
			continue   # savunma (alınan hasar indirimi) kaldırıldı — kullanıcı 2026-11-16; eski yuvaların etkisiz statları (throw_dmg) yazılmaz
		var v = float(it["stats"][k])
		if k in ["speed", "melee"]:
			parts.append("%s %+d%%" % [Lang.t(names[k]), int(round(v * 100))])
		else:
			parts.append("%s %+d" % [Lang.t(names[k]), int(v)])
	if it.has("weapon"):
		parts.push_front(Lang.tf("gear_strike_damage_range_m", {"hit": float(it["weapon"].get("hit", 4.2)), "reach": it["weapon"]["reach"]}))
	var en = {"katon": "Katon", "suiton": "Suiton", "fuuton": "Fūton", "raiton": "Raiton", "doton": "Doton"}
	var bo: Dictionary = it.get("boost", it.get("weapon", {}).get("boost", {}))
	for e in bo:
		parts.append(Lang.tf("gear_damage", {"text": en.get(e, e), "n": int(round(float(bo[e]) * 100))}))
	return ", ".join(parts) if not parts.is_empty() else "—"
