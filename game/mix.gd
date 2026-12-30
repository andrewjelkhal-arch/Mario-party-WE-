extends Node
## The local mix chooses from nine instrumental tracks. Return to the current
## city groove after each contest and start each action track on a downbeat.
const B=preload("res://core/bank.gd")
const Mine=preload("res://arenas/mine.gd")
const MUSIC=["opening.mp3","rooftop.mp3","mine.mp3","ride.mp3","dusk.ogg","night.ogg",
	"ring.ogg","paydirt.ogg","express.ogg"]
const CITY=[0,4,5]
const SPORTS=[1,2,3]
const ALTERNATES=[6,7,8]
const VOICES=14
var tracks=[]
var gains=[]
var fx=[]
var sounds={}
var levels=[]
var selected=-1
var gain_music=0.0
var gain_sfx=0.0
var fx_scale=1.0
var duck=0.0
var paused=false
var hold_voice=false
var rng=RandomNumberGenerator.new()
var next_voice=0
var last_sound={}
var export_time=-1.0
var last_tick=0
var last_event=-1.0
var previous={}
var drive: AudioStreamPlayer
var booth
var motor=0.0
var speed=0.0

func _ready() -> void:
	booth=preload("res://booth.gd").new()
	add_child(booth)
	rng.seed=530427
	if AudioServer.get_bus_effect_count(0)==0:
		var ceiling=AudioEffectHardLimiter.new()
		ceiling.ceiling_db=-1.0
		AudioServer.add_bus_effect(0,ceiling)
	for key in MUSIC:
		var p=AudioStreamPlayer.new()
		p.stream=load("res://assets/audio/"+key)
		p.stream.loop=true
		p.volume_db=-80
		add_child(p)
		tracks.append(p)
		gains.append(0.0)
	for key in ["dice","clash","coins","victory","crystal","pass","cheer"]:
		sounds[key]=load("res://assets/audio/"+key+".wav")
	for key in ["tap","select","slam","chip","start","buzz","boom","nitro","fire","brake","engine","tumble","paper"]:
		sounds[key]=_noise(key)
	for i in VOICES:
		var p=AudioStreamPlayer.new()
		add_child(p)
		fx.append(p)
		levels.append(0.0)
	drive=AudioStreamPlayer.new()
	drive.stream=sounds.engine
	drive.volume_db=-80
	add_child(drive)

# Non-musical transient and motor models. Filtered noise supplies the grit.
func _noise(key: String) -> AudioStreamWAV:
	var wav=AudioStreamWAV.new()
	var hz=24000
	var duration={"tap":0.046,"select":0.115,"slam":0.16,"chip":0.15,
		"start":0.27,"buzz":0.14,"boom":0.61,"nitro":0.34,"tumble":0.519,
		"fire":0.12,"brake":0.275,"engine":0.5,"paper":0.312}[key]
	var n=roundi(duration*hz)
	var pcm=PackedByteArray()
	pcm.resize(n*2)
	var l=0.0
	var mid=0.0
	var cycle=0.0
	for j in n:
		var x=j/float(n)
		var v=rng.randf_range(-1.0,1.0)
		l=lerpf(l,v,0.048)
		mid=lerpf(mid,v,0.38)
		var dry=0.0
		var time=j/float(hz)
		match key:
			"tap": dry=(mid*0.9+sin(time*11042.0)*0.31)*exp(-x*6)
			"select": dry=(l*2.6+sin(time*7402.0)*0.36+mid*0.31)*exp(-x*5.3)
			"slam": dry=(l*2.8+sin(time*592.0)*0.51)*exp(-x*4.6)
			"chip": dry=(mid*1.23+v*0.09+sin(time*17023.0)*0.14)*exp(-x*4.2)
			"start": dry=(sin(time*5410.0)*0.49+mid*0.12)*exp(-x*2.4)
			"buzz": dry=(tanh(3.0*sin(time*879.0))*0.46+l)*exp(-x*3.5)
			"boom": dry=(l*3.1+mid*exp(-x*16)*1.3+0.48*sin(time*(447.0-x*190.0)))*exp(-x*4.1)
			"nitro": dry=(mid*0.093+l*1.25+0.106*sin(time*(370.0+1300.0*x)))*sin(sqrt(x)*PI)
			"paper":
				# Dry paper brush, two bending creases, then the bundle lands.
				var flutter=pow(0.5+0.5*sin(x*64.0+cos(x*13.0)),2)
				var brush=(mid-l)*sin(PI*sqrt(x))*(0.47+0.48*flutter)
				var folds=exp(-absf(x-0.17)*65.0)+exp(-absf(x-0.38)*43.0)
				dry=brush+folds*(v*0.26+mid*0.66)+l*2.57*exp(-absf(x-0.68)*20.0)
			"tumble":
				# A quick slide whistle and air, with a falling pitch envelope.
				cycle+=TAU*(1017.0*exp(-2.12*x)+164.0+31.0*sin(x*13.0))/hz
				dry=(0.25*sin(cycle)+0.07*sin(cycle*2)+l*0.55)*sin(PI*sqrt(x))
			"fire": dry=(sin(time*4600.0*(1.0-x*0.49))*0.6+mid)*exp(-x*4.6)
			"brake": dry=(mid*0.66+0.36*sin(time*(8164.0+sin(time*42.0)*57.0)))*sin(PI*x)
			"engine":
				cycle=x*TAU*38
				dry=(sin(cycle)+0.31*sin(2*cycle+0.2)+l*2.0+0.18*sin(cycle*5))*0.58
		if key!="engine":
			dry*=minf(1.0,time*650.0)*minf(1.0,(1.0-x)*12.0)
		else:
			dry*=minf(1.0,time*160.0)*minf(1.0,(1.0-x)*83.0)
		pcm.encode_s16(j*2,roundi(tanh(dry)*28500))
	wav.data=pcm
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=hz
	if key=="engine":
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=n
	return wav

