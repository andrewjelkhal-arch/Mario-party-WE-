extends RefCounted
## Read-only board inspection. Projection and wallet animations live on each
## machine. They never call an action, pause a decision or mutate the book.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
var pinned=-1
var hover=-1
var changed=0.0
var dismissed=-1
var last=[]
var owed=[]
var transfers=[]
var flights=[]
const Ledger=preload("res://core/ledger.gd")
const Kind=Ledger.Kind
const F=Ledger.Field
var in_board=false
# Last drawn label rectangles, in canvas coordinates. Portions of the
# price plates extend beyond the perspective quadrilateral of the tile.
var plates={}
var popup=Rect2()

func reset() -> void:
	hover=-1
	dismissed=-1
	pinned=-1
	changed=0.0
	transfers.clear()
	flights.clear()
	plates.clear()
	popup=Rect2()
	owed.clear()
	last.clear()
	in_board=false

func phase(s: Dictionary,t: float,on_board: bool) -> void:
	if not on_board:
		reset()
		return
	in_board=true
	if s.phase=="roll":
		pinned=-1
		hover=-1
		changed=t
	var now=s.accounts.map(func(a):return a.cash)
	var debt=s.accounts.map(func(a):return a.debt)
	if last.size()==now.size():
		# A label reports the wallet change. A coin goes from the real
		# payer to the real payee. A lap and a bill can happen at once.
		var entries=s.get("ledger",[])
		for at in range(entries.size()-1,-1,-1):
			var line=entries[at]
			if line[F.EPOCH]!=s.epoch:break
			_routes(s,line,t)
		for j in now.size():
			if last[j]!=now[j] or owed[j]!=debt[j]:
				transfers=transfers.filter(func(d):return d.j!=j)
				transfers.append({"j":j,"money":now[j]-last[j],"debt":debt[j]-owed[j],"at":t})
	last=now
	owed=debt

func _flight(src: int,dst: int,site: int,amount: int,t: float) -> void:
	if amount>0:
		flights.append({"src":src,"dst":dst,"site":site,"value":amount,"at":t})

func _routes(s: Dictionary,line: PackedInt32Array,t: float) -> void:
	var kind=line[F.KIND]
	if kind in [Kind.AUCTION,Kind.FORECAST,Kind.ROLL_OFF,Kind.DUEL,Kind.FINALE]:return
	var who=s.seats[line[F.WHO]].team
	var peer=line[F.OTHER]
	var tag=line[F.TAG]
	var d=Ledger.change(line,who)
	if kind in [Kind.BUY,Kind.BUILD]:
		_flight(who,-1,line[F.LOT],-d.cash,t)
	elif kind==Kind.RENT or (kind==Kind.EVENT and tag==4):
		if peer>=0:_flight(who,s.seats[peer].team,-1,-d.cash,t)
	elif kind==Kind.EVENT and tag==6:
		for wallet in s.accounts.size():
			if wallet!=who:_flight(wallet,who,-1,-Ledger.change(line,wallet).cash,t)
	elif d.cash<0:
		_flight(who,-1,8 if kind==Kind.TAX else -1,-d.cash,t)
	elif d.cash>d.debt:
		var site=0 if kind==Kind.PAYDAY else 24 if kind==Kind.RELIEF else -1
		_flight(-1,who,site,d.cash-d.debt,t)

func cycle(s: Dictionary,direction: int) -> void:
	if not in_board:
		return
	var from=pinned if pinned>=0 else s.seats[s.turn].pos
	pinned=posmod(from+direction,C.SPACES)

static func corners(stage,j: int) -> PackedVector2Array:
	var result=PackedVector2Array()
	var half=1.12 if j%8 in [4,5,6] else 1.282
	var a=stage.axis(j)
	var point=stage.points[j]+Vector3.UP*0.62
	for edge in [Vector3(-half,0,-1.251),Vector3(half,0,-1.251),Vector3(half,0,1.251),Vector3(-half,0,1.251)]:
		result.append(stage.projected(point+edge.rotated(Vector3.UP,a)))
	return result

