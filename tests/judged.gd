extends RefCounted
## Board studies assign shuffled places independently of player skill.
## Set every field used by a sport's comparison, including a rigged car's
## opening gate credit. Keep the normal economy and receipt path intact.
const Arena=preload("res://arenas/contest.gd")

static func finish(s: Dictionary,scores: Array) -> void:
	for i in s.contest.roster:
		var f=s.arena.actors[i]
		f.score=scores[f.side]
		if s.arena.game==1:
			f.z=float(f.score)
			f.gold=f.score
		elif s.arena.game==2:
			var car=s.arena.cars[f.side]
			car.stamps=0
			car.dist=f.score
	var stats=Arena.standings(s.arena)
	for k in scores.size():
		if stats.rank[k]!=scores.size()+1-scores[k]:
			push_error("Staged scores %s do not match assigned finish %s"%[scores,stats.rank])
