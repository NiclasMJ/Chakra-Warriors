extends RefCounted
## Lakap (2026-11-30 Discord isteği: "NPC'ler sana lakap taksın, Sharingan'ın Kakashi'si gibi; herkes için").
## Kanon: lakabı dünya takar, yaptığın şeyden (Sharingan Kakashi / Bin Jutsu'lu Kakashi, Sarı Şimşek, Kızıl Kızgın Habanero,
## Sisli Gizli Köyün Şeytanı). Burada da: gözün, en çok ustalaştığın dal / doğa, en çok kullandığın teknik, taşıdığın canavar,
## öğrendiğin teknik sayısı, dökülen kan, yakaladığın kaçaklar, Akatsuki... gerçek verilerden puanlanır; dünya seni yeterince
## tanıyınca (Renown.fame / infamy) en belirgin yanınla anılırsın. Lakap yaptıkların değiştikçe değişebilir (belirgin üstünlükle).
## Lakabı ilk kez yakındaki bir köylü / ninja söyler; sonra köylüler, yabancı köyler, Bingo Kitabı bu adla anar.
const EVERY := 45.0
const FAME_MIN := 25

## lakap kimliği: yazının anahtarı ({name} = anılan kişi, {art} = canavar / teknik adı)
const T := {
	"rinnegan": "$talk_epithet_rinnegan$",
	"ems": "$talk_epithet_ems$",
	"mangekyo": "$talk_epithet_mangekyo$",
	"sharingan": "$talk_epithet_sharingan$",
	"byakugan": "$talk_epithet_byakugan$",
	"tenseigan": "$talk_epithet_tenseigan$",
	"jogan": "$talk_epithet_jogan$",
	"ketsuryugan": "$talk_epithet_ketsuryugan$",
	"jin": "$talk_epithet_jin$",
	"thousand": "$talk_epithet_thousand$",
	"jutsu": "$talk_epithet_jutsu$",
	"katon": "$talk_epithet_katon$",
	"suiton": "$talk_epithet_suiton$",
	"raiton": "$talk_epithet_raiton$",
	"fuuton": "$talk_epithet_fuuton$",
	"doton": "$talk_epithet_doton$",
	"taijutsu": "$talk_epithet_taijutsu$",
	"kenjutsu": "$talk_epithet_kenjutsu$",
	"genjutsu": "$talk_epithet_genjutsu$",
	"fuinjutsu": "$talk_epithet_fuinjutsu$",
	"iryo": "$talk_epithet_iryo$",
	"senjutsu": "$talk_epithet_senjutsu$",
	"kuchiyose": "$talk_epithet_kuchiyose$",
	"shurikenjutsu": "$talk_epithet_shurikenjutsu$",
	"hiz": "$talk_epithet_hiz$",
	"blood": "$talk_epithet_blood$",
	"hunter": "$talk_epithet_hunter$",
	"akatsuki": "$talk_epithet_akatsuki$",
	"gentle": "$talk_epithet_gentle$",
}


static func L():
	return LazyFx.g("Lang")


## Kayıt: key/arg = şu an anılan lakap; earned = kazanılmış tüm lakaplar [[key, arg], ...] (2026-12-09 Discord: "lakabı ben seçeyim");
## auto = true ise dünya en belirgin yanını seçer, false ise oyuncunun seçtiği kalır (dünya da onu kullanır)
static func D() -> Dictionary:
	if not Game.profile.has("epithet"):
		Game.profile["epithet"] = {"key": "", "arg": "", "score": 0.0, "pending": false, "t": 0.0}
	var d: Dictionary = Game.profile["epithet"]
	if not d.has("earned"):
		d["earned"] = [] if String(d.get("key", "")) == "" else [[String(d["key"]), String(d.get("arg", ""))]]
	return d


static func given() -> String:
	return String(Game.profile.get("name", "")).split(" ")[-1]


## Lakap metni (dile göre); yoksa ""
static func text() -> String:
	var d := D()
	return text_for(String(d.get("key", "")), String(d.get("arg", "")), given())


