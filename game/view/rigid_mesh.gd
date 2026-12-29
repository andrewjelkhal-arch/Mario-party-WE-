extends RefCounted
## One draw per joint, preserving real geometry, normals and surface finishes.
## Only for opaque, rigid, single-surface triangle parts made by Sculpt.
## The keys below refer to a finite cast of meshes, never to matches or seats.
static var material: ShaderMaterial
static var cache={}
static var shapes={}
static var offsets={}
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var settings=PackedVector2Array()
var indices=PackedInt32Array()

static func join(root: Node3D,key: String) -> void:
	if not cache.has(key):
		var builder=new()
		builder.collect(root,Transform3D.IDENTITY)
		cache[key]=builder.finish()
	for child in root.get_children():child.free()
	var instance=MeshInstance3D.new()
	instance.mesh=cache[key]
	if material==null:
		material=ShaderMaterial.new()
		material.shader=preload("res://view/rigid_mesh.gdshader")
	instance.material_override=material
	root.add_child(instance)

func collect(root: Node3D,base: Transform3D) -> void:
	for child in root.get_children():
		var pose=base*child.transform
		if child is MeshInstance3D:
			add(child.mesh,child.material_override,pose)
		else:
			assert(not child is VisualInstance3D)
			collect(child,pose)

func add(mesh: Mesh,mat: StandardMaterial3D,pose: Transform3D) -> void:
	assert(mesh.get_surface_count()==1 and mat.albedo_color.a>0.99)
	if not shapes.has(mesh):shapes[mesh]=mesh.surface_get_arrays(0)
	var part=shapes[mesh]
	var start=vertices.size()
	var points: PackedVector3Array=part[Mesh.ARRAY_VERTEX]
	var direction: PackedVector3Array=part[Mesh.ARRAY_NORMAL]
	vertices.append_array(pose*points)
	var normal_matrix=Transform3D(pose.basis.inverse().transposed(),Vector3.ZERO)
	var n: PackedVector3Array=normal_matrix*direction
	for i in n.size():n[i]=n[i].normalized()
	normals.append_array(n)
	var paint=mat.albedo_color
	paint.a=mat.emission_energy_multiplier*0.5 if mat.emission_enabled else 0.0
	var tints=PackedColorArray()
	tints.resize(points.size())
	tints.fill(paint)
	colors.append_array(tints)
	var finish_uv=PackedVector2Array()
	finish_uv.resize(points.size())
	finish_uv.fill(Vector2(mat.roughness,mat.metallic))
	settings.append_array(finish_uv)
	# Actors and parcels reuse the same pieces in the same order with
	# different paint. Shift each index buffer once, always on a copy.
	if not offsets.has(mesh):offsets[mesh]={}
	if not offsets[mesh].has(start):
		var id: PackedInt32Array=part[Mesh.ARRAY_INDEX].duplicate()
		for i in id.size():id[i]+=start
		offsets[mesh][start]=id
	indices.append_array(offsets[mesh][start])

func finish() -> ArrayMesh:
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_TEX_UV]=settings
	data[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
