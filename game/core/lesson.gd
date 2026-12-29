extends "res://core/match.gd"
## Private one-person exercise. The two rolls are staged so both roles can
## be learned in one minute. Money, play, payouts and rules use the full game.
const LOT=2
const TRAINING_SEED=99403

# The lesson stages Hampton's roll followed by Vix's.
func _draw_priority(_openers: Array) -> Array:
	return range(s.seats.size())

func teach(role: String="") -> void:
	start(4,false,C.ROUNDS,TRAINING_SEED,[],-1,false,0)
	s.lesson=true
	s.lesson_role=""
	s.lesson_paid=false
	# After the first lesson, replay only the scripted lead-in. Resolve
	# real purchases and AI turns so the contract and wallet match a replay.
	if role in ["landlord","challenger"]:
		decide(0,s.epoch,"roll")
		tick(s.timer,[0],{})
		decide(0,s.epoch,"buy" if role=="landlord" else "pass")
		for step in 12:
			if s.actor==0 and s.phase in ["owner","rent"]:return
			tick(s.timer,[0],{})
		assert(false,"The guided role must reach its decision")

func _roll() -> void:
	s.die=LOT
	s.from=0
	s.passed=false
	_stage("move",C.motion_length(LOT),s.turn)

func decide(i: int,epoch: int,cmd: String,option: int=0,value: int=0) -> bool:
	if i==0 and s.epoch==epoch:
		if s.phase=="brief" and cmd=="ready":
			_stage("countdown",C.COUNTDOWN)
			return true
		if s.phase=="buy" and cmd=="pass":
			s.lesson_role="challenger"
			s.seats[1].pos=LOT
			var prior=Ledger.capture(s)
			B.buy(s,1,LOT)
			Ledger.post(s,prior,Ledger.Kind.BUY,1,-1,LOT)
			_news("Vix bought it","You passed on the property. Now Vix wants %d rent. You can pay or call for a duel."%B.rent(s,LOT),"duel","advance",true)
			return true
		if s.phase=="buy" and cmd=="buy":
			s.lesson_role="landlord"
		if s.phase=="rent" and cmd=="pay":
			s.lesson_paid=true
	return super.decide(i,epoch,cmd,option,value)

func _advance() -> void:
	if s.lesson_paid:
		_complete()
	elif s.lesson_role=="landlord":
		s.number=1
		_turn()
	elif s.lesson_role=="challenger":
		_land()

func _pick(i: int, bot: bool) -> void:
	if s.phase=="rent" and i==1:
		decide(i,s.epoch,"challenge")
	elif s.phase=="owner" and i==1:
		decide(i,s.epoch,"rig")
	elif s.phase=="bet" and i!=0:
		var pick=B.side_of(s.contest.sides,i)
		if pick<0:
			pick=i%2
		decide(i,s.epoch,"bet",pick,C.STAKES[1+i%3])
	else:
		super._pick(i,bot)

func _choose_game(_finale_game: bool) -> int:
	return 0

func tick(dt: float, humans: Array, moves: Dictionary) -> void:
	if s.phase=="brief" or (s.actor==0 and s.phase in ["roll","buy","rent","owner"]):
		return
	if s.phase=="bet" and B.bet_of(s,0).is_empty():
		for i in range(1,s.seats.size()):
			if B.bet_of(s,i).is_empty():
				_pick(i,true)
		return
	super.tick(dt,humans,moves)

func _after_game() -> void:
	_complete()

func _complete() -> void:
	s.champions=[0]
	s.winner=0
	_stage("finish",0)
