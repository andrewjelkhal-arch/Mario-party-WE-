extends RefCounted
## One authoritative finite-state machine for couch, online and headless play.
## s is safe to replicate. Random state, deck order and pending inputs stay here.
const C = preload("res://core/config.gd")
const B = preload("res://core/bank.gd")
const Press=preload("res://core/press.gd")
const Arena = preload("res://arenas/contest.gd")
const Auction=preload("res://core/auction.gd")
const Ledger=preload("res://core/ledger.gd")
const DiceMarket=preload("res://core/dice_market.gd")
const Rotation=preload("res://core/rotation.gd")
var seated=[]
# A local preference. Never part of the guest protocol or a live simulation.
var extra_time=false
var extended=false
var sealed={}
var s: Dictionary
var rng = RandomNumberGenerator.new()
var deck = []
var finales = []
var last_finale = -1
var oldest_finale = -1
var duel_counts={}
var partners={}
var cont = ""
var decisive_at = {}
var previous_deck = -1
var orientations=[]
var venues={}

func start(count: int, duo: bool, rounds: int, seed_value: int, cast: Array = [], practice: int = -1, alternate: bool=false, skill: int=C.NORMAL, special: bool=false, openers: Array=[]) -> void:
	assert(C.allowed(count,duo) and C.rounds_valid(rounds))
	assert(practice>=-1 and practice<C.TITLES.size())
	rng.seed = seed_value
	deck.clear()
	finales.clear()
	duel_counts.clear()
	partners.clear()
	orientations.clear()
	venues.clear()
	seated=openers.duplicate()
	extended=false
	sealed={}
	oldest_finale = -1
	last_finale = -1
	previous_deck = -1
	s = B.book(count,duo,cast)
	s.merge({"epoch":0,"skill":clampi(skill,0,C.DIFFICULTY.size()-1),"round":1,"rounds":rounds,"turn":0,"number":0,"practice":practice,
		"sale":{},"next_sale":1,"duels":0,"played":0,"spotlight":false,"overflow":[],"actor":-1,"winner":-1,
		"from":0,"die":0,"title":"","body":"","flavor":"","log":[],"notice_key":"",
		"contest":{},"arena":{},"settlement":{},"receipts":[],"archive":[],"ledger":[],"contract":{},"market":{},"passed":false,
		"desk":{},"built":-1,"projects":[],"phase":"","timer":0.0,"duration":0.0,"priority":[],"round_order":[],"finalists":[],"champions":[]})
	if practice>=0:
		venues[practice]=int(alternate)+int(special)*2
		_finale(practice)
	else:
		s.priority=_draw_priority(openers)
		_round()