static func db(linear: float) -> float:
	return linear_to_db(maxf(0.00001,linear))

func settings(prefs: Dictionary) -> void:
	booth.settings(prefs)
	gain_music=pow(prefs.music*0.01,1.4)*0.76
	gain_sfx=pow(prefs.fx*0.01,1.4)*0.81
	for k in fx.size():
		fx[k].volume_db=db(levels[k]*gain_sfx*fx_scale)

func song(track: int) -> void:
	if track==selected:
		return
	selected=track
	if track<0:
		return
	var p=tracks[track]
	if p.stream_paused and track in CITY:
		p.stream_paused=false
	else:
		p.stream_paused=false
		p.play()

func play(key: String,level: float=0.65,pitch: float=1.0,interval: float=0.045) -> void:
	var now=Time.get_ticks_msec()*0.001 if export_time<0 else export_time
	if gain_sfx==0 or now-last_sound.get(key,-100.0)<interval:
		return
	last_sound[key]=now
	var k=next_voice
	next_voice=(k+1)%fx.size()
	var p=fx[k]
	p.stop()
	p.stream=sounds[key]
	levels[k]=level
	p.volume_db=db(level*gain_sfx*fx_scale)
	p.pitch_scale=pitch
	p.play()
	if key=="victory":
		duck=3.9

static func theme(s: Dictionary) -> int:
	if s.is_empty() or s.phase=="finish":return CITY[0]
	if s.phase in ["brief","countdown","live","result"]:
		var themes=ALTERNATES if s.contest.get("special",false) else SPORTS
		return themes[s.contest.game]
	if s.get("lesson",false) or s.get("practice",-1)>=0:return CITY[0]
	var shift=(s.round-1)*CITY.size()/s.rounds
	return CITY[clampi(shift,0,CITY.size()-1)]

func cue(s: Dictionary,returning: bool=false,local:Array=[]) -> void:
	if returning or s.has("drill"):booth.clear()
	else:booth.cue(s,local)
	last_tick=0
	last_event=-1.0
	previous.clear()
	speed=0.0
	song(theme(s))
	if s.is_empty() or returning:return
	if s.has("drill"):
		if s.phase=="live":play("start",0.39,1.19)
		else:
			match s.drill.state:
				"pass":play("crystal",0.62,1.34)
				"miss":play("tap",0.42,0.77)
				"done":play("victory",0.65)
				_:play("select")
		return
	match s.phase:
		"move":
			play("dice",0.81)
			if s.get("built",-1)>=0:play("coins",0.51,1.15)
		"notice":
			if s.notice_key in ["cash","deed"]:
				play("coins")
			elif s.notice_key=="card":
				play("paper",0.90)
			elif s.notice_key=="market":
				play("dice",0.83,1.09)
			elif s.notice_key=="audit":
				play("buzz")
			else:
				play("slam")
		"sale":play("slam",0.72,1.26)
		"hammer":
			play("slam",0.84,0.72)
			if s.sale.winner>=0: play("coins",0.58)
		"rent","owner":play("slam",0.82,0.84)
		"brief":play("nitro",0.43,0.91)
		"live":play("start",0.69,1.27)
		"result":play("coins",0.71,1.0)
		"finish":
			play("victory",0.78)
			if s.get("practice",-1)<0:play("cheer",0.32,1.0,3.0)

