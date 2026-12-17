"""Build separate home backdrop and hero sprites from the Blender render."""
from pathlib import Path
import sys
import cv2
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance
src=Path(sys.argv[1])
target=Path("godot/art/hybrid")
atlas=Image.open(target/"home_atlas.webp")
ref=atlas.crop((0,0,940,770)).convert("RGB").resize((540,442),Image.Resampling.LANCZOS)
mask=np.zeros((442,540),np.uint8)
pts=np.array([[103,214],[164,196],[235,196],[265,193],[321,191],[353,217],[399,257],[420,303],[445,384],[443,426],[429,441],[112,441],[88,361],[88,310]],np.int32)
cv2.fillPoly(mask,[pts],255)
clean=Image.fromarray(cv2.inpaint(np.array(ref),mask,12,cv2.INPAINT_TELEA))
clean=Image.composite(clean.filter(ImageFilter.GaussianBlur(10)),ref,Image.fromarray(mask).filter(ImageFilter.GaussianBlur(5)))
hero=Image.open(src/"home_hero.png").convert("RGBA")
hero=hero.crop(hero.getchannel("A").getbbox())
hero=hero.resize((374,258),Image.Resampling.LANCZOS)
alpha=hero.getchannel("A")
hero=ImageEnhance.Contrast(ImageEnhance.Color(hero.convert("RGB")).enhance(1.35)).enhance(1.10).convert("RGBA")
hero.putalpha(alpha)
clean.save(target/"home_workshop_clean.webp",quality=88,method=6)
hero.save(target/"home_blender_hero.webp",quality=88,method=6)
assert (target/"home_blender_hero.webp").stat().st_size>1000
assert (target/"home_workshop_clean.webp").stat().st_size>1000
print("Separate Blender hero and workshop sprites generated")
