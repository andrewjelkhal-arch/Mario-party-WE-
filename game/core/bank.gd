extends RefCounted
## No random draws or floating point currency. Every transfer happens here on
## the authority. A market escrows stakes exactly once and closes atomically.
const C = preload("res://core/config.gd")

static func book(count: int, duo: bool, cast: Array = []) -> Dictionary:
	assert(C.allowed(count, duo))
	var s = {"duo":duo, "seats":[], "accounts":[], "lots":[], "bets":[], "market_open":false}
	for i in count:
		var face = cast[i] if i < cast.size() else i
		var team = i / 2 if duo else i
		s.seats.append({"name":C.CAST[face], "face":face, "team":team, "pos":0,
			"slush": C.BETRAYAL_BUDGET if duo else 0, "dodged":0, "big_win":0,
			"wins":0, "rent":0, "fees":0, "kos":0,"calls":0,"correct":0})
		if team >= s.accounts.size():
			var start=C.PAIR_CASH if duo else C.START_CASH
			s.accounts.append({"cash":start,"debt":0,"rent_paid":0,"prizes":0,
				"wagers":0,"interest":0,"history":[PackedInt32Array([start,0,0,0,0,0,0,0])]})
	for i in C.SPACES:
		s.lots.append({"owner":-1, "level":0})
	return s

static func account(s: Dictionary, i: int) -> Dictionary:
	return s.accounts[s.seats[i].team]

static func same(s: Dictionary, a: int, b: int) -> bool:
	return a >= 0 and b >= 0 and s.seats[a].team == s.seats[b].team

static func holder(s: Dictionary, team: int) -> int:
	return team * (2 if s.duo else 1)

static func value(s: Dictionary, index: int) -> int:
	var lot = s.lots[index]
	if lot.owner < 0:
		return 0
	var worth: int = C.space(index).cost
	for k in lot.level:
		worth += C.UPGRADE_COST[k]
	return worth

static func worth(s: Dictionary, seat: int) -> int:
	var wallet = account(s, seat)
	var total: int = wallet.cash - wallet.debt
	for j in C.SPACES:
		if same(s, s.lots[j].owner, seat):
			total += value(s, j)
	# A dice prediction is also escrow until the roll is revealed. Passing
	# is a negative pick. Both partners may have open tickets.
	if s.get("phase")=="market":
		for who in s.seats.size():
			if same(s,who,seat) and s.market.picks.get(who,-1)>=0:total+=C.PROP_COST
	for bet in s.bets:
		if not bet.private and same(s, bet.seat, seat):
			total += bet.amount
	return total

static func standing(s: Dictionary) -> Array:
	var rows = []
	for t in s.accounts.size():
		var i = holder(s,t)
		rows.append({"seat":i, "worth":worth(s,i)})
	rows.sort_custom(func(a,b): return a.worth > b.worth or (a.worth == b.worth and a.seat < b.seat))
	for j in rows.size():
		rows[j].rank=rows[j-1].rank if j and rows[j].worth==rows[j-1].worth else j+1
	return rows

## A stable row order makes the standings legible. It must never turn the
## first seat at a tied table into a target or an automatic match winner.
static func sole_leader(s: Dictionary) -> int:
	var rows=standing(s)
	return rows.front().seat if rows[1].rank!=1 else -1

static func champions(s: Dictionary) -> Array:
	var seats=[]
	for entry in standing(s):
		if entry.rank!=1: break
		seats.append(entry.seat)
		if s.duo: seats.append(entry.seat+1)
	return seats

static func portfolio(s: Dictionary, seat: int) -> Array:
	var indices = []
	for j in C.SPACES:
		if same(s, s.lots[j].owner, seat):
			indices.append(j)
	return indices

static func set_owned(s: Dictionary, index: int) -> bool:
	var owner = s.lots[index].owner
	if owner < 0:
		return false
	var start = index - index % 4
	for j in range(start+1, start+1+C.SET_SIZE):
		if not same(s, s.lots[j].owner, owner):
			return false
	return true

