extends SceneTree
const Drill=preload("res://core/drill.gd")
const C=Drill.C
const STILL=Drill.STILL
const RIGHT={"dir":Vector2.RIGHT,"a":false,"b":false}
const ACTION={"dir":Vector2.RIGHT,"a":true,"b":false}
const ALT={"dir":Vector2.ZERO,"a":false,"b":true}
var checks=0
var failures=0
func check(ok: bool,msg: String) -> void:
	checks+=1
	if ok:return
	if failures<16:printerr("FAIL ",msg)
	failures+=1

func _initialize():
	for game in 3:
		var drill=Drill.new()
		drill.teach(game)
		for part in Drill.COUNT:
			var label=str(game)+"."+str(part)
			var d=drill.s.drill
			check(drill.s.phase=="brief","step "+label)
			drill.tick(C.TICK,[0],{0:ACTION})
			check(drill.run_step() and drill.s.phase=="live" and d.part==part,"start "+label)
			check(not drill.run_step(),"double start "+label)
			var start=drill.s.arena.duplicate(true)
			drill.tick(C.TICK,[0],{0:STILL})
			check(drill.repeat_step() and drill.s.arena==start,"restart "+label)
			d.release=true
			for k in 36:drill.tick(C.TICK,[0],{0:ACTION})
			check(d.release and drill.s.arena==start,"wait for menu press to clear")
			for k in 300:drill.tick(C.TICK,[0],{0:STILL})
			if game==0 and part==1:
				check(d.state=="miss" and drill.run_step(),"wait for charge before counter")
			else:
				check(d.fresh and d.state=="active" and drill.s.arena==start,"timers wait for an active move")
				check(drill.repeat_step(),"repeat waiting challenge")
			run(drill,"wrong")
			check(d.state=="miss" and not d.reason.is_empty(),"explain mistake "+label)
			check(drill.run_step() and drill.s.arena==start,"recover "+label)
			run(drill,"pass")
			check(d.state in ["pass","done"] and d.earned==part+1,"solve "+label+" "+str(d))
			print(label," / ",d.state," / %.3f s"%drill.elapsed,"  ",d.reason)
			check(drill.repeat_step() and d.earned==part,"rehearse "+label)
			run(drill,"pass")
			check(d.state in ["pass","done"] and d.earned==part+1,"rehearsal counts once")
		check(drill.s.drill.state=="done" and not drill.run_step(),"end after three")
	if not failures:print("PASS drills / ",checks," checks")
	quit(int(failures>0))

func run(drill: Drill,method: String):
	var s=drill.s
	for tick in 810:
		if s.phase!="live":return
		var input=STILL
		if method=="wrong":
			if s.practice==0:input=ALT
			elif s.practice==1:input={"dir":Vector2.ZERO,"a":true,"b":s.drill.part!=1}
			else:input=ALT if s.drill.part!=1 else ACTION
		if method=="pass":input=solution(s.practice,s.drill.part,tick)
		drill.tick(C.TICK,[0],{0:input})
	check(false,"stuck at "+str(s.drill))

static func solution(game: int,part: int,tick: int) -> Dictionary:
	match game:
		0:
			if part==1:return ALT if tick in [75,76] else STILL
			return RIGHT if tick<24 else ACTION if tick==24 else STILL
		1:
			if part==1:return {"dir":Vector2.LEFT,"a":false,"b":tick>=10}
			return {"dir":Vector2.LEFT if part==0 else Vector2.RIGHT,"a":tick>12,"b":false}
		_:return (RIGHT if tick<36 else ALT) if part==1 else ACTION
