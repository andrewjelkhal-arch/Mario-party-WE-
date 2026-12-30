extends RefCounted
## A shared record for this device. Two small, alternating JSON generations
## contain only the twelve best scores and three drill counts. No names,
## room information, replays, timestamps or player identifiers.
const Trial=preload("res://core/trial.gd")
const C=Trial.C
const SCHEMA=1
const MAX_BYTES=1536
var folder=""
var scores=[]
var drills=[0,0,0]
var generation=0
var damaged=false
var failed=false

func _init():
	scores.resize(Trial.COUNT)
	scores.fill(-1)

func _path(which: int) -> String:
	return folder.path_join("practice-%d.json"%(which%2))

static func _number(n,lo: int,hi: int) -> bool:
	return (n is int or n is float) and n>=lo and n<=hi and n==floor(n)

static func valid(doc) -> bool:
	if not doc is Dictionary or doc.get("format")!=SCHEMA or not _number(doc.get("serial"),1,1000000000):return false
	if not doc.get("scores") is Array or doc.scores.size()!=Trial.COUNT:return false
	if not doc.get("drills") is Array or doc.drills.size()!=Trial.C.TITLES.size():return false
	# Reject impossible values from malformed or out-of-version files.
	var ceiling=[200,400,78,78,48041,5,120,20,25000,25000,100,100]
	for k in Trial.COUNT:
		if not _number(doc.scores[k],-1,ceiling[k]):return false
	for v in doc.drills:
		if not _number(v,0,3):return false
	return true

func _read(n: int) -> Dictionary:
	var file=FileAccess.open(_path(n),FileAccess.READ)
	if not file or file.get_length()>MAX_BYTES:return {}
	var json=JSON.new()
	var error=json.parse(file.get_as_text())
	file.close()
	if error!=OK or not valid(json.data):return {}
	# JSON numbers are floats in Godot. Normalize only after rejecting
	# non-integral values, also for read-back after a successful write.
	var doc=json.data
	doc.serial=int(doc.serial)
	for field in ["scores","drills"]:
		for j in doc[field].size():doc[field][j]=int(doc[field][j])
	return doc

func setup(path: String="user://") -> void:
	folder=path
	if folder=="":return
	_merge()

func _merge() -> void:
	damaged=false
	for n in 2:
		if not FileAccess.file_exists(_path(n)):continue
		var doc=_read(n)
		if doc.is_empty():
			damaged=true
			continue
		generation=maxi(generation,doc.serial)
		for k in scores.size():scores[k]=maxi(scores[k],doc.scores[k])
		for j in drills.size():drills[j]=maxi(drills[j],doc.drills[j])

func _write():
	if folder.is_empty():return
	_merge()
	var next=generation+1
	failed=true
	var doc={"format":SCHEMA,"serial":next,"scores":scores,"drills":drills}
	if not valid(doc):return
	var file=FileAccess.open(_path(next),FileAccess.WRITE)
	if not file:return
	file.store_string(JSON.stringify(doc))
	file.flush()
	file.close()
	var check=_read(next)
	if check.get("serial")!=next or check.scores!=scores or check.drills!=drills:return
	generation=next
	failed=false
	damaged=false

func advance_drill(mode: int,passed: int):
	if mode<0 or mode>=drills.size() or passed>3 or passed<=drills[mode]:return
	drills[mode]=passed
	_write()

func finish(run) -> void:
	if run.finished or run.id<0:return
	run.finished=true
	if not folder.is_empty():_merge()
	run.before=scores[run.id]
	if run.played and run.value>run.before:
		scores[run.id]=run.value
		_write()
	run.best=scores[run.id]

func total(grade: int=-1) -> int:
	var n=0
	for k in scores.size():
		var level=Trial.medal(k,scores[k])
		if (level==grade if grade>=0 else level>0):n+=1
	return n

func note() -> String:
	if failed:return "Couldn’t save progress. Best scores stay available this session."
	if damaged:return "Some practice records were unreadable. Kept the scores we could recover."
	if folder.is_empty():return "Practice records last until you close the game."
	return "Best scores and drills stay on this device."
