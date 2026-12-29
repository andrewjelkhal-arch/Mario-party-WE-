extends RefCounted
## Optional spectator predictions. They run alongside a duel and never write
## to the arena, engine RNG, match timer, betting pool or a wallet.
const C=preload("res://core/config.gd")

static func watches(s: Dictionary,i: int) -> bool:
	return not s.contest.finale and (i==s.contest.proxy or i not in s.contest.roster)

static func eligible(s: Dictionary,i: int) -> bool:
	return s.phase=="live" and s.desk.get("phase")=="open" and watches(s,i) and not s.desk.picks.has(i)

static func call_side(s: Dictionary,i: int,pick: int,window: int) -> bool:
	if pick not in [0,1] or not eligible(s,i) or window!=s.desk.window:
		return false
	s.desk.picks[i]=pick
	return true

static func _tally(s: Dictionary) -> Array:
	var totals=[]
	for side in s.contest.sides:
		var actor=s.arena.actors[side.front()]
		match s.contest.game:
			0:totals.append(actor.score)
			1:totals.append(actor.gold if s.contest.get("special",false) else roundi(actor.z*10))
			2:
				var car=s.arena.cars[actor.side]
				totals.append(car.stamps if s.contest.get("special",false) else roundi(car.dist*100))
	return totals

# The live desk and the final call use the same units and baseline. Once
# settled, later movement can no longer change the figures on the receipt.
static func gains(s: Dictionary) -> Array:
	if s.desk.get("phase")=="reveal":return s.desk.gains
	if s.desk.get("phase")!="watch":return []
	var numbers=_tally(s)
	return [numbers[0]-s.desk.base[0],numbers[1]-s.desk.base[1]]

static func tick(s: Dictionary,ended: bool) -> void:
	if s.contest.finale or s.contest.sides.size()!=2:
		return
	var elapsed=s.arena.t
	if s.desk.is_empty() or s.desk.get("phase")=="done":
		var index=s.desk.get("window",-1)+1
		if ended or index>=C.CALL_TIMES.size() or elapsed<C.CALL_TIMES[index]:
			return
		s.desk={"window":index,"phase":"open","until":elapsed+C.CALL_PICK,"picks":{}}
		return
	if elapsed<s.desk.until and not ended:
		return
	match s.desk.phase:
		"open":
			if ended:
				s.desk.phase="done"
				return
			s.desk.base=_tally(s)
			s.desk.phase="watch"
			s.desk.until=elapsed+C.CALL_LENGTH
		"watch":
			var change=gains(s)
			var winner=-1 if change[0]==change[1] else int(change[1]>change[0])
			s.desk.phase="reveal"
			s.desk.until=elapsed+C.CALL_SHOW
			s.desk.winner=winner
			s.desk.gains=change
			if winner>=0:
				for i in s.desk.picks:
					s.seats[i].calls+=1
					s.seats[i].correct+=int(s.desk.picks[i]==winner)
		"reveal":s.desk.phase="done"
