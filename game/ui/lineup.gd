extends RefCounted
## Preview input handoffs. No wallet or controller changes until Apply.
const C=preload("res://core/config.gd")
var players=[]
var devices=[]

func edit(current: Array,controllers: Array) -> void:
	players=current.duplicate()
	devices=controllers.duplicate()

func next_input(available: Array) -> int:
	for d in available:
		if d not in devices:return d
	return -3

func can_toggle(seat: int,available: Array) -> bool:
	if seat in players:return players.size()>1
	return players.size()<C.MAX_LOCAL and next_input(available)!=-3

func toggle(seat: int,available: Array) -> void:
	if not can_toggle(seat,available):return
	var index=players.find(seat)
	if index>=0:
		players.remove_at(index)
		devices.remove_at(index)
	else:
		players.append(seat)
		devices.append(next_input(available))

func valid(available: Array) -> bool:
	if players.size()!=devices.size() or players.is_empty() or players.size()>C.MAX_LOCAL:return false
	for d in devices:
		if d not in available or devices.count(d)!=1:return false
	return true
