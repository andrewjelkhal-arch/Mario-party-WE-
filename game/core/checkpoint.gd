extends RefCounted
## Validate structural dependencies before offering a local checkpoint.
## Never use a disputed index to look up the very data we are validating.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Arena=preload("res://arenas/contest.gd")
const Wire=preload("res://network/wire.gd")
const Auction=preload("res://core/auction.gd")

static func _index(value,limit: int,first: int=0) -> bool:
	return value is int and value>=first and value<limit

static func _ints(row: Dictionary,keys: Array) -> bool:
	for key in keys:
		if not row.get(key) is int:return false
	return true

static func _distinct(entries,limit: int,full: bool=false) -> bool:
	if not entries is Array or entries.size()>limit or (full and entries.size()!=limit):return false
	var seen={}
	for item in entries:
		if not _index(item,limit) or seen.has(item):return false
		seen[item]=true
	return true

static func _members(sides,count: int) -> Array:
	if not sides is Array or sides.size()<2:return []
	var all=[]
	for team in sides:
		if not team is Array or team.size()<1 or team.size()>2:return []
		all.append_array(team)
	return all if _distinct(all,count) else []

const PHASES=["sale","hammer","notice","roll","move","buy","upgrade","rent","market","owner","bet","brief","countdown","live","result"]

# Shared by saves and room snapshots. Practice has no board turn order,
# and the terminal phase has a zero clock. Neither is a resumable save.
static func header(s: Dictionary) -> bool:
	if s.get("phase") not in PHASES and s.get("phase")!="finish":return false
	for field in ["seats","accounts","lots","bets","overflow","log","round_order"]:
		if not s.get(field) is Array:return false
	for field in ["arena","contest","settlement","contract","desk"]:
		if not s.get(field) is Dictionary:return false
	for field in ["practice","round","rounds","skill","turn","epoch","actor","number"]:
		if not s.get(field) is int:return false
	if not s.get("timer") is float or not is_finite(s.timer) or not s.get("duo") is bool:return false
	if not s.get("duration") is float or not is_finite(s.duration) or s.duration<0.0 or s.timer<0.0 or s.timer>s.duration:return false
	if s.epoch<1 or not _index(s.practice,C.TITLES.size(),-1):return false
	var count=s.seats.size()
	if not C.allowed(count,s.duo) or not C.rounds_valid(s.rounds) or s.round<1 or s.round>s.rounds:return false
	if s.skill<0 or s.skill>=C.DIFFICULTY.size() or s.turn<0 or s.turn>=count or s.actor< -1 or s.actor>=count:return false
	if s.accounts.size()!=(count/2 if s.duo else count) or s.lots.size()!=C.SPACES:return false
	for i in count:
		var seat=s.seats[i]
		if not seat is Dictionary or not seat.get("face") is int or seat.face<0 or seat.face>=C.MAX_PLAYERS:return false
		if seat.get("team")!=(i/2 if s.duo else i):return false
	for lot in s.lots:
		if not lot is Dictionary or not lot.get("owner") is int or lot.owner< -1 or lot.owner>=count:return false
		if not lot.get("level") is int or lot.level<0 or lot.level>C.MAX_LEVEL:return false
	for wallet in s.accounts:
		if not wallet is Dictionary or not _ints(wallet,["cash","debt"]) or wallet.cash<0 or wallet.debt<0:return false
	for bet in s.bets:
		if not bet is Dictionary or not _index(bet.get("seat"),count) or not bet.get("amount") is int or not bet.get("private") is bool:return false
	return true