## Herhangi bir lakabın metni (nm = anılan kişinin adı)
static func text_for(k: String, arg: String, nm: String) -> String:
	if k == "" or not T.has(k):
		return ""
	return Lang.f(String(T[k]), {"name": nm, "art": arg})


# ====================================================================== kazanılan lakaplar + seçim
## Kilitli lakabın şartı (candidates() eşikleriyle aynı)
const HINT := {
	"rinnegan": "$talk_awaken_rinnegan$", "ems": "$talk_attain_eternal_mangekyo_sharingan$", "mangekyo": "$talk_awaken_mangekyo_sharingan$",
	"sharingan": "$talk_awaken_sharingan$", "byakugan": "$talk_awaken_byakugan$", "tenseigan": "$talk_awaken_tenseigan$", "jogan": "$talk_awaken_jogan$",
	"ketsuryugan": "$talk_awaken_ketsuryugan$", "jin": "$talk_host_tailed_beast$", "thousand": "$talk_learn_60_jutsu$",
	"jutsu": "$talk_use_one_jutsu_120_times$", "katon": "$talk_katon_mastery_60$", "suiton": "$talk_suiton_mastery_60$",
	"raiton": "$talk_raiton_mastery_60$", "fuuton": "$talk_futon_mastery_60$", "doton": "$talk_doton_mastery_60$", "taijutsu": "$talk_taijutsu_mastery_60$",
	"kenjutsu": "$talk_kenjutsu_mastery_60$", "genjutsu": "$talk_genjutsu_mastery_60$", "fuinjutsu": "$talk_fuinjutsu_mastery_60$",
	"iryo": "$talk_iryo_ninjutsu_mastery_60$", "senjutsu": "$talk_senjutsu_mastery_60$", "kuchiyose": "$talk_kuchiyose_mastery_60$",
	"shurikenjutsu": "$talk_shurikenjutsu_mastery_60$", "hiz": "$talk_speed_mastery_60$", "blood": "$talk_kill_150_enemies$",
	"hunter": "$talk_catch_5_rogues_from_bingo$", "akatsuki": "$talk_join_akatsuki$", "gentle": "$talk_taijutsu_mastery_60_as_hyuga$",
}


static func earned() -> Array:
	return D()["earned"]


static func _has(k: String, arg: String) -> bool:
	for e in earned():
		if String(e[0]) == k and String(e[1]) == arg:
			return true
	return false


## Seçici listesi: [{"k", "arg", "lock": bool}] — önce "dünya seçsin", sonra kazanılanlar, sonra kilitliler (şart ipucuyla)
static func choices() -> Array:
	var out := [{"k": "", "arg": "", "lock": false}]
	var got := {}
	for e in earned():
		out.append({"k": String(e[0]), "arg": String(e[1]), "lock": false})
		got[String(e[0])] = true
	for k in T:
		if not got.has(k) and HINT.has(k):
			out.append({"k": String(k), "arg": "", "lock": true})
	return out


## Seçicinin şu anki konumu
static func choice_index() -> int:
	var d := D()
	if bool(d.get("auto", true)):
		return 0
	var cs := choices()
	for i in cs.size():
		if not cs[i]["lock"] and String(cs[i]["k"]) == String(d.get("key", "")) and String(cs[i]["arg"]) == String(d.get("arg", "")):
			return i
	return 0


## Seçicide gösterilen yazı
static func choice_label(c: Dictionary) -> String:
	if bool(c["lock"]):
		var nm := text_for(String(c["k"]), "?", given()) if String(c["k"]) in ["jin", "jutsu"] else text_for(String(c["k"]), "", given())
		return Lang.tf("talk_locked", {"who": nm, "hint": L().t(String(HINT[String(c["k"])]))})
	if String(c["k"]) == "":
		var cur := text() if bool(D().get("auto", true)) else ""
		return L().t("$talk_epithet_let_world_choose$") + (" («%s»)" % cur if cur != "" else "")
	return Lang.tf("talk_epithet", {"arg": text_for(String(c["k"]), String(c["arg"]), given())})


