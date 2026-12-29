extends Node3D
## Bullion Bay. Four gentle arcs around an exchange with an interior taxi loop.
const Dice=preload("res://view/die.gd")
const S=preload("res://view/sculpt.gd")
const MeshPart=preload("res://view/rigid_mesh.gd")
const City=preload("res://view/city.gd")
const Light=preload("res://view/light.gd")
const Actor=preload("res://view/actor.gd")
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const QUADRANT=[Vector2(0,9.65),Vector2(2.68,9.65),Vector2(5.36,9.65),
	Vector2(8.04,9.59),Vector2(10.73,9.28),Vector2(13.03,7.98),
	Vector2(14.38,5.65),Vector2(14.69,2.83),Vector2(14.70,0)]
const CIVIC=["34d8a1","fc564f","38aff2","d091fd"]
const WATER=-1.44
const Rivals=preload("res://view/rivals.gd")
var rivals: Rivals
var high=true
var camera: Camera3D
var world: WorldEnvironment
var sea: ShaderMaterial
var lamps=[]
var daylight=-1.0
var gas_lights: ShaderMaterial
var warm_glass: StandardMaterial3D
var windows: Node3D
var night_spots=[]
var accents=[]
var points=[]
var blocks={}
var players=[]
var occupants={}
var local_seats=[]
var pointing=-1
var marker: Node3D
var dice: Dice
var active_ring: Node3D
var buses=[]
var boats=[]
var civic_icons={}
var coin: Node3D
var focus_node: Node3D
var age=0.0
var last_turn=-1
var rng=RandomNumberGenerator.new()
const VIEW=Vector3(12.55,33.5,31.0)
const LOOK=Vector3(5.12,0.4,-0.84)
var reduced=false

static func path(j: int) -> Vector3:
	var k=posmod(j,32)
	var q=k/8
	var n=k%8
	var p=QUADRANT[n if q%2==0 else 8-n]
	return Vector3(-p.x if q>=2 else p.x,0,-p.y if q==1 or q==2 else p.y)

static func axis(j: int) -> float:
	var t=path(j+1)-path(j-1)
	return atan2(-t.z,t.x)

func build(s: Dictionary, shadows: bool=true) -> void:
	high=shadows
	rng.seed=182
	world=Light.studio(self,"145874",false,shadows)
	world.environment.ambient_light_color=Color("99ccff")
	world.environment.ambient_light_energy=0.44
	world.environment.tonemap_exposure=0.87
	world.environment.tonemap_white=2.24
	world.environment.adjustment_saturation=1.18
	camera=Light.camera(self,VIEW,LOOK,26.65)
	dice=Dice.new()
	camera.add_child(dice)
	dice.position=Vector3(-5.26,0.35,-13.0)
	dice.build()
	sea=City.water(self,WATER).material_override
	sea.set_shader_parameter("harbour",1.0)
	for child in get_children():
		if child is DirectionalLight3D:
			lamps.append(child)
	for j in C.SPACES:
		points.append(path(j))
	windows=S.group(self)
	warm_glass=S.paint("ffd584","lit").duplicate()
	_build_city()
	_late_shift()
	_markers()
	for i in s.seats.size():
		var base=S.group(self)
		var figure=Actor.new()
		base.add_child(figure)
		figure.build(s.seats[i].face)
		figure.rotation.x=-0.23
		var c=C.INK[i]
		S.drum(base,Vector3(0,0.065,0),0.98,1.011,0.13,S.INK,"satin",20)
		S.drum(base,Vector3(0,0.139,0),0.95,0.94,0.132,c,"lit",24)
		figure.position.y=0.219
		players.append({"base":base,"figure":figure,"init":false})
	refresh(s,0.0,0.0)

func quality(enabled: bool) -> void:
	high=enabled
	if rivals:rivals.quality(high)

func _land(parent: Node3D, y: float, height: float, expand: float, col: String) -> void:
	var top=SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in C.SPACES:
		var a=points[j]+Vector3.UP*y+Vector3.BACK.rotated(Vector3.UP,axis(j))*expand
		var b=points[(j+1)%C.SPACES]+Vector3.UP*y+Vector3.BACK.rotated(Vector3.UP,axis(j+1))*expand
		var d=Vector3.UP*height
		for vert in [Vector3.UP*y,b,a]:
			top.set_normal(Vector3.UP)
			top.add_vertex(vert)
		var side=(b-a).cross(Vector3.UP).normalized()
		for vert in [a,b,b-d,a,b-d,a-d]:
			top.set_normal(side)
			top.add_vertex(vert)
	var n=S.item(parent,top.commit(),Vector3.ZERO,col)
	n.material_override=n.material_override.duplicate()
	n.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED

func _build_city() -> void:
	var backdrop=S.group(self)
	_land(backdrop,-0.30,1.36,1.83,"12455a")
	_land(backdrop,-0.205,0.21,1.86,"dfa14e")
	_land(backdrop,-0.11,0.15,1.78,"fbe1ae")
	_land(backdrop,-0.01,0.13,1.56,"466d74")
	_land(backdrop,0.035,0.1,-1.21,"d5bc91")
	_land(backdrop,0.085,0.055,-1.54,"67a66b")
	# Granite quay with brass bollards and lit ferry landings.
	for j in C.SPACES:
		var post=S.group(backdrop,path(j))
		post.rotation.y=axis(j)
		S.box(post,Vector3(0,-0.98,1.803),Vector3(0.44,0.92,0.22),"103347",0.08)
		for x in [-1.145,1.145]:
			S.drum(post,Vector3(x,0.038,1.411),0.094,0.068,0.23,"19374c","satin",8)
			S.drum(post,Vector3(x,0.18,1.411),0.101,0.101,0.074,"ffcd68","lit",8)
		var a=path(j)*Vector3(0.792,1.0,0.687)
		var b=path(j+1)*Vector3(0.792,1.0,0.687)
		City.road(backdrop,(a+b)*0.5+Vector3.UP*0.13,a.distance_to(b)+0.147,atan2(a.z-b.z,b.x-a.x),1.59)
		_tile(backdrop,j)
	for angle in [0,PI/2]:
		City.road(backdrop,Vector3.UP*0.173,22.2 if angle==0 else 13.4,angle)
	# The bank and promenade never change ownership.
	City.deco(backdrop,Vector3.UP*0.20,1.21)
	coin=City.coin(self,Vector3(0,6.98,0),1.86)
	for dir in [-1,1]:
		for depth in [-1,1]:
			S.box(backdrop,Vector3(dir*4.57,0.145,depth*3.152),Vector3(4.69,0.20,4.471),"f1d39e",0.09)
			S.box(backdrop,Vector3(dir*4.57,0.257,depth*3.152),Vector3(4.56,0.052,4.30),"87bb68")
			var group=S.group(backdrop,Vector3(dir*4.65,0.28,depth*3.16))
			group.rotation.y=PI*(1-dir)/2
			if depth<0:
				City.tower(group,Vector3(-0.94,0,0),8,City.MASONRY[4 if dir>0 else 1],2,1.34)
				City.tower(group,Vector3(0.95,0,-0.64),11 if dir<0 else 6,"e9ba78",0,1.33)
				City.tower(group,Vector3(0.92,0,0.995),4,City.MASONRY[5],3,1.06)
			elif dir<0:
				City.tower(group,Vector3(-0.9,0,0),5,City.MASONRY[3],0,1.40)
				City.tower(group,Vector3(0.973,0,0.586),3,"d65a4f",3,1.32)
				City.tower(group,Vector3(1.053,0,-0.941),2,City.MASONRY[5],2)
			else:
				_fountain(group)
			for k in 4:
				City.tree(group,Vector3(-1.72+1.132*k,0.025,1.719),rng.randf_range(0.64,1.15),k)
	for i in 2:
		var side=i*2-1
		for k in 5:
			var node=City.tower(backdrop,Vector3(side*(8.09+0.37*sin(k*2.0)),0.133,(k-2)*1.82),
				[5,10,7,4,3][k],City.MASONRY[(i*3+k)%7],k%4,1.26)
			node.rotation.y=-side*0.184
			City.tree(backdrop,Vector3(side*9.64,0.13,(k-2)*1.8+0.34),1.25,k+2+i)
		for z in [-2.82,2.82]:
			S.box(backdrop,Vector3(17.24*side,-0.639,z),Vector3(2.21,0.256,1.84),"294350")
			for n in 8:
				S.box(backdrop,Vector3((16.178+n*0.292)*side,-0.44,z),Vector3(0.247,0.12,1.88),"b87849")
			City.cab(backdrop,"ffbe5d").position=Vector3(side*17.42,-0.344,z)
	for k in 6:
		var paint=["ffb427","e95841","32afa0","faf1ca","ff9961","ffb427"][k]
		var cab=City.cab(self,paint)
		MeshPart.join(cab,"cab"+paint)
		buses.append(cab)
	for k in 4:
		var ship=City.yacht(self,"ee5726" if k%2 else "328db6")
		ship.scale=Vector3.ONE*(0.9+0.17*k)
		S.batch(ship)
		boats.append(ship)
	for k in 80:
		var p=Vector3(rng.randf_range(-29,26),WATER-0.04,rng.randf_range(-22,23))
		if absf(p.x)>17.4 or absf(p.z)>11.3:
			S.ball(backdrop,p,Vector3(rng.randf_range(0.6,1.6),0.149,0.122),"659eaa","satin",8)
	_offices(backdrop)
	S.batch(backdrop)

