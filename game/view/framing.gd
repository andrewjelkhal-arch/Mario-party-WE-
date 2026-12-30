extends RefCounted
## Convert animated model bounds to the 1600 x 900 overlay's coordinates.
## Hull and gun swivel separately. A figure can lean, tumble or deploy
## a parachute. Recalculate after the director has placed the camera.
var view: Camera3D
var factor: Vector2
var orthographic=false
var axes: Basis
var stage_origin: Vector3
var points={}
var bounds={}
var marks={}
const SCREEN=Rect2(0,0,1600,900)

func begin(camera: Camera3D) -> void:
	view=camera
	factor=SCREEN.size/view.get_viewport().get_visible_rect().size
	orthographic=camera.projection==Camera3D.PROJECTION_ORTHOGONAL
	if orthographic:
		# The projection of a box by an orthographic camera is affine.
		# Absolute axis lengths give exact extrema without eight divides.
		var half=800.0 if camera.keep_aspect==Camera3D.KEEP_WIDTH else 450.0
		var scale_xy=half*2.0/camera.size
		axes=camera.get_camera_transform().basis.transposed().scaled(Vector3(scale_xy,-scale_xy,1.0))
		stage_origin=Vector3(800,450,0)-axes*camera.get_camera_transform().origin
	points.clear()
	bounds.clear()
	marks.clear()

func project(v: Vector3) -> Vector2:
	if not orthographic:return view.unproject_position(v)*factor
	var point=axes*v+stage_origin
	return Vector2(point.x,point.y)

func area(part: VisualInstance3D) -> Rect2:
	var shape=part.get_aabb()
	var pose=part.global_transform
	if orthographic:
		var center=project(pose*shape.get_center())
		var m=axes*pose.basis
		var span=m.x.abs()*shape.size.x+m.y.abs()*shape.size.y+m.z.abs()*shape.size.z
		var dim=Vector2(span.x,span.y)
		return Rect2(center-dim*0.5,dim)
	var rect=Rect2(project(pose*shape.position),Vector2.ZERO)
	for j in range(1,8):
		rect=rect.expand(project(pose*shape.get_endpoint(j)))
	return rect

func car(i: int,model: Dictionary) -> void:
	var deck=area(model.hull.get_child(0))
	var turret=area(model.gun.get_child(0))
	var barrel=area(model.barrel.get_child(0))
	var box=deck.merge(turret).merge(barrel)
	var point=project(model.gun.global_position)
	_add(i,box,point)

func fighter(i: int,model: Dictionary) -> void:
	var figure=model.character
	if not model.root.visible or view.is_position_behind(figure.head.global_position):return
	var skull=area(figure.head.get_child(0).get_child(0))
	var body=area(figure.body.get_child(0).get_child(0))
	if figure.hat:skull=skull.merge(area(figure.hat.get_child(0)))
	if figure.rescue.visible:
		for part in figure.rescue.get_children():
			if part is VisualInstance3D:skull=skull.merge(area(part))
	var box=skull.merge(body)
	var point=project(figure.head.global_position)
	_add(i,box,point)

func _add(i: int,box: Rect2,point: Vector2):
	if not box.intersects(SCREEN):return
	bounds[i]=box.grow(1.5)
	marks[i]=point
	points[i]=Vector2(point.x,box.position.y-4.5)

func sync(stage,racing: bool) -> void:
	begin(stage.camera)
	if racing:
		for i in stage.cars.size():car(i,stage.cars[i])
	else:
		for i in stage.actors:fighter(i,stage.actors[i])

# Protect the visible face or turret with the same projected radius for
# live markers and the two larger name cards in a replay.
func marker_radii(stage,racing: bool) -> Dictionary:
	var sizes={}
	var px=900.0/view.size if racing else 450.0/tan(deg_to_rad(view.fov)*0.5)
	for k in marks:
		if racing:
			sizes[k]=px*0.455
		else:
			var head=stage.actors[k].character.head.global_position
			sizes[k]=px*0.45/maxf(1.0,(view.position-head).dot(view.basis.z))
	return sizes
