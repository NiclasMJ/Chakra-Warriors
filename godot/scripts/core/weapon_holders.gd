class_name WeaponHolders
extends RefCounted
## Efsane silahların sahipleri (Sis'in Yedi Kılıcı dışındakiler; onlar Swordsmen'de): her silahın dünyada bir sahibi var.
## Sahip HER OYUNDA farklı: adı, köyü, cinsiyeti, görünüşü ve gücü yeni oyunda rastgele üretilir. Sahip kaçak olarak Bingo
## Kitabı'na girer, silahı elinde ve silahın kombosuyla dövüşür (KeyedCombos: AI aynı kombo); yenilince silah oyuncuya düşer.
## Kanon kişi yok: sahipler kendi ninjalarımız, silahlar ve tarzları kanondaki gibi.

const INFO := {
	"uc_tirpan": {"alias": ["$misc_blood_priest$", "$misc_immortal_scythe$", "$misc_ritual_hunter$"], "el": "", "rank": "S",
		"tech": "$misc_swings_red_three_bladed_scythe$",
		"villages": ["yu"], "set": ["kaeri_yari"], "look": {"outer_style": "pelerin", "outer": "1c1a22", "hair": "b9bcc4"}},
	"gunbai": {"alias": ["$misc_fan_lord$", "$misc_shield_warrior$", "$misc_flame_reflector$"], "el": "katon", "rank": "S",
		"tech": "$misc_absorbs_blows_with_giant_gunbai$",
		"villages": ["konoha"], "clan": "uchiha", "family": "Uchiha", "look": {"top_style": "yakali", "top": "1f2433", "top2": "1f2433", "hair": "121214"}},
	"raijin": {"alias": ["$paths_lightning_blade$", "$misc_yellow_beam$", "$misc_thundering_sword$"], "el": "raiton", "rank": "S",
		"tech": "$misc_cuts_at_lightning_speed_with$",
		"villages": ["kumo"], "look": {"skin": "b88a62"}},
	"ruzgar_bicak": {"alias": ["$misc_wind_cutter$", "$misc_invisible_blade$", "$misc_storm_hand$"], "el": "fuuton", "rank": "A",
		"tech": "$misc_with_its_blade_wind_chakra$",
		"villages": ["konoha", "suna"], "look": {}},
	"hiraishin_kunai": {"alias": ["$misc_yellow_flash$", "$misc_marker$", "$misc_teleporting_shadow$"], "el": "raiton", "rank": "S",
		"tech": "$misc_marks_target_with_three_pronged$",
		"villages": ["konoha", "uzushio"], "look": {"hair": "e8c341", "outer_style": "haori", "outer": "efefea"}},
	"homatsu_kiseru": {"alias": ["$misc_foam_master$", "$misc_silent_wanderer$", "$misc_bubble_executioner$"], "el": "suiton", "rank": "A",
		"tech": "$misc_blows_foam_from_bubble_pipe$",
		"villages": ["kiri"], "look": {"top_style": "kimono", "top": "8f97b8", "top2": "8f97b8", "pants": "8f97b8", "hair": "1a1a20"}},
	"kusanagi": {"alias": ["$misc_snake_sword$", "$misc_extending_fang$", "$misc_white_snake$"], "el": "doton", "rank": "S",
		"tech": "$misc_edge_its_snake_guarded_sword$",
		"villages": ["oto"], "look": {"skin": "f2ece6", "hair": "15151a", "top": "e8e6e2", "rope_belt": true}},
	"shichiseiken": {"alias": ["$misc_gold_horn$", "$misc_silver_horn$", "$misc_treasure_brother$", "$misc_word_hunter$"], "el": "raiton", "rank": "S",
		"tech": "$misc_carries_four_treasures_sage_six$",
		"villages": ["kumo"], "set": ["kokinjo", "benihisago", "kohaku"], "look": {"skin": "c9925f", "hair": "d8b45a", "top": "4a2f5a"}},
	"natato": {"alias": ["$misc_folding_cleaver$", "$misc_lazy_lightning$", "$misc_black_cloud_sword$"], "el": "raiton", "rank": "A",
		"tech": "$misc_unfolds_folded_cleaver_crushes_with$",
		"villages": ["kumo"], "look": {"skin": "8a5a3c", "hair": "e6d6a8"}},
	"oni_kote": {"alias": ["$misc_iron_claw$", "$misc_chained_demon$", "$misc_mist_brother$"], "el": "", "rank": "A",
		"tech": "$misc_shoots_spiked_chain_from_gauntlet$",
		"villages": ["kiri"], "look": {"top": "4a4038", "hair": "1a1714"}},
	"kurosawa": {"alias": ["$misc_single_cut$", "$misc_sword_iron$", "$misc_silent_draw$"], "el": "", "rank": "S",
		"tech": "$misc_keeps_sword_its_sheath_draws$",
		"look": {"top": "3a4438", "hair": "9a9aa0"}},
	"kajiki_mori": {"alias": ["$misc_marlin_pirate$", "$misc_chakra_eating_harpoon$", "$misc_red_handle$"], "el": "suiton", "rank": "A",
		"tech": "$misc_drinks_chakra_with_living_harpoon$",
		"villages": ["kiri"], "look": {"top": "d8d4cc", "hair": "c98a3a"}},
	"ei_yumi": {"alias": ["$misc_stingray_archer$", "$misc_string_echo$", "$misc_sea_hunter$"], "el": "suiton", "rank": "A",
		"tech": "$misc_chakra_arrows_paralyse_even_when$",
		"villages": ["kiri"], "look": {"top": "e4e0d8", "hair": "b9782f"}},
	"hono_ken": {"alias": ["$misc_takumi_master$", "$misc_lord_fire$", "$misc_green_orb$"], "el": "katon", "rank": "S", "set": ["gariando", "fujaku", "mugen_kogai"],
		"tech": "$misc_releases_waves_flame_with_fire$",
		"look": {"back_item": "mugen_kogai", "top": "4a3a63", "hair": "3a2a22"}},
	"sekka_kote": {"alias": ["$misc_stone_eyed$", "$misc_wandering_ninja$", "$misc_petrifying_hand$"], "el": "doton", "rank": "A",
		"tech": "$misc_petrifies_what_touches_with_gauntlets$",
		"villages": ["taki", "kusa"], "look": {"top": "4a3f5c", "hair": "a86a58"}},
	"ryujin": {"alias": ["$misc_dragon_blade$", "$misc_five_orbed$", "$misc_nature_cutter$"], "el": "", "rank": "S",
		"tech": "$misc_uses_different_nature_with_every$",
		"villages": ["konoha", "kumo", "iwa"], "look": {"hair": "c9a44a"}},
	"chakra_oltasi": {"alias": ["$misc_red_angler$", "$misc_chakra_hunter$", "$misc_silent_fisherman$"], "el": "", "rank": "S",
		"tech": "$misc_casts_red_chakra_rod_from$",
		"look": {"top": "e4e4df", "hair": "a9b4c2"}},
	"kokuto": {"alias": ["$misc_black_sword$", "$akatsuki_poisoned_shadow$", "$misc_silent_guard$"], "el": "", "rank": "A",
		"tech": "$misc_closes_unseen_with_poisoned_black$",
		"villages": ["konoha"], "look": {"top": "2c2f2a", "hair": "4a3020"}},
	"raikage_kote": {"alias": ["$clans_black_lightning$", "$misc_gold_bracer$", "$misc_lightning_fist$"], "el": "raiton", "rank": "S",
		"tech": "$misc_lightning_charged_punches_with_gold$",
		"villages": ["kumo"], "clan": "yotsuki", "family": "Yotsuki", "look": {"skin": "8a5a3c", "hair": "e6d6a8"}},
}
const VILLAGES := ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki", "oto", "yu", "shimo", "tani"]
const GIVEN_M := ["Raizen", "Kurogane", "Haruto", "Tessai", "Gekko", "Shiden", "Akito", "Zenkai", "Kaito", "Ryūga", "Tobimaru", "Seijirō", "Kazan", "Jinpachi", "Ukyo", "Daigo"]
const GIVEN_F := ["Akane", "Yukari", "Hotaru", "Kaede", "Ranmaru", "Suzume", "Tsubaki", "Sayo", "Natsume", "Hisame"]
const FAMILY := ["Kagerō", "Shirogane", "Ōtori", "Kurosaki", "Amagiri", "Tachibana", "Mibu", "Fūma", "Shimotsuki", "Arashi", "Yamagiri", "Hōjō", "Kamiya", "Nanase", "Akasaka"]


