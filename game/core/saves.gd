extends RefCounted
## Device-local board checkpoints. Never serialize a Node, a Room or a network
## credential. A slot alternates between two generations so an interrupted
## write cannot overwrite the last readable copy. The digest detects damage.
const C=preload("res://core/config.gd")
const Match=preload("res://core/match.gd")
const SLOTS=["auto","manual"]
const Checkpoint=preload("res://core/checkpoint.gd")
const FORMAT=2
const LIMIT=262144
const DURING_ARENA=6.0
const PRIVATE_FIELDS=["sealed","seated","deck","finales","last_finale","oldest_finale","duel_counts",
	"partners","cont","decisive_at","previous_deck","orientations","venues"]
const PHASES=Checkpoint.PHASES
var folder=""
var slots={}
var serials={}
var damage={}
var failure=""
var last_game=-1
var last_epoch=-1
var last_timer=0.0
var last_tickets=-1
var suppressed=false
var replaced=[]
var covered=[]

func setup(path: String="user://") -> void:
	folder=path
	for id in SLOTS: read(id)

func has_entries() -> bool:
	return not slots.is_empty() or not damage.is_empty()

func initial_focus() -> String:
	for id in SLOTS:
		if slots.has(id):return "read_"+id
	return "back"

static func eligible(room) -> bool:
	return room.mode=="couch" and room.game!=null and room.state.get("practice")==-1 and not room.state.get("lesson",false)

static func _hash(data: PackedByteArray) -> PackedByteArray:
	var h=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish()

func _path(id: String,serial: int) -> String:
	return folder.path_join("bullion-%s-%d.sav"%[id,serial%2])

static func _valid(entry: Dictionary) -> bool:
	if entry.get("format")!=FORMAT or not entry.get("serial") is int or entry.serial<1:
		return false
	if entry.get("cleared")==true: return true
	if not entry.get("paired_draw",false) is bool:return false
	if not entry.get("state") is Dictionary or not entry.get("locals") is Array or not entry.get("devices") is Array: return false
	if not entry.get("seed") is int or not entry.get("rng") is int or not entry.get("when") is String: return false
	var s=entry.state
	if s.get("practice")!=-1 or s.get("phase") not in PHASES or s.get("lesson",false) or not Checkpoint.header(s):return false
	var count=s.seats.size()
	if entry.locals.size()<1 or entry.locals.size()>mini(C.MAX_LOCAL,count) or entry.devices.size()!=entry.locals.size():return false
	var seen=[]
	for i in entry.locals:
		if not i is int or i<0 or i>=count or i in seen:return false
		seen.append(i)
	for device in entry.devices:
		if not device is int or device< -2 or entry.devices.count(device)!=1:return false
	if not entry.get("private") is Dictionary: return false
	var blank=Match.new()
	for field in PRIVATE_FIELDS:
		if typeof(entry.private.get(field))!=typeof(blank.get(field)):return false
	return Checkpoint.board(s,entry.private)

func _load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<48 or file.get_length()>LIMIT: return {}
	var tag=file.get_buffer(32)
	var raw=file.get_buffer(file.get_length()-32)
	file.close()
	if tag!=_hash(raw):return {}
	var value=bytes_to_var(raw)
	if not value is Dictionary or not _valid(value):return {}
	return value

func read(id: String) -> Dictionary:
	if folder.is_empty() or id not in SLOTS:return {}
	var latest={}
	damage.erase(id)
	for generation in 2:
		var path=_path(id,generation)
		var record=_load_file(path)
		if record.is_empty() and FileAccess.file_exists(path):
			damage[id]=true
		if record.get("serial",0)>latest.get("serial",0):
			latest=record
	serials[id]=latest.get("serial",0)
	if latest.is_empty() or latest.get("cleared",false):
		slots.erase(id)
		return {}
	var s=latest.state
	slots[id]={"when":latest.when,"round":s.round,"rounds":s.rounds,"count":s.seats.size(),
		"locals":latest.locals.size(),"duo":s.duo,"phase":s.phase,"skill":s.skill,
		"game":s.contest.get("game",-1) if s.phase in ["countdown","live","brief","result","bet"] else -1}
	return latest

