extends RefCounted
## Validate structural dependencies before offering a local checkpoint.
## Never use a disputed index to look up the very data we are validating.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Arena=preload("res://arenas/contest.gd")
const Wire=preload("res://network/wire.gd")
const Auction=preload("res://core/auction.gd")
const Ledger=preload("res://core/ledger.gd")
const DiceMarket=preload("res://core/dice_market.gd")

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
	if not sides is Array or sides.size()<2 or sides.size()>count:return []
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

static func _city(s: Dictionary) -> bool:
	var count=s.seats.size()
	if not _distinct(s.get("priority"),count,s.practice<0) or not _distinct(s.round_order,count,s.practice<0):return false
	if s.phase=="finish":
		if s.duration!=0.0 or s.practice<0 and s.round!=s.rounds:return false
	elif s.duration<=0.0:return false
	if s.practice>=0:
		if s.phase not in ["brief","countdown","live","result","finish"] or not s.round_order.is_empty() or not s.priority.is_empty():return false
		if s.contest.get("game")!=s.practice or s.contest.get("finale")!=true:return false
	else:
		# A finale starts just after the last roll, at position count.
		if s.number<0 or s.number>count or s.turn!=s.round_order[mini(s.number,count-1)]:return false
	if not _ints(s,["from","die","next_sale","duels","played","built","winner"]):return false
	if not _index(s.from,C.SPACES) or not _index(s.die,C.DIE+1) or not _index(s.built,C.SPACES,-1):return false
	if not _distinct(s.get("projects"),C.SPACES):return false
	if not _distinct(s.get("finalists"),count) or not _distinct(s.get("champions"),count):return false
	if s.phase in ["roll","move","buy","rent","upgrade"] and s.actor!=s.turn:return false
	if s.phase=="move" and s.die<1:return false
	if not s.get("market_open") is bool or not s.get("spotlight") is bool or not s.get("passed") is bool:return false
	for key in ["notice_key","body","title","flavor"]:
		if not s.get(key) is String:return false
	if s.phase=="notice":
		if s.notice_key not in ["audit","card","cash","duel","deed","home","market"]:return false
		if s.notice_key=="duel" and s.contract.is_empty():return false
	for key in ["sale","market"]:
		if not s.get(key) is Dictionary:return false
	if s.log.size()>6:return false
	for line in s.log:
		if not line is String:return false
	var faces=[]
	for row in s.seats:
		if not _ints(row,["pos","slush","dodged","big_win","wins","rent","fees","kos","calls","correct","team"]):return false
		if not _index(row.pos,C.SPACES) or row.get("name")!=C.CAST[row.face] or row.face in faces:return false
		if row.slush<0 or row.slush>C.BETRAYAL_BUDGET or row.correct<0 or row.correct>row.calls:return false
		faces.append(row.face)
	# All charts use the same round cursor, including on a rejoining guest.
	var history=0
	for wallet in s.accounts:
		if not _ints(wallet,["rent_paid","prizes","wagers","interest"]):return false
		if wallet.debt>B.debt_due() or not wallet.get("history") is Array:return false
		if wallet.history.is_empty() or wallet.history.size()>s.rounds+1:return false
		if history!=0 and wallet.history.size()!=history:return false
		history=wallet.history.size()
		for line in wallet.history:
			if not line is PackedInt32Array or line.size()!=8:return false
	for j in C.SPACES:
		var lot=s.lots[j]
		if j%4==0 and lot.owner!=-1:return false
		if lot.owner<0 and lot.level>0:return false
	if s.phase in ["buy","rent","upgrade"] and s.seats[s.turn].pos%4==0:return false
	return true

