extends SceneTree
const Game=preload("res://core/match.gd")
const C=Game.C
const Reel=preload("res://replay/highlights.gd")
const Shelf=preload("res://replay/shelf.gd")
const Clip=Shelf.Clip
const Wire=Clip.Wire
const Call=preload("res://replay/call.gd")
var folder="user://test-reel-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
var absolute=ProjectSettings.globalize_path(folder)
var failed=0
var passed=0
var largest=0
var cuts=[]
var total_frames=0

func expect(ok: bool,label: String) -> bool:
	if ok:passed+=1
	else:
		if failed<10:printerr("FAIL ",label)
		failed+=1
	return ok

func _initialize() -> void:
	for game in 3:
		for variant in 4:
			for mode in 3:play(game,variant,mode)
	if cuts.size()>Shelf.LIMIT:
		damage(cuts[0])
		files()
	cleanup()

func cleanup() -> void:
	var root_dir=absolute.path_join(Shelf.FOLDER)
	if DirAccess.dir_exists_absolute(root_dir):
		for path in DirAccess.get_files_at(root_dir):
			if path.begins_with("replay-"):DirAccess.remove_absolute(root_dir.path_join(path))
		DirAccess.remove_absolute(root_dir)
	if DirAccess.dir_exists_absolute(absolute):DirAccess.remove_absolute(absolute)
	if failed==0:print("PASS kept / ",passed," checks / ",cuts.size()," replays / ",total_frames," frames / max ",largest," bytes")
	else:printerr("Kept failures ",failed)
	quit(1 if failed>0 else 0)

func play(game: int,variant: int,mode: int) -> void:
	var m=Game.new()
	var count=8 if mode!=1 else [2,5,6,8][variant]
	var duo=mode==0 and variant%2==1 or mode==1 and variant==3
	m.start(count,duo,12,794357+game*91+variant*3+mode,[],game if mode==0 else -1,variant%2==1,C.NORMAL,variant>1)
	var s=m.s
	if mode==1:
		m._prepare(game,m._groups(game,variant),true,-1,-1,[],0,1,variant)
		m._brief()
	elif mode==2:
		s.turn=7
		m._contract(4,1,56,false)
		s.contract.game=game
		s.contract.course=variant
		m._duel(variant%2==1)
		m._brief()
	m._stage("live",s.arena.duration)
	var take=Reel.new()
	var step=0
	while s.phase=="live":
		if mode!=1 or step%6==0 and (step<246 or step>360):
			take.record(s,1,[0])
		if step==168:expect(take.mark(0),"mark live play")
		if step==243 and variant==1 and mode==2:
			take.interrupt()
			break
		m.tick(C.TICK,[],{})
		step+=1
	if s.phase=="result":take.record(s,1,[0])
	if not expect(not take.collection.is_empty(),"capture a match"):return
	for cut in take.collection:
		var raw=var_to_bytes(Clip.record(cut))
		largest=maxi(largest,raw.size())
		var restored=Clip.decode(bytes_to_var(raw))
		if not expect(not restored.is_empty(),"reload game %d course %d mode %d manual %s"%[game,variant,mode,str(cut.manual)]):continue
		cuts.append(cut)
		expect(raw.size()<Clip.MAX_BYTES and restored.start==cut.start and restored.end==cut.end,"timing")
		expect(restored.info.seats==cut.info.seats and restored.info.summary==cut.info.summary,"cast and result")
		var a=Reel.new()
		var b=Reel.new()
		a.collection=[cut]
		b.collection=[restored]
		expect(a.play(0) and b.play(0) and a.lens_seats()==b.lens_seats(),"valid subjects")
		expect(a.state.arena.get("rows")==b.state.arena.get("rows") and a.state.arena.get("pads")==b.state.arena.get("pads"),"unchanged layout")
		for k in cut.data.size():
			var at=cut.data[k][0][0]
			expect(a.seek(at) and b.seek(at),"seek")
			expect(Wire.pack(a.state.arena)==Wire.pack(b.state.arena),"identical frame")
			expect(Call.copy(a)==Call.copy(b),"identical callout")
			total_frames+=1