func _write(id: String,entry: Dictionary) -> bool:
	if folder.is_empty() or id not in SLOTS: return false
	failure="Could not save. Check free space and storage access."
	entry.format=FORMAT
	entry.serial=serials.get(id,0)+1
	if not _valid(entry):
		failure="Could not verify match data. Kept the previous save."
		return false
	var raw=var_to_bytes(entry)
	if raw.size()+32>LIMIT: return false
	var file=FileAccess.open(_path(id,entry.serial),FileAccess.WRITE)
	if not file: return false
	file.store_buffer(_hash(raw))
	file.store_buffer(raw)
	file.flush()
	file.close()
	read(id)
	if serials[id]!=entry.serial:return false
	failure=""
	return true

func save(id: String,room,devices: Array) -> bool:
	if not eligible(room) or room.state.phase=="finish": return false
	var data={"locals":room.seats,"devices":devices,"state":room.state,
		"paired_draw":room.game.balanced_turns,
		"seed":room.game.rng.seed,"rng":room.game.rng.state,"private":{},"untimed":room.waits_for_players(),
		"when":Time.get_datetime_string_from_system(false,true)}
	for field in PRIVATE_FIELDS: data.private[field]=room.game.get(field)
	return _write(id,data)

func erase(id: String) -> bool:
	if not _write(id,{"cleared":true}):return false
	# The tombstone is already verified. Retire the other generation so a
	# deleted match can never reappear as a fallback if the disk is damaged.
	var old=_path(id,serials[id]-1)
	if FileAccess.file_exists(old):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(old))
	damage.erase(id)
	return true

func observe(room,devices: Array,force: bool=false) -> bool:
	if folder.is_empty() or suppressed or not eligible(room): return true
	var s=room.state
	var answers=room.snapshot_count()
	var changed=room.game_number!=last_game or last_epoch!=s.epoch or last_tickets!=answers
	if not changed and not force and (s.phase!="live" or last_timer-s.timer<DURING_ARENA):return true
	last_game=room.game_number
	last_epoch=s.epoch
	last_timer=s.timer
	last_tickets=answers
	if s.phase=="finish":
		return erase("auto") if slots.has("auto") else true
	return save("auto",room,devices)

func restore(id: String,room,available: Array) -> Array:
	covered.clear()
	replaced.clear()
	if room.mode!="off" or available.is_empty():return []
	var data=read(id)
	if data.is_empty():return []
	var s=data.state
	# Reserve working inputs before assigning spares. If P1's pad has
	# gone missing, P2 and P3 should still own their original keyboards.
	var people=[]
	var devices=[]
	var free=available.filter(func(n):return n not in data.devices)
	for i in data.locals.size():
		var seat=data.locals[i]
		var original=data.devices[i]
		if original in available:
			devices.append(original)
		elif not free.is_empty():
			devices.append(free.pop_front())
			replaced.append(seat)
		else:
			covered.append(seat)
			continue
		people.append(seat)
	if not room.open(s.seats.size(),people.size(),s.duo,s.rounds,-1,false,C.NET_PORT,s.skill):return []
	if not room.assign_couch(people):
		room.stop()
		return []
	for i in s.seats.size():
		room.lobby.players[i].face=s.seats[i].face
	room.game_number+=1
	room.game=Match.new()
	room.game.decision_seconds=room.local_seconds
	room.game.s=s
	room.game.balanced_turns=data.get("paired_draw",false)
	room.game.rng.seed=data.seed
	room.game.rng.state=data.rng
	for field in PRIVATE_FIELDS:room.game.set(field,data.private[field])
	# Preserve the simulation's seat order. Only players whose controller
	# cannot be replaced are absent from the restored human roster.
	if not covered.is_empty():room.game.seated=room.game.seated.filter(func(i):return i in people)
	room.state=s
	# A decision saved while waiting can have a single simulation tick
	# remaining. Give it a full window when restoring into timed play.
	if data.get("untimed")==true and not room.untimed:
		if s.phase in C.DECISION_PHASES:s.duration=float(room.local_seconds)
		s.timer=s.duration
	return devices