# A fixed vertical offset can cover the next deed on the short sides.
# Follow the local normal of the road. Measure against the actual price
# plates so touch, crowded upgrade labels and camera drift stay in bounds.
func permit_flag(stage,j: int,built: bool) -> Dictionary:
	var plate: Rect2=plates[j]
	var origin=plate.get_center()
	var inward=(stage.projected(Vector3.ZERO)-origin).normalized()
	var road=stage.projected(stage.points[(j+1)%C.SPACES])-stage.projected(stage.points[posmod(j-1,C.SPACES)])
	var normal=road.orthogonal().normalized()
	if normal.dot(inward)<0:normal=-normal
	var half=Vector2(71 if built else 53,21)
	var bounds=Rect2(12,101,1078 if stage.touch_board else 1182,647)
	var fallback={}
	for v in [normal,normal.lerp(inward,0.5).normalized(),inward,normal.rotated(0.53),normal.rotated(-0.53)]:
		var span=v.abs().dot(plate.size*0.5+half)
		var reach=minf(plate.size.x/maxf(absf(v.x),0.001),plate.size.y/maxf(absf(v.y),0.001))*0.5
		var tip=origin+v*(reach+6)
		for gap in [42,69,95]:
			var box=Rect2((origin+v*(span+gap)).round()-half,half*2)
			if not bounds.encloses(box):continue
			var clear=true
			for site in plates:
				var other: Rect2=plates[site]
				if box.intersects(other.grow(12)) or (site!=j and other.grow(8).intersects(Rect2(tip,box.get_center()-tip).abs())):
					clear=false
					break
			if clear:return {"area":box,"tip":tip}
			if fallback.is_empty():fallback={"area":box,"tip":tip}
	return fallback if not fallback.is_empty() else {"area":Rect2(stage.projected(Vector3.ZERO)-half,half*2),"tip":origin}

func pick(stage,pos: Vector2) -> int:
	if not in_board or stage==null or not Rect2(0,91,1096 if stage.touch_board else 1201,689).has_point(pos):
		return -1
	for j in plates:
		if plates[j].has_point(pos):return j
	for j in C.SPACES:
		var p=stage.projected(stage.points[j]+Vector3.UP*0.62)
		if p.distance_squared_to(pos)<4800 and Geometry2D.is_point_in_polygon(pos,corners(stage,j)):
			return j
	return -1

func toggle(stage,pos: Vector2) -> bool:
	# A pinned card consumes its own taps. Never pick a hidden deed through it.
	var chosen=-1 if pinned>=0 and popup.has_point(pos) else pick(stage,pos)
	var previous=pinned
	pinned=chosen if chosen!=pinned else -1
	hover=-1
	dismissed=chosen
	return previous!=pinned

func aim(stage,pos: Vector2,time: float) -> void:
	var next=pick(stage,pos)
	if next!=hover:
		hover=next
		if next!=dismissed:
			dismissed=-1
		changed=time

func selected(t: float) -> int:
	return pinned if pinned>=0 else hover if hover!=dismissed and t-changed>0.21 else -1

func visible_lot(phase_name: String,t: float,use_mouse: bool) -> int:
	if not in_board or (pinned<0 and (phase_name=="move" or not use_mouse)):return -1
	return selected(t)

static func civic(s: Dictionary,j: int) -> String:
	match j:
		0:return "Collect %d for passing this space or landing here."%C.PAYDAY
		8:return "Pay an audit fine of up to %d. Then keep playing."%C.AUDIT
		16:
			if Ledger.next_roll_off(s):return "Next visit • Back the higher roll for %d. Ties refund."%C.PROP_COST
			return "Next visit • High or low on %d dice for %d chips."%[C.PROP_DICE,C.PROP_COST]
		24:return "The player in last place receives %d from the city."%C.BAILOUT
		_:return "Draw a headline. Property, cash or the lead can change hands."