static func board(s: Dictionary,hidden: Dictionary) -> bool:
	var count=s.seats.size()
	if not _distinct(s.round_order,count,true) or not _distinct(s.get("priority"),count,true):return false
	# A finale begins just after the last roll, at position count.
	if s.number<0 or s.number>count or s.epoch<1:return false
	if s.turn!=s.round_order[mini(s.number,count-1)]:return false
	if not s.get("duration") is float or not is_finite(s.duration) or s.duration<=0.0 or s.timer<0 or s.timer>s.duration:return false
	if not _ints(s,["from","die","next_sale","duels","played","built","winner"]):return false
	if not _index(s.from,C.SPACES) or not _index(s.die,C.DIE+1) or not _index(s.built,C.SPACES,-1):return false
	if not _distinct(s.get("projects"),C.SPACES):return false
	if not _distinct(s.get("finalists"),count) or not _distinct(s.get("champions"),count):return false
	if s.phase in ["roll","move","buy","rent","upgrade"] and s.actor!=s.turn:return false
	if s.phase=="move" and s.die<1:return false
	if not s.get("market_open") is bool or not s.get("spotlight") is bool or not s.get("passed") is bool:return false
	for key in ["notice_key","body","title","flavor"]:
		if not s.get(key) is String:return false
	for key in ["sale","market"]:
		if not s.get(key) is Dictionary:return false
	for line in s.log:
		if not line is String:return false
	var faces=[]
	for row in s.seats:
		if not _ints(row,["pos","slush","dodged","big_win","wins","rent","fees","kos","calls","correct"]):return false
		if not _index(row.pos,C.SPACES) or row.get("name")!=C.CAST[row.face] or row.face in faces:return false
		if row.slush<0 or row.slush>C.BETRAYAL_BUDGET or row.correct<0 or row.correct>row.calls:return false
		faces.append(row.face)
	for wallet in s.accounts:
		if not wallet is Dictionary or not _ints(wallet,["cash","debt","rent_paid","prizes","wagers","interest"]):return false
		if wallet.cash<0 or wallet.debt<0 or wallet.debt>B.debt_due() or not wallet.get("history") is Array:return false
		if wallet.history.is_empty() or wallet.history.size()>s.rounds+1:return false
		for line in wallet.history:
			if not line is PackedInt32Array or line.size()!=8:return false
	for j in C.SPACES:
		var lot=s.lots[j]
		if j%4==0 and lot.owner!=-1:return false
		if lot.owner<0 and lot.level>0:return false
	if not _distinct(hidden.seated,count) or not _distinct(hidden.finales,C.TITLES.size()):return false
	if not _distinct(hidden.deck,C.EVENTS.size() if s.duo else C.EVENTS.size()-2):return false
	if not _distinct(hidden.orientations,(C.TITLES.size()+1)*4):return false
	for scores in [hidden.duel_counts,hidden.venues]:
		for game in scores:
			if not _index(game,C.TITLES.size()) or not _index(scores[game],s.rounds+1):return false
	for seat in hidden.partners:
		if not _index(seat,count) or not _index(hidden.partners[seat],count):return false
	if s.phase=="roll" and s.projects!=B.projects(s,s.turn):
		# An earlier format-2 save can be in the middle of a permit
		# with only the floor choices offered at the time.
		if s.projects!=B.projects(s,s.turn,false):return false
	if s.phase in ["buy","rent","upgrade"] and s.seats[s.turn].pos%4==0:return false
	if s.phase=="notice" and hidden.cont not in ["advance","owner"]:return false
	if s.phase=="notice" and hidden.cont=="owner" and s.contract.is_empty():return false
	for i in count:
		var when=hidden.decisive_at.get(i)
		if not when is float or not is_finite(when) or when<0.0:return false
	return _markets(s,hidden) and _receipts(s) and _contest(s)

