extends RefCounted
## Each local seat edits a separate ticket. The authority rechecks availability
## on lock, because a partner may have just used part of the shared budget.
const Auction=preload("res://core/auction.gd")
const B=preload("res://core/bank.gd")
const C=preload("res://core/config.gd")
var picks={}
var amounts={}
var side_market=false
var pending={}
var passing={}
var review={}
# A reviewed change still needs its own positive action. A repeated
# pointer event on the original control never supplies that consent.
var approved={}
var terms={}

func reset(s: Dictionary, locals: Array) -> void:
	picks.clear()
	amounts.clear()
	pending.clear()
	passing.clear()
	review.clear()
	approved.clear()
	terms.clear()
	side_market=s.phase=="market"
	if s.phase=="sale":
		for i in locals:
			if i in s.sale.bidders:amounts[i]=s.sale.reserve
		return
	if not side_market and s.phase!="bet":
		return
	for i in locals:
		var pick=0 if side_market else B.side_of(s.contest.sides,i)
		if side_market and s.market.has("rival"):pick=int(B.same(s,s.market.rival,i))
		if pick<0:
			pick=s.seats[i].team%2
			if s.duo and B.side_of(s.contest.sides,i^1)>=0:
				pick=B.side_of(s.contest.sides,i^1)
		picks[i]=pick
		amounts[i]=C.PROP_COST if side_market else C.STAKES[1]
		refresh(s,i,true)

func reassign(s: Dictionary,locals: Array) -> void:
	# Preserve unsubmitted tickets and credit review only for players
	# staying in their current seats. The match owns any locked orders.
	var draft=[picks,amounts,pending,passing,review,approved,terms]
	var previous=draft.duplicate(true)
	reset(s,locals)
	for j in draft.size():
		for seat in locals:
			if previous[j].has(seat):draft[j][seat]=previous[j][seat]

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

func credit(s: Dictionary,i: int) -> bool:
	return not side_market and B.borrowing(s,s.contest.sides,i,picks[i])

# Preserve the last proposed terms until the user adjusts or confirms again.
# Called both by input and the renderer, which can run in either order.
func refresh(s: Dictionary,i: int,deliberate: bool=false) -> void:
	if chosen(s,i):
		pending.erase(i)
		passing.erase(i)
		return
	# The partner's change may reach us ahead of our own receipt. Preserve
	# the submitted amount on screen until we know what the host accepted.
	if locked(i):return
	var before=amounts[i]
	var arr=values(s,i)
	if arr.is_empty():
		amounts[i]=0
	elif amounts[i] not in arr:
		amounts[i]=clampi(amounts[i],arr.front(),arr.back())
		if amounts[i] not in arr:
			amounts[i]=arr.front()
	var cost=credit(s,i)
	if deliberate:
		review.erase(i)
		approved.erase(i)
	elif before!=amounts[i] or cost!=terms.get(i,cost):
		review[i]=true
		approved.erase(i)
		pending.erase(i)
		passing.erase(i)
	terms[i]=cost

func select(s: Dictionary,i: int,pick: int) -> bool:
	if i not in picks or not can_change(s,i) or chosen(s,i) or locked(i):
		return false
	var n=2 if side_market else s.contest.sides.size()
	if pick<0 or pick>=n or picks[i]==pick:
		return false
	picks[i]=pick
	refresh(s,i,true)
	return true

func can_change(s: Dictionary,i: int) -> bool:
	return side_market or B.side_of(s.contest.sides,i)<0 or B.temp_watches(s,i)

func locked(i: int) -> bool:
	return pending.get(i,{}).get("sending",false)

# Price presets are edits, never orders. Snap the appraised value down
# to a legal bid (some districts end in 5) and respect this wallet's cap.
const FIRST_BID_PRESET=6
func levels(s: Dictionary,i: int) -> Array:
	var lot=s.sale.lot
	var cap=Auction.limit(s,i,lot)
	var floor_price=s.sale.reserve
	if cap<floor_price:return []
	var value=C.space(lot).cost/C.SALE_STEP*C.SALE_STEP
	var prices=[floor_price]
	if value>floor_price and value<cap:prices.append(value)
	if cap>floor_price:prices.append(cap)
	return prices

func bid(room,i: int,button: int) -> bool:
	var s=room.state
	if s.phase!="sale" or i not in room.seats or i not in amounts or i in s.sale.ready or locked(i):return false
	if button in [4,5]:
		var value=amounts[i] if button==4 else 0
		if room.choose(i,s.epoch,"bid",0,value):
			pending[i]=room.submissions.get(i,{})
			passing[i]=button==5
			return true
		return false
	var target=amounts[i]
	if button in [0,1]:
		var step=C.SALE_STEP*(1 if button==1 else -1)
		target=clampi(amounts[i]+step,s.sale.reserve,Auction.limit(s,i,s.sale.lot))
	elif button in [2,3]:
		var prices=levels(s,i)
		if button==3:prices.reverse()
		for price in prices:
			if (button==2 and price>target) or (button==3 and price<target):
				target=price
				break
	else:
		var prices=levels(s,i)
		var index=button-FIRST_BID_PRESET
		if index<0 or index>=prices.size():return false
		target=prices[index]
	if amounts[i]==target:return false
	amounts[i]=target
	return true

func click(room,i: int,button: int,confirm: bool=false) -> bool:
	# Two touches can land in one render frame. Do not rely on the button
	# already having moved, or accept an old confirmation after an edit.
	if room.state.get("phase")=="bet" and button==4:
		if confirm!=approved.has(i):return false
	elif confirm:return false
	return act(room,i,button)

func act(room,i: int,button: int) -> bool:
	var s=room.state
	if s.phase=="sale":return bid(room,i,button)
	if i not in room.seats or i not in picks or chosen(s,i) or locked(i):
		return false
	refresh(s,i)
	match button:
		0,1:
			if not can_change(s,i):
				return false
			var n=2 if side_market else s.contest.sides.size()
			return select(s,i,posmod(picks[i]+(1 if button==1 else -1),n))
		2,3:
			if side_market:
				return false
			var options=values(s,i)
			if options.size()<=1:
				return false
			var idx=options.find(amounts[i])
			var next=options[clampi(idx+(1 if button==2 else -1),0,options.size()-1)]
			if amounts[i]==next: return false
			amounts[i]=next
			refresh(s,i,true)
		4,5:
			var place=button==4
			if place and amounts[i]<C.MIN_STAKE:
				return false
			var loan=place and credit(s,i)
			if place and (review.has(i) or (loan and not approved.has(i))):
				review.erase(i)
				approved[i]=loan
				return true
			var command="prop" if side_market else ("borrow" if loan else "bet")
			var success=room.choose(i,s.epoch,command,picks[i] if place else -1,amounts[i] if place else 0)
			if success:
				passing[i]=not place
				pending[i]=room.submissions.get(i,{})
			return success
		_:
			return false
	return true
