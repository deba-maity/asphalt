"""Render the original crew dialogue with the game's Kokoro-ONNX voice set.

Usage: python scripts/bake-getaway-voices.py PATH_TO_KOKORO_CACHE
Requires kokoro-v1.0.int8.onnx, voices-v1.0.bin and config.json in that directory.
"""
import json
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
    "driver-hello": ("am_michael","heɪ, ɡɑt ə sɛkənd?"),
    "driver-night": ("am_michael","wʌt bɹɔt ju aʊt tənaɪt?"),
    "driver-later": ("am_michael","kætʃ ju æt ðə laɪn."),
    "mira-pub": ("af_heart","maɪ dæd juzd tə pɑɹk aʊt fɹʌnt. seɪm kɔɹnɚ, ɛvɹi fɹaɪdeɪ."),
    "vega-pub": ("af_bella","ðæt ɡɹin kɑɹ tʊk mi ɔl wɪntɚ. fɝst naɪt ʃiz bɪn aʊt."),
    "hana-pub": ("bf_emma","aɪ hɜːd ðə mjuːzɪk tuː stɹiːts əʊvə. ðɛn aɪ sɔː ðə ɡɹɪd."),
    "sable-pub": ("af_sarah","maɪ bɹʌðɚ bɛt mi dɪnɚ ɑn hɪz splɪt. aɪ bɹɔt ə wɑtʃ."),
    "jules-pub": ("af_nicole","lu kɛpt ðə kɪtʃən oʊpən fɔɹ ʌs. tɹaɪ ðə fɹaɪz bɪfɔɹ ðeɪ ɡoʊ."),
    "noor-pub": ("bf_lily","aɪ dʒʌst fɪnɪʃt ə leɪt ʃɪft. ðɪs ɪz maɪ naɪt ɒf stɑːtɪŋ naʊ."),
    "clerk-alarm": ("am_onyx","heɪ! bɹɪŋ ðæt bæk!"),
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
    "lookout-exit": ("af_sarah","dɔɹz oʊpən. kʌm ɑn!"),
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
    "partner-lane": ("af_sarah","ðæt laɪts ɒn aʊə leɪn. muːv!"),
    "partner-bag": ("am_michael","aɪv ɡɑt ðə bæɡ. lɛts muːv."),
    "partner-lift": ("af_sarah","jʊɹ tɝn. ɡɪv mi jʊɹ hænd."),
}
for who in ["mira","vega","hana","sable","jules","noor"]:
    lines[who+"-hotel"]=(lines[who+"-brief"][0],"ðə mɑɹloʊ ɪz stɪl oʊpən. wɔːk wɪð mi?")
for filename,(voice,phonemes) in lines.items():
    if len(sys.argv)>2 and filename not in sys.argv[2:]:
        continue
    ids=[vocab[c] for c in phonemes if c in vocab]
    speed_type=np.int64 if types["speed"]=="tensor(int64)" else np.float32
    pcm=session.run(None,{key:np.array([[0,*ids,0]],np.int64),"style":voices[voice][len(ids)-1].reshape(1,-1).astype(np.float32),"speed":np.array([1],speed_type)})[0]
    radio=["-af","highpass=f=325,lowpass=f=2750,acompressor=threshold=-19dB:ratio=3.5"] if filename.startswith("air-") else []
    target=Path(__file__).resolve().parents[1]/"artifacts"/"party-voices" if filename.startswith("ambient-") else out
    target.mkdir(parents=True,exist_ok=True)
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),"-loglevel","error","-y","-f","f32le","-ar","24000","-ac","1","-i","pipe:0",*radio,"-b:a","64k",str(target/(filename+".mp3"))],input=pcm.astype("<f4").tobytes(),check=True)
