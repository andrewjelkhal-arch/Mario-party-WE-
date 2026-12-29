extends SceneTree
const C=preload("res://core/config.gd")
const Room=preload("res://network/room.gd")
const B=preload("res://core/bank.gd")
const Held=preload("res://../tests/held.gd")
const Check=preload("res://core/checkpoint.gd")
var errors=0
var count=0

func check(ok: bool,what: String) -> void:
	count+=1
	if not ok:
		errors+=1
		printerr("FAIL ",what)

func make(duo: bool=false,players: Array=[0,1,4,5]):
	var r=Room.new()
	r.open(8,players.size(),duo,12,-1)
	r.assign_couch(players)
	r.launch(20484)
	Held.prepare(r.game)
	return r

func _initialize() -> void:
	for chance in [1,2,3]:
		var r=make()
		var m=r.game
		var s=r.state
		check(Check.snapshot(s),"initial decision")
		check(B.Bills.served(s)==[4],"read archived landlord")
		check(s.contract.get("waiting",false) and not s.contract.featured,"repeat may wait")
		var price=s.contract.amount
		check(r.choose(0,s.epoch,"challenge"),"unseen landlord in range")
		check(m.waiting(s) and s.overflow.size()==1 and Check.snapshot(s),"single reservation")
		var original=s.epoch
		for j in range(1,4):
			r.tick(s.duration)
			if s.phase=="owner":
				check(j==3 and chance==3,"released at turn cap")
				break
			check(s.turn==j and m.visitor(s)==j,"keep moving around the board")
			if j==chance:
				s.seats[j].pos=13
				m._land()
				check(s.contract.featured,"first-time landlord goes now")
				check(m.decide(j,s.epoch,"challenge"),"claim priority for a tenant including a bot seat")
				break
			m._news("Miss","Miss")
		var who=5 if chance<=2 else 4
		check(s.phase=="owner" and s.actor==who and not m.waiting(s),"correct owner selected")
		check(s.contract.guest==(chance if chance<=2 else 0),"original tenant retained")
		check(m.visitor(s)==s.contract.guest,"identify the contract guest when a held challenge resumes")
		check(Check.snapshot(s),"valid landlord snapshot")
		check(not r.choose(0,original,"challenge"),"stale challenge rejected")
		check(r.choose(who,s.epoch,"rig"),"representative chooses")
		Held.finish(m)
		check(s.duels==2 and s.overflow.size()==int(chance<=2),"one duel and no duplicate rent")
		if chance<=2:check(s.overflow[0].amount==price,"locked rent")
		r.stop()
	partners()
	changes()
	if errors==0:print("PASS standby ",count," checks")
	quit(int(errors>0))

func partners() -> void:
	for online in [[0,4,5],[0,4],[0,5]]:
		var r=make(true,online)
		var s=r.state
		# With only P6 present, the human already represented P5 in
		# the first contested round. Retain that precedence.
		var who=5 if 5 in online else 4
		check(s.contract.get("representative",s.contract.owner)==who,"partner priority "+str(online))
		check(r.choose(0,s.epoch,"challenge") and s.actor==who,"duo actor "+str(online))
		check(Check.snapshot(s),"co-owner snapshot")
		check(not r.choose(who^1,s.epoch,"cut"),"only the assigned person can send a temp")
		check(r.choose(who,s.epoch,"cut") and s.contest.proxy==who,"temp represents co-owner")
		r.stop()
	var r=make(true)
	var s=r.state
	check(s.contract.get("representative")==5,"second partner offered")
	r.assign_couch([0,4])
	r.choose(0,s.epoch,"challenge")
	check(s.actor==4 and not s.contract.has("representative"),"remaining human answers after departure")
	r.stop()

func changes() -> void:
	var r=make(false,[0,4])
	var s=r.state
	check(not s.contract.has("waiting"),"never wait on a CPU")
	r.stop()
	for why in ["deed","input","another","pass"]:
		r=make()
		s=r.state
		r.choose(0,s.epoch,"challenge")
		if why=="deed":
			s.lots[13].owner=4
		elif why=="input":
			r.assign_couch([0,4])
		else:
			r.tick(s.timer)
			s.seats[1].pos=1 if why=="another" else 13
			r.game._land()
			r.choose(1,s.epoch,"challenge" if why=="another" else "pay")
			s.lots[13].owner=4
		r.tick(s.timer)
		check(s.phase=="owner" and s.actor==4 and s.contract.guest==0,"honor reservation after "+why)
		check(s.overflow.size()==int(why=="another"),"exact number of claims "+why)
		r.stop()
