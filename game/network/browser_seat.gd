extends RefCounted
## A short-lived receipt for this tab only. The authority decides whether
## these seats are still reserved. No snapshot, scores or wallet data here.
const C=preload("res://core/config.gd")
const REFRESH=3.0
var loading=false
var marks=[]
var next_save=0.0
var live=false
var previous=0

func clear(bridge) -> void:
	if bridge and (live or loading):bridge.forgetSeat()
	marks=[]
	loading=false
	live=false
	next_save=0.0
	previous=0

static func inputs(entry: Dictionary) -> Array:
	var found=[]
	if entry.get("protocol")!=C.PROTOCOL or not entry.get("token") is String: return []
	if entry.token.length()!=48 or not entry.token.is_valid_hex_number(false): return []
	var pads=entry.get("pads")
	if not pads is Array or pads.size()<1 or pads.size()>C.MAX_LOCAL:return []
	for n in pads:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n!=int(n) or n< -2 or n>1024 or int(n) in found: return []
		found.append(int(n))
	return found

func recall(bridge,room) -> Array:
	var raw=str(bridge.restoreSeat())
	if raw.is_empty() or raw.length()>2048:return []
	var parser=JSON.new()
	if parser.parse(raw)!=OK or not parser.data is Dictionary:return []
	var entry=parser.data
	var pads=inputs(entry)
	if pads.is_empty() or not room.resume_web(bridge.origin,entry.token,pads.size()):
		bridge.forgetSeat()
		return []
	if entry.get("marks") is Array: marks=entry.marks.slice(0,C.MAX_PLAYERS)
	loading=true
	return pads

static func _flags(room) -> Array:
	var out=[]
	for i in room.lobby.count:
		var row=room.lobby.players[i]
		if row.group==0: continue
		var mask=int(room.table.muted.has(i))+2*int(room.table.blocked.has(i))+4*int(room.table.sent.has(i))
		if mask>0: out.append([row.stamp,row.slot,mask])
	return out

func _restore_flags(room) -> void:
	for entry in marks:
		if not entry is Array or entry.size()!=3 or not (entry[2] is float or entry[2] is int): continue
		for i in room.lobby.count:
			var row=room.lobby.players[i]
			if row.group==0 or entry[0]!=row.stamp or entry[1]!=row.slot:continue
			var mask=int(entry[2])
			if mask&1: room.table.muted[i]=true
			if mask&2: room.table.blocked[i]=true
			if mask&4: room.table.sent[i]=true
			if mask&3: room.table.bubbles.erase(i)
	marks=[]

func remember(bridge,room,devices: Array,dt: float) -> void:
	if not bridge:return
	if room.mode!="client" or room.endpoint.is_empty():
		clear(bridge)
		return
	if not room.connected or room.lobby.is_empty() or room.token.is_empty():return
	if loading:
		_restore_flags(room)
		loading=false
	next_save-=dt
	var identity=hash([room.lobby_version,devices,room.table.blocked,room.table.muted,room.table.sent])
	if next_save>0 and previous==identity:return
	previous=identity
	next_save=REFRESH
	live=true
	bridge.keepSeat(JSON.stringify({"protocol":C.PROTOCOL,"token":room.token,"pads":devices,"marks":_flags(room)}))
