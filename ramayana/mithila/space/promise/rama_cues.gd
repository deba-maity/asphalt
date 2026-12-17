extends RefCounted
# Each beat gives onset, peak, hold and release on the recorded line,
# then outer brow, inner brow and warmth at the corners of the mouth.
# Match the voice asset so a replacement recording cannot hit an old cue.
const LISTEN:="6a69a0ca5790f2822bcd38fbd91a8dd92c0014e6a436b5d9f7e67c3f0d02c898"
const BEATS:={
	# Ask the sage about the bow (road-2)
	"cc990bfb677f49329aa35f8107605301448763ab3fde2b243edc32d65c128743":[
		Vector4(0.1,0.46,0.74,1.21), Vector3(0.39,0.035,0.01),
		Vector4(1.28,1.83,2.26,2.58), Vector3(0.16,0.115,0.105)],
	# Ask leave to lift it (janaka-2)
	"f001499afc5e532477f2b1ba73cb5a0a43fabca8eace48658a71178d4ecf7f0d":[
		Vector4(0.02,0.31,0.62,0.96), Vector3(0.225,0.097,-0.045),
		Vector4(0.92,1.27,1.95,2.47), Vector3(0.055,0.118,-0.092)],
	# Wait for her answer (wedding-2)
	"17c4f7b92e1b0d55efbd520acbfdce68cea44d461ae71b3781aeb041c952d6a4":[
		Vector4(0.03,0.29,0.58,0.92), Vector3(0.268,0.088,0.078),
		Vector4(0.79,1.29,1.99,2.43), Vector3(0.116,0.038,0.216)],
	# Tease his brother (promiseford-1)
	"f9b3e2cdf28933e26233e72388330e9d416ae86b94a44d65483125380aa2f9ae":[
		Vector4(0.18,0.64,1.01,1.46), Vector3(0.092,0.041,0.059),
		Vector4(1.26,2.01,2.57,3.01), Vector3(0.216,0.025,0.272)],
	# Ask the drummer (promisedrummer-1)
	"121f63a2b3c3e17c298ad10b32bcfa44bc6cc517ac08a72172741b8eda98e1bc":[
		Vector4(0.01,0.37,1.14,1.69), Vector3(0.342,0.053,0.068)],
	# Offer to learn (promisedrummer-3)
	"25afc333713eaa299ac03ab17c02426a90dc5ca40b4d360a1154379538a69f40":[
		Vector4(0.02,0.29,0.81,1.26), Vector3(0.075,0.102,0.103),
		Vector4(1.24,1.81,2.77,3.21), Vector3(0.263,0.017,0.191)],
	# Weigh the east road (promisechoice-1)
	"d1440fe410d98b82770677716460fce91d9a7e30681db05b3d67c6ca7fa83918":[
		Vector4(0.21,0.68,1.48,1.86), Vector3(0.237,0.113,-0.036)],
	# Catch the line (promiserope-1)
	"476ede847a40d59061de266bf4b29ed11129ca7230f26287d98e148868bd7487":[
		Vector4(0.06,0.29,0.58,0.97), Vector3(0.071,0.045,-0.083),
		Vector4(0.97,1.22,1.68,2.04), Vector3(0.042,0.093,0.095)],
	# Allow a little humour (promisestones-1)
	"a0830621046f879b4156115e5ef0db30fe3342b3295e5ecf8112028fa04cdc48":[
		Vector4(0.06,0.33,0.87,1.59), Vector3(0.18,0.041,0.018),
		Vector4(1.66,2.41,3.21,3.59), Vector3(0.13,0.02,0.221)],
	# Count the notes (promisereed-0)
	"e87bdf934ad116a56d69c0d10fad817931147d600e6b09e8039fc763dfe84ba4":[
		Vector4(0.01,0.32,0.91,1.31), Vector3(0.35,0.062,0.022),
		Vector4(1.64,2.42,3.02,3.56), Vector3(0.02,0.184,-0.068)],
	# See how the channel drains (promisegates-1)
	"d7dd8612e1ea2cf21c0056bc6751a827c55ca12de1bcc286242d66a6e335d8f1":[
		Vector4(0.17,0.48,1.34,1.86), Vector3(0.127,0.128,-0.091),
		Vector4(2.01,2.77,3.71,4.32), Vector3(0.193,0.018,0.098)],
	# Give him the credit (promisesister-3)
	"4d59aa3b6319acbcdabd462ff291d6e97371e79440c6bfd4299515c94a20317e":[
		Vector4(0.1,0.59,1.4,1.88), Vector3(0.115,0.031,0.255)],
	# Register the welcome (promisethreshold-1)
	"5e0baccea7766cf9c73501f715d68d76629e6109bd5081af3839e8a8b2b4e7c5":[
		Vector4(0.06,0.39,0.86,1.2), Vector3(0.09,0.123,0.002),
		Vector4(1.19,1.58,2.13,2.57), Vector3(0.291,0.014,0.228)],
	# Notice the ox (promisepotter-1)
	"d22d0f67c138f894da0b5a178dd189be0336095868bbfb778a037747463fe4da":[
		Vector4(0.05,0.46,0.77,1.29), Vector3(0.096,0.108,-0.072),
		Vector4(1.51,2.38,2.77,3.28), Vector3(0.264,0.042,0.035)],
	# Follow the thread (promiseweaver-1)
	"0581b31503abd94aaac857873fad5644a03d514a2d168aa1999116f0c0def7d3":[
		Vector4(0.28,0.75,1.13,1.67), Vector3(0.092,0.072,0.009),
		Vector4(1.72,2.13,2.7,3.08), Vector3(0.107,0.017,0.218)],
	# Close the eyes to listen (promisedrums-1)
	"6a69a0ca5790f2822bcd38fbd91a8dd92c0014e6a436b5d9f7e67c3f0d02c898":[
		Vector4(0.08,0.31,0.68,1.34), Vector3(0.063,0.046,0.028),
		Vector4(1.85,2.92,3.92,4.54), Vector3(0.106,0.018,0.17)],
	# Test the spring (promiseshade-2)
	"979e15477c63711dae42b8aa859ec982ac46f7ccb6f5805d24a78fa5db738ba0":[
		Vector4(0.1,0.47,0.79,1.16), Vector3(0.179,0.024,0.067),
		Vector4(1.21,1.68,2.14,2.63), Vector3(0.09,0.119,-0.026)],
	# Encourage the musicians (promisewelcome-1)
	"6646bfe75bd63de3f762f73206b60a3fb12493c78f028bfd5a89e728efce1b5a":[
		Vector4(0.06,0.52,1.48,1.93), Vector3(0.069,0.036,0.121),
		Vector4(1.94,2.67,3.47,3.88), Vector3(0.117,0.031,0.229)],
	# Ask for the song (promisepalace-1)
	"43955e76f0a3123f59906ff368e656afb55d005677289b319e03c56263685ffa":[
		Vector4(0.12,0.47,0.91,1.36), Vector3(0.248,0.093,0.051),
		Vector4(1.19,1.61,2.13,2.64), Vector3(0.113,0.047,0.186)],
	# Find the reflection (promisepool-1)
	"847cf7711e29aabbeac3ec327404396a77629729fded15e3941545163dc3343e":[
		Vector4(0.01,0.29,0.53,0.96), Vector3(0.319,0.023,0.046),
		Vector4(1.31,2.1,2.79,3.55), Vector3(0.092,0.12,0.018)],
	# Recognise the pattern (promisesun-1)
	"a5259c6b69315d88d75eeefec6b28e718ec310d843dd7204556fefd0831a333b":[
		Vector4(0.2,0.66,1.24,2.01), Vector3(0.091,0.075,0.007),
		Vector4(2.21,2.79,3.42,4.11), Vector3(0.251,0.012,0.113)],
	# See a little night in the garden (promiselotus-0)
	"821d3c8bc45d2a50bd5c1c7daadeda2e52564e5c3b97382090fb0707e1e64668":[
		Vector4(0.1,0.64,1.58,2.13), Vector3(0.065,0.071,0.045),
		Vector4(2.31,3.24,4.62,5.37), Vector3(0.119,0.051,0.242)],
	# Recall the brother and sister (promisecourt-1)
	"48b6a3ddd9afb3f326e388278c655f153e821a2a2d5dbbb952b39b0e3d039305":[
		Vector4(0.03,0.36,1.23,1.7), Vector3(0.074,0.121,-0.065),
		Vector4(1.83,2.82,3.81,4.29), Vector3(0.046,0.138,0.128)],
	# Prepare a way for his father (promiseevening-1)
	"ca2613cb15185c5312b530c2e110861df71dc71f1ac2d39aebb91b5db0569fb2":[
		Vector4(0.03,0.51,1.43,1.85), Vector3(0.147,0.031,0.153),
		Vector4(2.03,2.77,3.7,4.21), Vector3(0.128,0.078,-0.017)],
	# Search the pattern (promiseflowers-1)
	"b7b128c81a8bd1406eca09bac78ec3305aa1314d82b9f3ab1cfb5b318230f953":[
		Vector4(0.39,0.85,1.72,2.26), Vector3(0.252,0.135,-0.06)],
	# Answer his father quietly (promisefather-1)
	"1014535b30e030f1d6e07b14a4f2e5f0836c1effb6d79e22c563f89b9f83b437":[
		Vector4(0.03,0.5,1.01,1.47), Vector3(0.024,0.194,-0.105),
		Vector4(1.39,1.72,2.05,2.49), Vector3(0.031,0.117,-0.018)],
	# Invite his father along (promiseescort-1)
	"7dfbe1ad9e877da8a63bdb0134b623f605a6265fa86866eef91467accdb2b436":[
		Vector4(0.09,0.42,0.99,1.45), Vector3(0.12,0.075,0.064),
		Vector4(1.45,2.21,2.96,3.56), Vector3(0.181,0.02,0.258)],
	# Follow the line of lamps (promiselamps-1)
	"ad65d7b901785e56c1fee30477eab5e635f29f77a2c828db89bfea6505ab7f0d":[
		Vector4(0.08,0.46,1.13,1.78), Vector3(0.081,0.063,0.048),
		Vector4(1.7,2.29,2.8,3.2), Vector3(0.124,0.017,0.149)],
	# Remember the tune (promisequiet-1)
	"28b397b4d0cb15da959221c31a69cdc8820b5c171b6fb15e29a6ebd34065191d":[
		Vector4(0.01,0.35,1.15,1.63), Vector3(0.061,0.045,0.19),
		Vector4(1.76,2.37,3.64,4.21), Vector3(0.047,0.113,0.042)],
	# Recognise the joke (promisehome-1)
	"246511812a038f1e942d605753381a5c1b43616feac29d37d875c86d45049d94":[
		Vector4(0.08,0.46,0.88,1.26), Vector3(0.222,0.127,0.021),
		Vector4(1.15,1.63,2.15,2.58), Vector3(0.129,0.011,0.278)],
	# Listen before the next step (promisevow-2)
	"ed486bf84a6cb19850f85f44ba2038035bd9d5b51e10c45965f0aed9db50312d":[
		Vector4(0.03,0.31,1.09,1.48), Vector3(0.051,0.154,-0.084),
		Vector4(1.54,2.4,3.37,3.82), Vector3(0.101,0.058,0.148)]
}

static func sample(track:Array,t:float) -> Vector3:
	var value:=Vector3.ZERO
	for i in range(0,track.size(),2):
		var beat:Vector4=track[i]
		if t<=beat.x or t>=beat.w:continue
		var weight:=smoothstep(beat.x,beat.y,t)*(1.-smoothstep(beat.z,beat.w,t))
		var amount:Vector3=track[i+1]
		value+=amount*weight
	return value
