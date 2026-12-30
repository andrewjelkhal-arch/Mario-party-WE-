extends RefCounted
## A wallet statement for each completed board transaction, including
## purchases that move cash to assets without changing net worth. Market
## entries use balances before ticket sales. Never publish a sealed offer.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const DiceMarket=preload("res://core/dice_market.gd")
enum Kind { BUY, BUILD, RENT, AUCTION, PAYDAY, TAX, RELIEF, EVENT, FORECAST, DUEL, FINALE, ROLL_OFF }
# WALLETS includes settled bets that broke even. CHANGES marks each
# nonzero cash, property and debt amount in wallet order, three bits per
# wallet. Store the amounts themselves as full signed 32-bit integers.
enum Field { ROUND, EPOCH, KIND, WHO, OTHER, LOT, SECOND, TAG, WALLETS, CHANGES }
# Each roll has at most one transaction at its destination. Passing Payday
# and exercising a permit are separate entries, as are the two contests.
static var LIMIT=C.MAX_ROUNDS*(C.MAX_PLAYERS+2)+C.MAX_PLAYERS*(
	C.MAX_ROUNDS*C.DIE/C.SPACES+C.PERMIT_ROUNDS.size())

static func capture(s: Dictionary) -> PackedInt32Array:
	var frame=PackedInt32Array()
	frame.resize(s.accounts.size()*3)
	for j in s.accounts.size():
		frame[j*3]=s.accounts[j].cash
		frame[j*3+2]=s.accounts[j].debt
	for j in s.lots.size():
		var who=s.lots[j].owner
		if who>=0:frame[s.seats[who].team*3+1]+=B.value(s,j)
	return frame

static func post(s: Dictionary,prior: PackedInt32Array,kind: Kind,who: int,other: int=-1,lot: int=-1,second: int=-1,tag: int=0) -> void:
	if s.practice>=0 or prior.is_empty():return
	if not s.has("ledger"):s.ledger=[]
	var line=PackedInt32Array([s.round,s.epoch+1,kind,who,other,lot,second,tag,0,0])
	var after=capture(s)
	# Keep a neutral forecast or refunded ticket in that player's statement
	# even when the shared wallet closes at its exact opening balance.
	var active={}
	if kind in [Kind.FORECAST,Kind.ROLL_OFF]:
		for i in s.market.picks:
			if s.market.picks[i]>=0:active[s.seats[i].team]=true
	elif kind==Kind.DUEL:
		for ticket in s.settlement.pool.tickets:
			if ticket.amount>0:active[s.seats[ticket.seat].team]=true
	for i in active.keys():line[Field.WALLETS]|=1<<i
	for i in after.size():
		var difference=after[i]-prior[i]
		if difference==0:continue
		line[Field.WALLETS]|=1<<(i/3)
		line[Field.CHANGES]|=1<<i
		line.append(difference)
	s.ledger.append(line)

# A first visit puts the players on the dice. Then alternate forecasts
# without recording an extra counter in every save and guest update.
static func next_roll_off(s: Dictionary) -> bool:
	var journal=s.get("ledger",[])
	for k in range(journal.size()-1,-1,-1):
		var kind=journal[k][Field.KIND]
		if kind in [Kind.FORECAST,Kind.ROLL_OFF]:return kind==Kind.FORECAST
	return true

static func start_market(s: Dictionary) -> void:
	s.opening=capture(s)

static func close_market(s: Dictionary,kind: Kind,who: int,other: int,lot: int,tag: int) -> void:
	# Saves from before the ledger may be in the middle of a market.
	# Begin at the next whole transaction instead of inventing a stake.
	if not s.has("opening"):return
	post(s,s.opening,kind,who,other,lot,-1,tag)
	s.erase("opening")

static func latest(s: Dictionary) -> PackedInt32Array:
	if not s.get("ledger",[]).is_empty():
		var last=s.ledger.back()
		if last[Field.EPOCH]==s.epoch:return last
	return PackedInt32Array()

static func _population(bits: int) -> int:
	var n=0
	while bits>0:
		bits&=bits-1
		n+=1
	return n

