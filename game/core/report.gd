extends RefCounted
## A device-local observation of one hosted board match. Saving is explicit.
## Keep invitations, IPs, input, chat, player identities and seeds out.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const FOLDER="user://playtests"
const SCHEMA="bullion-bay.match.v1"
const ARCHIVE_LIMIT=5
const COUNTS=["seats","human_seats","rounds","human_min","seat_interruptions","lineup_changes",
	"auctions","sold","shared_wins","cut","rig","duels","queued","matched","calls","correct",
	"orders","betrayals","rent_saved","rent_paid","fees","first_duel_round","first_duel_s",
	"wall_s","active_s","pause_s","longest_gap_s","human_finish"]
const FLAGS=["automated","duo","online","fast_bots","extra_time"]
const PHASES=["roll","buy","rent","owner","upgrade","bet","market","sale","hammer",
	"move","notice","brief","countdown","live","result"]
const Press=preload("res://core/press.gd")
var id=-1
var start=-1.0
var closed=false
var path=""
var last=-1
var begin=0.0
var gap=[]
var best=0.0
var opened_at=-1.0
var paused=0.0
var last_phase=""
var last_round=-1
var book={}
var observed=[]
var elapsed=0.0
var active=0.0
var roster_version=-1
var spectator_window=""
var replies=-1
var clock_override=-1.0

# The authority sees accepted choices before they become indistinguishable
# from timeouts on the public board. Keep only bounded sets of seat numbers
# in memory, reset on launch, and export counts without per-player histories.
class Participation:
	var responses={}
	var offers={}
	var owners={}
	var decisions={}
	var players={}
	var rig=0
	var cut=0

	func opportunity(s: Dictionary,people: Array) -> void:
		if s.get("phase")=="owner" and s.actor in people:
			offers[s.epoch]=true
			owners[s.actor]=true
		elif s.get("phase")=="live" and not s.contest.finale:
			for i in people:
				if i!=s.contest.proxy and i in s.contest.roster:players[i]=true

	func accepted(i: int,epoch: int,cmd: String) -> void:
		# Auto-roll uses the normal roll command. Only explicit choices
		# beyond rolling establish that a seat answered a prompt.
		if cmd!="roll":responses[i]=true
		if cmd in ["cut","rig"]:
			offers[epoch]=true
			owners[i]=true
			decisions[i]=true
			cut+=int(cmd=="cut")
			rig+=int(cmd=="rig")

	func totals() -> Dictionary:
		return {"responded":responses.size(),"offered":owners.size(),"decided":decisions.size(),
			"played":players.size(),"offers":offers.size(),"cut":cut,"rig":rig}

static func participation(data,report: Dictionary) -> Dictionary:
	if not data is Dictionary:return {}
	var counts={}
	for key in ["responded","offered","decided","played","offers","cut","rig"]:
		var limit=report.duels if key in ["offers","cut","rig"] else report.seats
		if not data.get(key) is int or data[key]<0 or data[key]>limit:return {}
		counts[key]=data[key]
	var made=counts.cut+counts.rig
	if counts.offered>counts.offers or counts.decided>mini(counts.offered,counts.responded):return {}
	if made>counts.offers or counts.decided>made or counts.cut>report.cut or counts.rig>report.rig:return {}
	if (counts.offers==0)!=(counts.offered==0) or (made==0)!=(counts.decided==0):return {}
	return counts

func now() -> float:
	return clock_override if clock_override>=0 else Time.get_ticks_msec()*0.001

func watch_pause(value: bool) -> void:
	if closed or start<0.0:
		return
	if value and opened_at<0.0:
		opened_at=now()
	elif not value and opened_at>=0.0:
		paused+=maxf(0,now()-opened_at)
		opened_at=-1.0

static func clock(seconds: float) -> String:
	return "%d:%02d"%[floori(seconds/60),floori(seconds)%60]

func _begin(room,test: bool) -> void:
	id=room.game_number
	start=now()
	path=""
	last=-1
	closed=false
	opened_at=-1.0
	paused=0.0
	best=0.0
	begin=0.0
	last_round=-1
	last_phase=""
	spectator_window=""
	replies=-1
	active=0.0
	elapsed=0.0
	var s=room.state
	observed=room.participants()
	roster_version=room.lobby_version
	gap=[]
	for i in s.seats.size():
		gap.append(0.0)
	var code=Crypto.new().generate_random_bytes(8).hex_encode()
	book={"schema":SCHEMA,"code":code,"automated":test,
		"version":ProjectSettings.get_setting("application/config/version"),
		"day":Time.get_date_string_from_system(),"seats":s.seats.size(),
		"bot_skill":C.DIFFICULTY[s.skill],"human_seats":observed.size(),"rounds":s.rounds,"duo":s.duo,"online":room.mode=="host",
		"human_min":observed.size(),"seat_interruptions":0,"lineup_changes":0,"fast_bots":false,"extra_time":false,
		"auctions":0,"sold":0,"specials":[0,0,0],"shared_wins":0,
		"cut":0,"rig":0,"duels":0,"queued":0,"matched":0,
		"calls":0,"correct":0,"orders":0,"betrayals":0,"rent_saved":0,"rent_paid":0,"fees":0,
		"games":[0,0,0],"round_times":[],"phase_times":{},
		"closing_worth":[],"first_duel_round":0,"first_duel_s":0}

