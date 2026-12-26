# 🧱 OÙ LES MODÈLES 3D DÉPASSENT DE LEURS MURS INVISIBLES : écrit src/client/Reliefs.luau (lu par Degager.luau, qui écarte la
# caméra quand on est collé à un mur). À refaire si un décor ou la forme d'une carte change. (Python avec bpy : voir README)
#   D'abord, pour chaque carte et arène, les deux JSON de tests/cartes.luau ou tests/arenes_duel.luau (voir tests/solides.py), puis :
#   python blender/reliefs.py -- <dossier> <carte ou arène>       (THEME=Temple pour une arène de duel), une fois par carte
#   python blender/reliefs.py -- <dossier> --ecrire               quand elles sont toutes faites
import sys, glob, os
A=sys.argv[sys.argv.index('--')+1:]
def ecrire(S):
    import json,collections
    import numpy as np
    D=collections.defaultdict(list)
    for f in glob.glob(S+'/relief_*.json'):
        for n,e in json.load(open(f)).items(): D[n]+=e['c']
    sortie={}; tot=0
    for n,c in sorted(D.items()):
        a=np.array(c,float); s=a[:,3:6].max(0); pres=a[:,6]==1
        if s.max()>90 or 'Sol_' in n or 'Trampoline' in n: 
            if not n.startswith('D_TempleFalaise'): continue
        if not pres.any():
            if s.max()<=16: sortie[n]={'N':[1,1,1],'B':[(0,0,0,1,1,1)],'s':s.tolist(),'pres':0.}; tot+=1
            continue
        a=a[pres]
        pas=max(.6,s.max()/64)
        N=np.maximum(1,np.ceil(s/pas).astype(int)); G=np.zeros(N,bool)
        # petits objets sans mur derriere : toute la surface ; grands : seulement pres des murs
        for d in ((0,0,0),(.2,0,0),(-.2,0,0),(0,.2,0),(0,-.2,0),(0,0,.2),(0,0,-.2)):
            p=a[:,:3]+np.array(d)/a[:,3:6]; i=np.clip(np.floor((p+.5)*N).astype(int),0,N-1); G[tuple(i.T)]=True
        # fusion gloutonne
        B=[]; L=G.copy()
        while L.any():
            i0,j0,k0=np.argwhere(L)[0]; i1,j1,k1=i0+1,j0+1,k0+1
            while True:
                m=0; q=None
                for ax in range(3):
                    b=[i0,i1,j0,j1,k0,k1]; b[ax*2+1]+=1
                    if b[ax*2+1]>N[ax]: continue
                    t=[slice(b[0],b[1]),slice(b[2],b[3]),slice(b[4],b[5])]; t[ax]=slice(b[ax*2+1]-1,b[ax*2+1])
                    pl=[slice(b[0],b[1]),slice(b[2],b[3]),slice(b[4],b[5])]
                    if G[tuple(t)].mean()>=.6 and G[tuple(pl)].mean()>=.75:
                        v=G[tuple(t)].size
                        if v>m: m=v;q=b
                if q is None: break
                i0,i1,j0,j1,k0,k1=q
            L[i0:i1,j0:j1,k0:k1]=False
            B.append((i0,j0,k0,i1,j1,k1))
        sortie[n]={'N':N.tolist(),'B':B,'s':s.tolist(),'pres':float(pres.mean())}; tot+=len(B)
    def c(v): v+=35; return chr(126 if v==92 else v) # (pas de \\ dans une chaîne Luau)
    l=['--!strict','-- 🧱 OÙ LES MODÈLES 3D DÉPASSENT DE LEURS MURS INVISIBLES (fichier calculé par blender/reliefs.py : ne pas le modifier à la main)','-- Pour chaque pièce : sa grille (3 nombres), puis des boîtes (6 nombres chacune), un caractère par nombre. Lu par Degager.luau.','','local Reliefs: { [string]: string } = {']
    for n,v in sorted(sortie.items()): l.append('\t%s = "%s",'%(n,''.join(c(int(x)) for x in list(v['N'])+[y for q in v['B'] for y in q])))
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../src/client/Reliefs.luau'),'w').write('\n'.join(l+['}','','return Reliefs','']))
    print(len(sortie),'pièces,',tot,'boîtes')