static func change(line: PackedInt32Array,wallet: int) -> Dictionary:
	var changed=line[Field.CHANGES]
	var start=3*wallet
	var i=Field.size()+_population(changed&((1<<start)-1))
	var present=(changed>>start)&7
	var cash=line[i] if present&1 else 0
	if present&1:i+=1
	var assets=line[i] if present&2 else 0
	if present&2:i+=1
	var debt=line[i] if present&4 else 0
	return {"cash":cash,"assets":assets,"debt":debt,"net":cash+assets-debt}

static func involves(s: Dictionary,line: PackedInt32Array,wallet: int) -> bool:
	if line[Field.KIND]==Kind.FINALE or line[Field.WALLETS]&(1<<wallet):return true
	if line[Field.KIND] in [Kind.FORECAST,Kind.ROLL_OFF]:return false
	for col in [Field.WHO,Field.OTHER]:
		var seat=line[col]
		if seat>=0 and s.seats[seat].team==wallet:return true
	return false

static func statement(s: Dictionary,wallet: int) -> Array:
	var rows=[]
	var ledger=s.get("ledger",[])
	for k in range(ledger.size()-1,-1,-1):
		if involves(s,ledger[k],wallet):rows.append(ledger[k])
	return rows

static func _valid_line(row: PackedInt32Array,count: int,wallets: int) -> bool:
	if row.size()<Field.size() or row.size()>Field.size()+3*wallets:return false
	var included=row[Field.WALLETS]
	var changed=row[Field.CHANGES]
	if included<0 or included>=(1<<wallets) or changed<0 or changed>=(1<<(3*wallets)):return false
	if row.size()!=Field.size()+_population(changed):return false
	for wallet in wallets:
		if ((changed>>(3*wallet))&7) and not included&(1<<wallet):return false
	var kind=row[Field.KIND]
	var who=row[Field.WHO]
	var other=row[Field.OTHER]
	if who<0 or who>=count or other< -1 or other>=count:return false
	if kind<0 or kind>=Kind.size():return false
	if kind in [Kind.RENT,Kind.AUCTION,Kind.DUEL] and (other<0 or other==who):return false
	for col in [Field.LOT,Field.SECOND]:
		var j=row[col]
		if j!= -1 and (j<0 or j>=C.SPACES or j%4==0):return false
	if kind in [Kind.BUY,Kind.BUILD,Kind.RENT,Kind.AUCTION] and row[Field.LOT]<0:return false
	var tag=row[Field.TAG]
	if tag<0:return false
	if kind==Kind.EVENT and tag>=C.EVENTS.size():return false
	if kind==Kind.FORECAST and (tag<C.PROP_DICE or tag>C.PROP_DICE*C.DIE):return false
	if kind==Kind.ROLL_OFF:
		if not DiceMarket.valid_score(tag) or other<0 or who==other:return false
		if count==2*wallets and who/2==other/2:return false
	if kind in [Kind.DUEL,Kind.FINALE] and tag>=C.TITLES.size():return false
	if kind in [Kind.BUY,Kind.BUILD] and tag>C.MAX_LEVEL:return false
	return true

static func valid(s: Dictionary) -> bool:
	if s.has("opening"):
		if not s.opening is PackedInt32Array or s.opening.size()!=s.accounts.size()*3:return false
		if s.phase not in ["market","bet","brief","countdown","live"] or s.practice>=0:return false
		for n in s.opening:
			if n<0:return false
	if not s.has("ledger"):return true
	if not s.ledger is Array or s.ledger.size()>LIMIT:return false
	var mark=1
	var stamp=0
	for row in s.ledger:
		if not row is PackedInt32Array or not _valid_line(row,s.seats.size(),s.accounts.size()):return false
		if row[Field.ROUND]<mark or row[Field.ROUND]>s.round:return false
		if row[Field.EPOCH]<stamp or row[Field.EPOCH]>s.epoch:return false
		mark=row[Field.ROUND]
		stamp=row[Field.EPOCH]
	return true