## Oyuncu lakabını seçer (kilitli olan seçilemez). "" = dünya seçsin
static func choose(c: Dictionary) -> bool:
	if bool(c["lock"]):
		return false
	var d := D()
	if String(c["k"]) == "":
		d["auto"] = true
		d["t"] = 0.0   # sonraki turda dünya en belirgin yanını yeniden seçer
		_t = minf(_t, 2.0)
		return true
	d["auto"] = false
	d["key"] = String(c["k"])
	d["arg"] = String(c["arg"])
	d["pending"] = false
	return true


## Aday listesinden kazanılmamışları kayda ekler; yeni açılanları döndürür
static func _earn_all(cs: Array) -> Array:
	var nw := []
	for c in cs:
		if not _has(String(c[1]), String(c[2])):
			earned().append([String(c[1]), String(c[2])])
			nw.append(c)
	return nw


## Adaylar: [puan, anahtar, ek]
static func candidates() -> Array:
	var pr: Dictionary = Game.profile
	var M = LazyFx.g("Mastery")
	var out := []
	for e in [["rinnegan", 100.0], ["ems", 92.0], ["mangekyo", 85.0], ["tenseigan", 85.0], ["jogan", 85.0], ["sharingan", 62.0], ["byakugan", 60.0], ["ketsuryugan", 60.0]]:
		if Progress.has_eye(String(e[0])):
			out.append([float(e[1]), e[0], ""])
			break
	var held: Array = TailedBeasts.held()
	if not held.is_empty():
		out.append([90.0, "jin", Lang.head(String(LazyFx.g("BeastModels").INFO.get(String(held[0]), {}).get("name", String(held[0]))), " — ")])
	var nl: int = (pr.get("learned", []) as Array).size()
	if nl >= 60:
		out.append([40.0 + nl * 0.4, "thousand", ""])
	# en çok kullanılan teknik: 120+ kez ve atışların dörtte biri
	var jc: Dictionary = pr.get("jcast", {})
	var tot := 0
	var best := ""
	for j in jc:
		tot += int(jc[j])
		if best == "" or int(jc[j]) > int(jc[best]):
			best = j
	if best != "" and int(jc[best]) >= 120 and float(jc[best]) >= tot * 0.25 and Data.jutsu.has(best):
		out.append([55.0 + int(jc[best]) * 0.05, "jutsu", Lang.tail(Lang.head(String(Data.jutsu[best].get("name", best)), " ("), ": ")])   # "Katon: Gōkakyū" -> "Gōkakyū"
	# en yüksek ustalık dalı / doğa (yalnız belirgin üstünse)
	for k in ["taijutsu", "kenjutsu", "genjutsu", "fuinjutsu", "iryo", "senjutsu", "kuchiyose", "shurikenjutsu", "hiz"]:
		var v: float = M.get_v(pr, k)
		if v >= 60.0:
			var key: String = "gentle" if k == "taijutsu" and String(pr.get("clan", "")) == "hyuga" else k
			out.append([v * 0.6, key, ""])
	for el in ["katon", "suiton", "raiton", "fuuton", "doton"]:
		var ev: float = M.el_v(pr, el)
		if ev >= 60.0:
			out.append([ev * 0.62, el, ""])
	var st: Dictionary = pr.get("stats", {})
	if int(st.get("kills", 0)) >= 150:
		out.append([45.0 + int(st["kills"]) * 0.05 + (20.0 if Orgs.is_rogue() else 0.0), "blood", ""])
	if int(st.get("bingo_caught", 0)) >= 5:
		out.append([50.0 + int(st["bingo_caught"]) * 3.0, "hunter", ""])
	if WorldAkatsuki.player_in():
		out.append([70.0, "akatsuki", ""])
	out.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	return out


