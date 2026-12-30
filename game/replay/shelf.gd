extends RefCounted
## Eight explicit keeps per local profile. Never evict a replay to make
## room. On disk, never trust a path, a scene tree or an object from a file.
const Clip=preload("res://replay/clip.gd")
const LIMIT=8
const HEADER=32
const FOLDER="kept-plays"
var folder=""
var entries=[]
var broken={}
var failure=""

func setup(root: String="user://") -> void:
	folder=ProjectSettings.globalize_path(root.path_join(FOLDER))
	entries=[]
	_refresh()

func _path(slot: int) -> String:
	return folder.path_join("replay-%d.cpr"%[slot+1])

static func _hash(data: PackedByteArray) -> PackedByteArray:
	var h=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish()

static func _read(path: String) -> Dictionary:
	var f=FileAccess.open(path,FileAccess.READ)
	if not f:return {}
	var size=f.get_length()
	if size<=HEADER or size>Clip.MAX_BYTES+HEADER:return {}
	var key=f.get_buffer(HEADER)
	var body=f.get_buffer(size-HEADER)
	f.close()
	if body.size()!=size-HEADER or key!=_hash(body):return {}
	var item=bytes_to_var(body)
	if not item is Array or item.size()!=2 or not item[0] is int or item[0]<1 or item[0]>=1<<60:return {}
	var clip=Clip.decode(item[1])
	if clip.is_empty():return {}
	return {"stamp":item[0],"clip":clip,"key":key}

func _refresh() -> void:
	var old=entries
	entries=[]
	broken={}
	for slot in LIMIT:
		var path=_path(slot)
		if not FileAccess.file_exists(path):continue
		var item=_read(path)
		if item.is_empty():
			broken[slot]=true
			continue
		item.slot=slot
		for prior in old:
			if item.key==prior.key:item.clip=prior.clip
		entries.append(item)
	entries.sort_custom(func(a,b):return a.stamp>b.stamp)

func _entry(clip: Dictionary) -> Dictionary:
	for e in entries:
		if is_same(e.clip,clip):return e
	return {}

func has(clip: Dictionary) -> bool:
	return not _entry(clip).is_empty()

func library(recent: Array) -> Array:
	var all=recent.duplicate()
	for entry in entries:
		if not recent.any(func(clip):return is_same(entry.clip,clip)):
			all.append(entry.clip)
	return all

func _fail(reason: String) -> bool:
	failure=reason
	return false

func keep(clip: Dictionary) -> bool:
	failure=""
	if folder.is_empty():return _fail("Local replay storage is unavailable.")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return _fail("Could not create the replays folder.")
	_refresh()
	if has(clip):return true
	if entries.size()>=LIMIT:return _fail("All 8 slots are full. Remove a kept replay to free a slot.")
	var slot=-1
	for index in LIMIT:
		if not FileAccess.file_exists(_path(index)):
			slot=index
			break
	if slot<0:return _fail("An unreadable file occupies the last slot. Existing files were left alone.")
	var stamp=int(Time.get_unix_time_from_system()*1000.0)
	if not entries.is_empty():stamp=maxi(stamp,entries[0].stamp+1)
	var raw=var_to_bytes([stamp,Clip.record(clip)])
	if raw.is_empty() or raw.size()>Clip.MAX_BYTES:return _fail("This clip is too large to keep.")
	var path=_path(slot)
	var temp=path+"."+Crypto.new().generate_random_bytes(8).hex_encode()+".tmp"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if not f:return _fail("Could not write to the replays folder.")
	var key=_hash(raw)
	f.store_buffer(key)
	f.store_buffer(raw)
	f.close()
	# Check length, integrity and playability before we publish a new file.
	var check=_read(temp)
	if check.is_empty() or check.key!=key or FileAccess.file_exists(path) or DirAccess.rename_absolute(temp,path)!=OK:
		DirAccess.remove_absolute(temp)
		return _fail("Could not save this replay. Check space and try again.")
	entries.push_front({"slot":slot,"stamp":stamp,"clip":clip,"key":key})
	return true

func forget(clip: Dictionary) -> bool:
	failure=""
	var e=_entry(clip)
	if folder.is_empty() or e.is_empty():return _fail("This replay is no longer in local storage.")
	var path=_path(e.slot)
	var check=_read(path)
	if check.is_empty() or check.key!=e.key:
		_refresh()
		return _fail("Local files changed. No replays were removed.")
	if DirAccess.remove_absolute(path)!=OK:return _fail("Could not remove this replay.")
	entries.erase(e)
	return true
