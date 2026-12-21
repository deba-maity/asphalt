extends RefCounted
# The armour Rama puts on for the host is fitted in the archer's bind pose.
# Each half of the chest closes on a sun-shaped clasp. Khara cuts that
# fastening and the two shoulder ties in the flight after the bow breaks.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const ARROW=preload("res://scripts/arrow.gd")
const SPARK=preload("res://mithila/space/dandaka/impact.gd")
const GOLD:=Color("f6c272")
const BRASS:=Color("c57d34")
const HIDE:=Color("5a291c")
const INDIGO:=Color("17414a")
const VERDIGRIS:=Color("288279")
const SUN:=Vector3(.0,1.339,.21)
const MARKS:=[SUN,Vector3(-.141,1.453,.162),Vector3(.142,1.452,.162)]
const CUT:=[.536,.614,.698]
var w
var rig:Skeleton3D
var spine:BoneAttachment3D
var engraved:ShaderMaterial
var plates:Array[MeshInstance3D]=[]
var arrows:Array[Node3D]=[]
var sparks:Array=[]
var broken:=[false,false,false]
var flight:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var start:=[Transform3D.IDENTITY,Transform3D.IDENTITY,Transform3D.IDENTITY,Transform3D.IDENTITY]
var pivots:=[SUN,Vector3(-.116,1.332,.115),Vector3(.116,1.332,.115),Vector3(.0,1.314,-.106)]
var old_age:=.0
var spent:=false
var inverse:=Transform3D.IDENTITY

func mount(body,label:String) -> void:
	var plate:MeshInstance3D=body.finish(spine)
	plate.name=label
	plate.transform=inverse
	plate.material_override=engraved
	plates.append(plate)

func chest(t:float,high:float,s:float) -> Vector3:
	var theta:=t*1.544
	var width:=.227-.025*clampf((1.37-high)*4.5,.0,1.)
	var point:=Vector3(s*width*sin(theta),high-.046*cos(theta),.044+.15*cos(theta))
	point.z+=.013*sin(2.*theta)
	return point

func wing(s:float) -> void:
	var g:=FORM.new()
	for j in 14:
		var l:=j/14.
		var r:=(j+1)/14.
		var a:=chest(l,1.464,s)
		var b:=chest(r,1.464,s)
		var c:=chest(r,1.193,s)
		var d:=chest(l,1.193,s)
		g.section(a,b,c,d,INDIGO,HIDE)
		for k in 3:
			g.rod(a.lerp(d,.029*k),b.lerp(c,.029*k),.004,.004,GOLD if k!=1 else HIDE,6)
			g.rod(d.lerp(a,.024*k),c.lerp(b,.024*k),.004,.004,GOLD if k==2 else BRASS,6)
		g.oval(a.lerp(d,.119),Vector3(.004,.004,.006),GOLD,4)
	for k in 4:
		var high:=1.418-.048*k
		for j in 7:
			var lo:=j/7.
			var hi:=(j+1)/7.
			var tip:=(lo+hi)*.5
			var n:=Vector3(s*sin(tip*1.57),.0,cos(tip*1.57))
			var a:=chest(lo,high,s)+n*.004
			var b:=chest(hi,high,s)+n*.004
			var c:=chest(hi,high-.038,s)+n*.009
			var d:=chest(lo,high-.038,s)+n*.009
			var p:=chest(tip,high-.058,s)+n*.016
			var crown:=a.lerp(b,.5)+n*.009
			g.section(a,crown,p,d,VERDIGRIS,INDIGO)
			g.section(crown,b,c,p,INDIGO,Color("17313b"))
			g.rod(c,p,.0024,.0024,BRASS,5)
			g.rod(d,p,.0024,.0024,GOLD,5)
			g.oval(crown.lerp(p,.26),Vector3.ONE*.0038,GOLD,4)
	var strap:=[Vector3(.124*s,1.417,.174),Vector3(.143*s,1.462,.155),Vector3(.149*s,1.503,.118),
		Vector3(.148*s,1.532,.055),Vector3(.142*s,1.546,-.014),Vector3(.145*s,1.513,-.104),
		Vector3(.142*s,1.439,-.134),Vector3(.143*s,1.357,-.118)]
	for j in strap.size()-1:
		var a:Vector3=strap[j]
		var b:Vector3=strap[j+1]
		var span:=Vector3.RIGHT*.036
		g.section(a-span,a+span,b+span,b-span,HIDE,INDIGO)
		for i:float in [-1.,1.]:g.rod(a+span*i,b+span*i,.004,.004,BRASS,6)
		g.oval(a.lerp(b,.5),Vector3.ONE*.008,GOLD,5)
	g.oval(Vector3(.139*s,1.449,.163),Vector3(.028,.026,.013),BRASS,8)
	g.oval(Vector3(.139*s,1.449,.171),Vector3(.015,.014,.009),GOLD,7)
	mount(g,"TiedRight" if s<.0 else "TiedLeft")