## Kage._process: arada dünyanın sana taktığı ad güncellenir
static var _t := 20.0
static var _lt := 120.0
static func tick(dt: float) -> void:
	_lt -= dt
	if _lt <= 0.0 and not Game.profile.is_empty():
		_lt = randf_range(200.0, 420.0)
		if not Missions.quiet():   # görev / antrenman sırasında araya haber girmez
			life_step()
	_t -= dt
	if _t > 0.0 or Game.profile.is_empty() or Game.player == null:
		return
	_t = EVERY
	var d := D()
	var R = LazyFx.g("Renown")
	if maxi(R.fame(), R.infamy()) < FAME_MIN:
		return
	var cs := candidates()
	if cs.is_empty():
		return
	var top: Array = cs[0]
	var cur := String(d.get("key", ""))
	var fresh := _earn_all(cs)
	if not bool(d.get("auto", true)):
		# oyuncu kendi seçtiği lakapla anılır: dünya değiştirmez, yalnız yeni açılanı haber verir
		for c in fresh:
			Hud.msg(Lang.tf("talk_new_epithet_unlocked_can_choose", {"given": text_for(String(c[1]), String(c[2]), given())}), Color(1, 0.82, 0.45), 6.0)
		if bool(d.get("pending", false)):
			_announce()
		return
	if fresh.size() > 1 or (fresh.size() == 1 and fresh[0] != top):
		Hud.msg(L().t("$talk_new_epithet_unlocked_at_top$"), Color(1, 0.82, 0.45), 6.0)
	# değişim: ilk lakap ya da yenisi belirgin üstün (eski lakap hâlâ adaysa %25 fark) ve en az ~10 dk geçti
	var cur_score := 0.0
	for c in cs:
		if String(c[1]) == cur and String(c[2]) == String(d.get("arg", "")):
			cur_score = float(c[0])
	if cur != "" and (String(top[1]) == cur and String(top[2]) == String(d.get("arg", "")) or float(top[0]) < cur_score * 1.25 or Time.get_unix_time_from_system() - float(d.get("t", 0.0)) < 600.0):
		if bool(d.get("pending", false)):
			_announce()
		return
	d["key"] = String(top[1])
	d["arg"] = String(top[2])
	d["t"] = Time.get_unix_time_from_system()
	d["pending"] = true
	_announce()


## Lakabı ilk kez yakındaki biri söyler (köyde ya da yolda biri yoksa sonraki fırsatta)
static func _announce() -> void:
	var d := D()
	var pl = Game.player
	if pl == null or (Interiors.inst != null and Interiors.inst.inside != "") or Hud.dialog_open():
		return
	var best = null
	var bd := 30.0
	for v in Game.get_tree().get_nodes_in_group("talkers"):
		if v is Villager and v.visible and not v.get("interior") and v.global_position.distance_to(pl.global_position) < bd:
			bd = v.global_position.distance_to(pl.global_position)
			best = v
	if best == null:
		return
	d["pending"] = false
	var nick := text()
	var lines := ["$talk_look_everyones_talking_about$", "$talk_arent$", "$talk_passing_by_name_everywhere$"]
	best.say(Lang.t(Lang.fmt(String(lines.pick_random()), nick)), 4.0)
	Hud.banner(L().t("$talk_new_epithet$"), Lang.tf("talk_world_now_calls", {"nick": nick}), Color(1, 0.82, 0.45))
	LazyFx.g("Journal").add(Lang.f("talk_world_now_calls", {"nick": nick}), "milestone")


## Köylünün / yabancının sözüne lakap (Talk / Renown kullanır): "" = yok ya da bu sefer anmadı
static func greet(chance := 0.3) -> String:
	var nick := text()
	if nick == "" or randf() > chance:
		return ""
	return Lang.t(Lang.fmt(["$talk_its_good_see$", "$talk_everyone_calls$", "$talk_stories_have_reached_even_us$", "$talk_must_be_right$"].pick_random(), nick))


