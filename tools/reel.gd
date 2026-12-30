extends SceneTree
## Film the actual game. A fixed seed and real inputs make both sides of the
## owner's decision reproducible. Edits and intertitles live outside the export.
const Game=preload("res://main.tscn")
const C=preload("res://core/config.gd")
const FPS=30.0
const STAKES=[150,100,60,30,100,150]
# This time the landlord sits out the wager. A fee of 31 on 310 in
# losing stakes then appears as the exact change on the owner's receipt.
const TEMP_STAKES=[0,100,60,30,250,150]
# Bullion Bay, first two seats draw consecutive turns and roll the same lot.
const SEED=15484
const SAVE_TICK=469
const TAKE_START=SAVE_TICK-130
var app
var title
var m
var s
var frame=0
var failures=0
var voiced="--booth" in OS.get_cmdline_user_args()
var camera=preload("res://replay/highlights.gd").new()
var lines=[]
var spoken=[]

func srt_time(at: float) -> String:
	var ms=roundi(at*1000.0)
	return "%02d:%02d:%02d,%03d"%[ms/3600000,ms/60000%60,ms/1000%60,ms%1000]

# Use exactly what the local booth said. The same cues drive the selectable
# subtitle track and the short reductions in the music under each call.
func finish_cues():
	if not voiced:return
	check(lines.size()==8,"expected eight booth cues")
	var srt=""
	var dips="0"
	for j in lines.size():
		var cue=lines[j]
		var start=cue[0]
		var end=start+cue[1]
		var next=lines[j+1][0] if j+1<lines.size() else frame/FPS
		check(end<=next,"overlapping commentary")
		srt+="%d\n%s --> %s\n%s\n\n"%[j+1,srt_time(start),srt_time(minf(end+0.22,next-0.06)),cue[2]]
		dips+="+clip(min((t-%.4f)*9,(%.4f-t)*5),0,1)"%[maxf(0.0,start-0.18),end+0.22]
	var args=OS.get_cmdline_user_args()
	var i=args.find("--tracks")
	if i<0:return
	for file in ["Booth.srt","Music.txt"]:
		var out=FileAccess.open(args[i+1].path_join(file),FileAccess.WRITE)
		if not out:
			check(false,"could not create "+file)
			return
		out.store_string(srt if file=="Booth.srt" else dips)
		out.close()

class Titling:
	extends "res://ui/menus.gd"
	var shot=""
	var phase=0.0
	var age=0.0
	var length=0.0
	var lights=0.0

	func _draw() -> void:
		if shot in ["open","rig","cut"]:
			var side=shot!="rig"
			var turn=1.0-pow(1.0-clampf(age*3.6,0,1),3)
			var shift=1.0-smoothstep(length-0.28,length,age)
			var col=GOLD if shot!="cut" else COOL
			if shot=="open":
				fade(Rect2(675,0,925,900),Color(BLACK,0.0),Color(BLACK,0.92))
			else:
				var ink=Color(BLACK,0.975*minf(turn,shift))
				var air=Color(BLACK,0.0)
				draw_rect(Rect2(916 if side else 0,0,684,900),ink)
				fade(Rect2(740 if side else 684,0,176,900),air if side else ink,ink if side else air)
			var x=833.0 if side else 81.0
			var a=(turn-1)*750-(1.0-shift)*781
			var tx=x+(a if not side else -a)
			var copy={
				"open":["BULLION BAY   /   2–8 PLAYERS","OWN THE","BLOCK."],
				"rig":["THE LANDLORD’S CHOICE    /    01","RIG THE","GAME."],
				"cut":["THE LANDLORD’S CHOICE    /    02","OR TAKE THE","HOUSE CUT."]
			}[shot]
			draw_set_transform(Vector2(tx,272),-0.059)
			slash(Rect2(6,-25,441,49),col,9.0)
			text(copy[0],18,-2,415,23,BLACK,BOLD,M)
			var h=176 if shot=="cut" else 209
			for n in 2:
				var lag=pow(1.0-clampf(age*4.1-float(n)*0.33,0,1),3)
				var y=113+n*167
				var dx=-10.0-lag*417
				text(copy[n+1],dx,y+10,679,h,BLACK,BIG,L,14)
				text(copy[n+1],dx,y,679,h,WHITE if n==0 else col,BIG,L,7)
			sparkle(Vector2(633,369),17*turn,col)
			stroke(Vector2(10,400),Vector2(568,400),col,4)
			stroke(Vector2(12,412),Vector2(469,412),col,2)
			draw_set_transform(Vector2.ZERO)
		elif shot in ["fee","rent"]:
			var fee=shot=="fee"
			var col=COOL if fee else GOLD
			var lift_in=1.0-pow(1.0-clampf((age-0.17)*3.0,0,1),3)
			var cash=app.room.state.settlement
			var amount_due=cash.pool.hosts[0] if fee else cash.deals[0].amount
			draw_set_transform(Vector2(915+(1.0-lift_in)*760,119),-0.045,Vector2.ONE*0.662)
			slash(Rect2(-4,-25,617,186),BLACK,27)
			slash(Rect2(8,-30,617,186),col,27)
			text("EXTRA CUT" if fee else "DOUBLE RENT",50,56,306,56,BLACK,BIG)
			text("+%d"%amount_due,358,52,220,118,BLACK,BIG,R)
			draw_set_transform(Vector2.ZERO)
		elif shot=="chute":
			var col=GOLD
			fade(Rect2(0,620,1600,280),Color(BLACK,0.0),Color(BLACK,0.91),true)
			slash(Rect2(55,747,262,44),col)
			text("LANDLORD PERK",67,768,237,24,BLACK,BOLD,M)
			text("GOLDEN PARACHUTE",54,824,612,67,WHITE,BIG,L,3)
		elif shot=="title":
			draw_texture_rect(ART,ALL,false)
			fade(Rect2(0,0,933,900),Color("02182bc9"),Color("02182b00"))
			fade(Rect2(0,572,1600,328),Color("04162900"),Color("021427c8"),true)
			_wordmark()
			var d=1.0-pow(1.0-clampf((age-0.12)*3.0,0,1),3)
			draw_set_transform(Vector2(87-(1-d)*785,487),-0.059)
			slash(Rect2(-1,2,585,68),BLACK)
			slash(Rect2(-1,-6,585,68),GOLD)
			text("OWN THE BLOCK. RIG THE GAME.",13,25,553,46,BLACK,BIG,M)
			text("TAKE THE HOUSE CUT.",10,109,722,80,WHITE,BIG,L,5)
			draw_set_transform(Vector2.ZERO)
			text("BULLION BAY    /    PRIVATE PLAYTEST",89,806,760,27,COOL,BOLD,L,4)
			text("2–8 players    •    Local & online    •    Duos",89,848,740,26,WHITE,BODY,L,4)
		if lights>0.001:
			draw_rect(ALL,Color(BLACK,lights))

