extends RefCounted
## The bank rolls every die, including those bearing a player's colors.
## A prediction never influences a roll. Index 0 is the visitor or Low.
const C=preload("res://core/config.gd")
const RADIX=C.PAIR_DICE*C.DIE+1
const TIE=-1

static func opponent(s: Dictionary) -> int:
	var order=s.round_order
	var start=order.find(s.turn)
	for k in range(1,order.size()):
		var i=order[(start+k)%order.size()]
		if s.seats[i].team!=s.seats[s.turn].team:return i
	return -1

static func rolls(market: Dictionary) -> int:
	return C.PAIR_DICE*2 if market.has("rival") else C.PROP_DICE

static func seat(s: Dictionary,side: int) -> int:
	return s.turn if side==0 else s.market.rival

static func label(s: Dictionary,side: int) -> String:
	if side<0:return "Pass"
	if s.market.has("rival"):return s.seats[seat(s,side)].name
	return "Low" if side==0 else "High"

static func total(dice: Array,side: int=0) -> int:
	var n=C.PROP_DICE if dice.size()==C.PROP_DICE else C.PAIR_DICE
	var amount=0
	for k in n:amount+=dice[side*n+k]
	return amount

static func outcome(dice: Array) -> int:
	var a=total(dice)
	if dice.size()==C.PROP_DICE:return int(a>=C.PROP_LINE)
	var b=total(dice,1)
	return TIE if a==b else int(b>a)

static func encode(dice: Array) -> int:
	return total(dice)*RADIX+total(dice,1)

static func valid_score(code: int) -> bool:
	return code/RADIX>=C.PAIR_DICE and code/RADIX<RADIX and code%RADIX>=C.PAIR_DICE
