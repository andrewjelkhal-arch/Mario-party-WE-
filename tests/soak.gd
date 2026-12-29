extends SceneTree
## Four private ENet endpoints with deterministic simulated queuing on both
## directions. Real datagrams still travel to the loopback interface.
const Room=preload("res://network/room.gd")
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const ACT={"roll":"roll","buy":"buy","upgrade":"upgrade","rent":"challenge","owner":"rig"}

class Link extends Room:
	var loss=0.08
	var lag=0.070
	var spread=0.035
	var local_time=0.0
	var pending=[]
	var reliable={}
	var random=RandomNumberGenerator.new()
	var dropped=0
	var arrivals=0
	var last_answer={}
	var frames={}
	var limit_bytes=0
	var last_uid=""
	var voted=0
	var predictor=preload("res://network/presentation.gd").new()
	var confirmed=0
	var restored=true
	var projected=0
	var delay_samples=[]
	var actions=0
	var modes={}
	var prev_cut=false

	func _transmit(id: int,data: PackedByteArray,realtime: bool) -> void:
		if realtime and random.randf()<loss:
			dropped+=1
			return
		if realtime:
			limit_bytes=maxi(limit_bytes,data.size())
		var at=local_time+lag+random.randf_range(-spread,spread)
		if not realtime:
			at=maxf(reliable.get(id,0.0),at)
			reliable[id]=at
		pending.append([at,id,data,realtime])

	func flush() -> void:
		var later=[]
		for row in pending:
			if row[0]<=local_time:
				if mode=="client" or id_valid(row[1]):
					super._transmit(row[1],row[2],row[3])
			else:
				later.append(row)
		pending=later

	func id_valid(id: int) -> bool:
		return peer!=null and (owners.has(id) or deadlines.has(id))

	func answer() -> void:
		if state.is_empty() or not connected:
			return
		var s=state
		if s.duration-s.timer<0.47:
			return
		for i in seats:
			if last_answer.get(i,-1)==s.epoch:
				continue
			if s.phase in ACT and s.actor==i:
				var cmd=ACT[s.phase]
				if s.phase=="owner":
					prev_cut=not prev_cut
					cmd="cut" if prev_cut else "rig"
				var property=0
				if s.phase=="roll" and not s.projects.is_empty():
					cmd="build"
					property=s.projects.front()
				if choose(i,s.epoch,cmd,property):
					actions+=1
			elif s.phase=="market":
				choose(i,s.epoch,"prop",i%2)
			elif s.phase=="bet":
				var side=B.side_of(s.contest.sides,i)
				if side<0:
					side=i%s.contest.sides.size()
				if choose(i,s.epoch,"bet",side,10):
					voted+=1
			else:
				continue
			last_answer[i]=s.epoch if mode=="client" else s.epoch-1

	func pump(dt: float) -> void:
		local_time+=dt
		flush()
		answer()
		var moves={}
		if state.get("phase")=="live":
			modes[state.contest.game]=true
			for i in seats:
				var curve=local_time*0.93+i*2.51
				moves[i]={"dir":Vector2(cos(curve),sin(curve)),"a":true,"b":fposmod(curve,4.0)<0.32}
		super.tick(dt,moves)
		if mode=="client" and group==2:
			var verify=state.get("phase")=="live" and ticks%40==0
			var before=var_to_bytes(state) if verify else PackedByteArray()
			predictor.advance(state,seats,moves,ticks,acknowledged)
			if verify:
				confirmed+=int(acknowledged>0)
				restored=restored and (before==var_to_bytes(state))
				projected+=int(not predictor.preview.is_empty())
		if state.get("phase")=="live" and mode=="client":
			var stamp=str(state.epoch)
			if not frames.has(stamp) or state.arena.t>frames[stamp]:
				frames[stamp]=state.arena.t
				arrivals+=1

var host=Link.new()
var endpoints=[]
var failures=0
var checks=0
var visited={}
var results=0
var previous=-1

