extends RefCounted
## Three shallow planes follow the land titles. Expose the same timing to the
## 2D sparks so the cue never moves on to a different block under a spectator.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Ledger=preload("res://core/ledger.gd")
const Col=Ledger.Field
const GOLD=Color("ffca48")
const MINT=Color("46e2c1")
var inspect=-1
var project=0
var lamps=[]
var lit=[]
var sparks=[]
var panel=PlaneMesh.new()

func setup(board) -> void:
	for i in C.SET_SIZE:
		var lamp=MeshInstance3D.new()
		lamp.mesh=panel
		lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint=ShaderMaterial.new()
		paint.shader=preload("res://view/deed_lights.gdshader")
		lamp.material_override=paint
		lamp.visible=false
		board.add_child(lamp)
		lamps.append(lamp)

func _light(board,j: int,tint: Color,amount: float=0.0) -> void:
	var lamp=lamps[lit.size()]
	lit.append(j)
	lamp.visible=true
	lamp.position=board.points[j]+Vector3.UP*0.563
	lamp.rotation.y=board.axis(j)
	lamp.scale=Vector3(1.052 if j%8 in [4,5,6] else 1.226,1.0,1.225)
	lamp.material_override.set_shader_parameter("trim",tint)
	lamp.material_override.set_shader_parameter("wash",amount)

func refresh(board,s: Dictionary,t: float) -> void:
	sparks.clear()
	lit.clear()
	_update(board,s,t)
	for k in range(lit.size(),lamps.size()):lamps[k].visible=false

func _update(board,s: Dictionary,t: float) -> void:
	if inspect>=0:
		_light(board,inspect,Color.WHITE,0.134)
		return
	if s.phase=="notice" and s.get("notice_key")=="card":
		var entry=Ledger.latest(s)
		if entry.is_empty() or entry[Col.KIND]!=Ledger.Kind.EVENT:return
		var u=clampf((s.duration-s.timer)/1.1,0.0,1.0)
		for field in [Col.LOT,Col.SECOND]:
			var site=entry[field]
			if site<0 or s.lots[site].owner<0:continue
			var color=Color(C.INK[s.lots[site].owner])
			_light(board,site,color.lightened(0.18),0.18)
			if not board.reduced and u<1:sparks.append([site,u,sin(PI*u)])
		return
	var index=-1
	var active=false
	var complete=false
	var upgrade=false
	var permit=false
	if s.phase in ["rent","owner"] and s.contract.lot>=0:
		var color=Color(C.INK[s.contract.owner])
		_light(board,s.contract.lot,color.lightened(0.2),0.2)
		return
	if s.phase in ["buy","upgrade"]:
		index=s.seats[s.turn].pos
	elif s.phase=="roll" and not s.projects.is_empty() and s.turn in board.local_seats:
		index=s.projects[project%s.projects.size()]
		permit=true
	elif s.phase=="notice" or s.phase=="move":
		index=B.acquisition(s)
		if index<0:
			if s.phase=="move":index=s.built
			elif s.notice_key=="deed":index=s.seats[s.turn].pos
			upgrade=true
		active=true
		permit=s.phase=="move"
	if index<0:return
	var district=index/4
	var age=s.duration-s.timer
	if active:
		complete=not upgrade and B.set_owned(s,index)
	else:
		complete=B.offer(s,s.turn,index).complete
	var ink=GOLD if complete else Color(C.DISTRICTS[district][1]).lightened(0.45)
	for j in range(district*4+1,district*4+1+C.SET_SIZE):
		if active and not complete and j!=index:continue
		var u=clampf((age-absf(index-j)*0.08)/0.98,0,1) if active and not board.reduced else 0.45
		var weight=sin(PI*u) if active else (1.0 if complete else 0.933)
		if permit and j==index:
			var pulse=1.0 if board.reduced else 0.927+0.073*cos(t*6.5)
			_light(board,j,Color(MINT if active else GOLD,pulse),0.22)
		elif weight>0.02 and (not active or age<=1.24):
			_light(board,j,Color(ink,weight))
		if active and not board.reduced and weight>=0.1:sparks.append([j,u,weight])
