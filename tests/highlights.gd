extends SceneTree
const Game=preload("res://core/match.gd")
const C=Game.C
const Reel=preload("res://replay/highlights.gd")
const Export=preload("res://replay/export.gd")
const Director=Reel.Director
const Call=preload("res://replay/call.gd")
var failures=0
var checks=0
var reel=Reel.new()

func expect(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		if failures<16:printerr("FAIL ",label)

func _initialize() -> void:
	for game in 3:
		for variant in 4:
			simulate(game,variant)
			landlord(game,variant)
	subjects()
	callouts()
	bookmarks()
	retention()
	interruptions()
	if failures==0:print("PASS highlights / ",checks," checks")
	quit(int(failures>0))

func simulate(game: int,variant: int) -> void:
	var duo=variant%2==1
	var special=variant>=2
	var m=Game.new()
	m.start(8,duo,12,758431+variant,[],game,duo,C.NORMAL,special)
	var s=m.s
	m._stage("live",s.arena.duration)
	while s.phase=="live":
		reel.record(s,0,[1,5])
		m.tick(C.TICK,[],{})
	var snapshot=var_to_bytes(s)
	reel.record(s,0,[1,5])
	expect(reel.collection.size()==game+1,"one automatic clip per sport")
	var index=reel.collection.find_custom(func(item):return item.game==game)
	expect(index>=0,"clip present")
	if index<0:return
	expect(reel.play(index),"read first frame")
	var cut=reel.clip
	expect(cut.start<=cut.moment.moment_at+0.0001 and cut.end>=cut.moment.moment_at-0.0001,"contains event")
	expect(cut.info.contest.game==game and cut.info.arena.game==game,"matching sport")
	expect(var_to_bytes(cut).size()<Export.MAX_BYTES-2048,"clip fits local movie pass")
	var frames=0
	var finished=false
	while frames<410:
		frames+=1
		expect(reel.state.arena.actors.has(cut.moment.i),"visible subject belongs to arena")
		if reel.advance(1.0/30.0):
			finished=true
			break
	expect(finished and reel.hold>1.25,"entire movie advances")
	expect(var_to_bytes(s)==snapshot,"selection and playback leave the room unchanged")
	expect(reel.lens_seats().size()==2 or game!=1,"two distinct mining subjects")
	expect(not reel.seek(NAN),"ignore invalid times")
	expect(Call.copy(reel).result and not Call.copy(reel).detail.is_empty(),"final reason at end of replay")
	expect(reel.seek(cut.moment.moment_at) and reel.state.arena.t==cut.moment.moment_at,"marker selects an actual frame")
	for ratio in [0.3,0.0,0.9,1.0,0.5]:
		var dest=lerpf(cut.start,cut.end,ratio)
		expect(reel.seek(dest),"random access")
		expect(absf(reel.playhead-dest)<0.0001 and reel.paused,"seek and pause at playhead")
		expect(absf(reel.state.arena.t-dest)<0.05,"correct frame")
		var now=reel.playhead
		expect(not reel.advance(0.5) and now==reel.playhead,"no autoplay after seek")
	for mode in 3:
		reel.tempo=mode
		reel.play(index)
		var duration=0
		while duration<450:
			if reel.advance(1.0/30.0):break
			duration+=1
		expect(duration<442 and reel.hold>1.25,"speed option fits native export frame cap")
	reel.tempo=0
	reel.stop()

func landlord(game: int,variant: int) -> void:
	var m=Game.new()
	m.start(8,false,12,62159+variant,[])
	var s=m.s
	s.turn=7
	m._contract(4,1,56,false)
	s.contract.game=game
	s.contract.course=variant
	m._duel(true)
	m._brief()
	m._stage("live",s.arena.duration)
	var take=Reel.new()
	while s.phase=="live":
		take.record(s,1,[7])
		m.tick(C.TICK,[],{})
	take.record(s,1,[7])
	expect(take.collection.size()==1 and take.play(0),"record and start landlord duel")
	if take.collection.is_empty():return
	var cut=take.clip
	for t in [cut.end,cut.start,(cut.end+cut.start)*0.5]:
		expect(take.seek(t),"seek into duel")
		var a=take.state.arena
		expect(take.state.contest.rig==4 and not take.state.contest.finale,"landlord on screen")
		expect(a.special==(variant>=2) and a.twist==(variant%2==1),"duel layout survives playback")
		expect(a.duration==C.DUEL_SECONDS[game] and absf(a.t-t)<0.06,"duel clock")
		var owner=a.actors[4]
		if variant>=2:
			match game:
				0:expect(owner.get("sponsor",false) and not owner.chute,"sponsored ring")
				1:expect(owner.gold>=C.RIG_START_GOLD,"landlord gold")
				2:expect(a.cars[owner.side].stamps>=C.RIG_GATE_CREDIT,"landlord permit")

func subjects() -> void:
	for special in [false,true]:
		var match_game=Game.new()
		match_game.start(4,true,4,3141,[],0,false,C.NORMAL,special)
		var roof=match_game.s.arena
		roof.actors[0].score=9
		roof.actors[1].score=2
		roof.actors[2].score=12
		var pick=Director.new()
		pick.sample(roof,[0])
		roof.actors[1].score+=2
		roof.t=1.4
		pick.sample(roof,[0])
		expect(pick.changes[0].i==1,"film the teammate taking the lead")
		roof.actors[0].out=0.19
		roof.actors[2].score=14
		roof.t=1.5
		pick.sample(roof,[0])
		roof.actors[2].score=10
		roof.t=1.6
		pick.sample(roof,[0])
		expect(pick.changes[0].i==1 and pick.changes[0].moment_at==1.6,"standing partner when rival loses the lead")
	# A pair wins together after P2 breaks through. The closest rival
	# should be P4. A race camera also needs the driver after the handoff.
	for game in [1,2]:
		var m=Game.new()
		m.start(4,true,4,77899,[],game)
		var a=m.s.arena
		a.t=31.0
		if game==1:
			for i in 4:
				a.actors[i].z=[7.0,27.8,23.0,27.3][i]
		else:
			a.swap=true
			for j in 2:
				a.cars[j].driver=a.cars[j].crew[1]
				a.cars[j].gunner=a.cars[j].crew[0]
				a.cars[j].dist=3.2-j*0.02
		var cut=Director.new()
		cut.sample(a,[0])
		m._resolve()
		var selected=cut.choose(m.s)
		expect(selected.i==1 and selected.j==3,"winner and runner-up use the right pair member")
		expect(selected.what==("finish" if game==1 else "photo"),"close finish")
	for game in 3:
		var m=Game.new()
		m.start(4,false,4,555,[],game,true,C.NORMAL,true)
		var a=m.s.arena
		var cut=Director.new()
		cut.sample(a,[0])
		a.t=2.0
		match game:
			0:a.actors[1].score=1
			1:
				a.actors[1].gold=4
				a.actors[1].shine=0.5
			2:a.cars[1].stamps=1
		cut.sample(a,[0])
		m._resolve()
		var selected=cut.choose(m.s)
		expect(selected.what==["ring","seam","gate"][game] and selected.i==1,"winning objective "+str(game))

func bookmarks() -> void:
	reel.reset()
	var m=Game.new()
	m.start(8,false,4,589321,[],0)
	var s=m.s
	m._stage("live",s.arena.duration)
	for frame in 550:
		reel.record(s,0,[0,1])
		if frame==0:
			expect(reel.mark(1),"mark first live frame")
			expect(not reel.mark(1),"ignore repeat from same player")
			expect(reel.mark(0),"two local players can mark the same moment")
		if frame%75==74:
			expect(reel.mark(1),"new personal bookmark")
		m.tick(C.TICK,[],{})
	m._resolve()
	reel.record(s,0,[0,1])
	expect(reel.collection.filter(func(cut):return cut.manual).size()==Reel.MARKS,"five newest bookmarks")
	var previous=INF
	for item in reel.collection:
		if item.manual:
			expect(item.moment.i==1 and item.moment.moment_at<previous,"focus chosen seat and newest first")
			previous=item.moment.moment_at
	expect(previous>3.0,"old entries retire first")

func retention() -> void:
	reel.reset()
	var m=Game.new()
	# The winning miner also marked their own finish. Show just one copy.
	m.start(4,false,4,5827,[],1)
	m._stage("live",m.s.arena.duration)
	for k in 210:
		m.tick(C.TICK,[],{})
		reel.record(m.s,2,[1])
	m.s.arena.actors[1].z=23.0
	m.s.arena.actors[1].score=23
	expect(reel.mark(1),"personal finish")
	m._resolve()
	reel.record(m.s,2,[1])
	expect(reel.collection.size()==1 and reel.collection[0].manual,"one copy of the same play")
	# Five later bookmarks in a different sport retire that manual copy.
	m=Game.new()
	m.start(4,false,4,9820,[],2)
	m._stage("live",m.s.arena.duration)
	for k in 450:
		m.tick(C.TICK,[],{})
		reel.record(m.s,2,[1])
		if k%85==2:expect(reel.mark(1),"newer racing play")
	m._resolve()
	reel.record(m.s,2,[1])
	expect(reel.collection.filter(func(cut):return cut.game==1 and not cut.manual).size()==1,"restore the mining highlight")
	expect(reel.personal.size()==5 and reel.collection.size()<=7,"memory stays bounded")

func interrupts(game: int,scenario: String) -> void:
	reel.reset()
	var m=Game.new()
	m.start(8,true,C.ROUNDS,725,[],game,true,C.NORMAL,true)
	var s=m.s
	m._stage("live",s.arena.duration)
	for frame in 600:
		if frame<242 or (scenario=="gap" and frame>=460):
			if frame%3==0:
				reel.record(s,2,[1,6])
				if frame in [159,507] and scenario!="miss":
					expect(reel.mark(6),"can mark on each side of a gap")
		m.tick(C.TICK,[],{})
	match scenario:
		"gap","miss":
			m._resolve()
			reel.record(s,2,[1,6])
			expect(reel.personal.size()==(2 if scenario=="gap" else 0),"retain bookmarks in both runs")
			expect(reel.automatic.has(game),"find a valid automatic cut")
		"quit":
			reel.interrupt()
			expect(reel.personal.size()==1 and reel.automatic.is_empty(),"save explicit bookmark on quit")
		"orphan":
			var next=Game.new()
			next.start(4,false,4,1231,[],(game+1)%3)
			next._stage("live",next.s.arena.duration)
			next._resolve()
			reel.record(next.s,2,[0])
			expect(reel.personal.size()==1 and reel.automatic.is_empty(),"unrelated result never settles previous race")
		"skip":
			s.phase="roll"
			s.contest={}
			reel.record(s,2,[1,6])
			expect(reel.personal.size()==1,"skip result retains marks")
	expect(reel.live_id==-1 and reel.frames.is_empty(),"drop frame buffer")
	var finished=scenario in ["gap","miss"]
	for idx in reel.collection.size():
		var item=reel.collection[idx]
		expect(item.game==game and item.info.summary.get("unfinished",false)!=finished,"never invent a winner")
		expect(item.start<=item.moment.moment_at+0.0001 and item.end>=item.moment.moment_at-0.0001,"moment in run")
		expect(item.end<=4.06 or item.start>=7.65,"do not bridge missing time")
		expect(reel.play(idx) and reel.seek(item.end),"partial cut decodes at both ends")
		for k in range(1,item.data.size()):
			expect(item.data[k][0][0]-item.data[k-1][0][0]<=Reel.MAX_GAP,"no frozen frame")

func interruptions() -> void:
	for game in 3:
		for scenario in ["gap","miss","quit","orphan","skip"]:interrupts(game,scenario)
	reel.reset()
	var m=Game.new()
	m.start(4,false,4,284,[],2)
	m._stage("live",m.s.arena.duration)
	for i in 30:
		m.s.arena.t=i*0.42
		reel.record(m.s,2,[1])
		if i==14:reel.mark(1)
	m._resolve()
	reel.record(m.s,2,[1])
	expect(reel.collection.is_empty(),"isolated frames should not produce a movie")

func callouts():
	var m=Game.new()
	m.start(4,true,4,21588,[],0)
	var s=m.s
	var event=Director.shot(3.0,"counter",0,1,22)
	var summary={"name":"Test","outcome":"Real outcome","time":15.231}
	var clip={"moment":event,"info":{"summary":summary},"game":0,"end":3.0}
	var player={"state":s,"clip":clip,"playhead":2.9999,"hold":0.0}
	for what in ["counter","gate","fall","hit","smash","ring","lead","exit","seam"]:
		event.what=what
		s.arena.t=2.97
		player.playhead=2.9999
		player.hold=0.0
		expect(Call.copy(player).line=="","no early "+what)
		s.arena.t=3.0
		player.playhead=3.0
		var call=Call.copy(player)
		expect(not call.result and not call.line.is_empty(),"show action even on final frame")
		if what=="lead":expect(call.line.contains(s.seats[0].name) and call.line.contains(s.seats[1].name),"both names on a lead change")
		if what=="counter":expect(call.line.contains(s.seats[1].name),"counter belongs to defender")
		player.hold=0.51
		var done=Call.copy(player)
		expect(done.result and done.detail.begins_with("Final result") and done.detail.contains("Real outcome"),"later verdict identified")
	summary.unfinished=true
	summary.outcome="Recording ended before the result"
	summary.erase("time")
	expect(Call.copy(player).line=="Bookmarked play","no winner on unfinished clip")
	# An event between guest updates is shown on the first observed
	# snapshot that contains it. Preserve the actual time in the source.
	var store=Reel.new()
	s.arena.t=0.0
	m._stage("live",s.arena.duration)
	for n in 120:
		if n%6==0:store.record(s,1,[0])
		m.tick(C.TICK,[],{})
	var picked=Director.shot(0.752,"hit",0,1,11)
	var cut=store._trim(picked,0.0,false)
	expect(absf(cut.moment.moment_at-0.8)<0.001 and picked.moment_at==0.752,"align guest marker without modifying event")
