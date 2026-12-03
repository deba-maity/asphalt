"""Set texture sampling explicitly. Only the 3D scene surfaces need a mip pyramid."""
from pathlib import Path
import re

ROOT=Path(__file__).resolve().parents[1]/"ramayana"
ENV={"forest-distance","court-distant","court-floor","leaf-floor","sal-canopy","sal-spray","reed-clump","lanka-distant"}
for directory in ["actors","sets","art"]:
    for sidecar in (ROOT/directory).glob("*.webp.import"):
        stem=sidecar.name.split(".")[0]
        if directory=="art" and stem not in ENV:continue
        text=sidecar.read_text(encoding="utf-8")
        desired={"mipmaps/generate":"true","detect_3d/compress_to":"0"}
        # Keep normal maps and the baked illumination full precision for GLES.
        if not ("normal" in stem or "light" in stem):
            desired["compress/mode"]="2"
        for key,value in desired.items():
            text=re.sub(r"^"+re.escape(key)+r"=.*$",key+"="+value,text,flags=re.MULTILINE)
        if text!=sidecar.read_text(encoding="utf-8"):
            sidecar.write_text(text,encoding="utf-8")
