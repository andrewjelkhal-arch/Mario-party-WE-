extends MultiMeshInstance3D
## Two short trails from the rear wheels. Draw every car's rubber marks in
## one batch and retire old segments. Sample world distance, not render FPS.
const CAPACITY=448
const LIFE=1.34
const WIDTH=0.142
const MIN_EDGE=0.225
const MAX_EDGE=1.8
var cursor=0
var age=PackedFloat32Array()
var weight=PackedFloat32Array()
var active=0

func _init() -> void:
	var surface=StandardMaterial3D.new()
	surface.vertex_color_use_as_albedo=true
	surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var plane=PlaneMesh.new()
	plane.size=Vector2.ONE
	plane.material=surface
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=plane
	batch.instance_count=CAPACITY
	batch.visible_instance_count=0
	multimesh=batch
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	age.resize(CAPACITY)
	age.fill(-1.0)
	weight.resize(CAPACITY)

func rewind() -> void:
	active=0
	cursor=0
	age.fill(-1.0)
	multimesh.visible_instance_count=0

func fade(dt: float) -> void:
	for i in active:
		if age[i]<=0.0: continue
		age[i]-=dt
		var alpha=weight[i]*smoothstep(0.0,LIFE-0.26,age[i])
		multimesh.set_instance_color(i,Color(0.019,0.036,0.078,alpha))

func mark(car: Dictionary,center: Vector2,facing: Vector2,slip: float) -> void:
	var axle=center-facing*0.64
	var left=Vector2(-facing.y,facing.x)*0.56
	var strength=clampf((absf(slip)-1.05)*0.17,0.0,0.47)
	if strength<0.03 or not car.has("axle"):
		car.axle=axle
		car.wheel_offset=left
		return
	if axle.distance_squared_to(car.axle)<MIN_EDGE*MIN_EDGE:
		return
	for side in [-1,1]:
		var start=car.axle+car.wheel_offset*side
		var finish=axle+left*side
		var delta=finish-start
		var length=delta.length()
		if length>MAX_EDGE or length<0.017: continue
		var basis=Basis(Vector3.UP,-delta.angle()).scaled_local(Vector3(length+0.039,1.0,WIDTH))
		var mid=(start+finish)*0.5
		var pose=Transform3D(basis,Vector3(mid.x,0.043,mid.y))
		multimesh.set_instance_transform(cursor,pose)
		multimesh.set_instance_color(cursor,Color(0.019,0.036,0.078,strength))
		weight[cursor]=strength
		age[cursor]=LIFE
		cursor=(cursor+1)%CAPACITY
		active=mini(CAPACITY,active+1)
	multimesh.visible_instance_count=active
	car.axle=axle
	car.wheel_offset=left