# ====================================================================== lakabın yaşamı (yol devredildikten sonra)
## 2026-12-09 Discord: "kontrolü bırakınca karakter lakabına göre yaşamaya devam etsin". Eski sen (Legacy.inherit'te dost kaydı
## olur) lakabının işini sürdürür; olaylar gerçek dünya verisinde olur:
## · Kaçak Avcısı / Kanlı / Kızıl Bulut: Bingo Kitabı'ndaki gerçek kaçakları avlar (dünya kişisiyse yakalar ya da öldürür; güçlüye yenilir)
## · Şifalı Eller: hastanede çalışır, gerçekten yatan yaralıları (tanıdıkların, köyün ninjaları) erken ayağa kaldırır
## · Bin Jutsu'lu, doğa / dal ustası: doğasına ve Güç'üne uyan yeni teknikler öğrenir (dövüş kalıbına girer)
## · diğerleri (gözler, taşıyıcı, imza teknik, hız...): antrenmanla güçlenmeye devam eder
const LIFE := {"hunter": "hunt", "blood": "hunt", "akatsuki": "hunt", "iryo": "heal", "thousand": "learn",
	"katon": "learn", "suiton": "learn", "raiton": "learn", "fuuton": "learn", "doton": "learn", "genjutsu": "learn",
	"fuinjutsu": "learn", "senjutsu": "learn", "kuchiyose": "learn", "kenjutsu": "learn", "taijutsu": "learn", "gentle": "learn"}
const EL_KEYS := ["katon", "suiton", "raiton", "fuuton", "doton"]


static func life_of(f: Dictionary) -> String:
	var e = f.get("epithet")
	if not e is Dictionary or not T.has(String(e.get("key", ""))):
		return ""
	return String(LIFE.get(String(e["key"]), "train"))


## Kişinin lakabı (dile göre); yoksa ""
static func person_text(f: Dictionary) -> String:
	var e = f.get("epithet")
	if not e is Dictionary:
		return ""
	return text_for(String(e.get("key", "")), String(e.get("arg", "")), String(f.get("name", "")).split(" ")[-1])


## Legacy.inherit: yol devredilirken lakap (ve kazanılanlar) eski bedenle kalır; yeni nesil kendi lakabını kendisi kazanır.
## Eski sen kendi tekniklerini de taşır (dövüş kalıbı + öğrenmeye devam ettiği liste).
static func pass_on(me: Dictionary, p: Dictionary, old_name: String) -> void:
	var d := D()
	var k := String(d.get("key", ""))
	me["known"] = (p.get("learned", []) as Array).filter(func(j): return Data.jutsu.has(j))
	me["els"] = (p.get("elements", []) as Array).duplicate()
	if k != "" and T.has(k):
		var e := {"key": k, "arg": String(d.get("arg", "")), "lv0": int(p.get("level", 1)), "earned": earned().duplicate(true)}
		if k == "jutsu":
			var jc: Dictionary = p.get("jcast", {})
			var best := ""
			for j in jc:
				if Data.jutsu.has(j) and (best == "" or int(jc[j]) > int(jc[best])):
					best = j
			e["jid"] = best
		me["epithet"] = e
		if k == "iryo":
			me["medic"] = true   # Friends.arch: Shōsen bilir, iryōnin kıyafeti
		Friends.log_event(me, Lang.f("talk_world_knows_them_as", {"arg": text_for(k, String(e["arg"]), old_name.split(" ")[-1])}))
	Game.profile["epithet"] = {"key": "", "arg": "", "score": 0.0, "pending": false, "t": Time.get_unix_time_from_system(), "earned": []}
	p["jcast"] = {}   # imza teknik sayacı eski bedenin; mirasçı kendi imzasını kendisi kazanır


## Friends iş seçimi: lakabı olanın günü çoğunlukla lakabının işiyle geçer
static func job_for(f: Dictionary, job: String) -> String:
	var lf := life_of(f)
	if lf == "" or randf() > 0.6:
		return job
	match lf:
		"hunt":
			return "görev"
		"heal":
			return "hastane"
	return "antrenman"


## Friends.arch: kendi öğrendiği teknikler (en güçlüler + imza tekniği önde) — dövüşte oyuncuyla aynı jutsu sistemi
static func arm_kit(f: Dictionary, a: Dictionary) -> void:
	var kn: Array = (f.get("known", []) as Array).filter(func(j): return Data.jutsu.has(j) and WorldPeople.eye_ok(f, String(j)))
	if kn.is_empty():
		return
	kn.sort_custom(func(x, y): return int(Enemy.RANK_I.get(String(Data.jutsu[x].get("canon_rank", "")), 0)) > int(Enemy.RANK_I.get(String(Data.jutsu[y].get("canon_rank", "")), 0)))
	var sig := String((f.get("epithet", {}) as Dictionary).get("jid", ""))
	if sig != "" and sig in kn:
		kn.erase(sig)
		kn.push_front(sig)
	var js: Array = (a.get("jutsu", []) as Array).duplicate()
	var top: Array = kn.slice(0, 4)
	top.reverse()
	for j in top:
		js.erase(j)
		js.push_front(j)
	a["jutsu"] = js.slice(0, 5)
	a.erase("auto_jutsu")


