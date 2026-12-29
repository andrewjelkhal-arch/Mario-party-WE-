extends RefCounted
## Keep the latest result available without decoding. Older receipts share
## a compact representation in saves and snapshots. No object deserialization,
## object IDs, or seat lookups until all lengths and fields are validated.
const C=preload("res://core/config.gd")
const RECENT=1
const LEGACY_RECENT=8
const MAX_ENTRIES=2*C.MAX_ROUNDS
enum Entry {PICK,STAKE,PERSONAL,BET,INTEREST,HOUSE,PRIZE,RENT,BOUNTY,NET}
enum Rent {GUEST,OWNER,LOT,BASE,SAVED,PAID,BOUNTY,TIE}
enum Head {ROUND,GAME,FINALE,PROXY,RIG,COURSE,TOTAL,FEE,VOIDED,SIDES,WINNERS,CLAIMS}

static func pack(slip: Dictionary) -> PackedInt32Array:
	var claims=slip.get("claims",PackedInt32Array())
	var a=PackedInt32Array([slip.round,slip.game,int(slip.finale),slip.proxy,slip.rig,slip.get("course",0),
		slip.total,slip.fee,int(slip.voided),slip.sides.size(),slip.winners.size(),claims.size()/Rent.size()])
	for team in slip.sides:
		a.append(team[0])
		a.append(team[1] if team.size()==2 else -1)
	for i in slip.winners:a.append(i)
	for line in slip.rows:a.append_array(line)
	a.append_array(claims)
	return a

static func unpack(a,n: int) -> Dictionary:
	if not a is PackedInt32Array or a.size()<Head.size() or n<2 or n>C.MAX_PLAYERS:return {}
	var size=a[Head.SIDES]
	var win=a[Head.WINNERS]
	var claims=a[Head.CLAIMS]
	if size<2 or size>n or win<1 or win>size or claims<0 or claims>n:return {}
	if a[Head.VOIDED] not in [0,1] or a[Head.FINALE] not in [0,1]:return {}
	if a.size()!=Head.size()+2*size+win+Entry.size()*n+Rent.size()*claims:return {}
	var teams=[]
	var t=Head.size()
	for k in size:
		teams.append([a[t]] if a[t+1]==-1 else [a[t],a[t+1]])
		t+=2
	var winners=Array(a.slice(t,t+win))
	t+=win
	var lines=[]
	for i in n:
		lines.append(a.slice(t,t+Entry.size()))
		t+=Entry.size()
	return {"round":a[Head.ROUND],"game":a[Head.GAME],"finale":bool(a[Head.FINALE]),
		"proxy":a[Head.PROXY],"rig":a[Head.RIG],"course":a[Head.COURSE],"total":a[Head.TOTAL],
		"fee":a[Head.FEE],"voided":bool(a[Head.VOIDED]),"sides":teams,"winners":winners,
		"rows":lines,"claims":a.slice(t)}

## A seat has acted as landlord if it chose the perk or sent its temp.
## Use both old and compact bills without unpacking every wallet.
static func served(s: Dictionary) -> Array:
	var people=[]
	for row in s.get("receipts",[]):
		if row.get("finale",true):continue
		var actor=maxi(row.get("rig",-1),row.get("proxy",-1))
		if actor>=0 and actor not in people:people.append(actor)
	for row in s.get("archive",[]):
		if row[Head.FINALE]:continue
		var actor=maxi(row[Head.RIG],row[Head.PROXY])
		if actor>=0 and actor not in people:people.append(actor)
	return people

static func count(s: Dictionary) -> int:
	return s.receipts.size()+s.get("archive",[]).size()

static func get_bill(s: Dictionary,which: int) -> Dictionary:
	if which<0 or which>=count(s):return {}
	if which<s.receipts.size():return s.receipts[which]
	return unpack(s.archive[which-s.receipts.size()],s.seats.size())

# At most one dedicated duel and one finale per round. Compare just the
# two selectors while browsing a ledger instead of rebuilding every slip.
static func find(s: Dictionary,round_no: int,finale: bool) -> int:
	for k in s.receipts.size():
		var bill=s.receipts[k]
		if bill.round==round_no and bill.finale==finale:return k
	var archive=s.get("archive",[])
	for k in archive.size():
		var a=archive[k]
		if a[Head.ROUND]==round_no and a[Head.FINALE]==int(finale):return k+s.receipts.size()
	return -1

static func append(s: Dictionary,bill: Dictionary) -> void:
	s.receipts.push_front(bill)
	if s.receipts.size()<=RECENT:return
	if not s.has("archive"):s.archive=[]
	while s.receipts.size()>RECENT:
		s.archive.push_front(pack(s.receipts.pop_back()))
	if count(s)>MAX_ENTRIES:s.archive.pop_back()
