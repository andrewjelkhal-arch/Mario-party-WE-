extends RefCounted
## A replay is a recipe plus the public frames that were actually observed.
## Never deserialize an arena, local match, camera, controller or room.
const C=preload("res://core/config.gd")
const Check=preload("res://core/checkpoint.gd")
const Arena=preload("res://arenas/contest.gd")
const Reel=preload("res://replay/highlights.gd")
const Wire=preload("res://network/wire.gd")
const FORMAT=1
const MAX_BYTES=1024*1024
const CONTEST=["game","skill","twist","special","sides","roster","finale","rig","proxy","hosts","cut","district","seed","matched"]
const MOMENT=["moment_at","what","i","j","score"]
const SUMMARY=["winner","name","outcome","rig","tie","time","margin","unfinished"]
const EVENT=["t","type","i","j","p","blocked"]
const EXTRA=["lead","exit","ring","seam","gate","mark","tie","finish","photo","play"]
const ALLOWED=["format","faces","contest","summary","manual","moment","practice","round","duo","data","score"]

static func _copy(source: Dictionary,keys: Array) -> Dictionary:
	var result={}
	for key in keys:
		if source.has(key):result[key]=source[key]
	return result

# Called only with a clip from the game. The decoder independently verifies
# every dependency when a file is opened, including those we just wrote.
static func record(clip: Dictionary) -> Dictionary:
	var frames=[]
	for frame in clip.data:frames.append([frame[0],_copy(frame[1],EVENT)])
	var info=clip.info
	return {"format":FORMAT,"faces":info.seats.map(func(seat):return seat.face),
		"contest":_copy(info.contest,CONTEST),"summary":_copy(info.summary,SUMMARY),
		"manual":clip.manual,"moment":_copy(clip.moment,MOMENT),"practice":info.practice,
		"round":info.round,"duo":info.duo,"data":frames,"score":clip.score}

static func _fields(d,keys: Array) -> bool:
	if not d is Dictionary or d.size()>keys.size():return false
	for key in d:
		if not key is String or key not in keys:return false
	return true

static func _number(v) -> bool:
	return (v is int or v is float) and is_finite(v) and absf(v)<1000000.0

static func _summary(s,contest: Dictionary,manual: bool) -> bool:
	if not _fields(s,SUMMARY) or not Check._ints(s,["winner","rig"]):return false
	if s.rig!=contest.rig or not s.get("tie") is bool or not s.get("unfinished",false) is bool:return false
	if not s.has_all(["name","outcome"]):return false
	for key in ["name","outcome","margin"]:
		var value=s.get(key,"")
		if not value is String or value.length()>196 or value!=value.strip_escapes():return false
	if s.get("unfinished",false):return manual and not s.tie and s.winner==-1 and not s.has("time")
	return s.winner in contest.roster and _number(s.get("time"))

static func _moment(m,roster: Array) -> bool:
	if not _fields(m,MOMENT) or not Check._ints(m,["i","j"]):return false
	if m.i not in roster or m.j==m.i or (m.j!=-1 and m.j not in roster):return false
	if not _number(m.get("moment_at")) or not _number(m.get("score")):return false
	if not m.get("what") is String:return false
	return m.what in EXTRA or Reel.Director.MOMENT.has(m.what)

static func decode(r) -> Dictionary:
	if not _fields(r,ALLOWED) or not r.has_all(ALLOWED):return {}
	if not Check._ints(r,["format","practice","round"]) or r.format!=FORMAT:return {}
	if not r.manual is bool or not r.duo is bool or not _number(r.score):return {}
	if not Check._distinct(r.faces,C.MAX_PLAYERS) or not C.allowed(r.faces.size(),r.duo):return {}
	if not Check._index(r.round,C.MAX_ROUNDS+1,1):return {}
	var c=r.contest
	if not _fields(c,CONTEST) or not Check.playable(c,r.faces.size(),r.duo):return {}
	if c.seed<0 or c.seed>4294967295:return {}
	if r.practice!=-1 and (r.practice!=c.game or not c.finale):return {}
	if not _summary(r.summary,c,r.manual) or not _moment(r.moment,c.roster):return {}
	if not r.data is Array or r.data.size()<2 or r.data.size()>ceili(Reel.RATE*Reel.LENGTH)+4:return {}
	var a=Arena.make(c)
	var first=-1.0
	var last=-1.0
	var seen=false
	for frame in r.data:
		if not frame is Array or frame.size()!=2 or not frame[0] is PackedFloat32Array:return {}
		if not _fields(frame[1],EVENT) or not Wire.valid(a,frame[0],frame[1]):return {}
		if c.game!=0 and frame[1].has("blocked") or c.game==1 and frame[1].has("p"):return {}
		var stamp=frame[0][0]
		if first<0:first=stamp
		if last>=0 and (stamp<=last or stamp-last>Reel.MAX_GAP):return {}
		last=stamp
		if r.moment.moment_at==stamp:seen=true
	if not seen or last-first>Reel.LENGTH+2*Reel.MAX_GAP:return {}
	var time=r.summary.get("time",last)
	if time+0.0001<last or time>a.duration+C.TICK:return {}
	var seats=r.faces.map(func(i):return {"face":i,"name":C.CAST[i]})
	var info={"arena":a,"contest":c,"seats":seats,"phase":"live","duo":r.duo,
		"practice":r.practice,"round":r.round,"summary":r.summary}
	return {"game":c.game,"info":info,"manual":r.manual,"moment":r.moment,
		"score":r.score,"data":r.data,"start":first,"end":last}