static func _markets(s: Dictionary,hidden: Dictionary) -> bool:
	var count=s.seats.size()
	if s.phase in ["sale","hammer"]:
		var offer=s.sale
		if not _index(offer.get("lot"),C.SPACES) or offer.lot%4==0 or offer.get("seller")!=s.turn:return false
		if not _distinct(offer.get("bidders"),count) or not _distinct(offer.get("ready"),count):return false
		if not offer.get("bids") is Dictionary or not _ints(offer,["winner","price","commission","reserve"]):return false
		if not _index(offer.winner,count,-1) or offer.reserve!=Auction.reserve(offer.lot):return false
		for seat in offer.ready:
			if seat not in offer.bidders:return false
		if s.phase=="sale":
			if not offer.bids.is_empty() or hidden.sealed.size()!=offer.ready.size():return false
			for seat in offer.ready:
				var price=hidden.sealed.get(seat)
				if not price is int:return false
				if price and (price<offer.reserve or price>Auction.limit(s,seat,offer.lot) or price%C.SALE_STEP):return false
		else:
			for seat in offer.bidders:
				if not offer.bids.get(seat) is int:return false
	elif not hidden.sealed.is_empty():return false
	if s.phase=="market" or (s.phase=="notice" and s.notice_key=="market"):
		var market=s.market
		if not market.get("picks") is Dictionary or not market.get("dice") is Array or not _distinct(market.get("won"),count):return false
		for i in market.picks:
			if not _index(i,count) or not _index(market.picks[i],2,-1):return false
		if s.phase=="notice" and market.dice.size()!=C.PROP_DICE:return false
		for die in market.dice:
			if not _index(die,C.DIE+1,1):return false
	var contracts=s.overflow.duplicate()
	if s.phase in ["owner","rent"] or not s.contract.is_empty():contracts.append(s.contract)
	for deal in contracts:
		if not deal is Dictionary or not _index(deal.get("guest"),count) or not _index(deal.get("owner"),count):return false
		if B.same(s,deal.owner,deal.guest) or not _index(deal.get("lot"),C.SPACES,-1):return false
		if not _ints(deal,["amount","cut"]) or not deal.get("featured") is bool or not deal.get("bounty") is bool:return false
		if not _index(deal.get("course",0),4):return false
		if not deal.get("sponsored") is bool or deal.sponsored!=(deal.lot==-1): return false
	if s.phase=="owner" and (not _index(s.contract.get("game"),C.TITLES.size()) or s.actor!=s.contract.owner):return false
	if s.market_open!=(s.phase in ["bet","brief","countdown","live"]):return false
	if not s.market_open:return s.bets.is_empty()
	if _members(s.contest.get("sides"),count).is_empty():return false
	var seen=[]
	for ticket in s.bets:
		if not ticket is Dictionary or not _index(ticket.get("seat"),count) or ticket.seat in seen:return false
		if not _index(ticket.get("pick"),s.contest.sides.size(),-1):return false
		if not ticket.get("amount") is int or ticket.amount<0 or (ticket.pick==-1)!=(ticket.amount==0):return false
		if not ticket.get("loan") is bool or not ticket.get("private") is bool:return false
		if ticket.amount>0:
			if ticket.amount<C.MIN_STAKE or not B.can_back(s.contest.sides,ticket.seat,ticket.pick):return false
			if ticket.private!=B.private_pick(s,s.contest.sides,ticket.seat,ticket.pick):return false
			if ticket.loan and (ticket.private or B.account(s,ticket.seat).debt!=B.debt_due()):return false
		elif ticket.loan or ticket.private:return false
		seen.append(ticket.seat)
	return true

static func _receipts(s: Dictionary) -> bool:
	if not s.get("receipts") is Array or s.receipts.size()>B.RECEIPT_LIMIT:return false
	var n=s.seats.size()
	for slip in s.receipts:
		if not slip is Dictionary or not _index(slip.get("game"),C.TITLES.size()):return false
		if not _ints(slip,["total","fee","round","proxy","rig"]):return false
		if not _index(slip.get("course",0),4):return false
		if not _index(slip.proxy,n,-1) or not _index(slip.rig,n,-1):return false
		if not slip.get("voided") is bool or not slip.get("finale") is bool:return false
		if _members(slip.get("sides"),n).is_empty() or not _distinct(slip.get("winners"),slip.sides.size()):return false
		if slip.winners.is_empty() or not slip.get("rows") is Array or slip.rows.size()!=n:return false
		for row in slip.rows:
			if not row is PackedInt32Array or row.size()!=B.Entry.size():return false
			if not _index(row[B.Entry.PICK],slip.sides.size(),-1):return false
	return true

# Compare the fields used by the arena with a fresh layout of the same
# course. Dynamic effects and CPU planning data may have additional keys.
static func _shape(base,value) -> bool:
	if base is float or base is int:
		return (value is float or value is int) and is_finite(value)
	if typeof(base)!=typeof(value):return false
	if base is Dictionary:
		for key in base:
			if not value.has(key) or not _shape(base[key],value[key]):return false
	elif base is Array and not base.is_empty():
		if base.size()!=value.size():return false
		for i in base.size():
			if not _shape(base[i],value[i]):return false
	elif base is Vector2:return value.is_finite()
	return true

static func snapshot(s: Dictionary) -> bool:
	if not header(s):return false
	return s.phase not in ["bet","brief","countdown","live"] or _contest(s)

