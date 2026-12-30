extends AudioStreamPlayer
## The booth interprets public game events on this device. No connection or
## generative service is used. Only an allowlisted key can select a recording.
const B=preload("res://core/bank.gd")
const C=preload("res://core/config.gd")
const Ledger=preload("res://core/ledger.gd")
const Ride=preload("res://arenas/ride.gd")
const SPECIAL=["ring","paydirt","express"]
const SPORT=["roof","mine","ride"]
# dB per recording, measured after import at voice 100. Keep room for
# short consonant peaks and let the user's fader control the whole booth.
const TRIM_DB={
	"audit":1.4,"bell":-0.6,"bid":-1.8,"cost":0.6,"crash":1.1,
	"crew":-0.7,"cut":0.6,"escaped":-1.2,"express":1.3,"fine":4.9,
	"grant":1.2,"last":-1.2,"legal":0.6,"merger":-0.6,"mine":-1.2,
	"permit":0.6,"rentfree":1.0,"rig":-1.2,"risk":1.2,"swap":-0.7,
	"temp":3.0}
const COPY={
	"welcome":"Welcome to Bullion Bay!",
	"rent":"Rent's due!",
	"fight":"Pay up, or fight!",
	"duel":"Double or nothing!",
	"rig":"The fix is in!",
	"fine":"Well, it's technically legal.",
	"cut":"The house takes a cut.",
	"temp":"That temp gets no benefits.",
	"roof":"Hostile takeover!",
	"mine":"Gem Rush!",
	"ride":"Two Seater!",
	"swap":"Roles reversed!",
	"crew":"New driver, new gunner!",
	"ring":"Market share!",
	"paydirt":"Pay dirt!",
	"express":"Express lane!",
	"bid":"Any bids?",
	"sold":"Sold to the highest bidder!",
	"pass":"No takers!",
	"tie":"It's a dead heat!",
	"photo":"What a finish!",
	"grant":"Renovations on the house!",
	"crash":"So much for that stock tip.",
	"permit":"We've got a permit!",
	"first":"Your very first property!",
	"blame":"Great teamwork, folks.",
	"chute":"Nice parachute!",
	"rentfree":"Rent free!",
	"escaped":"You got away with it!",
	"doubled":"Double the rent!",
	"cost":"That's gonna cost you.",
	"market":"The market's open!",
	"district":"There goes the neighborhood.",
	"bailout":"Bailout!",
	"audit":"Oh, it's an audit.",
	"merger":"Hostile merger!",
	"last":"Final round!",
	"bell":"And that's the closing bell!",
	"legal":"Read the fine print.",
	"risk":"Risk management, folks."
}
var clips={}
var clock=0.0
var last=-100.0
var heard={}
var rotation={}
var key=""
var subtitle=""
var remaining=0.0
# Captions have a minimum reading time. Only a line that actually
# started playing should lower the rest of the mix.
var speech_left=0.0
var audible=true
var voice_db=0.0
var subtitles=false
var swap=false
var rescue=false
var replay=false
var count=0

func _ready() -> void:
	for tag in COPY:
		clips[tag]=load("res://assets/announcer/"+tag+".wav")

func settings(prefs: Dictionary) -> void:
	var amount=prefs.get("voice",0)
	audible=amount>0
	subtitles=prefs.get("subtitles",false)
	voice_db=linear_to_db(maxf(0.0001,0.85*pow(amount/100.0,1.22)))
	_apply_level()
	if not audible:
		stop()
		speech_left=0.0
	subtitle=COPY.get(key,"") if subtitles and remaining>0.0 else ""

func _apply_level() -> void:
	volume_db=voice_db+TRIM_DB.get(key,0.0) if audible else -80.0

func clear() -> void:
	stop()
	key=""
	subtitle=""
	remaining=0
	speech_left=0.0
	swap=false
	rescue=false

func reset() -> void:
	clear()
	clock=0.0
	last=-100.0
	heard={}
	rotation={}
	count=0
	replay=false

func advance(dt: float,paused: bool) -> void:
	if paused:
		return
	clock+=dt
	remaining=maxf(0.0,remaining-dt)
	speech_left=maxf(0.0,speech_left-dt)
	if remaining==0.0:
		subtitle=""

