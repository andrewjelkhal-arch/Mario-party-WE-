extends SceneTree
const Booth=preload("res://booth.gd")
const Match=preload("res://core/match.gd")
const Mix=preload("res://mix.gd")
const C=preload("res://core/config.gd")
var failures=0
var checks=0

func _initialize() -> void:
	call_deferred("run")

func check(pass_check: bool,why: String) -> void:
	checks+=1
	if not pass_check:
		failures+=1
		printerr(why)

func run():
	await process_frame
	await mix()
	var mic=Booth.new()
	root.add_child(mic)
	mic.settings({"voice":0,"subtitles":true})
	for key in mic.COPY:
		var clip=mic.clips[key]
		check(clip is AudioStreamWAV and clip.get_length()>0.93 and clip.get_length()<2.26,"intact clip "+key)
		check(mic.say(key,0.0,0.0) and mic.subtitle==mic.COPY[key],"caption "+key)
		check(not mic.playing,"silent captions "+key)
		mic.advance(8.0,true)
		check(mic.subtitle!="","hold captions on pause")
		mic.advance(4.0,false)
		check(mic.subtitle=="","expire captions")
	check(not mic.say("unknown",0),"no path from network data")
	mic.reset()
	var g=Match.new()
	g.start(4,true,4,33)
	mic.cue(g.s)
	check(mic.key=="welcome","first roll")
	check(not mic.say("cut",4),"gap between takes")
	mic.advance(7.0,false)
	mic.cycle(["cut","temp"],2.0)
	check(mic.key=="cut","first variant")
	mic.advance(65.0,false)
	mic.cycle(["cut","temp"],2.0)
	check(mic.key=="temp","next variant")
	g._finale(2)
	g._brief()
	mic.cue(g.s)
	g._stage("live",g.s.arena.duration)
	g.s.arena.t=g.s.arena.duration*0.5
	g.s.arena.swap=true
	mic.advance(7,false)
	mic.action(g.s)
	check(mic.key=="swap","warn paired drivers")
	var count=mic.count
	mic.advance(19,false)
	mic.action(g.s)
	check(mic.count==count,"only one swap call")
	g._stage("brief",3)
	mic.cue(g.s)
	g._stage("live",g.s.arena.duration)
	mic.advance(22,false)
	mic.action(g.s)
	check(mic.key=="crew","different call on next handoff")
	mic.clear()
	g.s.arena.t+=2
	mic.action(g.s)
	check(mic.key.is_empty(),"don't call late after joining")
	headlines(mic)
	for method in ["buy","auction","permit"]:
		mic.reset()
		g.start(4,false,12,829,[],-1,false,C.NORMAL,false,[0])
		var s=g.s
		for j in [1,3]:g.B.buy(s,0,j)
		if method=="buy":
			s.seats[0].pos=2
			g._land()
			g.decide(0,s.epoch,"buy")
			s.title="Edited caption"
		elif method=="auction":
			s.turn=2
			s.seats[2].pos=2
			g._list(2)
			g.decide(0,s.epoch,"bid",0,s.sale.reserve)
			g._hammer()
		else:
			s.round=C.PERMIT_ROUNDS.front()
			g._turn()
			g.decide(0,s.epoch,"build",2)
		mic.cue(s)
		check(mic.count==1 and mic.key=="district","full district via "+method)
		mic.reset()
		s.turn=0
		s.seats[0].pos=1
		g._land()
		g.decide(0,s.epoch,"upgrade")
		mic.cue(s)
		check(mic.count==0,"no new title for upgrading")
	mic.cue({})
	mic.replay=true
	check(not mic.say("welcome",0.0,0.0),"no new speech in a replay")
	mic.reset()
	mic.settings({"voice":0,"subtitles":false})
	check(not mic.say("welcome",0.0,0.0) and not mic.playing and mic.subtitle=="","mute both")
	mic.queue_free()
	await create_timer(0.32,true,false,true).timeout
	print("Announcer ",checks," checks, ",failures," failures")
	if failures==0: print("PASS booth")
	quit(int(failures>0))

