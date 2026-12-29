extends SceneTree
## Generate circular avatar illustrations directly from the animated 3D cast.
## Run with a graphical Godot instance from game/. Native alpha via SubViewport.
const Actor=preload("res://view/actor.gd")
const Light=preload("res://view/light.gd")
const C=preload("res://core/config.gd")

func _initialize() -> void:
	call_deferred("make")

func make() -> void:
	var vp=SubViewport.new()
	vp.transparent_bg=true
	vp.size=Vector2i(384,384)
	vp.msaa_3d=Viewport.MSAA_4X
	vp.own_world_3d=true
	root.add_child(vp)
	var studio=Node3D.new()
	vp.add_child(studio)
	Light.studio(studio,"182437",false,false)
	Light.camera(studio,Vector3(0,1.75,6.0),Vector3(0,1.49,0),1.90)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/faces"))
	for i in C.MAX_PLAYERS:
		var model=Actor.new()
		studio.add_child(model)
		model.build(i)
		model.pose(0.86)
		for eye in model.eyes:
			eye.scale.y=1
		model.rotation.y=0.316
		model.head.rotation.z=-0.065
		if i==3:
			model.position.y=-0.20
		if i==4:
			model.position.y=-0.08
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		for frame in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		var im=vp.get_texture().get_image()
		im.save_png("res://assets/faces/%d.png"%i)
		model.free()
	quit()