func back() -> void:
	var g:=FORM.new()
	for j in 24:
		var a:=PI*(.5+j/24.)
		var b:=a+PI/24.
		for k in 4:
			var h:=1.418-.056*k
			var width:=.227-.007*k
			var depth:=.172-.015*k
			var p:=Vector3(width*sin(a),h,.04+depth*cos(a))
			var q:=Vector3(width*sin(b),h,.04+depth*cos(b))
			var r:=Vector3((width-.007)*sin(b),h-.057,.04+(depth-.015)*cos(b))
			var t:=Vector3((width-.007)*sin(a),h-.057,.04+(depth-.015)*cos(a))
			g.section(p,q,r,t,INDIGO,HIDE)
			g.rod(p,q,.006,.006,BRASS if k%2 else HIDE,5)
			if j%2==0:g.oval(p.lerp(t,.387),Vector3.ONE*.005,BRASS,4)
	mount(g,"BackPlate")

func build(walk) -> void:
	w=walk
	rig=w.view.actors.rama.rig
	spine=BoneAttachment3D.new()
	rig.add_child(spine)
	spine.bone_name="spine_03"
	inverse=rig.get_bone_global_rest(spine.bone_idx).affine_inverse()
	engraved=ShaderMaterial.new()
	engraved.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	engraved.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	engraved.set_shader_parameter("dusk",w.view.pigments.sunset)
	var sun:=FORM.new()
	sun.oval(SUN,Vector3(.069,.069,.011),BRASS,12)
	sun.oval(SUN+Vector3.BACK*.006,Vector3(.051,.051,.014),HIDE,12)
	for j in 18:
		var ray:=Vector3(sin(j*PI/9.),cos(j*PI/9.),.0)
		var start_ray:=SUN+Vector3.BACK*.017
		sun.rod(start_ray+ray*.029,start_ray+ray*(.056 if j%2 else .074),.006,.001,GOLD,6)
	sun.oval(SUN+Vector3.BACK*.018,Vector3(.031,.031,.009),GOLD,9)
	sun.oval(SUN+Vector3.BACK*.024,Vector3(.021,.021,.009),Color("ca5621"),9)
	mount(sun,"SunClasp")
	wing(-1.)
	wing(1.)
	back()
	if w.area!="khara":return
	for j in 3:
		var arrow:=ARROW.new()
		w.props.root.add_child(arrow)
		arrow.get_child(0).material_override=w.props.shafts
		arrow.hide()
		arrows.append(arrow)
		var sparks_here:=SPARK.new()
		sparks_here.build(w.props.root,22)
		sparks.append(sparks_here)
	if w.leg>=2:discard()

func shatter(f:float) -> void:
	if spent:return
	var dt:float=maxf(.0,w.acting_clock-old_age)
	old_age=w.acting_clock
	var source:Vector3=w.view.actors.warden.eye_position()-Vector3.UP*.141
	for i in 3:
		var u:=f-float(CUT[i])
		var arrow=arrows[i]
		sparks[i].tick(dt)
		if u<-.136:continue
		var mark:Vector3=plates[i].to_global(MARKS[i]) if not broken[i] else flight[i]
		arrow.visible=u<.083
		var bend:=smoothstep(.0,.108,u)
		var path:Vector3=(mark-source).normalized()
		var nose:=source.lerp(mark,smoothstep(-.134,.0,u))
		var recoil:=Vector3(.138 if i==2 else -.15,-.32,.16)*bend
		var axis:=path.rotated(Vector3.UP,(.92 if i else -1.36)*bend)
		arrow.align_from(nose+recoil-axis*ARROW.LENGTH,axis)
		if u<.0 or broken[i]:continue
		broken[i]=true
		flight[i]=mark
		start[i]=plates[i].global_transform
		sparks[i].strike(mark,Vector3(1.,.731,.361),.37,.329,1.)
		w.impact("iron",-13. if i else -9.,1.42-.241*i)
		if i==2:start[3]=plates[3].global_transform
	for j in 4:
		if not broken[mini(2,j)]:continue
		var u:=clampf((f-float(CUT[mini(2,j)]))/.261,.0,1.)
		var s:float=[.18,-.76,.73,-.13][j]
		var pivot:Vector3=pivots[j]
		var before:Transform3D=start[j]
		var after:=before
		after.basis=Basis(Vector3.RIGHT,.74*u*(1 if j!=3 else -1))*Basis(Vector3.BACK,-s*3.1*u)*before.basis
		var drop:=Vector3(s*u,.18*u-1.733*u*u,(.386 if j!=3 else -.51)*u)
		after.origin=before*pivot+drop-after.basis*pivot
		plates[j].global_transform=after
		plates[j].visible=u<.998

func discard() -> void:
	spent=true
	for panel in plates:panel.hide()
	for shaft in arrows:shaft.hide()
	for light in sparks:light.reset()