## A single trigger for the district celebration in the view, captions
## and sound. A subsequent upgrade or a return home is not a purchase.
static func acquisition(s: Dictionary) -> int:
	match s.phase:
		"move":
			var index=s.get("built",-1)
			if index>=0 and s.lots[index].level==0:return index
		"notice":
			if s.get("notice_key")=="deed":
				var index=s.seats[s.turn].pos
				if s.lots[index].level==0:return index
		"hammer":
			if s.sale.winner>=0:return s.sale.lot
	return -1

static func completed(s: Dictionary) -> bool:
	var j=acquisition(s)
	return j>=0 and set_owned(s,j)

static func holdings(s: Dictionary,seat: int,index: int) -> int:
	var count=0
	var start=index-index%4
	for j in range(start+1,start+1+C.SET_SIZE):
		if same(s,seat,s.lots[j].owner):count+=1
	return count

static func offer(s: Dictionary,i: int,index: int) -> Dictionary:
	# Show the amounts the deal will actually lock in, including the
	# bonus on the last deed of a set. Vacant plots have no paid floors.
	var lot=s.lots[index]
	var vacant=lot.owner<0
	var count=holdings(s,i,index)+int(vacant)
	var complete=count==C.SET_SIZE
	var level=0 if vacant else mini(lot.level+1,C.MAX_LEVEL)
	var price=C.space(index).cost if vacant else C.UPGRADE_COST[lot.level] if lot.level<C.MAX_LEVEL else 0
	return {"price":price,"left":account(s,i).cash-price,"owned":count,"complete":complete,
		"vacant":vacant,"level":level,"rivals":nearby(s,index,i),
		"rent":_rent(index,level,complete),"cut":_rate(level,complete)}

static func _rent(index: int,level: int,complete: bool) -> int:
	return (C.space(index).rent+C.LEVEL_RENT[level])*(C.SET_MULTIPLIER if complete else 1)

static func _rate(level: int,complete: bool) -> int:
	return mini(C.HOUSE_LIMIT,C.HOUSE_BASE+C.HOUSE_LEVEL*level+(C.SET_CUT if complete else 0))

static func rent(s: Dictionary, index: int) -> int:
	return _rent(index,s.lots[index].level,set_owned(s,index))

static func next_rent(s: Dictionary,index: int) -> int:
	return _rent(index,mini(C.MAX_LEVEL,s.lots[index].level+1),set_owned(s,index))

static func cut(s: Dictionary, index: int) -> int:
	return C.HOUSE_BASE if index<0 else _rate(s.lots[index].level,set_owned(s,index))

static func nearby(s: Dictionary,index: int,owner: int=-1) -> int:
	if owner<0:owner=s.lots[index].owner
	var rivals=0
	for seat in s.seats.size():
		if same(s,seat,owner):continue
		var ahead=posmod(index-s.seats[seat].pos,C.SPACES)
		if ahead>0 and ahead<=C.DIE:rivals+=1
	return rivals

# Traffic is a count of rivals within one legal roll, using public
# positions only. Ties go to the first vacancy ahead on the owner's route.
static func _vacancy(s: Dictionary,i: int,minimum: int,nearest: bool=false) -> int:
	var balance=account(s,i).cash
	var chosen=-1
	var best=minimum-1
	for step in range(1,C.SPACES+1):
		var j=posmod(s.seats[i].pos+step,C.SPACES)
		if j%4==0 or s.lots[j].owner>=0 or C.space(j).cost>balance:continue
		if nearest:return j
		var traffic=nearby(s,j,i)
		if traffic>best:
			best=traffic
			chosen=j
	return chosen

