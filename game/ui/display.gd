extends "res://ui/play.gd"

func _draw() -> void:
	if not app:
		return
	cards.clear()
	buttons_alive=app.modal==""
	match app.page:
		"home":home()
		"setup","join":options()
		"lobby":lobby()
		"waiting":waiting()
		"arcade":arcade()
		"settings":settings()
		"guide":guide()
		"match":
			var s=app.room.state
			if not s.is_empty():
				match s.phase:
					"market","bet":wagering(s)
					"brief","countdown","live","result","finish":pass
					_:board(s)
	buttons_alive=true
	if app.modal!="":
		draw_rect(ALL,SHADE)
		button("resume",Rect2(605,355,390,74),"Back",true)
	if app.message_time>0.0 and not app.message.is_empty():
		panel(Rect2(394,801,812,67),BLACK,16,2,GOLD)
		text(app.message,417,834,766,24,WHITE,BOLD,M)
	app.ui_epoch=app.shown_epoch
