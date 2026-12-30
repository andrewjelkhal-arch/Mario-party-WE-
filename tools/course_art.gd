extends SceneTree
## Render course cards from the real camera, hazards and AI. No HUD layer.
## ./tools/godot.sh --path game --audio-driver Dummy --resolution 960x540 \
##   --script ../tools/course_art.gd -- /absolute/output/folder
const Match=preload("res://core/match.gd")
const Stages=[preload("res://view/roof.gd"),preload("res://view/cave.gd"),preload("res://view/track.gd"),preload("res://view/board.gd")]
const C=Match.C
const B=Match.B
var args=OS.get_cmdline_user_args()

# Each row uses the same seed and actual game clock as a practice round.
# Choose different moments for the close counter, safe, scoring ring and
# combination. The moving vault doors and oncoming trucks are time-based.
const FRAMES=[[46,770,397],[252,276,173],[249,405,883],[247,1741,89]]
const Roof=preload("res://arenas/rooftop.gd")
const HILL=[Vector3.ZERO,Vector3(6,6,10),Vector3(0,11,8),Vector3(9,11,5)]
const BEND=[Vector3(7.6,0.51,4.8),Vector3(-3.1,0.51,-5.3),Vector3(9.19,0.51,-5.3),Vector3(10.5,0.5,-4.5)]
const TRACK=[Vector3(3,6,6),Vector3(6,6,-7),Vector3(2,15,-6),Vector3(6,17,-3)]

func rooftop(cam: Camera3D,arena: Dictionary,layout: int) -> void:
	if layout==0:
		var a=arena.actors[4].p
		var b=arena.actors[3].p
		var mid=a.lerp(b,0.5)
		var target=Vector3(mid.x,1.05,mid.y)
		var side=a.direction_to(b).orthogonal()
		cam.fov=26.0
		cam.look_at_from_position(target+Vector3(side.x*6.85,3.01,side.y*6.85),target)
		cam.rotate_object_local(Vector3.BACK,0.095)
		return
	var center=Roof.zone(arena)
	if layout==1:center=Roof.swing(arena).p.lerp(Vector2(0,1.5),0.33)
	if layout==3:center=center.lerp(Roof.swing(arena).p,0.4)+Vector2.LEFT*0.99
	var focus=Vector3(center.x,0.78 if layout==3 else 0.97,center.y)
	cam.fov=[26.0,28.0,29.0,30.0][layout]
	cam.look_at_from_position(focus+HILL[layout],focus)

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
			steps=FRAMES[layout][game]
			for i in steps-12:model.tick(C.TICK,[],{})
			if s.phase!="live":quit(3);return
		var stage=Stages[game].new()
		root.add_child(stage)
		stage.build(s,true)
		for i in 12:
			if game>=0:model.tick(C.TICK,[],{})
			stage.refresh(s,3.3+i*C.TICK,C.TICK)
			if game==0:
				rooftop(stage.camera,s.arena,layout)
			elif game==2:
				stage.camera.size=[5.3,5.3,6.74,5.93][layout]
				stage.camera.look_at_from_position(BEND[layout]+TRACK[layout],BEND[layout])
			elif game==-1:
				stage.camera.position=stage.VIEW-Vector3(5.12,0,0)
				stage.camera.size=24.5
			await process_frame
		await RenderingServer.frame_post_draw
		if twist and game==0 and not stage.crane.visible:quit(4);return
		var frame=root.get_texture().get_image()
		frame.resize(640,360,Image.INTERPOLATE_LANCZOS)
		var path=args[0].path_join(str(k)+".png")
		if frame.save_png(path)!=OK:quit(2);return
		print(k," • ",C.TITLES[game] if game>=0 else "City"," ",layout)
		stage.queue_free()
		await process_frame
	quit()
