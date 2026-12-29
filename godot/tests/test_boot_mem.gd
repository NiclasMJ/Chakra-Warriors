extends Node
## Açılış bellek / süre ölçümü: adımları Game.boot_log yazar; sonda doku / tampon dökümü
var tex := {}   # Texture -> düğüm yolu
var seen := {}
var geo := {}


func _mat(m: Material, who: String) -> void:
	if m == null or seen.has(m):
		return
	seen[m] = true
	for p in m.get_property_list():
		if p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY or p["type"] == TYPE_NIL:
			var v = m.get(p["name"])
			for t in (v if v is Array else [v]):
				if t is Texture and not tex.has(t):
					tex[t] = who
	if m is ShaderMaterial and m.shader:
		for u in m.shader.get_shader_uniform_list():
			var v = m.get_shader_parameter(u["name"])
			if v is Texture and not tex.has(v):
				tex[v] = who
	_mat(m.next_pass, who)


func _ready() -> void:
	for i in 30:
		await get_tree().process_frame
	Game.boot_log("TEST: 30 kare sonra")
	print("DOKU %d MB TAMPON %d MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])
	for g in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var who := String(g.get_path())
		_mat(g.material_override, who)
		_mat(g.material_overlay, who)
		var me: Mesh = null
		if g is MeshInstance3D:
			me = g.mesh
			for i in g.get_surface_override_material_count():
				_mat(g.get_surface_override_material(i), who)
		elif g is MultiMeshInstance3D and g.multimesh:
			me = g.multimesh.mesh
		if me and not geo.has(me):
			geo[me] = who
			for i in me.get_surface_count():
				_mat(me.surface_get_material(i), who)
	var rows := []
	var tot := 0
	for t in tex:
		var b := 0
		if t is Texture2D and not t is ViewportTexture:
			var im: Image = t.get_image()
			b = im.get_data_size() if im else 0
		elif t is TextureLayered:
			var im2: Image = t.get_layer_data(0)
			b = (im2.get_data_size() if im2 else 0) * t.get_layers()
		tot += b
		rows.append([b, t.resource_path, str(t), tex[t]])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	var dirs := {}
	for r in rows:
		var d := String(r[1]).get_base_dir()
		var e: Array = dirs.get(d, [0, 0])
		dirs[d] = [e[0] + r[0], e[1] + 1]
	print("SAHNE DOKU %d MB, %d adet, %d mesh" % [tot / 1048576, rows.size(), geo.size()])
	var ks := dirs.keys()
	ks.sort_custom(func(a, b): return dirs[a][0] > dirs[b][0])
	for d in ks.slice(0, 20):
		print("KLASOR %.1f MB %d adet %s" % [dirs[d][0] / 1048576.0, dirs[d][1], d])
	for r in rows.slice(0, 30):
		print("T %.1f MB %s | %s | %s" % [r[0] / 1048576.0, r[1], r[2], r[3]])
	get_tree().quit()
