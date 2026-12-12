"""Render the original crew dialogue with the game's Kokoro-ONNX voice set.

Usage: python scripts/bake-getaway-voices.py PATH_TO_KOKORO_CACHE
Requires kokoro-v1.0.int8.onnx, voices-v1.0.bin and config.json in that directory.
"""
import json
import re
from pathlib import Path
import subprocess
import sys
import numpy as np
import onnxruntime as ort
import imageio_ffmpeg

cache = Path(sys.argv[1])
voices = np.load(cache / "voices-v1.0.bin", allow_pickle=False)
vocab = json.loads((cache / "config.json").read_text(encoding="utf8"))["vocab"]
options = ort.SessionOptions()
options.intra_op_num_threads = options.inter_op_num_threads = 1
session = ort.InferenceSession(str(cache / "kokoro-v1.0.int8.onnx"), options, providers=["CPUExecutionProvider"])
types = {i.name:i.type for i in session.get_inputs()}
key = "input_ids" if "input_ids" in types else "tokens"
out = Path(__file__).resolve().parents[1] / "src/cinematic/voices"
lines = {
    "mira-boost": ("af_heart","woʊ!"),
    "vega-boost": ("af_bella","oʊ, dæm!"),
    "hana-boost": ("bf_emma","blʌdi hɛl!"),
    "sable-boost": ("af_sarah","oʊ, ʃɪt!"),
    "jules-boost": ("af_nicole","woʊ, oʊkeɪ!"),
    "noor-boost": ("bf_lily","əʊ, waʊ!"),
    "mira-pass-1": ("af_heart","baɪ, luzɚ!"),
    "mira-pass-2": ("af_heart","ðæts ɑɹ leɪn!"),
    "vega-pass-1": ("af_bella","tu dæm sloʊ!"),
    "vega-pass-2": ("af_bella","kætʃ ʌs ɪf ju kæn!"),
    "hana-pass-1": ("bf_emma","tʃɪəz fə ðə ɡæp!"),
    "hana-pass-2": ("bf_emma","bɪt leɪt, meɪt!"),
    "sable-pass-1": ("af_sarah","it ɑɹ dʌst!"),
    "sable-pass-2": ("af_sarah","naɪs tɹaɪ, hɑtʃɑt!"),
    "jules-pass-1": ("af_nicole","si jə, luzɚ!"),
    "jules-pass-2": ("af_nicole","ðæt ɔl juv ɡɑt?"),
    "noor-pass-1": ("bf_lily","maɪnd ðə ɡæp!"),
    "noor-pass-2": ("bf_lily","kætʃ ju æt ðə fɪnɪʃ!"),
    "mira-kiss": ("af_heart","fɚ lʌk."),
    "vega-kiss": ("af_bella","laɪk ðæt?"),
    "hana-kiss": ("bf_emma","ɡəʊ hænsəm."),
    "sable-kiss": ("af_sarah","ju oʊ mi."),
    "jules-kiss": ("af_nicole","wʌn mɔɹ læp."),
    "noor-kiss": ("af_kore","kʌm bæk sun."),
    "driver-stakes": ("am_michael","soʊ wʌt hæpənz ɪf wi wɪn?"),
    "driver-deal": ("am_michael","dil. seɪv mi ðæt kɪs."),
    "driver-walk": ("am_michael","kip lʊkɪŋ æt mi laɪk ðæt."),
    "mira-hello": ("af_heart","ðɛɹ ju ɑɹ. aɪ seɪvd ju ə spɑt."),
    "vega-hello": ("af_bella","tʊk ju lɔŋ ɪnʌf. kʌm hɪɹ."),
    "hana-hello": ("bf_emma","aɪ wəz həʊpɪŋ jud ʃəʊ."),
    "sable-hello": ("af_sarah","ju lʊk laɪk tɹʌbəl tənaɪt."),
    "jules-hello": ("af_nicole","heɪ stɹeɪndʒɚ. steɪɪŋ fɔɹ ə waɪl?"),
    "noor-hello": ("af_kore","ðɛɹz ðə smaɪl aɪ wəz lʊkɪŋ fɔɹ."),
    "mira-stakes": ("af_heart","wɪn ðɪs wʌn ænd teɪk mi tə ðə mɑɹloʊ. aɪ wɑnt ju tə maɪsɛlf."),
    "vega-stakes": ("af_bella","kʌm ɪn fɝst ænd aɪl stil ə kɪs. ðɛn jʊɹ wɔkɪŋ mi tə maɪ hoʊtɛl."),
    "hana-stakes": ("bf_emma","fɜːst pleɪs ɡɛts ju ə kɪs. ðə həʊtɛl ɑːftə ðæt? kʌm faɪnd aʊt."),
    "sable-stakes": ("af_sarah","wɪn, ænd mit mi aʊtsaɪd ðə mɑɹloʊ. aɪm dʌn pleɪɪŋ hɑɹd tə ɡɛt."),
    "jules-stakes": ("af_nicole","bit ðɛm ænd aɪm kɪsɪŋ ju ɪn fɹʌnt əv ɛvɹiwʌn. maɪ hoʊtɛlz əɹaʊnd ðə kɔɹnɚ."),
    "noor-stakes": ("af_kore","wɪn tənaɪt ænd wɔk mi tə maɪ hoʊtɛl. aɪ doʊnt wɑnt tə seɪ ɡʊdnaɪt jɛt."),
    "mira-victory": ("af_heart","aɪ sɛd aɪ wɑntɪd ju tə maɪsɛlf. kʌm hɪɹ."),
    "vega-victory": ("af_bella","aɪ dɪd pɹɑmɪs tə stil ə kɪs."),
    "hana-victory": ("bf_emma","fɜːst pleɪs. aɪ bɪliv aɪ əʊ ju sʌmθɪŋ."),
    "sable-victory": ("af_sarah","ðɛɹ ju ɑɹ. aɪ mɛnt wʌt aɪ sɛd."),
    "jules-victory": ("af_nicole","lɛt ðɛm lʊk. ju wʌn."),
    "noor-victory": ("af_kore","steɪ ə lɪtəl kloʊsɚ. ðæts bɛtɚ."),
    "driver-hello": ("am_michael","heɪ, ɡɑt ə sɛkənd?"),
    "driver-night": ("am_michael","wʌt bɹɔt ju aʊt tənaɪt?"),
    "driver-later": ("am_michael","kætʃ ju æt ðə laɪn."),
    "mira-pub": ("af_heart","maɪ dæd juzd tə pɑɹk aʊt fɹʌnt. seɪm kɔɹnɚ, ɛvɹi fɹaɪdeɪ."),
    "vega-pub": ("af_bella","ðæt ɡɹin kɑɹ tʊk mi ɔl wɪntɚ. fɝst naɪt ʃiz bɪn aʊt."),
    "hana-pub": ("bf_emma","aɪ hɜːd ðə mjuːzɪk tuː stɹiːts əʊvə. ðɛn aɪ sɔː ðə ɡɹɪd."),
    "sable-pub": ("af_sarah","maɪ bɹʌðɚ bɛt mi dɪnɚ ɑn hɪz splɪt. aɪ bɹɔt ə wɑtʃ."),
    "jules-pub": ("af_nicole","lu kɛpt ðə kɪtʃən oʊpən fɔɹ ʌs. tɹaɪ ðə fɹaɪz bɪfɔɹ ðeɪ ɡoʊ."),
    "noor-pub": ("bf_lily","aɪ dʒʌst fɪnɪʃt ə leɪt ʃɪft. ðɪs ɪz maɪ naɪt ɒf stɑːtɪŋ naʊ."),
    "clerk-alarm": ("am_onyx","oʊkeɪ. dʒʌst teɪk ɪt."),
    "ambient-round": ("am_echo","aɪv ɡɑt ðɪs ɹaʊnd."),
    "ambient-thanks": ("bf_emma","θæŋks luː."),
    "ambient-seat": ("af_sarah","seɪv mi ə siːt?"),
    "ambient-sure": ("am_michael","jɛə. ɹaɪt hɪə."),
    "ambient-cheers": ("bf_emma","tʃɪəz!"),
    "ambient-hey": ("am_michael","heɪ! jʊ meɪd ɪt!"),
    "ambient-yeah": ("af_bella","oʊ jɛə!"),
    "ambient-look": ("af_sarah","lʊk æt ðæt!"),
    "ambient-run": ("am_fenrir","naɪs ɹʌn!"),
    "patrol-busted": ("am_onyx","bʌstɪd."),
    "marlow-key": ("bf_lily","θɹiː oʊ sɛvən. wɛlkəm bæk."),
    "hotel-driver": ("am_michael","jɛə. lɛts ɡoʊ."),
    "crowd-winner": ("am_fenrir","ðæts ɑʊɹ wɪnɚ!"),
    "crowd-arrival": ("am_fenrir","ðɛɹ ðeɪ ɑɹ!"),
    "driver-invite": ("am_michael","jʊ ɹaɪdɪŋ wɪð miː?"),
    "lookout-exit": ("am_michael","dɔɹz oʊpən. kʌm ɑn!"),
    "party-call": ("af_bella","heɪ! muːv əm ʌp!"),
    "driver-question": ("am_michael","wʌts jʊɹ kɔl fɔɹ ðɪs ɹʌn?"),
    "mira-brief": ("af_heart","ɑn ðə stɹeɪts, lɛt ɪt bɹið. aɪl kɔl ðə nɛkst tɝn."),
    "vega-brief": ("af_bella","aɪ kæn ɡɛt ʌs ənʌðəɹ læp ɑn ðɪs tæŋk. liv ðə fjuəl tə mi."),
    "hana-brief": ("bf_emma","sɛt ʌp waɪd. aɪ wɒnt tə siː wɒt juː duː æt ði eɪpɛks."),
    "sable-brief": ("af_sarah","lʊk fɔɹ ði æmbəɹ bɔɹdz. ðæts wɛɹ wi kʌt əkɹɔs."),
    "jules-brief": ("af_nicole","kip ɪt taɪdi ɪn ðə fɝst sɛktəɹ. wi kæn meɪk taɪm ɑn ðə weɪ aʊt."),
    "noor-brief": ("bf_lily","ɡɪv miː ə kliːn laɪn. aɪv ɡɒt jɔː bæk θɹuː ðə kɔːnəz."),
    "air-visual": ("am_onyx","ɛɹ wʌn. vɪʒuəl ɑn ðə ɡɛtəweɪ. juːnɪts, aɪ hæv ðɛm."),
    "air-lost": ("am_onyx","ɛɹ wʌn tə dɪspætʃ. lɔst vɪʒuəl."),
    "partner-lane": ("bf_lily","ɪnkʌmɪŋ! muːv!"),
    "partner-bag": ("bf_lily","aɪv ɡɑt ðə bæɡ. lɛts muːv."),
    "partner-lift": ("am_michael","jʊɹ tɝn. ɡɪv mi jʊɹ hænd."),
}
for who in ["mira","vega","hana","sable","jules","noor"]:
    lines[who+"-hotel"]=(lines[who+"-brief"][0],"ðə mɑɹloʊ ɪz stɪl oʊpən. wɔːk wɪð mi?")
