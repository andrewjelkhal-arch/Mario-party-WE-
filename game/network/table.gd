extends RefCounted
## Private-room social signals. No arbitrary text, files, URLs or audio.
## Phrases are local constants. Only the small integer travels over the wire.
const C=preload("res://core/config.gd")
const PHRASES=["Well played!", "Rigged!", "Ouch!", "Double it!"]
const KEYS=[[KEY_1,KEY_2,KEY_3,KEY_4],[KEY_7,KEY_8,KEY_9,KEY_0]]
const DURATION=2.17
const COOLDOWN=2.65
var bubbles={}
var next={}
var muted={}
var blocked={}
var reports={}
var sent={}
var notice=""

func clear() -> void:
	next.clear()
	bubbles.clear()

func forget(i: int) -> void:
	next.erase(i)
	bubbles.erase(i)
	muted.erase(i)
	blocked.erase(i)
	reports.erase(i)
	sent.erase(i)

func allowed(i: int,code: int,tick: int) -> bool:
	return code>=0 and code<PHRASES.size() and tick>=next.get(i,-1)

func accept(i: int,code: int,tick: int) -> bool:
	if not allowed(i,code,tick):
		return false
	next[i]=tick+ceili(COOLDOWN/C.TICK)
	if not muted.has(i) and not blocked.has(i):
		bubbles[i]={"start":tick,"code":code}
	return true

func mute(i: int) -> void:
	if muted.has(i):
		muted.erase(i)
	else:
		muted[i]=true
		bubbles.erase(i)

func block(players: Array,guest: int) -> void:
	var remove=blocked.has(guest)
	for j in players.size():
		if players[j].group==players[guest].group:
			if remove:
				blocked.erase(j)
			else:
				blocked[j]=true
				bubbles.erase(j)

func flag(players: Array,source: int,target: int) -> bool:
	if source<0 or target<0 or source>=players.size() or target>=players.size() or source==target:
		return false
	var from=players[source].group
	if from<=1 or players[target].group<=1 or players[target].group==from:
		return false
	if not reports.has(target):
		reports[target]=[]
	if from in reports[target]:
		return false
	reports[target].append(from)
	notice="A guest flagged P%d. See Players in the room menu."%(target+1)
	return true

# A player keeps the same slot on their device when the host moves them.
# Follow that player, including in snapshots after a reconnect.
func realign(before: Array,after: Array) -> void:
	var moved={}
	for j in after.size():
		var p=after[j]
		if p.group<=0:
			continue
		for i in before.size():
			var old=before[i]
			if old.group==p.group and old.slot==p.slot and old.get("stamp",0)==p.get("stamp",0):
				moved[i]=j
				break
	for dict in [next,bubbles,muted,blocked,reports,sent]:
		var kept=dict.duplicate()
		dict.clear()
		for i in kept:
			if moved.has(i):
				dict[moved[i]]=kept[i]
