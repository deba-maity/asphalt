extends RefCounted
# Each action exposes a cause in the 3D scene. A flank puts the wheel
# beyond a horse. Crossing the line gets Sita clear of the shot. After a
# committed attack the opponent no longer follows the archer's movement.
const FLOW:={
	"rescue":[["Move to the right. Shoot clear of Sita.",2.7,0.]],
	"spear":[["Step left of the spear. Shoot the binding.",-2.82,.0],
		["Cross its reach and split the shaft.",2.61,-.46]],
	"antlers":[["Meet the charge on your left.",-2.7,.0],["Cut off the charge on the right.",2.63,.0],
		["Turn back towards the third deer.",.0,-1.42]],
	"vines":[["Move left to find the coil by the roots.",-3.36,-.49],
		["Cross to the right bank. Take the far end next.",3.176,-.817],
		["Step out on the stones to see the last coil.",.426,-4.23]],
	"intercept":[["Move forward into her path, then shield Sita.",-.74,-2.71]],
	"fourteen":[["Flank the lances from your left. Shoot as they rise.",-2.72,.0],
		["Move right. Loose a volley along both ranks.",2.73,.0]],
	"flank":[["Beat the scout to your left.",-3.12,-.78],["Hold the centre against the second wave.",.0,.0],
		["Break out past the right flank.",3.13,-1.36]],
	"gandharva":[["Follow the standard on your right.",3.08,.0],
		["Turn as a second line closes from the left.",-2.83,-.81],
		["Find the opening. Release the Gandharva weapon.",.0,-2.18]],
	"axle":[["Get clear of the horses.",.0,.0],
		["Turn left and break Dushana’s bow.",-3.16,.0],
		["Strike the rim as it turns towards you.",2.88,-1.13],
		["Cross back under the cart and break the axle.",-.36,-2.19]],
	"club":[["Step inside Dushana’s reach. Counter his swing.",.0,-2.414]],
	"commanders":[["Mahakapala   ·   Step outside the trident.",-3.26,.4],
		["Sthulaksha   ·   Close inside the sword arm.",.0,-2.26],
		["Pramathi   ·   Make room for the axe to pass.",3.22,.94]],
	"storm":[["Take the first gap on the left.",-3.17,.0],["Keep moving. Turn right under the arrows.",3.38,-1.14],
		["The path is open. Send the five thousand.",.0,-2.34]],
	"captains":[["Watch the left standard. Four captains advance.",-3.37,-.8],
		["Beat the four approaching on your right.",3.44,.0],
		["Meet the last four at the centre.",.0,-1.91]],
	"circuit":[["Take the pennant as the chariot comes round.",-3.34,-1.18],
		["Get clear of the horses.",.0,.0],
		["Follow Trishira around to the right. Strike the pin.",3.35,.23],
		["Aim low at the axle. Stop the next circuit.",-.13,-1.95]],
	"triple":[["Turn aside the first arrow on the left.",-2.91,.0],
		["Clear the second line on your right.",3.09,.0],["Move inside his final shot. Answer him.",.0,-1.66]],
	"wheel":[["Turn Agastya’s bow on the standard.",2.83,.0],
		["Get clear of the horses.",.0,.0],
		["Move left and cut the harness at the crossbar.",-3.06,.0],
		["Shoot out the pin on the near wheel.",.0,-1.76],
		["Turn with the cart and break the wheel.",2.96,.26]],
	"mace":[["Move across Khara. Take the mace in flight.",2.59,-.44]],
	"tree":[["Sidestep the roots on the left.",-2.81,.0],["Cross right and split the falling trunk.",2.88,.0]],
	"last":[["Find a line at the edge of the broken wheel.",-2.67,.14],
		["Step back into the open. Release Indra’s arrow.",.0,-1.97]]}
const OPEN:=["mace","tree","gandharva","last","storm","fourteen","captains","triple","spear","circuit","axle","commanders","flank","wheel","antlers"]
const ARMOUR:={"axle":"Strike the bronze rim","circuit":"Take the near wheel","wheel":"Strike while the team is turning",
	"rescue":"Sita is clear. Take the shot.","triple":"Answer Trishira","mace":"Break the mace","tree":"Cut the sala",
	"spear":"Split the shaft","antlers":"Turn the charge","commanders":"Counter the rush","last":"Loose the arrow"}
const ERRORS:={
	"grip":"Pull together when the two rings touch.",
	"club":"Move close before the weapon falls.",
	"intercept":"Step into her path before she reaches Sita.",
	"barrage":"Roll as the arrows leave the bow."
}
const HEIGHTS:={"commanders":.66,"triple":.60,"storm":.71,"tree":.64,"mace":.61,"wheel":.63,"last":.751}

static func count(key:String) -> int:
	return FLOW[key].size() if key in FLOW else 0

static func mark(key:String,i:int) -> Vector2:
	if not key in FLOW:return Vector2.ZERO
	var line:Array=FLOW[key][mini(i,count(key)-1)]
	return Vector2(line[1],line[2])

static func help(key:String,i:int) -> String:
	if not key in FLOW:return ""
	return FLOW[key][mini(i,count(key)-1)][0]

static func opening(key:String,attempts:int) -> float:
	if key not in OPEN and key not in ["grip","intercept","club"]:return .0
	var first:float=HEIGHTS.get(key,.517)
	return maxf(.274,first-.067*attempts)
