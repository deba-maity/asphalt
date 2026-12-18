"""World marks, branch points and the acting cues for Book II.

Positions are map x and z, in metres. Steps remain stable in save files.
Each special action completes on its own physical condition.
"""
from math import pi


def point(x,z,title,action,scene='',task='',person='',**extra):
    return dict(x=x,z=z,title=title,action=action,scene=scene,task=task,person=person,**extra)


def choice(*paths):
    return dict(options=list(paths))


def chapter(map_id, name, start, cast, legs, **traits):
    for n, row in enumerate(legs):
        row['step']=10*(n+1)
    return dict(map=map_id,name=name,start=start,cast=cast.split(),legs=legs,**traits)


journey={
    'ayodhya':chapter('kosala','The coronation road',[0,75,pi],
        'rama lakshmana sita dipika warden dasharatha kaikeyi manthara potter',[
        point(0,74,'The eve of the coronation','Join Sita on the terrace','home',auto=True),
        point(0,48,'The potter’s daughter','Meet Dipika beneath the flower strings','street',person='dipika'),
        point(22,24,'The procession','Look for the river steps and the canopy',task='view',view='avenue'),
        choice(point(-44,0,'River steps','Open the river road','quay','road','dipika'),
               point(44,0,'Flower market','Clear the flower market','flowers','road','dipika')),
        point(0,24,'The royal archers','Meet the captain on the practice ground','guard','range','warden'),
        point(0,-10,'Water from the rivers','Find the bearers of the sacred water','canopy'),
        point(0,-23,'The white canopy','Escort the water bearers to the palace',task='procession'),
        point(0,-67,'An audience with the king','Return to Dasharatha','king',person='dasharatha',after=['manthara','boons'])]),
    'farewell':chapter('kosala','The two promises',[0,71,pi],
        'rama lakshmana sita sumantra kaikeyi dasharatha kausalya',[
        point(0,67,'The summons','Speak to Sumantra','call',person='sumantra'),
        point(0,-65,'His father’s word','Go to Kaikeyi’s chamber','word',person='kaikeyi'),
        point(-44,-48,'The lamp','Find Kausalya beside her lamp','mother',person='kausalya'),
        point(44,-24,'The road we share','Tell Sita what has happened','wife',person='sita'),
        point(22,24,'A brother’s choice','Speak with Lakshmana by the armoury','arms',person='lakshmana'),
        point(-22,24,'Two bows','Meet Lakshmana at the teacher’s house',task='equip'),
        point(0,47,'The gifts of the household','Open the treasury with Sita','gifts')],dusk=.39),
    'sarayu':chapter('sarayu','Trijata and the Sarayu',[0,77,pi],
        'rama lakshmana sita trijata',[
        point(0,65,'The fifth gate','Meet the farmer at the fifth gate','furrow',person='trijata'),
        point(-19,-6,'The throw','Face the far bank with Trijata','cast',person='trijata'),
        point(28,1,'Cattle of the household','Join Lakshmana behind the herd','drove',task='herd'),
        point(-35,58,'A gift for the forest','Go to Trijata at the western gate','blessing',person='trijata')],dusk=.27),
    'departure':chapter('kosala','The city gathers',[0,47,pi],
        'rama lakshmana sita sumantra dasharatha kausalya kaikeyi dipika potter',[
        point(-44,0,'The road remembered','Find Dipika by the river','quay_again',person='dipika',branch=True),
        point(0,-67,'One more night','Say farewell to your father','farewell',person='dasharatha'),
        point(0,65,'Through the crowd','Lead Sita and Lakshmana to the chariot','wheels',person='sumantra',after=['pursuit','dust'])],dusk=.66),
    'tamasa':chapter('tamasa','The banks of the Tamasa',[0,77,pi],
        'rama lakshmana sita sumantra',[
        point(0,73,'The last streets','Continue the journey to the Tamasa',task='drive'),
        point(-26,15,'Beside the Tamasa','Leave the horses near the river','sleep'),
        point(-23,14,'The sleeping city','Find a quiet crossing beyond the camp',task='quiet'),
        point(27,9,'In the shallows','Drive the chariot through the shallow water',task='ford'),
        point(21,-15,'Tracks in the sand','Speak to Sumantra beyond the reeds','tracks',person='sumantra'),
        point(23,-18,'The north road','Send Sumantra north on the false trail',task='decoy'),
        point(19,-18,'Before dawn','Rejoin Sumantra and take the forest road',task='rejoin')],dusk=.85),
    'ganga':chapter('ganga','Guha and the Ganga',[4,76,pi],
        'rama lakshmana sita guha sumantra pilot ferryman',[
        point(-35,56,'Shringaverapura','Meet Guha at the riverside camp','friend',person='guha'),
        point(30,67,'Food for the horses','Gather a sheaf of grass for the horses',task='fodder'),
        point(-23,51,'Beneath the trees','Feed the horses and make camp',task='rest',person='guha',after=['watch']),
        point(34,39,'Above the current','Join Guha on the bluff','water',person='guha'),
        point(34,34,'Read the river','Find the shoal and the deep channel',task='view',view='ganga'),
        point(-33,36,'The empty chariot','Say goodbye to Sumantra','return',person='sumantra'),
        point(-23,31,'Mother Ganga','Step into Guha’s boat',task='boat'),
        point(31,-53,'On foot','Find the forest path','forest'),
        point(-26,-76,'Beyond the river','Follow Lakshmana into Vatsa')]),
    'vatsa':chapter('vatsa','The first night in Vatsa',[-31,76,pi],
        'rama lakshmana sita',[
        point(-6,53,'At the fork','Examine the tracks with Lakshmana','traces'),
        choice(point(-35,27,'On the deer trail','Hunt with the bow','stalk',task='hunt'),
               point(34,24,'The fig grove','Gather figs with Sita','figs',task='gather')),
        point(-9,-9,'Under the great tree','Spend the night beneath the tree','counsel'),
        point(-37,-44,'Where the rivers meet','Follow the sound of the rivers','smoke'),
        point(39,-54,'The cut wood','Follow the smoke to Bharadvaja’s hermitage')],dusk=.47),
    'prayaga':chapter('yamuna','The way to Chitrakuta',[-31,75,pi],
        'rama lakshmana sita bharadvaja',[
        point(27,64,'At Prayaga','Ask Bharadvaja for the forest road','confluence',person='bharadvaja'),
        point(7,66,'Forest vines','Cut flexible vines to bind a raft',task='vine'),
        point(-35,48,'The dry grove','Tie the dry timber and bring it to the river','timber',task='haul'),
        point(29,32,'A raft for three','Help Lakshmana launch the raft',task='raft'),
        point(-33,-41,'The great banyan','Rest under the spreading banyan','shade'),
        point(14,-58,'Blue hills','Locate the way through the hills',task='view',view='hills'),
        choice(point(-33,-75,'Bamboo path','Take the shaded bamboo path',task='ascent'),
               point(42,-76,'The high pass','Climb the exposed pass',task='ascent'))]),
    'hermitage':chapter('ridge','A house of leaves',[-37,37,pi],
        'lakshmana rama sita valmiki',[
        point(-4,23,'At the foot of the hill','Lead Rama and Sita to the sage Valmiki','sage',person='valmiki'),
        point(0,-17,'A home above the river','Look for a clearing above the river','hill'),
        point(-37,-55,'The timber stand','Find straight poles for the roof',task='posts'),
        point(-1,-21,'The doorway','Raise the frame with Rama',task='frame'),
        point(33,33,'Shelter from rain','Collect broad leaves by the stream',task='cover'),
        point(3,-19,'The leaf roof','Cover the rafters against the rain',task='roof',after=['threshold']),
        choice(point(32,13,'Black antelope','Follow the tracks beyond the grove','spoor','hunt'),
               point(-18,40,'Water for the hearth','Go with Sita to the river','atwater','pitcher')),
        point(.0,-21,'The first fire','Join Rama and Sita for the offering','hearth',after=['house'])],
        lead='lakshmana'),
    'monsoon':chapter('rain','The sound in the reeds',[36,69,pi],
        'prince ascetic father mother dasharatha kausalya',[
        point(36,69,'The sixth night','Stay with Dasharatha','sixth',auto=True,after=['downpour']),
        point(-34,-17,'A young prince','Follow the game trail to the sound of water',task='view',view='echo',after=['unseen']),
        point(-18,-33,'The cry','Find the voice in the reeds','reeds'),
        point(29,52,'The waiting parents','Take the water to the hermitage','parents',task='guide',after=['lastwater','breath'])],
        lead='prince',dusk=.793),
    'bereft':chapter('kosala','A city without music',[0,76,pi],
        'bharata shatrughna dipika kaikeyi kausalya warden manthara vasishtha sumantra',[
        point(0,75,'Bharata returns','Enter the silent city','silent',auto=True),
        point(-44,0,'One lamp still burning','Find the lamp by the river','waiting',person='dipika',branch=True),
        point(0,-67,'The king’s rooms','Look for Dasharatha at the palace','ashes'),
        point(-44,-24,'A mother in mourning','Go to Kausalya’s rooms','innocence',person='kausalya'),
        point(-22,24,'By the guardhouse','Reach Shatrughna before he harms Manthara','mercy',person='warden'),
        point(0,-23,'Fourteen days','Hear the petition of the court','council',person='vasishtha'),
        point(0,64,'The sacred waters','Take the coronation water to the first chariot',task='vessel')],
        dusk=.778,lead='bharata'),
    'ingudi':chapter('ganga','In his brother’s footsteps',[4,76,pi],
        'bharata shatrughna sumantra guha kausalya kaikeyi pilot ferryman',[
        point(7,65,'The Kovidara banner','Bring the army to a halt','shore',person='sumantra'),
        point(-35,56,'Guha’s challenge','Approach Guha without the army','intent',person='guha'),
        point(-21,47,'Beneath the tree','Find where Rama and Sita lay','ingudi',person='guha'),
        point(-23,31,'The royal party','Board Guha’s ferry at dawn','fleet',person='guha')],
        dusk=.293,lead='bharata'),
    'chitrakuta':chapter('ridge','The approaching army',[3,-19,pi],
        'rama lakshmana sita bharata shatrughna',[
        point(31,18,'Hoofbeats','Follow Sita down to the water','noise'),
        point(-35,-61,'A cloud of dust','Climb the flowering sal with Lakshmana','sal',task='view',view='army',after=['standard'])]),
    'brothers':chapter('ridge','The trail to the cottage',[25,-62,.0],
        'bharata shatrughna sumantra rama sita lakshmana',[
        point(25,-61,'On foot','Stop the army at the forest edge','search',auto=True),
        point(33,-46,'Signs in the trees','Look for strips of bark with Shatrughna','waymarks'),
        point(0,-20,'The fire in the clearing','Follow the smoke to the leaf cottage','brothers',after=['meeting'])],
        lead='bharata'),
    'paduka':chapter('ridge','The wooden sandals',[0,-20,-1.36],
        'rama lakshmana sita bharata shatrughna sumantra vasishtha kausalya kaikeyi',[
        point(-28,-15,'The wild fruit','Gather fruit for your father’s offering',task='fruit',after=['bearers']),
        point(5,40,'The Mandakini','Follow Sita and Lakshmana to the river','ford',person='sumantra',after=['rites']),
        point(-1,-19,'The mothers arrive','Welcome Kausalya at the cottage','widows',person='kausalya',after=['welcome','plea','counselors']),
        point(5,-15,'In trust','Accept the sandals from Bharata','sandals',after=['parting'])],dusk=.43),
    'nandigrama':chapter('saket','In his brother’s name',[0,59,pi],
        'bharata shatrughna sumantra vasishtha dipika potter trijata pilot ferryman',[
        point(0,59,'Outside Ayodhya','Leave the city with the royal party','outskirts',auto=True,after=['ground']),
        point(0,15,'The place of honour','Carry the sandals to the seat under the trees','consecrate',person='vasishtha',after=['regent']),
        point(-22,6,'The first petition','Listen to Dipika by the potters’ houses','milk',person='dipika'),
        point(26,-25,'Rama’s gift','Find Trijata and his herd in the pasture','pasture',person='trijata'),
        choice(point(34,-46,'East landing','Take the milk by river','landing','barge','pilot',after=['distribute']),
               point(20,-17,'Field road','Take the milk by chariot','wagon','wagon','sumantra',after=['distribute'])),
        point(0,15,'In his brother’s name','Report to the sandals at Nandigrama','report',person='vasishtha',after=['empty'])],
        dusk=.313,lead='bharata')
}


