import sys; A=sys.argv[sys.argv.index('--')+1:]; S1,X1=A
src=open('/home/user/jeux-roblox-claude/fps-velocite/blender/affiche/scene.py').read()
a="else: c.data.lens = 28; c.location = B + V((-3.0, -10.2, -2.2)); vise = B + V((-2.55, 0, .35))"; assert a in src
src=src.replace(a,"else: c.data.lens = 33; c.location = B + V((-3.2, -12.2, -2.4)); vise = B + V((-.95, 0, .9))")
b="sc.render.resolution_y = LARG if ICONE else LARG*9//16"; assert b in src; src=src.replace(b,"sc.render.resolution_y = LARG*16//9")
src=src.replace("{S}/aff/{VUE}","{S}/film/{VUE}"); sys.argv=['x',S1,X1,'large','h','1080','24']; exec(src)
