extends RefCounted
## Six independently cut pieces on a single die. UV is the outward chip
## direction. The shader opens the joins after every confirmed strike.
const SHAPE=[Vector2(-0.72,1),Vector2(0.69,1),Vector2(1,0.62),Vector2(1,-0.75),
	Vector2(0.79,-1),Vector2(-0.78,-1),Vector2(-1,-0.66),Vector2(-1,0.69)]
static var blocks={}
var pts=PackedVector3Array()
var normals=PackedVector3Array()
var directions=PackedVector2Array()
var ids=PackedInt32Array()
var rng=RandomNumberGenerator.new()

static func rock(variant: int) -> ArrayMesh:
	if not blocks.has(variant):
		var cut=new()
		blocks[variant]=cut._cast(variant)
	return blocks[variant]

func _face(a: Vector3,b: Vector3,c: Vector3,outward: Vector2):
	var n=(c-a).cross(b-a).normalized()
	var start=pts.size()
	pts.append_array([a,b,c])
	normals.append_array([n,n,n])
	directions.append_array([outward,outward,outward])
	ids.append_array([start,start+1,start+2])

func _cast(variant: int) -> ArrayMesh:
	rng.seed=50102+variant*577
	for piece in 6:
		var side=piece%2
		var tier=piece/2
		var origin=Vector3((side-0.5)*1.172,tier*0.949+0.518,0)
		var dir=Vector2(side-0.5,tier-1.0)
		var edge=PackedVector3Array()
		var front=PackedVector3Array()
		var back=PackedVector3Array()
		var face=origin+Vector3.BACK*rng.randf_range(0.496,0.53)
		for p in SHAPE:
			var x=p.x if absf(p.x)>=1.0 else p.x+rng.randf_range(-0.16,0.159)
			var y=p.y if absf(p.y)>=1.0 else p.y+rng.randf_range(-0.142,0.153)
			var v=Vector3(0.58*x,0.464*y,0.0)
			edge.append(origin+v+Vector3.BACK*rng.randf_range(0.265,0.426))
			front.append(face+v*rng.randf_range(0.716,0.877))
			back.append(origin+v*0.95+Vector3.FORWARD*0.55)
		for j in SHAPE.size():
			var next=(j+1)%SHAPE.size()
			_face(face,front[j],front[next],dir)
			_face(front[j],edge[j],edge[next],dir)
			_face(front[j],edge[next],front[next],dir)
			_face(edge[j],back[j],back[next],dir)
			_face(edge[j],back[next],edge[next],dir)
			_face(origin+Vector3.FORWARD*0.55,back[next],back[j],dir)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=pts
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=directions
	data[Mesh.ARRAY_INDEX]=ids
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
