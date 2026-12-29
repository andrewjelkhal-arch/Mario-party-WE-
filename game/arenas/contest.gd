extends RefCounted
const C = preload("res://core/config.gd")
const Roof = preload("res://arenas/rooftop.gd")
const Mine = preload("res://arenas/mine.gd")
const Ride = preload("res://arenas/ride.gd")
const MODES = [Roof,Mine,Ride]

static func make(contest: Dictionary) -> Dictionary:
	var mode=MODES[contest.game]
	var arena=mode.make(contest.roster,contest.sides,contest.rig,contest.seed)
	arena.difficulty=clampi(contest.get("skill",C.NORMAL),0,C.DIFFICULTY.size()-1)
	arena.special=contest.get("special",false)
	arena.twist=contest.get("twist",false)
	if arena.twist: mode.alternate(arena)
	if not contest.get("finale",true):
		arena.duration=C.DUEL_SECONDS[contest.game]
		if arena.game==1: arena.rows=arena.rows.slice(0,3*C.DUEL_DEPTH)
	if arena.game==1 and arena.special:Mine.mark_gold(arena)
	if arena.game==2 and arena.special:arena.pads.clear()
	if arena.twist and not arena.special and arena.game==1 and contest.rig>=0:
		var miner=arena.actors[contest.rig]
		miner.z=float(C.RIG_VAULT_START)
		miner.score=C.RIG_VAULT_START
		miner.blasts+=C.RIG_VAULT_BLASTS
	if arena.special and contest.rig>=0:
		var owner=arena.actors[contest.rig]
		match arena.game:
			0:
				owner.chute=false
				owner.sponsor=true
			1:
				# Credit the two skipped rows, which cannot be dug again.
				owner.gold=C.RIG_START_GOLD
			2:
				# The permit is a score credit. The physical first gate
				# still exists and must be approached in the usual order.
				owner.score=C.RIG_GATE_CREDIT
				arena.cars[owner.side].stamps=C.RIG_GATE_CREDIT
	return arena

static func step(arena: Dictionary, moves: Dictionary, dt: float) -> bool:
	MODES[arena.game].step(arena,moves,dt)
	if is_equal_approx(arena.t,arena.duration):arena.t=arena.duration
	return arena.get("cleared",false) or arena.t >= arena.duration

static func standings(arena: Dictionary) -> Dictionary:
	var order = MODES[arena.game].ranking(arena)
	var sides = []
	var points = {}
	var mining=arena.game==1 and arena.get("special",false)
	for i in order:
		var actor = arena.actors[i]
		if actor.side not in sides:
			sides.append(actor.side)
		points[actor.side] = points.get(actor.side,0)+(actor.gold if mining else actor.score)
	# Ordering the rows is separate from assigning a finish. Equal results
	# never turn an incidental array index into a deciding vote on money.
	# Duos score as one crew. A miner's best crossing represents their pair.
	var marks={}
	for i in order:
		var a=arena.actors[i]
		if a.side in marks: continue
		match arena.game:
			0: marks[a.side]=points[a.side]
			1: marks[a.side]=points[a.side] if mining else Mine.mark(a)
			2:
				marks[a.side]=Ride.mark(arena.cars[a.side])
				if arena.get("special",false):points[a.side]=arena.cars[a.side].stamps
	sides.sort_custom(func(a,b):
		if marks[a]==marks[b]: return a<b
		return marks[a]>marks[b])
	var rank={}
	var counts={}
	var winners=[]
	for k in sides.size():
		var idx=sides[k]
		var pos=k+1
		if k>0 and marks[idx]==marks[sides[k-1]]:
			pos=rank[sides[k-1]]
		rank[idx]=pos
		counts[pos]=counts.get(pos,0)+1
		if pos==1: winners.append(idx)
	return {"order":order,"sides":sides,"points":points,"rank":rank,"counts":counts,"winners":winners}