static func board(s: Dictionary,hidden: Dictionary) -> bool:
	if not _public(s):return false
	var count=s.seats.size()
	if not _distinct(hidden.seated,count) or not _distinct(hidden.finales,C.TITLES.size()):return false
	if not _distinct(hidden.deck,C.EVENTS.size() if s.duo else C.EVENTS.size()-2):return false
	if not _distinct(hidden.orientations,(C.TITLES.size()+1)*4):return false
	for scores in [hidden.duel_counts,hidden.venues]:
		for game in scores:
			if not _index(game,C.TITLES.size()) or not _index(scores[game],s.rounds+1):return false
	for seat in hidden.partners:
		if not _index(seat,count) or not _index(hidden.partners[seat],count):return false
	if s.phase=="sale":
		var offer=s.sale
		if hidden.sealed.size()!=offer.ready.size():return false
		for seat in offer.ready:
			var price=hidden.sealed.get(seat)
			if not price is int:return false
			if price and (price<offer.reserve or price>Auction.limit(s,seat,offer.lot) or price%C.SALE_STEP):return false
	elif not hidden.sealed.is_empty():return false
	if s.phase=="notice" and hidden.cont not in ["advance","owner"]:return false
	if s.phase=="notice" and hidden.cont=="owner" and s.contract.is_empty():return false
	for i in count:
		var when=hidden.decisive_at.get(i)
		if not when is float or not is_finite(when) or when<0.0:return false
	return true

# A public room update has no deck, hidden bids or future rolls. Everything
# that drives the board, the HUD and the camera must pass the same checks
# as a local restore. Only the authority checks private state.
static func _public(s: Dictionary) -> bool:
	if not _city(s) or not _markets(s) or not _receipts(s) or not _contest(s) or not Ledger.valid(s):return false
	# Check receipt structure before a permit looks up prior landlords.
	# Honor the terms actually shown by older local saves.
	if s.phase=="roll" and s.projects!=B.projects(s,s.turn):
		if s.projects!=B.projects(s,s.turn,false) and s.projects!=B.projects(s,s.turn,true,true):return false
	if s.phase=="notice" and s.notice_key=="market" and not _forecast_receipt(s):return false
	if s.phase=="finish":
		var champions=s.finalists if s.practice>=0 else B.champions(s)
		return not champions.is_empty() and s.champions==champions and s.winner==champions.front()
	return s.winner==-1 and s.champions.is_empty()

# A plausible die can still disagree with the posted score or net change.
# Call only after the dice, roster and compact ledger are structurally valid.
static func _forecast_receipt(s: Dictionary) -> bool:
	var line=Ledger.latest(s)
	var market=s.market
	if line.is_empty():return not market.has("rival") # pre-ledger games
	if line[Ledger.Field.WHO]!=s.turn:return false
	if market.has("rival"):
		if line[Ledger.Field.KIND]!=Ledger.Kind.ROLL_OFF or line[Ledger.Field.OTHER]!=market.rival:return false
		if line[Ledger.Field.TAG]!=DiceMarket.encode(market.dice):return false
	elif line[Ledger.Field.KIND]!=Ledger.Kind.FORECAST or line[Ledger.Field.TAG]!=DiceMarket.total(market.dice):
		return false
	var winner=DiceMarket.outcome(market.dice)
	var due={}
	for i in market.picks:
		var pick=market.picks[i]
		if pick<0:continue
		var team=s.seats[i].team
		var delta=0 if winner==DiceMarket.TIE else C.PROP_PAY-C.PROP_COST if pick==winner else -C.PROP_COST
		due[team]=due.get(team,0)+delta
	for j in s.accounts.size():
		if Ledger.involves(s,line,j)!=due.has(j):return false
		var change=Ledger.change(line,j)
		if change.assets!=0 or change.net!=due.get(j,0):return false
		if winner==DiceMarket.TIE and (change.cash!=0 or change.debt!=0):return false
	return true