if A[1]=='--ecrire': ecrire(A[0]); sys.exit()
import bpy, json, math, os, sys, random, collections
from mathutils import Matrix, Vector
A=sys.argv[sys.argv.index('--')+1:]; S, nom=A[0], A[1]; N=int(A[2]) if len(A)>2 else 20000
G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'export/decors'); theme=os.environ.get('THEME',nom)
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
import numpy as np
T=BVHTree.FromPolygons(SV,SF); up=Vector((0,0,1)); Pi=P.inverted()
parts=[q for q in json.load(open(f'{S}/decor_{nom}.json'))['parts'] if q['t']=='M' and q['a']<.7]
vus=collections.Counter(); sortie={}; random.seed(3)
random.shuffle(parts)
PAS=.5
cache={}
def points(n,s):
    """des points sur la surface, dans le repere de la piece (studs)"""
    me,ce,ta=gm[n]; k=(n,s)
    if k in cache: return cache[k]
    me.calc_loop_triangles(); V=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',V); V=V.reshape(-1,3)-np.array(ce)
    # blender -> roblox : (x,y,z) -> (x,z,-y)
    V=np.stack([V[:,0]*s[0]/ta[0],V[:,2]*s[1]/ta[2],-V[:,1]*s[2]/ta[1]],1)
    t=np.empty(len(me.loop_triangles)*3,int); me.loop_triangles.foreach_get('vertices',t); t=t.reshape(-1,3); a,b,c=V[t[:,0]],V[t[:,1]],V[t[:,2]]
    aire=np.linalg.norm(np.cross(b-a,c-a),axis=1)/2; nb=np.minimum(np.maximum(1,np.ceil(aire*5)).astype(int),4000); r=np.repeat(np.arange(len(t)),nb)
    rng=np.random.default_rng(1); u,v=rng.random(len(r)),rng.random(len(r)); m=u+v>1; u[m]=1-u[m]; v[m]=1-v[m]
    p=a[r]+(b-a)[r]*u[:,None]+(c-a)[r]*v[:,None]
    q=np.unique(np.round(np.concatenate([p,V])/.3).astype(int),axis=0)*.3
    cache[k]=q; return q
for q in parts:
    n=q['n']
    if '_Verre' in n: continue
    s=tuple(round(x,1) for x in q['s']); k=(n,s)
    if vus[k]>=(5 if max(s)>14 else 10): continue
    vus[k]+=1
    x,y,z,*r=q['c']; R=np.array(r).reshape(3,3); C=np.array([x,y,z]); pts=points(n,s)
    if len(pts)>60000: pts=pts[np.random.default_rng(2).permutation(len(pts))[:60000]]
    e=sortie.setdefault(n,{'taille':[0,0,0],'c':set(),'pres':0})
    monde=pts@R.T+C
    for l,w in zip(pts,monde):
        p=Vector((w[0],-w[2],w[1]))
        h=T.find_nearest(p,3.2)
        if h[0] is None: 
            e['c'].add((round(l[0]/s[0],3),round(l[1]/s[1],3),round(l[2]/s[2],3),*s,0)); continue
        d=h[3]
        if d<.75: continue
        u=(h[0]-p)/d; f=0; e['pres']+=1
        while d-f>.85 or f==0:
            m=p+u*f; f+=.35
            if T.find_nearest(m,.75)[0] is not None or T.find_nearest(m-up*1.4,.8)[0] is not None: continue
            g=Pi@m; g=(np.array(g)-C)@R
            e['c'].add((round(g[0]/s[0],3),round(g[1]/s[1],3),round(g[2]/s[2],3),*s,1))
# (une carte à la fois : le résultat attend dans le dossier que toutes soient faites)
json.dump({n:{'pres':e['pres'],'c':sorted(e['c'])} for n,e in sortie.items() if e['c']},open(f'{S}/relief_{nom}.json','w'))
print(nom,len(sortie),sum(len(e['c']) for e in sortie.values()))
