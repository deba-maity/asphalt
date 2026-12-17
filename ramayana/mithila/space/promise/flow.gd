extends RefCounted

const DURATION:=4.38
var time:=0.
var subtitle:="The sluice opens. The old stone road is clear."
var active:=false

func after_task(w) -> void:
	time=0.
	active=true
	w.phase="reveal"
	w.interact_lock=.22
	w.hero.stop()
	w.view.resume_render()
	w.guide.refresh()
	w.director.audio.effect("promise-outflow",-11.)
	w.district.last_mask=w.crossing
	w.district.flow_water(0.)

func finish(w) -> void:
	if not active:return
	active=false
	w.district.flow_water(1.)
	w.phase="roam"
	w.interact_lock=.29
	w.view.yaw=0.
	w.view.pitch=.24
	w.view.frame_orbit(w.hero.position,.0,true)
	w.message_for("Cross the stone road to the island.",4.)
	w.guide.refresh()

func roll(w,dt: float) -> void:
	w.director.directed_seconds+=dt
	var cut:=time==0.
	time+=dt
	w.district.flow_water(smoothstep(.0,3.66,time))
	var p:=smoothstep(.42,DURATION,time)
	var eye:=Vector3(31.3,1.74,4.84).lerp(Vector3(28.8,3.55,4.38),p)
	var look:=Vector3(34.5,1.18,1.3).lerp(Vector3(31.,.15,-9.6),p)
	w.view.frame(eye,look,46.,dt,cut)
	if time>=DURATION: finish(w)
