extends RefCounted
## One sealed offer per rival wallet. The public snapshot contains the fixed
## priority order and the list of responders. Prices stay on the authority
## until the hammer falls. The same screen is necessarily shared on a couch.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")

static func reserve(lot: int) -> int:
	return ceili(C.space(lot).cost*C.SALE_RESERVE/(100.0*C.SALE_STEP))*C.SALE_STEP

static func limit(s: Dictionary,seat: int,lot: int) -> int:
	var maximum=mini(C.space(lot).cost*C.SALE_LIMIT/100,B.account(s,seat).cash)
	return maxi(0,(maximum/C.SALE_STEP)*C.SALE_STEP)

static func holdings(s: Dictionary,seat: int,lot: int) -> int:
	var owned=0
	var start=lot-lot%4
	for j in range(start+1,start+1+C.SET_SIZE):
		if B.same(s,seat,s.lots[j].owner): owned+=1
	return owned

static func can_list(s: Dictionary,lot: int) -> bool:
	if not C.AUCTIONS or s.get("lesson",false) or s.practice>=0 or s.round<s.next_sale:
		return false
	if s.accounts.size()<3 or lot<0 or lot>=C.SPACES or lot%4==0 or s.lots[lot].owner!=-1:return false
	var n=0
	var minimum=reserve(lot)
	for k in s.accounts.size():
		var seat=B.holder(s,k)
		if not B.same(s,s.turn,seat) and limit(s,seat,lot)>=minimum:
			n+=1
	return n>=2

static func listing(s: Dictionary,lot: int,humans: Array) -> Dictionary:
	var floor_price=reserve(lot)
	var bidders=[]
	var levels={}
	# Rotate the first representative, but never let a bot bid on behalf of
	# a player at the same wallet. Ties favor lower worth then turn order.
	var circle=s.get("round_order",[])
	if circle.is_empty():circle=range(s.seats.size())
	var first=circle.find(s.turn)+1
	for index in s.seats.size():
		var seat=circle[(first+index)%circle.size()]
		if B.same(s,s.turn,seat) or limit(s,seat,lot)<floor_price: continue
		if s.duo:
			var mate=seat^1
			if mate in bidders or (seat not in humans and mate in humans):continue
		bidders.append(seat)
		levels[seat]=B.worth(s,seat)
	var order=bidders.duplicate()
	bidders.sort_custom(func(i,j):
		return levels[i]<levels[j] if levels[i]!=levels[j] else order.find(i)<order.find(j))
	return {"lot":lot,"seller":s.turn,"bidders":bidders,"ready":[],"reserve":floor_price,
		"bids":{},"winner":-1,"price":0,"commission":0}

static func offer(s: Dictionary,sealed: Dictionary,seat: int,price: int) -> bool:
	if s.phase!="sale":return false
	var sale=s.sale
	if seat not in sale.bidders or seat in sale.ready:return false
	if price!=0 and (price<sale.reserve or price>limit(s,seat,sale.lot) or price%C.SALE_STEP!=0):return false
	sealed[seat]=price
	sale.ready.append(seat)
	return true

static func bot_price(s: Dictionary,seat: int,rng: RandomNumberGenerator) -> int:
	var lot=s.sale.lot
	var owned=holdings(s,seat,lot)
	var cap=limit(s,seat,lot)
	if cap<s.sale.reserve or (owned==0 and rng.randf()>C.SALE_BOT_CHANCE):return 0
	var steps=rng.randi_range(-2,0)+owned*owned
	var target=C.space(lot).cost+steps*C.SALE_STEP
	return clampi((target/C.SALE_STEP)*C.SALE_STEP,s.sale.reserve,cap)

static func settle(s: Dictionary,sealed: Dictionary) -> bool:
	if s.phase!="sale" or s.sale.get("closed",false):return false
	var sale=s.sale
	sale.closed=true
	var lot=s.lots[sale.lot]
	if lot.owner>=0:return false
	for i in sale.bidders:
		var bid=sealed.get(i,0)
		sale.bids[i]=bid
		if bid>sale.price and bid>=sale.reserve and bid<=limit(s,i,sale.lot):
			sale.winner=i
			sale.price=bid
	sealed.clear()
	if sale.winner<0:return false
	B.debit(s,sale.winner,sale.price)
	lot.owner=sale.winner
	sale.commission=sale.price*C.SALE_LISTING/100
	B.credit(s,sale.seller,sale.commission)
	return true
