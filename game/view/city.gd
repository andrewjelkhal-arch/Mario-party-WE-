extends RefCounted
## Shared district architecture. Coordinates are in metres, y up, +z south.
const S=preload("res://view/sculpt.gd")
const C=preload("res://core/config.gd")
const GLASS=["115876","226683","0c5562","23556d","194c66","316f76"]
const MASONRY=["efbe87","dc6554","d38a67","ffd9a3","57878d","58b5ab","ff8c54"]
const LEAVES=["299767","47b95f","479657","aac84d","4aaf88"]
const WATER_SHADER=preload("res://view/bay.gdshader")

static func water(parent: Node3D, level: float=-1.65) -> MeshInstance3D:
	var ocean=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(300,300)
	ocean.mesh=plane
	var mat=ShaderMaterial.new()
	mat.shader=WATER_SHADER
	ocean.material_override=mat
	ocean.position.y=level
	ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ocean)
	return ocean

static func coin(parent: Node3D, pos: Vector3, size: float, flat: bool=false) -> Node3D:
	var root=S.group(parent,pos)
	root.scale=Vector3.ONE*size
	S.drum(root,Vector3.ZERO,0.5,0.5,0.13,S.BRASS,"gold",32)
	S.drum(root,Vector3(0,0.025,0),0.46,0.46,0.117,S.GOLD,"gold",32)
	S.ring(root,Vector3(0,0.05,0),0.46,0.042,"ffe178","gold")
	var mark=S.text3(root,"$",Vector3(0,0.096,0),0.55,"a76419")
	mark.rotation.x=-PI/2
	if not flat:
		root.rotation.x=PI/2
	return root

static func tower(parent: Node3D, pos: Vector3, floors: int, tone: String, type: int=0, width: float=1.0) -> Node3D:
	var node=S.group(parent,pos)
	node.set_meta("floors",floors)
	node.scale=Vector3(width,width,width)
	var stone=Color(tone)
	var lintel=stone.lightened(0.28)
	var pane=GLASS[type%GLASS.size()]
	var h=floors*0.31
	S.box(node,Vector3(0,0.05,0),Vector3(1.35,0.10,1.15),"173c50",0.036)
	S.box(node,Vector3(0,h*0.5+0.105,0),Vector3(1.17,h,0.99),pane,0.034,"glass")
	for k in floors:
		var y=0.213+k*0.31
		S.box(node,Vector3(0,y-0.075,0),Vector3(1.207,0.088,1.025),stone)
		if (type+k)%3!=0:
			S.box(node,Vector3(((k*5+type)%4-1.5)*0.265,y+0.069,0),Vector3(0.184,0.119,1.004),"ffd786",0,"lit" if k%2 else "satin")
	for i in 2:
		for j in 2:
			S.box(node,Vector3(0.552*(i*2-1),h*0.5+0.10,0.47*(j*2-1)),Vector3(0.102,h+0.061,0.101),lintel)
	if type%2==0:
		for n in [-1,0,1]:
			S.box(node,Vector3(n*0.26,h*0.5+0.10,0),Vector3(0.06,h+0.08,1.044),stone)
	S.box(node,Vector3(0,h+0.114,0),Vector3(1.289,0.132,1.08),lintel,0.039)
	S.box(node,Vector3(0,h+0.183,0),Vector3(1.088,0.038,0.896),stone.darkened(0.18))
	match type%4:
		0:
			S.box(node,Vector3(0.018,h+0.248,-0.018),Vector3(0.71,0.231,0.54),stone,0.039)
			S.box(node,Vector3(0.018,h+0.373,-0.018),Vector3(0.748,0.055,0.573),lintel)
			S.drum(node,Vector3(0,h+0.515,0),0.056,0.022,0.31,S.GOLD,"gold",8)
		1:
			for i in [-1,1]:
				S.drum(node,Vector3(i*0.262,h+0.255,-0.18),0.158,0.158,0.127,pane)
				S.drum(node,Vector3(i*0.262,h+0.319,-0.18),0.111,0.111,0.027,lintel)
		2:
			S.box(node,Vector3(0,h+0.27,0),Vector3(0.892,0.171,0.595),pane,0.038)
			S.box(node,Vector3(0,h+0.38,0),Vector3(0.926,0.052,0.649),lintel)
		3:
			S.drum(node,Vector3(0.168,h+0.347,-0.081),0.217,0.217,0.306,stone,"satin",12)
			S.drum(node,Vector3(0.168,h+0.559,-0.081),0.253,0.005,0.135,pane,"satin",12)
	return node

