extends SceneTree
## Reproduce a full screen-space overlap on the actual rendering backend.
## Compare an unobstructed control, opaque safe and cutaway on the same
## animation frame. The coat, eyes and face should match the control.
const Match=preload("res://core/match.gd")
const Stage=preload("res://view/roof.gd")
const C=Stage.C
var failures=0
var tested=0
var obscured=0
var remaining=0
var outside=0

func _initialize():
	call_deferred("start")

func capture() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func diff(a: Color,b: Color) -> bool:
	return absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>0.18

func inspect(n: int,i: int,director: bool):
	var m=Match.new()
	m.start(n,false,C.ROUNDS,8237,[],0,true,C.NORMAL,(i&1)==1)
	var s=m.s
	m._stage("live",s.arena.duration)
	var stage=Stage.new()
	root.add_child(stage)
	stage.replay=director
	var a=s.arena
	stage.build(s,false)
	a.actors[i].p=Vector2.ZERO
	a.actors[i].face=Vector2.DOWN
	a.t=4.28
	stage.refresh(s,2.0,C.TICK)
	var camera=stage.camera
	if director:
		var yaw=PI*0.25*i
		camera.look_at_from_position(Vector3(sin(yaw)*10.0,6.2,cos(yaw)*10.0),Vector3.UP)
	var face=stage.actors[i].character.head.global_position-Vector3.UP*0.187
	var look=face.direction_to(camera.position)
	stage.crane.position=face+look*2.82
	stage.crane.quaternion=Quaternion(Vector3.RIGHT,0.22)
	stage.crane.visible=false
	var clean=await capture()
	stage.crane.visible=true
	stage.cutaway.set_shader_parameter("count",0)
	var solid=await capture()
	stage._windows()
	var open=await capture()
	var center=camera.unproject_position(face)
	var scale=Vector2(open.get_size())/root.get_visible_rect().size
	var radius=(camera.unproject_position(face+camera.basis.x)-center).length()*scale.x
	center*=scale
	var cut=0
	var lost=0
	var center_changes=0
	var border=0
	var wide=ceili(radius*1.9)
	for x in range(roundi(center.x)-wide,roundi(center.x)+wide):
		for y in range(roundi(center.y)-wide,roundi(center.y)+wide):
			if x<0 or y<0 or x>=open.get_width() or y>=open.get_height():continue
			var length=Vector2(x+0.5,y+0.5).distance_to(center)/radius
			var clear=clean.get_pixel(x,y)
			if length<0.81:
				if diff(solid.get_pixel(x,y),clear):cut+=1
				if diff(open.get_pixel(x,y),clear):
					if length<0.52:center_changes+=1
					lost+=1
			elif length>1.13 and diff(open.get_pixel(x,y),clear):border+=1
	tested+=1
	obscured+=cut
	remaining+=lost
	outside+=border
	# Postprocess anti-aliasing blends pixels near high-contrast edges.
	# Also run the raw shader without that filter or multisampling.
	var filtered=root.msaa_3d!=Viewport.MSAA_DISABLED or root.screen_space_aa!=Viewport.SCREEN_SPACE_AA_DISABLED
	var allowed=maxi(1,cut/40) if filtered else maxi(1,cut/2000)
	if cut<300 or lost>allowed or center_changes>maxi(1,cut/200) or border<80:
		printerr("Readback ",n,"/",i," director ",director,"   center ",center,"   radius ",radius,"   occlusion ",cut,"   left ",lost,"   border ",border)
		failures+=1
	stage.free()

func start():
	for filtered in [true,false]:
		if not filtered:
			root.msaa_3d=Viewport.MSAA_DISABLED
			root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
		for director in [false,true]:
			for n in [2,8]:
				for i in n:await inspect(n,i,director)
		print("Filtered ",filtered,", overlaps ",tested,", obstructed samples ",obscured,", differing ",remaining,", visible exterior ",outside)
		tested=0
		obscured=0
		remaining=0
		outside=0
	if failures:printerr("Cutaway failures ",failures)
	else:print("PASS cutaway")
	quit(int(failures>0))