func handoff(room) -> void:
	if closed or book.is_empty() or room.game_number!=id:return
	book.lineup_changes+=1
	attendance(room)

# A remote seat can disappear and rejoin between two decisions. Record
# each change even if the game phase never changes. Store only counts.
func attendance(room) -> void:
	if closed or book.is_empty() or room.game_number!=id or roster_version==room.lobby_version:return
	roster_version=room.lobby_version
	var current=room.participants()
	if room.mode=="host":
		for i in observed:
			if i not in current:book.seat_interruptions+=1
	observed=current
	replies=-1
	book.human_min=mini(book.human_min,observed.size())
	for seat in gap.size():
		if seat not in observed:gap[seat]=-1.0
		elif gap[seat]<0:gap[seat]=active

func _opportunities(s: Dictionary) -> void:
	# Estimate the gap between windows where a participant can act.
	# This measures opportunities, never actual attention or button presses.
	for seat in observed:
		var prompt=s.actor==seat and s.phase in ["roll","buy","rent","upgrade","owner"]
		var wager=s.phase=="bet" and B.bet_of(s,seat).is_empty()
		if s.phase=="market":wager=not s.market.picks.has(seat)
		if s.phase=="sale":wager=seat in s.sale.bidders and seat not in s.sale.ready
		var playing=s.phase=="live" and seat in s.contest.roster and seat!=s.contest.proxy
		var calling=Press.eligible(s,seat)
		if prompt or wager or playing or calling or s.phase=="finish":
			if gap[seat]>=0:
				best=maxf(best,active-gap[seat])
			gap[seat]=-1.0
		elif gap[seat]<0:
			gap[seat]=active

func observe(room,test: bool=false) -> void:
	var s=room.state
	if not room.authority() or s.is_empty() or s.practice>=0 or s.get("lesson",false):
		return
	if room.game_number!=id:
		_begin(room,test)
	if closed:
		return
	elapsed=maxf(0,now()-start)
	active=maxf(0,elapsed-paused-(now()-opened_at if opened_at>=0 else 0.0))
	attendance(room)
	if room.mode=="couch" and room.game and (room.game.extended or room.waits_for_players()):book.extra_time=true
	# Calls open during the same live epoch. Don't record extra time
	# against the round or add the same settlement a second time.
	var window=s.desk.get("phase","") if s.phase=="live" else ""
	# Once a ticket is locked, waiting starts immediately, including
	# the time spent watching the rest of the table decide.
	var answered=0
	match s.phase:
		"bet":answered=s.bets.size()
		"market":answered=s.market.picks.size()
		"sale":answered=s.sale.ready.size()
		"live":answered=s.desk.get("picks",{}).size()
	if s.epoch!=last or spectator_window!=window or answered!=replies:
		_opportunities(s)
		spectator_window=window
		replies=answered
	if s.epoch==last:
		return
	if last_phase!="":
		var duration=maxf(0,active-begin)
		book.phase_times[last_phase]=book.phase_times.get(last_phase,0.0)+duration
		if last_round>0:
			book.round_times[last_round-1]+=duration
	last=s.epoch
	last_phase=s.phase
	last_round=s.round
	begin=active
	while book.round_times.size()<s.round:
		book.round_times.append(0.0)
	if s.phase=="owner" and book.first_duel_round==0:
		book.first_duel_round=s.round
		book.first_duel_s=roundi(active)
	if s.phase=="hammer":
		book.auctions+=1
		if s.sale.winner>=0:book.sold+=1
	if s.phase=="result":
		_read_result(s)
	if s.phase=="finish":
		closed=true
		book.wall_s=ceili(elapsed)
		book.pause_s=roundi(paused)
		book.active_s=book.wall_s-book.pause_s
		book.longest_gap_s=roundi(best)
		book.human_finish=room.participants().size()
		book.participation=room.participation.totals()
		for item in B.standing(s):
			book.closing_worth.append(item.worth)
		for k in book.phase_times:
			book.phase_times[k]=snappedf(book.phase_times[k],0.1)
		for k in book.round_times.size():
			book.round_times[k]=snappedf(book.round_times[k],0.1)
		for seat in s.seats:
			book.rent_saved+=seat.dodged
			book.rent_paid+=seat.rent
			book.fees+=seat.fees
			book.calls+=seat.calls
			book.correct+=seat.correct

