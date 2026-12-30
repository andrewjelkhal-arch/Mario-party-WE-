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
	_last_order=[]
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

# Stage the other tickets before showing any quote, including on the
# very first frame or when the player confirms immediately.
func _duel(rigged: bool) -> void:
	super._duel(rigged)
	for i in range(1,s.seats.size()):_pick(i,true)

func _choose_game(_finale_game: bool) -> int:
	return 0

func tick(dt: float, humans: Array, moves: Dictionary) -> void:
	if s.phase=="brief" or (s.actor==0 and s.phase in ["roll","buy","rent","owner"]):
		return
	if s.phase=="bet" and B.bet_of(s,0).is_empty():return
	super.tick(dt,humans,moves)

func _after_game() -> void:
	_complete()

func _complete() -> void:
	s.champions=[0]
	s.winner=0
	_stage("finish",0)

# The lesson has one untimed, four-seat duel. Give the player a live
# worksheet for each possible finish. Only run it again when a bet changes.
var _last_order=[]
var _worksheet=[]

func forecast(pick: int,value: int) -> Array:
	if s.phase!="bet" or not s.market_open:return []
	var c=s.contest
	var actual=B.bet_of(s,0)
	if not actual.is_empty():
		pick=actual.pick
		value=actual.amount
	var key=[s.epoch,s.lesson_role,c.rig,s.bets.size(),pick,value]
	if key==_last_order:return _worksheet
	var trial=get_script().new()
	var rows=[]
	for winner in [0,1,-1]:
		# Never place a ticket on the live table. This is a private exercise
		# with no credit, partners or side funds and a fixed city lot.
		trial.s=s.duplicate(true)
		var book=trial.s
		if actual.is_empty() and not B.stake(book,c.sides,0,pick,value):return []
		var paid=B.settle(book,winner,c.hosts,c.cut,B.guarantee(c))
		var deal=trial._invoice(book.contract,-1 if winner<0 else c.sides[winner][0])
		B.pay_rents(book,[deal])
		var rent=deal.amount if deal.owner==0 else -deal.amount
		rows.append({"winner":winner,"bet":paid.net[0],"cut":paid.hosts.get(0,0),
			"rent":rent,"total":B.worth(book,0)-C.START_CASH})
	_last_order=key
	_worksheet=rows
	return rows
