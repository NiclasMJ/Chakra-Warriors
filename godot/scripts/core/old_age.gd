extends RefCounted
## Oyuncu dışındakilerin yaşlılıktan ölümü (2026-12-31 kullanıcı: "adı olan ninjalar, dostlar ve aile de yaşlılıktan ölsün").
## Ömür oyuncununkiyle aynı: kişiye göre 76-92 yıl (Aging.lifespan). Klan üyeleri ClanFolk, köylüler WorldFolk'ta ayrı işler.
## Doğal ölümde kan davası, yasla kaçış ve acıyla uyanan göz yoktur (kişide "natural" işareti).
## WorldPeople.world_tick çağırır: normal oyunda ve zaman atlamada aynı.
## Yanındaki / sahnedeki kişi gözünün önünde ölmez, sen ayrılınca olur; atlamada sahne durduğu için bu beklenmez.

const AGELESS_PATHS := ["jashin", "kakuzu"]   # kanon: Hidan ölmez, Kakuzu çaldığı kalplerle yaşar
const WHY := "$clans_died_old_age$"


## Kişinin öleceği yaş. Bu kural gelmeden önce ömrünü çoktan aşmış biri birkaç yıla yayılarak ölür (hepsi aynı gün değil)
static func life_of(d: Dictionary) -> float:
	if not d.has("life"):
		var sd := String(d.get("id", "")) + String(d.get("name", "?"))
		var y := Aging.person_years(d)
		var life := 76.0 + Aging._h(sd, 11) * 16.0
		if y > life - 0.25:
			life = y + 0.5 + Aging._h(sd, 12) * 4.0
		d["life"] = life
	return float(d["life"])


static func ageless(p: Dictionary) -> bool:
	if String(p.get("path", "")) in AGELESS_PATHS or "fushi_tensei" in p.get("jutsu", []):
		return true
	if WorldAkatsuki.lider_mi(p):
		return true   # Akatsuki'nin lideri kendiliğinden ölmez (WorldPeople._die): onu oyuncu yener
	return WorldJubi.stage() == "tree" and String(WorldJubi.D()["by"]) == String(p.get("id", "-"))   # On Kuyruk'un jinchūrikisi


static func tick() -> void:
	if Game.profile.is_empty():
		return
	var skip: bool = LazyFx.g("TimeSkip").running()
	for id in WorldPeople.all().keys():
		var p: Dictionary = WorldPeople.all()[id]
		if not WorldPeople.alive(p) or p.get("missing", false) or p.has("run") or ageless(p):
			continue   # kayıp / hapiste / görevde: önce kaderi belli olsun
		if Aging.person_years(p) >= life_of(p) and (skip or not _seen_person(String(id))):
			_person(p)
	var fs: Dictionary = LazyFx.g("Friends").all()
	for id in fs.keys():
		var f: Dictionary = fs[id]
		if String(f.get("status", "")) == "öldü" or f.get("abducted", false):
			continue
		var w: Dictionary = WorldPeople.get_p(String(f.get("wid", "")))
		if not w.is_empty() and WorldPeople.alive(w):
			continue   # dünya kaydı olan tanıdık: ölümü oradan gelir
		if Aging.person_years(f) >= life_of(f) and (skip or not LazyFx.g("Friends")._on_stage(String(id))):
			_friend(String(id), f)


static func _seen_person(id: String) -> bool:
	var on = WorldPeople._active.get(id)
	var n = on.get_ref() if on is WeakRef else null
	if n != null and is_instance_valid(n) and not n.is_queued_for_deletion():
		return true
	var fid: String = WorldDay.friend_of(id)
	return WorldDay.staged(id) != null or (fid != "" and LazyFx.g("Friends")._on_stage(fid))


static func _person(p: Dictionary) -> void:
	var age := int(Aging.person_years(p))
	var bg: Dictionary = WorldPeople.bingo_of(p)
	var known: bool = int(p.get("rank", 0)) >= 3 or not bg.is_empty() or WorldAkatsuki.is_member(p) or WorldAmbition.beast_of(p) != ""
	var fid: String = WorldDay.friend_of(String(p["id"]))
	p["natural"] = true
	WorldPeople._die(p, WHY)   # Kage ise halef seçilir, tanıdığınsa haberi gelir
	if not bg.is_empty():
		bg["status"] = "dead"
		bg["tracked"] = false
	WorldAmbition.cleanup()   # içindeki / emrindeki canavar serbest kalır
	if known and fid == "":
		LazyFx.g("WorldNews").headline(Lang.f("world_old_age_news", {"who": Lang.who(p), "n": age}), Color(0.8, 0.82, 0.9))
	if fid != "":
		_widowed(fid)


static func _friend(id: String, f: Dictionary) -> void:
	var bid := String(f.get("beast", ""))
	f.erase("beast")
	f["natural"] = true
	LazyFx.g("KinDrama").died_far(id, WHY)
	if bid != "" and String((TailedBeasts.host_of(bid) as Dictionary).get("friend", "")) == id:
		LazyFx.g("BeastTransfer")._mark_dead_name(TailedBeasts.host_of(bid))
		TailedBeasts.set_released(bid)
		TailedBeasts._news("$beasts_rumour$", Lang.f("world_died_inside_them_broke_free", {"who": String(f["name"]), "bname": TailedBeasts._bname(bid)}))
	_widowed(id)
	var vid := String(f.get("kage", ""))
	f.erase("kage")
	if vid != "" and String(Kage.reign(vid).get("friend", "")) == id:
		Kage.succeed(vid, WHY)


static func _widowed(fid: String) -> void:
	if fid == LazyFx.g("Friends").spouse_id():
		Game.profile["baby_due"] = 0.0
		Game.profile["birth_wait"] = 0.0
