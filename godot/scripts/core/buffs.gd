extends Node
## Oyuncu üzerindeki geçici etkiler (autoload "Buffs"): Raiton zırhı, Henge, asker hapı, Sennin modu...

var active = {}  # ad -> {t, mods}
## Şu an jutsu atan (Jutsu.execute ayarlar): düşman/klon/çağrı bir buff jutsusu atınca buff ONA gider, oyuncuya değil
## (eskiden düşmanın Doton Doryūkatsu vb. buff'ı oyuncuya yazılıyordu)
var caster: Node = null


## Güç modu jutsuları: üst üste biner (diğer modlarla birlikte açıkken PlayerModes._stack_tick chakra yer)
const MODE_GROUP := ["hachimon", "hachimon_3", "kairiki_muso", "barion", "chi_no_juin", "kama", "kyubi_chakura", "rikudo_no_jutsu",
	"rikudo_senjutsu", "rikudo_sennin", "sennin_modo", "yoton_chakura", "cho_modo", "gyojin", "kuyruk_ortusu", "tenseigan_modo",
	"jugo_ofke", "raiton_chakura_modo", "hakuja_shintai", "cho_baika", "baika", "raiton_armor", "juin1", "juin2", "hakuja", "yamata"]


func add(name: String, dur: float, mods: Dictionary) -> void:
	# "alınan hasar -%" indirimi yok (kullanıcı 2026-11-16: "her yerden alınan hasar çok düşünce aşırı OP oluyor"):
	# güç modları / yemek / tapınak indirimsiz; kanon engeller kalkana, içinden geçirme ıskaya döner (Combat.armor_to_shield).
	# armor > 1 (zırh kırılması gibi bedeller) kalır. Oyuncu ve düşman aynı (Fighter.add_buff).
	if caster != null and is_instance_valid(caster) and not (caster is Player) and caster.has_method("add_buff"):
		caster.add_buff(name, dur, mods)   # düşman / klon / çağrı: kalkan dönüşümü Fighter.add_buff'ta
		return
	mods = Combat.armor_to_shield(Game.player, name, mods)   # fiziksel engel -> kalkan, içinden geçirme -> ıska, mod -> yok
	if caster != null and is_instance_valid(caster) and not (caster is Player):
		if caster.has_method("add_buff"):
			caster.add_buff(name, dur, mods)
		return
	# mod jutsuları artık diğer modları kapatmaz (üst üste biner; bedeli PlayerModes._stack_tick chakrası)
	active[name] = {"t": dur, "mods": mods}


func clear_modes(keep: String = "") -> void:
	for k in active.keys():
		if k != keep and k in MODE_GROUP:
			active.erase(k)


## Kayıt değişince (yükle / yeni oyun / menü) önceki karakterin buff'ları silinir: autoload kayıtlar arasında taşıyordu
## (bir kayıttaki Nefretin Laneti vb. diğer kayıtta da görünüyordu). Kalıcı olanlar (lanet, göz) profil bayrağından yeniden eklenir.
func reset() -> void:
	active.clear()
	caster = null


func remove(name: String) -> void:
	active.erase(name)


func has(name: String) -> bool:
	return active.has(name)


## Buff anahtarı -> ekranda görünen ad (yoksa anahtar)
const NAMES := {"ev_yemegi": "$misc_home_cooking$", "dinlenmis": "$misc_well_rested$", "inochi_kare": "$misc_life_curry$", "bijugan": "$misc_bijugan_cloak$", "mushu_dokugiri": "Mushū no Dokugiri", "okarina": "$misc_ocarina_tune$", "eiyu_mizu": "Kahraman Suyu", "summon_tank": "$misc_summons_protection$", "beast": "$misc_tailed_beast_cloak$", "bijuu_asit": "$misc_acid_weakened$", "suna_tate": "$combat_sand_shield$",
	"yoton_yoroi": "$misc_lava_armor$", "hane": "$misc_wing_speed$", "shindenshin_no_jin": "$misc_mind_web$", "bubun_baika": "$misc_partial_expansion$", "cho_baika": "$misc_super_expansion$",
	"karori": "$misc_calorie_control$", "cho_modo": "$misc_butterfly_mode$", "shikyaku": "$misc_four_legs$", "karamatsu": "$misc_bone_shield$", "gosuiwan": "$misc_strong_arm$",
	"henge_ash": "$misc_ash_cloak$", "hien": "$combat_flying_swallow$", "sameodori": "$misc_shark_dance$", "suna_no_yoroi": "$misc_sand_armor$", "sabaku_arashi": "$misc_sandstorm$",
	"kakogan": "$misc_giant_fist$", "koka": "$misc_hardening$", "eyes": "Dōjutsu", "susanoo": "Susanoo", "nakil": "$misc_eye_transplant_recovery$", "raiton_armor": "$misc_lightning_armor$", "mode_tired": "$misc_mode_exhaustion$", "raiton_chakura_modo": "$misc_raiton_chakra_mode$",
	"henge": "Henge", "baika": "$misc_expansion$", "bone_armor": "$misc_bone_armor$", "suika": "$misc_water_body_suika$", "kirigakure": "$misc_mist_concealment$", "entenka": "$misc_fire_shield$",
	"kusanagi": "Kusanagi", "juin1": "$misc_cursed_seal_i$", "juin2": "$misc_cursed_seal_ii$", "hakuja": "$misc_white_snake_sage_mode$", "yamata": "$misc_eight_headed_serpent$",
	"gates": "$misc_eight_gates$", "sage": "$misc_sage_mode$", "susanoo_shield": "$misc_susanoo_shield$", "dinc": "$misc_refreshed$", "uzmanlik": "$misc_specialty$", "pill": "$items_pill_name$", "shrine": "$misc_shrines_grace$",
	"bbq": "$misc_yakiniku_power$", "kabutowari": "$misc_armor_broken$", "tapinak": "$misc_shrines_grace$", "asker_hapi": "$items_pill_name$"}