func _read_result(s: Dictionary) -> void:
	book.games[s.contest.game]+=1
	if s.contest.get("special",false):book.specials[s.contest.game]+=1
	if s.settlement.get("tie",false):book.shared_wins+=1
	if not s.contest.finale:
		book.duels+=1
		if s.contest.rig>=0:
			book.rig+=1
		else:
			book.cut+=1
	else:
		book.queued+=s.overflow.size()
	if not s.settlement.pool.voided:
		book.matched+=1
	for ticket in s.settlement.pool.tickets:
		if ticket.amount>0:
			book.orders+=1
			if ticket.private: book.betrayals+=1

static func _time(value) -> bool:
	return (value is int or value is float) and is_finite(value) and value>=0 and value<2147483647

# The organizer can download the private service's report on this device.
# Check the schema before rendering it and admit only anonymous game metrics.
static func receive(data: Dictionary,s: Dictionary) -> Dictionary:
	if s.get("phase")!="finish" or s.get("practice")!=-1 or data.get("schema")!=SCHEMA:return {}
	if not data.get("code") is String or data.code.length()!=16 or not data.code.is_valid_hex_number(false):return {}
	if not data.get("day") is String or data.day.length()!=10 or data.day[4]!="-" or data.day[7]!="-":return {}
	var date=data.day.replace("-","")
	if date.length()!=8 or not date.is_valid_int() or date.begins_with("+"):return {}
	if data.get("version")!=ProjectSettings.get_setting("application/config/version") or data.get("bot_skill") not in C.DIFFICULTY:return {}
	var clean={"schema":SCHEMA,"version":data.version,"day":data.day,"bot_skill":data.bot_skill,"code":data.code}
	for key in COUNTS:
		if not data.get(key) is int or not _time(data[key]):return {}
		clean[key]=data[key]
	for key in FLAGS:
		if not data.get(key,false if key=="extra_time" else null) is bool:return {}
		clean[key]=data.get(key,false)
	if not clean.online or clean.extra_time or clean.fast_bots or clean.duo!=s.duo or clean.seats!=s.seats.size() or clean.rounds!=s.rounds:return {}
	if clean.human_seats>clean.seats or clean.human_finish>clean.seats or clean.human_min>mini(clean.human_seats,clean.human_finish):return {}
	if clean.cut+clean.rig!=clean.duels or clean.sold>clean.auctions or clean.correct>clean.calls:return {}
	if data.has("participation"):
		clean.participation=participation(data.participation,clean)
		if clean.participation.is_empty():return {}
	for key in ["games","specials","round_times","closing_worth"]:
		var size_wanted=clean.rounds if key=="round_times" else s.accounts.size() if key=="closing_worth" else 3
		if not data.get(key) is Array or data[key].size()!=size_wanted:return {}
		for value in data[key]:
			if key=="round_times":
				if not _time(value):return {}
			elif not value is int or (key!="closing_worth" and value<0):return {}
		clean[key]=data[key].duplicate()
	if not data.get("phase_times") is Dictionary:return {}
	clean.phase_times={}
	for phase in data.phase_times:
		if phase not in PHASES or not _time(data.phase_times[phase]):return {}
		clean.phase_times[phase]=data.phase_times[phase]
	return clean

func filename() -> String:
	var code=str(book.get("code",""))
	if code.length()!=16 or not code.is_valid_hex_number(false):
		code=Crypto.new().generate_random_bytes(8).hex_encode()
	# A remote organizer's report must never control paths on this device.
	return "Party-"+Time.get_date_string_from_system()+"-"+code+".json"

func write(folder: String=FOLDER) -> bool:
	if not closed or book.is_empty():
		return false
	if path!="":
		return FileAccess.file_exists(path)
	var absolute=ProjectSettings.globalize_path(folder)
	if DirAccess.make_dir_recursive_absolute(absolute)!=OK:
		return false
	var target=absolute.path_join(filename())
	if FileAccess.file_exists(target):
		return false
	var file=FileAccess.open(target+".tmp",FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(book,"  ")+"\n")
	file.flush()
	var result=file.get_error()
	file.close()
	if result!=OK or DirAccess.rename_absolute(target+".tmp",target)!=OK:
		return false
	path=target
	return true
