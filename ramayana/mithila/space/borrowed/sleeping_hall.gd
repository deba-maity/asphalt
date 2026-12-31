extends RefCounted
# Kumbhakarna's chamber is measured in world metres. All upright stonework
# stays outside the sentry's bounds. The bed, elephants and interactable
# vessels keep their existing world coordinates and shadow clearance.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const SET=preload("res://mithila/space/borrowed/embassy_set.gd")
const U:=Vector3.UP
const R:=Vector3.RIGHT
const F:=Vector3.BACK
const BRASS:=Color("ad7339")
const LIP:=Color("ebae54")
const BASALT:=Color("393344")
const INDIGO:=Color("272537")
const OXIDE:=Color("633129")
const WINE:=Color("671d25")
const BED:=Vector3(0.,0.,-12.)
const FIRES:=[-51.,-28.,-5.,18.]
var g:=FORM.new()
var tiles:=FORM.new()

func suspend(p:Vector3,side:float) -> void:
	# The small lamp swings on this fixed suspension point. Fan the stays
	# back toward the outer cornice so the sleeping giant can rise between.
	var joint:=p+U*5.63
	g.rod(p,joint,.026,.034,BRASS,6)
	g.rod(joint-U*.22,joint+U*.18,.157,.107,LIP,8)
	for dz:float in [-4.45,4.45]:
		var end:=Vector3(49.*side,25.83,p.z+dz)
		g.rod(joint,end,.057,.116,BRASS.darkened(.32),6)

func build(stage:Node3D,vessel:Vector3) -> void:
	paving()
	bowl(vessel)
	# Rows set into the long walls, with lit niches between the columns.
	for side:float in [-1.,1.]:
		for z:float in [-66.,36.]:
			var corner:=Vector3(side*52.,.0,z)
			SET.box(g,corner+U*15.,Vector3(14.,30.,15.),INDIGO)
			ring(corner,29.,10.15,31.,9.02,OXIDE,12)
			ring(corner,31.,8.8,48.,8.32,BASALT,12)
			ring(corner,47.,9.06,49.,9.47,BRASS,12)
			ring(corner,49.,9.47,50.,7.81,OXIDE,12)
			ring(corner,50.,7.81,54.,6.04,INDIGO,12)
			ring(corner,54.,6.04,58.,1.14,OXIDE,12)
			ring(corner,58.,1.29,61.,.032,LIP,12)
		for i in 5:
			var p:=Vector3(side*50.,0.,-62.5+i*23.)
			pillar(p,side)
			if i<4:
				var hearth:=Vector3(side*46.7,0.,FIRES[i])
				bay(p+F*11.5+R*side*3.2,F,-side*R)
				brazier(hearth)
		for i in 3:
			var p:=Vector3(side*(8.5+i*17.),0.,-69.)
			bay(p,R*.737,F)
			brazier(p+F*4.35)
		for i in 2:pillar(Vector3(side*(17.+17.*i),0.,-64.),side)
	# Opposite gallery for the elephant reverse shot.
	for i in 5:
		bay(Vector3((i-2)*23.,.0,43.),R,-F)
		if i<4:pillar(Vector3((i-1.5)*23.,.0,39.),1.)
	var floor_mesh:=tiles.finish(stage)
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.albedo_texture=preload("res://mithila/space/art/river-stone.webp")
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	floor_mesh.material_override=material
	var hall:=g.finish(stage)
	hall.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

func bowl(p:Vector3) -> void:
	# The station is seen from almost directly overhead. Model the
	# concave inside of the bronze as well as the rim and the foot.
	ring(p,.009,.56,.126,.51,BASALT)
	ring(p,.126,.51,.21,.31,LIP)
	ring(p,.21,.31,.48,.29,BRASS)
	ring(p,.48,.29,.56,.42,LIP)
	ring(p,.56,.42,.86,.667,OXIDE)
	ring(p,.86,.667,1.04,.71,BRASS)
	ring(p,1.04,.71,1.16,.732,OXIDE)
	ring(p,1.16,.732,1.22,.781,LIP)
	ring(p,1.22,.781,1.24,.69,Color("ffe291"))
	ring(p,1.24,.69,.921,.584,BRASS)
	ring(p,.921,.584,.64,.341,OXIDE)
	ring(p,.64,.341,.6,.001,Color("4e2520"))
	for i in 12:
		var angle:=i*TAU/12.
		var axis:=Vector3(cos(angle),.0,sin(angle))
		var v:=axis.cross(U)*.112
		var at:=p+axis*.703+U*.914
		g.section(at-U*.132-axis*.035,at+v,at+U*.187+axis*.031,at-v,OXIDE,LIP)