const DESCS := {"henge": "$misc_enemies_dont_notice$", "kirigakure": "$misc_invisible$", "susanoo_shield": "$misc_almost_all_damage_blocked$"}
const LABELS := {"melee": "$misc_melee$", "vurus": "$misc_attack_speed$", "jutsu": "$misc_jutsu_damage$", "speed": "$combat_speed$", "reach": "$misc_range$", "armor": "$misc_damage_taken$", "katon": "Katon", "suiton": "Suiton", "fuuton": "Fūton", "raiton": "Raiton", "doton": "Doton"}


## "Yakın dövüş +30%, Hız +15%" — mods sözlüğünden; "_desc" ek açıklama
static func describe(mods: Dictionary) -> String:
	var parts = []
	for k in mods:
		if LABELS.has(k):
			var v = float(mods[k])
			parts.append("%s %s%d%%" % [LazyFx.g("Lang").t(LABELS[k]), "+" if v >= 1.0 else "-", int(round(absf(v - 1.0) * 100.0))])
	if mods.has("_desc"):
		parts.append(LazyFx.g("Lang").t(String(mods["_desc"])))
	if mods.has("stealth") and not mods.has("_desc"):
		parts.append(LazyFx.g("Lang").t("$misc_hidden$"))
	return ", ".join(parts)


## HUD satırları: [başlık, açıklama, kalan sn (-1 süresiz)]
func lines() -> Array:
	var out = []
	for n in active:
		var b = active[n]
		var d = describe(b["mods"])
		var base = n.split("_")[0] + "_"
		if d == "":
			d = DESCS.get(n, DESCS.get(base, ""))
		if d == "":
			continue
		var title = String(b["mods"].get("_name", NAMES.get(n, n.replace("_", " ").capitalize())))
		if n.begins_with("dome_"):
			title = "$misc_dome_shield$"
		elif n.begins_with("stealth_"):
			title = "$misc_concealment$"
		elif n.begins_with("counter_"):
			title = "$misc_counter$"
		out.append([title, d, float(b["t"]) if float(b["t"]) < 9000.0 else -1.0])
	return out


func mod(key: String) -> float:
	var v = 1.0
	for b in active.values():
		if b["mods"].has(key):
			v *= float(b["mods"][key])
	return v


func _process(dt: float) -> void:
	if Game.paused:
		return
	for k in active.keys():
		if not active.has(k):   # bu turda başka bir bitiş sildi
			continue
		active[k]["t"] -= dt
		if active[k]["t"] <= 0.0:
			var end_cb = active[k]["mods"].get("_on_end")   # end_henge kaydı kendisi siler: önce oku
			if k == "henge" and Game.player:
				Jutsu.end_henge(Game.player)   # kendi kaydını da siler
				if not active.has(k):
					continue
			# "_on_end": buff süresi doğal bittiğinde bedel (Akimichi kırmızı hapı). Duraklatmada işlemez; reset() / remove()
			# (kayıt değişimi, soy devri, ölüm) bedeli çağırmadan siler: eski bedel yeni bedene düşmez
			active.erase(k)
			if end_cb is Callable and (end_cb as Callable).is_valid():
				(end_cb as Callable).call()
