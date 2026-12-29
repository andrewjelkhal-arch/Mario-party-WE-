extends Node3D
## Couch split-screen. A spectator sees both miners in a rent challenge.
const Tunnel=preload("res://view/tunnel.gd")
var replay=false
var feeds={}
var areas={}
var local=[0]
var reduced=false
var low=false

func build(s: Dictionary,shadows: bool=true) -> void:
	var views=[]
	for i in local:
		if i in s.contest.roster and (replay or s.contest.proxy!=i):
			views.append(i)
	if views.is_empty():
		views=s.contest.roster.slice(0,2)
	var count=views.size()
	for j in count:
		var i=views[j]
		var container=SubViewportContainer.new()
		container.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var dim=Vector2(1600 if count==1 else 800, 900 if count<=2 else 450)
		var start=Vector2(dim.x*(j%2),dim.y*(j/2))
		if count==3 and j==2:
			dim.x=1600
		areas[i]=Rect2(start,dim)
		add_child(container)
		container.position=start
		container.size=dim
		var vp=SubViewport.new()
		vp.own_world_3d=true
		vp.size=Vector2i(dim)
		vp.msaa_3d=Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		container.add_child(vp)
		container.stretch=true
		if low:
			container.stretch_shrink=2
		var tunnel=Tunnel.new()
		vp.add_child(tunnel)
		tunnel.setup(dim.x/dim.y,dim==Vector2(800,450))
		feeds[i]=tunnel
	refresh(s,0.0,0.0)

func quality(high: bool) -> void:
	low=not high
	for lens in feeds.values():
		var vp=lens.get_viewport()
		vp.msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
		vp.get_parent().stretch_shrink=1 if high else 2

func rewind(a: Dictionary) -> void:
	for i in feeds:
		var tunnel=feeds[i]
		tunnel.dust.rewind()
		tunnel.damp_z=-1.0
		tunnel.last_hit=a.actors[i].last_hit

func refresh(s: Dictionary,t: float,dt: float) -> void:
	for i in feeds:
		feeds[i].reduced=reduced
		feeds[i].sync(s.arena,i,t,dt)
