extends RefCounted
# Shared siege field. Ground height is zero. The courtyard apron faces +Z.
# The command lane at x = -7..7 is clear from the beach to the gate.
const G=preload("res://mithila/space/dandaka/carving.gd")
const CRAFT=preload("res://mithila/space/borrowed/lanka_craft.gd")
const BANNERS:={"north":Color("a93838"),"south":Color("3b77af"),"east":Color("51a489"),"west":Color("ed9b3a")}
const SIDE:=["north","east","south","west"]
const BRASS:=Color("d79f51")
const SPARK:=Color("ffe9af")
const TIMBER:=Color("7d4d31")
const ROCK:=Color("685457")
const SHADE:=Color("4b4356")
const PLUM:=Color("6e2f43")
const U:=Vector3.UP

static func box(g,p:Vector3,size:Vector3,tint:Color) -> void:
	var a:=p-size*.5
	var b:=a+Vector3.RIGHT*size.x
	var c:=b+Vector3.BACK*size.z
	var d:=a+Vector3.BACK*size.z
	var h:=U*size.y
	var dark:=tint.darkened(.245)
	g.section(a,b,b+h,a+h,dark,tint)
	g.section(b,c,c+h,b+h,dark,tint)
	g.section(c,d,d+h,c+h,dark,tint)
	g.section(d,a,a+h,d+h,dark,tint)
	g.section(a+h,b+h,c+h,d+h,tint,tint.lightened(.085))
	if a.y>.0:g.section(a,b,c,d,dark,dark)

static func flag(g,at:Vector3,gate:String) -> void:
	var tone:Color=BANNERS.get(gate,PLUM)
	var top:=at+U*3.06
	g.rod(at,top,.038,.026,TIMBER,7)
	g.rod(top,top+U*.156,.064,.0,BRASS,7)
	g.rod(top+Vector3.LEFT*.12,top+Vector3.RIGHT*.876,.022,.022,BRASS,6)
	for i in 6:
		var a:=top+Vector3(i*.135,.0,.069*sin(i*1.15))
		var b:=top+Vector3((i+1)*.135,.0,.069*sin((i+1)*1.15))
		var c:=b-U*(1.135-.081*absf(i-2))
		var d:=a-U*(1.135-.081*absf(i-3))
		g.section(a,b,c,d,tone.lightened(.104),tone)
		g.section(d,c,c+U*.068,d+U*.068,BRASS,SPARK)
	# Different tally and colour on each side so defenders can be
	# identified even in the monochrome shots of the night battle.
	var n:=SIDE.find(gate)+1
	for i in n:
		var q:=top+Vector3(.4+(i-.5*(n-1))*.157,-.48,.099)
		g.oval(q,Vector3(.055,.113,.019),SPARK,5)

static func standard(parent:Node3D,at:Vector3,gate:String) -> Node3D:
	var g:=G.new()
	flag(g,Vector3.ZERO,gate)
	var marker:=g.finish(parent,at)
	marker.name="Standard_"+gate
	return marker

static func pavilion(g,at:Vector3,shade:Color) -> void:
	for x:float in [-1.,1.]:
		var a:=at+Vector3(x*2.32,.0,-2.12)
		var b:=a+Vector3.BACK*4.24
		var c:=b+U*1.413
		var d:=a+U*1.413
		var e:=at+Vector3(.0,2.81,-2.12)
		var f:=e+Vector3.BACK*4.24
		g.section(a,b,c,d,shade.darkened(.25),shade)
		g.section(c,d,e,f,shade,shade.lightened(.18))
		g.section(c,d,d-U*.132,c-U*.132,BRASS,shade)
		g.section(d,e,e-U*2.81,a,shade,shade.darkened(.181))
		# Turn back the two flaps to leave a shaded entrance.
		var hem:=b+Vector3.LEFT*x*.573
		var tie:=c+Vector3(-x*.831,-.488,.087)
		g.section(b,c,tie,hem,shade.darkened(.41),shade)
		g.section(c,f,tie,tie,shade.lightened(.137),shade.darkened(.24))
		for v:Vector3 in [b,c,hem,f]:
			g.rod(v,tie,.026,.016,BRASS,5)
		g.rod(c,f,.054,.051,PLUM,6)
		for i in 9:
			var left:=d.lerp(c,i/9.)+Vector3.RIGHT*x*.026
			var right:=d.lerp(c,(i+1)/9.)+Vector3.RIGHT*x*.026
			var point:=left.lerp(right,.5)-U*.298
			g.section(left,right,point,point,PLUM,BRASS)
		g.rod(a,d,.059,.046,TIMBER,6)
		g.rod(b,c,.059,.046,TIMBER,6)
		g.rod(e,f,.076,.076,TIMBER,7)
		g.rod(f,f-U*2.81,.069,.059,TIMBER,6)
		g.rod(f,at+Vector3(2.81*x,.0,3.011),.017,.017,SPARK,4)
		var peg:=at+Vector3(2.81*x,.0,3.011)
		g.rod(peg,peg+Vector3(x*.066,.318,.0),.064,.047,TIMBER,5)
		g.rod(c,c+U*.39,.072,.005,BRASS,6)
	var crest:=at+Vector3(.0,2.81,2.12)
	g.rod(crest,crest+U*.67,.092,.0,BRASS,7)
	CRAFT.lotus(g,crest,.216,8)