func check(ok: bool,why: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func tick() -> void:
	for endpoint in endpoints:
		endpoint.pump(C.TICK)
		if endpoint.error!="":
			check(false,endpoint.error)
			endpoint.error=""
		if endpoint==host:
			continue
		var s=endpoint.state
		if not s.is_empty() and not host.state.is_empty() and s.phase=="live" and s.epoch==host.state.epoch and s.arena.t>0.1:
			endpoint.delay_samples.append((host.state.arena.t-s.arena.t)*1000)
	if host.ticks%6==0:
		OS.delay_usec(140)

func _initialize() -> void:
	var count=4
	var args=OS.get_cmdline_user_args()
	if args.has("eight"):
		count=8
	var couch=8/count
	var pairs=not args.has("solo")
	var port=randi_range(36000,59000)
	if not host.open(8,couch,pairs,C.QUICK,-1,true,port):
		printerr("FAIL could not start host")
		quit(1)
		return
	var invite="127.0.0.1:%d#%s"%[port,host.pin]
	for k in count:
		var ep=host if k==0 else Link.new()
		endpoints.append(ep)
		ep.random.seed=500+k
		if k>0:
			check(ep.join(invite,couch),"dial guest "+str(k))
	for j in 250:tick()
	check(host.participants().size()==8,"all seats ready")
	for ep in endpoints:
		check(ep.connected and ep.lobby==host.lobby,"same lobby")
	if failures>0:
		quit(1)
		return
	host.launch(8723 if pairs else 7272)
	var ticks_run=0
	while ticks_run<73000:
		tick()
		ticks_run+=1
		var s=host.state
		visited[s.phase]=true
		if s.phase in ["result","finish"] and previous!=s.epoch and (s.phase=="finish" or s.duration-s.timer>0.94):
			for j in 47:tick()
			for ep in endpoints:
				var other=ep.state
				check(other.get("epoch")==s.epoch,"phase confirmed")
				check(other.get("accounts")==s.accounts,"wallets identical")
				check(other.get("lots")==s.lots,"deeds identical")
				check(other.get("seats")==s.seats,"awards identical")
				check(other.get("settlement")==s.settlement,"pool and rent identical")
				check(other.get("winner")==s.winner,"same winner")
			if s.phase=="finish":
				break
			previous=s.epoch
			results+=1
		if failures>5:
			break
	check(host.state.phase=="finish","complete match")
	check(results==host.state.played,"every settlement verified")
	var total_lost=0
	var largest=0
	for k in endpoints.size():
		var ep=endpoints[k]
		check(ep.voted>0 and ep.actions>0,"peer decisions")
		check(ep.modes.size()==3,"all games seen")
		if ep.group==2:
			check(ep.confirmed>120,"acknowledged inputs")
			check(ep.restored,"presentation never edits authoritative snapshot")
			check(ep.projected>100,"local inputs replayed")
			check(ep.predictor.preview.is_empty(),"preview cleared at finish")
		total_lost+=ep.dropped
		largest=maxi(largest,ep.limit_bytes)
		if k>0:
			var samples=ep.delay_samples
			samples.sort()
			if not samples.is_empty():
				print("Guest ",k," / ",ep.arrivals," frame updates / median ",snappedf(samples[samples.size()/2],0.1)," ms / p95 ",snappedf(samples[floori(samples.size()*0.95)],0.1)," ms behind host simulation")
				check(samples[floori(samples.size()*0.95)]<=250.0,"p95 view age")
			check(ep.arrivals>2000,"live frames received")
	check(host.rematch(),"can replay")
	for j in 100:tick()
	for ep in endpoints:
		check(ep.state.is_empty() and ep.connected,"lobby reset confirmed")
	for ep in endpoints:ep.stop()
	print("Checks ",checks," / ",count," endpoints / paired ",pairs," / ",results," results / ",total_lost," packets dropped / ",largest," bytes largest real-time update")
	if not failures:
		print("PASS soak")
	quit(int(failures>0))
