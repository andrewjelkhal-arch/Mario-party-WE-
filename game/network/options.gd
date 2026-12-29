extends RefCounted
## Shared by the lobby editor and the room authority. Settings can be changed
## while guests are present. Neither a local nor a reserved seat can be evicted.
const C=preload("res://core/config.gd")
const FIELDS=["count","duo","rounds","skill","practice","twist","special"]

static func current(lobby: Dictionary) -> Dictionary:
	var copy={}
	for key in FIELDS:copy[key]=lobby[key]
	return copy

static func minimum(lobby: Dictionary, duo: bool) -> int:
	var n=0
	for player in lobby.players:
		if player.group!=0:n+=1
	return maxi(C.MIN_DUO,n+n%2) if duo else maxi(C.MIN_PLAYERS,n)

static func valid(lobby: Dictionary,proposal: Dictionary) -> bool:
	if proposal.size()!=FIELDS.size():return false
	for key in FIELDS:
		if not proposal.has(key) or typeof(proposal[key])!=typeof(lobby[key]):return false
	if not C.allowed(proposal.count,proposal.duo) or proposal.count<minimum(lobby,proposal.duo):return false
	if not C.rounds_valid(proposal.rounds) or proposal.skill<0 or proposal.skill>=C.DIFFICULTY.size():return false
	return proposal.practice>=-1 and proposal.practice<C.TITLES.size() and (proposal.practice>=0 or not (proposal.twist or proposal.special))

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
	for key in FIELDS:lobby[key]=proposal[key]

static func edit(p: Dictionary,lobby: Dictionary,command: String) -> void:
	var step=1 if command.ends_with("+") else -1
	match command:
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
