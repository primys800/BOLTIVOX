"""Reject mismatched versions and game changes without a monotonic bump."""
import argparse, os, re, subprocess
from pathlib import Path
def versions(project,export):
    name=re.search(r'^config/version="(\d+\.\d+\.\d+)"',project,re.M).group(1)
    android=re.search(r'^version/name="([^"]+)"',export,re.M).group(1)
    code=int(re.search(r'^version/code=(\d+)',export,re.M).group(1))
    assert name==android, "Godot/Android version mismatch"
    return name,code
p=Path("godot/project.godot").read_text()
e=Path("godot/export_presets.cfg").read_text()
name,code=versions(p,e)
base=os.getenv("BASE_SHA","")
if base and set(base)!={"0"}:
    changed=subprocess.check_output(["git","diff","--name-only",base,"HEAD"],text=True).splitlines()
    game=any(x.startswith(("godot/","blender/")) and not x.endswith((".md",".uid")) for x in changed)
    if game:
        old_name,old_code=versions(subprocess.check_output(["git","show",base+":godot/project.godot"],text=True),subprocess.check_output(["git","show",base+":godot/export_presets.cfg"],text=True))
        assert tuple(map(int,name.split(".")))>tuple(map(int,old_name.split("."))) and code>old_code, "Game changes require a newer version and Android version code"
print(f"BOLTIVOX {name} (Android {code})")
if "--github-env" in __import__("sys").argv:
    with open(os.environ["GITHUB_ENV"],"a") as f:f.write(f"VERSION_NAME={name}\nVERSION_CODE={code}\n")
