extends SceneTree
## Reverse only the two starting marks. Keep each bot, opening orientation
## toward center, world, input order and rules fixed. Neither side has a perk.
const Arena=preload("res://arenas/contest.gd")
const C=Arena.C

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var course=clampi(int(args[0]),0,3) if args.size()>0 else 0
	var n=clampi(int(args[1]),2,10000) if args.size()>1 else 1500
	var rng=RandomNumberGenerator.new()
	rng.seed=int(args[2]) if args.size()>2 else 71300941
	print("SPAWN,course,world,guest,owner,right_player,owner_score,opposite_score")
	for trial in n:
		var owner=rng.randi_range(0,7)
		var guest=(owner+rng.randi_range(1,7))%8
		var world=rng.randi()
		var config={"finale":false,"game":0,"roster":[guest,owner],"sides":[[guest],[owner]],"rig":-1,
			"seed":world,"special":course>=2,"twist":course%2==1}
		var a=Arena.make(config)
		var b=a.duplicate(true)
		var right=owner if a.actors[owner].p.x>0 else guest
		for i in [guest,owner]:
			b.actors[i].p=a.actors[owner if i==guest else guest].p
			b.actors[i].face=a.actors[owner if i==guest else guest].face
		var standard=score(a,owner,guest)
		var mirrored=score(b,owner,guest)
		print("SPAWN,%d,%d,%d,%d,%d,%d,%d"%[course,world,guest,owner,right,standard,mirrored])
	print("PASS opposite starts / ",n," pairs on ",course)
	quit()

func score(a: Dictionary,owner: int,guest: int) -> int:
	while not Arena.step(a,{},C.TICK):pass
	return a.actors[owner].score-a.actors[guest].score