static func _markets(s: Dictionary) -> bool:
	var count=s.seats.size()
	if s.phase in ["sale","hammer"]:
		var offer=s.sale
		if not _index(offer.get("lot"),C.SPACES) or offer.lot%4==0 or offer.get("seller")!=s.turn:return false
		if not _distinct(offer.get("bidders"),count) or not _distinct(offer.get("ready"),count):return false
		if offer.bidders.size()<2 or not offer.get("seller") is int:return false
		var wallets=[]
		for seat in offer.bidders:
			if B.same(s,seat,s.turn) or s.seats[seat].team in wallets:return false
			wallets.append(s.seats[seat].team)
		if not offer.get("bids") is Dictionary or not _ints(offer,["winner","price","commission","reserve"]):return false
		if not _index(offer.winner,count,-1) or offer.reserve!=Auction.reserve(offer.lot):return false
		for seat in offer.ready:
			if seat not in offer.bidders:return false
		if s.phase=="sale":
			if not offer.bids.is_empty() or offer.winner!=-1:return false
		else:
			if offer.bids.size()!=offer.bidders.size():return false
			if offer.winner!=-1 and offer.winner not in offer.bidders:return false
			var price=0
			var winning=-1
			for seat in offer.bidders:
				if not offer.bids.get(seat) is int:return false
				var bid=offer.bids[seat]
				if bid!=0 and (bid<offer.reserve or bid%C.SALE_STEP!=0):return false
				if bid>price:
					price=bid
					winning=seat
			if offer.winner!=winning or offer.price!=price or s.lots[offer.lot].owner!=winning:return false
			if offer.commission!=price*C.SALE_LISTING/100:return false
	if s.phase=="market" or (s.phase=="notice" and s.notice_key=="market"):
		var market=s.market
		if not market.get("picks") is Dictionary or not market.get("dice") is Array or not _distinct(market.get("won"),count):return false
		if not market.get("high") is bool or (s.phase=="market" and (not market.dice.is_empty() or not market.won.is_empty())):return false
		for i in market.picks:
			if not _index(i,count) or not _index(market.picks[i],2,-1):return false
		if market.has("rival"):
			if not _index(market.rival,count) or market.rival!=DiceMarket.opponent(s):return false
		if s.phase=="notice":
			if market.dice.size()!=DiceMarket.rolls(market):return false
			for die in market.dice:
				if not _index(die,C.DIE+1,1):return false
			var winner=DiceMarket.outcome(market.dice)
			if market.high!=(winner==1):return false
			for i in count:
				var paid=winner>=0 and market.picks.get(i,-1)==winner
				if (i in market.won)!=paid:return false
		elif market.high:return false
	var contracts=s.overflow.duplicate()
	if s.phase in ["owner","rent"] or not s.contract.is_empty():contracts.append(s.contract)
	for deal in contracts:
		if not deal is Dictionary or not _index(deal.get("guest"),count) or not _index(deal.get("owner"),count):return false
		if B.same(s,deal.owner,deal.guest) or not _index(deal.get("lot"),C.SPACES,-1):return false
		if not _ints(deal,["amount","cut"]) or not deal.get("featured") is bool or not deal.get("bounty") is bool:return false
		if not _index(deal.get("course",0),4):return false
		if not deal.get("waiting",false) is bool:return false
		if deal.get("waiting",false):
			var at=s.round_order.find(deal.guest)
			if deal.featured or deal.lot<0 or at<0 or at>s.number:return false
			var stop=deal.get("through",mini(count-1,at+C.MAX_DUEL_WAIT))
			if not _index(stop,count,at+1) or stop<s.number:return false
			if deal.has("through") and stop-at>C.standby(count,s.round,s.rounds,true):return false
		elif deal.has("through"):return false
		if deal.has("representative"):
			if not s.duo or not _index(deal.representative,count) or not B.same(s,deal.owner,deal.representative):return false
		if not deal.get("sponsored") is bool or deal.sponsored!=(deal.lot==-1): return false
	if s.overflow.size()>count:return false
	var tenants=[]
	var held=false
	for claim in s.overflow:
		if claim.get("waiting",false):
			if held or s.spotlight or claim.featured:return false
			held=true
		if claim.guest in tenants:return false
		tenants.append(claim.guest)
	if s.phase=="owner" and (not _index(s.contract.get("game"),C.TITLES.size()) or s.actor!=s.contract.owner):return false
	if s.market_open!=(s.practice<0 and s.phase in ["bet","brief","countdown","live"]):return false
	if not s.market_open:return s.bets.is_empty()
	return _tickets(s,s.bets,true)

