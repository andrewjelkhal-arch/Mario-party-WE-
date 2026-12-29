extends SceneTree
## Compare both landlord choices in the same matchup and world. These trials
## measure the skill of the scripted drivers and miners, not human win rates.
const Arena=preload("res://arenas/contest.gd")
const C=preload("res://core/config.gd")
const NAMES=["roof","mine","ride"]
var rng=RandomNumberGenerator.new()
var sample=false
var layout=0

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var n=clampi(int(args[0]),1,2000) if not args.is_empty() else 40
	var game=int(args[1]) if args.size()>1 else -1
	var base=int(args[2]) if args.size()>2 else 11190
	layout=clampi(int(args[3]),0,3) if args.size()>3 else 0
	sample=base>50000
	rng.seed=base
	print("DUEL,game,seed,attacker,owner,standard_win,rigged_win,standard_seconds,rigged_seconds,standard_margin,rigged_margin,extra_used,standard_tie,rigged_tie")
	for k in 3:
		if game>=0 and k!=game:continue
		for step in n:
			run_pair(k,base+step)
	quit()

func run_pair(g: int,seed_value: int) -> void:
	var owner=(seed_value*5+2)%8
	var guest=(owner+1+int(seed_value/8)%7)%8
	if sample:
		owner=rng.randi_range(0,7)
		guest=(owner+rng.randi_range(1,7))%8
		seed_value=rng.randi()
	var lineup=[guest,owner]
	var d={"finale":false,"game":g,"roster":lineup,"sides":[[guest],[owner]],"rig":-1,"seed":seed_value}
	d.twist=layout%2==1
	d.special=layout>=2
	var results=[]
	for rig in [-1,owner]:
		d.rig=rig
		var a=Arena.make(d)
		var done=false
		var used=0
		while not done:
			done=Arena.step(a,{},C.TICK)
			if g==0 and a.actors[owner].rescue>0.0:
				used=1
			if g==1 and a.actors[owner].boom>0.0 and a.actors[owner].pick>Arena.Mine.PICK-C.TICK:
				used+=1
			if g==2 and a.t<1.5 and a.cars[1].boost>0:
				used+=1
		var finish=Arena.standings(a).winners
		var victory=int(finish==[1])
		var margin=0.0
		if g==0:
			margin=a.actors[owner].score-a.actors[guest].score
		if g==1:
			margin=a.actors[owner].gold-a.actors[guest].gold if d.special else a.actors[owner].z-a.actors[guest].z
		if g==2:
			margin=a.cars[1].stamps-a.cars[0].stamps if d.special else a.cars[1].dist-a.cars[0].dist
		results.append({"win":victory,"tie":int(finish.size()>1),"seconds":a.t,"margin":margin,"used":used})
	var left=results[0]
	var right=results[1]
	print("DUEL,%s,%d,%d,%d,%d,%d,%.3f,%.3f,%.4f,%.4f,%d,%d,%d"%[NAMES[g],seed_value,guest,owner,left.win,right.win,left.seconds,right.seconds,left.margin,right.margin,right.used-left.used,left.tie,right.tie])
