extends RefCounted
# Pushpaka, with a stepped central pavilion, lotus eaves and paired hamsas.
# The same floor, stairs and open rear entrance serve both landings.
const G=preload("res://mithila/space/dandaka/carving.gd")
const SET=preload("res://mithila/space/borrowed/embassy_set.gd")
const RANGE=preload("res://mithila/space/borrowed/summit_range.gd")
const GOLD:=Color("ebb047")
const LEAF:=Color("ffe689")
const DARK:=Color("743738")
const COPPER:=Color("b16029")
const IVORY:=Color("ffeed5")
const SEA:=Color("277a80")
const FIG:=Color("447849")
const BARK:=Color("794532")
const LOWER:=Color("7c9254")
const FERN:=Color("355c45")
const U:=Vector3.UP
const L:=Vector3.LEFT
const B:=Vector3.BACK
const DECK_HEIGHT:=.824

static func roof(g,p:Vector3,span:float,h:float,tint:Color) -> void:
	g.rod(p,p+U*.093,span*1.03,span,GOLD,12)
	g.rod(p+U*.083,p+U*h,span,.181*span,tint,12)
	for i in 12:
		var a:=i*TAU/12.
		var dir:=Vector3(sin(a),.0,cos(a))
		g.rod(p+dir*span,p+U*h+dir*span*.17,.056,.023,LEAF,6)
		g.rod(p+dir*span,p+dir*span-U*.189,.014,.032,GOLD,4)
		g.rod(p+dir*span-U*.19,p+dir*span-U*.273,.056,.089,LEAF,7)
	g.rod(p+U*h,p+U*(h+.293),.178,.091,GOLD,9)
	g.rod(p+U*(h+.279),p+U*(h+.548),.117,.0,LEAF,8)

static func hamsa(g,p:Vector3,s:float) -> void:
	g.oval(p,Vector3(.298,.366,.732),IVORY,7,-.29)
	var start:=p-B*.438
	for i in 10:
		var a:=i*.108
		var end:=p-B*(.557+.153*sin(a*TAU))+U*a
		g.rod(start,end,.143-.061*a,.143-.065*a,IVORY,8)
		if i==5:g.rod(start,start+U*.05,.139,.138,GOLD,8)
		start=end
	g.oval(start,Vector3(.119,.133,.224),IVORY,8)
	g.rod(start-B*.117,start-B*.414-U*.109,.093,.016,COPPER,7)
	g.oval(start-L*(s*.112)-B*.044,Vector3.ONE*.033,DARK,5)
	for i in 7:
		var tip:=p-L*s*(.597+.149*i)+B*(.19+i*.217)+U*(.11+.172*i)
		g.rod(p+B*(.721-.17*i),tip,.191,.023,IVORY if i%2 else LEAF,7)
		g.rod(tip,tip+B*.211+U*.137,.041,.001,GOLD,6)

static func ship(parent:Node3D,at:Vector3) -> Node3D:
	var g:=G.new()
	var size:=Vector3(8.28,.137,10.27)
	for k in 4:
		SET.box(g,U*(-.069-.165*k),size-Vector3(.473,.0,.548)*k,[GOLD,DARK,LEAF,COPPER][k])
	SET.box(g,U*.014,Vector3(7.83,.028,9.94),Color("ac4237"))
	for k in 3:
		var r:=3.73-.103*k
		for side:float in [-1.,1.]:
			SET.box(g,Vector3(r*side,.031,.0),Vector3(.042,.021,9.64),LEAF)
			SET.box(g,Vector3(.0,.031,(r+.984)*side),Vector3(2.*r,.021,.037),LEAF)
	for k in 24:
		var d:=Vector3(sin(TAU*k/24.),.0,cos(TAU*k/24.))
		g.rod(d*.36+U*.041,d*1.419+U*.041,.081,.0,GOLD if k%2 else IVORY,5)
	for k in 5:
		var p:=Vector3(.0,-.084-.161*k,5.231+.278*k)
		SET.box(g,p,Vector3(2.377,.163,.393),GOLD if k%2 else COPPER)
		SET.box(g,p+U*.082,Vector3(1.771,.018,.331),DARK)
	for s:float in [-1.,1.]:
		hamsa(g,Vector3(3.973*s,.384,-4.271),s)
		for j in 10:
			var p:=Vector3(3.96*s,.0,-4.721+j*1.047)
			g.rod(p,p+U*.616,.071,.046,LEAF,7)
			if j<9:g.rod(p+U*.589,p+U*.589+B*1.046,.054,.054,GOLD,7)
			if j in [0,3,6,9]:
				var top:=p+U*2.731
				g.rod(p,top,.114,.077,COPPER,8)
				for k in 4:
					var collar:=p+U*(.155+.744*k)
					g.rod(collar,collar+U*.119,.144,.119,LEAF,8)
				roof(g,top,.797,.653,SEA)
				if j<9:
					var last:=top
					for n in range(1,12):
						var t:=n/11.
						var next:=top+B*t*3.141-U*(.8*t*(1.-t)+.069)
						g.rod(last,next,.052,.052,LEAF if n%2 else GOLD,6)
						last=next
		for x in [1.841,2.931]:
			var p:=Vector3(s*x,.0,-3.671)
			g.rod(p,p+U*3.168,.131,.088,GOLD,9)
			g.rod(p+U*2.861,p+U*3.218,.125,.267,LEAF,9)
		var pole:=Vector3(s*2.979,.0,-4.723)
		g.rod(pole,pole+U*4.38,.046,.029,GOLD,7)
		g.section(pole+U*4.38,pole+U*3.719,pole+U*3.893+B*1.9,pole+U*3.893+B*1.9,DARK,GOLD)
	for k in 3:roof(g,Vector3(.0,3.134+.886*k,-3.357),3.239-.811*k,1.161-.112*k,DARK if k%2==0 else SEA)
	return g.finish(parent,at)

