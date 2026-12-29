extends RefCounted
const S=preload("res://view/sculpt.gd")

static func studio(parent: Node3D, bg: String="0d425a", cold: bool=false, shadows: bool=true) -> WorldEnvironment:
	var w=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(bg)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b9ddff" if cold else "ffdaca")
	env.ambient_light_energy=0.55
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=0.95
	env.tonemap_white=1.85
	env.adjustment_enabled=true
	env.adjustment_saturation=1.05
	env.adjustment_contrast=1.05
	w.environment=env
	parent.add_child(w)
	sun(parent,Vector3(-49,-42,-10),"ffe1b7" if not cold else "aaddff",1.43,shadows).name="KeyLight"
	sun(parent,Vector3(-28,138,35),"ffaf5e" if not cold else "38dffa",1.71).name="RimLight"
	sun(parent,Vector3(-12,55,0),"8cd7ff",0.50)
	return w

# Quality is local. Leave the active scene, animation and match clock alone.
static func set_quality(stage: Node3D,high: bool) -> void:
	var light=stage.get_node_or_null("KeyLight")
	if light:light.shadow_enabled=high
	if stage.has_method("quality"):stage.quality(high)

static func sun(parent: Node3D, turn: Vector3, color: String, energy: float, shadows: bool=false) -> DirectionalLight3D:
	var n=DirectionalLight3D.new()
	n.rotation_degrees=turn
	n.light_color=Color(color)
	n.light_energy=energy
	n.shadow_enabled=shadows
	n.directional_shadow_max_distance=82.0
	n.shadow_normal_bias=1.75
	n.shadow_bias=0.12
	n.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	n.light_angular_distance=0.75
	parent.add_child(n)
	return n

static func camera(parent: Node, pos: Vector3, target: Vector3, size: float=0.0) -> Camera3D:
	var n=Camera3D.new()
	parent.add_child(n)
	n.position=pos
	n.look_at_from_position(pos,target)
	n.current=true
	n.near=0.06
	n.far=270
	if size>0:
		n.projection=Camera3D.PROJECTION_ORTHOGONAL
		n.size=size
	return n
