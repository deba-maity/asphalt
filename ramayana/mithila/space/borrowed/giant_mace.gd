extends RefCounted

# The head is several metres across in the rescue sequence. Shape the
# grip, hammered bands, recessed petals and bosses in the same surface.
const Carving = preload("res://mithila/space/dandaka/carving.gd")
const IRON := Color("3a2b30")
const BRONZE := Color("935332")
const RIM := Color("d58b42")
const EDGE := Color("f4c476")
const DARK := Color("301c20")

static func turn(g, y: float, end_y: float, r: float, top: float, ink: Color) -> void:
	g.rod(Vector3.UP*y, Vector3.UP*end_y, r, top, ink, 48)

static func band(g, y: float, height: float, r: float, thickness: float) -> void:
	var edge := minf(thickness*.41,height*.24)
	turn(g,y,y+edge,r,r+thickness,BRONZE)
	turn(g,y+edge,y+height-edge,r+thickness,r+thickness,RIM)
	turn(g,y+height-edge,y+height,r+thickness,r,EDGE)

static func grip(g: Carving, windings: int) -> void:
	turn(g,-1.12,-.94,.0,.22,BRONZE)
	turn(g,-.94,-.81,.22,.149,RIM)
	band(g,-.84,.129,.15,.054)
	for i in windings:
		var y := -.78 + .108*i
		turn(g,y,y+.042,.15,.16,Color("743928"))
		turn(g,y+.042,y+.108,.16,.15,Color("442222"))

# Only the recovered grip stands in the hall. Match the giant's actual
# hand scale and seat its broken end in a low bronze socket.
static func relic(parent: Node3D) -> Node3D:
	var g := Carving.new()
	grip(g, 6)
	turn(g,-.17,-.08,.161,.177,DARK)
	band(g,-.136,.064,.172,.035)
	turn(g,-.072,.0,.197,.246,BRONZE)
	band(g,-.045,.044,.231,.018)
	return g.finish(parent)

static func build(parent: Node3D) -> Node3D:
	var g := Carving.new()
	turn(g,-.93,3.11,.149,.161,Color("522722"))
	grip(g, 23)
	for y:float in [1.684,1.862,2.34]: band(g,y,.129,.15,.054)
	turn(g,2.44,2.91,.164,.41,BRONZE)
	turn(g,2.91,3.42,.41,.882,IRON)
	band(g,2.89,.127,.39,.132)
	band(g,3.187,.131,.662,.14)
	# Each vertical flute curls into the collar at both ends.
	var rings := [Vector3(3.238,.65,.0), Vector3(3.482,.872,.081),
		Vector3(3.766,.926,.143), Vector3(4.223,.926,.143),
		Vector3(4.585,.841,.094), Vector3(4.806,.603,.0)]
	for i in 16:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/16.)
		for j in 8:
			var a := radial.rotated(Vector3.UP, (j-4.)*TAU/128.)
			var b := radial.rotated(Vector3.UP, (j-3.)*TAU/128.)
			var u := .5-.5*cos(j*PI*.25)
			var v := .5-.5*cos((j+1)*PI*.25)
			for k in rings.size()-1:
				var base: Vector3 = rings[k]
				var tip: Vector3 = rings[k+1]
				var shade := .76 if j in [3,4] else .26 if j in [2,5] else .0
				var pigment := IRON.lerp(BRONZE,shade)
				g.section(Vector3.UP*base.x+a*(base.y+base.z*u),
					Vector3.UP*base.x+b*(base.y+base.z*v),
					Vector3.UP*tip.x+b*(tip.y+tip.z*v),
					Vector3.UP*tip.x+a*(tip.y+tip.z*u),
					pigment.darkened(.22 if k%2==0 else .0),pigment.lightened(.057))
		var boss := radial*1.102+Vector3.UP*4.
		g.rod(boss-.033*radial,boss+.011*radial,.103,.103,DARK,12)
		g.rod(boss+.011*radial,boss+.055*radial,.098,.075,EDGE,12)
		g.rod(boss+.055*radial,boss+.092*radial,.075,.0,BRONZE,8)
	band(g,3.391,.084,.79,.072)
	band(g,3.831,.069,1.044,.05)
	turn(g,3.89,4.11,1.087,1.087,BRONZE)
	band(g,4.105,.069,1.044,.05)
	band(g,4.572,.088,.844,.099)
	turn(g,4.647,4.833,.858,.613,BRONZE)
	band(g,4.796,.117,.581,.077)
	turn(g,4.91,4.98,.61,.36,IRON)
	turn(g,4.98,5.092,.36,.0,RIM)
	var weapon := g.finish(parent)
	var surface := weapon.material_override as StandardMaterial3D
	surface.metallic = .33
	surface.roughness = .41
	return weapon