func damage(cut: Dictionary) -> void:
	var r=Clip.record(cut)
	for key in r:
		var missing=r.duplicate()
		missing.erase(key)
		expect(Clip.decode(missing).is_empty(),"missing "+key)
	for key in r.contest:
		if key=="matched":continue
		var missing=r.duplicate(true)
		missing.contest.erase(key)
		expect(Clip.decode(missing).is_empty(),"missing contest "+key)
	for change in [
		func(d):d.faces[1]=d.faces[0],
		func(d):d.faces[0]=C.MAX_PLAYERS,
		func(d):d.duo=1,
		func(d):d.score=INF,
		func(d):d.format=Clip.FORMAT+1,
		func(d):d.summary.winner=42,
		func(d):d.summary.time=NAN,
		func(d):d.summary.name="bad\nname",
		func(d):d.contest.game=-1,
		func(d):d.contest.sides[0][0]=-2,
		func(d):d.contest.seed=-1,
		func(d):d.contest.hosts=[-2],
		func(d):d.moment.i=13,
		func(d):d.moment.j=d.moment.i,
		func(d):d.moment.moment_at=-1.0,
		func(d):d.moment.what="imagined",
		func(d):d.data[3][0][0]=d.data[2][0][0],
		func(d):d.data[4][0][0]+=1.4,
		func(d):d.data[5][1]={"type":"fall","i":-15},
		func(d):d.data[6][0][3]=INF,
		func(d):d.data[-1][0].resize(1),
		func(d):d.data[0]=null,
		func(d):d.data=[]
	]:
		var invalid=r.duplicate(true)
		change.call(invalid)
		expect(Clip.decode(invalid).is_empty(),"incompatible or damaged content")
	var dirty=cut.duplicate(true)
	dirty.info.secret="private-session"
	dirty.info.contest.room="private-session"
	dirty.info.seats[0].name="private-session"
	dirty.data[0][1].token="private-session"
	dirty.info.summary.auth="private-session"
	dirty.moment.address="private-session"
	expect(Clip.record(dirty)==r,"keep only projected metadata")

func files() -> void:
	var store=Shelf.new()
	expect(not store.keep(cuts[0]),"disabled")
	store.setup(folder)
	for i in Shelf.LIMIT:
		expect(store.keep(cuts[i]),"keep "+str(i)+" "+store.failure)
		expect(store.has(cuts[i]),"identity")
	expect(store.keep(cuts[0]),"idempotent")
	expect(not store.keep(cuts[-1]) and store.entries.size()==Shelf.LIMIT,"no silent eviction")
	expect(store.library([cuts[0],cuts[-1]]).size()==Shelf.LIMIT+1,"session plus other saves")
	var next=Shelf.new()
	next.setup(folder)
	if not expect(next.entries.size()==Shelf.LIMIT,"reopen full shelf"):return
	for i in Shelf.LIMIT:
		expect(Clip.record(next.entries[i].clip)==Clip.record(cuts[Shelf.LIMIT-1-i]),"newest first")
	expect(next.forget(next.entries[1].clip) and next.keep(cuts[-1]),"replace only chosen clip")
	expect(not store.forget(cuts[Shelf.LIMIT-2]),"refuse stale removal")
	expect(store.entries[0].clip.data==cuts[-1].data,"new save kept")
	var bad=next._path(0)
	var f=FileAccess.open(bad,FileAccess.READ_WRITE)
	f.seek(0)
	var leading=f.get_8()
	f.seek(0)
	f.store_8(leading^255)
	f.close()
	next.setup(folder)
	expect(next.entries.size()==Shelf.LIMIT-1 and next.broken.has(0),"one unreadable file isolated")
	expect(not next.keep(cuts[-2]),"damaged file preserved")
	f=FileAccess.open(bad,FileAccess.WRITE)
	f.store_buffer(PackedByteArray([0,1,2]))
	f.close()
	expect(Shelf._read(bad).is_empty(),"truncated file")
	f=FileAccess.open(bad,FileAccess.WRITE)
	f.resize(Clip.MAX_BYTES+40)
	f.close()
	expect(Shelf._read(bad).is_empty(),"oversized file")
	DirAccess.remove_absolute(bad)
	for e in next.entries.duplicate():
		expect(next.forget(e.clip),"explicit removal")
	expect(DirAccess.get_files_at(next.folder).is_empty(),"no files left behind")
