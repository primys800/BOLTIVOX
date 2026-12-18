"""Check all named real scene captures, not an outdated hard-coded count."""
from pathlib import Path
import re
import struct
source=Path("godot/tests/visual.gd").read_text()
expected={name+".png" for name in re.findall(r'await capture\(scene,"([^"]+)"\)',source)}
assert "25-level-02-robot.png" in expected
expected.add("09-launcher-icon.png")
actual={p.name for p in Path("Previews").glob("*.png")}
assert expected==actual, f"Missing {sorted(expected-actual)}; unexpected {sorted(actual-expected)}"
for name in sorted(expected):
    with (Path("Previews")/name).open("rb") as stream:
        head=stream.read(24)
    assert head[:8]==b"\x89PNG\r\n\x1a\n", name
    assert len(head)==24 and head[12:16]==b"IHDR", name
    width,height=struct.unpack(">II",head[16:24])
    assert width>0 and height>0, name
    if name!="09-launcher-icon.png": assert (width,height)==(540,1200 if "tall-phone" in name else 960),name
print(f"PASS complete set of {len(expected)} actual PNG previews")
