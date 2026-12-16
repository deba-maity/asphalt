"""Render the original English script offline, with a distinct synthetic voice mix per character."""
from pathlib import Path
import hashlib
import json
import re
import argparse
import numpy as np
import onnxruntime as ort
import soundfile as sf
from kokoro_onnx import Kokoro
from fetch_ramayana_voices import CACHE,ROOT

OUT=ROOT/"ramayana/voices"
CAST={
    "Hanuman":("am_michael","hm_omega",.40,1.00),
    "Rama":("bm_daniel","hm_omega",.29,.98),
    "Sita":("bf_emma","hf_alpha",.32,.98),
    "Lakshmana":("bm_lewis","hm_psi",.33,1.04),
    "Vishvamitra":("bm_george","hm_omega",.26,.91),
    "Janaka":("am_michael","bm_george",.38,.92),
    "Kaikeyi":("bf_isabella","hf_beta",.27,.94),
    "Dasharatha":("bm_george","am_santa",.43,.87),
    "Bharata":("bm_fable","hm_psi",.43,.97),
    "Ravana":("am_onyx","hm_omega",.48,.91),
    "Maricha":("bm_lewis","bm_george",.53,.92),
    "Jatayu":("bm_george","am_onyx",.49,.84),
    "Narrator":("bf_lily","af_kore",.27,.97),
    "Shurpanakha":("bf_isabella","af_kore",.49,.99),
    "Maricha, in Rama’s voice":("bm_daniel","hm_omega",.29,.91)}
NAMES={"Rama":"ˈɹɑːmə","Sita":"ˈsiːtə","Lakshmana":"ˈlʌkʃmənə","Vishvamitra":"vɪʃvəˈmiːtɹə",
    "Mithila":"ˈmɪtɪlə","Janaka":"ˈdʒʌnəkə","Shiva":"ˈʃɪvə","Bharata":"ˈbʌɹətə",
    "Ravana":"ˈɹɑːvənə","Maricha":"məˈɹiːtʃə","Ayodhya":"əˈjoʊdjə","Dasharatha":"dʌʃəˈɹʌtə",
    "Jatayu":"dʒəˈtɑːjuː","Kaikeyi":"kaɪˈkeɪjiː","Godavari":"ɡoʊˈdɑːvəɹiː",
    "Panchavati":"pʌntʃəˈvɑːtiː","Khara":"ˈkʌɹə","Lanka":"ˈlʌŋkə"}
PATTERN=re.compile(r"\b("+"|".join(sorted(NAMES,key=len,reverse=True))+r")\b",re.I)
NAME_CASE={n.casefold():v for n,v in NAMES.items()}
def parse():
    scene="";index=0
    for line in (ROOT/"ramayana/scripts/story.gd").read_text(encoding="utf-8").splitlines():
        chapter=re.match(r'^\s*"([a-z]+)":\[',line)
        if chapter:scene=chapter[1];index=0;continue
        found=re.match(r'^\s*\[("(?:[^"\\]|\\.)*"),("(?:[^"\\]|\\.)*"),([0-9.]+)\]',line)
        if not found:continue
        who,words=map(json.loads,found.groups()[:2])
        # The four new vows are recorded by mithila/promise/voice.py.
        # Retain the original performance IDs for the narration and the fire exchange.
        if words and not words.startswith("[") and (scene!="wedding" or index in (0,6,7,8)):
            yield scene,index-5 if scene=="wedding" and index>=6 else index,who or "Narrator",words
        index+=1
    hunt=(ROOT/"ramayana/scripts/hunt.gd").read_text(encoding="utf-8")
    lines=json.loads(re.search(r"^const LINES := (.+)$",hunt,re.M)[1])
    for i,text in enumerate(lines):yield "trail",i,"Rama",text
    roof=(ROOT/"ramayana/scripts/roof.gd").read_text(encoding="utf-8")
    lines=json.loads(re.search(r"^const LINES := (.+)$",roof,re.M)[1])
    for i,text in enumerate(lines):yield "roofline",i,"Hanuman",text

