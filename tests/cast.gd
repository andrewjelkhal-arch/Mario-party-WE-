extends SceneTree
const Actor=preload("res://view/actor.gd")
const Light=preload("res://view/light.gd")
const Show=preload("res://view/showtime.gd")
const S=preload("res://view/sculpt.gd")
func _initialize():
	call_deferred("paint")
func paint():
	var world=Node3D.new()
	root.add_child(world)
	Light.studio(world)
	Light.camera(world,Vector3(0,2.7,13.4),Vector3(0,1.4,0),6.4)
	var args=OS.get_cmdline_user_args()
	var mood=args[1] if args.size()>1 else "plain"
	var stamp=float(args[2]) if args.size()>2 else 1.82
	for i in 8:
		var base=S.group(world,Vector3((i%4-1.5)*2.72,1.55-(i/4)*3.14,0))
		var p=Actor.new()
		base.add_child(p)
		var portrait=mood in ["idle","win","still"]
		p.build(i,portrait,mood=="sub",portrait)
		if portrait:Show.show(p,stamp,mood=="win",mood=="still",false)
		else:p.pose(stamp)
		p.rotation.y= -0.24*(i%4-1.5)
		S.drum(base,Vector3.DOWN*0.085,1,1,0.14,"18354d")
		S.ring(base,Vector3.ZERO,0.96,0.032,"f7c432")
		S.shade(base,Vector3.ZERO,1.72,0.84)
	for i in 9:
		await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.save_png(OS.get_cmdline_user_args()[0])
	quit()
