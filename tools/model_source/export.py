"""glTF 2 binary writer, with normalized skin weights and local TRS animations."""
from geo import *
import json,struct,os
from functools import lru_cache
@lru_cache(None)
def linear(hexcode):
    v=np.array(list(bytes.fromhex(hexcode.lstrip('#')[:6])))/255.
    return np.where(v<.04045,v/12.92,((v+.055)/1.055)**2.4)
def axis(v):
    return np.stack([v[...,0],v[...,2],-v[...,1]],-1)
def save(name,scale,weightfunc,clips,path='characters'):
    ns=list(bones)
    index={k:i for i,k in enumerate(ns)}
    origins=axis(np.stack([bones[k][0] for k in ns]))*scale
    children=[[] for _ in ns]
    nod=[]
    for i,k in enumerate(ns):
        p=bones[k][1]
        if p: children[index[p]].append(i)
        nod.append(dict(name=k,translation=(origins[i]-(origins[index[p]] if p else 0)).tolist()))
    for i,l in enumerate(children):
        if l:nod[i]['children']=l
    nod.append(dict(name=name,skin=0,mesh=0))
    data=bytearray()
    views=[];acc=[]
    def add(a,typ='VEC3',ctype=5126,mm=False,normalized=False):
        while len(data)%4:data.append(0)
        arr=np.ascontiguousarray(a,dtype={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[ctype])
        assert np.isfinite(arr).all()
        views.append(dict(buffer=0,byteOffset=len(data),byteLength=arr.nbytes))
        data.extend(arr.tobytes())
        ac=dict(bufferView=len(views)-1,componentType=ctype,count=len(a),type=typ)
        if mm:ac.update(min=arr.reshape(len(a),-1).min(0).tolist(),max=arr.reshape(len(a),-1).max(0).tolist())
        if normalized:ac['normalized']=True
        acc.append(ac)
        return len(acc)-1
    ibm=np.tile(np.eye(4),(len(ns),1,1));ibm[:,3,:3]=-origins
    sk=dict(name=name+'_rig',joints=list(range(len(ns))),skeleton=0,inverseBindMatrices=add(ibm,'MAT4'))
    mats=[];prims=[];tr=0;bounds=[]
    groups=[[],[],[]]
    for v,f,col,b,sm in parts:
        k=1 if col in [GOLD,LIGHTGOLD,BRONZE,SILVER] else 2 if col in ['006FAF','08846C','CF233C','9437BD','15BECA'] else 0
        if not sm:v=v[f.ravel()];f=np.arange(len(v)).reshape(-1,3)
        groups[k].append((v,f,col,b))
    for gi,g in enumerate(groups):
        if not g:continue
        mats.append(dict(name=['Silk & skin','Chased metal','Cut stones'][gi],doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=[0,.62,.16][gi],roughnessFactor=[.63,.32,.24][gi])))
        verts=[];faces=[];colors=[];tags={};i=0
        for v,f,col,b in g:
            verts.append(v);faces.append(f+i)
            colors.append(np.broadcast_to(linear(col),(len(v),3)))
            tags.setdefault(b,[]).append(np.arange(i,i+len(v)));i+=len(v)
        v=np.vstack(verts);f=np.vstack(faces);colors=np.vstack(colors)
        normf=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
        valid=np.linalg.norm(normf,axis=1)>1e-13
        f=f[valid];normf=normf[valid]
        nor=np.zeros_like(v)
        for h in range(3):np.add.at(nor,f[:,h],normf)
        ln=np.linalg.norm(nor,axis=1);nor[ln<1e-12]=[0,0,1];nor/=np.linalg.norm(nor,axis=1)[:,None]
        J=np.zeros((i,4),np.int32);W=np.zeros((i,4))
        for tag,which in tags.items():
            idx=np.concatenate(which)
            if tag in index:
                J[idx,0]=index[tag];W[idx,0]=1
            else:
                ws=weightfunc(tag,v[idx])
                dataw=np.stack(list(ws.values()),axis=1)
                whichw=np.argsort(-dataw,axis=1)[:,:4];l=whichw.shape[1]
                J[idx,:l]=np.array([index[t] for t in ws])[whichw]
                W[idx,:l]=np.take_along_axis(dataw,whichw,axis=1)
        assert W.sum(1).min()>0
        W/=W.sum(1)[:,None];J[W==0]=0
        use,ind=np.unique(f.reshape(-1),return_inverse=True)
        pos=axis(v[use])*scale
        bounds.append([pos.min(0),pos.max(0)])
        attrs=dict(POSITION=add(pos,mm=True),NORMAL=add(axis(nor[use])),COLOR_0=add(colors[use]),JOINTS_0=add(J[use],'VEC4',5121),WEIGHTS_0=add(W[use],'VEC4'))
        prims.append(dict(attributes=attrs,indices=add(ind.flatten(),'SCALAR',5125 if len(use)>65535 else 5123),material=len(mats)-1))
        tr+=len(f)
    anim=[]
    for title,dur,channels in clips:
        sam=[];chan=[]
        for k,(vec,angles) in channels.items():
            a=np.radians(np.array(angles))/2
            q=np.column_stack([np.sin(a)[:,None]*axis(norm(np.asarray(vec,dtype=float))),np.cos(a)])
            chan.append(dict(sampler=len(sam),target=dict(node=index[k],path='rotation')))
            sam.append(dict(input=add(np.linspace(0,dur,len(a)),'SCALAR',mm=True),output=add(q,'VEC4'),interpolation='LINEAR'))
        anim.append(dict(name=title,samplers=sam,channels=chan))
    doc=dict(asset=dict(version='2.0',generator='Ramayana | procedural character workshop'),scene=0,scenes=[dict(name=name,nodes=[0,len(ns)])],nodes=nod,accessors=acc,bufferViews=views,buffers=[dict(byteLength=len(data))],materials=mats,meshes=[dict(name=name,primitives=prims)],skins=[sk],animations=anim)
    js=json.dumps(doc,separators=(',',':')).encode()
    js+=b' '*(-len(js)%4);data+=bytes(-len(data)%4)
    os.makedirs(path,exist_ok=True)
    with open(f'{path}/{name}.glb','wb') as h:
        h.write(struct.pack('<4sIIII',b'glTF',2,28+len(js)+len(data),len(js),0x4E4F534A)+js+struct.pack('<II',len(data),0x004e4942)+data)
    print(name,tr,'tris',len(ns),'joints',flush=True)
    return dict(name=name,triangles=tr,joints=len(ns),height=round(float(np.max(np.array(bounds)[:,1,1])),3),clips=[e['name'] for e in anim])
