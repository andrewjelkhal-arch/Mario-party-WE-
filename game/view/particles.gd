extends Node3D
## Single draw for the active chips, sparks or flying bills in a camera.
## Every point is evaluated from its launch pose. A replay rendered at a
## lower frame rate follows the same ballistic arcs as the live camera.
var pieces=[]
var cursor=0
var rng=RandomNumberGenerator.new()
var cloud=MultiMesh.new()
var filter=Callable()

func setup(count: int) -> void:
	rng.seed=16830
	cloud.transform_format=MultiMesh.TRANSFORM_3D
	cloud.use_colors=true
	cloud.mesh=BoxMesh.new()
	cloud.instance_count=count
	cloud.visible_instance_count=0
	var batch=MultiMeshInstance3D.new()
	batch.multimesh=cloud
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://view/fragments.gdshader")
	batch.material_override=mat
	add_child(batch)
	for i in count:pieces.append({"t":-1.0})

func rewind() -> void:
	cursor=0
	rng.seed=16830
	cloud.visible_instance_count=0
	for p in pieces:p.t=-1.0

func burst(pos: Vector3, palette: Array, count: int=14, power: float=1.0, bills: bool=false) -> void:
	for j in count:
		var p=pieces[cursor]
		cursor=(cursor+1)%pieces.size()
		p.t=rng.randf_range(0.31,0.82)*power
		p.total=p.t
		var nudge=Vector3(rng.randf_range(-1,1),0,rng.randf_range(-1,1)).normalized()
		p.v=(nudge*rng.randf_range(1.15,6.02)+Vector3.UP*rng.randf_range(2.0,7.26))*power
		p.gravity=12.0 if bills else 21.0
		p.spin=Vector3(rng.randf_range(-7,9),rng.randf_range(-10,12),rng.randf_range(-7,9))
		var ink=palette[j%palette.size()]
		p.color=Color(ink) if ink is String else ink
		p.origin=pos+nudge*0.16
		p.size=(Vector3(0.442,0.032,0.231) if bills else Vector3(0.125,0.119,0.245))*rng.randf_range(0.51,1.5)*power

func step(dt: float) -> void:
	var count=0
	for p in pieces:
		if p.t<=0:continue
		p.t-=dt
		if p.t<=0:continue
		var elapsed=p.total-p.t
		var point=p.origin+p.v*elapsed+Vector3.DOWN*(0.5*elapsed*elapsed*p.gravity)
		var dim=p.size*clampf(p.t*5,0.01,1.0)
		if filter.is_valid():
			var amount=filter.call(point,dim.length()*0.5)
			if amount<0.05:continue
			dim*=amount
		var pose=Basis.from_euler(p.spin*elapsed)*Basis.from_scale(dim)
		cloud.set_instance_transform(count,Transform3D(pose,point))
		cloud.set_instance_color(count,p.color)
		count+=1
	cloud.visible_instance_count=count