static func _tickets(s: Dictionary,tickets: Array,open: bool) -> bool:
	var count=s.seats.size()
	if _members(s.contest.get("sides"),count).is_empty() or tickets.size()>count:return false
	var seen=[]
	for ticket in tickets:
		if not ticket is Dictionary or not _index(ticket.get("seat"),count) or ticket.seat in seen:return false
		if not _index(ticket.get("pick"),s.contest.sides.size(),-1):return false
		if not _index(ticket.get("amount"),1<<27) or (ticket.pick==-1)!=(ticket.amount==0):return false
		if not ticket.get("loan") is bool or not ticket.get("private") is bool:return false
		if ticket.amount>0:
			if ticket.amount<C.MIN_STAKE or not B.can_back(s,s.contest.sides,ticket.seat,ticket.pick):return false
			if ticket.private!=B.private_pick(s,s.contest.sides,ticket.seat,ticket.pick):return false
			if ticket.loan and (ticket.private or (open and B.account(s,ticket.seat).debt!=B.debt_due())):return false
		elif ticket.loan or ticket.private:return false
		seen.append(ticket.seat)
	return true

const Rent=B.Bills.Rent

static func _claims(s: Dictionary,slip: Dictionary) -> bool:
	# A format-2 save written before itemized claims has aggregate rent only.
	if not slip.has("claims"):return true
	var data=slip.claims
	var n=s.seats.size()
	if not data is PackedInt32Array or data.size()%Rent.size()!=0 or data.size()>n*Rent.size():return false
	if data.is_empty():return true
	var net=PackedInt32Array()
	var bounties=PackedInt32Array()
	net.resize(n)
	bounties.resize(n)
	for k in range(0,data.size(),Rent.size()):
		var guest=data[k+Rent.GUEST]
		var owner=data[k+Rent.OWNER]
		var site=data[k+Rent.LOT]
		var rent=data[k+Rent.BASE]
		var paid=data[k+Rent.PAID]
		var saved=data[k+Rent.SAVED]
		var bonus=data[k+Rent.BOUNTY]
		var tied=data[k+Rent.TIE]
		if not _index(guest,n) or not _index(owner,n) or B.same(s,guest,owner):return false
		if not _index(site,C.SPACES,-1) or site%4==0 or rent<=0 or tied not in [0,1]:return false
		if saved not in [0,rent] or paid<0 or paid>rent*(1 if tied else C.CHALLENGE_MULT):return false
		if bonus not in [0,C.BOUNTY] or (bonus and not saved) or (saved and (paid or tied)):return false
		net[owner]+=paid
		net[guest]-=paid
		bounties[guest]+=bonus
	for i in n:
		if slip.rows[i][B.Entry.RENT]!=net[i] or slip.rows[i][B.Entry.BOUNTY]!=bounties[i]:return false
	return true

static func _receipts(s: Dictionary) -> bool:
	if not s.get("receipts") is Array or s.receipts.size()>B.Bills.LEGACY_RECENT:return false
	if not s.get("archive",[]) is Array or B.Bills.count(s)>B.Bills.MAX_ENTRIES:return false
	if s.get("archive",[]).size()>0 and s.receipts.size()!=B.RECEIPT_LIMIT:return false
	var n=s.seats.size()
	for idx in B.Bills.count(s):
		var slip=B.Bills.get_bill(s,idx)
		if not slip is Dictionary or not _index(slip.get("game"),C.TITLES.size()):return false
		if not _ints(slip,["total","fee","round","proxy","rig"]):return false
		if not _index(slip.get("course",0),4) or not _index(slip.round,s.round+1,1):return false
		if not _index(slip.proxy,n,-1) or not _index(slip.rig,n,-1):return false
		if not slip.get("voided") is bool or not slip.get("finale") is bool:return false
		if _members(slip.get("sides"),n).is_empty() or not _distinct(slip.get("winners"),slip.sides.size()):return false
		if slip.winners.is_empty() or not slip.get("rows") is Array or slip.rows.size()!=n:return false
		var staked=0
		for row in slip.rows:
			if not row is PackedInt32Array or row.size()!=B.Entry.size():return false
			if not _index(row[B.Entry.PICK],slip.sides.size(),-1):return false
			if not _index(row[B.Entry.PERSONAL],2) or row[B.Entry.STAKE]<0:return false
			staked+=row[B.Entry.STAKE]
			var net=row[B.Entry.BET]
			if row[B.Entry.PERSONAL]:net=maxi(0,net)
			for k in range(B.Entry.INTEREST,B.Entry.NET):net+=row[k]
			if row[B.Entry.NET]!=net:return false
		if staked!=slip.total or slip.fee<0 or slip.fee>slip.total:return false
		if not _claims(s,slip):return false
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
	return header(s) and _public(s)

