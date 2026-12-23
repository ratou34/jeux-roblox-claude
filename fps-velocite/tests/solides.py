# 🎯 Les boîtes invisibles collent-elles au décor ? Lance des milliers de rayons dans une carte et compte ceux qui
# s'arrêtent dans le vide à côté d'un modèle, ou qui passent à travers. (Python avec bpy : voir README)
#   D'abord : lune run tests/cartes.luau build/Velocite.rbxlx <dossier> - , puis la même chose avec « decors » à la fin
#             (ou arenes_duel.luau pour une arène de duel)
#   python tests/solides.py -- <dossier> <carte ou arène> [rayons]     (THEME=Temple pour une arène de duel)
import bpy, json, math, os, sys, random, collections
from mathutils import Matrix, Vector
A=sys.argv[sys.argv.index('--')+1:]; S, nom=A[0], A[1]; N=int(A[2]) if len(A)>2 else 20000
G=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'blender/export/decors'); theme=os.environ.get('THEME',nom)
bpy.ops.wm.read_factory_settings(use_empty=True); vu=bpy.context.scene; gm={}
for c in sorted({'Commun',theme}|({'Navire','Orbite'} if theme=='Glacier' else set())):
    av=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{G}/{c}.glb')
    for o in set(bpy.data.objects)-av:
        me=o.data; vs=[v.co for v in me.vertices]; mi=[min(v[k] for v in vs) for k in range(3)]; ma=[max(v[k] for v in vs) for k in range(3)]
        gm[o.name]=(me,Vector([(a+b)/2 for a,b in zip(mi,ma)]),[max(b-a,.02) for a,b in zip(mi,ma)]); bpy.data.objects.remove(o)
P=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
import bmesh
def mesh(n,f):
    m=bpy.data.meshes.new(n); bm=bmesh.new(); f(bm); bm.to_mesh(m); bm.free(); return m
cube=mesh('c',lambda bm:bmesh.ops.create_cube(bm,size=1)); sph=mesh('s',lambda bm:bmesh.ops.create_uvsphere(bm,u_segments=24,v_segments=14,radius=.5))
def cyl(bm): bmesh.ops.create_cone(bm,cap_ends=True,segments=28,radius1=.5,radius2=.5,depth=1); bmesh.ops.rotate(bm,verts=bm.verts,matrix=Matrix.Rotation(math.pi/2,3,'Y'))
cy=mesh('y',cyl)
def wed(bm):
    v=[bm.verts.new(p) for p in ((-.5,-.5,-.5),(.5,-.5,-.5),(-.5,-.5,.5),(.5,-.5,.5),(-.5,.5,.5),(.5,.5,.5))]
    for f in ((0,1,3,2),(2,3,5,4),(0,4,5,1),(0,2,4),(1,5,3)): bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
we=mesh('w',wed); infos={}
def poser(q,scene):
    x,y,z,*r=q['c']; M=Matrix(((r[0],r[1],r[2],x),(r[3],r[4],r[5],y),(r[6],r[7],r[8],z),(0,0,0,1)))
    if q['t']=='M':
        me,ce,ta=gm[q['n']]; t=(q['s'][0]/ta[0],q['s'][1]/ta[2],q['s'][2]/ta[1]); mw=P@M@Matrix.Diagonal((*t,1))@P.inverted()@Matrix.Translation(-ce)
    else:
        me=sph if 'Ball' in q['t'] else cy if 'Cylinder' in q['t'] else we if q['t']=='W' else cube; mw=P@M@Matrix.Diagonal((*q['s'],1))
    o=bpy.data.objects.new('p',me); scene.collection.objects.link(o); o.matrix_world=mw; infos[o.name]=q
for q in json.load(open(f'{S}/decor_{nom}.json'))['parts']:
    if q['a']<.7: poser(q,vu)
nc=0; SV=[]; SF=[]; SQ=[]; SI=[]
for q in json.load(open(f'{S}/carte_{nom}.json')):
    if q.get('k') and q['a']<.98:
        x,y,z,*r=q['c']; M=P@Matrix(((r[0],r[1],r[2],x),(r[3],r[4],r[5],y),(r[6],r[7],r[8],z),(0,0,0,1)))@Matrix.Diagonal((*q['s'],1))
        me=sph if 'Ball' in q['t'] else cy if 'Cylinder' in q['t'] else we if q['t']=='W' else cube; b=len(SV); SV+=[M@v.co for v in me.vertices]
        for p in me.polygons: SF.append([b+i for i in p.vertices]); SQ.append(nc)
        SI.append(q); nc+=1
