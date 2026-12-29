extends SceneTree
## Check the visible game order separately from the order a bystander plays.
## Enumerate every possible sequence of regular turns and Rent Duels. In a
## 12-round game, the city guarantees a duel in round 2 if round 1 had none.
const Match=preload("res://core/match.gd")
const C=preload("res://core/config.gd")

func _initialize():
	crews()
	turns()
	var repeated_finales=0
	var seen=[0,0,0]
	var largest_gap=0
	var largest_range=0
	var traces=0
	var worst=""
	var shortest=0
	for mask in range(1<<C.ROUNDS):
		if mask&3==0:continue
		var m=Match.new()
		m.rng.seed=mask+29127
		var last=-1
		var prior=-1
		var order=""
		var previous=[0,0,0]
		var counts=[0,0,0]
		var gap=0
		for j in C.ROUNDS:
			if mask&(1<<j):
				var duel=m._choose_game(false)
				assert(duel!=last)
				last=duel
				order+="rmt"[duel]
			var game=m._choose_game(true)
			assert(game!=last)
			if game==prior:repeated_finales+=1
			last=game
			prior=game
			seen[game]+=1
			counts[game]+=1
			order+="RMT"[game]
			previous[game]=j+1
			gap=maxi(gap,j+1-previous.min())
			if j+1==C.QUICK and counts.min()==0: shortest+=1
			assert(counts.max()-counts.min()<=1)
			assert(gap<=C.TITLES.size())
		if gap>largest_gap:
			largest_gap=gap
			worst=order
		largest_range=maxi(largest_range,counts.max()-counts.min())
		traces+=1
	print("Finales ",seen," / ",traces," traces / consecutive repeats ",repeated_finales)
	print("Longest gap ",largest_gap," / max spread ",largest_range," / worst order ",worst)
	print("Four-round matches missing a game for some bystanders ",shortest)
	assert(repeated_finales==0 and largest_range==0 and shortest==0)
	print("PASS rotation")
	quit()

func crews() -> void:
	var m=Match.new()
	var edges=[[0,1],[0,2],[0,3],[1,2],[1,3],[2,3]]
	var singles=0
	for mask in 64:
		m.start(4,false,12,mask)
		for n in edges.size():
			if mask&(1<<n):
				m.s.overflow.append({"owner":edges[n][0],"guest":edges[n][1]})
		var groups=m._groups(2)
		var can_pair=false
		for j in 3:
			if not (mask&(1<<j) or mask&(1<<(5-j))):
				can_pair=true
		assert(groups.size()==(2 if can_pair else 4))
		singles+=int(not can_pair)
		for pair in groups:
			for d in m.s.overflow: assert(not (d.owner in pair and d.guest in pair))
	for count in range(2,9):
		for duo in [false,true]:
			if not C.allowed(count,duo):continue
			m.start(count,duo,C.ROUNDS,count)
			var prior={}
			for n in C.SHARED_RACES.size():
				m.venues[2]=n
				var sides=m._groups(2)
				var paired=duo or (count%2==0 and count>=4 and C.SHARED_RACES[n])
				var covered=[]
				for group in sides:
					assert(group.size()==(2 if paired else 1))
					for seat in group:
						assert(seat not in covered)
						covered.append(seat)
					if duo:
						assert(group[0]+1==group[1] and group[0]%2==0)
					elif paired:
						assert(prior.get(group[0],-1)!=group[1])
						prior[group[0]]=group[1]
						prior[group[1]]=group[0]
				assert(covered.size()==count)
			m.start(count,duo,C.ROUNDS,count,[],2)
			assert(m.s.contest.sides.front().size()==(2 if duo else 1))
	m.start(8,false,C.ROUNDS,6549)
	m.s.overflow=[{"owner":0,"guest":1,"amount":23,"bounty":false},{"owner":2,"guest":3,"amount":54,"bounty":false}]
	m._finale(2)
	assert(m.s.contest.sides.size()==4)
	for seat in 8: m.decide(seat,m.s.epoch,"bet",0,0)
	for step in 5100:
		m.tick(C.TICK,[],{})
		if m.s.phase=="result":break
	assert(m.s.phase=="result" and m.s.settlement.deals.size()==2)
	for deal in m.s.settlement.deals:
		assert(deal.saved>0 or deal.amount>0)
	for i in m.s.finalists: assert(m.s.settlement.prizes[i]==C.FIRST_PRIZE)
	print("64 four-player conflicts / ",singles," single-car fallbacks / 8-player settlements")

func turns() -> void:
	var m=Match.new()
	var draws=0
	for count in range(2,9):
		for duo in [false,true]:
			if not C.allowed(count,duo):continue
			var starts={}
			var tenants={}
			var owners={}
			for trial in 96:
				m.start(count,duo,C.ROUNDS,trial+1950)
				draws+=1
				var s=m.s
				starts[s.turn]=true
				var openings=[]
				for k in count:
					s.round=k+1
					var prior=s.round_order.duplicate()
					m._round()
					var seats=s.round_order.duplicate()
					seats.sort()
					assert(seats==range(count) and s.turn==s.round_order[0])
					assert(s.turn not in openings)
					openings.append(s.turn)
					if count==8 and not duo and s.round==3:assert(s.turn==s.priority[4])
					if s.round%2==0:
						prior.reverse()
						assert(prior==s.round_order)
					if duo:
						for i in count/2:assert((s.round_order[i]^1)==s.round_order[i+count/2])
				s.round=C.GUARANTEE_ROUND
				s.number=count-1
				m._turn()
				m._advance()
				assert(s.phase=="notice" and s.contract.sponsored and s.actor==s.contract.guest)
				assert(s.seats[s.actor].team!=s.seats[s.contract.owner].team)
				tenants[s.actor]=true
				owners[s.contract.owner]=true
				m.start(count,duo,C.ROUNDS,trial,[],-1,false,C.NORMAL,false,[count-1])
				assert(m.s.actor==count-1)
			assert(starts.size()==count and tenants.size()==count and owners.size()==count)
	print("Turn order / ",draws," draws plus solo starts / all seats, reversed pairs, distinct city rivals")
