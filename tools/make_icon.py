# Draws the app icon (game/icon.png) in the Clean pour palette. Run: python3 tools/make_icon.py
from PIL import Image, ImageDraw
S=1024; im=Image.new("RGBA",(S,S),(0,0,0,0)); d=ImageDraw.Draw(im)
d.rounded_rectangle([0,0,S-1,S-1],radius=220,fill="#f3efe6")
# goal tank (ink outline, water inside)
d.rounded_rectangle([250,560,774,860],radius=60,fill="#1f8bff")
d.rectangle([250,560,774,640],fill="#f3efe6")
d.rounded_rectangle([250,480,774,860],radius=60,outline="#1f2d3d",width=40)
d.rectangle([290,460,734,520],fill="#f3efe6")
# drawn line
d.line([(170,300),(560,430)],fill="#ff6a3d",width=48); 
for p in [(170,300),(560,430)]: d.ellipse([p[0]-24,p[1]-24,p[0]+24,p[1]+24],fill="#ff6a3d")
# drop
d.ellipse([330,170,470,310],fill="#1f8bff"); d.polygon([(340,215),(400,90),(460,215)],fill="#1f8bff")
# marker ring
d.ellipse([640,250,780,390],outline="#f5b400",width=28)
im.resize((512,512),Image.LANCZOS).save(__import__("os").path.join(__import__("os").path.dirname(__file__), "..", "game", "icon.png"))