func _initialize():
	call_deferred("run")

func check(ok: bool,msg: String):
	if not ok:
		push_error("REEL: "+msg+" at frame "+str(frame))
		failures+=1

func setup(n: int=6,local: int=2,duos: bool=false,practice: int=-1,alternate: bool=false):
	app.room.stop()
	app.goto("home")
	app.message_time=0.0
	app.locals=local
	app.devices=[-2,-1].slice(0,local)
	app.count=n
	app.duo=duos
	app.practice=practice
	check(app.room.open(n,local,duos,12,practice,false,C.NET_PORT,C.NORMAL,int(alternate)),"lobby")
	app.room.launch(SEED if practice<0 else 7777)
	m=app.room.game
	s=m.s
	if frame>0 and practice<0:
		# Rewinding the first two rolls shouldn't repeat the greeting.
		app.audio.booth.replay=true
	app.goto("match")
	app.audio.booth.replay=false

func choose(i: int,verb: String):
	check(m.decide(i,s.epoch,verb),"action "+verb)
	app.audio.play("select",0.33)

func advance(ticks: int):
	for step in ticks:
		m.tick(C.TICK,[],{})

func until(target: String):
	for j in 4500:
		if s.phase==target:
			return
		m.tick(C.TICK,[],{})
	check(false,"missing "+target)

func opening_camera(p: float):
	var cam=app.stage.camera
	var target=Vector3(4.3,2.2-p*1.3,-1.0)
	var pos=Vector3(26.0-p*17.0,16.0+p*10.5,29.0)
	cam.look_at_from_position(pos,target)
	cam.size=15.5+8.5*p

func shoot(name: String,frames: int,speed: int=2,caption: String=""):
	print("SHOT %.2f   "%(frame/FPS),name,"  ",s.phase,"  ",s.get("die",""),"   ",s.get("arena",{}).get("t",""))
	title.shot=caption
	title.length=frames/FPS
	app.ui.visible=caption not in ["open","title","chute"]
	for j in frames:
		title.age=j/FPS
		title.phase=float(j)/frames
		title.lights=0.0
		if caption=="open": title.lights=1.0-smoothstep(0,0.24,title.age)
		if caption=="title": title.lights=smoothstep(title.length-0.6,title.length-0.07,title.age)
		app.audio.export_time=frame/FPS
		var dt=speed*C.TICK
		if speed>0:
			for k in speed:
				m.tick(C.TICK,[] if s.phase=="live" else range(app.count),{})
		app._process(dt if dt>0 else 1.0/FPS)
		app.audio._process(1.0/FPS)
		var booth=app.audio.booth
		var cue=[booth.count,booth.key]
		if cue!=spoken:
			spoken=cue
			if booth.audible and not booth.key.is_empty():
				lines.append([frame/FPS,booth.stream.get_length(),booth.COPY[booth.key]])
				print("VOICE ",lines.back())
		if caption=="open":
			opening_camera(title.phase)
		elif caption=="chute":
			camera.playhead=s.arena.t
			camera.direct(app.stage,1.0/FPS)
		title.queue_redraw()
		frame+=1
		await process_frame