func _shuffle(a: Array) -> void:
	for i in range(a.size()-1,0,-1):
		var j = rng.randi_range(0,i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp

func _stage(phase: String, duration: float, actor: int = -1) -> void:
	extended=false
	if extra_time and not seated.is_empty():
		if phase in ["roll","buy","upgrade","rent","owner"]:
			extended=actor in seated
		elif phase=="sale":
			extended=s.sale.bidders.any(func(i):return i in seated)
		elif phase in ["bet","market","brief"]:
			extended=true
	if extended:duration*=C.LOCAL_WINDOW_SCALE
	s.phase = phase
	s.timer = duration
	s.duration = duration
	s.actor = actor
	s.epoch += 1
	decisive_at.clear()
	for i in s.seats.size():
		decisive_at[i] = C.BOT_TIME + rng.randf_range(0.0,C.BOT_TIME_VARIATION)

func _log(entry: String) -> void:
	s.log.push_front(entry)
	if s.log.size()>6:
		s.log.pop_back()

func _news(title: String, body: String, kind: String = "cash", after: String = "advance", long: bool = false) -> void:
	s.title = title
	s.body = body
	s.notice_key = kind
	cont = after
	_log(title+"   "+body)
	var short=s.seats.size()>=C.LARGE_TABLE and s.round>=C.FAST_NOTICE_FROM_ROUND
	var duration=C.FAST_NOTICE_SECONDS if short else C.NOTICE_SECONDS
	if short and s.seats.size()==C.MAX_PLAYERS and kind=="duel" and not s.contract.get("featured",true):
		duration=C.FULL_CLAIM_SECONDS
	_stage("notice",C.LONG_NOTICE if long else duration,s.turn)

# Draw the opening player among connected people. There is no waiting
# through a queue of bots on the first roll. Fill the rest of the ring in
# random wallet order. Every team acts once before any partner acts.
func _draw_priority(openers: Array) -> Array:
	var draw=RandomNumberGenerator.new()
	draw.seed=rng.seed ^ 0x22c74d31
	var seats=openers if not openers.is_empty() else range(s.seats.size())
	var first=seats[draw.randi_range(0,seats.size()-1)]
	var order=[first]
	var wallets=range(s.accounts.size())
	wallets.erase(s.seats[first].team)
	while not wallets.is_empty():
		var wallet=wallets.pop_at(draw.randi_range(0,wallets.size()-1))
		order.append(wallet*2+draw.randi_range(0,1) if s.duo else wallet)
	if s.duo:
		for j in s.accounts.size():order.append(order[j]^1)
	return order

func _round() -> void:
	s.spotlight = false
	s.round_order = []
	s.overflow = []
	s.number = 0
	# Reverse each adjacent pair of rounds. Across that pair everyone
	# has the same average turn. Give the middle two seats in a full
	# free-for-all priority before the quick match ends.
	var direction=1 if s.round%2==1 else -1
	var first=1-s.round
	if not s.duo and s.seats.size()==C.FULL_OPENERS.size():
		first=C.FULL_OPENERS[(s.round-1)%C.FULL_OPENERS.size()]
	for j in s.seats.size():
		s.round_order.append(s.priority[posmod(first+direction*j,s.seats.size())])
	_turn()

func _turn() -> void:
	s.turn = s.round_order[s.number]
	s.die = 0
	s.passed = false
	s.contract = {}
	s.built=-1
	s.sale={}
	s.projects=B.projects(s,s.turn)
	s.arena = {}
	s.contest = {}
	s.settlement = {}
	# After everyone has handled the die, take the wait out of a full
	# table. Never shorten a player's opportunity to invest.
	var fast=s.seats.size()>=C.LARGE_TABLE and s.round>=C.FAST_ROLL_FROM_ROUND and s.projects.is_empty()
	_stage("roll",C.FAST_ROLL_SECONDS if fast else C.ROLL_SECONDS,s.turn)

func _advance() -> void:
	var held=held_index(s)
	if held>=0:
		var through=hold_end(s,s.overflow[held])
		if not _reachable(through,B.Bills.served(s)):
			# Keep the cursor on the just-finished board turn. The stored
			# guest and locked rent, not the cursor, define this contest.
			s.contract=s.overflow.pop_at(held)
			s.contract.erase("waiting")
			s.contract.erase("through")
			s.contract.featured=true
			_challenge()
			return
	if not s.spotlight and s.round>=C.GUARANTEE_ROUND and s.number==s.seats.size()-1:
		if _city_lease():return
	s.number += 1
	if s.number == s.seats.size():
		_finale()
	else:
		_turn()

func _roll() -> void:
	s.die = rng.randi_range(1,C.DIE)
	s.from = s.seats[s.turn].pos
	s.passed = s.from+s.die>=C.SPACES
	var speedup=s.seats.size()==C.MAX_PLAYERS and s.round>=C.FULL_MOTION_FROM_ROUND and s.built<0
	_stage("move",C.motion_length(s.die)*(C.FULL_MOTION_SCALE if speedup else 1.0),s.turn)

func _arrive() -> void:
	# The initial snapshot contains the route for animation. Change wallet,
	# log and position together when all clients have seen the roll.
	s.seats[s.turn].pos=(s.from+s.die)%C.SPACES
	if s.passed:
		var prior=Ledger.capture(s)
		B.credit(s,s.turn,C.PAYDAY)
		Ledger.post(s,prior,Ledger.Kind.PAYDAY,s.turn)
		_log("%s passed Payday  +%d" % [s.seats[s.turn].name,C.PAYDAY])
	_land()

# Keep the opening round and the defining landlord choice at full length.
# Budget for up to ninety-six moves in a standard table of eight.
func _landing_time() -> float:
	if s.seats.size()<C.LARGE_TABLE or s.round<C.FAST_ROLL_FROM_ROUND:
		return C.DECISION_SECONDS
	return C.FULL_DECISION_SECONDS if s.seats.size()==C.MAX_PLAYERS else C.LARGE_DECISION_SECONDS

func _land() -> void:
	var i = s.turn
	var index = s.seats[i].pos
	var lot = s.lots[index]
	var space = C.space(index)
	match space.type:
		"lot":
			if lot.owner == -1:
				if B.account(s,i).cash < space.cost:
					if Auction.can_list(s,index):
						_list(index)
						return
					_news("Credit declined","%s needs %d more to buy %s." % [
						s.seats[i].name,space.cost-B.account(s,i).cash,space.name],"audit")
				else:
					_stage("buy",_landing_time(),i)
			elif B.same(s,lot.owner,i):
				if lot.level<C.MAX_LEVEL and B.account(s,i).cash>=C.UPGRADE_COST[lot.level]:
					_stage("upgrade",_landing_time(),i)
				else:
					_news("Home turf","%s keeps the keys to %s." % [s.seats[i].name,space.name],"home")
			else:
				_contract(lot.owner,index,B.rent(s,index),false)
				_stage("rent",_landing_time(),i)
		"civic":
			_civic(index)
		"event":
			_event()

func _list(index: int) -> void:
	sealed={}
	s.sale=Auction.listing(s,index,seated)
	s.next_sale=s.round+C.SALE_GAP
	_stage("sale",C.SALE_WINDOW)

func _hammer() -> void:
	var prior=Ledger.capture(s)
	var sold=Auction.settle(s,sealed)
	var lot=C.space(s.sale.lot)
	var text="%s stays on the market. No commission."%lot.name
	if sold:
		Ledger.post(s,prior,Ledger.Kind.AUCTION,s.sale.winner,s.sale.seller,s.sale.lot)
		text="%s takes %s for %d. %s earns %d."%[s.seats[s.sale.winner].name,lot.name,
			s.sale.price,s.seats[s.sale.seller].name,s.sale.commission]
	s.title="Sold!" if sold else "No bids"
	s.body=text
	_log(s.title+"   "+text)
	_stage("hammer",C.SALE_REVEAL)

func _civic(index: int) -> void:
	var name = s.seats[s.turn].name
	match index:
		0:
			_news("Payday","%s collects %d. The printers are still warm." % [name,C.PAYDAY])
		8:
			var prior=Ledger.capture(s)
			var amount = B.debit(s,s.turn,C.AUDIT)
			Ledger.post(s,prior,Ledger.Kind.TAX,s.turn)
			_news("Tax audit","%s wrote off a yacht as office supplies. Fine of %d." % [name,amount],"audit")
		16:
			Ledger.start_market(s)
			s.market={"picks":{},"dice":[],"high":false,"won":[]}
			if Ledger.next_roll_off(s):s.market.rival=DiceMarket.opponent(s)
			_stage("market",C.SIDE_SECONDS)
		24:
			var i = _targets().back()
			var prior=Ledger.capture(s)
			B.credit(s,i,C.BAILOUT)
			Ledger.post(s,prior,Ledger.Kind.RELIEF,i)
			_news("Too small to fail","%s gets a %d bailout for impeccable losses." % [s.seats[i].name,C.BAILOUT])

# Draw fairly among tied wallets, without disturbing the on-screen order.
# Never give both ends of the same transfer to one wallet.
func _targets() -> Array:
	var rows=B.standing(s)
	var rich=[]
	var poor=[]
	for entry in rows:
		if entry.rank==1: rich.append(entry.seat)
		if entry.worth==rows.back().worth: poor.append(entry.seat)
	_shuffle(rich)
	poor.erase(rich.front())
	_shuffle(poor)
	return [rich.front(),poor.front()]

func _event() -> void:
	if deck.is_empty():
		deck=range(C.EVENTS.size() if s.duo else C.EVENTS.size()-2)
		_shuffle(deck)
		if deck.back()==previous_deck:
			deck.push_front(deck.pop_back())
	var event = deck.pop_back()
	previous_deck = event
	var title = C.EVENTS[event]
	var i = s.turn
	var name = s.seats[i].name
	var body = ""
	var prior=Ledger.capture(s)
	var who=i
	var other=-1
	var target_lot=-1
	var second_lot=-1
	var places = B.standing(s)
	var targets=_targets() if event in [0,4,5] else []
	var top=targets[0] if targets else -1
	var last=targets[1] if targets else -1
	match event:
		0:
			who=top
			var amount = B.debit(s,top,B.account(s,top).cash*C.EVENT_CRASH_PCT/100)
			body = "%s loses %d in the crash. Perfect timing." % [s.seats[top].name,amount]
		1:
			var amount = B.debit(s,i,C.EVENT_EXPENSE)
			body = "Lunch with yourself? %s pays back %d." % [name,amount]
		2:
			B.credit(s,i,C.EVENT_GRANT)
			body = "%s gets a %d signing bonus for showing up." % [name,C.EVENT_GRANT]
		3:
			var amount = maxi(1,B.portfolio(s,i).size())*C.EVENT_DIVIDEND
			B.credit(s,i,amount)
			body = "%s earns %d in passive income. Exhausting." % [name,amount]
		4:
			who=top
			other=last
			var amount = B.transfer(s,top,last,C.EVENT_AWARD)
			body = "%s reluctantly hands %d to %s." % [s.seats[top].name,amount,s.seats[last].name]
		5:
			var a = B.portfolio(s,top)
			var b = B.portfolio(s,last)
			if not a.is_empty() and not b.is_empty():
				a.sort_custom(func(x,y): return B.value(s,x)>B.value(s,y))
				b.sort_custom(func(x,y): return B.value(s,x)<B.value(s,y))
				who=top
				other=last
				target_lot=a[0]
				second_lot=b[0]
				var temp = s.lots[a[0]].owner
				s.lots[a[0]].owner=s.lots[b[0]].owner
				s.lots[b[0]].owner=temp
				body = "%s and %s swap owners." % [C.space(a[0]).name,C.space(b[0]).name]
			else:
				who=last
				B.credit(s,last,C.EVENT_AWARD)
				body = "Deal scuttled. %s pockets a %d breakup fee." % [s.seats[last].name,C.EVENT_AWARD]
		6:
			var take = 0
			for row in places:
				take += B.transfer(s,row.seat,i,C.EVENT_CHARITY)
			body = "%s sells bad advice for %d. No refunds." % [name,take]
		7:
			for j in B.portfolio(s,i):
				if B.upgrade(s,i,j,true):
					target_lot=j
					body = "The city pays for a new floor at "+C.space(j).name+"."
					break
			if body.is_empty():
				B.credit(s,i,C.EVENT_AWARD)
				body = "%s sells the building permit for %d." % [name,C.EVENT_AWARD]
		8:
			other=i^1
			B.credit(s,i,C.EVENT_TEAM)
			body = "%s takes credit for %s's work. Team bonus of %d." % [name,s.seats[i^1].name,C.EVENT_TEAM]
		9:
			other=i^1
			var amount = B.debit(s,i,C.EVENT_TEAM)
			body = "%s blames %s. Both lose %d from the team fund." % [name,s.seats[i^1].name,amount]
	Ledger.post(s,prior,Ledger.Kind.EVENT,who,other,target_lot,second_lot,event)
	_news(title,body,"card","advance",true)

func _market_result() -> void:
	if s.phase!="market" or not s.market.dice.is_empty():return
	var dice=s.market.dice
	for _n in DiceMarket.rolls(s.market):
		dice.append(rng.randi_range(1,C.DIE))
	_close_forecast()

func _close_forecast() -> void:
	if s.phase!="market" or s.market.dice.size()!=DiceMarket.rolls(s.market):return
	var dice=s.market.dice
	var winner=DiceMarket.outcome(dice)
	s.market.high=winner==1
	for i in s.market.picks:
		var pick=s.market.picks[i]
		if pick<0:continue
		if winner==DiceMarket.TIE or pick==winner:
			# A returned stake was already this player's money. Only the
			# profit services debt. A push restores the exact wallet.
			B.account(s,i).cash+=C.PROP_COST
			if winner!=DiceMarket.TIE:
				B.credit(s,i,C.PROP_PAY-C.PROP_COST)
				s.market.won.append(i)
	var total=DiceMarket.total(dice)
	if s.market.has("rival"):
		var rival=s.market.rival
		Ledger.close_market(s,Ledger.Kind.ROLL_OFF,s.turn,rival,-1,DiceMarket.encode(dice))
		var title="Tie  •  stakes returned" if winner==DiceMarket.TIE else DiceMarket.label(s,winner)+" wins the roll"
		_news(title,"%s %d    /    %s %d"%[s.seats[s.turn].name,total,s.seats[rival].name,DiceMarket.total(dice,1)],"market","advance",true)
		return
	Ledger.close_market(s,Ledger.Kind.FORECAST,s.turn,-1,-1,total)
	_news("Market %s  •  %d" % ["up" if s.market.high else "down",total],
		"%d + %d + %d     /     %d correct predictions" % [dice[0],dice[1],dice[2],s.market.won.size()],"market","advance",true)

# The turn cursor stays put while a held challenge is heard. Point to
# the actual guest even when a different player rolled most recently.
static func visitor(s: Dictionary) -> int:
	var deal=s.get("contract",{})
	if s.phase=="owner" or deal.get("sponsored",false):return deal.get("guest",s.turn)
	return s.turn

# Guests settle in landing order even when a later claim is on standby.
static func held_index(s: Dictionary) -> int:
	if not s.spotlight:
		for k in s.overflow.size():
			if s.overflow[k].get("waiting",false):return k
	return -1

static func waiting(s: Dictionary) -> bool:
	return held_index(s)>=0

func _mixed() -> bool:
	return not seated.is_empty() and seated.size()<s.seats.size() and not s.get("lesson",false)

func _wait_limit() -> int:
	return C.standby(s.seats.size(),s.round,s.rounds,_mixed())

# Fix the last possible intervening turn at offer time, even across a
# disconnect. Old local saves had a two-turn deadline.
static func hold_end(s: Dictionary,d: Dictionary) -> int:
	var start=s.round_order.find(d.guest)
	return mini(s.seats.size()-1,d.get("through",start+C.MAX_DUEL_WAIT))

static func hold_turns(s: Dictionary,d: Dictionary) -> int:
	var start=s.round_order.find(d.guest)
	return maxi(0,hold_end(s,d)-maxi(s.number-1,start))

# A mixed table's first show includes a person. Later city leases are
# for first-time landlords only, and never force rent on a player's wallet.
# Real challenges always get first refusal on the round's one duel.
func _city_lease() -> bool:
	var debut=s.duels>0
	var guest: int
	var landlord: int
	if _mixed():
		var handled=B.Bills.served(s)
		var candidates=seated.filter(func(i):return i not in handled)
		if candidates.is_empty():return false
		var cpus=s.round_order.filter(func(i):return i not in seated and (not s.duo or (i^1) not in seated))
		if debut and cpus.is_empty():return false
		var person=candidates[rng.randi_range(0,candidates.size()-1)]
		if cpus.is_empty():
			# Every wallet has a human partner. Draw two rivals for the opener.
			var others=s.round_order.filter(func(i):return i in seated and not B.same(s,i,person))
			landlord=person
			guest=others[rng.randi_range(0,others.size()-1)]
		else:
			var bot=cpus[rng.randi_range(0,cpus.size()-1)]
			guest=bot if debut else person
			landlord=person if debut else bot
	else:
		if debut:return false
		guest=rng.randi_range(0,s.seats.size()-1)
		var rivals=s.round_order.filter(func(i):return not B.same(s,i,guest))
		landlord=rivals[rng.randi_range(0,rivals.size()-1)]
	var rent=C.space(1).rent if debut and s.seats.size()>2 else C.OPENING_RENT
	_contract(landlord,-1,rent,true)
	s.contract.guest=guest
	_news("First lease" if debut else "Citywide takeover","%s gets the lease. %s fights to avoid paying %d." % [
		s.seats[landlord].name,s.seats[guest].name,rent*C.CHALLENGE_MULT],"duel","owner",true)
	s.actor=guest
	return true

# Stop bot-only duels taking the opener or two successive rounds.
# Use the public bill, so saves and reconnects don't need a separate flag.
func _reserve_duel() -> bool:
	if s.duels==0:return true
	var last=B.Bills.get_bill(s,B.Bills.find(s,s.round-1,false))
	return not last.is_empty() and last.sides[0][0] not in seated and last.sides[1][0] not in seated

func _first_challenge(guest: int) -> bool:
	if not _mixed() or guest in seated or not s.contract.featured:return false
	var host=s.contract.get("representative",s.contract.owner)
	return host in seated and host not in B.Bills.served(s)

func _represent(owner: int,handled: Array) -> int:
	if not s.duo:return owner
	var other=owner^1
	if (owner in seated)!=(other in seated):return owner if owner in seated else other
	return other if owner in handled and other not in handled else owner

func _debut(owner: int,handled: Array) -> bool:
	return owner not in handled and (seated.is_empty() or owner in seated)

# Only public positions and existing deeds enter this decision. The
# future die and event deck are never inspected. Check again after each
# intervening turn in case a lot changed hands or a player left.
func _reachable(through: int,handled: Array) -> bool:
	for k in range(s.number+1,through+1):
		var guest=s.round_order[k]
		for step in range(1,C.DIE+1):
			var owner=s.lots[(s.seats[guest].pos+step)%C.SPACES].owner
			if owner<0 or B.same(s,owner,guest):continue
			if _debut(_represent(owner,handled),handled):return true
	return false

func _contract(owner: int, lot: int, amount: int, sponsored: bool) -> void:
	s.contract = {"owner":owner,"lot":lot,"amount":amount,"guest":s.turn,
		"featured":not s.spotlight,"sponsored":sponsored,"cut":B.cut(s,lot),
		"bounty":B.same(s,B.sole_leader(s),owner)}
	if s.spotlight:return
	var handled=B.Bills.served(s)
	var representative=_represent(owner,handled)
	if not sponsored and not _debut(representative,handled):
		var bot_owner=_mixed() and representative not in seated
		if waiting(s) or (bot_owner and s.turn not in seated and _reserve_duel()):
			s.contract.featured=false
			return
		var through=mini(s.seats.size()-1,s.number+_wait_limit())
		if (representative in handled or bot_owner) and _reachable(through,handled):
			s.contract.featured=false
			s.contract.waiting=true
			s.contract.through=through
			return
	if owner!=representative:s.contract.representative=representative

func _pay() -> void:
	var deal = s.contract
	var prior=Ledger.capture(s)
	var paid = B.pay_rent(s,deal.guest,deal.owner,deal.amount)
	Ledger.post(s,prior,Ledger.Kind.RENT,deal.guest,deal.owner,deal.lot)
	_news("Rent collected","%s hands %d to %s." % [s.seats[deal.guest].name,paid,s.seats[deal.owner].name])

func _choose_game(finale: bool) -> int:
	# Reserve a complete set for the people who never enter a duel. A duel
	# uses neither its preceding nor its following all-player game.
	if finales.is_empty():
		finales=range(C.TITLES.size())
		_shuffle(finales)
		if last_finale<0 and not finale:
			# Give the first draw to the duel that opened this match.
			finales.push_back(finales.pop_front())
		elif finales.front()==last_finale:
			finales.push_back(finales.pop_front())
		if finales.back()==oldest_finale:
			# The oldest game in the previous set must come back before
			# the very end of this one, even if no one challenges the rent.
			finales.insert(1,finales.pop_back())
		oldest_finale=finales.front()
	if finale:
		last_finale=finales.pop_front()
		return last_finale
	var choice=finales.back() if last_finale<0 else -1
	for game in C.TITLES.size():
		if game==last_finale or game==finales.front():
			continue
		if choice<0 or duel_counts.get(game,0)<duel_counts.get(choice,0):
			choice=game
	assert(choice>=0)
	duel_counts[choice]=duel_counts.get(choice,0)+1
	return choice

func _challenge() -> void:
	if s.spotlight or not s.contract.featured:
		s.overflow.append(s.contract.duplicate())
		var held=s.contract.get("waiting",false)
		var title="Duel on hold" if held else "Finale claim"
		_news(title,"%s vs %s for %d rent. Lose and pay double." % [
			s.seats[s.turn].name,s.seats[s.contract.owner].name,s.contract.amount],"duel")
	else:
		# The new landlord gets the duel. Earlier claims now settle in
		# the finale at the price recorded when the tenant landed.
		var previous=held_index(s)
		if previous>=0:
			s.overflow[previous].erase("waiting")
			s.overflow[previous].erase("through")
		# The role belongs to the team. If a designated partner went
		# offline before acceptance, let the other person answer.
		if s.duo:
			var chosen=s.contract.get("representative",s.contract.owner)
			if chosen not in seated and (chosen^1) in seated:chosen=chosen^1
			if chosen==s.contract.owner:s.contract.erase("representative")
			else:
				s.contract.representative=chosen
				s.contract.owner=chosen
		s.contract.game = _choose_game(false)
		# Lock the objective and owner perk before either is shown.
		var visits=duel_counts.get(s.contract.game,1)-1
		s.contract.course=Rotation.course(s,s.contract.game,false,visits)
		_stage("owner",C.DECISION_SECONDS,s.contract.owner)

func _duel(rigged: bool) -> void:
	s.spotlight = true
	s.duels += 1
	var d = s.contract
	_prepare(d.game,[[d.guest],[d.owner]],false, d.owner if rigged else -1,
		-1 if rigged else d.owner, [] if rigged else [d.owner],0 if rigged else d.cut,
		d.lot/4 if d.lot>=0 else (s.round-1)%C.DISTRICTS.size())

func _venue() -> Dictionary:
	return B.venue(s)

# Up to 105 possible pairings. A guest and the owner they're challenging
# can never be in the same car. Prefer new teammates. If there is no valid
# grouping, everyone drives alone and the rent still settles by finish order.
func _pair_cars(roster: Array, avoid_previous: bool) -> Array:
	var driver=roster.front()
	for j in range(1,roster.size()):
		var gunner=roster[j]
		if avoid_previous and partners.get(driver,-1)==gunner:
			continue
		var rival=false
		for deal in s.overflow:
			if (deal.owner==driver and deal.guest==gunner) or (deal.guest==driver and deal.owner==gunner):
				rival=true
				break
		if rival:
			continue
		if roster.size()==2:
			return [[driver,gunner]]
		var rest=roster.slice(1)
		rest.remove_at(j-1)
		var crews=_pair_cars(rest,avoid_previous)
		if not crews.is_empty():
			crews.push_front([driver,gunner])
			return crews
	return []

func _groups(game: int,course_id: int=-1) -> Array:
	var roster=range(s.seats.size())
	var sides=[]
	if s.duo:
		for i in range(0,roster.size(),2):
			sides.append([i,i+1])
		return sides
	if game==2 and s.practice<0 and roster.size()>=C.MIN_DUO and roster.size()%2==0:
		if Rotation.share_cars(s,venues.get(game,0),course_id):
			var draw=roster.duplicate()
			_shuffle(draw)
			sides=_pair_cars(draw,true)
			if sides.is_empty() and not partners.is_empty():
				sides=_pair_cars(draw,false)
			if not sides.is_empty():
				for pair in sides:
					partners[pair[0]]=pair[1]
					partners[pair[1]]=pair[0]
				return sides
	for i in roster:
		sides.append([i])
	return sides

func _finale(practice_game: int = -1) -> void:
	var game = _choose_game(true) if practice_game<0 else practice_game
	var venue = _venue()
	var course=Rotation.course(s,game,true,venues.get(game,0))
	var sides=_groups(game,course)
	_prepare(game,sides,true,-1,-1,venue.owners,venue.cut,venue.district,course)

func _prepare(game: int,sides: Array,finale: bool,rig: int,proxy: int,hosts: Array,pct: int,district: int,selected: int=-1) -> void:
	var roster = []
	for side in sides:
		roster.append_array(side)
	s.desk={}
	var course=selected if selected>=0 else venues.get(game,0)%4 if finale else s.contract.get("course",0)
	var twist=course%2==1
	var special=course>=2
	if finale: venues[game]=venues.get(game,0)+1
	s.contest = {"game":game,"skill":s.skill,"twist":twist,"special":special,"sides":sides,"roster":roster,"finale":finale,"rig":rig,
		"proxy":proxy,"hosts":hosts,"cut":pct,"district":district,"seed":rng.randi(),
		"matched":finale or s.seats.size()==2}
	s.settlement = {}
	s.arena = {}
	if s.practice>=0:
		_brief()
	else:
		Ledger.start_market(s)
		B.open_market(s)
		_stage("bet",C.BET_SECONDS)

func _brief() -> void:
	s.arena=Arena.make(s.contest)
	# Keep the full instructions until everyone has played that control
	# scheme. A shared car is a separate assignment from driving solo.
	var layout=s.contest.game
	if layout==2 and s.contest.sides.front().size()>1:
		layout=C.TITLES.size()
	if s.contest.twist:
		layout+=C.TITLES.size()+1
	if s.contest.special:
		layout+=(C.TITLES.size()+1)*2
	var short=s.seats.size()>=C.LARGE_TABLE and layout in orientations
	if s.contest.finale and layout not in orientations:
		orientations.append(layout)
	_stage("brief",C.REPEAT_BRIEF_SECONDS if short else C.BRIEF_SECONDS)

func _invoice(deal: Dictionary, winner: int) -> Dictionary:
	var result = {"guest":deal.guest,"owner":deal.owner,"amount":0,"saved":0,"bounty":0,
		"base":deal.amount,"tie":winner<0,"lot":deal.get("lot",-1)}
	if winner<0:
		result.amount=deal.amount
	elif winner==deal.owner:
		result.amount=deal.amount*C.CHALLENGE_MULT
	else:
		s.seats[deal.guest].dodged += deal.amount
		result.saved = deal.amount
		if deal.bounty:
			B.credit(s,deal.guest,C.BOUNTY)
			result.bounty=C.BOUNTY
	return result

func _resolve() -> void:
	var contest=s.contest
	var stats=Arena.standings(s.arena)
	var win=stats.sides[0]
	var tie=stats.winners.size()>1
	var result={"stats":stats,"winner":win,"tie":tie,"prizes":{},"deals":[],"pool":{}}
	s.played+=1
	s.finalists=[]
	for idx in stats.winners:
		s.finalists.append_array(contest.sides[idx])
	for i in s.finalists:
		if i!=contest.proxy:
			s.seats[i].wins+=1
	if contest.game==0:
		for i in contest.roster:
			if i!=contest.proxy:
				s.seats[i].kos+=s.arena.actors[i].kos
	if s.practice<0:
		var floor_fee=B.guarantee(contest)
		result.pool=B.settle(s,-1 if tie else win,contest.hosts,contest.cut,floor_fee)
		if contest.finale:
			# Split the prizes for all occupied ranks evenly. The city
			# issues only whole chips. Nobody gets a privileged remainder.
			for idx in stats.sides:
				var place=stats.rank[idx]
				var shared=stats.counts[place]
				var award=C.FIRST_PRIZE if place==1 else 0
				if stats.sides.size()>2 and place<=2 and place+shared>2:
					award+=C.SECOND_PRIZE
				award=award/shared
				if award<=0: continue
				var side=contest.sides[idx]
				for i in side:
					if s.duo and i!=side[0]:
						continue
					result.prizes[i]=award
					B.account(s,i).prizes+=award
					B.credit(s,i,award)
			# Resolve all bounties first, then pay rent up the finishing
			# order. Keep the original landing order on the receipt.
			var by_place={}
			for d in s.overflow:
				var guest=B.side_of(contest.sides,d.guest)
				var owner=B.side_of(contest.sides,d.owner)
				var ahead=d.guest if stats.rank[guest]<stats.rank[owner] else d.owner
				var place=stats.rank[guest]
				var claim=_invoice(d,-1 if place==stats.rank[owner] else ahead)
				result.deals.append(claim)
				if not by_place.has(place):by_place[place]=[]
				by_place[place].append(claim)
			for place in range(contest.sides.size(),0,-1):
				if by_place.has(place):B.pay_rents(s,by_place[place])
			B.close_round(s)
		else:
			result.deals.append(_invoice(s.contract,-1 if tie else s.finalists[0]))
			B.pay_rents(s,result.deals)
	s.settlement=result
	if s.practice<0:
		B.record_receipt(s)
		if contest.finale:
			Ledger.close_market(s,Ledger.Kind.FINALE,s.finalists[0],-1,-1,contest.game)
		else:
			Ledger.close_market(s,Ledger.Kind.DUEL,s.contract.guest,s.contract.owner,s.contract.lot,contest.game)
	var names=[]
	for i in s.finalists:
		names.append(s.seats[i].name+("'s temp" if i==contest.proxy else ""))
	if tie:
		_log("Dead heat in "+C.TITLES[contest.game]+" • stakes returned")
	else:
		_log(" & ".join(names)+(" win " if names.size()>1 else " wins ")+C.TITLES[contest.game])
	var short=s.seats.size()>=C.LARGE_TABLE and s.played>C.FULL_RESULTS_COUNT
	_stage("result",C.PRACTICE_RESULTS_SECONDS if s.practice>=0 else C.REPEAT_RESULTS_SECONDS if short else C.RESULTS_SECONDS)

func _after_game() -> void:
	if s.practice>=0 or (s.contest.finale and s.round==s.rounds):
		s.champions=s.finalists.duplicate() if s.practice>=0 else B.champions(s)
		s.winner=s.champions.front()
		_stage("finish",0)
		return
	if s.contest.finale:
		s.round+=1
		_round()
	else:
		_advance()

## A decision belongs to one epoch. Replays and forged votes are ignored.
func decide(i: int, epoch: int, cmd: String, option: int = 0, value: int = 0) -> bool:
	if i<0 or i>=s.seats.size() or epoch!=s.epoch:
		return false
	if cmd=="call":
		return Press.call_side(s,i,option,value)
	if s.phase=="sale":
		return cmd=="bid" and Auction.offer(s,sealed,i,value)
	if s.phase=="bet":
		if cmd not in ["bet","borrow"]:
			return false
		return B.stake(s,s.contest.sides,i,option,value,cmd=="borrow")
	if s.phase=="market":
		if cmd!="prop" or option < -1 or option>1 or s.market.picks.has(i):
			return false
		if option!=-1:
			if B.account(s,i).cash<C.PROP_COST:
				return false
			B.debit(s,i,C.PROP_COST)
		s.market.picks[i]=option
		return true
	if i!=s.actor:
		return false
	var index=s.seats[i].pos
	match s.phase:
		"roll":
			if cmd=="build":
				if option not in s.projects:return false
				var prior=Ledger.capture(s)
				var vacant=s.lots[option].owner<0
				if vacant:
					if not B.buy(s,i,option):return false
				elif not B.upgrade(s,i,option):return false
				s.built=option
				Ledger.post(s,prior,Ledger.Kind.BUY if vacant else Ledger.Kind.BUILD,i,-1,option,-1,s.lots[option].level)
				_log("%s %s %s. Rent is %d."%[s.seats[i].name,"bought" if vacant else "built on",
					C.space(option).name,B.rent(s,option)])
			elif cmd!="roll":
				return false
			_roll()
		"buy","upgrade":
			var prior=Ledger.capture(s)
			if cmd=="list" and s.phase=="buy" and Auction.can_list(s,index):
				_list(index)
			elif cmd=="pass":
				_advance()
			elif cmd=="buy" and s.phase=="buy" and B.buy(s,i,index):
				Ledger.post(s,prior,Ledger.Kind.BUY,i,-1,index)
				if B.set_owned(s,index):
					_news("Full district","%s owns %s. Rent ×%d and +%d%% house cut on all three lots." % [s.seats[i].name,
						C.DISTRICTS[index/4][0],C.SET_MULTIPLIER,C.SET_CUT],"deed")
				else:
					_news("Deed secured","%s buys %s. Rent is %d." % [s.seats[i].name,
						C.space(index).name,B.rent(s,index)],"deed")
			elif cmd=="upgrade" and s.phase=="upgrade" and B.upgrade(s,i,index):
				Ledger.post(s,prior,Ledger.Kind.BUILD,i,-1,index,-1,s.lots[index].level)
				_news("New floor","%s now charges %d rent with a %d%% cut." % [
					C.space(index).name,B.rent(s,index),B.cut(s,index)],"deed")
			else:
				return false
		"rent":
			if cmd=="pay":
				_pay()
			elif cmd=="challenge":
				_challenge()
			else:
				return false
		"owner":
			if cmd!="rig" and cmd!="cut":
				return false
			_duel(cmd=="rig")
		_:
			return false
	return true

func _pick(i: int, bot: bool) -> void:
	var cmd=""
	# A fast AI must not spend the human's shared betting allowance.
	# It can still play a betrayal out of its own personal reserve.
	var shared_with_human=bot and s.duo and (i^1) in seated
	match s.phase:
		"roll":
			if bot and not s.projects.is_empty():
				for j in s.projects:
					if B.offer(s,i,j).left>=C.BOT_BUILD_RESERVE:
						decide(i,s.epoch,"build",j)
						return
			cmd="roll"
		"buy","upgrade":
			cmd="pass"
			if bot:
				var pos=s.seats[i].pos
				var cost=C.space(pos).cost if s.phase=="buy" else C.UPGRADE_COST[s.lots[pos].level]
				var listing=s.phase=="buy" and Auction.can_list(s,pos)
				var chance=1.0-C.SALE_BOT_PASS if listing and Auction.holdings(s,i,pos)==0 else C.BOT_BUY
				if B.account(s,i).cash>=cost+C.BOT_RESERVE and rng.randf()<chance:
					cmd=s.phase
				elif listing:
					cmd="list"
		"rent":
			cmd="challenge" if bot and (_first_challenge(i) or rng.randf()<C.BOT_CHALLENGE) else "pay"
		"owner":
			cmd="rig" if bot and rng.randf()<C.BOT_RIG else "cut"
		"market":
			var option=-1
			if bot and not shared_with_human and B.account(s,i).cash>=C.PROP_COST:
				option=rng.randi_range(0,1)
			decide(i,s.epoch,"prop",option)
			return
		"bet":
			var sides=s.contest.sides
			var pick = B.side_of(sides,i)
			if pick<0:
				pick=rng.randi_range(0,sides.size()-1)
			var personal=B.private_pick(s,sides,i,pick)
			var eligible=bot and (personal or (not shared_with_human and not B.loan_available(s,i)))
			var limit=B.ceiling(s,sides,i,pick)
			var amount=0
			if eligible and limit>=C.MIN_STAKE and rng.randf()<C.BOT_BET:
				amount=mini(limit,C.STAKES[rng.randi_range(0,3)])
			decide(i,s.epoch,"bet",pick,amount)
			return
	if cmd!="":
		decide(i,s.epoch,cmd)

func tick(dt: float, humans: Array, moves: Dictionary) -> void:
	if s.phase=="finish":
		return
	seated=humans
	s.timer=maxf(0.0,s.timer-dt)
	if is_zero_approx(s.timer):s.timer=0.0
	var age=s.duration-s.timer
	if is_equal_approx(age,C.MIN_MARKET_WINDOW):age=C.MIN_MARKET_WINDOW
	match s.phase:
		"roll","buy","rent","upgrade","owner":
			var bot=not humans.has(s.actor)
			if s.timer<=0 or (bot and age>=decisive_at[s.actor]):
				_pick(s.actor,bot)
		"move":
			if s.timer<=0:
				_arrive()
		"notice":
			if s.timer<=0:
				if cont=="owner":
					_challenge()
				else:
					_advance()
		"sale":
			for i in s.sale.bidders:
				if i in s.sale.ready:continue
				var robot=i not in humans
				if s.timer<=0 or (robot and age>=decisive_at[i]):
					var price=Auction.bot_price(s,i,rng) if robot else 0
					decide(i,s.epoch,"bid",0,price)
			if s.timer<=0 or (s.sale.ready.size()==s.sale.bidders.size() and age>=C.MIN_MARKET_WINDOW):
				_hammer()
		"hammer":
			if s.timer<=0: _advance()
		"bet","market":
			var wager=s.phase=="bet"
			for i in s.seats.size():
				if (wager and not B.bet_of(s,i).is_empty()) or (not wager and s.market.picks.has(i)):
					continue
				var bot=not humans.has(i)
				if s.timer<=0 or (bot and age>=decisive_at[i]):
					_pick(i,bot)
			var answered=s.bets.size() if wager else s.market.picks.size()
			if s.timer<=0 or (answered>=s.seats.size() and age>C.MIN_MARKET_WINDOW):
				if wager:
					_brief()
				else:
					_market_result()
		"brief":
			if s.timer<=0:
				_stage("countdown",C.COUNTDOWN)
		"countdown":
			if s.timer<=0:
				_stage("live",s.arena.duration)
		"live":
			var active={}
			for seat in humans:
				if seat!=s.contest.proxy and seat in s.contest.roster:
					active[seat]=moves.get(seat,{"dir":Vector2.ZERO,"a":false,"b":false})
			var over=Arena.step(s.arena,active,dt)
			Press.tick(s,over)
			if over:
				_resolve()
		"result":
			if s.timer<=0:
				_after_game()
