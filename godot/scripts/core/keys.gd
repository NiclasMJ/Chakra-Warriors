class_name Keys
extends RefCounted
## Tuş atamaları: varsayılanlar, oyuncunun değiştirdikleri (user://keybinds.cfg), InputMap'e uygulama, tuş adları.
## Kod > 0: fiziksel tuş (klavye düzeninden bağımsız yer); kod < 0: fare düğmesi (-1 sol, -2 sağ, -3 orta, -8 / -9 yan düğmeler).
## Esc (duraklat) ve F3-F9 (teşhis) sabittir.

const PATH := "user://keybinds.cfg"
const GROUPS := [
	["Hareket", [["forward", "$menus_forward$", [KEY_W]], ["back", "$menus_back_2$", [KEY_S]], ["left", "$menus_left$", [KEY_A]], ["right", "$menus_right$", [KEY_D]],
		["jump", "$menus_jump_double_jump$", [KEY_SPACE]], ["leap", "$menus_super_jump_wall_leap$", [KEY_CTRL]],
		["dash", "$menus_ninja_run_air_dash$", [KEY_SHIFT]], ["walk", "$menus_walk_toggle$", [KEY_CAPSLOCK]], ["lay_low", "$menus_lay_low_crouch_hide_toggle$", [KEY_Z]]]],
	["Dövüş", [["attack", "$menus_attack_2$", [-1]], ["guard", "$menus_block$", [-2]], ["lock", "$menus_lock_target$", [KEY_E, -3]],
		["substitute", "$menus_kawarimi_genjutsu_kai$", [KEY_Q]], ["charge", "$menus_meditate_train_chakra_control_outside_fight$", [KEY_C]],
		["throw", "$menus_throw_tool$", [KEY_R]], ["tool_next", "$menus_switch_throwing_tool$", [KEY_T]],
		["weapon_draw", "$menus_draw_sheathe_weapon$", [KEY_N]], ["wstance", "$menus_weapon_stance_light_medium_heavy$", [KEY_ALT]], ["omori", "$menus_take_off_put_weights_omori$", [KEY_P]], ["summon", "$menus_summon_dismiss_animal_kuchiyose$", [KEY_G]]]],
	["Modlar ve çağrı", [["dojutsu", "$menus_dojutsu_open_close_eyes_hold$", [KEY_V]],
		["gates", "$menus_mode_activate_selected_mode_go$", [KEY_B]], ["summon_cmd", "$menus_summon_command$", [KEY_J]], ["summon_special", "$menus_summon_special_technique$", [KEY_U]]]],
	["Eşya ve etkileşim", [["interact", "$menus_interact_talk$", [KEY_F]], ["salve", "$misc_salve$", [KEY_H]], ["pill", "$menus_pill$", [KEY_Y]],
		["pill_next", "$menus_switch_pill$", [KEY_O]]]],
	["Menüler", [["menu", "$menus_ninja_menu$", [KEY_TAB]], ["inventory", "$menus_inventory$", [KEY_I]], ["skills", "$menus_jutsu$", [KEY_K]],
		["map", "$menus_map$", [KEY_M]], ["mm_zoom", "$menus_zoom_minimap_out$", [KEY_EQUAL]], ["track_next", "$menus_switch_map_marker$", [KEY_L]], ["notify_log", "$menus_notification_box_expand_scroll_filter$", [KEY_X]], ["hide_ui", "$menus_capture_hide_show_whole_interface$", [KEY_F11]]]],
	["Jutsu yuvaları", [["slot1", "$menus_slot_1$", [KEY_1]], ["slot2", "$menus_slot_2_2$", [KEY_2]], ["slot3", "$menus_slot_3$", [KEY_3]], ["slot4", "$menus_slot_4$", [KEY_4]],
		["slot5", "$menus_slot_5$", [KEY_5]], ["slot6", "$menus_slot_6$", [KEY_6]], ["slot7", "$menus_slot_7$", [KEY_7]], ["slot8", "$menus_slot_8$", [KEY_8]], ["slot9", "$menus_slot_9$", [KEY_9]],
		["build_prev", "$menus_previous_build_jutsu_bar$", [KEY_QUOTELEFT]], ["build_next", "$menus_next_build_jutsu_bar$", [KEY_0]]]],
]
const RESERVED := [KEY_ESCAPE, KEY_F3, KEY_F4, KEY_F5, KEY_F8, KEY_F9, KEY_META, KEY_PRINT, -4, -5, -6, -7]
const SPECIAL := {KEY_SPACE: "Space", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_CAPSLOCK: "Caps Lock",
	KEY_ENTER: "Enter", KEY_KP_ENTER: "Num Enter", KEY_BACKSPACE: "Backspace", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→",
	-1: "$menus_left_click$", -2: "$menus_right_click$", -3: "$menus_middle_click$", -8: "$menus_mouse_4$", -9: "$menus_mouse_5$"}