func say(tag: String,gap: float=15.0,repeat: float=110.0) -> bool:
	if replay or not clips.has(tag) or clock-last<gap or clock-heard.get(tag,-1000.0)<repeat:
		return false
	if not audible and not subtitles:
		return false
	last=clock
	heard[tag]=clock
	count+=1
	key=tag
	subtitle=COPY[tag] if subtitles else ""
	stream=clips[tag]
	_apply_level()
	remaining=maxf(1.72,stream.get_length()+0.29)
	speech_left=stream.get_length()+0.15 if audible else 0.0
	if audible:
		play()
	return true

func cycle(tags: Array,gap: float) -> void:
	var family=tags[0]
	var index=rotation.get(family,0)
	if say(tags[index],gap,58.0):
		rotation[family]=(index+1)%tags.size()

func cue(s: Dictionary,local:Array=[]) -> void:
	if s.is_empty():
		reset()
		return
	if replay:
		return
	if B.completed(s):
		say("district",4.0)
		return
	var deed=B.acquisition(s)
	if deed>=0:
		var owner=s.lots[deed].owner
		if local.any(func(i):return B.same(s,owner,i)) and B.portfolio(s,owner).size()==1:
			if say("first",3.0,240.0):return
	match s.phase:
		"roll":
			if s.number==0 and not s.get("lesson",false):
				if s.round==1:
					say("welcome")
				elif s.round==s.rounds:
					say("last",4)
			if not s.get("projects",[]).is_empty() and s.turn in local:
				say("permit",17.0,185.0)
		"sale":
			if s.sale.bidders.any(func(i):return i in local and i not in s.sale.ready):
				say("bid",13.0,105.0)
		"hammer":
			say("sold" if s.sale.winner>=0 else "pass",3.2)
		"rent":
			if s.contract.featured:
				cycle(["rent","fight"],28.0)
		"owner":
			if s.contract.sponsored:
				say("duel",6)
		"bet":
			if not s.contest.finale:
				if s.contest.rig>=0:
					cycle(["rig","fine","legal"],2.7)
				else:
					cycle(["cut","temp","risk"],2.7)
		"market":
			say("market")
		"notice":
			if s.title=="Tax audit":
				say("audit",21.0)
			elif s.title=="Too small to fail":
				say("bailout",21.0)
			elif s.get("notice_key")=="card":
				var line=Ledger.latest(s)
				if line.is_empty() or line[Ledger.Field.KIND]!=Ledger.Kind.EVENT:return
				# A scuttled merger and a sold permit give cash instead.
				var changed_lot=line[Ledger.Field.LOT]>=0
				match line[Ledger.Field.TAG]:
					0:say("crash",18.0)
					5:
						if changed_lot:say("merger",21.0)
					7:
						if changed_lot:say("grant",17.0)
					9:say("blame",17.0)
		"brief":
			swap=false
			rescue=false
			if s.contest.finale:
				var titles=SPECIAL if s.contest.get("special",false) else SPORT
				say(titles[s.contest.game],13.0,225.0)
		"result":
			if s.settlement.get("tie",false):
				say("tie",3.3,72.0)
				return
			if s.contest.finale and s.contest.game==2 and not s.contest.get("special",false):
				var sides=s.settlement.stats.sides
				if absf(s.arena.cars[sides[0]].dist-s.arena.cars[sides[1]].dist)<Ride.PHOTO_GAP:
					say("photo",3.3,72.0)
			if not s.contest.finale and s.practice<0:
				if s.settlement.deals[0].saved>0:
					cycle(["rentfree","escaped"],4.5)
				else:
					cycle(["doubled","cost"],4.5)
		"finish":
			if s.practice<0 and not s.get("lesson",false):
				say("bell",3.0)

func action(s: Dictionary) -> void:
	if replay or s.phase!="live":
		return
	var a=s.arena
	if a.game==2 and not swap and a.swap and s.contest.sides[0].size()==2:
		swap=true
		if a.t<a.duration*0.5+0.78:
			var turn=rotation.get("swap",0)
			if say(["swap","crew"][turn],2.0,0.0):
				rotation.swap=1-turn
	if a.game==0 and s.contest.rig>=0 and not rescue:
		if a.actors[s.contest.rig].rescue>0.0:
			rescue=true
			say("chute",5.0,154.0)