# Exactly the same course and participant rules for snapshots, local
# checkpoints and kept replays. A replay has no economic or turn state.
static func playable(c: Dictionary,n: int,duo: bool) -> bool:
	if not _index(c.get("game"),C.TITLES.size()) or not _ints(c,["rig","proxy","skill","district","seed","cut"]):return false
	for flag in ["twist","special","finale"]:
		if not c.get(flag) is bool:return false
	# Prior saves retain the terms that were offered when the market opened.
	if c.has("matched") and (not c.matched is bool or c.matched!=(c.finale or n==2)):return false
	var roster=_members(c.get("sides"),n)
	if roster.is_empty() or not c.get("roster") is Array or roster!=c.get("roster") or not c.get("hosts") is Array:return false
	if c.finale and roster.size()!=n or not c.finale and roster.size()!=2:return false
	var size=c.sides[0].size()
	for pair in c.sides:
		if pair.size()!=size:return false
		if c.finale and duo:
			if pair!=[2*(pair[0]/2),2*(pair[0]/2)+1]:return false
		elif size==2 and c.game!=2:return false
	if c.hosts.size()>3 or not _index(c.cut,C.HOUSE_LIMIT+1):return false
	for owner in c.hosts:
		if not _index(owner,n):return false
	for actor in [c.rig,c.proxy]:
		if actor!=-1 and actor not in roster:return false
	if not _index(c.district,C.DISTRICTS.size()) or not _index(c.skill,C.DIFFICULTY.size()):return false
	if c.finale:return c.rig==-1 and c.proxy==-1
	if (c.rig==roster[1])==(c.proxy==roster[1]):return false
	if c.proxy!=-1 and c.rig!=-1:return false
	if c.proxy>=0:return c.hosts==[c.proxy]
	return c.hosts.is_empty() and c.cut==0

static func _contest(s: Dictionary) -> bool:
	if s.phase not in ["bet","brief","countdown","live","result","finish"]:return true
	var c=s.contest
	var n=s.seats.size()
	if not playable(c,n,s.duo) or c.skill!=s.skill:return false
	var roster=c.roster
	if c.finale:
		if not s.desk.is_empty():return false
		if s.phase=="finish" and s.practice<0 and s.round!=s.rounds:return false
	else:
		if s.phase=="finish":return false
		if roster!=[s.contract.get("guest"),s.contract.get("owner")]:return false
		if c.proxy>=0 and c.cut!=s.contract.get("cut",-1):return false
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
		if a.shots.size()>Wire.SHOT_CAP or a.pads!=base.pads:return false
		for k in a.cars.size():
			var car=a.cars[k]
			if car.rig!=base.cars[k].rig:return false
			if car.crew!=base.cars[k].crew or car.side!=k:return false
			if car.driver!=car.crew[-1 if a.swap else 0] or car.gunner!=car.crew[0 if a.swap else -1]:return false
			if car.has("hold_aim") or car.has("hold_fire"):
				if car.crew.size()!=2 or not car.get("hold_fire") is bool or not car.get("hold_aim") is Vector2:return false
		for shot in a.shots:
			if not _shape({"p":Vector2.ZERO,"v":Vector2.ZERO,"side":0,"life":0.0},shot) or not _index(shot.side,a.cars.size()):return false
	var packed=Wire.pack(a)
	if not Wire.valid(a,packed[0],packed[1]):return false
	if s.phase in ["result","finish"]:return _settled(s)
	return true