# Expansion into a district where this wallet is the only landlord.
static func _expansion(s: Dictionary,i: int) -> int:
	var balance=account(s,i).cash
	var chosen=-1
	var best_count=0
	var best_traffic=0
	for start in range(0,C.SPACES,4):
		var owned=holdings(s,i,start+1)
		if owned==0 or owned>=C.SET_SIZE or C.space(start+1).cost>balance:continue
		var empty=[]
		for j in range(start+1,start+1+C.SET_SIZE):
			if s.lots[j].owner<0:empty.append(j)
		if owned+empty.size()!=C.SET_SIZE:continue
		for j in empty:
			var traffic=nearby(s,j,i)
			if owned<best_count or (owned==best_count and traffic<best_traffic):continue
			if chosen>=0 and owned==best_count and traffic==best_traffic and rent(s,j)<=rent(s,chosen):continue
			chosen=j
			best_count=owned
			best_traffic=traffic
	return chosen

## Once per wallet in a permit round. Use the existing roll window.
## A set completion comes first, followed by a busy floor or the new deed.
static func projects(s: Dictionary,i: int,include_site: bool=true,legacy: bool=false) -> Array:
	if s.round not in C.PERMIT_ROUNDS or s.practice>=0:
		return []
	for k in s.number:
		if same(s,s.round_order[k],i):return []
	var options=[]
	var lots=portfolio(s,i)
	for j in lots:
		var level=s.lots[j].level
		if level<C.MAX_LEVEL and account(s,i).cash>=C.UPGRADE_COST[level]:
			options.append(j)
	options.sort_custom(func(a,b):
		var traffic=nearby(s,a)-nearby(s,b)
		if traffic!=0:return traffic>0
		var income=next_rent(s,a)-next_rent(s,b)
		return income>0 if income else a<b)
	if include_site:
		var traffic=not legacy and s.seats.size()>=C.BUSY_MIN_PLAYERS
		var site=_vacancy(s,i,0,not traffic) if lots.is_empty() else _expansion(s,i)
		if site>=0:
			var priority=options.is_empty() or holdings(s,i,site)==C.SET_SIZE-1 or nearby(s,options.front())<C.BUSY_APPROACH
			options.insert(0 if priority else 1,site)
		elif traffic and s.round>=C.TRAFFIC_PERMIT_FROM and not options.is_empty():
			# In an existing permit window, offer a busy vacancy to a
			# wallet still missing a first house choice. No free deed.
			var hosted=Bills.served(s)
			if i not in hosted or (s.duo and (i^1) not in hosted):
				site=_vacancy(s,i,C.BUSY_APPROACH)
				if site>=0:options.push_front(site)
	return options

## The leading venue can change on the next turn. Project one purchase
## or floor using exactly the same ranking and cut rules as settlement.
static func venue(s: Dictionary,site: int=-1,buyer: int=-1) -> Dictionary:
	var best=-1
	var leader={}
	for offset in C.DISTRICTS.size():
		var district=(offset+s.round-1)%C.DISTRICTS.size()
		var owners=[]
		var floors=0
		var highest=0
		for j in range(district*4+1,district*4+1+C.SET_SIZE):
			var lot=s.lots[j]
			var owner=lot.owner
			var level=lot.level
			if j==site:
				if owner<0:owner=buyer
				elif same(s,owner,buyer):level=mini(level+1,C.MAX_LEVEL)
			if owner>=0:
				owners.append(owner)
				floors+=level
				highest=maxi(highest,level)
		var rank=floors*(C.SET_SIZE+1)+owners.size()
		if rank<=best:continue
		best=rank
		var complete=owners.size()==C.SET_SIZE and owners.all(func(i):return same(s,i,owners[0]))
		var rate=_rate(highest,complete) if not owners.is_empty() else 0
		leader={"district":district,"owners":owners,"cut":rate,"floors":floors}
	return leader

static func buy(s: Dictionary, i: int, index: int) -> bool:
	if index < 0 or index >= C.SPACES or index % 4 == 0 or s.lots[index].owner >= 0:
		return false
	var cost = C.space(index).cost
	var a = account(s,i)
	if a.cash < cost:
		return false
	a.cash -= cost
	s.lots[index].owner = i
	return true

static func upgrade(s: Dictionary, i: int, index: int, grant: bool = false) -> bool:
	if index < 0 or index >= C.SPACES:
		return false
	var lot = s.lots[index]
	if not same(s,i,lot.owner) or lot.level >= C.MAX_LEVEL:
		return false
	var cost = 0 if grant else C.UPGRADE_COST[lot.level]
	var a = account(s,i)
	if a.cash < cost:
		return false
	a.cash -= cost
	lot.level += 1
	return true

