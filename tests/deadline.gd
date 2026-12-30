extends SceneTree
## Deterministic transport. Stagger physics tick modulo three, delay each
## packet on the way to the guest and again on its way back to the host.
const C=preload("res://core/config.gd")
const Room=preload("res://network/room.gd")

class ClockHost:
	extends "res://network/room.gd"
	var queue=[]
	var delay=0
	var echoes=0

	func _broadcast(p: Array,_fast: bool=false) -> void:
		if p[0] not in ["match","frame"] or p[0]=="match" and p[3].epoch!=1:return
		if p[0]=="frame":echoes+=1
		queue.append([ticks+delay,p.duplicate(true)])

var counts=[0,0,0]
var rows=0
var faults=0
var late=0
var worst=0
var f=0
var failures=0
var checks=0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func sample(shift: int,delay: int,freeze: int) -> void:
	var h=ClockHost.new()
	h.open(2,2,false,C.ROUNDS,-1)
	h.mode="host"
	h.owners={2:1}
	h.delay=delay
	h.ticks=shift
	h.launch(19)
	var g=Room.new()
	g.connected=true
	g.mode="client"
	g.rtt=roundi(delay*2000.0*C.TICK)
	var end=shift+roundi(C.DECISION_SECONDS/C.TICK)
	var maximum=0
	var last=9999.0
	while h.ticks<end:
		if h.ticks-shift not in range(64,64+freeze):
			while not h.queue.is_empty() and h.queue[0][0]<=h.ticks:
				g._client_packet(h.queue.pop_front()[1])
			if not g.state.is_empty():
				var visible=g.choice_left(g.state)
				var actual=maxf(0.0,(end-h.ticks-delay)*C.TICK)
				var error=roundi((visible-actual)*1000)
				if h.ticks-shift>64+freeze+16:maximum=maxi(maximum,error)
				if visible>last+0.00001:f+=1
				last=visible
				if visible>0.001 and actual<=0.0:late+=1
				rows+=1
				g.tick(C.TICK)
		h.tick(C.TICK)
	counts[shift]+=h.echoes
	if maximum>20:faults+=1
	if maximum>worst:worst=maximum
	h.stop()
	g.stop()


func uneven() -> void:
	var h=ClockHost.new()
	h.open(2,2,false,C.ROUNDS,-1)
	h.launch(192)
	var g=Room.new()
	g.connected=true
	g.mode="client"
	g.seats=[h.state.actor]
	var w=g.seats.front()
	g.rtt=160
	g._client_packet(["match",1,0,h.state.duplicate(true)])
	check(g.choice_left(g.state)==C.DECISION_SECONDS-0.16,"initial latency")
	var balance=g.state.accounts.duplicate(true)
	for phase in ["roll","buy","rent","upgrade","owner","sale","bet","market","move","live","notice","brief","countdown","result"]:
		var f={"phase":phase,"timer":C.DECISION_SECONDS}
		var limit=g.choice_left(f)
		check(is_equal_approx(limit,C.DECISION_SECONDS-(0.16 if phase in Room.CHOICES else 0.0)),"only adjust choices "+phase)
	check(h.choice_left(h.state)==h.state.duration,"no cushion on authority")
	var raw=h.state.timer
	var previous=g.choice_left(g.state)
	for j in 1+roundi(C.DECISION_SECONDS/C.TICK):
		# Out-of-order motion can travel around a reliable board update.
		# Delay changes in both directions. Drop every fifth clock.
		if j%45==0:g.rtt=[290,50,111,210,85,125,20,184,120][(j/45)%9]
		if j%15==0 and j%75:
			var age=[0,3,5,1,8,4][(j/15)%6]
			raw=C.DECISION_SECONDS-(j-age)*C.TICK
			g._client_packet(["frame",1,1,j-age,raw,[]])
			check(is_equal_approx(raw,g.state.timer),"preserve raw clock")
			g._client_packet(["frame",1,1,j-age-1,float(C.DECISION_SECONDS),[]])
			check(is_equal_approx(raw,g.state.timer),"ignore old clock")
		var left=g.choice_left(g.state)
		check(left>=0.0 and left<=previous and left<=g.state.timer,"monotonic")
		previous=left
		g.tick(C.TICK)
	check(g.state.accounts==balance and g.choice_left(g.state)==0.0,"never edit money or close locally")
	check(g.choose(w,1,"roll"),"late packet still allowed")
	g._client_packet(["decision",1,w,1,Room.CLOSED])
	check(g.table.notice.is_empty() and not g.waiting(w),"auto roll did the same thing")
	for cmd in ["build","buy","bid","bet","borrow","prop","rig","challenge"]:
		g.table.notice=""
		check(g.choose(w,1,cmd),"new request "+cmd)
		g._client_packet(["decision",1,w,1,Room.CLOSED])
		check(not g.waiting(w) and "Time ran out" in g.table.notice,"late action feedback "+cmd)
	h.game.decide(w,1,"roll")
	g._client_packet(["match",1,roundi(C.DECISION_SECONDS/C.TICK)+1,h.state.duplicate(true)])
	check(g.state.phase=="move" and g.choice_left(g.state)==g.state.duration,"animation keeps its full duration")
	h.game.tick(h.state.timer,[0,1],{})
	g._client_packet(["match",1,roundi(C.DECISION_SECONDS/C.TICK)+128,h.state.duplicate(true)])
	check(g.state.phase==h.state.phase and g.choice_left(g.state)>0.0,"fresh decision window")
	g.stop()
	h.stop()

func _initialize() -> void:
	for shift in 3:
		for delay in [0,1,3,6,9,15]:
			for freeze in [0,30,60]:sample(shift,delay,freeze)
	print("Observed ",rows," / clock packets ",counts," / late samples ",late," / worst overstatement ms ",worst," / timer increases ",f," / trials over 20ms ",faults)
	check(counts.min()>=23*18,"every tick alignment")
	check(f==0 and late==0 and faults==0,"effective deadline")
	uneven()
	if not failures:print("PASS deadline / ",checks," checks")
	quit(int(failures>0))