func mix() -> void:
	var m=Mix.new()
	root.add_child(m)
	m.settings({"music":80,"fx":80,"voice":0,"subtitles":false})
	m.export_time=0
	check(m.tracks.size()==9 and m.MUSIC.size()==9,"separate objectives and city shifts")
	for p in m.tracks:
		check(p.stream.get_length()>44 and p.stream.loop,"intact looping score")
	for key in ["pass","cheer","crystal","dice","victory","clash","coins"]:
		check(m.sounds.has(key) and m.sounds[key].get_length()>0.59,"loaded sound "+key)
	var g=Match.new()
	g.start(4,false,C.ROUNDS,2093)
	var s=g.s
	m.cue({})
	check(m.selected==0,"title music")
	for r in range(1,C.ROUNDS+1):
		s.round=r
		m.cue(s)
		check(m.selected==[0,4,5][(r-1)/4],"daylight and score advance together")
	var player=s.turn
	var other=(player+1)%4
	s.timer=2.99
	m.game(s,[other])
	check(not m.last_sound.has("tap"),"no countdown off turn")
	m.cue(s)
	m.game(s,[player])
	check(m.last_sound.get("tap")==0.0,"urgent turn reminder")
	m.export_time=0.15
	m.game(s,[player])
	check(m.last_sound.tap==0.0,"no repeated beat")
	s.timer=1.99
	m.game(s,[player])
	check(m.last_sound.tap==0.15,"next beat")
	s.duration=C.FAST_ROLL_SECONDS
	check(not Mix.waiting(s,[player]),"no deadline sound on auto rolls")
	g._civic(16)
	check(Mix.waiting(s,[player]),"open prop")
	g.decide(player,s.epoch,"prop",-1)
	check(not Mix.waiting(s,[player]) and Mix.waiting(s,[other,player]),"wait for local partners only")
	g._list(1)
	var bidder=s.sale.bidders.front()
	check(Mix.waiting(s,[bidder]) and not Mix.waiting(s,[player]),"seller sits out")
	g.decide(bidder,s.epoch,"bid",0,0)
	check(not Mix.waiting(s,[bidder]),"bid received")
	g._finale(1)
	check(Mix.waiting(s,[player]),"ticket time")
	g.decide(player,s.epoch,"bet",0,0)
	check(not Mix.waiting(s,[player]),"pass is final")
	for game in 3:
		for course in 4:
			g.start(4,false,C.QUICK,415,[],game,course%2==1,C.NORMAL,course>=2)
			s=g.s
			m.cue(s)
			check(m.selected==(Mix.ALTERNATES if course>=2 else Mix.SPORTS)[game],"theme for course")
			if course!=2:continue
			g._stage("live",s.arena.duration)
			m.export_time+=5.0
			m.cue(s)
			m.game(s,[0])
			var sound=["crystal","crystal","pass"][game]
			var a=s.arena
			match game:
				0:a.actors[0].score+=1
				1:
					a.actors[0].hits+=1
					a.actors[0].shine=0.60
					a.actors[0].last_hit=0.0
				2:
					a.cars[0].next_gate+=1
					a.cars[0].gate_flash=0.64
			m.game(s,[0])
			check(m.last_sound.get(sound)==m.export_time,"objective sound "+sound)
			m.export_time+=1.0
			m.game(s,[0])
			check(m.last_sound.get(sound)!=m.export_time,"repeat frame stays quiet")
			if game==2:
				a.cars[0].next_gate+=1
				a.cars[0].gate_flash=-0.67
				m.game(s,[0])
				check(m.last_sound.get("brake")==m.export_time,"missed gate cue")
	for key in m.booth.TRIM_DB:
		check(key in m.booth.COPY and absf(m.booth.TRIM_DB[key])<=5.0,"known level "+key)
	m.booth.reset()
	m.song(0)
	m.settings({"music":80,"fx":80,"voice":100,"subtitles":false})
	m._process(1.0)
	m.booth.say("fine",0.0,0.0)
	var voice=m.booth
	check(voice.speech_left>0 and is_equal_approx(voice.volume_db,voice.voice_db+voice.TRIM_DB.fine),"voice gain")
	m._process(0.074)
	check(m.gains[0]<0.58 and m.fx_scale<=0.5,"quick space for first syllable")
	m.settings({"music":80,"fx":80,"voice":50,"subtitles":true})
	check(is_equal_approx(voice.volume_db,voice.voice_db+voice.TRIM_DB.fine) and voice.subtitle==voice.COPY.fine,"line keeps trim during volume change and captions appear")
	m.settings({"music":80,"fx":80,"voice":0,"subtitles":true})
	check(voice.speech_left==0 and voice.volume_db<=-79 and not voice.playing,"silence overrides trim")
	m.settings({"music":80,"fx":80,"voice":65,"subtitles":true})
	m._process(0.32)
	check(voice.subtitle==voice.COPY.fine and not voice.playing and m.gains[0]==1.0 and m.fx_scale==1.0,"no ghost duck after unmute")
	voice.say("bid",0.0,0.0)
	var left=voice.speech_left
	check(is_equal_approx(voice.volume_db,voice.voice_db+voice.TRIM_DB.bid),"new gain replaces old")
	voice.advance(4.0,true)
	check(left==voice.speech_left,"hold speech envelope while paused")
	voice.advance(left+0.01,false)
	check(voice.speech_left==0 and voice.remaining>0,"short voice releases before reading timer")
	voice.say("rent",0.0,0.0)
	check(is_equal_approx(voice.volume_db,voice.voice_db),"unaltered level")
	m.booth.reset()
	m.booth.say("rent",0)
	m.paused=true
	m.hold_voice=true
	var before=m.booth.remaining
	m._process(0.5)
	check(m.booth.stream_paused and m.booth.remaining==before,"pause speech with subtitles")
	m.hold_voice=false
	m._process(5.0)
	check(not m.booth.stream_paused and m.booth.subtitle=="","online speech expires during a menu")
	m.paused=false
	m.cue({"phase":"finish","practice":-1})
	var line=m.last_sound.get("victory")
	m.export_time+=2.0
	m.cue({"phase":"finish","practice":-1},true)
	check(m.last_sound.get("victory")==line and m.booth.subtitle=="","return from replay is quiet")
	m.settings({"music":0,"fx":0,"voice":0})
	m.cue({})
	m._process(0.19)
	check(m.gain_music==0.0 and m.gain_sfx==0.0,"score and effects mute")
	for p in m.tracks+m.fx+[m.drive]:
		check(p.volume_db<=-79,"every channel quiet")
	await create_timer(0.12,true,false,true).timeout
	await m.drain()
	m.queue_free()