static func debit(s: Dictionary, i: int, amount: int) -> int:
	var a = account(s, i)
	var paid = clampi(amount,0,a.cash)
	a.cash -= paid
	return paid

static func credit(s: Dictionary, i: int, amount: int) -> int:
	if amount <= 0:
		return 0
	var a = account(s,i)
	var paid = mini(amount,a.debt)
	a.debt -= paid
	a.cash += amount - paid
	return amount - paid

static func transfer(s: Dictionary, i: int, j: int, amount: int) -> int:
	if same(s,i,j):
		return 0
	var paid = debit(s,i,amount)
	credit(s,j,paid)
	return paid

## Record a closed round only. Unsettled bets and incomplete duels never
## become permanent results. The last line captures civic events and changes
## in asset value, including swaps. Shopping at cost has no effect on net.
static func close_round(s: Dictionary) -> void:
	for team in s.accounts.size():
		var idx=holder(s,team)
		var wallet=s.accounts[team]
		var collected=s.seats[idx].rent
		var fees=s.seats[idx].fees
		if s.duo:
			collected+=s.seats[idx+1].rent
			fees+=s.seats[idx+1].fees
		var net=worth(s,idx)
		var city=net-wallet.history[0][0]-collected+wallet.rent_paid-fees-wallet.wagers-wallet.prizes+wallet.interest
		wallet.history.append(PackedInt32Array([net,collected,-wallet.rent_paid,fees,wallet.wagers,wallet.prizes,-wallet.interest,city]))

static func pay_rent(s: Dictionary,guest: int,owner: int,due: int) -> int:
	var claim={"guest":guest,"owner":owner,"amount":due}
	pay_rents(s,[claim])
	return claim.amount

## One finishing rank at a time. Capture every outgoing payment before
## crediting anyone at this rank. Tied entrants cannot bootstrap a loop of
## payments. Both partners draw from a single proportional budget.
static func pay_rents(s: Dictionary,claims: Array) -> void:
	var wallets={}
	for claim in claims:
		var guest=claim.guest
		if claim.amount<=0 or same(s,guest,claim.owner):
			claim.amount=0
			continue
		var team=s.seats[guest].team
		if not wallets.has(team):wallets[team]={}
		wallets[team][guest]=claim.amount
	var paid={}
	for team in wallets:
		var weights=wallets[team]
		var due=0
		for value in weights.values():due+=value
		var cash=debit(s,holder(s,team),due)
		s.accounts[team].rent_paid+=cash
		paid.merge(weights if cash==due else split(cash,weights))
	for claim in claims:
		if claim.amount<=0:continue
		var payment=paid[claim.guest]
		claim.amount=payment
		credit(s,claim.owner,payment)
		s.seats[claim.owner].rent+=payment

static func debt_due() -> int:
	return C.LOAN + C.LOAN * C.INTEREST / 100

static func loan_available(s: Dictionary, i: int) -> bool:
	var a = account(s,i)
	return a.debt == 0 and a.cash * C.MAX_STAKE_PCT / 100 < C.MIN_STAKE

static func open_market(s: Dictionary) -> void:
	assert(not s.market_open)
	s.bets = []
	s.market_open = true

static func bet_of(s: Dictionary, i: int) -> Dictionary:
	for b in s.bets:
		if b.seat == i:
			return b
	return {}

static func side_of(sides: Array, i: int) -> int:
	for k in sides.size():
		if i in sides[k]:
			return k
	return -1

## A hired temp gets no input from the landlord. With another possible
## bettor the landlord can cover the risk of collecting no rent. A
## two-seat table has nobody else who can take the temp's side.
static func temp_watches(s: Dictionary,i: int) -> bool:
	var c=s.get("contest",{})
	if i<0 or s.seats.size()<=2 or not c is Dictionary:return false
	return c.get("proxy") is int and c.proxy==i and c.get("rig") is int and c.rig==-1 \
		and c.get("finale") is bool and not c.finale and c.get("hosts") is Array and c.hosts==[i]