static func _p() -> Dictionary:
	return Game.profile


static func weapon_name(id: String) -> String:
	return Lang.head(String(LazyFx.g("Gear").item(id).get("name", id)), " (")


static func player_has(id: String) -> bool:
	for g in _p().get("gear", []):
		if String(g.get("id", "")) == id:
			return true
	return false


## Yeni sahip: her çağrıda farklı ad / köy / cinsiyet / güç / renkler (oyun başına bir kez üretilir, kayıtta saklanır)
static func _new_holder(id: String) -> Dictionary:
	var f = randf() < 0.4
	var given: String = (GIVEN_F if f else GIVEN_M).pick_random()
	var rank = String(INFO[id]["rank"])
	return {"state": "holder", "name": "%s %s" % [String(INFO[id].get("family", FAMILY.pick_random())), given], "gender": "f" if f else "m",
		"village": (INFO[id].get("villages", VILLAGES) as Array).pick_random(), "level": randi_range(44, 62) if rank == "S" else randi_range(34, 50),
		"alias": (INFO[id]["alias"] as Array).pick_random(), "seed": randi()}


## Dünya durumu: oyuncuda olanlar "player", kalanlar için rastgele sahip -> Bingo Kitabı
static func state() -> Dictionary:
	var pr = _p()
	if pr.is_empty():
		return {}
	if not pr.has("legend_holders"):
		var s = {}
		for id in INFO:
			s[id] = {"state": "player"} if player_has(id) else _new_holder(id)
		pr["legend_holders"] = s
		for id in s:
			if s[id]["state"] == "holder":
				Missions.add_weapon_holder(id, s[id])
	var cur: Dictionary = pr["legend_holders"]
	for id in INFO:   # sonradan eklenen efsane silah (eski kayıt): sahibi bir kez üretilir
		if not cur.has(id):
			cur[id] = {"state": "player"} if player_has(id) else _new_holder(id)
			if cur[id]["state"] == "holder":
				Missions.add_weapon_holder(id, cur[id])
	return cur


## Bingo'daki sahip yenildi: silah oyuncuya düşer
static func claim(id: String) -> void:
	var s = state()
	if s.is_empty() or not s.has(id):
		return
	s[id] = {"state": "player"}
	if not player_has(id):
		LazyFx.g("Gear").grant(_p(), id)
	for x in INFO[id].get("set", []):   # hazine takımı: sahibin taşıdığı diğer hazineler de düşer
		if not player_has(String(x)):
			LazyFx.g("Gear").grant(_p(), String(x))
	Hud.banner("$misc_weapon_dropped$", Lang.f("misc_yours_now_tab_equipment", {"weapon_name": weapon_name(id)}), Color(1.0, 0.8, 0.35))
	Sfx.play("levelup", null, 0.8)