from mathutils.bvhtree import BVHTree
T=BVHTree.FromPolygons(SV,SF)
class R: pass
class So:
    def ray_cast(self,_,o,d,distance=1e6):
        h=T.ray_cast(o,d,distance)
        if h[0] is None: return (False,None,None,None,None)
        r=R(); r.name=SQ[h[2]]; return (True,h[0],h[1],None,r)
sol=So(); ds=None
dv=vu.view_layers[0].depsgraph; dv.update()
import numpy as np
VV=[];VF=[];VQ=[];nv=0; noms=[]
for o in vu.collection.objects:
    me=o.data; me.calc_loop_triangles(); a=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',a); a=a.reshape(-1,3); M=np.array(o.matrix_world); VV.append(a@M[:3,:3].T+M[:3,3])
    t=np.empty(len(me.loop_triangles)*3,int); me.loop_triangles.foreach_get('vertices',t); VF.append(t.reshape(-1,3)+nv); nv+=len(a); VQ.append(np.full(len(me.loop_triangles),len(noms))); noms.append(infos[o.name]['n'])
VV=np.concatenate(VV); VF=np.concatenate(VF); VQ=np.concatenate(VQ); print('triangles',len(VF)); B=BVHTree.FromPolygons(VV.tolist(),VF.tolist()); del VV,VF
random.seed(4); LIM=max(abs(q['c'][0]) for q in json.load(open(f'{S}/carte_{nom}.json')) if q.get('k') and max(q['s'])<200 and q['a']<.98)
LIM=min(LIM,250); air=collections.defaultdict(list); fan=collections.defaultdict(list); pos=collections.defaultdict(list); tot=0; na=nf=0
while tot<N:
    x,z=random.uniform(-LIM,LIM),random.uniform(-LIM,LIM); h=sol.ray_cast(ds,P@Vector((x,random.uniform(4,70),z)),Vector((0,0,-1)))
    if not h[0] or h[2].z<.5: 
        tot+=.05; continue
    o=h[1]+Vector((0,0,random.choice((2.2,4.6))))
    for _ in range(8):
        a,p=random.uniform(0,6.283),math.radians(random.gauss(0,12)); d=Vector((math.cos(a)*math.cos(p),math.sin(a)*math.cos(p),math.sin(p))); tot+=1
        hs=sol.ray_cast(ds,o,d,distance=160); hv=vu.ray_cast(dv,o,d,distance=160)
        ls=(hs[1]-o).length if hs[0] else 999; lv=(hv[1]-o).length if hv[0] else 999
        if hs[0] and ls<lv-.8 and hs[2].dot(d)<0:
            g=B.find_nearest(hs[1],15); e=g[3] if g[0] else 15
            if e>.8: na+=1; air[hs[4].name].append((e,infos[hv[4].name]['n'] if hv[0] else '-',(noms[VQ[g[2]]] if g[0] else '-')))
        elif hv[0] and lv<ls-1.5 and hv[2].dot(d)<0:
            g=T.find_nearest(hv[1],15); e=g[3] if g[0] else 15
            if e>1.5: nf+=1; fan[infos[hv[4].name]['n']].append(e); pos[infos[hv[4].name]['n']].append(P.inverted()@hv[1])
print(f'== {nom} : {nc} solides, {int(tot)} rayons ; arretes dans le vide {na/tot*100:.1f}% ; a travers le decor {nf/tot*100:.1f}%')
par=collections.defaultdict(list)
for n,l in air.items():
    q=SI[n]; m=collections.Counter(x[2] for x in l).most_common(1)[0][0]; par[(m,tuple(round(s,1) for s in q['s']))].append((len(l),sum(x[0] for x in l)/len(l),[round(v) for v in q['c'][:3]]))
for k,v in sorted(par.items(),key=lambda t:-sum(x[0] for x in t[1]))[:14]:
    print(f"   vide  {sum(x[0] for x in v):5d}  ecart {sum(x[0]*x[1] for x in v)/sum(x[0] for x in v):.1f}  derriere:{k[0]}  boite {k[1]} x{len(v)}  ex {v[0][2]}")
for n,l in sorted(fan.items(),key=lambda t:-len(t[1]))[:8]: print(f'   travers {len(l):4d}  {n}  {sum(l)/len(l):.1f}  dedans {sum(max(abs(p.x),abs(p.z))<LIM-15 for p in pos[n])}  ex {[tuple(round(v) for v in p) for p in random.sample(pos[n],min(4,len(l)))]}')