static func can_back(s: Dictionary,sides: Array, i: int, pick: int) -> bool:
	var own = side_of(sides,i)
	return pick >= 0 and pick < sides.size() and (own == -1 or own == pick or temp_watches(s,i))

static func private_pick(s: Dictionary, sides: Array, i: int, pick: int) -> bool:
	if not s.duo or side_of(sides,i) >= 0:
		return false
	var partner = side_of(sides,i ^ 1)
	return partner >= 0 and partner != pick

static func ceiling(s: Dictionary, sides: Array, i: int, pick: int) -> int:
	if not s.market_open or not bet_of(s,i).is_empty() or not can_back(s,sides,i,pick):
		return 0
	if private_pick(s,sides,i,pick):
		return s.seats[i].slush
	var locked = 0
	for b in s.bets:
		if not b.private and same(s,i,b.seat):
			locked += b.amount
	var room: int = account(s,i).cash + locked
	if locked == 0 and loan_available(s,i):
		room += C.LOAN
	return maxi(0,room * C.MAX_STAKE_PCT / 100 - locked)

## A borrowed ticket is a separate command. A late packet or a partner
## spending first must never turn a cash bet into debt, or vice versa.
static func borrowing(s: Dictionary, sides: Array, i: int, pick: int) -> bool:
	return not private_pick(s,sides,i,pick) and loan_available(s,i) and ceiling(s,sides,i,pick)>=C.MIN_STAKE

static func stake(s: Dictionary, sides: Array, i: int, pick: int, amount: int, borrow: bool=false) -> bool:
	if i < 0 or i >= s.seats.size() or not s.market_open or not bet_of(s,i).is_empty():
		return false
	if amount == 0:
		if borrow: return false
		s.bets.append({"seat":i, "pick":-1, "amount":0, "private":false, "loan":false})
		return true
	if amount < C.MIN_STAKE or amount > ceiling(s,sides,i,pick):
		return false
	var separate = private_pick(s,sides,i,pick)
	var loan = borrowing(s,sides,i,pick)
	if loan!=borrow:
		return false
	if separate:
		s.seats[i].slush -= amount
	else:
		var a = account(s,i)
		if loan:
			a.cash += C.LOAN
			a.debt += debt_due()
		a.cash -= amount
	s.bets.append({"seat":i, "pick":pick, "amount":amount, "private":separate, "loan":loan})
	return true

## Largest-remainder allocation conserves every last chip. Equal remainders go
## by lower seat number, independent of RPC arrival order.
static func split(total: int, weights: Dictionary) -> Dictionary:
	var result = {}
	var sum = 0
	for w in weights.values():
		sum += w
	if sum == 0:
		return result
	var fractions = []
	var remainder = total
	for i in weights:
		var product: int = total * weights[i]
		result[i] = product / sum
		remainder -= result[i]
		fractions.append([product % sum, i])
	fractions.sort_custom(func(a,b): return a[0]>b[0] or (a[0]==b[0] and a[1]<b[1]))
	for n in remainder:
		result[fractions[n][1]] += 1
	return result

static func pool_fee(total: int, backed: int, hosts: Array, pct: int) -> int:
	if hosts.is_empty() or backed<=0 or backed>=total:return 0
	return (total-backed)*clampi(pct,0,C.HOUSE_LIMIT)/100

static func guarantee(c: Dictionary) -> int:
	return C.HOST_GUARANTEE if c.get("proxy",-1)>=0 else 0

# When everyone must back their own side, pay only matching stakes.
# Cap each opposing SIDE once. Two tickets sharing a side can never
# collect twice the cap. Split its excess by the original stake weights.
static func excess(tickets: Array,winner: int,backed: int) -> Dictionary:
	var opponents={}
	for bet in tickets:
		if bet.pick==winner or bet.amount<=0:continue
		if not opponents.has(bet.pick):opponents[bet.pick]={}
		opponents[bet.pick][bet.seat]=bet.amount
	var refunds={}
	for stake in opponents.values():
		var total=0
		for value in stake.values():total+=value
		if total>backed:refunds.merge(split(total-backed,stake))
	return refunds

