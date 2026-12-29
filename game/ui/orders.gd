extends RefCounted
## Each local seat edits a separate ticket. The authority rechecks availability
## on lock, because a partner may have just used part of the shared budget.
const B=preload("res://core/bank.gd")
const C=preload("res://core/config.gd")
var picks={}
var amounts={}
var side_market=false
var pending={}

func reset(s: Dictionary, locals: Array) -> void:
	picks.clear()
	amounts.clear()
	pending.clear()
	side_market=s.phase=="market"
	if not side_market and s.phase!="bet":
		return
	for i in locals:
		var pick=0 if side_market else B.side_of(s.contest.sides,i)
		if pick<0:
			pick=s.seats[i].team%2
			if s.duo and B.side_of(s.contest.sides,i^1)>=0:
				pick=B.side_of(s.contest.sides,i^1)
		picks[i]=pick
		amounts[i]=C.PROP_COST if side_market else C.STAKES[1]
		refresh(s,i)

func chosen(s: Dictionary,i: int) -> bool:
	return s.market.picks.has(i) if side_market else not B.bet_of(s,i).is_empty()

func values(s: Dictionary,i: int) -> Array:
	if side_market:
		return [C.PROP_COST] if B.account(s,i).cash>=C.PROP_COST else []
	var ceiling=B.ceiling(s,s.contest.sides,i,picks[i])
	var choices=C.STAKES.filter(func(n): return n<=ceiling)
	if ceiling>=C.MIN_STAKE and ceiling not in choices:
		choices.append(ceiling)
	return choices

func refresh(s: Dictionary,i: int) -> void:
	if chosen(s,i):
		pending.erase(i)
		return
	var arr=values(s,i)
	if arr.is_empty():
		amounts[i]=0
	elif amounts[i] not in arr:
		amounts[i]=clampi(amounts[i],arr.front(),arr.back())
		if amounts[i] not in arr:
			amounts[i]=arr.front()

func can_change(s: Dictionary,i: int) -> bool:
	return side_market or B.side_of(s.contest.sides,i)<0

func locked(i: int) -> bool:
	return pending.get(i,0)>Time.get_ticks_msec()

func act(room,i: int,button: int) -> bool:
	var s=room.state
	if i not in room.seats or i not in picks or chosen(s,i) or locked(i):
		return false
	refresh(s,i)
	match button:
		0,1:
			if not can_change(s,i):
				return false
			var n=2 if side_market else s.contest.sides.size()
			picks[i]=posmod(picks[i]+(1 if button==1 else -1),n)
			refresh(s,i)
		2,3:
			if side_market:
				return false
			var options=values(s,i)
			if options.size()<=1:
				return false
			var idx=options.find(amounts[i])
			amounts[i]=options[clampi(idx+(1 if button==2 else -1),0,options.size()-1)]
		4,5:
			var place=button==4
			if place and amounts[i]<C.MIN_STAKE:
				return false
			var success=room.choose(i,s.epoch,"prop" if side_market else "bet",picks[i] if place else -1,amounts[i] if place else 0)
			if success:
				pending[i]=Time.get_ticks_msec()+550
			return success
		_:
			return false
	return true
