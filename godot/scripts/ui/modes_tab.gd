extends RefCounted
## Tab > Modlar: yalnız sahip olunan modlar (geçici kilitliler nedeniyle). ◀ ▶ ile mod seçilir; seçili mod oyunda [B] ile açılır (dokun: aç / kademe),
## B basılı: kapat. Her modun ne verdiği, bedeli ve nasıl açılacağı burada.

static func _U():
	return LazyFx.g("UI")


static func _M():
	return LazyFx.g("Modes")


static func _state(id: String) -> String:
	if _M().is_on(id):
		return "$menus_on$"
	return "$menus_locked_2$" if _M().lock_reason(id) != "" else "$menus_ready$"


static func build(main: Node, body: Control) -> void:
	var U = _U()
	var M = _M()
	var ids: Array = M.owned_ids()   # yalnız sahip olunan modlar (kullanıcı: "sahip olunmayan mod görünmesin")
	if ids.is_empty():
		var el = U.label("$menus_have_no_modes_yet_modes$", 17, U.MUTED)
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.set_anchors_preset(Control.PRESET_FULL_RECT)
		body.add_child(el)
		return
	var sel: String = M.selected()
	var idx := maxi(0, ids.find(sel))
	var labels: Array = ids.map(func(i): return "%s  —  %s" % [M.name_of(i), LazyFx.g("Lang").t(_state(i))])
	var v = U.vbox(14)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(v)
	v.add_child(U.label("$menus_selected_mode_opens_with_b$", 15, U.MUTED))
	var card = U.card(U.ACCENT)
	card.custom_minimum_size = Vector2(760, 0)
	var cv = U.vbox(10)
	var fill = func(i: int) -> void:
		for ch in cv.get_children():
			ch.queue_free()
		var id: String = ids[i]
		var why: String = M.lock_reason(id)
		var on: bool = M.is_on(id)
		cv.add_child(U.label(M.name_of(id), 26, U.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		var st := "$menus_status_active$" if on else ("$menus_status_locked$" if why != "" else "$menus_status_ready_open_with_b$")
		cv.add_child(U.label(st, 16, Color(1, 0.8, 0.35) if on else (Color(1, 0.5, 0.45) if why != "" else Color(0.6, 1, 0.6)), HORIZONTAL_ALIGNMENT_LEFT, true))
		var d: String = String(M.DESC.get(id, "")) if M.DESC.has(id) else String(Data.jutsu.get(id, {}).get("desc", ""))
		var dl = U.label(d, 17, U.TEXT)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(720, 0)
		cv.add_child(dl)
		var bir: String = M.birlikte_yazi(id)
		var bl = U.label(Lang.tf("menus_stacks", {"bir": bir}) if bir != "" else Lang.t("$menus_doesnt_stack_any_other_mode$"), 15, Color(0.75, 0.85, 1.0))
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bl.custom_minimum_size = Vector2(720, 0)
		cv.add_child(bl)
		if id == "gates":   # hangi kapıya kadar yorulmadığı görünsün
			var kl = U.label(M.kapi_bilgi(), 16, Color(0.6, 1, 0.6))
			kl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			kl.custom_minimum_size = Vector2(720, 0)
			cv.add_child(kl)
		if id == "juin_ni_no_dankai":   # biçim bir kez seçilir, buradan değiştirilir
			var JG = LazyFx.g("JuinGorunum")
			var F: Dictionary = LazyFx.g("PathJutsu").JUIN_FORMS
			cv.add_child(Menus._arrow_row("$menus_form$", (JG.BICIM as Array).map(func(b): return LazyFx.g("Lang").t(String(F[b]["name"]))), (JG.BICIM as Array).find(JG.oyuncu_bicimi()), func(k: int):
				JG.oyuncu_sec(String(JG.BICIM[k]))
				dl.text = LazyFx.g("Lang").t(String(Data.jutsu.get(id, {}).get("desc", "")))))
		var cost: String = String(M.COST.get(id, ""))
		if Data.jutsu.has(id):
			var j: Dictionary = Data.jutsu[id]
			cost = Lang.tf("menus_chakra_cooldown", {"cost": int(j.get("cost", 0)), "cd": int(float(j.get("cd", 0)))})
			if id == "barion_modo":
				cost += "  •  " + LazyFx.g("Lang").t("$menus_when_ends_beast_exhausted_cannot$")
		if cost != "":
			cv.add_child(U.icon_label("chakra", Lang.tf("menus_cost", {"cost": cost}), 16, Color(0.6, 0.8, 1)))
		if why != "":
			var wl = U.label(Lang.tf("menus_how_unlock", {"why": LazyFx.g("Lang").t(why)}), 16, Color(1, 0.7, 0.45))
			wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			wl.custom_minimum_size = Vector2(720, 0)
			cv.add_child(wl)
	var row = Menus._arrow_row("$menus_mode_2$", labels, idx, func(i):
		M.select(String(ids[i]))
		fill.call(i))
	v.add_child(row)
	card.add_child(cv)
	v.add_child(card)
	fill.call(idx)
