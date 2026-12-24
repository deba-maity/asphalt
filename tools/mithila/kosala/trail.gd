extends SceneTree

# The same inlay runs in Chapter I roam and on Chapter II/III escort turns.
# Check mark counts in headless Godot, including a return across the origin.
class Walker:
	const REACH:=2.57
	var district:={"root":Node3D.new()}
	var tasks:={"mode":"quiet","escort":{"route":PackedVector2Array()}}
	var route:=PackedVector2Array()
	var phase:="roam"
	var arrows:=true
	var distance:=60.
	var leg:=0
	var spot:=Vector2.ZERO
	var show_map:=false

	func at() -> Vector2:return spot

var checks:=0
var failed:=false

func check(truth:bool,msg:String) -> void:
	checks+=1
	if failed or truth:return
	failed=true
	print("FAIL ",msg," at ",checks)

func _initialize() -> void:
	var w:=Walker.new()
	var trail=load("res://mithila/space/kosala/trail.gd").new()
	trail.build(w)
	var length:=4.*1.64+.189
	for i in 1200:
		var range_m:=length-mini(i,1199-i)*.008
		w.spot=Vector2(.0,range_m)
		w.distance=range_m
		w.route=PackedVector2Array([Vector2.ZERO])
		trail.tick(1./60.)
		if range_m<=w.REACH:
			check(not trail.ground.visible,"visible at destination")
			continue
		var visible:int=trail.inlays.visible_instance_count
		check(visible>0,"blank trail")
		for j in visible:
			check(range_m-j*trail.SPACING>1.7,"mark inside 1.7 m after cache reuse")
		var scale:float=trail.mark_size(range_m,range_m)
		check(scale>0 and scale<=1.19,"bad size")
	var prev:=.0
	for cm in 410:
		var r:=cm*.01
		var size:float=trail.mark_size(r,4.)
		if r<=1.86:check(size==.0,"no radial cutoff")
		check(size>=prev and size-prev<.008,"size jump")
		prev=size
	w.phase="activity"
	w.spot=Vector2.ZERO
	for style in ["quiet","procession","guide"]:
		w.tasks.mode=style
		w.tasks.escort.route=PackedVector2Array([Vector2(5.,0.),Vector2(.03,.0)])
		trail.tick(.26)
		check(trail.ground.visible,"escort hidden")
		check(trail.inlays.visible_instance_count==3,"hairpin inlays "+str(trail.inlays.visible_instance_count))
		w.tasks.escort.route=PackedVector2Array()
		trail.tick(.02)
		check(trail.inlays.visible_instance_count==0,"empty path retained")
		w.tasks.escort.route=PackedVector2Array([Vector2(5.,0.),Vector2(.03,.0)])
		trail.tick(.02)
		check(trail.inlays.visible_instance_count==3,"return path hidden")
	w.show_map=true
	trail.tick(.02)
	check(not trail.ground.visible,"inlays through map")
	w.district.root.free()
	if not failed:print("PASS trails checks=",checks)
	quit(1 if failed else 0)
