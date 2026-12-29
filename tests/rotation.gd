extends SceneTree
## Check the visible game order separately from the order a bystander plays.
## Enumerate every possible sequence of regular turns and Rent Duels. In a
## 12-round game, the city guarantees a duel in round 2 if round 1 had none.
const Match=preload("res://core/match.gd")
const C=preload("res://core/config.gd")

func _initialize():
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