static func camp(parent:Node3D) -> Node3D:
	var g:=G.new()
	for s:float in [-1.,1.]:
		for row in 3:
			for file in 2:
				var p:=Vector3(s*(12.629+file*6.391),.0,-13.61+row*7.915)
				pavilion(g,p,[Color("ae6950"),Color("b08b60"),Color("978660")][(row+file)%3])
				if file==0:
					var lamp:=p+Vector3(-3.741*s,.0,1.627)
					g.rod(lamp,lamp+U*.991,.061,.046,TIMBER,6)
					g.rod(lamp+U*.891,lamp+U*1.119,.062,.198,BRASS,7)
					CRAFT.flame(g,lamp+U*1.188,.161)
		for row in 4:
			var b:=Vector3(s*8.077,.0,-15.419-row*1.31)
			g.rod(b,b+U*.433,.367,.359,TIMBER,10)
			g.rod(b+U*.402,b+U*.513,.366,.342,BRASS,10)
			g.rod(b+U*.088,b+U*.132,.372,.371,BRASS,10)
			g.rod(b+U*.471,b+U*.482,.34,.0,CRAFT.EBONY,10)
			for k in 7:
				var lean:=Vector3(cos(k*2.41),.0,sin(k*2.41))
				var a:=b+U*.471+lean*.165
				var head:=a+lean*.211+U*(1.393+.241*sin(3.06*row+k*1.271))
				g.rod(a,head,.026,.021,TIMBER,5)
				g.rod(head-U*.09,head,.037,.037,PLUM,5)
				g.rod(head,head+U*.31,.066,.0,BRASS,5)
	var out:=CRAFT.finish(g,parent,CRAFT.Place.CANVAS)
	out.name="SuvelaCamp"
	return out

static func pavilion_roof(g,p:Vector3,span:float,colour:Color) -> void:
	for s:float in [-1.,1.]:
		var a:=p+Vector3(s*span,.0,-span)
		var b:=a+Vector3.BACK*span*2.
		var c:=p+Vector3(.0,span*.822,span*.3)
		var d:=c+Vector3.FORWARD*span*.6
		g.section(a,b,c,d,colour,BRASS)
		g.rod(a,b,.074,.074,BRASS,6)
		g.rod(c,b,.089,.096,BRASS,6)
		var e:=p+Vector3(-s*span,.0,span)
		g.section(b,e,c,c,colour,colour.lightened(.148))
		g.section(a,a-Vector3.RIGHT*(s*span*2.),d,d,colour,colour.lightened(.108))
	g.rod(p+U*span*.783,p+U*span*1.187,span*.092,.012,BRASS,7)

static func watchtower(g,foot:Vector3,height:float,number:int) -> void:
	# A second, uneven roofline behind the gate. Tower windows and
	# stepped stone roofs stay in the wall batch even in the long shots.
	var size:=2.14+.41*sin(number*4.72)
	var hub:=foot+U*height
	var sides:=8 if number%3==0 else 12
	g.rod(foot,hub,size*1.293,size,SHADE,sides)
	for y:float in [-3.92,-3.51,-.49,-.179]:
		g.rod(hub+U*y,hub+U*(y+.198),size*1.13,size*1.171,BRASS if y>-.2 else ROCK,sides)
	for i in sides:
		var a:=TAU*(i+.5)/sides
		var d:=Vector3(cos(a),.0,sin(a))
		var opening:=hub+d*size*1.053-U*3.08
		var wing:=d.cross(U)*.293
		var paint:=Color(.97,.592,.172,.31) if (i+3*number)%5<=1 else CRAFT.EBONY
		g.section(opening-wing,opening+wing,opening+wing+U*1.831,opening-wing+U*1.831,paint.darkened(.53),paint)
		g.section(opening-wing+U*1.831,opening+wing+U*1.831,opening+U*2.28,opening+U*2.28,paint,paint)
		g.rod(opening+wing*2.-U*.351,opening+wing*2.+U*2.842,.12,.11,BRASS,5)
	var levels:=3+number%4
	for j in levels:
		var ledge:=hub+U*(j*.722)
		var width:=size*1.14*(1.-float(j)/levels)
		g.rod(ledge,ledge+U*.566,width,width*.76,PLUM if number%2 else ROCK,sides)
		g.rod(ledge+U*.557,ledge+U*.733,width*.76,width*.76,BRASS,sides)
	var peak:=hub+U*(levels*.722)
	g.rod(peak,peak+U*1.674,.382,.004,BRASS,8)
	g.rod(peak+U*.32,peak+U*.547,.461,.39,BRASS,8)

