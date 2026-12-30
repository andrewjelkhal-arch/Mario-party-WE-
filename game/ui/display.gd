extends "res://ui/library.gd"

const DEED_ROWS=8

func _draw() -> void:
	if not app:
		return
	cards.clear()
	tray_bounds=Rect2()
	contrast=app.prefs.contrast
	large=app.prefs.large
	if app.modal=="reel":
		buttons_alive=true
		match app.library.panel:
			"browse":_replay_grid()
			"remove":_remove_clip()
			_:cinema()
		keep_focus()
		if app.message_time>0.0 and not app.web_clip.busy and app.library.panel!="browse":
			panel(Rect2(683,90,865,56),BLACK,15,2,GOLD)
			text(app.message,704,117,823,22,WHITE,BOLD,M)
		return
	var disconnected=app.room.mode=="client" and app.page in ["match","lobby"] and (not app.room.connected or not app.room.pending_seats.is_empty())
	buttons_alive=app.modal=="" and not disconnected
	match app.page:
		"home":home()
		"saves":saved_matches()
		"setup","join":options()
		"lobby":lobby()
		"waiting":waiting()
		"arcade":arcade()
		"challenges":challenges()
		"settings":settings()
		"guide":guide()
		"match":
			var s=app.room.state
			if not s.is_empty():
				match s.phase:
					"market","bet":wagering(s)
					"sale","hammer":auction(s)
					"brief","countdown","live","result":
						if app.trial.id>=0:trial_contest(s)
						else:contest(s)
					"finish":finish(s)
					_:board(s)
				if buttons_alive and not app.room.training():
					reactions(s)
					_caption(s)
	buttons_alive=true
	if disconnected and app.modal=="":
		draw_rect(ALL,SHADE)
		lift(Rect2(331,301,938,304))
		text("Restoring seats…" if not app.room.pending_seats.is_empty() else app.room.status,352,398,896,31,WHITE,BOLD,M)
		button("leave",Rect2(613,490,374,60),"Leave room")
	if app.modal!="":
		match app.modal:
			"settings":settings()
			"bindings":key_setup()
			"pad_test":app.pad_test.draw(self)
			"access":accessibility()
			"keypad":invite_entry()
			"controls":input_setup()
			"lineup":lineup_menu()
			"guide":guide()
			"details":details(app.room.state)
			"players":players()
			"seating":seating()
			"start_anyway":start_anyway()
			"rules":room_rules()
			"sharing","stop_link":sharing()
			"summary":summary()
			"remove":remove_confirm()
			"save_confirm":save_confirm()
			"pause":pause_menu()
			"quit","leave":confirm()
	if app.in_menu():keep_focus()
	var by_clock=app.page=="match" and app.modal=="" and app.room.state.get("phase") in ["countdown","live"]
	if app.message_time>0.0 and not by_clock and not app.message.is_empty():
		var width=clampf(BOLD.get_string_size(app.message,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+78,345,966)
		panel(Rect2(800-width/2,801,width,66),BLACK,16,2,GOLD)
		text(app.message,823-width/2,833,width-46,23,WHITE,BOLD,M)

func awards(s: Dictionary) -> Array:
	var prize_names=[["big_win","Biggest bet profit"],["dodged","Most rent dodged"],["fees","Best bookie"],
		["correct","Sharpest call"],
		["kos","Most knockouts"],["rent","Rent collected"],["wins","Most wins"]]
	var medals=[]
	prize_names.append(["lots","Property baron"])
	for pair in prize_names:
		var people=[]
		var top=0
		for i in s.seats.size():
			var n=B.portfolio(s,i).size() if pair[0]=="lots" else s.seats[i][pair[0]]
			if n>top:
				top=n
				people.clear()
			if n>0 and n==top:
				people.append(i)
		if not people.is_empty():
			medals.append([pair[1],people,amount(top)])
	return medals

func finish(s: Dictionary) -> void:
	if app.trial.id>=0:
		trial_finish(s)
		return
	if s.get("lesson",false):
		_lesson_end(s)
		return
	var practice=s.practice>=0
	var name_text=side_name(s,s.settlement.winner) if practice else team(s,s.winner)
	var subtitle=C.course(s.practice,s.contest.twist,s.contest.special,C.TITLES[s.practice]) if practice else amount(B.worth(s,s.winner))+" net worth"
	if practice and s.settlement.tie:
		name_text="Shared win!"
	if not practice and s.champions.size()>(2 if s.duo else 1):
		name_text="Shared win!"
		subtitle=amount(B.worth(s,s.winner))+" net worth each"
	vault_title("Closing bell" if not practice else "Winner","FINAL RESULT" if not practice else "PRACTICE")
	cast_title(name_text,subtitle,true)
	var x=695
	var w=842
	if practice:
		_practice_order(s,x,w)
	else:
		text("STANDINGS",x+4,64,193,46,WHITE,BIG)
		if not s.get("ledger",[]).is_empty():
			button("ledger",Rect2(x+214,39,118,54),"Ledger",false,true,21)
		if not s.get("receipts",[]).is_empty():
			button("receipts",Rect2(x+349,39,128,54),"Receipts",false,true,21)
		if s.accounts[0].history.size()>1:
			button("trend",Rect2(x+494,39,163,54),"Round history",false,true,21)
		text("NET WORTH",x+665,68,152,20,GOLD,BOLD,R)
		var ranking=B.standing(s)
		var h=mini(80,463/ranking.size())
		for k in ranking.size():
			var i=ranking[k].seat
			var y=110+h*k
			var center=y+(h-6)*0.5
			var first=ranking[k].rank==1
			panel(Rect2(x,y,w,h-6),TOP if first else NAVY,12,2,GOLD if first else STROKE)
			text(str(ranking[k].rank),x+12,center,45,23,GOLD if first else SILVER,BOLD,M)
			avatar(s.seats[i].face,i,Vector2(x+91,center),22)
			if s.duo:
				avatar(s.seats[i+1].face,i+1,Vector2(x+137,center),22)
			var left=177 if s.duo else 141
			text(team(s,i),x+left,center-2,383-left,24,WHITE,BOLD)
			_local_flag([i,i+1] if s.duo else [i],x+398,center)
			var number=B.portfolio(s,i).size()
			text("1 lot" if number==1 else str(number)+" lots",x+507,center-1,120,20,SILVER,BODY)
			text(amount(ranking[k].worth),x+650,center-2,167,27,GOLD if first else WHITE,BOLD,R)
		if ranking.size()<=4:_closing_margin(s,ranking,Rect2(x,124+h*ranking.size(),w,450-h*ranking.size()))
		var medals=awards(s)
		# Manual paging also exposes every award when motion is reduced.
		var pages=maxi(1,ceili(medals.size()/3.0))
		var which=app.medal_page if app.medal_page>=0 else (0 if app.prefs.motion else floori((t-app.finish_time)/5.5))
		var offset=posmod(which,pages)*3
		if pages>1:
			button("medals",Rect2(1263,840,270,44),"Awards    %d / %d"%[1+offset/3,pages],false,true,19,GOLD,true)
		var shown=mini(3,medals.size()-offset)
		var stride=856/maxi(1,shown)
		var width=stride-14
		for k in shown:
			var item=medals[k+offset]
			var left=x+k*stride
			var people=item[1]
			var i=people.front()
			var color=GOLD if people.size()>1 else pc(i)
			lift(Rect2(left,596,width,121),NAVY,15,color,4)
			if shown==1:
				text(item[0].to_upper(),left+24,654,303,33,GOLD,BIG)
				var step=minf(54,316.0/maxi(1,people.size()-1))
				for j in people.size():
					var who=people[j]
					avatar(s.seats[who].face,who,Vector2(left+375+step*j,656),mini(36,roundi(step*0.48)))
				if people.size()==1:text(s.seats[i].name,left+427,653,203,25,WHITE,BOLD)
				text(item[2],left+714,657,width-742,33,color,BOLD,R)
				continue
			text(item[0].to_upper(),left+18,625,width-34,18,color,BOLD)
			if people.size()==1:
				avatar(s.seats[i].face,i,Vector2(left+45,674),24)
				text(s.seats[i].name,left+88,655,width-108,20,WHITE,BOLD)
				text(item[2],left+88,686,width-108,24,GOLD,BOLD)
			else:
				var step=minf(46,(width-142)/float(people.size()-1))
				for j in people.size():
					var who=people[j]
					avatar(s.seats[who].face,who,Vector2(left+36+step*j,674),mini(21,roundi(step*0.47)))
				text(item[2],left+width-99,674,83,22,GOLD,BOLD,R)
	if not app.reel.collection.is_empty():
		var count=app.reel.collection.size()
		var suffix=" clip" if count==1 else " clips"
		if app.session.closed:
			button("moments",Rect2(62,839,289,46),"Highlights    /    "+str(count)+suffix,false,true,19,GOLD,true)
		else:
			button("moments",Rect2(156,839,428,46),"Highlight reel    /    "+str(count)+suffix,false,true,20,GOLD,true)
	if app.session.closed:
		button("summary",Rect2(369,839,293,46),"Match report",false,true,19)
	if practice and app.room.manages():
		var changed=C.course(s.contest.game,not s.contest.twist,s.contest.special!=s.contest.twist,"Standard course")
		button("again",Rect2(x,762,220,71),"Play again",true,true,24,GOLD,true)
		button("switch_course",Rect2(x+236,762,260,71),"Play "+changed,false,true,23)
		button("practice_lobby",Rect2(x+512,762,153,71),"Lobby")
		button("exit",Rect2(x+681,762,161,71),"Leave")
		text("Current course    /    "+C.course(s.contest.game,s.contest.twist,s.contest.special),x+5,865,758,20,SILVER,BODY)
	else:
		button("again",Rect2(x,762,512,71),"Back to lobby" if app.room.manages() else "Waiting for host…",true,app.room.manages(),26,GOLD,true)
		button("exit",Rect2(x+531,762,311,71),"Main menu")
	if not practice:
		text("Cash + real estate + upgrades − debt",x+5,865,544,19,SILVER,BODY,M)

func pause_menu() -> void:
	draw_rect(ALL,Color("041229b9"))
	lift(Rect2(485,88,630,709),NAVY,23,STROKE)
	var offline=app.room.mode=="couch"
	var intro="Game paused" if offline else "Room menu"
	text(intro.to_upper(),511,180,578,70,WHITE,BIG,M)
	var status="Local game" if offline else "The match continues while this menu is open."
	if app.trial.id>=0:status=app.trial.TITLES[app.trial.id]+"    /    Solo challenge"
	if app.can_save():
		status="Saved on this device" if app.saves.failure=="" else "Could not write the automatic save"
		if app.restore_pending: status="Resume to continue from here"
	text(status,519,245,562,22,COOL if offline and app.saves.failure=="" else HOT,BOLD,M)
	var list=[["resume","Resume"],["details","Standings"],["controls","Controls"],["guide","How to play"],["settings","Settings"],["leave","Leave match"]]
	if app.room.state.practice>=0:
		list.remove_at(1)
	if app.trial.id>=0:
		list=[["resume","Resume"],["trial_retry","Restart challenge"],["controls","Controls"],["settings","Settings"],["trial_back","Back to challenges"]]
	elif app.room.training():
		list=[["resume","Resume"],["controls","Controls"],["settings","Settings"],["drill_back","Back to practice"]]
		if app.room.state.phase=="live":list.insert(1,["drill_retry","Restart drill"])
	elif not offline:
		list.insert(1,["players","Players"])
	elif app.can_save():
		list.insert(5,["bookmark","Save a copy"])
	if app.can_speed_up(): list.insert(2,["speed","Bot turns    /    "+("2×" if app.prefs.fast_cpu else "1×")])
	for k in list.size():
		var row=list[k]
		var step=59 if list.size()>7 else 68 if list.size()>6 else 79 if list.size()>5 else 89
		button(row[0],Rect2(546,296+step*k,508,51 if list.size()>7 else 58 if list.size()>6 else 63),row[1],k==0)

func confirm() -> void:
	draw_rect(ALL,Color("021021ce"))
	lift(Rect2(425,238,750,408))
	var closing=app.modal=="quit"
	var label="Quit game?" if closing else "Leave match?" if app.room.mode=="couch" else "Leave the room?"
	text(label.to_upper(),453,323,694,67,WHITE,BIG,M)
	var body="Return to the desktop." if closing else "You will return to the main menu."
	if app.room.mode!="couch" and app.room.manages():
		body="This closes the room for everyone. The session cannot be restored."
	elif app.room.mode=="couch" and not app.room.state.is_empty():
		body="Your current session will end. Match progress is not saved."
		if app.can_save():
			if app.saves.failure!="":
				body="The latest save failed. Leaving will lose progress since the last good save."
			elif app.restore_pending:
				body="Your saved games will stay as they were."
			else:
				body="Match saved on this device. Choose Continue on the main menu to pick up where you left off."
		elif app.room.state.phase=="finish":
			if closing:body="Keep a replay or save a report before quitting."
			elif app.room.state.practice>=0:body="Open Highlight reel from the main menu to watch this game again."
			else:body="Open Highlight reel or Match reports from the main menu."
	elif app.room.mode=="client":
		body="A bot will take your place in the room."
	if closing and app.room.mode=="off" and (not app.reports.is_empty() or not app.last_clips.is_empty()):
		body="Only kept replays, exported clips and saved reports will be available after quitting."
	paragraph(body,500,412,600,25,SILVER,BODY,M)
	button("resume",Rect2(485,523,300,68),"Stay",true)
	button("end_app" if closing else "return_title",Rect2(808,523,304,68),"Quit" if closing else "Leave")

func details(s: Dictionary) -> void:
	if s.is_empty():
		return
	if app.book_view=="ledger" and not s.get("ledger",[]).is_empty():
		wallet_ledger(s)
		return
	if app.book_view=="receipts" and not s.get("receipts",[]).is_empty():
		receipts(s)
		return
	if app.book_view=="claims" and not B.pending(s).is_empty():
		pending_rents(s)
		return
	if app.history_view and s.accounts[0].history.size()>1:
		history(s)
		return
	draw_rect(ALL,Color("031427ed"))
	text("STANDINGS",64,91,365,72,WHITE,BIG)
	if not s.get("ledger",[]).is_empty():
		button("ledger",Rect2(441,56,177,55),"Ledger",false,true,21)
	if not B.pending(s).is_empty():
		button("claims",Rect2(639,56,192,55),"Rent claims",false,true,21)
	if not s.get("receipts",[]).is_empty():
		button("receipts",Rect2(852,56,173,55),"Receipts",false,true,21)
	if s.accounts[0].history.size()>1:
		button("trend",Rect2(1046,56,244,55),"Round history",false,true,21)
	button("resume",Rect2(1313,56,214,55),"Back",true)
	var standings=B.standing(s)
	var left=66
	var col=["Executive","Cash","Debt","Net worth"]
	for j in 4:
		text(col[j].to_upper(),left+[20,381,507,625][j],177,[227,100,107,168][j],18,SILVER,BOLD,L if j==0 else R)
	for k in standings.size():
		var entry=standings[k]
		var i=entry.seat
		var money=B.account(s,i)
		var y=207+k*76
		var box=Rect2(left,y,826,69)
		var chosen=B.same(s,app.sheet,i)
		var hot=hit("sheet"+str(i),box)
		panel(box,TOP if hot or chosen else TILE,13,2,GOLD if chosen else STROKE)
		text(str(entry.rank),left+11,y+33,45,23,SILVER,BOLD,M)
		avatar(s.seats[i].face,i,Vector2(left+87,y+34),26)
		text(team(s,i),left+134,y+33,234,23,WHITE,BOLD)
		for j in 3:
			text(amount([money.cash,money.debt,entry.worth][j]),left+[366,492,619][j],y+34,[115,122,174][j],24,[WHITE,HOT if money.debt>0 else SILVER,GOLD][j],BOLD,R)
	_portfolio(s,app.sheet)
	text("Net worth includes real estate and outstanding wagers, less debt. Select a player to inspect their holdings.",67,858,1462,22,SILVER)

func _portfolio(s: Dictionary,i: int) -> void:
	var properties=B.portfolio(s,i)
	var total=0
	var sets=0
	for lot in properties:
		total+=B.value(s,lot)
		if lot%4==1 and B.set_owned(s,lot):sets+=1
	var last=maxi(0,(properties.size()-1)/DEED_ROWS)
	app.deed_page=clampi(app.deed_page,0,last)
	lift(Rect2(929,165,599,645))
	text(team(s,i).to_upper(),956,219,381,43,pc(i),BIG)
	text("REAL ESTATE",1340,201,158,17,SILVER,BOLD,R)
	text(amount(total),1340,240,158,30,WHITE,BOLD,R)
	var count=properties.size()
	var label="1 property" if count==1 else "%d properties"%count
	text(label+("    /    1 full set" if sets==1 else "    /    %d full sets"%sets),956,267,375,23,WHITE,BOLD)
	if properties.is_empty():
		icon("tower",Vector2(1228,423),59,STROKE)
		text("NO DEEDS YET",960,532,536,45,WHITE,BIG,M)
		paragraph("Buy a vacant lot to earn rent when a rival lands on it.",1000,586,453,24,SILVER,BODY,M)
		return
	var xs=[970,1160,1221,1330,1414]
	var widths=[185,54,102,75,86]
	for col in 5:
		text(["LOT","LV","RENT","CUT","VALUE"][col],xs[col],318,widths[col],18,SILVER,BOLD,L if col==0 else M if col==1 else R)
	var start=app.deed_page*DEED_ROWS
	var stop=mini(start+DEED_ROWS,count)
	for k in range(start,stop):
		var index=properties[k]
		var y=357+(k-start)*46
		var space=C.space(index)
		var color=Color(C.DISTRICTS[space.district][1])
		var complete=B.set_owned(s,index)
		panel(Rect2(951,y-21,554,42),TILE if k%2==0 else TOP,7)
		panel(Rect2(951,y-21,7,42),color,3)
		text(space.name,xs[0],y,widths[0],22,WHITE,BOLD)
		text(str(s.lots[index].level),xs[1],y,widths[1],22,SILVER,BOLD,M)
		if complete:
			panel(Rect2(xs[2]+2,y-14,39,28),GOLD,6)
			text("×%d"%C.SET_MULTIPLIER,xs[2]+3,y,37,18,BLACK,BOLD,M)
		text(amount(B.rent(s,index)),xs[2]+(44 if complete else 0),y,widths[2]-(44 if complete else 0),22,GOLD if complete else WHITE,BOLD,R)
		text(str(B.cut(s,index))+"%",xs[3],y,widths[3],22,WHITE,BOLD,R)
		text(amount(B.value(s,index)),xs[4],y,widths[4],22,WHITE,BOLD,R)
	if last:
		knob("deeds-",993,749,-1,app.deed_page>0,82)
		knob("deeds+",1464,749,1,app.deed_page<last,82)
		text("Properties %d–%d of %d"%[start+1,stop,count],1048,735,358,22,WHITE,BOLD,M)
		text("Rent includes set bonuses",1048,766,358,19,SILVER,BODY,M)
	else:
		var hint="Rent includes the full set bonus." if sets else "Own a district to double all three rents."
		var y=378+count*46
		stroke(Vector2(954,y),Vector2(1502,y),STROKE)
		text(hint,954,y+34,548,22,GOLD if sets else SILVER,BOLD,M)

var cast_tags=preload("res://ui/shot_labels.gd").new()
func _subjects(drive,saved: bool) -> void:
	var labels=cast_tags.show(drive,app.stage,saved)
	for label in labels:
		var accent=pc(label.seats[0])
		for segment in label.parts:
			stroke(segment[0],segment[1],BLACK,6)
			stroke(segment[0],segment[1],accent,3)
		if label.dot:
			draw_circle(label.point,6.0,BLACK,true,-1,true)
			draw_circle(label.point,4.0,accent,true,-1,true)
	for label in labels:
		var rect=label.box
		var span=rect.size.x/label.seats.size()
		panel(rect.grow(2),BLACK,12)
		for j in label.seats.size():
			var k=label.seats[j]
			var field=Rect2(rect.position+Vector2(j*span,0),Vector2(span,rect.size.y)).grow(-1)
			var single=label.seats.size()==1
			var tint=pc(k)
			var x=field.position.x
			var y=field.get_center().y
			panel(field,tint,9)
			var title=_fighter(drive.state,k)
			if single:
				panel(Rect2(x+4,y-14,38,28),BLACK,7)
				text("P%d"%(k+1),x+5,y-1,36,19,tint,BOLD,M)
			var pad=44 if single else 2
			text(title,x+pad,y-1,field.size.x-pad-3,22,BLACK,BOLD,M)

func cinema() -> void:
	var drive=app.reel
	var clip=drive.clip
	var info=clip.info
	var s=drive.state
	var a=s.arena
	var saved=app.movie_mode or app.web_clip.busy
	var n=drive.collection.size()
	var selected=drive.selected
	var event=clip.moment
	var alpha=clampf((drive.playhead-clip.start)/(clip.end-clip.start),0.0,1.0)
	fade(Rect2(0,0,1600,246),Color("010f23f3"),Color("010f2300"),true)
	fade(Rect2(0,615,1600,285),Color("010f2300"),Color("010f23fc"),true)
	var shelf=app.library.shelf
	var kept=shelf.has(clip)
	var stamp="CAPITALIST PARTY" if saved else "KEPT REPLAY" if kept else "BOOKMARK" if clip.manual else "HIGHLIGHT"
	banner(stamp,43,53,220,GOLD)
	var round_title="Practice" if info.practice>=0 else ("Finale" if s.contest.finale else "Rent duel")+"   /   Round "+str(s.round)
	text(round_title.to_upper(),281,52,243,21,WHITE,BOLD,L,3)
	text(C.course(clip.game,a.twist,a.get("special",false),C.TITLES[clip.game]).to_upper(),43,113,618,57,WHITE,BIG,L,4)
	if not saved:
		button("browse_cut",Rect2(937,29,196,56),"Browse    %d"%n,false,true,21)
		if not shelf.folder.is_empty():
			button("keep_cut",Rect2(1150,29,212,56),"Remove" if kept else "Keep replay",not kept,true,21,COOL)
		button("resume",Rect2(1379,29,179,56),"Back",false,true,21)
	else:
		text("BULLION BAY",1137,54,415,26,WHITE,BIG,R,3)
	if clip.game==1:
		stroke(Vector2(800,0),Vector2(800,900),BLACK,6)
		for i in app.stage.areas:
			var rect=app.stage.areas[i]
			var player=a.actors[i]
			var rich=a.get("special",false)
			var crew=s.contest.sides[player.side]
			var joint=rich and crew.size()>1
			var width=466 if joint else 312
			var x=rect.get_center().x-width*0.5
			var y=171
			panel(Rect2(x,y,width,65),NAVY,15,2,pc(i))
			avatar(s.seats[i].face,i,Vector2(x+38,y+31),24)
			var name_text=s.seats[i].name if i!=s.contest.proxy else "Temp"
			text(name_text,x+78,y+29,108,22,pc(i),BOLD)
			var record="%d gold"%player.gold if rich else str(player.score)+" / "+str(Dig.depth(a))
			text(record,x+191,y+30,100,20,WHITE,BOLD,R)
			if joint:
				var gold=0
				for k in crew:gold+=a.actors[k].gold
				banner("Team    %d"%gold,x+312,y+27,135,GOLD,BLACK,19)
			valuebar(Rect2(x+70,y+51,width-92,6),player.z/(Dig.depth(a)+1),pc(i))
	else:
		_subjects(drive,saved)
	var end=drive.playhead>=clip.end
	var copy=preload("res://replay/call.gd").copy(drive)
	var lower=767 if saved else 697
	if not copy.detail.is_empty():
		text(copy.detail,165,lower+45,1270,24,GOLD,BOLD,M,5)
	if not copy.line.is_empty():
		text(copy.line.to_upper(),138,lower-14,1324,65,WHITE,BIG,M,7)
	if saved:
		return
	var bar=drive.TIMELINE
	var hot=hit("seek_cut",bar)
	var from=bar.position.x
	var time_x=from+bar.size.x*alpha
	var highlight_x=from+bar.size.x*(event.moment_at-clip.start)/(clip.end-clip.start)
	var y=bar.get_center().y
	valuebar(Rect2(from,y-4,bar.size.x,8),alpha,WHITE if hot else GOLD,STROKE)
	sparkle(Vector2(clampf(highlight_x,from,bar.end.x),y),12,COOL)
	draw_circle(Vector2(time_x,y),11,BLACK,true,-1,true)
	draw_circle(Vector2(time_x,y),8,WHITE if hot else GOLD,true,-1,true)
	var stopped=drive.paused
	if stopped or hot:
		var tip="%.1f / %.1f s"%[drive.playhead-clip.start,clip.end-clip.start]
		if hot and not drive.dragging:tip="Seek    /    Confirm for highlight"
		panel(Rect2(538,31,378,51),BLACK,14,1,GOLD)
		text(tip,548,55,358,21,WHITE,BOLD,M)
	var ended=drive.hold>1.27
	var label="Replay" if ended else "Resume" if stopped else "Pause"
	button("replay_cut" if ended else "pause_cut",Rect2(44,816,201,56),label,true,true,22)
	knob("prev_cut",306,845,-1,n>1,54)
	text("%d  /  %d"%[selected+1,n],346,844,91,21,WHITE,BOLD,M)
	knob("next_cut",476,845,1,n>1,54)
	if clip.game!=1 and not app.prefs.motion:
		button("lens",Rect2(544,816,236,56),"Close camera" if drive.wide else "Wide camera",false,true,22)
	button("tempo_cut",Rect2(807,816,231,56),drive.SPEED_LABELS[drive.tempo],drive.tempo!=0,true,20,COOL)
	if drive.speed()<1.0 and not stopped and not hot and not end:
		banner("SLOW MOTION",631,56,196,COOL)
	if app.tablet:
		text("Use iPad Screen Recording to capture a replay.",1069,843,479,20,SILVER,BODY,R)
		return
	if app.browser:
		var capture=app.web_clip
		if capture.format_name.is_empty():
			text("Save video clips in the desktop edition.",1069,843,479,20,SILVER,BODY,R)
		else:
			text("Ready" if capture.ready else "Game only",1062,843,168,20,COOL if capture.ready else SILVER,BOLD,M)
			button("web_export",Rect2(1249,816,306,56),("Download " if capture.ready else "Export ")+capture.format_name,true,true,22,COOL,true)
		return
	var writing=app.exporter.pid>=0
	button("open_clips",Rect2(1069,816,211,56),"Open folder",false,true,21)
	button("export_clip",Rect2(1305,816,250,56),"Rendering…" if writing else "Export AVI",false,not writing,22,COOL,true)

func summary() -> void:
	var report=app.report_view()
	var b=report.book
	draw_rect(ALL,Color("021322fc"))
	banner("AUTOMATED TEST" if b.automated else "HOST COPY",67,57,214)
	text("MATCH REPORT",63,136,609,74,WHITE,BIG)
	if app.page=="home":
		var slot=app.report_index
		var total=app.reports.size()
		text("THIS SESSION    /    NEWEST FIRST",693,58,568,19,COOL,BOLD,M)
		knob("report-",741,129,-1,total>1,56)
		text("%d of %d     •     %s"%[slot+1,total,b.day],780,128,391,26,WHITE,BOLD,M)
		knob("report+",1213,129,1,total>1,56)
	var people=b.get("participation",{})
	var bots=b.seats-b.human_seats
	var seats="1 human seat" if b.human_seats==1 else "%d human seats"%b.human_seats
	var ai="1 bot" if bots==1 else "%d bots"%bots
	var headline="%d rounds    •    %s at launch    •    %s"%[b.rounds,seats,ai]
	if b.get("fast_bots",false):headline+="    •    Fast play"
	if b.get("extra_time",false):headline+="    •    Extra time"
	text(headline,65,204,875,25,SILVER,BODY)
	var attendance=""
	if b.get("lineup_changes",0)>0:
		attendance="%d player changes    •    %d human seats at finish"%[b.lineup_changes,b.human_finish]
	elif b.get("seat_interruptions",0)>0:
		attendance="Seat interruptions    /    %d     •     %d human seats at finish"%[b.seat_interruptions,b.human_finish]
	elif b.get("extra_time",false):
		attendance="Extended time   /   Excluded from the time check"
	elif b.human_seats==8 and b.rounds==12:
		attendance="Full table    /    12 rounds with 8 people"
		if people.get("responded",8)<8:attendance="Time check needs choices from all 8 seats"
	elif b.human_seats==1:
		attendance="Solo run    /    For reference"
	text(attendance,956,204,568,21,COOL if not b.get("seat_interruptions",0) else GOLD,BOLD,R)
	button("resume",Rect2(1329,45,198,55),"Back",true)
	for k in 4:
		var x=66+k*369
		lift(Rect2(x,265,354,134),NAVY,15,STROKE,4)
		var label=["Elapsed time","Paused","Longest wait","Rent duels"][k]
		var value=[report.clock(b.wall_s),report.clock(b.pause_s),report.clock(b.longest_gap_s),str(b.duels)][k]
		var note=["Includes pauses",report.clock(b.active_s)+" in play","Between chances to act","Includes bots"][k]
		if k==3 and not people.is_empty():
			label="Landlord seats"
			value="%d / %d"%[people.decided,people.offered]
			note="Chose / offered the role"
			if people.offered==0:
				value="—"
				note="No player was offered it"
		text(label.to_upper(),x+25,291,302,19,SILVER,BOLD)
		text(value,x+25,336,301,48,GOLD if k==0 else COOL if k==3 else WHITE,BIG)
		text(note,x+25,378,301,19,SILVER,BODY)
	lift(Rect2(66,431,846,300))
	text("ROUND LENGTH",93,470,423,27,WHITE,BIG)
	text("%d DUELS    •    %d FINALES"%[b.duels,b.rounds],516,470,363,19,SILVER,BOLD,R)
	var span=793.0/b.rounds
	var high=maxf(1.0,b.round_times.max())
	for j in b.rounds:
		var x=92+span*j
		var height=b.round_times[j]/high*134.0
		var h=maxf(2.0,height)
		panel(Rect2(x+7,673-h,span-14,h),GOLD if j+1==b.first_duel_round else COOL,5)
		text(str(j+1),x,694,span,18,SILVER,BOLD,M)
		text(report.clock(b.round_times[j]),x,653-h,span,17,WHITE,BOLD,M)
	lift(Rect2(938,431,589,300))
	var entries=[["Took the cut",b.cut],["Played rigged",b.rig],["Rent claims in finales",b.queued],
		["Sold at auction",str(b.get("sold",0))+" / "+str(b.get("auctions",0))],["Matched pools",str(b.matched)+" / "+str(b.rounds+b.duels)],["Betting slips",b.orders],["Correct spectator calls",str(b.correct)+" / "+str(b.calls)]]
	if not people.is_empty():
		entries[0]=["Took the cut","%d by hand  /  %d total"%[people.cut,b.cut]]
		entries[1]=["Played rigged","%d by hand  /  %d total"%[people.rig,b.rig]]
	for k in entries.size():
		_pair(entries[k][0],str(entries[k][1]),966,462+k*39,526,GOLD if k<2 else WHITE)
	paragraph("Gold marks the first landlord choice. Wait times are estimates. The local report saves totals without names or invitations.",65,793,841,22,SILVER)
	if app.browser or app.tablet:
		button("save_stats",Rect2(939,788,587,64),"Copy report" if app.tablet else "Download report",true,true,24)
		return
	var saved=report.path!=""
	button("save_stats",Rect2(939,788,302,64),"Saved" if saved else "Save report",true,not saved,24)
	button("open_stats",Rect2(1264,788,262,64),"Open folder",false,saved,23)

func _lesson_end(s: Dictionary) -> void:
	var landlord=s.lesson_role=="landlord"
	var rig=landlord and s.contest.get("rig")==0
	vault_title("Deal closed","LESSON COMPLETE")
	cast_title(s.seats[0].name,"Landlord" if landlord else "Challenger",true)
	var x=696
	var amount_in=B.account(s,0).cash
	var delta=B.worth(s,0)-C.START_CASH
	lift(Rect2(x,157,832,493))
	var title="You paid the rent" if s.lesson_paid else "You played rigged" if rig else "You took the cut" if landlord else "You challenged rent"
	text(title.to_upper(),x+36,222,766,51,WHITE,BIG)
	var note="You paid the normal rent. Challenge next time to try to skip it. Losing costs double."
	var ticket="No bet"
	var bet=0
	var fee=s.seats[0].fees
	var rent=s.seats[0].rent-B.account(s,0).rent_paid
	if not s.lesson_paid:
		var d=s.settlement.deals.front()
		if landlord:
			note="Vix dodged the rent." if d.saved else "Vix paid you double rent."
			note+=" Your parachute replaced the house cut." if rig else " The house earns a fee even when the temp loses."
		else:
			note="You beat the rig and skipped rent." if d.saved else "You lost to Vix and paid double rent."
		if d.tie:
			note="Dead heat. Normal rent was due and everyone got their stakes back."
		var pool=s.settlement.pool
		bet=pool.net.get(0,0)
		ticket="Bet passed"
		for order in pool.tickets:
			if order.seat==0 and order.amount>0:
				ticket="Bet   /   "+amount(order.amount)+" on "+side_name(s,order.pick)
	paragraph(note,x+39,283,745,25,SILVER)
	stroke(Vector2(x+36,348),Vector2(x+791,348),STROKE)
	var lines=["Rent received" if rent>0 else "Rent paid" if rent<0 else "Rent waived","House cut",ticket,"Change in net worth"]
	var values=[rent,fee,bet,delta]
	for k in 4:
		var y=377+k*43
		var num=values[k]
		var tone=COOL if num>0 else HOT if num<0 else SILVER
		if k==3:panel(Rect2(x+23,y-21,785,43),TOP,9)
		text(lines[k],x+40,y,555,25,WHITE if k==3 else SILVER,BOLD if k==3 else BODY)
		text(plus(num),x+610,y,176,27,tone,BOLD,R)
	var wealth=B.worth(s,0)
	var sum=amount(amount_in)+" cash  +  "+amount(wealth-amount_in)+" in property  =  "+amount(wealth)
	text(sum,x+40,565,751,27,GOLD,BOLD)
	text("In a match, the highest net worth at the closing bell wins.",x+40,608,747,22,SILVER)
	button("lesson_party",Rect2(x,698,831,70),"Set up a local party",true,true,26,GOLD,true)
	button("other_lesson",Rect2(x,789,330,59),"Try challenging" if landlord else "Try being landlord",false,true,22)
	button("learn",Rect2(x+346,789,230,59),"Start over",false,true,22)
	button("exit",Rect2(x+592,789,239,59),"Main menu",false,true,22)
	if not app.reel.collection.is_empty():
		button("moments",Rect2(156,839,428,46),"Watch the replay",false,true,21)

func _caption(s: Dictionary) -> void:
	var line=app.audio.booth.subtitle
	if line.is_empty() or (app.house_view and app.reaction_tray):
		return
	# The center of the track already spells out this exact line.
	if app.audio.booth.key in ["swap","crew"] and s.phase=="live" and s.contest.game==2 and s.arena.swap and absf(s.arena.t-s.arena.duration*0.5)<=3.0:
		return
	# These anchors keep the spoken copy clear of wagers, timers and local controls.
	var center=Vector2(671,112)
	match s.phase:
		"owner":
			if app.house_view:center=Vector2(881,157)
		"bet","market":
			if s.get("lesson",false):center=Vector2(312,52)
			else:center=Vector2(777 if s.contest.get("twist",false) or s.contest.get("special",false) else 620,51)
		"sale","hammer": center=Vector2(1118,32)
		"brief": center=Vector2(800,307)
		"live","countdown": center=Vector2(555,48)
		"result": center=Vector2(860,77)
		"finish": center=Vector2(355,218)
	var w=BOLD.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x+58
	if s.phase in ["live","countdown"]:w=minf(w,334)
	if s.phase=="bet" and s.get("lesson",false):w=minf(w,496)
	if app.house_view:w=minf(w,283)
	panel(Rect2(center.x-w/2,center.y-24,w,48),BLACK,12,2,GOLD)
	text(line,center.x-w/2+8,center.y-1,w-16,26,WHITE,BOLD,M)