## Noktalama tuşları motorda adıyla gelir ("QuoteDbl"): ekranda üstünde yazan işaret görünsün
const PUNCT := {KEY_QUOTEDBL: "\"", KEY_QUOTELEFT: "`", KEY_APOSTROPHE: "'", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/",
	KEY_BACKSLASH: "\\", KEY_SEMICOLON: ";", KEY_MINUS: "-", KEY_EQUAL: "=", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]",
	KEY_ASTERISK: "*", KEY_LESS: "<", KEY_GREATER: ">", KEY_SECTION: "§", KEY_ASCIITILDE: "~"}

static var binds := {}        # eylem -> [kod, ...] (varsayılanla aynı sayıda)
static var capturing := false  # Kontroller ekranı yeni tuş bekliyor: oyun tuşları işlenmez
static var pad_held: Dictionary = {}     # oyun kolunda basılı tutulan eylemler (controller_native.gd)
static var pad_move := Vector2.ZERO      # sol çubuk
static var _defs := {}
static var _names := {}       # kod -> ad önbelleği
static var _custom := false   # en az bir atama varsayılandan farklı
static var _tokens := {}      # metinlerdeki "[F]" -> eylem
static var _rx: RegEx


static func defaults(action: String) -> Array:
	return _defs.get(action, [])


## Açılışta bir kez: eylemleri kur, oyuncunun atamalarını yükle, InputMap'e uygula
static func setup() -> void:
	_defs.clear()
	binds.clear()
	for g in GROUPS:
		for r in g[1]:
			_defs[r[0]] = r[2]
			binds[r[0]] = (r[2] as Array).duplicate()
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for a in _defs:
			var v = cf.get_value("keys", a, cf.get_value("tuslar", a, null))   # "tuslar": eski sürümün başlığı
			if v is Array and v.size() == _defs[a].size():
				var ok := true
				for c in v:
					if not (c is int or c is float) or int(c) == 0 or int(c) in RESERVED:
						ok = false
				if ok:
					binds[a] = v.map(func(c): return int(c))
	# bozuk / elle düzenlenmiş / yarım dosya: aynı tuş iki eylemdeyse önce takas denenir (yalnız forward=S yazılıysa geri W'ye
	# geçer, oyuncunun ataması korunur), olmazsa değiştirilmiş olan varsayılanına döner. Tüm atamalar sonunda benzersiz olana dek
	# tekrarlanır (eskiden tek geçişte varsayılana dönen eylem başka bir atamayla çakışık kalabiliyordu: ileri ve geri aynı tuş).
	_dedupe()
	for a in binds:
		_apply(a)
	if not InputMap.has_action("pause"):
		InputMap.add_action("pause")
	InputMap.action_erase_events("pause")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("pause", ev)
	_refresh()


static func _dedupe() -> void:
	for _pass in 64:
		var owner := {}
		var clash := []
		for a in binds:
			for c in binds[a]:
				if owner.has(c) and owner[c] != a:
					clash = [owner[c], a, c]
					break
				owner[c] = a
			if not clash.is_empty():
				break
		if clash.is_empty():
			break
		var x: String = clash[0]
		var y: String = clash[1]
		var cust: String = x if binds[x] != _defs[x] else y   # oyuncunun değiştirdiği
		var other: String = y if cust == x else x
		if binds[cust] == _defs[cust] and binds[other] == _defs[other]:
			break   # varsayılanlar çakışmaz; buraya gelinmez
		var ci: int = binds[cust].find(clash[2])
		var mine = _defs[cust][ci] if ci >= 0 and ci < _defs[cust].size() else null
		var oi: int = binds[other].find(clash[2])
		if binds[other] == _defs[other] and mine != null and not owner.has(mine) and oi >= 0:
			binds[other][oi] = mine   # takas: öbür eylem bu eylemin eski tuşunu alır
		else:
			binds[cust] = (_defs[cust] as Array).duplicate()