func floor_light(p:Vector3) -> Color:
	# Pool of lamplight on the worn flags. Narrower bars pick out the
	# hanging lamps along the side of the bed. No real-time light list.
	var x:=absf(p.x)
	var row:=wrapf(p.z+51.+11.5,.0,23.)-11.5
	var rear:=wrapf(x,.0,17.)-8.5
	var wick:=wrapf(p.z+11.+4.575,.0,9.15)-4.575
	var spill:=exp(-.014*Vector2(x-46.7,row).length_squared())
	spill+=.87*exp(-.012*Vector2(rear,p.z+64.65).length_squared())
	spill+=.48*exp(-.063*Vector2(x-16.,wick).length_squared())*smoothstep(-45.,-37.,p.z)*(1.-smoothstep(-11.,-3.,p.z))
	var glow:=.87*exp(-.021*Vector2(x-26.,p.z+24.).length_squared())
	var shadow:=.53+.47*smoothstep(.0,3.81,x-16.76)
	return (Color("535773")*(1.-.22*glow)+Color(1.,.52,.136,0.)*spill+Color(.53,.236,.018,0.)*glow)*shadow

func paving() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=613
	# The original foundation sits just below y=0. Cut joints show through
	# between slightly irregular slabs, below actor shadows at y=.032.
	for i in range(-18,18):
		for j in range(-19,19):
			if i>=-5 and i<5 and j>=-9 and j<9:continue
			var start:=BED+Vector3(3.*i,.007,3.*j)
			var size:=3.-rng.randf_range(.024,.046)
			var factor:=rng.randf_range(.82,1.1)
			var uv:=Vector2(rng.randf(),rng.randf())
			for v:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
				var p:=start+Vector3(v.x,.0,v.y)*size
				tiles.surface.set_uv(uv+v*.91)
				tiles.surface.set_color(floor_light(p).darkened(1.-factor))
				tiles.surface.add_vertex(p)
	for side:float in [-1.,1.]:
		var along:=R*side
		# Narrow borders of bronze and red stone, broken by lotus roundels.
		for offset:float in [17.22,17.49,24.,24.16,27.,27.19,39.]:
			var a:=BED+along*offset+U*.013-F*54.
			g.section(a,a+along*.061,a+along*.061+F*108.,a+F*108.,BRASS.darkened(.43),OXIDE)
		for i in 17:
			var p:=BED+along*25.56+F*((i-8)*6.)+U*.015
			lotus(p)
			var a:=p+F*1.62
			g.section(a,p+F*3.+R*.76,p+F*4.38,p+F*3.-R*.76,OXIDE.darkened(.32),WINE.darkened(.27))

func lotus(p:Vector3) -> void:
	for i in 24:
		var a:=i*TAU/24.
		var spoke:=Vector3(cos(a),.0,sin(a))
		var next:=Vector3(cos(a+TAU/24.),.0,sin(a+TAU/24.))
		g.section(p+spoke*1.224,p+spoke*1.28,p+next*1.28,p+next*1.224,OXIDE,BRASS)
		if i%2:continue
		var middle:=p+spoke*.69
		var edge:=spoke.cross(U)*.152
		g.section(p+spoke*.22,middle+edge,p+spoke*1.134,middle-edge,OXIDE,BRASS.darkened(.18))

func ring(p:Vector3,y:float,r:float,top:float,end:float,ink:Color,n:=24) -> void:
	for i in n:
		var a:=i*TAU/n
		var b:=(i+1)*TAU/n
		var u:=Vector3(cos(a),0.,sin(a))
		var v:=Vector3(cos(b),0.,sin(b))
		var light:=.39+.46*absf(cos(a*1.5-.61))+.15*cos(6.*a)
		var shade:=ink.darkened(1.-light)
		g.section(p+u*r+U*y,p+v*r+U*y,p+v*end+U*top,p+u*end+U*top,shade.darkened(.32),shade)

func pillar(p:Vector3,side:float) -> void:
	# A stepped plinth, fluted stone shaft, repoussé collar and capital.
	SET.box(g,p+U*.44,Vector3(9.96,.88,9.96),BASALT)
	ring(p,.88,4.86,1.24,4.031,BRASS)
	ring(p,1.24,4.03,2.43,3.63,INDIGO)
	ring(p,2.43,3.72,2.68,3.78,LIP)
	ring(p,2.68,3.63,3.41,3.06,OXIDE)
	ring(p,3.41,3.13,3.68,3.07,BRASS)
	ring(p,3.68,3.,22.,2.64,BASALT)
	for i in 16:
		var a:=i*TAU/16.
		var axis:=Vector3(cos(a),.0,sin(a))
		var edge:=axis.cross(U)
		var inset:=p+axis*3.99+U*1.42
		g.section(inset-edge*.48,inset+U*.83-axis*.24,inset+edge*.48,inset-U*.1,OXIDE,LIP)
		var foot:=p+axis*2.97+U*3.73
		var top:=p+axis*2.616+U*21.65
		g.section(foot-edge*.261,foot+edge*.261,top+edge*.223,top-edge*.223,BRASS.darkened(.4),INDIGO)
	for h:float in [4.,5.61,18.08,21.7]:
		var r:=3.22-h*.019
		ring(p,h,r,h+.174,r,BRASS)
	ring(p,21.82,2.89,24.46,5.06,OXIDE)
	SET.box(g,p+U*25.,Vector3(10.5,1.42,10.5),BASALT)
	SET.box(g,p+U*26.+R*side*.51,Vector3(8.86,1.73,23.07),INDIGO)