func _fountain(root: Node3D) -> void:
	S.drum(root,Vector3.UP*0.11,1.42,1.42,0.206,"f4d59d")
	S.drum(root,Vector3.UP*0.228,1.29,1.29,0.064,"45cfda","glass")
	S.ring(root,Vector3.UP*0.242,1.348,0.096,"fff2cb")
	S.drum(root,Vector3.UP*0.64,0.286,0.149,0.907,"f9cb83")
	S.drum(root,Vector3.UP*0.988,0.26,0.791,0.405,"f9cb83")
	S.drum(root,Vector3.UP*1.2,0.742,0.73,0.062,"75dbee","glass")
	S.ball(root,Vector3.UP*1.662,Vector3(0.51,0.94,0.51),"81e8ef","glass")
	for i in 8:
		var a=Vector3.BACK.rotated(Vector3.UP,i*PI/4)
		S.bar(root,a*0.692+Vector3.UP*1.211,a*0.993+Vector3.UP*0.225,0.048,"83e4ec","glass")

func _tile(root: Node3D,j: int) -> void:
	var node=S.group(root,points[j])
	node.rotation.y=axis(j)
	var tone = C.DISTRICTS[j/4][1]
	var civil=j%4==0
	if civil:
		tone=CIVIC[j/8] if j%8==0 else "ffe795"
	var w=2.47
	if j%8 in [4,5,6]:
		w=2.13
	S.box(node,Vector3(0,0.147,0),Vector3(w,0.362,2.519),"123452",0.148)
	S.box(node,Vector3(0,0.335,0),Vector3(w-0.042,0.252,2.407),tone,0.115)
	S.box(node,Vector3(0,0.451,0),Vector3(w-0.153,0.129,2.265),Color(tone).lightened(0.35) if not civil else tone,0.063)
	S.box(node,Vector3(0,0.531,0.016),Vector3(w-0.184,0.062,0.075),Color(tone).darkened(0.14))
	if not civil:
		# Orient the back half of each site toward the same horizon so even
		# a corner has room for its price plate and a visiting pawn.
		var facing=atan2(VIEW.x-LOOK.x,VIEW.z-LOOK.z)
		var building_base=S.group(self,points[j])
		building_base.rotation.y=facing
		var building=City.tower(building_base,Vector3(0,0.538,-0.403),1,tone,j%4,0.97)
		var deed=S.group(self,points[j])
		deed.rotation.y=facing
		var crown=S.group(deed,Vector3(0,0.59,-0.393))
		for k in C.MAX_LEVEL+1:
			var floor_node=S.group(crown,Vector3.UP*k*0.487)
			S.box(floor_node,Vector3(0,0.197,0),Vector3(1.001,0.406,0.859),"18405a",0.023,"glass")
			S.box(floor_node,Vector3(0,0.427,0),Vector3(1.097,0.114,0.948),S.GOLD,0.027,"gold")
			for col in [-1,0,1]:
				S.box(floor_node,Vector3(col*0.29,0.201,0),Vector3(0.086,0.247,0.87),"ffda8a",0,"lit")
			MeshPart.join(floor_node,"property")
		S.batch(crown)
		var terrace=S.group(deed,Vector3(0,0.59+(C.MAX_LEVEL+1)*0.487,-0.393))
		S.drum(terrace,Vector3.UP*0.08,0.31,0.24,0.184,"ffe385","gold",8)
		S.drum(terrace,Vector3.UP*0.28,0.126,0.045,0.273,"ffb037","lit",8)
		MeshPart.join(building,"vacant%d"%j)
		MeshPart.join(terrace,"penthouse")
		blocks[j]={"base":deed,"crown":crown,"terrace":terrace,
			"owner":-2,"level":0,"pop":0.0,"building":building}
	else:
		# Keep symbols clear of static batching. A crowd can stand here.
		var symbol=S.group(self,points[j]+Vector3(-0.063,0.653,-0.258))
		civic_icons[j]=symbol
		if j%8==0:
			match j:
				0: City.coin(symbol,Vector3.UP*0.363,1.188,true)
				8:
					S.box(symbol,Vector3.UP*0.16,Vector3(1.31,0.328,1.049),"73333d",0.115)
					S.text3(symbol,"!",Vector3.UP*0.338,0.758,"ffe39d").rotation.x=-PI/2
				16:
					for k in 3:
						var h=0.34+0.317*k
						S.box(symbol,Vector3((k-1)*0.48,h/2,0),Vector3(0.402,h,0.492),"fff1be",0.045)
				24:
					S.ring(symbol,Vector3.UP*0.09,0.47,0.154,"fff6e2")
					S.ball(symbol,Vector3.UP*0.09,Vector3.ONE*0.327,"e44d49")
		else:
			S.box(symbol,Vector3.ZERO,Vector3(1.115,0.166,1.224),S.INK,0.072).rotation.y=0.183
			S.text3(symbol,"?",Vector3.UP*0.092,0.772,"ffda64").rotation.x=-PI/2

