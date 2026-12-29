extends RefCounted
## Native mesh kit. Rounded silhouettes, saturated lacquer and brass inlays.
## Keep primitives while animating, batch repeated static geometry after setup.
const GOLD = "ffbb42"
const BRASS = "c57a27"
const INK = "162136"
const CREAM = "fff1cf"
const EBONY = "10182b"

static var shapes: Dictionary = {}
static var materials: Dictionary = {}

static func paint(hex, finish: String="satin") -> StandardMaterial3D:
	var col = Color(hex) if hex is String else hex
	var key = str(col.to_rgba32())+finish
	if materials.has(key):
		return materials[key]
	var mat = StandardMaterial3D.new()
	mat.albedo_color=col
	mat.set_meta("finish",finish)
	mat.roughness=0.64
	match finish:
		"gold":
			mat.roughness=0.31
			mat.metallic=0.45
		"glass":
			mat.roughness=0.16
			mat.metallic=0.24
		"lit":
			mat.emission_enabled=true
			mat.emission=col
			mat.emission_energy_multiplier=0.62
		"flat","shadow":
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		"cloth":
			mat.roughness=0.98
		"neon":
			mat.emission_enabled=true
			mat.emission=col
			mat.emission_energy_multiplier=2.0
	if col.a<0.995:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	materials[key]=mat
	return mat

static func group(parent: Node, at: Vector3=Vector3.ZERO, label: String="") -> Node3D:
	var node=Node3D.new()
	if not label.is_empty():
		node.name=label
	node.position=at
	parent.add_child(node)
	return node

static func item(parent: Node, mesh: Mesh, at: Vector3, color, finish: String="satin") -> MeshInstance3D:
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.position=at
	n.material_override=paint(color,finish)
	if finish in ["flat","shadow","neon"] or n.material_override.albedo_color.a<0.99:
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

static func ball(parent: Node, pos: Vector3, size: Vector3, color, finish: String="satin", segments: int=20) -> MeshInstance3D:
	# Preserve head and body silhouettes. Small buttons, pupils, fingers
	# and inner details occupy only a handful of pixels even on a replay.
	var diameter=maxf(size.x,maxf(size.y,size.z))
	if diameter<0.115:segments=mini(12,segments)
	elif diameter<0.325:segments=mini(16,segments)
	var key="ball"+str(segments)
	if not shapes.has(key):
		var mesh=SphereMesh.new()
		mesh.radius=0.5
		mesh.height=1
		mesh.radial_segments=segments
		mesh.rings=maxi(4,segments/2)
		shapes[key]=mesh
	var n=item(parent,shapes[key],pos,color,finish)
	n.scale=size
	return n

static func box(parent: Node, pos: Vector3, dim: Vector3, color, radius: float=0.0, finish: String="satin") -> MeshInstance3D:
	if radius<=0.0:
		if not shapes.has("cube"):
			shapes.cube=BoxMesh.new()
		var n=item(parent,shapes.cube,pos,color,finish)
		n.scale=dim
		return n
	radius=minf(radius,minf(dim.x,minf(dim.y,dim.z))*0.49)
	var key="round"+str(dim)+str(radius)
	if not shapes.has(key):
		shapes[key]=_bevel(dim*0.5,radius)
	return item(parent,shapes[key],pos,color,finish)

static func _bevel(half: Vector3, r: float) -> ArrayMesh:
	var mesh = ArrayMesh.new()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var pts=PackedVector3Array()
	var norms=PackedVector3Array()
	var ind=PackedInt32Array()
	var core=half-Vector3.ONE*r
	var columns=[]
	# Each round edge spans two cube faces. Keep four sections across a
	# broad roundover, two on thin beams, trim and clothing. The flat
	# centers stay flat and the face boundaries share radial normals.
	for axis in 3:
		var h=half[axis]
		var c=core[axis]
		columns.append([-h,-c,c,h] if r<=0.074 else [-h,-c-r*0.38,-c,c,c+r*0.38,h])
	var width=columns[0].size()
	for axis in 3:
		var u=(axis+1)%3
		var v=(axis+2)%3
		for sign_dir in [-1,1]:
			var base=pts.size()
			for y in width:
				for x in width:
					var p=Vector3.ZERO
					p[axis]=half[axis]*sign_dir
					p[u]=columns[u][x]
					p[v]=columns[v][y]
					var anchor=p.clamp(-core,core)
					var normal=(p-anchor).normalized()
					pts.append(anchor+normal*r)
					norms.append(normal)
			for y in width-1:
				for x in width-1:
					var k=base+width*y+x
					var below=k+width
					if sign_dir==1:
						ind.append_array([k,below,k+1,k+1,below,below+1])
					else:
						ind.append_array([k,k+1,below,k+1,below+1,below])
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_INDEX]=ind
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func drum(parent: Node, pos: Vector3, bottom: float, top: float, height: float, color, finish: String="satin",segments: int=24) -> MeshInstance3D:
	var radius=maxf(top,bottom)
	# Unit-height frusta are scaled at the instance, including cave rocks.
	# Height must not break batches of the same shape at different sizes.
	var key="cyl%d %.4f %.4f"%[segments,bottom/radius,top/radius]
	if not shapes.has(key):
		var mesh=CylinderMesh.new()
		mesh.rings=0
		mesh.radial_segments=segments
		mesh.top_radius=top/radius
		mesh.bottom_radius=bottom/radius
		mesh.height=1.0
		shapes[key]=mesh
	var n=item(parent,shapes[key],pos,color,finish)
	n.scale=Vector3(radius,height,radius)
	return n

