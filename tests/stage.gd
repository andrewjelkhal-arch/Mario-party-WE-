extends SceneTree
const Match=preload("res://core/match.gd")
const B=preload("res://core/bank.gd")
const C=preload("res://core/config.gd")
const Stages=["board","roof","cave","track"]
var stage
var args=OS.get_cmdline_user_args()
var mode=0
var m
func _initialize():
	call_deferred("paint")

func paint():
	mode=int(args[1]) if args.size()>1 else 0
	m=Match.new()
	m.start(8,false,12,7777,[],mode-1)
	var s=m.s
	var n=int(args[2]) if args.size()>2 else 1
	if mode==0:
		if n==1:
			for i in 8:
				s.seats[i].pos=[27,3,7,10,14,18,21,24][i]
				B.buy(s,i,i*4+1)
				B.buy(s,i,i*4+2)
				for j in (i%4):
					B.upgrade(s,i,i*4+1,true)
		s.phase="buy"
	else:
		m._stage("live",s.arena.duration)
		for frame in 301:
			m.tick(C.TICK,[],{})
	var now=Time.get_ticks_usec()
	stage=load("res://view/"+Stages[mode]+".gd").new()
	root.add_child(stage)
	if mode==2:
		stage.local=range(n)
	stage.build(s,true)
	print("Creation ms ",(Time.get_ticks_usec()-now)/1000)
	var moving=mode>0 and args.size()>3
	for i in (int(args[3]) if moving else 12):
		if moving: m.tick(C.TICK,[],{})
		stage.refresh(s,3.31+C.TICK*i,C.TICK)
		await process_frame
	if mode==3 and moving:
		print("Tire marks used ",stage.treads.active)
		assert(stage.treads.active>0)
		for car in stage.cars:
			assert(car.root.transform.is_finite() and car.hull.transform.is_finite())
	await RenderingServer.frame_post_draw
	print("Draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		", primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var image=root.get_texture().get_image()
	image.save_png(args[0])
	stage.queue_free()
	for k in 5:
		await process_frame
	quit()
