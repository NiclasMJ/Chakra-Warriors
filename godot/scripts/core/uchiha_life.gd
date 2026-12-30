class_name UchihaLife
extends RefCounted
## Uchiha klan yaşamı (kanon, Narutopedia "Naka Shrine" / "Stone Tablet"):
## - Naka Tapınağı: ana salonda sağdan yedinci tataminin altındaki mühür taşı (ortasında Sharingan) — yalnız Uchiha ya da
##   Sharingan taşıyan açabilir; altında klanın gizli toplantı yeri.
## - Taş tablet: Altı Yol'un Bilgesi yazdı (sonradan Kara Zetsu bazı satırları değiştirdi). Sharingan ve Mangekyō KISMEN,
##   Rinnegan TAMAMEN okur. Okunan her katman günlüğe yazılır, profile kaydedilir (pr.flags.naka_read = en yüksek katman).


## Takılı/doğuştan gözlere göre okuma katmanı: 0 okuyamaz, 1 Sharingan, 2 Mangekyō/Ebedi, 3 Rinnegan
static func tablet_tier(pr: Dictionary) -> int:
	var best = 0
	var look: Dictionary = pr.get("look", {})
	for k in ["eye_r", "eye_l"]:
		var e = look.get(k)
		if e == null:
			continue
		var kind = int(e.get("kind", 0))
		best = maxi(best, {1: 1, 4: 2, 5: 2, 6: 3}.get(kind, 0))
	return best


static func can_open_seal(pr: Dictionary) -> bool:
	return String(pr.get("clan", "")) == "uchiha" or tablet_tier(pr) >= 1


static func interact(kind: String) -> void:
	var pr: Dictionary = Game.profile
	var inst = Interiors.inst
	match kind:
		"naka_tatami":
			if not can_open_seal(pr):
				Hud.dialog("$misc_naka_shrine$", "$misc_lifted_tatami_underneath_stone_lid$", [])
				return
			Hud.dialog("$misc_naka_shrine$", "$misc_lifted_seventh_tatami_from_right$", [
				{"label": "$misc_descend_secret_meeting_place$", "cb": func():
					Sfx.play("earth", Game.player.global_position, 0.7, 0.6)
					if inst:
						inst.goto_local(Interiors.NAKA_X, 4.0, 0.0, "$misc_naka_shrine_secret_meeting_place$")},
				{"label": "$beasts_cancel$", "cb": func(): pass}])
		"naka_up":
			if inst:
				inst.goto_local(-2.85, 7.2, 180.0, "$misc_naka_shrine$")
		"naka_tablet":
			read_tablet(pr)


static func read_tablet(pr: Dictionary) -> void:
	var tier = tablet_tier(pr)
	var flags: Dictionary = pr.get_or_add("flags", {})
	if tier == 0:
		Hud.dialog("$misc_stone_tablet$", "$misc_stones_face_covered_top_bottom$", [])
		return
	var pages: Array = [
		"$misc_with_sharingan_some_lines_come$",
	]
	if tier >= 2:
		pages.append("$misc_with_mangekyo_previously_blurred_lines$")
	if tier >= 3:
		pages.append("$misc_with_rinnegan_whole_stone_can$")
	if tier < 3:
		pages.append(Lang.f("misc_rest_tablet_closed_eyes", {"tier": ("$misc_when_mangekyo_awakens_youll_be$" if tier == 1 else "$misc_only_rinnegan_can_read_full$")}))
	_page(pages, 0)
	var prev = int(flags.get("naka_read", 0))
	if tier > prev:
		flags["naka_read"] = tier
		var notes = {1: "$misc_i_read_stone_tablet_beneath$",
			2: "$misc_part_tablet_opened_by_mangekyo$",
			3: "$misc_i_read_tablet_from_start$"}
		for k in range(prev + 1, tier + 1):
			Journal.add(String(notes[k]), "milestone")
		Hud.banner("$misc_uchiha_tablet$", ["", "$misc_lines_read_with_sharingan$", "$misc_secrets_mangekyo$", "$misc_whole_tablet$"][tier], Color(0.85, 0.15, 0.15))
		Game.save_game()


static func _page(pages: Array, i: int) -> void:
	var opts: Array = []
	if i + 1 < pages.size():
		opts.append({"label": "$misc_keep_reading$", "cb": func(): _page(pages, i + 1)})
	Hud.dialog("$misc_stone_tablet$", String(pages[i]), opts)
