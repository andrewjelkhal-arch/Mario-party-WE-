extends AudioStreamPlayer
## The booth interprets public game events on this device. No connection or
## generative service is used. Only an allowlisted key can select a recording.
const B=preload("res://core/bank.gd")
const C=preload("res://core/config.gd")
const SPORT=["roof","mine","ride"]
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
	"swap":"Swap seats!",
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
var audible=true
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
	volume_db=linear_to_db(maxf(0.0001,0.85*pow(amount/100.0,1.22)))
	if not audible:
		stop()
	if not subtitles:
		subtitle=""

func clear() -> void:
	stop()
	key=""
	subtitle=""
	remaining=0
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
	remaining=maxf(1.72,stream.get_length()+0.29)
	if audible:
		play()
	return true

func cycle(tags: Array,gap: float) -> void:
	var family=tags[0]
	var index=rotation.get(family,0)
	if say(tags[index],gap,58.0):
		rotation[family]=(index+1)%tags.size()

func cue(s: Dictionary) -> void:
	if s.is_empty():
		reset()
		return
	if replay:
		return
	match s.phase:
		"roll":
			if s.number==0 and not s.get("lesson",false):
				if s.round==1:
					say("welcome")
				elif s.round==s.rounds:
					say("last",4)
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
			if s.title=="Deed secured" and B.set_owned(s,s.seats[s.turn].pos):
				say("district",4.0)
			elif s.title=="Tax audit":
				say("audit",21.0)
			elif s.title=="Too small to fail":
				say("bailout",21.0)
			elif s.title==C.EVENTS[5]:
				say("merger",21.0)
		"brief":
			swap=false
			rescue=false
			if s.contest.finale:
				say(SPORT[s.contest.game],13.0,225.0)
		"result":
			if not s.contest.finale and s.practice<0:
				if s.settlement.get("tie",false): return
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
			say("swap",2.0,0.0)
	if a.game==0 and s.contest.rig>=0 and not rescue:
		if a.actors[s.contest.rig].rescue>0.0:
			rescue=true
			say("chute",5.0,154.0)
