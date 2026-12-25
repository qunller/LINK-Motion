"""Build the local Windows tracking runtime using the installed interpreter."""
from pathlib import Path
import shutil, os
import sys
from zipfile import ZipFile, ZIP_DEFLATED

base = Path(sys.base_prefix)
dst = Path('LINK') / 'engine'
dst.mkdir(parents=True, exist_ok=True)
for pattern in ('pythonw.exe','*.dll','LICENSE.txt'):
    for path in base.glob(pattern):
        shutil.copy2(path,dst)
ignore = shutil.ignore_patterns('__pycache__','*.pyc','tests','pip','pip-*.dist-info','opencv_videoio_ffmpeg*.dll','haarcascade*.xml','*.pyi')
shutil.copytree(base/'DLLs',dst/'DLLs',ignore=ignore,dirs_exist_ok=True)
with ZipFile(dst/'python314.zip','w',ZIP_DEFLATED) as std:
    for file in (base/'Lib').rglob('*.py'):
        rel = file.relative_to(base/'Lib')
        if rel.parts[0] not in ('site-packages','test','idlelib','ensurepip','venv','turtledemo'):
            std.write(file,rel.as_posix())
slim = Path("runtime/slim")
packages = Path(".venv/Lib/site-packages")
reuse = (dst/"packages/cv2/cv2.pyd").exists() and any((dst/"packages").glob("opencv_python_headless-*.dist-info"))
def skip(path, names):
    excluded = ignore(path, names)
    if Path(path)==packages and (reuse or (slim/"cv2/cv2.pyd").exists()):
        excluded.update(n for n in names if n=="cv2" or n.startswith("opencv_"))
    return excluded
shutil.copytree(packages,dst/'packages',ignore=skip,dirs_exist_ok=True)
if (slim/"cv2/cv2.pyd").exists():
    shutil.copytree(slim,dst/'packages',ignore=ignore,dirs_exist_ok=True)
(dst/'python314._pth').write_text('python314.zip\nDLLs\npackages\n.\n')
for file in ('tracker.py','runtime/pose.task','runtime/Phone.exe','runtime/WebView2Loader.dll','runtime/Microsoft.Web.WebView2.Core.dll','runtime/Microsoft.Web.WebView2.WinForms.dll','runtime/LICENSE.txt','runtime/LocalSpeech.exe','runtime/hero.vrm','runtime/avatar-license.txt'):
    (dst/file).parent.mkdir(exist_ok=True)
    shutil.copy2(file,dst/file)
for name in ('LICENSE.txt','COPYRIGHT.txt'):
    shutil.copy2(Path(os.environ['GODOT_DIR'])/name,dst/('Godot-'+name))
# Keep inactive room packs outside the live module directory across updates.
import hashlib
modules=dst/'modules'
library=modules/'library'
library.mkdir(parents=True,exist_ok=True)
hashes={}
downloads=Path('downloads')
downloads.mkdir(exist_ok=True)
for key,name in {1:'home',2:'rooms',3:'factory',5:'board'}.items():
    content=Path('app','mods','music' if key==2 else name,name+'.gd').read_bytes()
    hashes[key]=hashlib.sha256(content).hexdigest()
    filename=name+'.link'
    (downloads/filename).write_bytes(content)
    path=(library if (library/filename).exists() and not (modules/filename).exists() else modules)/filename
    path.write_bytes(content)
Path('app/module_hashes.gd').write_text('extends RefCounted\nconst FILES='+repr(hashes)+'\n')