static func bar(parent: Node, start: Vector3, end: Vector3, width: float, color, finish: String="satin", segments: int=10) -> MeshInstance3D:
	var n=drum(parent,(start+end)*0.5,width,width,start.distance_to(end),color,finish,segments)
	n.quaternion=Quaternion(Vector3.UP,start.direction_to(end))
	return n

static func ring(parent: Node, pos: Vector3, radius: float, thickness: float, color, finish: String="satin",segments: int=48) -> MeshInstance3D:
	var ratio=thickness/radius
	var key="ring%d %.4f"%[segments,ratio]
	if not shapes.has(key):
		var mesh=TorusMesh.new()
		mesh.inner_radius=maxf(0.001,1-ratio)
		mesh.outer_radius=1+ratio
		mesh.rings=segments
		mesh.ring_segments=8
		shapes[key]=mesh
	var n=item(parent,shapes[key],pos,color,finish)
	n.scale=Vector3.ONE*radius
	return n

# A circular sector on the local XZ plane, centred on +Z. Front-facing
# winding and unshaded tint keep range cues legible in the mobile renderer.
static func sector(parent: Node, pos: Vector3, inner: float, outer: float, half_angle: float, col, segments: int=36) -> MeshInstance3D:
	var key="sector:%s:%s:%s:%s"%[inner,outer,half_angle,segments]
	if not shapes.has(key):
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		var verts=PackedVector3Array()
		for k in segments+1:
			var angle=lerpf(-half_angle,half_angle,float(k)/segments)
			var unit=Vector3(sin(angle),0,cos(angle))
			verts.append(unit*inner)
			verts.append(unit*outer)
		data[Mesh.ARRAY_VERTEX]=verts
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP,data)
		shapes[key]=mesh
	return item(parent,shapes[key],pos,col,"flat")

static func text3(parent: Node, txt: String, pos: Vector3, height: float, color, outline: int=0) -> Label3D:
	var tag=Label3D.new()
	tag.font=preload("res://assets/fonts/BarlowCondensed-Black.ttf")
	tag.font_size=72
	tag.pixel_size=height/54.0
	tag.text=txt
	tag.position=pos
	tag.modulate=Color(color)
	tag.outline_size=outline
	tag.outline_modulate=Color("101d32")
	tag.alpha_cut=Label3D.ALPHA_CUT_DISABLED
	tag.shaded=false
	tag.double_sided=false
	parent.add_child(tag)
	return tag

static func shade(parent: Node, at: Vector3, width: float, depth: float, opacity: float=0.34) -> Node3D:
	# A flattened transparent sphere used to shade both front and back.
	# One contact disc with their combined alpha costs one layer instead.
	if not shapes.has("shade"):
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		var points=PackedVector3Array([Vector3.ZERO])
		var indices=PackedInt32Array()
		for i in 32:
			var angle=TAU*i/32.0
			points.append(Vector3(cos(angle),0,sin(angle))*0.5)
			indices.append_array([0,i+1,1+(i+1)%32])
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_INDEX]=indices
		var disc=ArrayMesh.new()
		disc.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		shapes.shade=disc
	var n=item(parent,shapes.shade,at,Color(0.02,0.035,0.076,opacity*(2.0-opacity)),"shadow")
	n.scale=Vector3(width,1.0,depth)
	return n

static func batch(root: Node3D) -> void:
	var buckets={}
	_gather(root,Transform3D.IDENTITY,buckets)
	for instances in buckets.values():
		if instances.size()<2:
			continue
		var first=instances[0][0]
		var batch_mesh=MultiMesh.new()
		batch_mesh.transform_format=MultiMesh.TRANSFORM_3D
		batch_mesh.mesh=first.mesh
		var vertex_color=instances[0][2]
		batch_mesh.use_colors=vertex_color
		batch_mesh.instance_count=instances.size()
		var m=MultiMeshInstance3D.new()
		m.multimesh=batch_mesh
		if vertex_color:
			var surface=first.material_override.duplicate()
			surface.albedo_color=Color.WHITE
			surface.vertex_color_use_as_albedo=true
			surface.vertex_color_is_srgb=true
			m.material_override=surface
		else:
			m.material_override=first.material_override
		m.cast_shadow=first.cast_shadow
		root.add_child(m)
		for i in instances.size():
			batch_mesh.set_instance_transform(i,instances[i][1])
			if vertex_color:
				batch_mesh.set_instance_color(i,instances[i][0].material_override.albedo_color)
			instances[i][0].free()

static func _gather(parent: Node3D, trans: Transform3D, buckets: Dictionary) -> void:
	for child in parent.get_children():
		if not child is Node3D:
			continue
		if child is MeshInstance3D and child.material_override:
			var mat=child.material_override
			var finish=mat.get_meta("finish","")
			var colored=finish in ["glass","gold","cloth","satin"] and mat.albedo_color.a==1 and mat.cull_mode==BaseMaterial3D.CULL_BACK
			var key=str(child.mesh.get_instance_id())+"_"+(finish if colored else str(mat.get_instance_id()))
			if not buckets.has(key):
				buckets[key]=[]
			buckets[key].append([child,trans*child.transform,colored])
		elif child is Node3D and not child is VisualInstance3D:
			_gather(child,trans*child.transform,buckets)
