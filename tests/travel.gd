extends SceneTree
## Compare two renders 0.74 mm apart, straddling a tunnel recycling boundary.
## Keep the foremost numbered row, simulation time and pick pose fixed.
const Tunnel=preload("res://view/tunnel.gd")
const Mine=preload("res://arenas/mine.gd")
var lens
var s

func _initialize():
	call_deferred("run")

func frame(distance: float) -> PackedByteArray:
	lens.damp_z=distance
	lens.sync(s,0,5.71,0.0)
	for k in 3:await process_frame
	await RenderingServer.frame_post_draw
	var view=root.get_texture().get_image()
	view.convert(Image.FORMAT_RGBA8)
	return view.get_data()

func difference(a: PackedByteArray,b: PackedByteArray) -> Array:
	var mean=0.0
	var over=0
	for k in range(0,a.size(),4):
		var delta=absi(a[k]-b[k])+absi(a[k+1]-b[k+1])+absi(a[k+2]-b[k+2])
		mean+=delta
		if delta>=48:over+=1
	return [100.0*over/(a.size()/4.0),mean/3.0/(a.size()/4.0)]

func run():
	lens=Tunnel.new()
	root.add_child(lens)
	lens.setup(16.0/9)
	s=Mine.make([0],[[0]],-1,2523)
	var failures=0
	print("row,changed_pct,mean_change")
	for row in [2,4,8,9,10,11,12,13,14,15,20,26,30,34,36]:
		var a=s.actors[0]
		a.z=row+0.001
		a.score=row
		var l=await frame(row-0.0001)
		var r=await frame(row+0.0001)
		var metrics=difference(l,r)
		print("%d,%.4f,%.4f"%[row,metrics[0],metrics[1]])
		if metrics[0]>1 or metrics[1]>1:failures+=1
	lens.free()
	if failures:printerr("Discontinuities ",failures)
	else:print("PASS travel")
	quit(int(failures>0))
