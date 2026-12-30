extends RefCounted
## Shared by the lobby editor and the room authority. Settings can be changed
## while guests are present. Neither a local nor a reserved seat can be evicted.
const C=preload("res://core/config.gd")
const FIELDS=["count","duo","rounds","skill","practice","twist","special","clock"]

static func current(lobby: Dictionary) -> Dictionary:
	var copy={}
	for key in FIELDS:
		if key=="clock" and not lobby.has(key):continue
		copy[key]=lobby[key]
	return copy

static func minimum(lobby: Dictionary, duo: bool) -> int:
	var n=0
	for player in lobby.players:
		if player.group!=0:n+=1
	return maxi(C.MIN_DUO,n+n%2) if duo else maxi(C.MIN_PLAYERS,n)

static func valid(lobby: Dictionary,proposal: Dictionary) -> bool:
	# Protocol 20 rooms from before the timer update have no clock field.
	var has_clock=lobby.has("clock") and proposal.has("clock")
	if proposal.size()!=(FIELDS.size() if has_clock else FIELDS.size()-1):return false
	for key in FIELDS:
		if key=="clock" and not has_clock:continue
		if not proposal.has(key) or typeof(proposal[key])!=typeof(lobby[key]):return false
	if has_clock and (not proposal.clock is int or (proposal.clock!=0 and proposal.clock not in C.DECISION_TIMES)):return false
	if not C.allowed(proposal.count,proposal.duo) or proposal.count<minimum(lobby,proposal.duo):return false
	if not C.rounds_valid(proposal.rounds) or proposal.skill<0 or proposal.skill>=C.DIFFICULTY.size():return false
	return proposal.practice>=-1 and proposal.practice<C.TITLES.size() and (proposal.practice>=0 or not (proposal.twist or proposal.special))

# Validate the whole roster before the room UI can use an index. Seats
# can be far apart. The slot order on each device must remain contiguous.
static func roster(info: Dictionary) -> bool:
	if not info.get("players") is Array or not info.get("layout") is int or info.layout<0:return false
	for key in ["count","rounds","practice","skill"]:
		if not info.get(key) is int:return false
	for key in ["duo","twist","special"]:
		if not info.get(key) is bool:return false
	if info.players.size()!=info.count or not C.allowed(info.count,info.duo):return false
	var faces=[]
	var slots={}
	for p in info.players:
		if not p is Dictionary or not p.get("ready") is bool or not p.get("online") is bool:return false
		for field in ["face","group","slot","stamp"]:
			if not p.get(field) is int:return false
		if p.face<0 or p.face>=C.CAST.size() or p.face in faces or p.stamp<0:return false
		faces.append(p.face)
		if p.group<0 or p.group>C.MAX_PLAYERS:return false
		if p.group==0:
			if p.online or p.ready or p.slot!=-1:return false
			continue
		if p.slot<0 or p.slot>=C.MAX_LOCAL:return false
		if not slots.has(p.group):slots[p.group]=[]
		if p.slot in slots[p.group]:return false
		slots[p.group].append(p.slot)
	for group in slots:
		slots[group].sort()
		if slots[group]!=range(slots[group].size()):return false
	return valid(info,current(info))

static func matches(info: Dictionary,s: Dictionary) -> bool:
	if info.count!=s.seats.size() or info.duo!=s.duo or info.practice!=s.practice:return false
	if info.rounds!=s.rounds or info.skill!=s.skill:return false
	for i in info.count:
		if info.players[i].face!=s.seats[i].face:return false
	return true

static func replace(lobby: Dictionary,proposal: Dictionary) -> void:
	# Keep valid indices stable. Move an occupied tail seat only when it
	# would otherwise be removed. The order of a device's slots is unchanged.
	var players=lobby.players
	var count=proposal.count
	if players.size()>count:
		var open=0
		for j in range(count,players.size()):
			if players[j].group==0: continue
			while players[open].group!=0:open+=1
			players[open]=players[j]
		players.resize(count)
	else:
		var used=players.map(func(row):return row.face)
		for face in C.MAX_PLAYERS:
			if players.size()==count:break
			if face in used:continue
			players.append({"face":face,"ready":false,"group":0,"online":false,"slot":-1,"stamp":0})
	for key in FIELDS:
		if proposal.has(key):lobby[key]=proposal[key]

static func edit(p: Dictionary,lobby: Dictionary,command: String,local: bool=false) -> void:
	var step=1 if command.ends_with("+") else -1
	match command:
		"clock":
			if p.has("clock"):p.clock=C.next_clock(p.clock,local)
		"seats-","seats+":
			p.count=clampi(p.count+(2 if p.duo else 1)*step,minimum(lobby,p.duo),C.MAX_PLAYERS)
		"pairs","single":
			p.duo=command=="pairs"
			if p.duo:p.count=maxi(C.MIN_DUO,p.count+p.count%2)
		"bots-","bots+":
			p.skill=posmod(p.skill+step,C.DIFFICULTY.size())
		"regular","alternate","extra","combined":
			p.twist=command in ["alternate","combined"]
			p.special=command in ["extra","combined"]
		"board","arena0","arena1","arena2":
			var choice=-1 if command=="board" else int(command[-1])
			if choice!=p.practice:
				p.twist=false
				p.special=false
			p.practice=choice
		"rounds4","rounds8","rounds12","rounds15":
			p.rounds=int(command.trim_prefix("rounds"))
