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

# A second independent backdrop for real 3D gameplay and secondary screens.
# Remove the decorative home sign, not game state; keep the original room props.
from PIL import ImageDraw, ImageOps
logo_mask=Image.new("L",ref.size,0)
ImageDraw.Draw(logo_mask).polygon([(94,104),(104,91),(131,86),(157,84),(156,69),(163,57),(175,53),(191,54),(203,43),(195,35),(213,23),(226,31),(238,29),(240,15),(267,15),(273,31),(291,32),(305,21),(322,30),(326,44),(340,49),(357,52),(371,60),(375,72),(371,85),(390,86),(410,92),(420,103),(424,117),(420,130),(436,137),(443,143),(426,146),(431,155),(418,156),(422,168),(412,165),(409,181),(399,191),(380,196),(145,196),(127,190),(121,177),(115,177),(104,187),(103,174),(91,178),(96,165),(78,166),(88,155),(77,149),(93,137),(97,127),(91,117)],fill=255)
logo_alpha=logo_mask.filter(ImageFilter.GaussianBlur(.65))
logo=ref.convert("RGBA")
logo.putalpha(logo_alpha)
logo=logo.crop((88,0,456,202))
logo.save(target/"game_logo.webp",quality=90,method=6)
room_mask=np.array(logo_mask.filter(ImageFilter.MaxFilter(21)))
room=Image.fromarray(cv2.inpaint(np.array(clean),room_mask,16,cv2.INPAINT_TELEA))
room=Image.composite(room.filter(ImageFilter.GaussianBlur(9)),clean,Image.fromarray(room_mask).filter(ImageFilter.GaussianBlur(8)))
room=room.resize((540,660),Image.Resampling.LANCZOS)
# Extend the quiet warm center beneath the moving board with a mirrored wood-grain
# strip from the art, blending the desk join rather than stretching the whole room.
desk=ref.crop((175,421,365,441)).resize((540,110),Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(5))
desk=ImageEnhance.Color(desk).enhance(.35)
wood_tint=Image.new("RGB",desk.size,(115,65,34))
desk=Image.blend(desk,wood_tint,.55)
canvas=Image.new("RGB",(540,960),(92,52,29))
canvas.paste(room,(0,0))
for y in range(645,960,110):
    tile=desk if ((y-645)//110)%2==0 else ImageOps.flip(desk)
    canvas.paste(tile,(0,y))
seam=Image.new("L",(540,65),0)
draw=ImageDraw.Draw(seam)
for y in range(65):draw.line((0,y,540,y),fill=int(255*y/64))
canvas.paste(desk.crop((0,0,540,65)),(0,595),seam)
canvas=ImageEnhance.Brightness(canvas).enhance(.83)
canvas.save(target/"game_workshop.webp",quality=86,method=6)
# Reuse the actual Blender button skin for smaller home navigation; keep labels live.
control=Image.open(target/"home_controls.webp").crop((0,0,324,100)).convert("RGBA")
px=np.array(control,dtype=np.float32)/255
mask=np.clip((px[:,:,1]-px[:,:,0]-.04)/.16,0,1)*np.clip((px[:,:,1]-px[:,:,2]-.04)/.16,0,1)
val=np.clip(px[:,:,1]/.8,0,1.24)
brown=np.array([.47,.23,.105],dtype=np.float32)
px[:,:,:3]=px[:,:,:3]*(1-mask[:,:,None])+np.clip(val[:,:,None]*brown,0,1)*mask[:,:,None]
Image.fromarray(np.uint8(np.clip(px,0,1)*255),"RGBA").save(target/"home_nav.webp",quality=90,method=6)
print("Shared game backdrop, isolated logo and live navigation skin generated")

# Blender-rendered standalone UI icons: transparent and uniformly padded.
keys=["hint","undo","clear","extra","lives","ranking","profile","music","sfx","vibration","quality","language","reduced","rescue","shop","settings","levels","magnet","hammer","shuffle","pause"]
icon_atlas=Image.new("RGBA",(768,512))
for i,key in enumerate(keys):
    image=Image.open(src/("hud_"+key+".png")).convert("RGBA")
    bounds=image.getchannel("A").getbbox()
    assert bounds, key
    image=image.crop(bounds)
    image.thumbnail((112,112),Image.Resampling.LANCZOS)
    icon_atlas.alpha_composite(image,((i%6)*128+(128-image.width)//2,(i//6)*128+(128-image.height)//2))
icon_atlas.save(target/"blender_hud_icons.webp",quality=90,method=6)

gear=Image.open(src/"game_gear.png").convert("RGBA")
alpha=gear.getchannel("A")
rgb=ImageEnhance.Color(gear.convert("RGB")).enhance(1.45)
rgb=ImageEnhance.Contrast(rgb).enhance(1.35)
rgb=ImageEnhance.Brightness(rgb).enhance(.79)
gear=rgb.convert("RGBA");gear.putalpha(alpha)
gear.save(target/"blender_gear.webp",quality=91,method=6)
for name,output in [("game_screw_blank","blender_screw")]:
    asset=Image.open(src/(name+".png")).convert("RGBA")
    asset=asset.crop(asset.getchannel("A").getbbox())
    asset.resize((256,256),Image.Resampling.LANCZOS).save(target/(output+".webp"),quality=93,method=6)

# Independently rendered colour tiles; stable coordinates, no baked state or text.
tiles=Image.new("RGBA",(1024,512))
for i in range(7):
    tile=Image.open(src/("game_toolbar_"+str(i)+".png")).convert("RGBA")
    tile=tile.crop(tile.getchannel("A").getbbox()).resize((256,256),Image.Resampling.LANCZOS)
    tiles.alpha_composite(tile,((i%4)*256,(i//4)*256))
tiles.save(target/"blender_toolbar.webp",quality=93,method=6)

hero=Image.open(src/"home_puzzle.png").convert("RGBA")
hero=hero.crop(hero.getchannel("A").getbbox())
hero.save(target/"home_blender_hero.webp",quality=93,method=6)
for key in ["counter","green","nav","cream","well","fill","booster_panel","booster_tile"]:
    img=Image.open(src/("home_skin_"+key+".png")).convert("RGBA")
    img=img.crop(img.getchannel("A").getbbox())
    img.save(target/("home_skin_"+key+".webp"),quality=93,method=6)
Image.open(src/"launcher.png").convert("RGB").save(target/"blender_launcher.png")

for key in ["hero","workshop","play","counter","plus","progress","track","fill","nav","boosters","badge","tile_levels","tile_shop","tile_gift","tile_settings","tile_magnet","tile_hammer","tile_shuffle"]:
    img=Image.open(src/("premium_"+key+".png")).convert("RGBA")
    if key!="workshop":img=img.crop(img.getchannel("A").getbbox())
    img.save(target/("premium_"+key+".webp"),quality=92,method=6)
for key in ["chest","gift","lives"]:
    img=Image.open(src/("hud_"+key+".png")).convert("RGBA")
    img=img.crop(img.getchannel("A").getbbox())
    img.save(target/("premium_"+key+".webp"),quality=92,method=6)

Image.open(src/"premium_workshop_16.png").convert("RGB").save(target/"premium_workshop_16.webp",quality=93,method=6)
