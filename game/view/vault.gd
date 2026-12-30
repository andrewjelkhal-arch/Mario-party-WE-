extends Node3D
## Physical character turntable for the lobby and the closing bell.
const S=preload("res://view/sculpt.gd")
const Light=preload("res://view/light.gd")
const Actor=preload("res://view/actor.gd")
const C=preload("res://core/config.gd")
const Show=preload("res://view/showtime.gd")
const X=-2.47
var reduced=false
var figures=[]
var riser: Node3D
var displaying=[]
var carousel: Node3D
var dial: Node3D
var celebration=false
var age=0.0
var foil=MultiMesh.new()
var wreath=[]
var loot=[]
var rng=RandomNumberGenerator.new()

func build(_s: Dictionary, shadows: bool=true) -> void:
	rng.seed=162606
	Light.studio(self,"092337",false,shadows)
	Light.camera(self,Vector3(0,3.09,12.5),Vector3(0,1.315,0),5.18)
	var vault=S.group(self)
	S.box(vault,Vector3(0,1.6,-2.7),Vector3(11,7,0.4),"102740")
	S.box(vault,Vector3(0,-0.63,0),Vector3(12,0.4,8),"0c2e45",0,"glass")
	for dx in [-2.27,2.27]:
		for k in 5:
			var x=X+dx+signf(dx)*k*0.113
			S.box(vault,Vector3(x,1.2,-1.9),Vector3(0.078,5.75,0.11),"15506a" if k!=2 else "efb058",0.012,"gold")
	for j in 3:
		var r=[2.30,2.18,1.95][j]
		S.drum(vault,Vector3(X,1.21,-2.20+j*0.11),r,r,0.19,["0d2339","c68735","083245"][j],"gold",96).rotation.x=PI*0.5
	for k in 48:
		var a=TAU*k/48
		var p=Vector3(sin(a),cos(a),0)
		var bolt=Vector3(X,1.21,-2.05)+p*2.235
		S.drum(vault,bolt,0.037,0.037,0.064,"fdc25b","gold",6).rotation.x=PI*0.5
		var mark=S.box(vault,Vector3(X,1.21,-1.85)+p*1.82,Vector3(0.035,0.061 if k%4 else 0.173,0.03),"60dbd6",0.0,"lit")
		mark.rotation.z=-a
	for r in [1.98,1.705,1.654,1.24]:
		S.ring(vault,Vector3(X,1.21,-1.83),r,0.017,"f4c76a" if r>1.4 else "268497","lit",96).rotation.x=PI*0.5
	dial=S.group(self,Vector3(X,1.21,-1.78))
	for k in 12:
		var a=k*TAU/12
		var arm=S.group(dial)
		arm.rotation.z=a
		S.box(arm,Vector3(0,0.9,0),Vector3(0.16,1.20,0.15),"11516a",0.035)
		S.drum(arm,Vector3(0,1.438,0.125),0.065,0.065,0.06,"39a0a6","gold",8).rotation.x=PI*0.5
	for j in 4:
		var r=[1.68,1.588,1.478,1.32][j]
		S.drum(vault,Vector3(X,-0.41+j*0.12,0.35),r,r,0.114,["062438","da932d","132f45","17374a"][j],"gold",80)
	S.ring(vault,Vector3(X,0.004,0.35),1.278,0.022,"ffe191","lit",96)
	S.shade(vault,Vector3(X,0.01,0.31),1.75,0.85,0.50)
	S.batch(vault)
	carousel=S.group(self,Vector3(X,0.0,0.32))
	riser=S.group(carousel)
	S.batch(dial)
	_laurels()
	foil.transform_format=MultiMesh.TRANSFORM_3D
	foil.use_colors=true
	foil.mesh=BoxMesh.new()
	foil.instance_count=78
	foil.visible_instance_count=0
	var rain=MultiMeshInstance3D.new()
	rain.multimesh=foil
	rain.material_override=ShaderMaterial.new()
	rain.material_override.shader=preload("res://view/fragments.gdshader")
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	for k in foil.instance_count:
		foil.set_instance_color(k,Color(["ffba3a","ffdf83","ff7061","5dedcf","f7ecbc"][k%5]))
		loot.append(Vector3(rng.randf_range(-2.30,2.30),rng.randf_range(0.0,7.0),rng.randf_range(0.84,1.39)))

# All winners in a row share a single height. The rows are shallow enough
# to expose the front figures and wide enough for every foot.
func _pedestal(n: int,back: bool,w: float,top: float,z: float) -> void:
	var tier=S.group(riser)
	var key="tier%d-%s"%[n,str(back)]
	if not Actor.MeshPart.cache.has(key):
		var d=0.914 if n>4 else 1.176
		var base=-0.36
		var h=top-base
		S.box(tier,Vector3(0,top-h*0.5,z),Vector3(w,h,d),"0c3049",0.074)
		S.box(tier,Vector3(0,top-0.102,z),Vector3(w+0.02,0.109,d+0.02),"bf6d27",0.038,"gold")
		S.box(tier,Vector3(0,top-0.084,z),Vector3(w+0.027,0.031,d+0.027),"ffce67",0.012,"lit")
		S.box(tier,Vector3(0,top-0.029,z),Vector3(w,0.058,d),"2b566c",0.023,"glass")
		for j in 11:
			var x=w*(j-5)/12.0
			S.box(tier,Vector3(x,top-0.225,z+d*0.5),Vector3(0.062,0.062,0.015),"ffd276",0.008,"gold").rotation.z=PI/4
	Actor.MeshPart.join(tier,key)

