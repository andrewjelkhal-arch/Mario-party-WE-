extends RefCounted
## Replays call an action only once that sampled frame is visible.
## A saved play can be far from the deciding play, or lack a result.
const C=preload("res://core/config.gd")
const Mine=preload("res://arenas/mine.gd")
const FLASH=1.14
const SHOW_RESULT=0.42
const LEAD_INS=["finish","play","mark","tie","photo"]
const ACTIONS={
	"wave":"Golden parachute","rescue":"Saved by the rig",
	"smash":"Road clear","crash":"Pileup!","stopped":"Shockwave blocked!",
	"vault":"Crane hit!","brace":"Held the line!",
	"gate":"Gate secured!","play":"In play",
	"tie":"Too close to call","photo":"Photo finish"
}

static func name_of(s: Dictionary,i: int) -> String:
	return "Temp" if i==s.contest.proxy else s.seats[i].name

static func action(s: Dictionary,event: Dictionary) -> String:
	var title=name_of(s,event.i)
	var other=name_of(s,event.j) if event.j>=0 else ""
	match event.what:
		"lead":
			var crew=s.contest.sides[s.arena.actors[event.i].side]
			if crew.size()>1:return name_of(s,crew[0])+" & "+name_of(s,crew[1])+" take the lead!"
			return title+" takes the lead!"
		"hit":return other+" shoves "+title if other!="" else "Shoved!"
		"counter":return other+" counters!" if other!="" else "Counter!"
		"fall":return other+" knocks out "+title if other!="" else title+" goes over!"
		"ring":return title+" scores in the ring"
		"exit":return "Exit bonus   +%d gold"%Mine.EXIT_BONUS
		"seam":return "Star   +%d gold"%Mine.SEAM_BONUS
		"mark":return "P%d    /    %s"%[event.i+1,title]
		"finish":return "Race for the gem" if s.arena.game==1 and not s.arena.get("special",false) else "Closing seconds"
		_:return ACTIONS.get(event.what,"In play")

static func copy(drive) -> Dictionary:
	var s=drive.state
	var a=s.arena
	var cut=drive.clip
	var summary=cut.info.summary
	var event=cut.moment
	var age=a.t-event.moment_at
	var after=age>=-0.0001
	var preview=event.what in LEAD_INS
	var final=drive.playhead>=cut.end and (preview or drive.hold>=SHOW_RESULT or age>=SHOW_RESULT)
	var line=""
	var detail=""
	if final:
		line=summary.name+(" win" if " & " in summary.name else " wins")
		if summary.get("tie",false):line="Dead heat!"
		if summary.get("unfinished",false):line="Bookmarked play"
		detail=summary.outcome
		if detail=="":detail=summary.get("margin","")
		if cut.end<summary.get("time",cut.end)-0.10:
			detail="Final result"+("    /    "+detail if detail!="" else "")
	else:
		if preview or (after and age<=FLASH):
			line=action(s,event)
		if s.contest.rig>=0:
			detail=s.seats[s.contest.rig].name+" rigged the game    /    "+C.perk(cut.game,a.twist,a.special)
	return {"line":line,"detail":detail,"result":final}