static func tree(parent: Node3D, pos: Vector3, size: float=1.0,variant: int=0) -> void:
	var stem=S.group(parent,pos)
	stem.scale=Vector3.ONE*size
	S.drum(stem,Vector3.UP*0.36,0.081,0.058,0.73,"724938","satin",8)
	var a=LEAVES[variant%LEAVES.size()]
	if variant%3==0:
		S.ball(stem,Vector3(0,0.81,0),Vector3(0.56,1.38,0.56),a,"cloth",12)
	else:
		S.ball(stem,Vector3(0,0.808,0),Vector3(0.874,0.824,0.836),a,"cloth",12)
		S.ball(stem,Vector3(0.196,0.973,0.036),Vector3(0.581,0.572,0.616),Color(a).lightened(0.07),"cloth",12)
	S.shade(stem,Vector3.UP*0.015,0.815,0.76,0.22)

static func road(parent: Node3D, p: Vector3, length: float, angle: float=0.0, width: float=1.45) -> void:
	var road_root=S.group(parent,p)
	road_root.rotation.y=angle
	S.box(road_root,Vector3.ZERO,Vector3(length,0.062,width),"3a5058")
	for side in [-1,1]:
		S.box(road_root,Vector3(0,0.038,side*width*0.496),Vector3(length,0.052,0.092),"e6be8c")
	for k in floori(length/0.715):
		S.box(road_root,Vector3(-length*0.5+0.3+k*0.715,0.041,0),Vector3(0.353,0.016,0.045),"e1ca97")

static func cab(parent: Node3D,color: String="ffb027") -> Node3D:
	var car=S.group(parent)
	S.box(car,Vector3(0,0.174,0),Vector3(0.82,0.241,0.41),color,0.064)
	S.box(car,Vector3(-0.067,0.318,0),Vector3(0.41,0.206,0.35),"19485c",0.053)
	S.box(car,Vector3(-0.074,0.405,0),Vector3(0.385,0.053,0.36),color,0.022)
	for side in [-1,1]:
		S.drum(car,Vector3(side*0.25,0.095,0),0.095,0.095,0.438,S.INK,"satin",12).rotation.x=PI/2
		S.box(car,Vector3(0.399,0.2,side*0.12),Vector3(0.046,0.089,0.112),"ffde86",0.022,"lit")
	return car

static func yacht(parent: Node3D, color: String) -> Node3D:
	var ship=S.group(parent)
	S.ball(ship,Vector3(0,0.006,0),Vector3(2.5,0.54,0.834),"ffe9be","satin",12)
	S.box(ship,Vector3(-0.22,0.264,0),Vector3(1.221,0.19,0.62),color,0.066)
	S.box(ship,Vector3(-0.269,0.414,0),Vector3(0.73,0.22,0.581),"265877",0.058)
	S.box(ship,Vector3(-0.269,0.55,0),Vector3(0.812,0.086,0.63),"fff1da",0.034)
	for side in [-1,1]:
		for j in 8:
			var n=S.ball(ship,Vector3(-1.12-j*0.28,0.057,side*(0.328+0.095*j)),Vector3(0.64-j*0.042,0.06,0.1),Color(0.55,0.93,1,0.59),"flat",8)
			n.rotation.y=side*0.32
	return ship

static func deco(parent: Node3D,p: Vector3,size: float=1.0) -> Node3D:
	var bank=S.group(parent,p)
	bank.scale=Vector3.ONE*size
	for k in 4:
		var edge=3.89-0.29*k
		S.box(bank,Vector3(0,k*0.106+0.055,0),Vector3(edge,0.114,edge),"edce99",0.046)
	for k in 3:
		var w=[2.86,2.036,1.248][k]
		var h=[1.56,1.48,0.845][k]
		var bottom=[0.42,1.98,3.46][k]
		var y=bottom+h/2
		S.box(bank,Vector3(0,y,0),Vector3(w,h,w),"134960",0.067,"glass")
		for r in 4:
			var face=S.group(bank)
			face.rotation.y=r*PI/2
			var count=[7,5,3][k]
			for j in count:
				var x=(j-float(count-1)*0.5)*(w-0.18)/(count-1)
				S.box(face,Vector3(x,y,w*0.5+0.023),Vector3(0.115,h+0.18,0.207),S.GOLD if j in [0,count-1] else "f9d496",0.027,"gold")
				if j<count-1:
					S.box(face,Vector3(x+0.21,y,w*0.5+0.022),Vector3(0.064,h*0.74,0.077),"ffa84a",0,"lit")
		S.box(bank,Vector3(0,bottom+h,0),Vector3(w+0.33,0.131,w+0.33),"ffcc76",0.044,"gold")
		S.box(bank,Vector3(0,bottom+h-0.158,0),Vector3(w+0.246,0.068,w+0.246),S.BRASS)
	S.drum(bank,Vector3(0,4.475,0),0.71,0.525,0.36,S.GOLD,"gold",8)
	S.drum(bank,Vector3(0,4.793,0),0.497,0.335,0.29,"084257","satin",8)
	S.ring(bank,Vector3(0,4.987,0),0.367,0.051,S.GOLD)
	return bank
