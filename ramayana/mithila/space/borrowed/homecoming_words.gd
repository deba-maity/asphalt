extends RefCounted

# Lines spoken on the way home are original captions. The village lamp,
# memorial stops and the way a message is told respond to the player's journey.
const LINES:={
	"departure":[
		["Vibhishana","Pushpaka will carry you north. Stay another day and let me honour my guests."],
		["Rama","I can think of nothing but Bharata waiting for us. Come with me to Ayodhya instead."],
		["Sita","Call Sugriva too. There is room for everyone who made this journey possible."]],
	"span0":[
		["Rama","There is the shore of Lanka. You can see the causeway all the way to the mainland."],
		["Sita","I kept looking out between the branches of the ashoka tree, wishing I could see that shore."]],
	"span1":[
		["Nala","That bend is where the tide met our line. The sea gave us a place to build."],
		["Rama","A stone at a time. Now we cross in the length of a breath."]],
	"span2":[
		["Sita","On the way here I could call to no one. Now I hear all of you around me."]],
	"kishkindha":[
		["Sita","There is Kishkindha. Rama, I would like Tara and the other women to come to Ayodhya with us."],
		["Rama","Then we will put down here. Sugriva, will you take word to them?"]],
	"join":[
		["Tara","We heard the sound and came out to the ridge. The whole city is looking up."],
		["Sita","Come sit with me. I would like to know you before we reach my home."]],
	"memories0":[
		["Rama","Where the stream leaves the lake, Hanuman first came to us as a stranger."],
		["Hanuman","I had so many questions prepared. I forgot half of them."]],
	"memories1":[
		["Sita","There. That is the place Jatayu came down to defend me."],
		["Rama","We tended him as we would have tended our own father."]],
	"memories2":[
		["Sita","The roof Lakshmana made is still there, beside the river."],
		["Lakshmana","You asked for a place with flowers. I remember choosing that bend."]],
	"blessing":[
		["Rama","Bharadvaja, is there peace at home? What of my brother and our mothers?"],
		["Bharadvaja","Your brother lives simply outside the city. He has kept your sandals before him all this time."],
		["Rama","Then grant me a kindness. Let every tree along our road bear fruit for the company."],
		["Bharadvaja","Go and see what has ripened, even out of season."]],
	"fruit":[
		["Sita","Take some for the ones still coming down the path."],
		["Tara","I can hear them finding the fruit already."]],
	"commission":[
		["Rama","Hanuman, go before us. Give my love to Guha on the Ganga, then find Bharata."],
		["Rama","Tell him everything. Look at his face when he hears I am coming."],
		["Rama","If he has come to love ruling, let him keep the kingdom. I want my brother happy."],
		["Hanuman","I will listen as carefully as I speak."]],
	"landing":[
		["Ferryman","For Guha? Take the bend uphill and look for his old camp."],
		["Hanuman","Will you take word to the other boats? Rama is coming back."]],
	"guha":[
		["Hanuman","Guha, your friend Rama is near. He sends his love to you and to your people."],
		["Guha","The night he crossed I stood awake with Lakshmana. Is he safe too?"],
		["Hanuman","Yes, and Sita. They will all be here tomorrow."],
		["Guha","Go north, past the woods and the fields. Find the smoke of Nandigrama before the towers of the city."]],
	"disguise":[
		["Hanuman","A traveller on foot will find him as he is, before the court can assemble."]],
	"seat":[["Hanuman","The sandals occupy the royal seat. Bharata sits below them."]],
	"paper":[["Hanuman","A farmer’s petition bears Rama’s name, as if he never left."]],
	"keeper":[["Hanuman","His hair is matted and his clothes are bark. He has kept the same vow as his brother."]],
	"greetingR":[
		["Hanuman","Bharata, your brother lives. Rama is coming home. He asked after you before anyone else."],
		["Bharata","Say it again. Where is he? And where are Sita and Lakshmana?"],
		["Hanuman","All three are safe at Bharadvaja’s hermitage."]],
	"greetingF":[
		["Hanuman","Sita and Lakshmana have come through the forest. Rama is with them, a day from home."],
		["Bharata","All three? Is my brother really coming back?"],
		["Hanuman","Yes. Your brother sent me to ask after you."]],
	"gratitude":[
		["Bharata","Come here, whoever you are. How could I ever repay such news?"],
		["Hanuman","My name is Hanuman. I came to Rama as Sugriva’s messenger."],
		["Bharata","How did a son of Dasharatha and the vanaras become friends? Tell me everything."]],
	"alliance":[
		["Hanuman","I found the brothers by Lake Pampa, following the trail of the one who took Sita."],
		["Hanuman","Rama and Sugriva made a pact by the fire. After Sugriva regained his kingdom, we searched in every direction."]],
	"ashoka":[
		["Hanuman","I crossed the sea and found Sita in a grove under guard. She sent a jewel and a memory only Rama could know."],
		["Bharata","She found a way to reach him. Even from across the sea."]],
	"causeway":[
		["Hanuman","Nala led us across the sea on a bridge. We fought for Rama at Lanka. Ravana is dead."],
		["Hanuman","Vibhishana now rules the island. Sita and Rama are together again."]],
	"judgment":[
		["Bharata","Today I can give my brother back what he left in my care."],
		["Hanuman","I have seen all that Rama asked me to see."]],
	"signalgate":[
		["Hanuman","Shatrughna! I bring you a message from Bharata. Rama will be here tomorrow."],
		["Shatrughna","Find Sumantra on the road. I will meet you at the bend."]],
	"signal":[
		["Shatrughna","Clear the road. Bring flowers, and tell our mothers. Let them hear it from us first."],
		["Sumantra","I brought an empty chariot back along this road. Today I can face the city."]],
	"pair":[["Bharata","I set you here in my brother’s place. Now let me carry you to him."]],
	"bring":[
		["Bharata","Hanuman, I see only dust. Can that be them?"],
		["Hanuman","Look above the trees. There is Pushpaka, bright as the morning moon."]],
	"embrace":[
		["Bharata","Brother."],
		["Rama","Let me look at you."],
		["Bharata","Sita, Lakshmana. I have imagined the three of you together every day."],
		["Bharata","And Sugriva, you stood by us as a fifth brother."]],
	"give":[
		["Bharata","Here is the kingdom you entrusted to me. Take it back, Rama, with all its people and stores."],
		["Rama","You have carried a heavy burden for me. I accept it."],
		["Lakshmana","Today all four of us may put our vows of exile down."]],
	"release":[
		["Rama","Your work here is finished, Pushpaka. Go back to Kubera, your rightful lord."]],
	"lamp":[
		["Dipika","I thought you would come past our cart again. There is something here for the palace."],
		["Sita","Then let me carry it."]],
	"flowers":[
		["Dipika","These garlands go to the mothers. Take the white jasmine for Kausalya."],
		["Sita","I know just how she likes it folded."]],
	"quay":[
		["Ferryman","From the Sarayu. We drew the water this morning when we heard the news."],
		["Rama","Come to the hall with us. There will be waters from far away beside it."]],
	"palace":[
		["Sita","The road ends here. I can see our mothers in the doorway."],
		["Rama","The last time we stood on those steps, I could not promise them when we would meet again."]],
	"kausalya":[
		["Kausalya","Let me see you, my son. All those years with only a pair of sandals to look at."],
		["Rama","Here I am, Mother. And here is Sita."]],
	"sumitra":[
		["Sumitra","Lakshmana, tell me your brother let you sleep once in a while."],
		["Lakshmana","I slept best when I knew that they were both safe."]],
	"kaikeyi":[
		["Kaikeyi","Rama, I have had fourteen years to think of the last thing I asked of you."],
		["Rama","Then ask me something else, Mother."],
		["Kaikeyi","Come closer."]],
	"return":[
		["Kausalya","Your father would have been waiting on those steps before any of us."],
		["Sita","Tell us how he sat here, when all of you were together."],
		["Bharata","Tomorrow we will open the hall for the consecration he planned."]],
	"oceans":[
		["Vasishtha","Our friends have brought the waters of the four seas. Set them here among the waters of the sacred rivers."]],
	"crown":[
		["Vasishtha","Rama and Sita, take your places together."],
		["Vasishtha","With these waters we consecrate you before the people of Kosala."],
		["Rama","May everyone who seeks justice find this door open."]],
	"pearls":[
		["Sita","Rama, to whom shall I give these pearls?"],
		["Rama","To the one whose courage, wisdom and devotion give you most joy."],
		["Sita","Hanuman. In the grove you brought me my first word of hope. Come here."]],
	"gift":[
		["Hanuman","Mother, I will wear them in remembrance of that day."]],
	"reign":[
		["Sita","Listen. The people outside are singing."],
		["Rama","Open the doors."],
		["Ayodhya","With Sita beside him and his brothers near, Rama began his reign."]]
}