func _markers() -> void:
	marker=S.group(self)
	S.drum(marker,Vector3.ZERO,0.012,0.276,0.418,"ffcd21","lit",4)
	S.drum(marker,Vector3.UP*0.308,0.276,0.016,0.213,"fff4ca","lit",4)
	active_ring=S.group(self)
	S.ring(active_ring,Vector3.ZERO,0.812,0.071,"ffec8b","lit")
	S.ring(active_ring,Vector3.UP*0.023,0.94,0.018,"fff7db","lit")

func _set_deeds(s: Dictionary,dt: float) -> void:
	var visitors={}
	for i in s.seats.size():
		if s.phase=="move" and i==s.turn:
			# Never reveal the roll by hiding the destination too soon.
			var progress=_steps(s)
			visitors[(s.from+floori(progress))%C.SPACES]=true
			if progress>floorf(progress):visitors[(s.from+ceili(progress))%C.SPACES]=true
		else:
			visitors[s.seats[i].pos]=true
	for j in civic_icons:civic_icons[j].visible=j not in visitors
	for j in blocks:
		var d=blocks[j]
		var lot=s.lots[j]
		d.base.visible=lot.owner>=0 and (j not in visitors or (s.phase=="notice" and s.notice_key=="deed" and s.seats[s.turn].pos==j))
		d.building.visible=lot.owner<0 and j not in visitors
		if d.owner!=lot.owner or d.level!=lot.level:
			d.pop=0.0 if d.owner==-2 or reduced else 1.0
			d.owner=lot.owner
			d.level=lot.level
			if lot.owner>=0:
				# S.batch keeps instances in each storey's construction order.
				for mesh in d.crown.get_children():
					if mesh is MultiMeshInstance3D:
						var per_floor=mesh.multimesh.instance_count/(C.MAX_LEVEL+1)
						mesh.multimesh.visible_instance_count=per_floor*(lot.level+1)
				d.terrace.visible=lot.level==C.MAX_LEVEL
		if lot.owner>=0:
			d.pop=maxf(0.0,d.pop-1.44*dt)
			d.crown.scale.y=1.0+0.31*sin(d.pop*PI*2.7)*d.pop
			d.terrace.position.y=0.59+(C.MAX_LEVEL+1)*0.487*d.crown.scale.y
			d.base.position.y=0.095*d.pop

func _steps(s: Dictionary) -> float:
	return clampf((s.duration-s.timer-C.MOVE_START+0.08)/C.MOVE_STEP,0.0,s.die)

# Keep the die secret until the hop starts. A pawn in flight never
# displaces a visitor on an intermediate tile. When three or more people
# share a stop, stack their individual colored bases under one visible figure.
func _gather(s: Dictionary,selected: int) -> void:
	occupants.clear()
	var steps=_steps(s) if s.phase=="move" else 0.0
	for i in s.seats.size():
		var tile=s.seats[i].pos
		if s.phase=="move" and i==s.turn:
			if steps>0 and steps<s.die:continue
			tile=(s.from+roundi(steps))%C.SPACES
		if not occupants.has(tile):occupants[tile]=[]
		occupants[tile].append(i)
	for tile in occupants:
		var group=occupants[tile]
		if group.size()<=2:continue
		var front=group[0]
		for i in [pointing,selected,s.turn]+local_seats:
			if i in group:
				front=i
				break
		group.erase(front)
		group.push_front(front)

