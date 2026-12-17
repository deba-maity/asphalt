extends RefCounted
# Exercise ordinary walk steering, both forks, archery and each skippable conversation.
# No position edits, no direct changes to solved flags or checkpoints.
var marker:=""
var route:=PackedVector2Array()
var node:=0
var age:=0.
var turn:=.0
var taps:=0
var pressed:=.0
var during:=.0
var prior:=Vector2.INF
var stalled:=0.
var next_probe:=0.
var bad:=""
var total:=.0
var alt:="--east" in OS.get_cmdline_user_args()
var brisk:="--brisk" in OS.get_cmdline_user_args()
var patient:="--paced" in OS.get_cmdline_user_args()
var local_time:=.0
var inspected: Dictionary={}
var current_area:=""
var shots:=0
var scenes:=0
var traversed:=0.
var old_at:=Vector2.INF
var route_end:=Vector2.ZERO
var version:=-1
var field_checks:=0
var log_rows: Array=[]

func state(w) -> Dictionary:
	return {"id":marker,"phase":w.phase,"x":snappedf(w.at().x,.01),"z":snappedf(w.at().y,.01),"moves":taps,"distance":snappedf(traversed,.01),"seconds":snappedf(total,.01)}

func pathfind(w,dest: Vector2) -> void:
	route=w.paths.route(w.at(),dest)
	node=1 if route.size()>=2 else 0
	route_end=dest
	if route.is_empty(): bad="No walking route to "+str(dest)+" from "+str(w.at())

func tick(w,dt: float,quick: bool) -> void:
	if not w.ready_to_play or w.phase=="out": return
	age+=dt
	total+=dt
	pressed-=dt
	during+=dt
	local_time+=dt
	var stamp: String=w.area+"-"+str(w.leg)
	if stamp!=marker:
		marker=stamp
		age=0.
		node=0
		route.clear()
		if current_area!=w.area:
			old_at=Vector2.INF
			current_area=w.area
		var data:=state(w)
		log_rows.append(data)
		print("MITHILA_STOP ",JSON.stringify(data))
		stalled=0.
		prior=Vector2.INF
		during=0.
		taps=0
		pressed=.31
	if age>340.: bad="Timed out at "+marker
	if bad!="": return
	var here: Vector2=w.at()
	if old_at.is_finite(): traversed+=old_at.distance_to(here)
	old_at=here
	w.test_move=true
	w.manual_move=Vector2.ZERO
	if w.phase=="range":
		var arch=w.archery
		if arch.pending or arch.release_time>=0. or pressed>0.: return
		for i in arch.hit.size():
			if arch.hit[i]: continue
			arch.point(arch.projected(i)*w.size)
			arch.press(true)
			arch.press(false)
			shots+=1
			taps+=1
			pressed=.22
			return
		return
	if w.phase=="scene":
		if quick and w.acting_clock>.47: w.end_scene()
		return
	if w.phase!="roam": return
	if route.is_empty():
		var point: Dictionary=w.options[1 if alt and w.options.size()>1 else 0]
		pathfind(w,Vector2(point.x,point.z))
		if bad!="": return
	if here.distance_to(route_end)<1.78:
		if w.interact_lock<=0.:
			w.action()
			if w.phase=="scene": scenes+=1
			pressed=.74
		return
	while node<route.size()-1 and here.distance_to(route[node])<.36:
		node+=1
	var goal:=route[node]
	var offset:=goal-here
	var dest_yaw:=atan2(-offset.x,-offset.y)
	w.view.yaw=lerp_angle(w.view.yaw,dest_yaw,1.-exp(-4.5*dt))
	var axis:=offset.normalized().rotated(w.view.yaw)
	var speed:=minf(1.,maxf(.26,offset.length()*1.9))
	w.manual_move=axis*speed
	if prior.distance_to(here)>.31:
		stalled=0.
		prior=here
	else:
		stalled+=dt
		if stalled>4.:
			bad="Movement stopped at "+marker+" pos="+str(here)+" towards "+str(goal)+" next "+str(route.slice(node,node+4))
		elif stalled>1.7: pathfind(w,route_end)