static func rampart(parent:Node3D,at:=Vector3(.0,.0,-35.),gate:="north") -> Node3D:
	var g:=G.new()
	for side:float in [-1.,1.]:
		for i in 6:
			var middle:=Vector3((5.91+6.*i)*side,.0,.0)
			box(g,middle+U*3.674,Vector3(6.038,7.35,3.128),ROCK if i%2 else ROCK.lightened(.066))
			for h:float in [.39,5.92,7.164]:
				box(g,middle+U*h,Vector3(6.089,.255,3.48),BRASS if h>6. else SHADE)
			for j in 4:box(g,middle+Vector3(1.53*(j-1.5),7.846,1.006),Vector3(.833,1.093,.963),ROCK)
			for j in 2:box(g,middle+Vector3(1.76*(j*2-1),4.47,1.576),Vector3(.217,1.216,.084),SHADE.darkened(.5))
			var spur:=middle+Vector3(2.88*side,.0,1.65)
			# A broken plinth grounds the masonry, outside the walkable lane.
			for step in 2:
				var raised:=middle+Vector3(.0,.097+step*.173,1.82)
				box(g,raised,Vector3(5.974,.196,1.11-step*.451),SHADE if step==0 else ROCK)
			for j in 14:
				var drift:=i*2.6+side*j*7.519
				var foot:=middle+Vector3(2.61*sin(drift),.013,2.544+.33*cos(drift*4.43))
				var r:=.083+.064*sin(3.71*drift)
				g.rod(foot,foot+U*r,r*1.47,r*.628,ROCK,5)
				g.rod(foot+U*r,foot+U*r*1.33,r*.633,.0,SHADE,5)
				for blade in 4:
					var tip:=foot+Vector3(sin(blade*2.1)*.154,.181+.152*sin(drift+blade),cos(blade*2.1)*.157)
					g.section(foot,foot+Vector3.RIGHT*.047,tip,tip,Color("283320"),Color("81833c"))
			g.rod(spur,spur+U*6.21,.787,.42,ROCK,8)
			g.rod(spur+U*5.631,spur+U*5.86,.631,.776,BRASS,8)
			for j in 6:
				var block:=middle+Vector3(j-2.5,6.688,1.655)
				box(g,block,Vector3(.328,.74,.471),ROCK.lightened(.16))
				g.rod(block-U*.616,block-U*.341,.04,.18,BRASS,5)
			if i%3==0:
				var turret:=middle+Vector3.BACK*1.664
				g.rod(turret,turret+U*8.271,2.058,1.764,ROCK,10)
				for y:float in [.241,6.448,7.971]:
					g.rod(turret+U*y,turret+U*(y+.311),2.11,2.112,BRASS,10)
				for dx:float in [-1.,1.]:
					for dz:float in [-1.,1.]:
						var column:=turret+Vector3(dx,8.208,dz)
						g.rod(column,column+U*2.172,.136,.108,BRASS,7)
				pavilion_roof(g,turret+U*10.339,2.051,PLUM)
				CRAFT.lotus(g,turret+Vector3(.0,4.21,1.946),.811,12)
				for k in 12:
					var post:=turret+Vector3(cos(TAU*k/12.),.0,sin(TAU*k/12.))*1.91
					g.rod(post+U*6.721,post+U*8.129,.176,.125,CRAFT.METAL,6)
				CRAFT.flame(g,turret+U*8.936,.411)
		var wing:=Vector3(1.469*side,3.312,1.021)
		box(g,wing,Vector3(2.883,6.644,.571),TIMBER.darkened(.171))
		for i in 4:
			box(g,wing+Vector3(.0,-2.48+1.644*i,.312),Vector3(2.891,.156,.071),BRASS)
			for j in 4:
				var stud:=wing+Vector3(.68*(j-1.5),-1.92+1.34*i,.29)
				g.rod(stud,stud+Vector3.BACK*.163,.117,.006,BRASS,6)
		CRAFT.lotus(g,wing+Vector3(.0,.043,.352),.637,10)
		for j in 2:
			var rail:=wing+Vector3(1.294*(j*2-1),-3.27,.307)
			box(g,rail+U*3.206,Vector3(.146,6.467,.127),BRASS)
		for i in range(-1,2):
			var q:=Vector3(3.288*side,.0,.829*i)
			g.rod(q,q+U*6.761,.361,.286,BRASS,9)
		flag(g,Vector3(3.272*side,8.981,.871),gate)
	box(g,Vector3(.0,7.745,.0),Vector3(8.819,2.49,4.721),PLUM)
	for h:float in [6.554,8.574,8.916]:
		box(g,Vector3(.0,h,.0),Vector3(9.141,.159,5.014),BRASS)
	for i in 13:
		var arc:=PI*i/12.
		CRAFT.lotus(g,Vector3(3.52*cos(arc),6.877+1.263*sin(arc),2.397),.227 if i!=6 else .538,8)
		var bracket:=Vector3((i-6)*.687,8.714,2.432)
		box(g,bracket,Vector3(.18,.314,.437),ROCK)
	# Roof walk is a 8.8 x 4.7 m level platform at y=9.
	for i in 9:
		var skyline:=Vector3((i-4)*7.33,.0,-15.868-7.138*(i%2))
		var height:=11.734+sin(i*2.1)*4.221
		watchtower(g,skyline,height,i)
	var out:=CRAFT.finish(g,parent,CRAFT.Place.GATE,at)
	out.name="Lanka_"+gate
	return out