static func lines(key:String,c:Dictionary) -> Array:
	var rows:Array=LINES[key].duplicate(true)
	match key:
		"memories2":
			if "thread" in c:
				var memory:String=["the furrow where Father found me","the broken bow","the wedding bells"][clampi(int(c.thread),0,2)]
				rows.append(["Sita","We kept my weaving there. The border showed "+memory+"."])
		"guha":
			if c.get("thread_seen",false):rows.insert(2,["Guha","Bharata found a thread of gold where Sita had slept. He knelt there for a long time."])
		"embrace":
			if c.get("unarmed",false):rows.insert(2,["Shatrughna","At Chitrakuta we put our bows down to come to you. I am glad to have both hands free again."])
			if c.get("bow_lowered",false):rows.insert(2,["Lakshmana","Last time I saw your banners through the trees I had to lower my bow. This time I ran towards them."])
		"ashoka":
			if c.get("sheltered_crow",false):rows.insert(1,["Hanuman","It was the story of a crow who came back to Rama for refuge."])
		"signal":
			if c.get("supply","")=="barge":rows.append(["Shatrughna","Call the boatmen who carried the milk. Have them bring fresh water today."])
			elif c.get("supply","")=="wagon":rows.append(["Shatrughna","Send the milk carts to bring the elders to the road."])
			if c.get("petition","")=="shade":rows.append(["Sumantra","The dyers are already tying up their cloth. The old people will have shade."])
			elif c.get("petition","")=="rounds":rows.append(["Sumantra","The miller’s sons are going from door to door. They know who needs help."])
		"lamp":
			if c.get("kiln_lamp",false):rows[0][1]="The lamp from our kiln. I kept the mould. The clay is new."
			if c.get("potters_safe",false):rows.insert(1,["Potter","You got our people away from the broken wheel. Every hand here helped make these."])
		"flowers","quay":
			if c.get("road","")==key:rows.insert(0,["Rama","This is the street we chose the first time. I remember the very stall."])
			var homes:Dictionary=c.get("households",{})
			if key=="flowers" and "dyer" in c.get("road_help",[]):
				rows.insert(0,["Dyer","I remember those horses. You stopped for me on the road to the kiln. Today the whole street is yours."])
			elif key=="quay" and "miller" in c.get("road_help",[]):
				rows.insert(0,["Miller","You held the horses while I crossed to the granary. Let me clear the way for you this time."])
			elif key=="flowers" and "dyers" in homes:
				rows.insert(0,["Dyer","Lakshmana! I still tell my family how you held that shield." if homes.dyers=="shield" else "We carry the flowers through that gate now. The one you opened for us."])
			elif key=="quay" and "millers" in homes:
				rows.insert(0,["Miller","I still hear the sound of arrows striking your shield, Lakshmana." if homes.millers=="shield" else "I made a new pin for our gate. It opens easily now."])
		"return":
			if c.get("home_lamp",false):rows.insert(2,["Sita","A potter’s family sent this lamp. Let us light it here for him."])
			if c.get("home_present","")=="flowers":rows.insert(1,["Sita","The women at the stall sent you jasmine, Mother."])
		"oceans":
			if c.get("home_present","")=="quay":rows.append(["Rama","Here too is the water our neighbours brought from the Sarayu."])
	return rows