## Epithet.tick (birkaç dakikada bir): lakabı olan bir tanıdık lakabının işini yapar
static func life_step() -> void:
	var fs: Dictionary = Friends.all()
	var ids: Array = fs.keys().filter(func(k): return life_of(fs[k]) != "" and String(fs[k].get("status", "")) == "" and not fs[k].get("party", false) and Friends.available(fs[k]))
	if ids.is_empty():
		return
	var id := String(ids.pick_random())
	var f: Dictionary = fs[id]
	match life_of(f):
		"hunt":
			if not _hunt(id, f):
				_train(f)
		"heal":
			_heal(id, f)
		"learn":
			if not _learn(f):
				_train(f)
		_:
			_train(f)


static func _nick(f: Dictionary) -> String:
	var t := person_text(f)
	return t if t != "" else String(f.get("name", ""))


static func _hunt(id: String, f: Dictionary) -> bool:
	var fp := int(f.get("pupil_lv", 10))
	var pool: Array = (Missions._bingo()["list"] as Array).filter(func(e): return String(e.get("status", "")) == "alive" and not e.get("tracked", false) 		and not (e.has("beast") or e.has("mist_sword") or e.has("legend_weapon") or e.has("friend_id")) and int(e.get("level", 50)) <= fp * 1.4 + 10)
	if pool.is_empty():
		return false
	var e: Dictionary = pool.pick_random()
	var now := Time.get_unix_time_from_system()
	var key := String(f["epithet"]["key"])
	var who := "«%s» %s" % [String(e.get("alias", "")), String(e.get("name", ""))]
	var p: Dictionary = WorldPeople.get_p(String(e.get("person_id", "")))
	f["job"] = "görev"
	f["job_until"] = now + 420.0
	if randf() > clampf(0.55 + float(fp - int(e.get("level", 50))) / 80.0, 0.15, 0.92):
		if LazyFx.g("KinDrama").is_family(id):
			Friends.injure(id, Lang.f("talk_defeated_by_rogue_hunt", {"who": who}))
		else:
			f["away"] = now + 300.0
			Friends.log_event(f, Lang.f("talk_defeated_by_rogue_hunt_came", {"who": who}))
		return true
	f["away"] = now + randf_range(180.0, 360.0)   # avdan dönüş yolu
	f["bounties"] = int(f.get("bounties", 0)) + 1
	var bounty := int(e.get("bounty", 0))
	if not p.is_empty() and key == "hunter" and randf() < 0.6:
		# kaçak avcısı canlı yakalar (kanon: av ninjaları), hapishaneye teslim eder
		var C = LazyFx.g("Capture")
		C.npc_jail(p, C._npc_where(p, false), Lang.f("talk_caught_by", {"who": Lang.who(f)}))
		Friends.log_event(f, Lang.f("talk_caught_bingo_rogue_handed_them", {"who": who, "bounty": bounty}))
	else:
		e["status"] = "dead"
		e["tracked"] = false
		if not p.is_empty() and WorldPeople.alive(p):
			WorldPeople._die(p, Lang.f("talk_hunted_down_by", {"who": Lang.who(f)}))
		Friends.log_event(f, Lang.f("talk_hunted_down_bingo_rogue_ryo", {"who": who, "bounty": bounty}))
	f["news"] = Lang.f("talk_crossed_another_name_out_bingo", {"who": who})
	Hud.msg(Lang.tf("talk_news_hunted_down_bingo_rogue", {"nick": _nick(f), "who": who}), Color(0.95, 0.8, 0.5), 6.0)
	return true


