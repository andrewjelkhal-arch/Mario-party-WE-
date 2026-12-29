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
const PHASES=["sale","hammer","notice","roll","move","buy","upgrade","rent","market","owner","bet","brief","countdown","live","result"]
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
	if not entry.get("state") is Dictionary or not entry.get("locals") is Array or not entry.get("devices") is Array: return false
	if not entry.get("seed") is int or not entry.get("rng") is int or not entry.get("when") is String: return false
	var s=entry.state
	if s.get("practice")!=-1 or s.get("phase") not in PHASES or s.get("lesson",false):return false
	for field in ["seats","accounts","lots","bets","overflow","log","round_order"]:
		if not s.get(field) is Array:return false
	for field in ["arena","contest","settlement","contract","desk"]:
		if not s.get(field) is Dictionary:return false
	for field in ["round","rounds","skill","turn","epoch","actor","number"]:
		if not s.get(field) is int:return false
	if not s.get("timer") is float or not is_finite(s.timer) or not s.get("duo") is bool:return false
	var count=s.seats.size()
	if not C.allowed(count,s.duo) or not C.rounds_valid(s.rounds) or s.round<1 or s.round>s.rounds:return false
	if s.skill<0 or s.skill>=C.DIFFICULTY.size() or s.turn<0 or s.turn>=count or s.actor< -1 or s.actor>=count:return false
	if s.accounts.size()!=(count/2 if s.duo else count) or s.lots.size()!=C.SPACES:return false
	if entry.locals.size()<1 or entry.locals.size()>mini(C.MAX_LOCAL,count) or entry.devices.size()!=entry.locals.size():return false
	var seen=[]
	for i in entry.locals:
		if not i is int or i<0 or i>=count or i in seen:return false
		seen.append(i)
	for device in entry.devices:
		if not device is int or device< -2 or entry.devices.count(device)!=1:return false
	for i in count:
		var seat=s.seats[i]
		if not seat is Dictionary or not seat.get("face") is int or seat.face<0 or seat.face>=C.MAX_PLAYERS:return false
		if seat.get("team")!=(i/2 if s.duo else i):return false
	for lot in s.lots:
		if not lot is Dictionary or not lot.get("owner") is int or lot.owner< -1 or lot.owner>=count:return false
		if not lot.get("level") is int or lot.level<0 or lot.level>C.MAX_LEVEL:return false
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
		"seed":room.game.rng.seed,"rng":room.game.rng.state,"private":{},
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
	room.game.s=s
	room.game.rng.seed=data.seed
	room.game.rng.state=data.rng
	for field in PRIVATE_FIELDS:room.game.set(field,data.private[field])
	room.state=s
	return devices
