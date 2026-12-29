extends Node3D
## Physical character turntable for the lobby and the closing bell.
const S=preload("res://view/sculpt.gd")
const Light=preload("res://view/light.gd")
const Actor=preload("res://view/actor.gd")
const C=preload("res://core/config.gd")
const X=-2.47
var reduced=false
var figures=[]
var riser: Node3D
var displaying=[]
var carousel: Node3D
var dial: Node3D
var celebration=false
var age=0.0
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
	riser=S.group(carousel,Vector3(0,1.322,-0.48))
	S.box(riser,Vector3.ZERO,Vector3(3.51,0.14,0.86),"103147",0.05)
	S.box(riser,Vector3.UP*0.085,Vector3(3.55,0.043,0.89),"ffbd3c",0.017,"gold")
	for dx in [-1.34,1.34]:
		S.box(riser,Vector3(dx,-0.69,-0.27),Vector3(0.15,1.35,0.18),"b98135",0.02,"gold")
	riser.visible=false
	for k in 52:
		var col=["ffb638","ffe17d","ff6959","4cdec7","eff5fa"][k%5]
		var confetti=S.box(self,Vector3.ZERO,Vector3(0.082,0.138,0.01),col,0,"lit")
		confetti.visible=false
		loot.append([confetti,rng.randf_range(-2.31,2.31),rng.randf_range(0.0,7.0),rng.randf_range(0.84,1.39)])

func show_cast(ids: Array,cheer: bool) -> void:
	if displaying==ids and celebration==cheer:
		return
	displaying=ids.duplicate()
	riser.visible=ids.size()>4
	celebration=cheer
	age=0.0
	for figure in figures:
		figure.free()
	figures.clear()
	for k in ids.size():
		var figure=Actor.new()
		carousel.add_child(figure)
		figure.build(ids[k],true)
		if ids.size()>2:
			var columns=ceili(ids.size()/2.0) if ids.size()>4 else ids.size()
			var back=k>=columns
			var n=ids.size()-columns if back else columns
			var size=minf(0.57,1.74/columns)
			var left=(k%columns-(n-1)*0.5)*size*1.82
			figure.scale=Vector3.ONE*size
			figure.position=Vector3(left,1.43 if back else (0.03 if ids.size()>4 else 0.34),-0.48 if back else 0.44)
		elif ids.size()>1:
			figure.scale=Vector3.ONE*0.79
			figure.position=Vector3((k-0.5)*1.294,0.18,0.04 if k==0 else -0.22)
		figures.append(figure)

func refresh(_s: Dictionary,t: float,dt: float) -> void:
	age+=dt
	var wave=0.0 if reduced else sin(t*0.83)
	carousel.rotation.y=0.06*wave if figures.size()>2 else 0.13+0.309*wave-(0.0 if reduced else 1.08*exp(-age*11))
	dial.rotation.z=0.0 if reduced else 0.2*sin(t*0.217)
	for k in figures.size():
		var figure=figures[k]
		figure.rotation.y=-figure.position.x*0.21 if figures.size()>2 else 0.16-k*0.47
		var cheer=0.0 if reduced else (0.77 if celebration else 0.54*exp(-age*1.815))
		figure.pose((0.0 if reduced else t)+0.31*k,0.0,0.0,0.0,cheer)
	for k in loot.size():
		var row=loot[k]
		var p=row[0]
		p.visible=celebration and not reduced
		if p.visible:
			var w=t*row[3]
			p.position=Vector3(X+row[1]+0.18*cos(w*3.0+k),4.84-fposmod(w*1.36+row[2],6.0),1.69 if k%4==0 else -1.19)
			p.rotation=Vector3(w*5.1+k,k*2.541,w*2.94+k)