func place(i: int,prices: Array=STAKES):
	var price=prices[i]
	app.audio.play("chip",0.74,1.0+i*0.053)
	if i in app.room.seats and price>0:
		app.orders.amounts[i]=price
	check(m.decide(i,s.epoch,"bet",1-i%2 if price>0 else -1,price),"ticket "+str(i))

func replay():
	setup()
	choose(0,"roll")
	m.tick(2.5,[],{})
	choose(0,"buy")
	m.tick(2.5,[],{})
	choose(1,"roll")
	m.tick(3.0,[],{})
	choose(1,"challenge")
	check(s.contract.game==0,"game in second branch")
	app._sync()

func arcade(id: int,players: int,locals: int,duos: bool,seek: int,frames: int):
	setup(players,locals,duos,id,true)
	m._stage("live",s.arena.duration)
	advance(seek)
	check(s.contest.twist,"variant")
	await shoot(C.TITLES[id],frames)

func run():
	app=Game.instantiate()
	app.test_mode=true
	if "--live-mix" not in OS.get_cmdline_user_args():
		app.prefs.music=0
		app.prefs.voice=100 if voiced else 0
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	app.set_process(false)
	app.ui.use_mouse=false
	# Both the test and the capture use the same 30 Hz speech clock.
	app.audio.set_process(false)
	app.audio.export_time=0.0
	var layer=CanvasLayer.new()
	layer.layer=24
	app.add_child(layer)
	title=Titling.new()
	layer.add_child(title)
	title.attach(app)
	setup()
	await shoot("Bay",66,0,"open")
	app.stage.camera.size=26.65
	app.stage.camera.look_at_from_position(app.stage.VIEW,app.stage.LOOK)
	await shoot("Opening roll",13)
	choose(0,"roll")
	await shoot("Land",37)
	check(s.phase=="buy" and s.die==2,"Union Wharf")
	await shoot("Vacant",34)
	choose(0,"buy")
	await shoot("Deed",37)
	m.tick(3,[],{})
	await shoot("Vix",9)
	choose(1,"roll")
	await shoot("Same lot",37)
	check(s.phase=="rent" and s.die==2,"same square")
	await shoot("Rent due",49)
	choose(1,"challenge")
	app._sync()
	check(s.contract.game==0,"rooftop")
	app.first=false
	await shoot("Rigged",68,2,"rig")
	choose(0,"rig")
	app._sync()
	app.orders.amounts[0]=STAKES[0]
	app.orders.amounts[1]=STAKES[1]
	await shoot("Open market",14)
	for i in [2,1,4,5,3,0]:
		place(i)
		if i!=0: await shoot("Ticket "+str(i),12)
	until("live")
	advance(TAKE_START)
	await shoot("Throw",45)
	# The same follow camera available in the postgame clip viewer.
	camera.selected=0
	camera.state=s
	camera.clip={"game":0,"start":(TAKE_START+90)*C.TICK,"end":(TAKE_START+310)*C.TICK,
		"moment":{"i":0,"j":1,"moment_at":SAVE_TICK*C.TICK}}
	await shoot("Golden parachute",96,1,"chute")
	await shoot("Payback",62,2,"chute")
	check(not s.arena.actors[0].chute and s.arena.actors[0].kos>=1,"return and knockout")
	until("result")
	check(s.settlement.winner==1 and s.settlement.deals[0].amount==76,"double rent")
	await shoot("Settlement",64,2,"rent")
	replay()
	await shoot("Other option",67,2,"cut")
	choose(0,"cut")
	app._sync()
	for i in [0,1,2,3,4,5]:
		place(i,TEMP_STAKES)
	await shoot("Playing for you",44)
	until("result")
	check(s.settlement.pool.hosts.get(0)==31 and s.settlement.winner==0 and s.settlement.deals[0].amount==0,"house fee on a waived rent")
	print("HOUSE ",s.settlement.pool.hosts)
	await shoot("House",66,2,"fee")
	await arcade(1,8,1,false,226,118)
	await arcade(2,6,2,true,93,122)
	await arcade(0,8,1,false,167,108)
	app.room.stop()
	app.goto("home")
	await shoot("Card",110,0,"title")
	finish_cues()
	print("REEL ",frame," frames  /  ",failures," errors")
	if DisplayServer.get_name()=="headless":await app.audio.drain()
	else:app.audio.quiet()
	title.app=null
	app.room.stop()
	app.queue_free()
	quit(1 if failures>0 else 0)
