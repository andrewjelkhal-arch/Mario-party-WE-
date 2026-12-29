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

static func rent(s: Dictionary, index: int) -> int:
	var lot = s.lots[index]
	var base = C.space(index).rent + C.LEVEL_RENT[lot.level]
	return base * (C.SET_MULTIPLIER if set_owned(s,index) else 1)

static func next_rent(s: Dictionary,index: int) -> int:
	var level=mini(C.MAX_LEVEL,s.lots[index].level+1)
	return (C.space(index).rent+C.LEVEL_RENT[level])*(C.SET_MULTIPLIER if set_owned(s,index) else 1)

static func nearby(s: Dictionary,index: int) -> int:
	var rivals=0
	for seat in s.seats.size():
		if same(s,seat,s.lots[index].owner):
			continue
		var ahead=posmod(index-s.seats[seat].pos,C.SPACES)
		if ahead>0 and ahead<=C.DIE:
			rivals+=1
	return rivals

## Once per wallet in a permit round. Offer in the existing roll window.
## No new phase or bonus currency. Put the busiest approach first.
static func projects(s: Dictionary,i: int) -> Array:
	if s.round not in C.PERMIT_ROUNDS or s.practice>=0:
		return []
	for k in s.number:
		if same(s,s.round_order[k],i):
			return []
	var options=[]
	for j in portfolio(s,i):
		var level=s.lots[j].level
		if level<C.MAX_LEVEL and account(s,i).cash>=C.UPGRADE_COST[level]:
			options.append(j)
	options.sort_custom(func(a,b):
		var traffic=nearby(s,a)-nearby(s,b)
		if traffic!=0: return traffic>0
		var income=next_rent(s,a)-next_rent(s,b)
		return income>0 if income else a<b)
	return options

static func cut(s: Dictionary, index: int) -> int:
	if index < 0:
		return C.HOUSE_BASE
	var bonus = C.SET_CUT if set_owned(s,index) else 0
	return mini(C.HOUSE_LIMIT,C.HOUSE_BASE + C.HOUSE_LEVEL * s.lots[index].level + bonus)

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
	var paid=transfer(s,guest,owner,due)
	s.seats[owner].rent+=paid
	account(s,guest).rent_paid+=paid
	return paid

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

static func can_back(sides: Array, i: int, pick: int) -> bool:
	var own = side_of(sides,i)
	return pick >= 0 and pick < sides.size() and (own == -1 or own == pick)

static func private_pick(s: Dictionary, sides: Array, i: int, pick: int) -> bool:
	if not s.duo or side_of(sides,i) >= 0:
		return false
	var partner = side_of(sides,i ^ 1)
	return partner >= 0 and partner != pick

static func ceiling(s: Dictionary, sides: Array, i: int, pick: int) -> int:
	if not s.market_open or not bet_of(s,i).is_empty() or not can_back(sides,i,pick):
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

static func pool(tickets: Array, winner: int, hosts: Array, pct: int) -> Dictionary:
	var winners = {}
	var losers = 0
	var total = 0
	for bet in tickets:
		total += bet.amount
		if bet.pick == winner and bet.amount>0:
			winners[bet.seat] = bet.amount
		else:
			losers += bet.amount
	var voided = winners.is_empty() or losers == 0
	var fee = 0 if voided or hosts.is_empty() else losers * clampi(pct,0,C.HOUSE_LIMIT) / 100
	var bonus = split(losers-fee, winners) if not voided else {}
	return {"total":total,"fee":fee,"voided":voided,"bonus":bonus}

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
	var estimate=pool(tickets,pick,s.contest.hosts,s.contest.cut)
	var loan=borrowing(s,s.contest.sides,i,pick) if actual.is_empty() else actual.loan
	var interest=debt_due()-C.LOAN if loan and not estimate.voided else 0
	var profit=estimate.bonus.get(i,0)
	return {"voided":estimate.voided,"profit":profit,"fee":estimate.fee,
		"interest":interest,"after_interest":profit-interest}

static func settle(s: Dictionary, winner: int, hosts: Array, pct: int, floor_fee: int = 0) -> Dictionary:
	if not s.market_open:
		return {}
	s.market_open = false
	var payments=pool(s.bets,winner,hosts,pct)
	var total=payments.total
	var voided=payments.voided
	var fee=payments.fee
	var bonus=payments.bonus
	var net = {}
	for b in s.bets:
		var seat = b.seat
		var backed = b.pick == winner
		var profit = bonus.get(seat,0)
		net[seat] = 0 if voided else (profit if backed else -b.amount)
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
				s.seats[seat].big_win = maxi(s.seats[seat].big_win,profit)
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
enum Entry {PICK,STAKE,PERSONAL,BET,INTEREST,HOUSE,PRIZE,RENT,BOUNTY,NET}
const RECEIPT_LIMIT=8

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
	for deal in r.deals:
		rows[deal.owner][Entry.RENT]+=deal.amount
		rows[deal.guest][Entry.RENT]-=deal.amount
		rows[deal.guest][Entry.BOUNTY]+=deal.bounty
	for row in rows:
		var wager=row[Entry.BET]
		row[Entry.NET]=maxi(0,wager) if row[Entry.PERSONAL] else wager
		for offset in range(Entry.INTEREST,Entry.NET):
			row[Entry.NET]+=row[offset]
	s.receipts.push_front({"round":s.round,"game":c.game,"finale":c.finale,"proxy":c.proxy,
		"course":int(c.get("twist",false))+int(c.get("special",false))*2,
		"rig":c.rig,"sides":c.sides,"winners":r.stats.winners,"rows":rows,
		"total":pool_info.total,"fee":pool_info.fee,"voided":pool_info.voided})
	if s.receipts.size()>RECEIPT_LIMIT:s.receipts.pop_back()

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
