extends SceneTree
## Render course cards from the real camera, hazards and AI. No HUD layer.
## ./tools/godot.sh --path game --audio-driver Dummy --resolution 960x540 \
##   --script ../tools/course_art.gd -- /absolute/output/folder
const Match=preload("res://core/match.gd")
const Stages=[preload("res://view/roof.gd"),preload("res://view/cave.gd"),preload("res://view/track.gd"),preload("res://view/board.gd")]
const C=Match.C
const B=Match.B
var args=OS.get_cmdline_user_args()

func _initialize() -> void:
	call_deferred("render")

func render() -> void:
	if args.size()!=1 or not args[0].is_absolute_path():quit(1);return
	DirAccess.make_dir_recursive_absolute(args[0])
	for k in 13:
		var game=k%3 if k<12 else -1
		var layout=k/3
		var model=Match.new()
		var special=layout in [2,3]
		var twist=layout in [1,3]
		model.start(8,false,12,7777,[],game,twist,C.NORMAL,special)
		var s=model.s
		var steps=0
		if game==-1:
			for i in 8:
				s.seats[i].pos=[27,3,7,10,14,18,21,24][i]
				B.buy(s,i,i*4+1)
				B.buy(s,i,i*4+2)
				for j in i%4:
					B.upgrade(s,i,i*4+1,true)
			s.phase="buy"
			s.round=7
		else:
			model._stage("live",s.arena.duration)
			steps=[[230,181,318],[246,264,332],[203,191,121],[263,231,317]][layout][game]
			for i in steps-12:model.tick(C.TICK,[],{})
		var stage=Stages[game].new()
		root.add_child(stage)
		stage.build(s,true)
		for i in 12:
			if game>=0:model.tick(C.TICK,[],{})
			stage.refresh(s,3.3+i*C.TICK,C.TICK)
			if game==0:
				stage.camera.fov=31.0
			elif game==2:
				var focus=Vector3(-7.2,0.72,4.0) if not (special and not twist) else Vector3(7.67,0.42,-2.8)
				stage.camera.size=12.3
				stage.camera.look_at_from_position(focus+preload("res://replay/highlights.gd").CAR_OFFSET,focus)
			elif game==-1:
				stage.camera.position=stage.VIEW-Vector3(5.12,0,0)
				stage.camera.size=24.5
			await process_frame
		await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		frame.resize(640,360,Image.INTERPOLATE_LANCZOS)
		var path=args[0].path_join(str(k)+".png")
		if frame.save_png(path)!=OK:quit(2);return
		print(k," • ",C.TITLES[game] if game>=0 else "City"," ",layout)
		stage.queue_free()
		await process_frame
	quit()