# Time pressure belongs only to seats that can still act. Use a quiet
# wooden click, distinct from the three loud arena starting signals.
static func waiting(s: Dictionary,local: Array) -> bool:
	if s.get("lesson",false) or s.duration<4.0:return false
	if s.phase in ["roll","buy","upgrade","rent","owner"]:return s.actor in local
	for seat in local:
		if s.phase=="bet" and B.bet_of(s,seat).is_empty():return true
		if s.phase=="market" and not s.market.picks.has(seat):return true
		if s.phase=="sale" and seat in s.sale.bidders and seat not in s.sale.ready:return true
	return false

func rewind(a: Dictionary) -> void:
	last_event=a.event.get("t",-1.0)
	previous.clear()
	if a.game==1:
		previous.alarm=a.alarm
		previous.closing=Mine.closing(a)
		for i in a.actors:previous[i]=a.actors[i].hits
	speed=0.0
	motor=0.0
	for voice in fx:voice.stop()

static func involved(a: Dictionary,e: Dictionary,local: Array) -> bool:
	if e.i in local:return true
	var j=e.get("j",-1)
	if a.game!=2:return j in local or e.get("blocked",-1) in local
	# The crash packet names an attacking CAR. Either member of the car
	# that fired, or the crew taking the hit, should hear a close impact.
	var victim=a.actors[e.i].side
	for i in local:
		if a.actors.has(i) and a.actors[i].side in [victim,j]:return true
	return false

func game(s: Dictionary,local: Array,remaining: float=-1.0) -> void:
	if s.phase in ["roll","buy","upgrade","rent","owner","bet","market","sale"]:
		var tick=ceili(remaining if remaining>=0 else s.timer)
		if tick>0 and tick<=3 and tick!=last_tick:
			last_tick=tick
			if waiting(s,local):play("tap",0.37,0.71 if tick>1 else 0.96)
		return
	if s.phase=="result" and not s.contest.finale and last_tick==0:
		var elapsed=s.duration-s.timer
		if elapsed>=0.24:
			last_tick=1
			if elapsed<0.50:
				play("slam",0.49,1.22)
		return
	if s.phase=="countdown":
		if last_tick!=ceili(s.timer):
			last_tick=ceili(s.timer)
			play("start",0.55)
		return
	if s.phase!="live":
		return
	if not s.has("drill"):booth.action(s)
	if s.contest.proxy in local:
		local=local.duplicate()
		local.erase(s.contest.proxy)
	var a=s.arena
	var e=a.event
	# The first frame after a reconnect or replay seek can carry an old hit.
	if not e.is_empty() and e.t>last_event and a.t-e.t<0.28:
		last_event=e.t
		var volume=1.0 if involved(a,e,local) else 0.47
		match e.type:
			"hit":play("clash",0.76*volume,rng.randf_range(0.9,1.2),0.14)
			"counter":play("clash",0.92*volume,1.35)
			"vault":play("slam",0.86*volume,0.72,0.25)
			"brace":play("clash",0.80*volume,1.42,0.25)
			"fall":
				play("tumble",0.48*volume,rng.randf_range(0.86,1.24),0.41)
				if e.get("j",-1) in local:play("cheer",0.31,1.01,5.0)
			"wave":play("boom",0.43,0.94,0.25)
			"rescue":play("nitro",0.53,1.73,0.25)
			"collapse":play("boom",0.90*volume,0.94)
			"smash":play("clash",0.57*volume,1.24)
			"crash":play("boom",0.53*volume,1.28,0.23)
	if a.game==0 and a.get("special",false):
		for i in local:
			if not a.actors.has(i) or i==s.contest.proxy:continue
			var score=a.actors[i].score
			if score>previous.get(i,score):play("crystal",0.35,0.70,0.88)
			previous[i]=score
	elif a.game==1:
		var miners=local.filter(func(i):return i in a.actors and i!=s.contest.proxy)
		if miners.is_empty():
			miners=s.contest.roster.slice(0,1)
		for i in miners:
			var actor=a.actors[i]
			if actor.hits!=previous.get(i,0) and a.t-actor.last_hit<0.26:
				previous[i]=actor.hits
				if actor.boom>0.12:
					play("boom",0.9)
				else:
					play("chip",0.42,rng.randf_range(0.77,1.18))
				if actor.crate>0.44:play("coins",0.47,1.27)
				if a.get("special",false) and actor.shine>Mine.SHINE_TIME-0.22:
					play("crystal",0.78,1.13,0.26)
		if not previous.get("closing",false) and Mine.closing(a):
			if previous.has("alarm"):play("crystal",0.59,0.87,0.27)
			previous.closing=true
		if a.alarm!=previous.get("alarm",-2):
			previous.alarm=a.alarm
			if a.alarm>=0 and miners.any(func(i):return Mine.threatened(a,a.actors[i])):
				play("buzz",0.47,1.58)
	elif a.game==2:
		speed=0.21
		for car in a.cars:
			if car.driver not in local and car.gunner not in local:
				continue
			speed=maxf(speed,car.v.length()/11.0)
			var old=previous.get(car.side,car if a.t>0.28 else {"cd":0.0,"gcd":0.0,"wave":0.0})
			if car.cd>old.cd:
				play("nitro",0.32)
			if car.gcd>old.gcd:
				play("fire",0.27,rng.randf_range(0.8,1.15))
			if car.wave>old.wave:
				play("boom",0.51,1.97)
			if a.get("special",false) and car.next_gate>old.get("gate",car.next_gate):
				if car.gate_flash>0.42:play("pass",0.73,1.0,0.16)
				elif car.gate_flash< -0.42:play("brake",0.26,0.77,0.16)
			previous[car.side]={"cd":car.cd,"wave":car.wave,"gcd":car.gcd,"gate":car.next_gate}

