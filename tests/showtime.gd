extends SceneTree
const Actor=preload("res://view/actor.gd")
const Show=preload("res://view/showtime.gd")
const Vault=preload("res://view/vault.gd")
var errors=0
var checks=0
var min_bag=INF
var max_ground=0.0
var frames=0

func expect(ok: bool,note: String) -> void:
	checks+=1
	if ok:return
	if errors<6:printerr("FAIL ",note)
	errors+=1

func capture(f) -> Array:
	var values=[]
	for part in [f.body,f.head]+f.legs+f.arms+f.eyes+f.brows+[f.case_prop]:
		values.push_back(part.transform)
	return values

func inspect(id: int,won: bool) -> void:
	var f=Actor.new()
	f.build(id,true,false,true)
	var offset=f.case_prop.position
	var points=f.case_prop.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var sole=f.legs[0].get_child(0).mesh.get_aabb()
	var signature=[]
	var on_ground=0
	for frame in 281:
		var t=frame/60.0
		Show.show(f,t,won,false,false)
		var grip=f.body.transform*f.arms[0].transform*f.case_prop.transform
		var low=INF
		for pt in grip*points:low=minf(low,pt.y)
		min_bag=minf(min_bag,low)
		expect(low>=0.01,"briefcase touches podium %s %s %s"%[id,t,low])
		expect(offset==f.case_prop.position,"handle follows the palm")
		var contact=INF
		for leg in f.legs:
			var edge=(f.body.transform*leg.transform*sole).position.y
			contact=minf(contact,edge)
			expect(edge>=-0.001,"sole under floor %s %s %s"%[id,t,edge])
		if contact<0.005:
			on_ground+=1
			max_ground=maxf(max_ground,absf(contact))
		expect(f.head.transform.is_finite() and grip.is_finite(),"finite poses")
		if frame==30:signature=capture(f)
		frames+=1
	expect(on_ground>215 and (not won or on_ground<275),"balanced stance and jump for "+str(id))
	Show.show(f,0.5,won,false,false)
	expect(capture(f)==signature,"any seek repeats exactly")
	Show.show(f,0.0,won,true,false)
	var still=capture(f)
	Show.show(f,7.4,won,true,false)
	expect(capture(f)==still,"still mode")
	f.free()

var sight=INF
var from_line=""
var eye_min=[INF,INF,INF,INF,INF,INF,INF,INF]
var eye_which=[]
var seats_seen=0

func check_group() -> void:
	eye_which.resize(8)
	var vault=Vault.new()
	root.add_child(vault)
	vault.build({},false)
	var view=Vector3(0,1.775,12.5).normalized()
	for n in range(1,9):
		for shift in 8:
			var ids=range(n).map(func(i):return (i+shift)%8)
			vault.show_cast(ids,true)
			expect(vault.figures.size()==n and vault.riser.visible==(n>1),"one figure per winner")
			for frame in range(0,260,6):
				vault.refresh({},frame/60.0,0.1)
				var centers=[]
				var fists=[]
				for p in vault.figures:
					var stage=vault.carousel.transform*p.transform
					var head=stage*p.body.transform*p.head.transform
					centers.append(head*Vector3(0,0.082,0.482))
					for arm in p.arms:fists.append(stage*p.body.transform*arm.transform*Vector3(0,-0.641,0.088))
					if frame==0 and n>1:
						var supported=false
						for tier in vault.riser.get_children():
							var box=tier.get_child(0).mesh.get_aabb()
							if absf(box.end.y-p.position.y)>0.001:continue
							supported=box.has_point(p.position-Vector3.UP*0.03)
						expect(supported,"foot support "+str(ids))
					seats_seen+=1
				for i in centers.size():
					var size=vault.figures[i].scale.x
					var eye=centers[i]
					var yheight=(eye-Vector3.UP*1.315).dot(Vector3(0,view.z,-view.y))
					expect(eye.x>-4.765 and eye.x< -0.994 and absf(yheight)<1.378,"framing "+str(eye))
					for j in fists.size():
						var delta=fists[j]-eye
						if delta.dot(view)<-0.194*size:continue
						var screen=delta.slide(view).length()/size
						if screen<eye_min[ids[i]]:
							eye_min[ids[i]]=snappedf(screen,0.01)
							eye_which[ids[i]]="%d.%d@%.2f"%[n,j,frame/60.0]
						if screen<sight:
							sight=screen
							from_line="n%02d shift%02d id%02d hand%02d time%.2f"%[n,shift,ids[i],j,frame/60.0]
			vault.reduced=true
			vault.refresh({},0.2,0.013)
			var sample=capture(vault.figures[0])
			vault.refresh({},1.6,1.4)
			expect(sample==capture(vault.figures[0]) and vault.foil.visible_instance_count==0,"reduced motion freezes the group")
			vault.reduced=false
	vault.free()
	print(eye_min," line ",eye_which)
	expect(sight>0.50,"raised hand obscures face "+from_line)
	print("Clear line ",sight," • ",from_line," over ",seats_seen," character positions")

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	check_group()
	for i in 8:
		for won in [true,false]:inspect(i,won)
	print("Cast frames ",frames,"  stop error ",snappedf(max_ground,0.00001),"  case clearance ",snappedf(min_bag,0.0001))
	if errors==0:print("PASS showtime / ",checks," checks")
	else:printerr("FAIL showtime ",errors," errors")
	quit(1 if errors else 0)