# Brief exchanges heard while walking. A branch reads the saved decision
# at the earlier fork and uses a different recording on the return trip.
on_foot = {
    'ayodhya': {4: {'road': {'flowers': 'walk_flowers', 'quay': 'walk_quay'}}},
    'farewell': {1: 'walk_summons', 2: 'walk_promise', 3: 'walk_lamp'},
    'sarayu': {2: 'walk_staff'},
    'departure': {1: {'road': {'flowers': 'walk_market', 'quay': 'walk_steps'}}, 2: 'walk_gate'},
    'ganga': {1: 'walk_horses', 8: 'walk_forest'},
    'vatsa': {2: {'meal': {'venison': 'walk_deer', 'figs': 'walk_figs'}}},
    'prayaga': {2: 'walk_banyan'},
    'hermitage': {4: 'walk_roof'},
    'bereft': {1: 'walk_silence', 2: 'walk_father', 6: 'walk_water'},
    'chitrakuta': {1: 'walk_dust'},
    'nandigrama': {3: 'walk_jars'},
}
for district, conversations in on_foot.items():
    for leg, speech in conversations.items():
        journey[district]['legs'][leg]['exchange'] = speech

# Pilots take the family across the Ganga and help downstream at the end.
flotilla={
    'saket':[(34,-54),(29,-63),(22,-71),(11,-72),(4,-64),(-7,-60),(-16,-67),(-27,-70),(-36,-62),(-36,-54)],
    'tamasa':[(27,11),(27,5),(25,0),(24,-6),(23,-16)],
    'ganga':[(-23,24.34),(-22,17),(-7,13),(7,11),(19,6),(24,-3),(18,-12),(22,-16),(31,-19),(31,-24.36)],
    'yamuna':[(29,24.27),(23,19),(10,14),(-3,10),(-19,6),(-24,-2),(-16,-11),(-20,-15),(-32,-19),(-33,-24.29)]
}