func _process(dt: float) -> void:
	# Local pause freezes both the line and its text. Online clocks run
	# behind menus, so a dated announcement expires there as usual.
	if booth.stream_paused!=hold_voice:booth.stream_paused=hold_voice
	booth.advance(dt,hold_voice)
	var speaking=booth.speech_left>0.0
	duck=maxf(0.0,duck-dt)
	var music_scale=(0.13 if duck>0.0 else 1.0)*(0.38 if paused else 1.0)
	if speaking:
		music_scale*=0.53
	var quieter=move_toward(fx_scale,0.45 if speaking else 1.0,dt*(24.0 if speaking else 2.75))
	if quieter!=fx_scale:
		fx_scale=quieter
		for i in fx.size():
			fx[i].volume_db=db(levels[i]*gain_sfx*fx_scale)
	for i in tracks.size():
		var p=tracks[i]
		# Make room for the first consonant before a short call has
		# finished. Keep the gentler rise and crossfade for everything else.
		var fade_rate=7.0 if speaking and i==selected and gains[i]>music_scale else 2.2
		gains[i]=move_toward(gains[i],music_scale if i==selected else 0.0,dt*fade_rate)
		p.volume_db=db(gain_music*gains[i])
		if gains[i]==0.0 and selected!=i and p.playing:
			if i in CITY:
				p.stream_paused=true
			else:
				p.stop()
	motor=move_toward(motor,speed if not paused else 0.0,dt*3.6)
	drive.volume_db=db(gain_sfx*motor*0.145*fx_scale)
	drive.pitch_scale=0.58+motor*0.94
	if motor>0.0 and not drive.playing:
		drive.play()
	elif motor==0.0 and drive.playing:
		drive.stop()

func quiet() -> void:
	set_process(false)
	booth.clear()
	for p in tracks+fx+[drive,booth]:
		p.stream_paused=false
		p.stop()
		p.stream=null

## Fixed-rate scene tests and stalled graphics can advance a whole timer
## while the mixer has not run once. Let the audio server retire the active
## streams before removing their players. Bound this wait on silent devices.
func drain() -> void:
	quiet()
	var start=Time.get_ticks_usec()
	var last_mix=start
	var cycles=0
	while true:
		await get_tree().process_frame
		var now=Time.get_ticks_usec()
		var latest=now-roundi(AudioServer.get_time_since_last_mix()*1000000.0)
		if latest-last_mix>500:
			cycles+=1
			last_mix=latest
		if now-start>=480000 or (cycles>=5 and now-start>=120000):return
