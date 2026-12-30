extends "res://../tests/position.gd"
## Test a different permit-round order without changing any board RNG.
## The two rounds in a pair still run in opposite directions.
var plan="live"

class TurnTest:
	extends "res://core/match.gd"
	var policy="live"
	var baseline=[0,7,4,3,6,5,2,1]
	var alternatives={
		"pivot":[3,4,5,6,7,0,1,2],
		"middle":[3,4,2,5,1,6,0,7],
		"split":[2,5,3,4,6,1,0,7],
		"fold":[3,2,4,5,6,1,7,0]}
	func _turn() -> void:
		if s.number==0 and policy!="live" and not s.duo and s.seats.size()==8:
			var turn=s.round-1
			var pair=turn/2
			var original=baseline[pair*2%8]
			var indices=[]
			for j in 8:indices.append((j+original)%8)
			if pair==1 and policy in alternatives:
				indices=alternatives[policy].duplicate()
			if pair>0 and (policy=="redraw" or (policy=="second" and pair==1)):
				var draw=RandomNumberGenerator.new()
				draw.seed=rng.seed ^ (0x5be19df7+pair*104729)
				for j in range(7,0,-1):
					var pos=draw.randi_range(0,j)
					var keep=indices[pos]
					indices[pos]=indices[j]
					indices[j]=keep
			# Keep an opening turn for everyone. Shuffle the six unused
			# openers once, then rebuild the interior for each pair.
			if policy in ["cycle","mix","bank","ramp","late","weight"] and pair>0:
				var draw=RandomNumberGenerator.new()
				var order=range(8)
				draw.seed=rng.seed ^ (0x511b472e+(pair/4)*3167)
				var low=1 if pair<4 else 0
				for j in range(7-low,low,-1):
					var pos=draw.randi_range(low,j)
					var keep=order[pos]
					order[pos]=order[j]
					order[j]=keep
				# Keep each opener unique and give the later half of the
				# draw first look at the first permits. Split late priorities.
				if pair<4 and policy in ["bank","ramp","late","weight"]:
					var end=order.filter(func(j):return j>=4 and j!=7)
					var start=order.filter(func(j):return j<=3 and j!=0)
					order=[0,start[2],end[2],start[0],end[0],start[1],end[1],7]
				for j in 8:indices[j]=order[indices[j]]
				if policy!="cycle":
					draw.seed=rng.seed ^ (0x5343231c+pair*48371)
					for j in range(6,1,-1):
						var pos=draw.randi_range(1,j)
						var keep=indices[pos]
						indices[pos]=indices[j]
						indices[j]=keep
				if pair==1 and policy in ["ramp","late","weight"]:
					var pref=indices.slice(1,7)
					if policy=="ramp":
						pref.sort_custom(func(a,b):return a>b)
					elif policy=="late":
						pref.erase(7)
						pref.push_front(7)
						pref.erase(0)
						pref.append(0)
					elif policy=="weight":
						var tail=pref.filter(func(j):return j>=4)
						pref=tail+pref.filter(func(j):return j<4)
					indices=[indices.front()]+pref+[indices.back()]
			if turn%2:indices.reverse()
			for j in 8:s.round_order[j]=s.priority[indices[j]]
		super._turn()

func make_match():
	var m=TurnTest.new()
	m.policy=plan
	return m

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	plan=args[5] if args.size()>5 else "live"
	super._initialize()
