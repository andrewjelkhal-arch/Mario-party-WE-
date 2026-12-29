extends "res://ui/social.gd"
## One mark per settled round. Draw the chosen wallet last so the path and
## its point markers remain easy to follow where fortunes intersect.

func history(s: Dictionary) -> void:
	draw_rect(ALL,Color("031427f5"))
	var through=s.accounts[0].history.size()-1
	var cursor=clampi(app.history_round,1,through)
	var wallet=B.account(s,app.sheet)
	var selected=s.seats[app.sheet].team
	var member=B.holder(s,selected)
	var col=pc(member)
	var current=wallet.history[cursor]
	var previous=wallet.history[cursor-1] if app.history_single else wallet.history[0]
	text("FOLLOW THE MONEY",63,90,838,71,WHITE,BIG)
	button("balances",Rect2(989,55,283,58),"Current standings",false,true,21)
	button("resume",Rect2(1294,55,235,58),"Back",true,true,22)
	var x=65
	lift(Rect2(x,158,880,512),NAVY,18,STROKE)
	text("NET WORTH",x+32,202,343,35,WHITE,BIG)
	var step="Round %d / %d"%[cursor,through]
	text(step,641,203,206,23,WHITE,BOLD,M)
	knob("round-",616,205,-1,cursor>1)
	knob("round+",877,205,1,cursor<through)
	var bottom=1000000
	var top=-1000000
	for row in s.accounts:
		for event in row.history:
			top=maxi(top,event[0])
			bottom=mini(bottom,event[0])
	var step_y=maxi(100,ceili((top-bottom)/400.0)*100)
	var lo=floori(float(bottom)/step_y)*step_y
	var hi=lo+step_y*5
	var left=196.0
	var right=887.0
	var gap=(right-left)/through
	var height=306.0
	var foot=575.0
	for j in 6:
		var y=foot-height*j/5
		text(amount(lo+j*step_y),79,y,98,18,SILVER,BODY,R)
		stroke(Vector2(left,y),Vector2(right+18,y),STROKE,1)
	for j in through+1:
		var point_x=left+gap*j
		text(str(j) if j else "Start",point_x-28,616,56,18,GOLD if j==cursor else SILVER,BOLD,M)
		if j==cursor:
			stroke(Vector2(point_x,foot-height-7.0),Vector2(point_x,foot+14.0),GOLD,2)
	for j in s.accounts.size()+1:
		if j==selected:continue
		var active=j==s.accounts.size()
		var idx=selected if active else j
		var color=pc(B.holder(s,idx))
		var series=s.accounts[idx].history
		var line=PackedVector2Array()
		for k in series.size():
			line.append(Vector2(left+gap*k,foot-height*float(series[k][0]-lo)/maxi(1,hi-lo)))
		if active:
			draw_polyline(line,BLACK,10,true)
		draw_polyline(line,color if active else Color(color,0.55),5.0 if active else 2.7,true)
		for k in line.size():
			if active or k==cursor:
				draw_circle(line[k],10 if active and k==cursor else 6,BLACK,true,-1,true)
				draw_circle(line[k],7 if active and k==cursor else 4.0,GOLD if active and k==cursor else color,true,-1,true)
	var panel_x=972
	lift(Rect2(panel_x,158,558,512),NAVY,18,col)
	avatar(s.seats[member].face,member,Vector2(1032,211),30)
	var who=team(s,member)
	text(who.to_upper(),1081,205,257,34,col,BIG)
	text(amount(current[0]),1327,206,169,32,GOLD,BOLD,R)
	button("whole",Rect2(1004,262,239,46),"Since start",not app.history_single,true,20,COOL)
	button("delta",Rect2(1257,262,239,46),"Round "+str(cursor),app.history_single,true,20,COOL)
	var labels=["Rent collected","Rent paid","House cut","Net bets","Finale prizes","Loan interest","City events & transfers"]
	for j in labels.size():
		var n=current[j+1]-previous[j+1]
		var y=344+j*35
		text(labels[j],1007,y,338,21,SILVER,BODY)
		text(plus(n),1348,y,146,22,HOT if n<0 else COOL if n>0 else SILVER,BOLD,R)
	stroke(Vector2(1005,584),Vector2(1495,584),STROKE,2)
	var diff=current[0]-previous[0]
	text("Total change",1005,621,276,23,WHITE,BOLD)
	text(plus(diff),1290,620,205,31,HOT if diff<0 else GOLD,BOLD,R)
	var span=1480.0/s.accounts.size()
	for j in s.accounts.size():
		var i=B.holder(s,j)
		var box=Rect2(60+span*j+5,708,span-10,98)
		var active=selected==j
		var hot=hit("account"+str(i),box)
		var color=pc(i)
		panel(box,TOP if hot or active else TILE,14,3 if active else 1,WHITE if hot else color)
		var mid=box.get_center()
		avatar(s.seats[i].face,i,Vector2(box.position.x+34,mid.y),23)
		if s.duo:
			avatar(s.seats[i+1].face,i+1,Vector2(box.position.x+82,mid.y),23)
		var indent=117 if s.duo else 67
		var width=box.size.x-indent-9
		text(team(s,i),box.position.x+indent,mid.y-18,width,19,color,BOLD)
		text(amount(s.accounts[j].history[cursor][0]),box.position.x+indent,mid.y+13,width,23,WHITE,BOLD)
	text("Select a wallet and a completed round. Purchases convert cash to property at the same value.",67,856,1466,22,SILVER,BODY)
