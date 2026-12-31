extends RefCounted
## Uzaktaki kişinin sade ağı (2026-12-30, zayıf ekran kartları): kişi başına ~75 bin üçgen uzaklıkla hiç azalmıyordu.
## Ağır parçanın (set kıyafeti, saç, gövde, kumaş) sade kopyası arka planda bir kez hesaplanır, kaynağın "_far" bilgisinde durur.
## Değişim YALNIZ çizicide yapılır (instance_set_base): mi.mesh hep özgün ağdır, geometri okuyan jutsu / kuşam kodu etkilenmez.
const MeshArr = preload("res://scripts/core/mesh_arr.gd")
const MIN_TRI := 2500        # bundan hafif parça olduğu gibi kalır
const ERR := 0.02            # izin verilen biçim hatası (m): 14 m'de yarım çözünürlükte 1 pikselin altı
const KEEP := 0.75           # en az %25 kazandırmıyorsa kopya tutulmaz

static var _q: Array = []        # sırada bekleyen kaynak ağlar (zayıf başvuru)
static var _job := -1
static var _job_mesh: ArrayMesh = null
static var _job_out: Array = []


## Kaynağın dizileri elde mi (ekran kartından geri okuma takılma yapar: elde yoksa o ağ sadeleştirilmez)
static func _src(m: ArrayMesh) -> Array:
	var a: Array = m.get_meta("_far_src") if m.has_meta("_far_src") else (m.get_meta("_arr") if m.has_meta("_arr") else [])
	if a.size() != m.get_surface_count():
		return []
	for e in a:
		if not (e is Array) or (e as Array).is_empty() or e[Mesh.ARRAY_INDEX] == null:
			return []
	return a


## Sade ağ: hazırsa döner; değilse sıraya alır ve null döner. Uygun olmayan ağda "_far" = false kalır.
static func get_far(m: Mesh) -> ArrayMesh:
	if not (m is ArrayMesh):
		return null
	if m.has_meta("_far"):
		var f = m.get_meta("_far")
		return f if f is ArrayMesh else null
	var n := 0
	for si in m.get_surface_count():
		n += m.surface_get_array_index_len(si)
	if n < MIN_TRI * 3 or m.get_blend_shape_count() > 0:   # konuşan yüz: ağız şekli gerekir
		m.set_meta("_far", false)
		return null
	if _src(m).is_empty():
		return null   # verisi sonradan iliştirilebilir (kıyafet dolgusu)
	m.set_meta("_far", 0)   # sırada
	_q.append(weakref(m))
	return null


## Ana iş parçacığı, her kare: biten işi tak, sıradakini başlat (aynı anda tek iş)
static func pump() -> void:
	if _job >= 0:
		if not WorkerThreadPool.is_task_completed(_job):
			return
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
		var src := _job_mesh
		_job_mesh = null
		var out := _job_out
		_job_out = []
		var far: Variant = false
		if not out.is_empty():
			var am := ArrayMesh.new()
			for si in out.size():
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out[si][0], [], {}, out[si][1])
				am.surface_set_material(si, src.surface_get_material(si))
			am.custom_aabb = src.custom_aabb
			far = am
		src.set_meta("_far", far)
		if src.has_meta("_far_src"):
			src.remove_meta("_far_src")
		return   # yükleme ile yeni iş aynı kareye binmesin
	while not _q.is_empty():
		var m = (_q.pop_front() as WeakRef).get_ref()
		if m == null:
			continue
		var fl := []
		var cmask := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		for c in 4:
			cmask |= Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
		for si in m.get_surface_count():
			fl.append(int(m.surface_get_format(si)) & cmask)
		_job_mesh = m
		_job = WorkerThreadPool.add_task(_run.bind(_src(m), fl), false, "far_mesh")
		return


## Arka plan: sade dizin + yalnız kullanılan köşeler. Kaynak diziler yalnız okunur.
static func _run(src: Array, fl: Array) -> void:
	var out := []
	var n0 := 0
	var n1 := 0
	for si in src.size():
		var a: Array = src[si]
		var full: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var g := []
		g.resize(Mesh.ARRAY_MAX)
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
			g[k] = a[k]
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, g)
		im.generate_lods(60.0, 25.0, [])
		var best := full
		for l in im.get_surface_lod_count(0):
			if im.get_surface_lod_size(0, l) <= ERR:
				var ix := im.get_surface_lod_indices(0, l)
				if ix.size() >= 3 and ix.size() < best.size():
					best = ix
		if best.size() > full.size() * 0.5:
			var cl := _cluster(a[Mesh.ARRAY_VERTEX], full)
			if cl.size() >= 3 and cl.size() < best.size():
				best = cl
		n0 += full.size()
		n1 += best.size()
		out.append([_compact(a, best), fl[si]])
	_job_out = out if n1 < n0 * KEEP else []


