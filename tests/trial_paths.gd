extends SceneTree
## Input-only probes. No writes to the match after start. The testing
## strategies know the exact simulation state and aren't human playtests.
const Trial=preload("res://core/trial.gd")
const C=Trial.C
const Match=preload("res://core/match.gd")
const Field=preload("res://../tests/field.gd")
const Roof=Trial.Roof
const Ride=Trial.Ride
const Mine=Trial.Mine
var failures=0

static func skilled(a: Dictionary,k: int,frame: int) -> Dictionary:
	var result=Field.sample(a,0,"careful",frame)
	if k==1:
		var rival=null
		var where=INF
		var self_actor=a.actors[0]
		var incoming=false
		for i in a.actors:
			var p=a.actors[i]
			if i==0 or p.out>0:continue
			var d=self_actor.p.distance_to(p.p)
			if p.charge>0 and d<3.61:incoming=true
			if d<where:
				rival=p
				where=d
		var go=-self_actor.p
		if self_actor.p.length()<a.radius-1.8 and rival:
			go=rival.p-self_actor.p if where>2.0 else -self_actor.p
		result={"dir":Field.direct(go),"a":false,"b":incoming}
	if a.game==1:
		var f=a.actors[0]
		var row=f.rock if f.rock>=0 else floori(f.z)
		if row<Mine.depth(a) and a.twist and row in Mine.GATES:
			var lane=Mine.opening(a,row)
			if k==5:
				if f.rock<0:
					var at=a.t+(row+1-f.z)/Mine.SPEED
					var entry=Mine.opening({"t":at+0.04,"seed":a.seed},row)
					return {"dir":Vector2(signi(posmod(entry+1,3)-f.lane),0),"a":false,"b":false}
				return {"dir":Vector2.ZERO,"a":false,"b":true}
			return {"dir":Vector2(signi(lane-f.lane),0),"a":true,"b":false}
		if k==5 and row<Mine.depth(a):
			for lane in 3:
				if a.rows[row*3+lane]==7:return {"dir":Vector2(signi(lane-f.lane),0),"a":true,"b":false}
			result.b=false
		if k==7 and Mine.seam(a,row)>=0:
			var lane=Mine.seam(a,row)
			return {"dir":Vector2(signi(lane-f.lane),0),"a":true,"b":false}
	if a.game==2 and a.swap and k==11:
		var car=a.cars[0]
		var aim=car.f
		var closest=INF
		for other in a.cars:
			if other.side==0:continue
			var distance=car.p.distance_to(other.p)
			if other.safe<=0 and distance<closest:
				closest=distance
				aim=car.p.direction_to(other.p+other.v*distance/Ride.SHOT_SPEED)
		return {"dir":Field.direct(aim),"a":true,"b":closest<2.85}
	return result

static func evaluate(k: int,style: String,interval: int,current_seed: int=-1,first: int=0) -> Array:
	var trial=Trial.new()
	var m=Match.new()
	var number=C.TRIAL_SEEDS[k] if current_seed==-1 else current_seed
	m.start(C.TRIAL_SEATS[k],k==C.TRIAL_CREW,C.ROUNDS,number,[],k/4,k%2==1,C.NORMAL,k%4>=2,[0])
	var s=m.s
	var a=s.arena
	trial.begin(k)
	var keys={}
	var frame=0
	while true:
		if style!="bot" and (frame==0 or frame%interval==first):
			keys[0]=skilled(a,k,frame) if style=="skilled" else Field.sample(a,0,style,frame)
		trial.note_input(keys)
		var done=Trial.Games.step(a,keys,C.TICK)
		frame+=1
		trial.advance(a)
		if done or frame>3600:break
	return [trial.value,trial.played,trial.pairs,trial.medal(k,trial.value),frame]

func _initialize():
	var args=OS.get_cmdline_user_args()
	var tiers=["idle","hold","basic","bot","careful","skilled"]
	if "bench" in args:
		print("id,title,idle,hold,basic,regular,careful,skilled,skilled intervals 3 to 12")
		for k in Trial.COUNT:
			var data=[str(k),Trial.TITLES[k]]
			for style in tiers:
				data.append(str(evaluate(k,style,9 if style=="careful" else 6 if style=="skilled" else 15)[0]))
			for interval in range(3,13):
				data.append(str(evaluate(k,"skilled",interval)[0]))
			print(",".join(data))
		quit()
		return
	var frames=0
	var golds=0
	var repeat=0
	var steady=0
	for k in Trial.COUNT:
		var achieved=false
		for interval in [6,8,11,4,5,9,10,12]:
			var score=evaluate(k,"skilled",interval)
			frames+=score.back()
			if score[3]!=3 or not score[1]:continue
			if achieved:repeat+=1
			achieved=true
			if not "all" in args:break
		if achieved:golds+=1
		else:
			printerr("Gold not reached ",k)
			failures+=1
		for style in ["idle","hold"]:
			var passive=evaluate(k,style,15)
			frames+=passive.back()
			if passive[3]>0 or (style=="idle" and passive[1]):
				printerr("Passive medal ",style," ",k," ",passive)
				failures+=1
			else:steady+=1
	if failures==0:print("PASS trial paths / ",frames," frames to ",golds," golds, ",repeat," further golds, ",steady," passive runs below bronze")
	quit(int(failures>0))