static func _heal(id: String, f: Dictionary) -> void:
	f["medic"] = true
	f["job"] = "hastane"
	f["job_until"] = Time.get_unix_time_from_system() + 420.0
	var now := Time.get_unix_time_from_system()
	var n := 0
	var fs: Dictionary = Friends.all()
	for oid in fs:
		var o: Dictionary = fs[oid]
		if oid != id and Friends.in_hospital_raw(o) and float(o.get("away", 0.0)) > now + 60.0:
			o["away"] = now + 60.0
			o["inj_away"] = o["away"]
			Friends.log_event(o, Lang.f("talk_recovered_early_thanks_hands", {"who": Lang.who(f)}))
			n += 1
	var vid := String(f.get("village", Progress.home()))
	for q in WorldPeople.all().values():
		if String(q.get("village", "")) == vid and WorldPeople.alive(q) and WorldDay.hurt(q):
			q["hurt_t"] = Aging.clock()
			WorldPeople.log_event(q, Lang.f("talk_healed_at_hospital_by", {"who": Lang.who(f)}))
			n += 1
	if n == 0:
		Friends.log_event(f, "$talk_kept_watch_at_hospital$")
		return
	Friends.log_event(f, Lang.f("talk_healed_wounded_at_hospital", {"n": n}))
	f["news"] = Lang.f("talk_there_were_wounded_at_hospital", {"n": n})
	Hud.msg(Lang.tf("talk_news_healed_wounded_at_hospital", {"nick": _nick(f), "n": n}), Color(0.6, 1.0, 0.75), 6.0)


## Doğasına (oyuncuyla aynı kural: tekniğin tüm doğaları onda olmalı), Güç'üne ve lakabının dalına uyan, öğretmenden /
## parşömenden / akademiden öğrenilebilen yeni bir teknik
static func _learn(f: Dictionary) -> bool:
	var key := String(f["epithet"]["key"])
	var lv := int(f.get("pupil_lv", 10))
	var cap: int = Enemy._lv_cap(lv)
	var els: Array = f.get("els", [String(f.get("element", "katon"))])
	if not f.has("known"):
		f["known"] = []
	var kn: Array = f["known"]
	var br := "taijutsu" if key == "gentle" else key
	var pool := []
	for jid in Data.jutsu:
		var j = Data.jutsu[jid]
		if not j is Dictionary or jid in kn or String(j.get("need", "")) != "":
			continue
		if not String(j.get("learn", "")).split(":")[0] in ["trainer", "scroll", "academy", "element"]:
			continue
		if int(Enemy.RANK_I.get(String(j.get("canon_rank", "")), 2)) > cap:
			continue
		var el := String(j.get("element", ""))
		var jels: Array = j.get("elements", [el] if el != "" else [])
		if not jels.all(func(x): return x in els):
			continue
		if key in EL_KEYS and not key in jels:
			continue
		if key != "thousand" and not key in EL_KEYS and Mastery.branch_of(j) != br:
			continue
		pool.append(jid)
	if pool.is_empty():
		return false
	var nj := String(pool.pick_random())
	kn.append(nj)
	var nm := String(Data.jutsu[nj].get("name", nj))
	Friends.log_event(f, Lang.f("talk_learned_new_jutsu_jutsu", {"who": nm, "n": kn.size()}))
	f["news"] = Lang.f("talk_ive_figured_out_new_jutsu", {"who": nm})
	Hud.msg(Lang.tf("talk_news_learned_new_jutsu", {"nick": _nick(f), "who": nm}), Color(0.7, 0.85, 1.0), 6.0)
	_train(f, false)
	return true


## Antrenman: Güç yavaşça artar (yaşlı bedenin sınırı: devrettiği günkü Güç'ünün biraz üstü)
static func _train(f: Dictionary, log_it := true) -> void:
	var lv0 := int((f.get("epithet", {}) as Dictionary).get("lv0", f.get("pupil_lv", 10)))
	var cap := int(lv0 * 1.15) + 5
	var lv := float(f.get("pupil_lv", lv0))
	if lv >= cap:
		return
	f["pupil_lv"] = minf(float(cap), lv + randf_range(1.0, 2.5))
	if log_it:
		Friends.log_event(f, Lang.f("talk_pushed_themselves_training_power", {"pupil_lv": int(f["pupil_lv"])}))
