"""Build the local Windows tracking runtime using the installed interpreter."""
from pathlib import Path
import shutil
import sys
from zipfile import ZipFile, ZIP_DEFLATED

base = Path(sys.base_prefix)
dst = Path('LINK') / 'engine'
dst.mkdir(parents=True, exist_ok=True)
for pattern in ('pythonw.exe','*.dll','LICENSE.txt'):
    for path in base.glob(pattern):
        shutil.copy2(path,dst)
ignore = shutil.ignore_patterns('__pycache__','*.pyc','tests','pip','pip-*.dist-info')
shutil.copytree(base/'DLLs',dst/'DLLs',ignore=ignore,dirs_exist_ok=True)
with ZipFile(dst/'python314.zip','w',ZIP_DEFLATED) as std:
    for file in (base/'Lib').rglob('*.py'):
        rel = file.relative_to(base/'Lib')
        if rel.parts[0] not in ('site-packages','test','idlelib','ensurepip','venv','turtledemo'):
            std.write(file,rel.as_posix())
shutil.copytree('.venv/Lib/site-packages',dst/'packages',ignore=ignore,dirs_exist_ok=True)
(dst/'python314._pth').write_text('python314.zip\nDLLs\npackages\n.\n')
for file in ('tracker.py','runtime/pose.task','runtime/pose.jpg','runtime/LocalSpeech.exe','runtime/hero.vrm','runtime/avatar-license.txt'):
    (dst/file).parent.mkdir(exist_ok=True)
    shutil.copy2(file,dst/file)
for name in ('LICENSE.txt','COPYRIGHT.txt'):
    shutil.copy2(Path('D:/steam/steamapps/common/Godot Engine')/name,dst/('Godot-'+name))