def phonemes(engine,text):
    out=[]
    for s in PATTERN.split(text):
        if s.casefold() in NAME_CASE:out.append(NAME_CASE[s.casefold()]);continue
        if not s.strip():continue
        speech=engine.tokenizer.phonemize(s.strip(),lang="en-gb")
        if speech:out.append(speech)
    return re.sub(r"\s+([.,!?;:])",r"\1"," ".join(out))

# Mouth targets use the original fifteen Rocketbox visemes, numbered 1–14 (0 is rest).
PHONEME_GROUPS=["", "pbm", "fv", "θð", "td", "kɡgŋ", "ʃʒʧʤ", "sz", "nɲl", "ɹrɻ",
                "ɑɐaæʌ", "eɛəɜɚ", "iɪj", "ɔɒo", "uʊw"]
VISEME={p:i for i,group in enumerate(PHONEME_GROUPS) for p in group}

def mouth_shapes(timings):
    shapes=[]
    for spoken in timings:
        pose=next((VISEME[c] for c in spoken.phoneme if c in VISEME),0)
        if pose:
            shapes.extend((round(spoken.start*1000),round(spoken.end*1000),pose))
    return shapes

def process_audio(samples,sr,cry):
    x=np.asarray(samples,dtype=np.float32)
    x-=x.mean()
    if cry:
        # The first syllable is close, then the echo opens into the forest.
        padded=np.pad(x,(0,int(sr*.88)))
        for delay,level in [(.16,.24),(.32,.13),(.49,.080),(.76,.043)]:
            offset=int(delay*sr);padded[offset:offset+len(x)]+=x*level
        x=padded
    amp=float(np.sqrt(np.mean(x*x)))
    x=x*min(2.8,.128/max(.001,amp))
    x=np.tanh(x*1.04)*.93
    attack=min(96,len(x));x[:attack]*=np.linspace(0.,1.,attack)
    x[-attack:]*=np.linspace(1.,0.,attack)
    return x

def main():
    parser=argparse.ArgumentParser();parser.add_argument("--only",default="");args=parser.parse_args()
    OUT.mkdir(parents=True,exist_ok=True)
    opts=ort.SessionOptions()
    opts.intra_op_num_threads=2;opts.inter_op_num_threads=1
    opts.add_session_config_entry("session.intra_op.allow_spinning","0")
    session=ort.InferenceSession(str(CACHE/"kokoro-v1.0.int8.onnx"),sess_options=opts,providers=["CPUExecutionProvider"])
    engine=Kokoro.from_session(session,str(CACHE/"voices-v1.0.bin"))
    path=OUT/"performances.json"
    records=json.loads(path.read_text()) if path.exists() else {}
    for scene,index,who,text in parse():
        key=scene+"-"+str(index)
        if args.only and key!=args.only:continue
        if who not in CAST:raise ValueError(who)
        a,b,f,speed=CAST[who]
        signature=hashlib.sha256(json.dumps([text,a,b,f,speed,NAMES,3],ensure_ascii=False).encode()).hexdigest()
        dest=OUT/(key+".ogg")
        if dest.exists() and records.get(key,{}).get("key")==signature:continue
        style=engine.get_voice_style(a)*(1-f)+engine.get_voice_style(b)*f
        spoken=phonemes(engine,text)
        audio,sr,timings=engine.create_timed(spoken,style,speed=speed,lang="en-gb",is_phonemes=True,trim=True)
        audio=process_audio(audio,sr,scene=="cry" and index==0)
        temporary=dest.with_suffix(".ogg.partial")
        with sf.SoundFile(str(temporary),"w",sr,1,format="OGG",subtype="VORBIS") as out:
            out.write(audio)
        temporary.replace(dest)
        envelope=[]
        for start in range(0,len(audio),sr//24):
            bit=audio[start:start+sr//24]
            envelope.append(int(np.clip((np.sqrt(np.mean(bit*bit))-.013)*5.7,0,1)*255))
        records[key]={"speaker":who,"seconds":round(len(audio)/sr,3),"mouth":envelope,"shapes":mouth_shapes(timings),"key":signature}
        draft=path.with_suffix(".json.partial")
        draft.write_text(json.dumps(records,separators=(",",":")),encoding="utf-8")
        draft.replace(path)
        print(key,who,records[key]["seconds"],flush=True)
if __name__=="__main__":main()
