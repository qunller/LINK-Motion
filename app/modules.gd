extends RefCounted
const NAMES={1:"home",2:"rooms",3:"factory",5:"board"}
const TITLES={1:"两居室",2:"Music Game",3:"废弃工厂",5:"棋房"}
var root=""
var hashes={}
var active={}
var error=""
func setup(base):
	root=base.path_join("modules")
	if OS.has_feature("editor"):
		for i in NAMES: active[i]=true
	else:
		hashes=load("res://module_hashes.gd").FILES
		for i in NAMES:
			var path=path_for(i)
			active[i]=FileAccess.file_exists(path) and FileAccess.get_sha256(path)==hashes.get(i,"")

func path_for(i):
	return root.path_join(NAMES[i]+".link")

func toggle(i):
	error=""
	if not OS.has_feature("editor"):
		var path=path_for(i)
		var library=root.path_join("library")
		DirAccess.make_dir_recursive_absolute(library)
		var archive=library.path_join(path.get_file())
		var src=path if active[i] else archive
		if not FileAccess.file_exists(src) or FileAccess.get_sha256(src)!=hashes.get(i,"") or DirAccess.rename_absolute(src,archive if active[i] else path)!=OK:
			error="模块文件缺失、版本不符或目录不可写"
			return false
	active[i]=not active[i]
	return true

func create(i):
	if not active.get(i,false): return null
	if OS.has_feature("editor"):
		var folder="music" if i==2 else NAMES[i]
		return load("res://mods/%s/%s.gd" % [folder,NAMES[i]]).new()
	var bytes=FileAccess.get_file_as_bytes(path_for(i))
	var checksum=HashingContext.new()
	checksum.start(HashingContext.HASH_SHA256)
	checksum.update(bytes)
	if checksum.finish().hex_encode()!=hashes[i]: return null
	var script=GDScript.new()
	script.source_code=bytes.get_string_from_utf8()
	if script.reload()!=OK: return null
	return script.new()