func _arrange(n: int) -> void:
	for child in riser.get_children():child.free()
	var rows=2 if n>4 else 1
	var columns=ceili(float(n)/rows)
	var step=1.407 if n==2 else 3.482/columns
	var size=[0.0,1.0,0.78,0.572,0.454,0.472,0.472,0.425,0.425][n]
	for row in rows:
		var first=row*columns
		var here=mini(columns,n-first)
		var y=[0.0,0.011,0.22,0.331,0.43,0.085,0.085,0.085,0.085][n] if row==0 else (1.492 if n<7 else 1.397)
		var z=0.0 if n<=4 else 0.56 if row==0 else -0.534
		if n>1:_pedestal(n,row>0,3.51 if n>2 else 2.912,y,z)
		for j in here:
			var figure=figures[first+j]
			figure.scale=Vector3.ONE*size
			figure.position=Vector3((j-(here-1)*0.5)*step,y,z)

func show_cast(ids: Array,cheer: bool) -> void:
	if displaying==ids and celebration==cheer:
		return
	displaying=ids.duplicate()
	riser.visible=ids.size()>1
	celebration=cheer
	age=0.0
	for figure in figures:
		figure.free()
	figures.clear()
	for k in ids.size():
		var figure=Actor.new()
		carousel.add_child(figure)
		figure.build(ids[k],true,false,true)
		figures.append(figure)
	_arrange(figures.size())

# Gold palm fronds unfold out of the circular lock. The two solid brass
# leaves of each pair meet at a ridge, catching the studio rim light.
func _laurels() -> void:
	for side in [-1,1]:
		var branch=S.group(self,Vector3(X,1.08,-1.03))
		wreath.append(branch)
		var key="laurel"+str(side)
		if not Actor.MeshPart.cache.has(key):
			var previous=Vector3(0.977*side,-1.06,0)
			for j in 9:
				var a=-0.76+0.172*j
				var point=Vector3(side*1.668*cos(a),a*1.561+0.39,0)
				S.bar(branch,previous,point,0.019,"d28a2c","gold",7)
				previous=point
				for way in [-1,1]:
					var leaf=S.group(branch,point)
					leaf.rotation.z=side*(a*0.89-way*0.66)
					leaf.rotation.y=side*way*0.371
					var width=0.089 if j<8 else 0.069
					var tip=0.342 if j<8 else 0.286
					var half=S.drum(leaf,Vector3.UP*0.081,0.006,width,0.179,"c87e23","gold",4)
					half.scale.z*=0.32
					var end=S.drum(leaf,Vector3.UP*(0.169+0.5*(tip-0.169)),width,0.003,tip-0.169,"ffc24d" if way==1 else "ffdd86","gold",4)
					end.scale.z*=0.32
					S.bar(leaf,Vector3(0,0.041,0.01),Vector3(0,tip*0.83,0.015),0.009,"fff3bd","lit",5)
			for j in 2:
				var k=Vector3(0.967+0.258*j,1.195+0.129*j,0.08)
				k.x*=side
				var gleam=S.group(branch,k)
				for r in [0.0,PI*0.5]:
					var star=S.group(gleam)
					star.rotation.z=r
					for sign_dir in [-1,1]:
						var l=0.086+0.019*j
						var spoke=S.drum(star,Vector3.UP*sign_dir*l*0.5,0.034,0.001,l,"ffe394","lit",4)
						spoke.rotation.z=PI if sign_dir<0 else 0.0
		Actor.MeshPart.join(branch,key)

func _open_wreath() -> void:
	for k in wreath.size():
		var leaf=wreath[k]
		leaf.visible=celebration and figures.size()<=3
		if leaf.visible:
			var emerge=0.0 if reduced else exp(-age*6.56)*cos(age*8.5)
			leaf.rotation.z=(1 if k else -1)*(-0.486*emerge+0.079)
			leaf.scale=Vector3.ONE*(1.0-emerge*0.29)
			leaf.scale.y*=0.900
			if figures.size()>1:leaf.scale.x*=1.045

func refresh(_s: Dictionary,t: float,dt: float) -> void:
	age+=dt
	_open_wreath()
	var wave=0.0 if reduced else sin(t*0.83)
	carousel.rotation.y=0.057*wave if figures.size()>1 else 0.13+0.309*wave-(0.0 if reduced else 1.08*exp(-age*11))
	dial.rotation.z=0.0 if reduced else 0.2*sin(t*0.217)
	for k in figures.size():
		var figure=figures[k]
		figure.rotation.y=-figure.position.x*0.208 if figures.size()>1 else 0.09
		Show.show(figure,maxf(0,age-0.05*k),celebration,reduced,figures.size()>1)
	foil.visible_instance_count=foil.instance_count if celebration and not reduced else 0
	for k in foil.visible_instance_count:
		var row=loot[k]
		var w=t*row.z
		var x=row.x+0.21*cos(w*3.0+k)
		var y=4.84-fposmod(w*1.36+row.y,6.0)
		# Keep the central faces unobstructed. The small foreground ribbon
		# is confined to the two sides of the vault.
		var z=1.635 if k%3==0 and absf(row.x)>1.671 else -1.282
		var pose=Basis.from_euler(Vector3(w*5.1+k,k*2.541,w*2.94+k))
		var pos=Vector3(X+x,y,z)
		foil.set_instance_transform(k,Transform3D(pose*Basis.from_scale(Vector3(0.08,0.139,0.011)),pos))