func _place(s: Dictionary, i: int, group: Array) -> Vector3:
	var index=s.seats[i].pos
	var target=points[index]
	var hop=0.0
	if s.phase=="move" and s.turn==i:
		var num=_steps(s)
		var step=floori(num)
		var offset=num-step
		var prev=(s.from+step)%C.SPACES
		var next=(prev+1)%C.SPACES
		target=points[prev].lerp(points[next],smoothstep(0,1,offset))
		hop=sin(offset*PI)*0.86 if not reduced else 0.0
	var local=Vector3(0,0.544,-0.187)
	if s.phase=="notice" and s.notice_key=="deed" and index==s.seats[s.turn].pos and group.size()==1:
		local.x=-0.77
	if group.size()==2:
		local.x=-0.52 if i==group[0] else 0.52
		local.z=-0.352
	elif group.size()>2:
		local.y+=0.119*(group.size()-1-group.find(i))
		local.z=0.04
	return target+local.rotated(Vector3.UP,atan2(VIEW.x-LOOK.x,VIEW.z-LOOK.z))+Vector3.UP*hop

func refresh(s: Dictionary, t: float, dt: float) -> void:
	age+=dt
	if s.phase=="bet" and not s.contest.finale:
		if rivals==null:
			rivals=Rivals.new()
			add_child(rivals)
			rivals.setup(high)
		rivals.update_cast(s,t,reduced)
	elif rivals!=null:
		rivals.free()
		rivals=null
	_light(s,dt)
	dice.throw(s,reduced)
	_set_deeds(s,dt)
	var ambient=0.0 if reduced else t
	for j in buses.size():
		var k=fmod(j*5.3+ambient*0.985,32.0)
		var n=floori(k)
		var a=path(n)*Vector3(0.792,1,0.687)
		var b=path(n+1)*Vector3(0.792,1,0.687)
		buses[j].position=a.lerp(b,k-n)+Vector3.UP*0.221
		buses[j].rotation.y=atan2(a.z-b.z,b.x-a.x)
	for i in boats.size():
		var boat=boats[i]
		boat.position=Vector3(fposmod(ambient*(1.5+i*0.35)+i*16.14,54.0)-27.0,WATER+0.024,
			[-13.6,13.42,15.8,-17.09][i])
		boat.rotation.z=sin(ambient*1.69+i)*0.048
	coin.rotation.y=sin(ambient*0.78)*0.748
	coin.rotation.x=0.94
	var selected=s.actor if s.actor>=0 else s.turn
	_gather(s,selected)
	var steps=_steps(s) if s.phase=="move" else 0.0
	for i in players.size():
		var p=players[i]
		var current=selected==i
		var moving=s.phase=="move" and i==s.turn and steps>0 and steps<s.die
		var here=(s.from+roundi(steps))%C.SPACES if s.phase=="move" and i==s.turn else s.seats[i].pos
		var group=[] if moving else occupants[here]
		var size=0.712 if current else 0.564
		var stacked=group.size()>2
		if group.size()==2:size=0.565 if current else 0.487
		if stacked:size=0.61
		p.base.position=_place(s,i,group)
		p.base.scale=Vector3.ONE*size
		p.figure.visible=not stacked or group[0]==i
		p.base.rotation.y=0.12*cos(0.8*ambient+float(i))
		if p.figure.visible:p.figure.pose(t,1.0 if moving else 0.0,0,0,0.74 if current and s.phase=="notice" and s.notice_key=="deed" else 0)
		if current:
			marker.visible=moving
			marker.position=p.base.position+Vector3.UP*(size*2.99+0.385+0.096*sin(ambient*4.58))
			active_ring.position=p.base.position+Vector3.UP*0.046
			active_ring.scale=Vector3.ONE*(size*1.59)
			active_ring.visible=not moving
	var delta=Vector3.ZERO
	if not reduced:
		delta=players[selected].base.position*Vector3(0.036,0.0,0.034)
	camera.position=VIEW if reduced else camera.position.lerp(VIEW+delta,1.0-exp(-dt*4.12))

func projected(point: Vector3) -> Vector2:
	return camera.unproject_position(point)*Vector2(1600,900)/camera.get_viewport().get_visible_rect().size

