"""Build a single-file comparison that also opens offline after copying."""
from pathlib import Path
from base64 import b64encode
from argparse import ArgumentParser
import json

ROOT=Path(__file__).resolve().parents[3]
ART=ROOT/'exports/ramayana-evidence'
TEMPLATE=Path(__file__).with_name('cast_review.html')

SCENES=[
 ('Ram','road-0','On the road','Look at the outline of the topknot, the eyes and the way the sash follows the shoulder.'),
 ('Ram','wedding-7','The question','The close-up shows the reflection in the eye and the shape of the lips during speech.'),
 ('Ram','wedding-3','A promise','The wedding outfit uses a different drape and jewellery from the travelling costume.'),
 ('Lakshmana','road-0-walk-3480','A question for his brother','The camera now follows Lakshmana’s question. Compare his face and red sash with Ram’s portrait on the road.'),
 ('Lakshmana','ford-0','Following the path','The brothers have separate clothing, hairstyles and walking performances.'),
 ('Lakshmana','court-7','Returning to the sage','The palace walkway gives a rear view of the layered fabric and the nearby guests.'),
 ('Sita','janaka-1-walk-3560','In the court','Look at the embroidered border and how the hands frame the line of dialogue.'),
 ('Sita','wedding-2','A shared promise','The veil, hair, jewellery and flower garlands change for the ceremony.'),
 ('Sita','wedding-6','A private moment','Watch the lowered gaze and the firelight on the edge of the veil.'),
 ('Family and guests','road-3','Vishvamitra','The sage’s hair and beard catch the light from the river.'),
 ('Family and guests','thunder-2-walk-1100','Janaka sends for the family','The king addresses the court as Sita listens behind him.'),
 ('Family and guests','vigil-5-scene-2310','Dasharatha arrives','The evening market shows the king’s face and clothing under the lamps.'),
 ('Family and guests','wedding-1','The blessing','Compare Janaka’s expression and gestures beside the wedding canopy.'),
 ('Family and guests','wedding-0','Two families','The wide shot shows the guests, woven canopy, hanging marigolds and lamps.'),
 ('Musicians','ford-1-scene-3550','Ketu at the crossing','Ketu now has his own face, costume and gestures tied to his lines.'),
 ('Musicians','ford-8-scene-1930','Malini listens','Malini answers the call across the water. Notice her listening gesture.'),
 ('Musicians','city-1-1-scene-1600','The silk stall','Malini opens her hand towards the patterned silk. Look at the embroidery on her sari.'),
 ('Musicians','city-7-scene','The first note','Compare Ketu’s expression, the onlookers and the carved screens on the houses.'),
 ('Mithila','road-1','Looking towards Mithila','The view opens towards the river behind Vishvamitra. Notice the leaves and the shade under the tree.'),
 ('Mithila','ford-2-walk-1.4','The divided river','The painted stone now receives shadows as the characters move over it.'),
 ('Mithila','city-3','The procession','Look down the street at the paving, shade and people beside the route.'),
 ('Mithila','court-0','The palace gardens','Columns and archways lead into the garden.'),
 ('Mithila','court-1-scene-1100','A memory of the court','Carved lattice screens wrap around the palace behind Sita and Janaka.'),
 ('Mithila','vigil-3','The evening market','The path through the stalls changes under the evening lamps.'),
 ('Wedding','wedding-4','An invitation','Sita reaches out before the walk around the sacred fire.'),
 ('Wedding','wedding-5-walk-4950','Around the fire','Petals rise and fall between the hanging flowers and the couple as they circle the fire.'),
 ('Wedding','wedding-8','The joining of hands','The close-up shows the joined palms and the couple’s changing expressions.'),
 ('Wedding','wedding-9','The final vow','Look at the light on Ram’s profile and Sita’s veil at the end of the chapter.')
]

def sources(folders):
    found={}
    for folder in folders:
        here=ART/folder
        info=json.loads((here/'photos.json').read_text(encoding='utf8'))
        for row in info:
            jpg=here/(row[0]+'.jpg')
            if jpg.exists() and row[5]:
                found[row[0]]=(jpg,row[5])
    return found


def page(target,folders,strict=True,reference=None):
    original=sources([reference] if reference else ['cast-base-16','cast-original-wide'])
    update=sources(folders)
    rows=[]
    if reference:
        from PIL import Image
        for group,key,title,caption in SCENES:
            for shot in (original,update):
                with Image.open(shot[key][0]) as image:
                    assert image.size==(1920,1080),(key,image.size)
                    image.verify()
        for folder in [reference]+folders:
            assert not json.loads((ART/folder/'errors.json').read_text(encoding='utf8')),folder
    def part(record):
        file,extent=record
        return {"frame":b64encode(file.read_bytes()).decode('ascii'),"pixels":"×".join(map(str,extent))}
    for group,key,title,caption in SCENES:
        assert key in original,key
        if key not in update and not strict:continue
        assert key in update,key
        rows.append(dict(group=group,key=key,title=title,caption=caption,early=part(original[key]),late=part(update[key])))
    assert len(rows)>0
    template=TEMPLATE.read_text(encoding='utf8')
    assert template.count('[[SCENES]]')==1
    html=template.replace('[[SCENES]]',json.dumps(rows,ensure_ascii=False,separators=(',',':')))
    target.write_text(html,encoding='utf8')
    print(target.name,len(rows),'pairs',target.stat().st_size,'bytes')


if __name__=='__main__':
    p=ArgumentParser()
    p.add_argument('--test',action='store_true')
    p.add_argument('--label',default='cast-12h')
    p.add_argument('--reference',help='Folder containing the matched 1920x1080 starting release captures')
    a=p.parse_args()
    if a.test:page(ROOT/'tools/cache/cast16/draft.html',['cast-10h','cast-arcade-a','cast-rounds-a','cast-garlands-b'],False)
    else:page(ROOT/'exports/Mithila-Before-and-After.html',[a.label],reference=a.reference)