static func _ledger(totals: Dictionary,count: int) -> bool:
	for seat in totals:
		if not _index(seat,count) or not totals[seat] is int:return false
	return true

static func _settled(s: Dictionary) -> bool:
	var c=s.contest
	var n=s.seats.size()
	var r=s.settlement
	if not _index(r.get("winner"),c.sides.size()) or not r.get("tie") is bool:return false
	if not r.get("pool") is Dictionary or not r.get("deals") is Array or not r.get("prizes") is Dictionary:return false
	var stats=Arena.standings(s.arena)
	if r.get("stats")!=stats or r.winner!=stats.sides.front() or r.tie!=(stats.winners.size()>1):return false
	var first=[]
	for side in stats.winners:first.append_array(c.sides[side])
	if first!=s.finalists:return false
	if s.practice>=0:
		return r.pool.is_empty() and r.prizes.is_empty() and r.deals.is_empty() and s.receipts.is_empty()
	var pool=r.pool
	if not _shape({"tickets":[],"net":{},"hosts":{},"fee":0,"total":0,"voided":true},pool):return false
	if not _ledger(r.prizes,n) or not _ledger(pool.hosts,n) or not _ledger(pool.net,n):return false
	if not _tickets(s,pool.tickets,false):return false
	# Compare the closed ticket book to the same integer arithmetic used
	# to pay it. Loans have since been repaid or reversed, so we never
	# compare old tickets against the new wallet's available balance.
	var expected=B.pool(pool.tickets,-1 if r.tie else r.winner,c.hosts,c.cut,c.get("matched",false))
	if pool.total!=expected.total or pool.fee!=expected.fee or pool.voided!=expected.voided:return false
	if pool.net.size()!=pool.tickets.size():return false
	for ticket in pool.tickets:
		var gain=expected.bonus.get(ticket.seat,0) if ticket.pick==r.winner else expected.refunds.get(ticket.seat,0)-ticket.amount
		if pool.net.get(ticket.seat)!=(0 if pool.voided else gain):return false
	var weights={}
	for host in c.hosts:weights[host]=weights.get(host,0)+1
	var minimum=C.HOST_GUARANTEE if c.proxy>=0 else 0
	if pool.hosts!=B.split(maxi(expected.fee,minimum),weights):return false
	var claims=s.overflow if c.finale else [s.contract]
	if r.deals.size()!=claims.size():return false
	for j in claims.size():
		var deal=r.deals[j]
		var claim=claims[j]
		if not deal is Dictionary or deal.get("guest")!=claim.guest or deal.get("owner")!=claim.owner:return false
		if deal.get("lot")!=claim.lot or not _ints(deal,["amount","base","saved","bounty"]):return false
		if deal.base!=claim.amount or not deal.get("tie") is bool:return false
	# A results panel, wallet delta and receipt must describe one event.
	if s.receipts.is_empty():return false
	var book={"round":s.round,"contest":c,"settlement":r,"seats":s.seats,"receipts":[]}
	B.record_receipt(book)
	var latest=book.receipts.front()
	if not s.receipts.front().has("course"):latest.erase("course")
	if not s.receipts.front().has("claims"):latest.erase("claims")
	return latest==s.receipts.front()

static func desk(d: Dictionary,n: int) -> bool:
	if not _index(d.get("window"),C.CALL_TIMES.size()) or not d.get("until") is float or not is_finite(d.until):return false
	if not d.get("picks") is Dictionary or d.get("phase") not in ["open","watch","reveal","done"]:return false
	for i in d.picks:
		if not _index(i,n) or not _index(d.picks[i],2):return false
	if d.phase=="reveal":
		if not _index(d.get("winner"),2,-1) or not _shape([0,0],d.get("gains")):return false
	return d.phase!="watch" or _shape([0,0],d.get("base"))
