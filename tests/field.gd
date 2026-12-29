extends SceneTree
## Deterministic approximations of player strategies. These probes use
## real input vectors and two buttons. They cannot measure human enjoyment.
const C=preload("res://core/config.gd")
const Arena=preload("res://arenas/contest.gd")
const Mine=Arena.Mine
const Ride=Arena.Ride
const Roof=Arena.Roof
const IDLE={"dir":Vector2.ZERO,"a":false,"b":false}
const NAMES=["roof","mine","ride"]

var special=false

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var count=clampi(int(args[0]),1,2048) if args.size() else 12
	var seats=int(args[1]) if args.size()>1 else 2
	var target=int(args[2]) if args.size()>2 else -1
	var variants=args.size()>3 and args[3] in ["alt","both"]
	special=args.size()>3 and args[3] in ["special","both"]
	var seed_offset=int(args[4]) if args.size()>4 else 927811
	var level=int(args[5]) if args.size()>5 else 1
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_offset
	var cases=[]
	for n in count: cases.append([rng.randi(),rng.randi_range(0,seats-1)])
	print("PROBE,game,seed,variant,seats,position,strategy,place,margin,score,seconds,groups,lead_changes")
	for game in 3:
		if target>=0 and game!=target:continue
		for entry in cases:
			for option in ["bot","idle","hold","basic","careful"]:
				play(game,seats,entry[0],entry[1],option,variants,level)
	quit()

static func direct(d: Vector2) -> Vector2:
	return Vector2.RIGHT.rotated(snappedf(d.angle(),PI/4.0))

static func sample(a: Dictionary,i: int,style: String,frame: int) -> Dictionary:
	if style=="idle": return IDLE
	if style=="hold":return {"dir":Vector2.ZERO,"a":true,"b":false}
	var precise=style=="careful"
	var f=a.actors[i]
	if a.game==0:
		var foe=null
		var distance=INF
		for k in a.actors:
			var other=a.actors[k]
			if other.side==f.side or other.out>0 or other.rescue>0:continue
			var d=f.p.distance_to(other.p)
			if d<distance:
				distance=d
				foe=other
		var aim=-f.p
		if foe!=null:
			aim=foe.p-f.p
		if f.p.length()>a.radius-1.5:
			aim=-f.p
		var guarding=precise and foe!=null and distance<3.4 and foe.cd<0.18 and f.gcd<=0
		if a.special:
			var goal=Roof.zone(a,0.26 if precise else 0.0)-f.p
			if goal.length()>1.05: return {"dir":direct(goal),"a":false,"b":guarding}
			if distance>3.35:return IDLE
		return {"dir":direct(aim),"a":distance<3.35,"b":guarding}
	if a.game==1:
		var target=f.lane
		var value=100.0
		var best_cost=10
		var row=f.rock if f.rock>=0 else floori(f.z)
		if row<Mine.depth(a) and (f.rock>=0 or precise):
			for lane in 3:
				var hp=f.hp[lane] if f.rock>=0 else Mine.hp_for(a.rows[row*3+lane])
				var cost=hp+0.5*absi(f.lane-lane)
				if a.special and lane==Mine.seam(a,row):cost-=5.0
				if lane==a.alarm: cost+=5.0
				if cost<value:
					value=cost
					target=lane
					best_cost=hp
		var blast=precise and f.rock>=0 and best_cost>=2 and target!=Mine.seam(a,row)
		return {"dir":Vector2(signi(target-f.lane),0),"a":true,"b":blast}
	var car=a.cars[f.side]
	var point=Ride.point(car.theta+(0.31 if precise else 0.42),-1.2 if precise else 0.0)
	if a.special:
		var offset=Ride.gate_lane(a,car.next_gate) if Ride.gate_angle(car.next_gate)-car.theta<(1.1 if precise else 0.73) else 0.0
		point=Ride.point(car.theta+(0.25 if precise else 0.42),offset)
	var pulse=false
	if precise:
		for rival in a.cars:
			if rival.side!=f.side and rival.p.distance_to(car.p)<2.8: pulse=true
	return {"dir":direct(point-car.p),"a":true,"b":pulse}

static func measure(a: Dictionary,k: int) -> float:
	if a.special and a.game==1: return a.actors[k].gold
	if a.special and a.game==2: return a.cars[a.actors[k].side].stamps
	if a.game==1: return a.actors[k].z
	if a.game==2: return a.cars[a.actors[k].side].dist
	return a.actors[k].score

func play(game: int,n: int,nonce: int,i: int,style: String,alt: bool,level: int) -> void:
	var cfg={"special":special,"finale":n!=2 or alt or special,"game":game,"roster":range(n),"sides":range(n).map(func(k):return [k]),"rig":-1,"seed":nonce,"twist":alt,"skill":level}
	var a=Arena.make(cfg)
	var frame=0
	var keys={}
	var interval=9 if style=="careful" else 15
	var leader=-1
	var changes=0
	var group_hits=0
	while true:
		if style!="bot" and frame%interval==0:
			keys[i]=sample(a,i,style,frame)
		if frame%60==0:
			var high=Arena.standings(a).order.front()
			if leader!=-1 and leader!=high:changes+=1
			leader=high
		var done=Arena.step(a,keys,C.TICK)
		frame+=1
		if done or frame>3600:break
	var stats=Arena.standings(a)
	var order=stats.order
	var rank=order.find(i)
	var opp=order[0] if rank!=0 else order[1]
	var diff=measure(a,i)-measure(a,opp)
	if game==0: group_hits=a.actors[i].hits
	elif game==1: group_hits=a.actors[i].hits
	else: group_hits=a.cars[i].hits
	print("PROBE,%s,%d,%d,%d,%d,%s,%d,%.4f,%.4f,%.3f,%d,%d"%[NAMES[game],nonce,int(alt),n,i,style,stats.rank[a.actors[i].side],diff,measure(a,i),a.t,group_hits,changes])