static func tree(g,p:Vector3,height:float,seed:int,fruit:=false) -> void:
	g.rod(p,p+U*height*.71,height*.069,height*.028,BARK,5)
	for k in 4:
		var a:=k*2.232+seed
		var pitch:=.72+.192*sin(1.66*seed+k*1.293)
		var at:=p+Vector3(cos(a)*.221,pitch,sin(a)*.221)*height
		g.rod(p+U*height*.362,at,.04*height,.008*height,BARK,4)
		g.oval(at,Vector3(.322,.283,.317)*height,FIG.lightened(.061*k),4)
		if fruit:
			for j in 5:
				var offset:=Vector3(sin(a+j*1.48),-.846,cos(a+j*1.48))*.216*height
				g.oval(at+offset,Vector3(.078,.106,.084),GOLD if j%2 else Color("df6337"),4)

static func house(g,p:Vector3,s:float) -> void:
	SET.box(g,p+U*.49*s,Vector3(1.78,.98,1.53)*s,Color("d1a15b"))
	SET.box(g,p+U*.415*s+B*.779*s,Vector3(.435,.83,.025)*s,DARK)
	g.rod(p+U*.891*s,p+U*1.77*s,1.368*s,.378*s,BARK,7)
	g.rod(p+U*1.67*s,p+U*1.912*s,.478*s,.078*s,GOLD,7)

static func coast(g,sky) -> void:
	for side:float in [-1.,1.]:
		var p:=Vector3(side*20.,.0,-10.)
		sky.island(g,p,7.622,4.272,side<.0)
		for k in 5:
			var stone:=p+Vector3(side*5.,.0,4.221*k-7.273)
			sky.island(g,stone,4.334,1.553+sin(k*1.49))
			if side>.0:tree(g,stone+U*2.124,1.837+k*.289,k)
			else:roof(g,stone+U*2.739,1.742,2.17,GOLD)
	for k in 49:
		var f:=k/48.
		var p:=Vector3(34.*f-17.,.28,-10.+3.618*sin(PI*f))
		g.rod(p-U*.738,p+U*.219,1.364,.943,Color("897765"),7)
		for side:float in [-1.,1.]:
			var edge:=p+B*.784*side
			g.rod(edge-U*.581,edge+U*(.28+.101*sin(k)),.581,.381,Color("bcad82"),6)
		if k%5==2:
			var pole:=p-B*.718
			g.rod(pole,pole+U*1.427,.024,.024,BARK,5)
			g.section(pole+U*1.427,pole+U*1.171,pole+U*1.021-L*.638,pole+U*1.021-L*.638,GOLD,DARK)

static func land(g,which:String) -> void:
	for k in 20:
		var p:=Vector3(-51.+k*5.31,.0,-32.-7.*sin(k*2.71))
		RANGE.mountain(g,p,6.743+2.71*absf(sin(k*1.371)),8.18+5.38*cos(k*.573),k,FERN)
	if which=="kishkindha":
		for sign_x:float in [-1.,1.]:
			for k in 6:
				var pos:=Vector3(sign_x*(14.+sin(k*3.901)*5.),.0,k*6.-18.)
				var rise:=5.761+3.443*cos(k*1.993+sign_x)
				RANGE.mountain(g,pos,5.781,rise,k,LOWER)
				roof(g,pos+U*rise*.817,1.532,1.182,DARK)
		g.rod(Vector3.DOWN,Vector3.UP*1.221,12.211,9.648,LOWER,16)
		g.rod(Vector3.UP*1.221,Vector3.UP*1.293,6.811,6.793,Color("debf78"),16)
	else:
		for j in 3:
			var foot:=Vector3(-15.+j*15.,.0,-12.+7.*(j%2))
			g.rod(foot-U*2.,foot+U*1.057,9.573,7.177,LOWER,12)
			for k in 15:
				var a:=TAU*k/15.
				tree(g,foot+Vector3(sin(a)*5.87,1.057,cos(a)*5.87),1.72+.557*sin(j+k*2.291),k)
			if j==0:
				RANGE.mountain(g,foot,4.28,4.776,11,FERN)
				tree(g,foot+U*3.717,3.254,1)
			elif j==1:
				var nest:=foot+U*1.084
				g.rod(nest,nest+U*1.828,1.163,.261,Color("917155"),6)
				for side:float in [-1.,1.]:
					g.rod(nest+U*1.821,nest+U*2.442+L*side*1.402,.363,.023,IVORY,7)
			else:house(g,foot+U*1.057,2.157)
