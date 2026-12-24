"""Fetch build inputs for Windows x64. Run in the project's Python 3.14 venv."""
from pathlib import Path
from urllib.request import urlopen
import hashlib
import subprocess
import sys

target = Path("runtime")
target.mkdir(exist_ok=True)
assets = {
    "hero.vrm": ("https://handy.moe/3d/files/hair-sample-female.vrm", "d9ef39f04e54b3684d31a8db47efe4c2537b80f1bc15dedce3ae3d1d2acebda2"),
    "pose.task": ("https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task", "59929e1d1ee95287735ddd833b19cf4ac46d29bc7afddbbf6753c459690d574a"),
}
for name,(url,expected) in assets.items():
    dest = target/name
    data = dest.read_bytes() if dest.exists() else urlopen(url,timeout=120).read()
    if hashlib.sha256(data).hexdigest()!=expected:
        raise ValueError("Unexpected file: "+name)
    if not dest.exists(): dest.write_bytes(data)
(target/"avatar-license.txt").write_text(Path("CREDITS.md").read_text(encoding="utf8"),encoding="utf8")
installed = Path("LINK/engine/packages")
if not (target/"slim/cv2/cv2.pyd").exists() and not ((installed/"cv2/cv2.pyd").exists() and any(installed.glob("opencv_python_headless-*.dist-info"))):
    subprocess.run([sys.executable,"-m","pip","install","--target","runtime/slim","--no-deps","opencv-python-headless==5.1.0.95"],check=True)
