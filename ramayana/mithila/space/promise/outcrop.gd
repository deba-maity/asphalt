extends RefCounted

# A tilted block of banded gneiss, cut back unevenly by the weather.
# The same stripe crosses adjacent facets. Loose blocks below the central
# outcrop are embedded beneath the actual ground at the centre of the site.
const STONE:=3./255.
const FROST:=4./255.

static func layer(m,origin:Vector3,turn:float,size:Vector3,dye:Color,major:bool,cold:bool) -> void:
	var start:int=m.points.size()
	var sides:=12 if major else 6
	var courses:=[Vector2(1.12,-.96),Vector2(.976,.23),Vector2(.783,.53),
		Vector2(.701,.587),Vector2(.344,.915)] if major else [
		Vector2(1.17,-1.45),Vector2(.931,.26),Vector2(.829,.73),Vector2(.617,.878)]
	var angle:=2.719*turn
	var axis:=Vector3(cos(angle),.0,sin(angle))
	var shift:=Vector3(sin(turn),.0,cos(turn))*.318
	var tag:=FROST if cold else STONE
	var offset:=.067*sin(turn*4.13)
	for i in sides:
		var a:=TAU*i/sides+turn
		var ray:=Vector3(cos(a),.0,sin(a))
		var facet:=1.+.126*sin(a*4.+turn)+.095*sin(6.*a+1.631*turn)
		var lean:=.159*ray.dot(axis)+.072*cos(a*3.-turn)
		for j in courses.size():
			var k:Vector2=courses[j]
			var rise:=k.y+lean+.042*cos(a*2.7+j*2.83)
			var erosion:=facet+.107*sin(turn+j*3.81+a*1.41)
			var p:=ray*(k.x*erosion)+shift*maxf(.0,k.y)
			p.y=rise
			m.points.append(origin+p*size)
			var shade:=.518+.471*clampf(k.y+.167,.0,1.)+.074*cos(a*4.27+turn)
			if j==2:shade*=.733
			m.colours.append(Color(dye*shade,tag))
			m.uv.append(Vector2(k.y,offset))
			if j==0:continue
			var left:=start+i*courses.size()+j
			var right:=start+((i+1)%sides)*courses.size()+j
			m.indices.append_array(PackedInt32Array([left-1,left,right-1,right-1,left,right]))
	var apex:int=m.points.size()
	m.points.append(origin+(shift+Vector3.UP*(.971+offset))*size)
	m.colours.append(Color(dye,tag))
	m.uv.append(Vector2(1.,offset))
	for i in sides:
		var left:=start+(i+1)*courses.size()-1
		var right:=start+((i+1)%sides+1)*courses.size()-1
		m.indices.append_array(PackedInt32Array([left,apex,right]))

static func build(m,identity:int,cold:bool) -> void:
	var seed:=identity*2.74+.919
	var dye:=Color("727483").lerp(Color("bc8f65"),.371+.337*cos(seed))
	if cold:dye=dye.lerp(Color("636670"),.69)
	layer(m,Vector3.ZERO,seed,Vector3(1.,1.,.743+.117*sin(seed)),dye,true,cold)
	for i in 4:
		var a:=seed+i*1.643+.231*cos(1.772*seed+i*4.311)
		var ray:=Vector3(cos(a),.0,sin(a))
		var foot:=ray*(.736+.119*cos(3.173*a))
		var size:=Vector3(.427+.074*sin(4.199*a),.478+.219*sin(a*2.28),.361+.09*cos(2.187*a))
		layer(m,foot,2.842*a,size,dye*.864,false,cold)
