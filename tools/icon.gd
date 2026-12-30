extends SceneTree
## Render the app icon from the same geometry and light rig as the lobby.
const S=preload("res://view/sculpt.gd")
const Light=preload("res://view/light.gd")
const Actor=preload("res://view/actor.gd")
func _initialize() -> void:
	call_deferred("render")

func render() -> void:
	var ipad="--ipad" in OS.get_cmdline_user_args()
	var vp=SubViewport.new()
	vp.transparent_bg=not ipad
	vp.size=Vector2i(1024,1024)
	vp.msaa_3d=Viewport.MSAA_8X
	vp.own_world_3d=true
	root.add_child(vp)
	var studio=Node3D.new()
	vp.add_child(studio)
	Light.studio(studio,"073449",false,false)
	Light.camera(studio,Vector3(0,0,6),Vector3.ZERO,2.28)
	var field=MeshInstance3D.new()
	field.mesh=QuadMesh.new()
	field.mesh.size=Vector2.ONE*2.28
	field.position.z=-1.75
	var enamel=ShaderMaterial.new()
	enamel.shader=Shader.new()
	enamel.shader.code="""
	shader_type spatial;
	render_mode unshaded;
	void fragment(){
		vec2 uv = UV * 2.0 - 1.0;
		vec2 p = abs(uv) - vec2(.527);
		float d = length(max(p,vec2(0))) + min(max(p.x,p.y),0.0);
		if(d>.441){discard;}
		vec3 brass = mix(vec3(.42,.092,.016),vec3(1.,.78,.19),1.-UV.y);
		brass += vec3(.68,.48,.16)*smoothstep(.415,.427,d)*(1.-smoothstep(.427,.438,d));
		vec3 bay = mix(vec3(.008,.24,.28),vec3(.003,.022,.060),UV.y);
		ALBEDO=mix(bay,brass,smoothstep(.361,.367,d));
	}
	"""
	# iPad supplies its own outer mask. Render to the square edges.
	if ipad:enamel.shader.code=enamel.shader.code.replace("if(d>.441){discard;}","")
	field.material_override=enamel
	studio.add_child(field)
	S.ring(studio,Vector3(0,0,-1.314),0.897,0.016,"efb23c","lit",96).rotation.x=PI/2
	var model=Actor.new()
	studio.add_child(model)
	model.build(0)
	model.head.reparent(studio,false)
	model.head.position=Vector3(-0.019,-0.023,0)
	model.head.rotation=Vector3(-0.167,0.323,0.096)
	model.head.scale=Vector3.ONE*1.099
	model.free()
	var dice=S.group(studio,Vector3(-0.678,-0.642,1.05))
	dice.rotation=Vector3(0.19,0.145,0.23)
	S.box(dice,Vector3.ZERO,Vector3.ONE*0.505,"ffeabe",0.091)
	for k in [0,2,4,6,8]:
		S.drum(dice,Vector3((k%3-1)*0.13,(k/3-1)*0.13,0.249),0.042,0.042,0.012,"0b1931","flat",24).rotation.x=PI*0.5
	for a in [Vector3(0.749,0.71,0.8),Vector3(-0.81,0.23,0.8)]:
		var star=S.group(studio,a)
		star.rotation.z=0.067
		for k in 4:
			var d=Vector3(0,0.062,0).rotated(Vector3.BACK,PI*0.5*k)
			S.drum(star,d,0.041,0.001,0.136,"fff8ce","neon",4).rotation.z=PI*0.5*k
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	for frame in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var pic=vp.get_texture().get_image()
	print("Top left ",pic.get_pixel(0,0))
	if ipad:pic.convert(Image.FORMAT_RGB8)
	var result=pic.save_png("res://assets/ipad/icon.png" if ipad else "res://assets/icon.png")
	if result!=OK:
		quit(1)
		return
	vp.queue_free()
	await process_frame
	quit()
