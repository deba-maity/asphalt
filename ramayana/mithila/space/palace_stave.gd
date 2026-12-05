extends "res://scripts/ceremonial_stave.gd"

const AFTER:=preload("res://mithila/space/aftershock.gd")

func fragment_at(t: float) -> Transform3D:
	const IMPACT:=.41
	if t<=IMPACT: return super.fragment_at(t)
	var ground_time:=t-IMPACT
	var slide:=(1.-exp(-5.9*ground_time))/5.9
	var coast:=IMPACT+slide
	var spinning:=Basis(Vector3.BACK,-1.47*coast)*Basis(Vector3.RIGHT,.64*coast)*broken_at.basis
	var flat:=Basis.from_euler(Vector3(.10,-.32,-PI*.5))
	var axes:=spinning.slerp(flat,smoothstep(0.,.75,ground_time)).orthonormalized()
	var local_centre:=curve(.48,1.,0.)
	var centre:=broken_at*local_centre+Vector3(.43*coast,.23*t-4.905*t*t,-.39*coast)
	var base:=centre-axes*local_centre
	var lowest:=0.
	for i in 13: lowest=minf(lowest,(axes*curve(i/12.,1.,0.)).y)
	var bounce:=.047*absf(sin(ground_time*14.))*exp(-6.3*ground_time)
	base.y=maxf(base.y,.017-lowest+bounce)
	return Transform3D(axes,base)

func at_rest_after_break(t: float,hand_mark: Vector3) -> void:
	if not has_broken:
		broken=true
		pose_with_load(MOTION.grip(MOTION.BREAK),MOTION.draw_hand(MOTION.BREAK),MOTION.BREAK)
		pose_with_load(MOTION.grip(MOTION.END),MOTION.draw_hand(MOTION.END),MOTION.END)
	grip=hand_mark.lerp(MOTION.REST,smoothstep(1.59,1.79,t))
	var loose:=fragment_at(MOTION.END-MOTION.BREAK)
	wood[0].transform=loose
	var lower:=Transform3D(AFTER.cant(t),grip)
	wood[1].transform=lower
	grip_wrap.transform=lower
	var upper_tip:=loose*curve(1.,1.,0.)
	var lower_tip:=lower*curve(1.,-1.,0.)
	var end:=upper_tip.lerp(lower_tip,.49)
	end.y=maxf(.022,end.y-.46)
	var mid:=upper_tip.lerp(end,.48)
	mid.y=maxf(.022,mid.y-.054)
	link(cord[0],upper_tip,mid)
	link(cord_tail,mid,end)
	link(cord[1],lower_tip,end)