## Saç gibi çok sayıda ayrı ince tutam: motorun sadeleştirmesi tutamları bozmadan ilerleyemiyor. Her tutamın kendi içinde
## CELL boyutlu küpe düşen köşeler tek köşede toplanır (tutamlar birbirine karışmaz), çöken üçgenler atılır.
const CELL := 0.02
static func _cluster(v: PackedVector3Array, ix: PackedInt32Array) -> PackedInt32Array:
	var par := PackedInt32Array()
	par.resize(v.size())
	for i in v.size():
		par[i] = i
	for t in range(0, ix.size(), 3):
		var r := PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]])
		for k in 3:
			var x := r[k]
			while par[x] != x:
				par[x] = par[par[x]]
				x = par[x]
			r[k] = x
		par[r[1]] = r[0]
		par[r[2]] = r[0]
	var cell := {}
	var rep := PackedInt32Array()
	rep.resize(v.size())
	for i in v.size():
		var x := i
		while par[x] != x:
			x = par[x]
		var k := Vector4i(x, floori(v[i].x / CELL), floori(v[i].y / CELL), floori(v[i].z / CELL))
		if not cell.has(k):
			cell[k] = i
		rep[i] = cell[k]
	var out := PackedInt32Array()
	var had := {}
	for t in range(0, ix.size(), 3):
		var a := rep[ix[t]]
		var b := rep[ix[t + 1]]
		var c := rep[ix[t + 2]]
		if a == b or b == c or a == c:
			continue
		var lo := mini(a, mini(b, c))   # aynı yönlü çift üçgen bir kez
		var key := Vector3i(a, b, c) if lo == a else (Vector3i(b, c, a) if lo == b else Vector3i(c, a, b))
		if had.has(key):
			continue
		had[key] = true
		out.append(a); out.append(b); out.append(c)
	return out


static func _compact(a: Array, ix: PackedInt32Array) -> Array:
	var nv: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var map := PackedInt32Array()
	map.resize(nv)
	map.fill(-1)
	var use := PackedInt32Array()
	var ni := PackedInt32Array()
	ni.resize(ix.size())
	for i in ix.size():
		var v := ix[i]
		if map[v] < 0:
			map[v] = use.size()
			use.append(v)
		ni[i] = map[v]
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if k == Mesh.ARRAY_INDEX or a[k] == null:
			continue
		var s = a[k]
		var per: int = s.size() / nv
		if per <= 0:
			continue
		var d = s.duplicate()
		d.resize(use.size() * per)
		var w := 0
		for v in use:
			for j in per:
				d[w] = s[v * per + j]
				w += 1
		o[k] = d
	o[Mesh.ARRAY_INDEX] = ni
	return o


## Kişinin parçalarını sade / özgün ağa çevir (ana iş parçacığı). true: bekleyen parça kalmadı.
static func swap(model: Node, on: bool) -> bool:
	var done := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = mi.mesh
		if not on:
			if mi.has_meta("_far_on"):
				mi.remove_meta("_far_on")
				if m != null:
					RenderingServer.instance_set_base(mi.get_instance(), m.get_rid())
					_mats(mi, m)
			continue
		if m == null or not (m is ArrayMesh):
			continue
		var f := get_far(m)
		if f == null:
			if m.has_meta("_far") and m.get_meta("_far") is int:
				done = false
			continue
		if mi.has_meta("_far_on") and mi.get_meta("_far_on") == m.get_instance_id():
			continue
		RenderingServer.instance_set_base(mi.get_instance(), f.get_rid())
		_mats(mi, m)
		mi.set_meta("_far_on", m.get_instance_id())
	return done


## Ağ değişince çizici yüzey malzemelerini unutur: kişiye özel renkler yeniden yazılır
static func _mats(mi: MeshInstance3D, m: Mesh) -> void:
	for si in m.get_surface_count():
		var o := mi.get_surface_override_material(si)
		if o != null:
			RenderingServer.instance_set_surface_override_material(mi.get_instance(), si, o.get_rid())
