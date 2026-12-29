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
	arena.twist=contest.get("twist",false)
	if arena.twist: mode.alternate(arena)
	return arena

static func step(arena: Dictionary, moves: Dictionary, dt: float) -> bool:
	MODES[arena.game].step(arena,moves,dt)
	return arena.get("cleared",false) or arena.t >= arena.duration

static func standings(arena: Dictionary) -> Dictionary:
	var order = MODES[arena.game].ranking(arena)
	var sides = []
	var points = {}
	for i in order:
		var actor = arena.actors[i]
		if actor.side not in sides:
			sides.append(actor.side)
		points[actor.side] = points.get(actor.side,0)+actor.score
	# Paired brawlers win on their combined points. Miners share the first
	# breakthrough, and racing crews share a car. Ties use individual order.
	if arena.game == 0:
		var first = sides.duplicate()
		sides.sort_custom(func(a,b):
			if points[a]==points[b]:
				return first.find(a)<first.find(b)
			return points[a]>points[b])
	return {"order":order,"sides":sides,"points":points}