func _light(s: Dictionary,dt: float) -> void:
	var progress=(float(s.round-1)+float(s.number)/s.seats.size())/maxi(1,s.rounds-1)
	if daylight<0.0 or reduced:
		daylight=progress
	daylight=lerpf(daylight,progress,1.0-exp(-dt*1.1))
	var dusk=smoothstep(0.24,0.65,daylight)
	var night=smoothstep(0.67,1.0,daylight)
	sea.set_shader_parameter("dusk",dusk)
	sea.set_shader_parameter("night",night)
	sea.set_shader_parameter("tide_scale",0.0 if reduced else 0.88)
	lamps[0].light_color=Color("ffe1b7").lerp(Color("ffac7f"),dusk).lerp(Color("94bfff"),night)
	lamps[0].light_energy=1.42+0.16*dusk-0.61*night
	lamps[0].rotation_degrees.x=-49+16*dusk-24*night
	lamps[1].light_color=Color("ffaf5e").lerp(Color("ff7768"),dusk).lerp(Color("e38cf7"),night)
	lamps[1].light_energy=1.71+0.11*dusk-0.31*night
	lamps[2].light_color=Color("8cd7ff").lerp(Color("a6d5fc"),dusk).lerp(Color("54caef"),night)
	lamps[2].light_energy=0.50+night*0.29
	var env=world.environment
	env.ambient_light_color=Color("99ccff").lerp(Color("bdcaff"),dusk).lerp(Color("8292ff"),night)
	env.ambient_light_energy=0.44+0.063*dusk-0.087*night
	env.tonemap_exposure=0.87-0.029*dusk-0.041*night

	var street=smoothstep(0.46,0.85,daylight)
	windows.visible=street>0.01
	warm_glass.emission_energy_multiplier=street*3.2
	warm_glass.albedo_color=Color("164b66").lerp(Color("ffb84d"),street)
	gas_lights.set_shader_parameter("power",street*1.32)
	for n in accents:
		n.light_energy=n.get_meta("intensity")*street

func _offices(root: Node3D) -> void:
	for n in root.get_children():
		if not n is Node3D or n is VisualInstance3D:
			continue
		if not n.has_meta("floors"):
			_offices(n)
			continue
		for k in n.get_meta("floors"):
			for col in 4:
				if rng.randf()>0.48:
					continue
				var pane=S.box(windows,Vector3.ZERO,Vector3.ONE,"ffd584",0,"lit")
				var local=Transform3D(Basis.from_scale(Vector3(0.158,0.124,1.008)),Vector3((col-1.5)*0.255,0.282+k*0.31,0))
				pane.global_transform=n.global_transform*local
				pane.material_override=warm_glass
				pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _accent(point: Vector3, radius: float, intensity: float, colour: String) -> void:
	var node=OmniLight3D.new()
	add_child(node)
	node.position=point
	node.omni_range=radius
	node.light_color=Color(colour)
	node.light_energy=0
	node.set_meta("intensity",intensity)
	accents.append(node)

func _late_shift() -> void:
	S.batch(windows)
	_accent(Vector3(0.58,3.13,3.084),6.2,8.9,"ffac40")
	_accent(Vector3(3.24,5.7,1.23),5.7,5.5,"ffda8b")
	_accent(Vector3(4.45,1.49,3.15),3.6,5.7,"37f8ff")
	for j in C.SPACES:
		for dx in [-1.145,1.145]:
			var pos=points[j]+Vector3(dx,0.249,1.411).rotated(Vector3.UP,axis(j))
			night_spots.append([pos,1.75,Color("ffb458")])
	for z in [-1.4,1.4]:
		for x in [-2.05,2.05]:
			night_spots.append([Vector3(x,1.008,z),3.0,Color("ff9442")])
	for i in 8:
		var theta=TAU*float(i)/8.0
		night_spots.append([Vector3(4.65+1.16*sin(theta),0.611,3.16+1.16*cos(theta)),1.47,Color("56fafd")])
	var glow=MultiMeshInstance3D.new()
	add_child(glow)
	var dots=MultiMesh.new()
	dots.transform_format=MultiMesh.TRANSFORM_3D
	dots.use_colors=true
	dots.mesh=QuadMesh.new()
	dots.instance_count=night_spots.size()
	for i in night_spots.size():
		var d=night_spots[i]
		dots.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*d[1]),d[0]))
		dots.set_instance_color(i,d[2])
	glow.multimesh=dots
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gas_lights=ShaderMaterial.new()
	gas_lights.shader=preload("res://view/lamps.gdshader")
	glow.material_override=gas_lights