static func _apply(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	for c in binds[action]:
		if c > 0:
			var ev := InputEventKey.new()
			ev.physical_keycode = c
			InputMap.action_add_event(action, ev)
		else:
			var mb := InputEventMouseButton.new()
			mb.button_index = -c
			InputMap.action_add_event(action, mb)


static func _refresh() -> void:
	_custom = false
	for a in binds:
		if binds[a] != _defs[a]:
			_custom = true
	_tokens.clear()
	for a in _defs:
		if a.begins_with("slot"):
			continue   # "[1]" gibi yazılar tuş ipucu olmayabilir
		for c in _defs[a]:
			var t = SPECIAL.get(c, OS.get_keycode_string(c) if c > 0 else "")
			if t != "" and not _tokens.has(t):
				_tokens[t] = a


static func save() -> void:
	var cf := ConfigFile.new()
	for a in binds:
		if binds[a] != _defs[a]:
			cf.set_value("keys", a, binds[a])
	cf.save(PATH)


## Girdi olayının kodu (tuş basışı / fare düğmesi); atanamaz olay: 0
static func event_code(e: InputEvent) -> int:
	if e is InputEventKey and e.pressed and not e.echo:
		return int(e.physical_keycode) if e.physical_keycode != 0 else int(e.keycode)
	if e is InputEventMouseButton and e.pressed:
		return -int(e.button_index)
	return 0


static func code_name(code: int) -> String:
	if _names.has(code):
		return _names[code]
	var n: String = SPECIAL.get(code, "")
	if n == "" and code > 0:
		var lab := DisplayServer.keyboard_get_label_from_physical(code)   # oyuncunun klavyesinde o tuşun üstünde yazan
		n = PUNCT[lab if lab != 0 else code] if PUNCT.has(lab if lab != 0 else code) else OS.get_keycode_string(lab if lab != 0 else code)
		if n == "":
			n = OS.get_keycode_string(code)
	if n == "":
		n = Lang.f("menus_mouse", {"code": -code}) if code < 0 else Lang.f("menus_key", {"code": code})
	_names[code] = n
	return n


## Eylemin (ilk) tuşunun adı: ekrandaki ipuçları için
static func name(action: String) -> String:
	var b: Array = binds.get(action, [])
	return code_name(b[0]) if not b.is_empty() else "?"


## Eylemin tuşu şu an fiziksel olarak basılı mı (eylem başka yoldan tetiklenmiş olsa bile)
static func held(action: String) -> bool:
	return bool(pad_held.get(action, false)) or keyboard_held(action)


## Hareket yönü: klavye ya da sol çubuk (hangisi güçlüyse)
static func move_vector() -> Vector2:
	var k := Input.get_vector("left", "right", "back", "forward")
	return pad_move if pad_move.length_squared() > k.length_squared() else k


static func keyboard_held(action: String) -> bool:
	for c in binds.get(action, []):
		if (c > 0 and Input.is_physical_key_pressed(c)) or (c < 0 and Input.is_mouse_button_pressed(-c)):
			return true
	return false


## Bu kod kimde: [eylem, sıra] ya da []
static func owner_of(code: int) -> Array:
	for a in binds:
		var i = (binds[a] as Array).find(code)
		if i >= 0:
			return [a, i]
	return []


static func label(action: String) -> String:
	for g in GROUPS:
		for r in g[1]:
			if r[0] == action:
				return r[1]
	return action


## Eylemin idx. tuşunu değiştir. Tuş başka eylemdeyse ikisi yer değiştirir. Dönen: oyuncuya gösterilecek kısa bilgi.
static func rebind(action: String, idx: int, code: int) -> String:
	if code == 0 or code in RESERVED:
		return Lang.f("menus_cant_be_assigned_reserved_by", {"code": code_name(code)})
	var old: int = binds[action][idx]
	if code == old:
		return ""
	var info := "%s: %s" % [label(action), code_name(code)]
	var o = owner_of(code)
	if not o.is_empty():
		binds[o[0]][o[1]] = old
		_apply(o[0])
		info += Lang.f("menus_now_2", {"label": label(o[0]), "old": code_name(old)})
	binds[action][idx] = code
	_apply(action)
	_refresh()
	save()
	return info


## Ayarlardan kaydetmeden çıkınca: tuşları ekran açılırkenki hâline döndür
static func restore(snap: Dictionary) -> void:
	for a in snap:
		if binds.has(a):
			binds[a] = (snap[a] as Array).duplicate()
			_apply(a)
	_refresh()
	save()


static func reset_all() -> void:
	for a in _defs:
		binds[a] = (_defs[a] as Array).duplicate()
		_apply(a)
	_refresh()
	save()


## Metindeki "[F]" gibi tuş ipuçlarını oyuncunun atadığı tuşla değiştir (atama değişmediyse metne dokunmaz)
static func fix(text: String) -> String:
	if not _custom or not "[" in text:
		return text
	if _rx == null:
		_rx = RegEx.new()
		_rx.compile("\\[([^\\[\\]]{1,10})\\]")
	# tek geçişte, ilk metindeki konumlardan kurulur (W ile S takas edilince "[W] + [S]" -> "[W] + [W]" oluyordu: ikinci replace
	# birincinin yazdığını yeniden değiştiriyordu)
	var out := ""
	var at := 0
	for m in _rx.search_all(text):
		var a = _tokens.get(m.get_string(1), "")
		if a != "" and binds[a][0] != _defs[a][0]:
			out += text.substr(at, m.get_start() - at) + "[%s]" % code_name(binds[a][0])
			at = m.get_end()
	return out + text.substr(at)


## Olay bir jutsu yuvası tuşuna basış mı: yuva sırası (0-8) ya da -1
static func slot_pressed(e: InputEvent) -> int:
	for i in 9:
		if e.is_action_pressed("slot%d" % (i + 1)):
			return i
	return -1