static func pool(tickets: Array,winner: int,hosts: Array,pct: int,matched: bool=false) -> Dictionary:
	var winners={}
	var backed=0
	var total=0
	for bet in tickets:
		total+=bet.amount
		if bet.pick==winner and bet.amount>0:
			winners[bet.seat]=bet.amount
			backed+=bet.amount
	var voided=backed==0 or backed==total
	var refunds=excess(tickets,winner,backed) if matched and not voided else {}
	var covered=total
	for value in refunds.values():covered-=value
	var fee=pool_fee(covered,backed,hosts,pct)
	var bonus=split(covered-backed-fee,winners) if not voided else {}
	return {"total":total,"fee":fee,"voided":voided,"bonus":bonus,"refunds":refunds}

static func house_now(s: Dictionary,winner: int) -> int:
	var c=s.contest
	if c.hosts.is_empty():return 0
	var estimate=pool(s.bets,winner,c.hosts,c.cut,c.get("matched",false))
	return maxi(estimate.fee,guarantee(c))

## Preview exactly what this pick would pay if no more players locked in.
## Uses the same largest-remainder split as settlement and never moves chips.
static func quote(s: Dictionary, i: int, pick: int, value: int) -> Dictionary:
	if not s.market_open or value<C.MIN_STAKE or pick<0:
		return {}
	var tickets=s.bets.duplicate()
	var actual=bet_of(s,i)
	if actual.is_empty():
		if value>ceiling(s,s.contest.sides,i,pick):
			return {}
		tickets.append({"seat":i,"amount":value,"pick":pick})
	elif actual.amount!=value or actual.pick!=pick:
		return {}
	var estimate=pool(tickets,pick,s.contest.hosts,s.contest.cut,s.contest.get("matched",false))
	var loan=borrowing(s,s.contest.sides,i,pick) if actual.is_empty() else actual.loan
	var interest=debt_due()-C.LOAN if loan and not estimate.voided else 0
	var profit=estimate.bonus.get(i,0)
	return {"voided":estimate.voided,"profit":profit,"fee":estimate.fee,
		"interest":interest,"after_interest":profit-interest,"risk":value+(debt_due()-C.LOAN if loan else 0)}

static func settle(s: Dictionary, winner: int, hosts: Array, pct: int, floor_fee: int = 0) -> Dictionary:
	if not s.market_open:
		return {}
	s.market_open = false
	var payments=pool(s.bets,winner,hosts,pct,s.get("contest",{}).get("matched",false))
	var total=payments.total
	var voided=payments.voided
	var fee=payments.fee
	var bonus=payments.bonus
	var net = {}
	for b in s.bets:
		var seat = b.seat
		var backed = b.pick == winner
		var profit = bonus.get(seat,0)
		var refund=payments.refunds.get(seat,0)
		net[seat] = 0 if voided else (profit if backed else refund-b.amount)
		if refund>0:
			if b.private:s.seats[seat].slush+=refund
			else:account(s,seat).cash+=refund
		if not voided:
			# A betrayal stake risks a personal allowance, never the shared
			# wallet. A winning bonus, like other income, reaches the wallet.
			account(s,seat).wagers+=profit if b.private else net[seat]
			if b.loan:
				account(s,seat).interest+=debt_due()-C.LOAN
		if voided or backed:
			if b.private:
				s.seats[seat].slush += b.amount
			else:
				account(s,seat).cash += b.amount
			if profit > 0:
				credit(s,seat,profit)
				var interest=debt_due()-C.LOAN if b.loan else 0
				s.seats[seat].big_win = maxi(s.seats[seat].big_win,profit-interest)
	# Reverse unused credit only after both partners have received refunds.
	if voided:
		for b in s.bets:
			if b.loan:
				var a = account(s,b.seat)
				a.cash -= C.LOAN
				a.debt -= debt_due()
	var host_weights = {}
	for seat in hosts:
		host_weights[seat] = host_weights.get(seat,0)+1
	var fees = split(maxi(fee,floor_fee),host_weights)
	for seat in fees:
		credit(s,seat,fees[seat])
		s.seats[seat].fees += fees[seat]
	var closing_tickets=s.bets
	s.bets = []
	return {"total":total,"voided":voided,"fee":fee,"hosts":fees,"net":net,"tickets":closing_tickets}

