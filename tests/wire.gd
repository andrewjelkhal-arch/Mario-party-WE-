extends SceneTree
## Inspect actual compressed payloads before selecting a network strategy.
const Wire=preload("res://network/wire.gd")
const C=preload("res://core/config.gd")
const Match=preload("res://core/match.gd")

var rejected=0

func _initialize() -> void:
	corrupted()
	var checked=0
	for series in 12:
		var g=series%3
		var m=Match.new()
		m.start(8,false,12,43532,[],g,series%6>=3,C.NORMAL,series>=6)
		var s=m.s
		m._stage("live",s.arena.duration)
		var baseline=s.arena.duplicate(true)
		var sizes=[]
		var raw_sizes=[]
		var start=Time.get_ticks_usec()
		var micros=0
		for j in 1800:
			m.tick(C.TICK,[],{})
			if s.phase!="live":
				break
			if j%3>0:
				continue
			var before=Time.get_ticks_usec()
			var buf=var_to_bytes(["frame",1,s.epoch,j,s.timer,Wire.pack(s.arena)])
			raw_sizes.append(buf.size())
			sizes.append(buf.compress(FileAccess.COMPRESSION_ZSTD).size()+4)
			micros+=Time.get_ticks_usec()-before
			# Recreate from only the initial layout and one random-access update.
			assert(sizes.back()<=1200)
			var copy=baseline.duplicate(true)
			var msg=bytes_to_var(buf)
			assert(Wire.unpack(copy,msg[5]))
			assert(is_equal_approx(copy.t,s.arena.t))
			for i in s.seats.size():
				var source=s.arena.actors[i]
				var target=copy.actors[i]
				if g==1:
					assert(target.gold==source.gold and is_equal_approx(target.shine,source.shine))
					assert(is_equal_approx(target.z,source.z) and target.hp==source.hp and target.lane==source.lane)
				else:
					assert(target.p.is_equal_approx(source.p))
				assert(target.score==source.score)
				if g==2:
					assert(copy.cars[i].stamps==s.arena.cars[i].stamps and copy.cars[i].next_gate==s.arena.cars[i].next_gate)
					assert(is_equal_approx(copy.cars[i].dist,s.arena.cars[i].dist))
					assert(copy.cars[i].driver==s.arena.cars[i].driver and copy.shots.size()==s.arena.shots.size())
			if g==2 and s.arena.twist:
				for index in copy.props.size():
					assert(copy.props[index].p.distance_to(s.arena.props[index].p)<0.001)
			checked+=1
		sizes.sort()
		print(C.course(g,s.arena.twist,s.arena.special,C.TITLES[g])," bytes raw ",raw_sizes.max()," max ",sizes.max()," p95 ",sizes[floori(sizes.size()*0.95)]," p50 ",sizes[sizes.size()/2]," mean packet µs ",microseconds(micros,sizes.size())," mean tick µs ",microseconds(Time.get_ticks_usec()-start,sizes.size()*3))
	print("PASS wire ",checked," random-access frames / ",rejected," invalid updates rejected intact")
	quit()

func microseconds(elapsed: int,n: int) -> float:
	return snappedf(elapsed/float(n),0.01)

func expect_unchanged(a: Dictionary, data: PackedFloat32Array, event: Dictionary) -> void:
	var before=var_to_bytes(a)
	assert(not Wire.unpack(a,[data,event]))
	assert(before==var_to_bytes(a))
	rejected+=1

func corrupted() -> void:
	for g in 3:
		var m=Match.new()
		m.start(8,true,12,66333,[],g,true,C.NORMAL,true)
		var a=m.s.arena
		var clean=Wire.pack(a)[0]
		clean[0]=0.5
		var alterations=[[0,-0.1],[0,a.duration+1],[1,INF],[2,NAN],[-1,-INF]]
		var event={"i":1,"t":0.25,"type":["counter","dig","crash"][g]}
		if g!=1:
			event.p=Vector2.ONE
			event.j=0
		match g:
			0:
				var last=clean.size()-Wire.ROOF_SCALAR.size()
				var hit=last+Wire.ROOF_SCALAR.find("hit_by")
				alterations.append_array([[1,0.0],[1,900],[hit,-2],[hit,8],[hit,1.5]])
			1:
				var last=clean.size()-3-Wire.MINE_SCALAR.size()
				var rock=last+Wire.MINE_SCALAR.find("rock")
				alterations.append_array([[1,0.9],[1,3],[last,100],[last+1,7],[last+2,-1],[last+2,0.3],
					[rock,-2],[rock,a.rows.size()/3],[last+Wire.MINE_SCALAR.find("blasts"),-1],[-1,9]])
			2:
				var points=2+Wire.RACE_VECTOR.size()*2+Wire.RACE_SCALAR.find("stamps")
				var hand=2+Wire.RACE_VECTOR.size()*2+Wire.RACE_SCALAR.size()
				alterations.append_array([[0,a.duration/2.0],[1,1],[hand,1],[hand,3],[hand+1,0.7],[hand+2,-2]])
				alterations.append_array([[1,2],[1,0.1],[points,1],[points+1,-1],[-2,-1],[-2,0.3],[-2,a.cars.size()],[-1,22.0]])
				clean.append_array(PackedFloat32Array([1,2,2,1,0,0.6]))
		assert(Wire.unpack(a.duplicate(true),[clean,event]))
		for change in alterations:
			var bad=clean.duplicate()
			bad[change[0]]=change[1]
			expect_unchanged(a,bad,event)
		expect_unchanged(a,clean.slice(0,-1),event)
		for issue in [{"i":-1},{"i":0.78},{"i":8},{"j":8},{"j":{}},{"t":NAN},{"t":1.2},{"t":-1},{"type":"oops"}]:
			var bad=event.duplicate()
			bad.merge(issue,true)
			expect_unchanged(a,clean,bad)
		if g!=1:
			event.p=Vector2(INF,0)
			expect_unchanged(a,clean,event)