func bay(p:Vector3,x:Vector3,z:Vector3) -> void:
	# Two pierced galleries in each deep recess. Give each opening real
	# returns so the flame, the pillars and the dark reveals move separately.
	var left:=p-x*11.55
	var right:=p+x*11.55
	g.section(left,right,right+U*29.,left+U*29.,Color("48202b"),Color("12162a"))
	# Kumbhakarna's eye level clears the lower galleries. Above the
	# guardian's hall an open colonnade silhouettes against the night.
	for h:float in [21.,26.,28.]:
		var edge:=U*h+z*(h-19.)*.27
		g.section(left+edge,right+edge,right+edge+U*.79,left+edge+U*.79,INDIGO,OXIDE)
		g.section(left+edge,right+edge,right+edge-z*2.6,left+edge-z*2.6,BASALT,INDIGO)
	for j in range(-2,3):
		var foot:=p+U*28.72+x*j*4.58
		g.rod(foot,foot+U*13.62,.969,.688,BASALT,9)
		g.rod(foot+U*12.21,foot+U*14.46,.944,2.32,OXIDE,9)
		g.rod(foot+U*1.02,foot+U*1.48,1.21,1.12,BRASS,9)
	var crown:=U*43.
	g.section(left+crown,right+crown,right+crown+U*1.63,left+crown+U*1.63,INDIGO,BASALT)
	g.section(left+crown+U*1.63+z*2.,right+crown+U*1.63+z*2.,right+crown+U*6.,left+crown+U*6.,OXIDE,INDIGO)
	g.section(left+crown+U*1.63+z*2.,right+crown+U*1.63+z*2.,right+crown+U*1.63,left+crown+U*1.63,BRASS,BASALT)
	for height:float in [.0,10.24]:
		var ledge:=U*height+z*1.03
		g.section(left+ledge,right+ledge,right+ledge+U*.74,left+ledge+U*.74,INDIGO,OXIDE)
		g.section(left+ledge+U*.74,right+ledge+U*.74,right+ledge+U*.87,left+ledge+U*.87,OXIDE,BRASS)
		for i in range(-3,4):
			var base:=p+x*i*2.56+U*(height+.84)+z*.282
			var tint:=Color("ff963a") if height<1. else Color("5880a6")
			tint=tint.lerp(INDIGO,absf(i)*.207)
			var a:=base-x*.94
			var b:=base+x*.94
			var top:=U*(5.92-absf(i)*.93)
			g.section(a,b,b+top,a+top,tint.darkened(.12),tint.lerp(INDIGO,.82))
			for side:float in [-1.,1.]:
				var e:=base+x*.97*side+z*.816
				g.section(e-x*.152,e+x*.152,e+x*.152+top,e-x*.152+top,OXIDE,BRASS)
				g.section(e,e-z*.84,e+top-z*.84,e+top,OXIDE,INDIGO)
				g.section(e+top,e+top+U*.32,base+top+z*.816+U*1.59,base+top+z*.816+U*.89,BRASS,OXIDE)
			for j in 4:
				var v:=base+top*(.065+j*.213)+z*.212
				g.section(v-x*.958,v+U*.08,v+x*.958,v-U*.08,INDIGO,OXIDE)
	# Folded wine-red pennants are suspended in front of the stone.
	for side:float in [-1.,1.]:
		for i in 10:
			var a:=p+x*(side*8.92+.34*(i-5))+z*(1.58+.3*sin(i*1.37))
			var b:=a+x*.34+z*.3*(sin((i+1)*1.37)-sin(i*1.37))
			var edge:=a+U*(4.+absf(i-5)*.51)
			var tip:=b+U*(4.+absf(i-4)*.51)
			var color:=WINE.darkened(.17+.17*cos(i*1.37))
			g.section(edge,tip,b+U*24.,a+U*24.,color,color.darkened(.49))
			g.section(edge,tip,tip+U*.16,edge+U*.16,BRASS,LIP)

func brazier(p:Vector3) -> void:
	ring(p,.0,1.58,.32,1.42,BASALT,14)
	ring(p,.32,1.39,.58,.86,BRASS,14)
	ring(p,.58,.86,1.87,.58,OXIDE,14)
	ring(p,1.87,.57,2.34,1.46,BRASS,14)
	ring(p,2.34,1.46,2.48,1.46,LIP,14)
	for i in 13:
		var a:=i*2.39
		var at:=p+U*2.403+Vector3(cos(a),.0,sin(a))*(.28+.062*i)
		var tip:=at+U*(1.33+.54*sin(i*3.71)-.053*i)+R*.244
		var axis:=Vector3(sin(a),.0,-cos(a))
		var lit:=Color("fff39b") if i<7 else Color("ffae39")
		g.section(at-axis*.29,at+axis*.28,tip,tip-U*.11+F*.09,lit,Color("ef4b17"))