func headlines(mic) -> void:
	var g=Match.new()
	for game in 3:
		mic.reset()
		g.start(4,true,C.QUICK,55,[],game,false,C.NORMAL,true)
		mic.cue(g.s)
		check(mic.key==["ring","paydirt","express"][game],"name scoring objective")
	for gap in [0,0.01,0.25]:
		mic.reset()
		g.start(4,true,C.QUICK,55,[],2)
		g.s.arena.cars[1].dist=2.0
		g.s.arena.cars[0].dist=2.0+gap
		g._resolve()
		mic.cue(g.s)
		check(mic.key==("tie" if gap==0 else "photo" if gap<0.05 else ""),"race gap "+str(gap))
	for sale in [true,false]:
		mic.reset()
		g.start(4,false,C.ROUNDS,540,[],-1,false,C.NORMAL,false,[0])
		g._list(1)
		mic.cue(g.s,[0])
		check(mic.count==0,"seller isn't a bidder")
		var buyer=g.s.sale.bidders.front()
		mic.cue(g.s,[buyer])
		check(mic.key=="bid","open bids")
		if sale:g.decide(buyer,g.s.epoch,"bid",0,g.s.sale.reserve)
		g._hammer()
		mic.advance(4.5,false)
		mic.cue(g.s,[0])
		check(mic.key==("sold" if sale else "pass"),"real auction result")
		if sale:
			mic.reset()
			mic.cue(g.s,[buyer])
			check(mic.key=="first","first acquisition by auction")
	for e in [[0,false,"crash"],[7,false,""],[7,true,"grant"],[5,false,""],[9,false,"blame"]]:
		mic.reset()
		g.start(4,true,C.ROUNDS,415)
		if e[1]:g.B.buy(g.s,g.s.turn,1)
		g.deck=[e[0]]
		g._event()
		mic.cue(g.s)
		check(mic.key==e[2],"follow the event receipt "+str(e))
	mic.reset()
	g.start(4,true,C.ROUNDS,454,[],-1,false,C.NORMAL,false,[0])
	g.s.round=C.PERMIT_ROUNDS.front()
	g._turn()
	mic.cue(g.s,[2])
	check(mic.count==0,"no call for other people's permits")
	mic.cue(g.s,[0])
	check(mic.key=="permit","offer on this device")
	g.decide(0,g.s.epoch,"build",g.s.projects.front())
	mic.reset()
	mic.cue(g.s,[2])
	check(mic.count==0,"no call for other people's deeds")
	mic.cue(g.s,[1])
	check(mic.key=="first","first acquisition by partner permit")