static func _contest(s: Dictionary) -> bool:
	if s.phase not in ["bet","brief","countdown","live","result"]:return true
	var c=s.contest
	var n=s.seats.size()
	if not _index(c.get("game"),C.TITLES.size()) or not _ints(c,["rig","proxy","skill","district","seed","cut"]):return false
	for flag in ["twist","special","finale"]:
		if not c.get(flag) is bool:return false
	var roster=_members(c.get("sides"),n)
	if roster.is_empty() or roster!=c.get("roster") or not c.get("hosts") is Array:return false
	if c.finale and roster.size()!=n or not c.finale and roster.size()!=2:return false
	for owner in c.hosts:
		if not _index(owner,n):return false
	for actor in [c.rig,c.proxy]:
		if actor!=-1 and actor not in roster:return false
	if not _index(c.district,C.DISTRICTS.size()) or c.skill!=s.skill:return false
	if not c.finale:
		if roster!=[s.contract.get("guest"),s.contract.get("owner")]:return false
		if (c.rig==s.contract.owner)==(c.proxy==s.contract.owner):return false
		if c.proxy!=-1 and c.rig!=-1:return false
		if s.contract.get("course",0)!=int(c.twist)+int(c.special)*2:return false
		if not s.desk.is_empty() and not desk(s.desk,n):return false
	if s.phase=="bet":return s.arena.is_empty()
	var a=s.arena
	var base=Arena.make(c)
	if not _shape(base,a) or a.actors.size()!=roster.size() or a.game!=c.game or a.duration!=base.duration:return false
	if a.difficulty!=s.skill:return false
	if a.twist!=c.twist or a.special!=c.special or a.t<0 or a.t>a.duration+C.TICK:return false
	for i in roster:
		var actor=a.actors[i]
		if actor.side!=base.actors[i].side:return false
		if actor.get("sponsor",false)!=base.actors[i].get("sponsor",false):return false
		if c.game==1 and (not _index(actor.lane,3) or not _index(actor.rock,a.rows.size()/3,-1)):return false
		if actor.has("think_at") and (not actor.think_at is int or not _shape({"dir":Vector2.ZERO,"a":false,"b":false},actor.get("plan"))):return false
	if c.game==1:
		if a.rows!=base.rows or a.get("seams")!=base.get("seams"):return false
	elif c.game==2:
		for k in a.cars.size():
			var car=a.cars[k]
			if car.rig!=base.cars[k].rig:return false
			if car.crew!=base.cars[k].crew or car.side!=k or car.gunner not in car.crew or car.driver not in car.crew:return false
		for shot in a.shots:
			if not _shape({"p":Vector2.ZERO,"v":Vector2.ZERO,"side":0,"life":0.0},shot) or not _index(shot.side,a.cars.size()):return false
	var packed=Wire.pack(a)
	if not Wire.valid(a,packed[0],packed[1]):return false
	if s.phase=="result":
		var settled=s.settlement
		if not _index(settled.get("winner"),c.sides.size()) or not settled.get("tie") is bool:return false
		if not settled.get("pool") is Dictionary or not settled.get("deals") is Array or not settled.get("prizes") is Dictionary:return false
		if settled.get("stats")!=Arena.standings(a) or settled.winner!=settled.stats.sides.front():return false
		if not _shape({"tickets":[],"net":{},"hosts":{},"fee":0,"total":0,"voided":true},settled.pool):return false
		for deal in settled.deals:
			if not deal is Dictionary or not _index(deal.get("guest"),n) or not _index(deal.get("owner"),n):return false
			if not _index(deal.get("lot"),C.SPACES,-1) or not _ints(deal,["amount","base","saved","bounty"]):return false
	return true

static func desk(d: Dictionary,n: int) -> bool:
	if not _index(d.get("window"),C.CALL_TIMES.size()) or not d.get("until") is float:return false
	if not d.get("picks") is Dictionary or d.get("phase") not in ["open","watch","reveal","done"]:return false
	for i in d.picks:
		if not _index(i,n) or not _index(d.picks[i],2):return false
	if d.phase=="reveal":
		if not _index(d.get("winner"),2,-1) or not _shape([0,0],d.get("gains")):return false
	return d.phase!="watch" or _shape([0,0],d.get("base"))