# Keep recent results compact enough to include even when a guest rejoins a
# 15-round match. Each line records one player's contribution to the wallet.
# A personal stake can be lost without reducing the shared balance.
const Bills=preload("res://core/receipts.gd")
const Entry=Bills.Entry
const RECEIPT_LIMIT=Bills.RECENT

# Only count excess returned to losing bettors. Winning stakes and
# whole-pool voids have their own labels. Works on compact old bills too.
static func returned(slip: Dictionary,seat: int=-1) -> int:
	if slip.is_empty() or slip.voided:return 0
	var amount=0
	for i in slip.rows.size():
		if seat>=0 and i!=seat:continue
		var row=slip.rows[i]
		if row[Entry.PICK] not in slip.winners:
			amount+=row[Entry.STAKE]+row[Entry.BET]
	return amount

static func record_receipt(s: Dictionary) -> void:
	var c=s.contest
	var r=s.settlement
	var pool_info=r.pool
	var rows=[]
	for i in s.seats.size():
		var row=PackedInt32Array()
		row.resize(Entry.size())
		row[Entry.PICK]=-1
		row[Entry.HOUSE]=pool_info.hosts.get(i,0)
		row[Entry.PRIZE]=r.prizes.get(i,0)
		rows.append(row)
	for ticket in pool_info.tickets:
		var row=rows[ticket.seat]
		row[Entry.PICK]=ticket.pick if ticket.amount>0 else -1
		row[Entry.STAKE]=ticket.amount
		row[Entry.PERSONAL]=int(ticket.private)
		row[Entry.BET]=pool_info.net.get(ticket.seat,0)
		if ticket.loan and not pool_info.voided:
			row[Entry.INTEREST]=C.LOAN-debt_due()
	var claims=PackedInt32Array()
	for deal in r.deals:
		claims.append_array(PackedInt32Array([deal.guest,deal.owner,deal.lot,deal.base,deal.saved,deal.amount,deal.bounty,int(deal.tie)]))
		rows[deal.owner][Entry.RENT]+=deal.amount
		rows[deal.guest][Entry.RENT]-=deal.amount
		rows[deal.guest][Entry.BOUNTY]+=deal.bounty
	for row in rows:
		var wager=row[Entry.BET]
		row[Entry.NET]=maxi(0,wager) if row[Entry.PERSONAL] else wager
		for offset in range(Entry.INTEREST,Entry.NET):
			row[Entry.NET]+=row[offset]
	Bills.append(s,{"round":s.round,"claims":claims,"game":c.game,"finale":c.finale,"proxy":c.proxy,
		"course":int(c.get("twist",false))+int(c.get("special",false))*2,
		"rig":c.rig,"sides":c.sides,"winners":r.stats.winners,"rows":rows,
		"total":pool_info.total,"fee":pool_info.fee,"voided":pool_info.voided})

# Show one change per local wallet in controller order. A partner may be
# on a different machine or controlled by a bot, but both totals count.
static func impacts(s: Dictionary,receipt: Dictionary,local: Array) -> Dictionary:
	var totals={}
	for seat in local:
		var team=s.seats[seat].team
		if totals.has(team):continue
		var main=holder(s,team)
		var delta=receipt.rows[main][Entry.NET]
		if s.duo:delta+=receipt.rows[main+1][Entry.NET]
		totals[team]=delta
	return totals

static func pending(s: Dictionary) -> Array:
	if s.get("phase")=="finish" or (s.get("phase")=="result" and s.contest.get("finale",false)):
		return []
	return s.get("overflow",[])
