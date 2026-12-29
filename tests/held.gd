extends RefCounted
## Real receipts from a duel and finale, followed by controlled positions.
## P5 was the previous landlord. P6 has never had a turn as the house.
const C=preload("res://core/config.gd")

static func finish(m) -> void:
	var s=m.s
	for i in s.seats.size():m.decide(i,s.epoch,"bet",-1,0)
	m._brief()
	m._resolve()

static func prepare(m) -> void:
	var s=m.s
	s.round_order=range(8)
	m._turn()
	s.lots[1].owner=4
	s.seats[0].pos=1
	m._land()
	m._challenge()
	m._duel(false)
	finish(m)
	s.number=8
	s.turn=7
	m._finale(0)
	finish(m)
	s.round=2
	m._round()
	s.round_order=range(8)
	m._turn()
	for j in 8:s.seats[j].pos=20
	s.seats[0].pos=1
	s.seats[1].pos=9
	s.seats[2].pos=10
	s.lots[13].owner=5
	m._land()
