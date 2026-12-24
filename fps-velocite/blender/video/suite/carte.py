# rendu d'une carte habillée : rendu_decor.py -- Nom '[[[cam],[but],fov],…]' [prefixe]
import bpy, json, math, os, sys, bmesh
from mathutils import Matrix, Vector
S='/tmp/claude-0/s/815416876526/scratchpad'; A=sys.argv[sys.argv.index('--')+1:]; nom=A[0]; 
D=json.load(open(f'{S}/decor_{nom}.json')); carte=nom; nom=os.environ.get('THEME',nom); G='/home/user/jeux-roblox-claude/fps-velocite/blender/export/decors'
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; ville_=bpy.data.collections.new('Ville'); sc.collection.children.link(ville_); gm={}
for c in ('Commun',nom)+(('Navire','Orbite') if nom=='Glacier' else ()):
    av=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{G}/{c}.glb')
    for o in set(bpy.data.objects)-av:
        me=o.data; vs=[v.co for v in me.vertices]; mi=[min(v[k] for v in vs) for k in range(3)]; ma=[max(v[k] for v in vs) for k in range(3)]
        gm[o.name]=(me,Vector([(a+b)/2 for a,b in zip(mi,ma)]),[max(b-a,.02) for a,b in zip(mi,ma)]); sc.collection.objects.unlink(o)
P=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
sc.render.engine='CYCLES'; sc.cycles.samples=int(os.environ.get('ECH','10')); sc.cycles.use_denoising=True; sc.cycles.max_bounces=2; sc.cycles.transparent_max_bounces=12
sc.render.threads_mode='FIXED'; sc.render.threads=int(os.environ.get('FILS','2')); sc.view_settings.view_transform='Standard'
amb={'Neon':(148,138,184),'Toits':(172,144,140),'Forge':(186,162,150),'Orbite':(130,136,156),'Temple':(140,150,130),'Glacier':(150,166,192)}
CIEL={'Neon':(.10,.045,.2),'Toits':(.75,.3,.16),'Forge':(.2,.07,.045),'Orbite':(.015,.02,.045),'Temple':(.4,.6,.8),'Glacier':(.42,.62,.86)}[nom]
am=[(x/255)**2.2 for x in D.get('ambiant',amb[nom])]
w=bpy.data.worlds.new('w'); w.use_nodes=True; sc.world=w; nt=w.node_tree; b=nt.nodes['Background']; b.inputs[0].default_value=(*am,1); b.inputs[1].default_value=1.0
b2=nt.nodes.new('ShaderNodeBackground'); b2.inputs[0].default_value=(*CIEL,1); lp=nt.nodes.new('ShaderNodeLightPath'); mx=nt.nodes.new('ShaderNodeMixShader')
nt.links.new(lp.outputs['Is Camera Ray'],mx.inputs[0]); nt.links.new(b.outputs[0],mx.inputs[1]); nt.links.new(b2.outputs[0],mx.inputs[2]); nt.links.new(mx.outputs[0],nt.nodes['World Output'].inputs[0])
def mesh(n,f):
    m=bpy.data.meshes.new(n); bm=bmesh.new(); f(bm); bm.to_mesh(m); bm.free(); return m
cube=mesh('c',lambda bm:bmesh.ops.create_cube(bm,size=1)); sph=mesh('s',lambda bm:bmesh.ops.create_uvsphere(bm,u_segments=24,v_segments=14,radius=.5))
def cyl(bm): bmesh.ops.create_cone(bm,cap_ends=True,segments=28,radius1=.5,radius2=.5,depth=1); bmesh.ops.rotate(bm,verts=bm.verts,matrix=Matrix.Rotation(math.pi/2,3,'Y'))
cy=mesh('y',cyl)
def wed(bm):
    v=[bm.verts.new(p) for p in ((-.5,-.5,-.5),(.5,-.5,-.5),(-.5,-.5,.5),(.5,-.5,.5),(-.5,.5,.5),(.5,.5,.5))]
    for f in ((0,1,3,2),(2,3,5,4),(0,4,5,1),(0,2,4),(1,5,3)): bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
we=mesh('w',wed); mats={}
def mat(c,a,m):
    k=(tuple(round(x,2) for x in c),round(a,2),m)
    if k in mats: return mats[k]
    M=bpy.data.materials.new('m'); M.use_nodes=True; p=M.node_tree.nodes['Principled BSDF']; lin=(*[x**2.2 for x in c],1)
    p.inputs['Base Color'].default_value=lin; p.inputs['Roughness'].default_value={'Metal':.35,'DiamondPlate':.4,'Glass':.1,'SmoothPlastic':.5,'Foil':.25}.get(m,.85)
    if m in('Metal','DiamondPlate','CorrodedMetal','Foil'): p.inputs['Metallic'].default_value=.3
    if m in('Neon','CrackedLava','ForceField'): p.inputs['Emission Color'].default_value=lin; p.inputs['Emission Strength'].default_value=1.0 if m=='Neon' else .6
    p.inputs['Alpha'].default_value=.35 if m=='ForceField' else 1-a; mats[k]=M; return M
par={}; tri=0; nm=0
Q=P.to_3x3().inverted()
for q in D['parts']:
    x,y,z,*r=q['c']; M=Matrix(((r[0],r[1],r[2],x),(r[3],r[4],r[5],y),(r[6],r[7],r[8],z),(0,0,0,1)))
    if q['t']=='M':
        me,ce,ta=gm[q['n']]; tri+=len(me.loop_triangles) or len(me.polygons); nm+=1
        if not q['n'].endswith('_Corps'):
            m=mat(q['r'],q['a'],q['m']); k=(q['n'],m.name)
            if k not in par: e=me.copy(); e.materials.clear(); e.materials.append(m); par[k]=e
            me=par[k]
        # ce, ta : repere Blender (x, -z, y) -> facteurs dans le repere Roblox
        t=(q['s'][0]/ta[0],q['s'][1]/ta[2],q['s'][2]/ta[1])
        mw=P@M@Matrix.Diagonal((*t,1))@P.inverted()@Matrix.Translation(-ce)
    else:
        base=sph if 'Ball' in q['t'] else cy if 'Cylinder' in q['t'] else we if q['t']=='W' else cube
        m=mat(q['r'],q['a'],q['m']); k=(base.name,m.name)
        if k not in par: e=base.copy(); e.materials.append(m); par[k]=e
        me=par[k]; mw=P@M@Matrix.Diagonal((*q['s'],1))
    o=bpy.data.objects.new('p',me); ville_.objects.link(o); o.matrix_world=mw; o['nom_piece']=q['n']
    if max(q['s'])>1500: o.visible_shadow=False; o.visible_diffuse=False
print(carte,'meshes poses',nm,'triangles',tri,'parts',len(D['parts']))
so=D.get('soleil') or {'Neon':(.5,(.75,.7,1),(50,0,-40)),'Toits':(2.2,(1,.62,.36),(68,0,50)),'Forge':(.6,(1,.55,.35),(35,0,-40)),'Orbite':(2.4,(1,.96,.9),(48,0,35)),'Temple':(2.8,(1,.9,.72),(48,0,35)),'Glacier':(2.6,(1,.94,.84),(50,0,35))}[nom]
l=bpy.data.lights.new('sun','SUN'); l.energy=so[0]; l.color=so[1]; l.angle=.03; o=bpy.data.objects.new('sun',l); sc.collection.objects.link(o); o.rotation_euler=[math.radians(a) for a in so[2]]

sc['lums']=json.dumps(D['lumieres']); bpy.ops.wm.save_as_mainfile(filepath=f'{S}/film/maps/{carte}.blend',compress=False)
