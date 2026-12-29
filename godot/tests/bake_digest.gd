extends SceneTree
## Pişmiş köylerin İÇERİK özeti (dosya baytları değil: kaynak kimlikleri ve otomatik düğüm adları her pişirmede değişir).
## BD_LIST: satır başına "<scn yolu>|<çıktı yolu>"; her çıktı satırı "<özet> <düğüm yolu> <sınıf>" ve .dat bölümleri.
var _memo := {}


func _initialize() -> void:
	for l in FileAccess.get_file_as_string(OS.get_environment("BD_LIST")).split("\n", false):
		var p := l.strip_edges().split("|")
		var t0 := Time.get_ticks_msec()
		_one(p[0], p[1])
		print("BD %s %d ms" % [p[0].get_file(), Time.get_ticks_msec() - t0])
	print("BD bitti")
	quit()


func _one(sp: String, out: String) -> void:
	_memo.clear()
	var ps = ResourceLoader.load(sp, "", ResourceLoader.CACHE_MODE_IGNORE)
	var root: Node = ps.instantiate()
	var rows := PackedStringArray()
	_node(root, "", rows)
	var data = FileAccess.open(sp.get_basename() + ".dat", FileAccess.READ).get_var()
	for k in data:
		rows.append("%s dat/%s" % [_v(data[k]).md5_text() if OS.get_environment("BD_DETAY") == "" else _v(data[k]).replace("\n", " "), k])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(rows))
	f.close()
	root.free()


func _ix(n: Node) -> String:
	var s := ""
	while n != null and n.get_parent() != null:
		s = "/%d%s" % [n.get_index(), s]
		n = n.get_parent()
	return s


func _nm(n: String) -> String:
	return "@" if n.begins_with("@") or n.begins_with("_") and n.contains("@") else n


func _node(n: Node, path: String, rows: PackedStringArray) -> void:
	path += "/" + _nm(String(n.name))
	var det := OS.get_environment("BD_DETAY") != ""
	var acc := PackedStringArray()
	for p in n.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE) or p["name"] in ["name", "owner", "scene_file_path", "unique_name_in_owner"]:
			continue
		var val = n.get(p["name"])
		if val is NodePath:
			val = _ix(n.get_node_or_null(val)) if not val.is_empty() else ""   # otomatik adlar değişir: hedefin ağaçtaki sırası
		acc.append("%s=%s" % [p["name"], _v(val).md5_text() if not det else _v(val).left(6000).replace("\n", " ")])
	var g: Array = n.get_groups()
	g.sort()
	rows.append("%s %s %s" % ["|".join(acc) if det else (("|".join(acc)) + str(g)).md5_text(), path, n.get_class()])
	for c in n.get_children():
		_node(c, path, rows)


func _v(x) -> String:
	match typeof(x):
		TYPE_OBJECT:
			if x == null:
				return "null"
			if not x is Resource:
				return x.get_class()
			if x.resource_path.begins_with("res://") and not x.resource_path.contains("::"):
				return x.resource_path
			var id: int = x.get_instance_id()
			if not _memo.has(id):
				_memo[id] = "döngü"
				var acc := PackedStringArray([x.get_class()])
				for p in x.get_property_list():
					if int(p["usage"]) & PROPERTY_USAGE_STORAGE and not p["name"] in ["resource_path", "resource_name", "resource_scene_unique_id", "resource_local_to_scene"]:
						acc.append("%s=%s" % [p["name"], _v(x.get(p["name"]))])
				_memo[id] = x.get_class() + ":" + "|".join(acc).md5_text()
				if OS.get_environment("BD_DETAY") != "" and (x is MultiMesh or x is ArrayMesh or x is Material):
					_memo[id] = "MM<" + "~".join(acc).replace("\n", " ") + ">"
			return _memo[id]
		TYPE_ARRAY:
			var acc := PackedStringArray()
			for e in x:
				acc.append(_v(e))
			return "[" + ",".join(acc) + "]"
		TYPE_DICTIONARY:
			var acc := PackedStringArray()
			for k in x:
				acc.append(_v(k) + ":" + _v(x[k]))
			acc.sort()
			return "{" + ",".join(acc) + "}"
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_COLOR_ARRAY:
			return "p" + var_to_bytes(x).hex_encode().md5_text() if x.size() < 64 else "P%d:%s" % [x.size(), _md(var_to_bytes(x))]
	return var_to_str(x)


func _md(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish().hex_encode()
