extends RefCounted
## A wallet statement for each completed board transaction, including
## purchases that move cash to assets without changing net worth. Market
## entries use balances before ticket sales. Never publish a sealed offer.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
enum Kind { BUY, BUILD, RENT, AUCTION, PAYDAY, TAX, RELIEF, EVENT, FORECAST, DUEL, FINALE }
enum Field { ROUND, EPOCH, KIND, WHO, OTHER, LOT, SECOND, TAG }
enum Change { WALLET, CASH, ASSETS, DEBT }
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
	var line=PackedInt32Array([s.round,s.epoch+1,kind,who,other,lot,second,tag])
	var after=capture(s)
	# Keep a neutral forecast or refunded ticket in that player's statement
	# even when the shared wallet closes at its exact opening balance.
	var active={}
	if kind==Kind.FORECAST:
		for i in s.market.picks:
			if s.market.picks[i]>=0:active[s.seats[i].team]=true
	elif kind==Kind.DUEL:
		for ticket in s.settlement.pool.tickets:
			if ticket.amount>0:active[s.seats[ticket.seat].team]=true
	for j in s.accounts.size():
		var offset=j*3
		var cash=after[offset]-prior[offset]
		var asset=after[offset+1]-prior[offset+1]
		var debt=after[offset+2]-prior[offset+2]
		if cash or asset or debt or active.has(j):
			line.append_array(PackedInt32Array([j,cash,asset,debt]))
	s.ledger.append(line)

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

static func offset(line: PackedInt32Array,wallet: int) -> int:
	for k in range(Field.size(),line.size(),Change.size()):
		if line[k]==wallet:return k
	return -1

static func change(line: PackedInt32Array,wallet: int) -> Dictionary:
	var i=offset(line,wallet)
	if i<0:return {"cash":0,"assets":0,"debt":0,"net":0}
	var cash=line[i+Change.CASH]
	var assets=line[i+Change.ASSETS]
	var debt=line[i+Change.DEBT]
	return {"cash":cash,"assets":assets,"debt":debt,"net":cash+assets-debt}

static func involves(s: Dictionary,line: PackedInt32Array,wallet: int) -> bool:
	if line[Field.KIND]==Kind.FINALE or offset(line,wallet)>=0:return true
	if line[Field.KIND]==Kind.FORECAST:return false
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
	if row.size()<Field.size() or (row.size()-Field.size())%Change.size()!=0:return false
	if row.size()>Field.size()+Change.size()*wallets:return false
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
	if kind in [Kind.DUEL,Kind.FINALE] and tag>=C.TITLES.size():return false
	if kind in [Kind.BUY,Kind.BUILD] and tag>C.MAX_LEVEL:return false
	var last=-1
	for k in range(Field.size(),row.size(),Change.size()):
		if row[k]<=last or row[k]>=wallets:return false
		last=row[k]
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