def record(voice, phonemes, speed=1., intimate=0.):
    ids=[vocab[c] for c in phonemes if c in vocab]
    style=voices[voice][len(ids)-1].reshape(1,-1).astype(np.float32).copy()
    if intimate:
        # Kokoro separates timbre and prosody. Keep the cast's own timbres
        # while drawing the stressed endings from a softer delivery.
        secondary="am_echo" if voice.startswith("am") else "bf_isabella" if voice.startswith("bf") else "af_nicole"
        accent=voices[secondary][len(ids)-1].reshape(1,-1)
        half=style.shape[1]//2
        style[:,half:]+=intimate*(accent[:,half:]-style[:,half:])
    speed_type=np.int64 if types["speed"]=="tensor(int64)" else np.float32
    rate=round(speed) if speed_type==np.int64 else speed
    return session.run(None,{key:np.array([[0,*ids,0]],np.int64),"style":style,
                             "speed":np.array([rate],speed_type)})[0].ravel()


def trim_take(pcm):
    # Preserve consonant attacks and tails when joining two original takes.
    rms=np.sqrt(np.maximum(0,np.convolve(pcm**2,np.ones(240)/240,"same")))
    voiced=np.flatnonzero(rms>.009)
    if len(voiced):
        pcm=pcm[max(0,voiced[0]-660):min(len(pcm),voiced[-1]+1000)].copy()
    fade=min(len(pcm)//2,240)
    pcm[:fade]*=np.linspace(0,1,fade);pcm[-fade:]*=np.linspace(1,0,fade)
    return pcm


def close_read(voice, phonemes, stem):
    role=stem.split("-")[0]
    beats=[s.strip() for s in re.findall(r"[^.!?]+[.!?]?",phonemes) if s.strip()]
    pause={"mira":.21,"vega":.115,"hana":.17,"sable":.22,"jules":.19,"noor":.235,"driver":.15}[role]
    quiet=stem.endswith(("-victory","-kiss")) or stem=="driver-walk"
    parts=[]
    for i,beat in enumerate(beats):
        leaning=quiet or i>0
        pcm=record(voice,beat,(.94 if leaning else 1.02),(.40 if quiet else .24 if leaning else .12))
        pcm=trim_take(pcm)
        if i:parts.append(np.zeros(round(24000*pause),dtype="<f4"))
        parts.append(pcm*(.91 if leaning else 1.))
    return np.concatenate([np.zeros(650),*parts,np.zeros(850)])


for filename,(voice,phonemes) in lines.items():
    if len(sys.argv)>2 and filename not in sys.argv[2:]:
        continue
    close=filename.endswith(("-hello","-stakes","-victory","-kiss")) or filename in ("driver-walk","driver-deal")
    if filename.endswith("-boost"):
        pcm=trim_take(record(voice,phonemes,1.07))
    else:
        pcm=close_read(voice,phonemes,filename) if close else record(voice,phonemes)
    effect=""
    if "-pass-" in filename or filename.endswith("-boost"):
        effect="highpass=f=145,equalizer=f=2100:t=q:w=1:g=2.4,acompressor=threshold=-20dB:ratio=2.5:attack=6:release=80:makeup=1.6,alimiter=limit=0.93"
    if filename.startswith("air-"):
        effect="highpass=f=325,lowpass=f=2750,acompressor=threshold=-19dB:ratio=3.5"
    if close:
        effect="highpass=f=66,equalizer=f=215:t=q:w=0.82:g=1.5,equalizer=f=3600:t=q:w=1.0:g=-1.1,acompressor=threshold=-20dB:ratio=1.8:attack=17:release=135:makeup=1.08"
        limit=.79 if filename.endswith("-kiss") else 2.31 if filename.endswith("-victory") else None
        if limit and len(pcm)>limit*24000:
            effect+=",atempo="+str(len(pcm)/(limit*24000))
    filters=["-af",effect] if effect else []
    target=Path(__file__).resolve().parents[1]/"artifacts"/"party-voices" if filename.startswith("ambient-") else out
    target.mkdir(parents=True,exist_ok=True)
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),"-loglevel","error","-y","-f","f32le","-ar","24000","-ac","1","-i","pipe:0",*filters,"-b:a","80k" if close else "64k",str(target/(filename+".mp3"))],input=pcm.astype("<f4").tobytes(),check=True)
