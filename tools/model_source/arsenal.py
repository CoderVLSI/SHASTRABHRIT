"""Ramayana modular arsenal. Run from project root with Python 3 and NumPy.
Model-space dimensions in millimeters. Authoring axes X right, Z up, -Y front.
The GLB writer converts to meters and Y-up. Bows expose a Draw morph.
"""
import numpy as np, math, json, struct
from math import sin,cos,pi,sqrt
from pathlib import Path
D=Path('equipment')
D.mkdir(exist_ok=True)
A=np.asarray
tau=pi*2
gold='eda832';sun='ffda64';brass='a85316';ivory='ffefc6';leather='653224';dark='2c1647'
indigo='402488';green='087458';red='bf1235';jade='0ce6e8';silver='e3ebff';iron='8b8daa';amethyst='9441f5';bark='81402a'
def unit(v):return v/max(np.linalg.norm(v),1e-9)
def path(ps,n=4):
    p=A(ps,dtype=float);v=np.gradient(p,axis=0)
    return np.array([p[i]+t*(v[i]+t*(3*(p[i+1]-p[i])-2*v[i]-v[i+1]+t*(v[i]+v[i+1]-2*(p[i+1]-p[i])))) for i in range(len(p)-1) for t in np.arange(n)/n]+[p[-1]])
def part(p,f,c):
    base=geo.setdefault(c,[[],[]]);idx=len(base[0])
    base[0].extend(p);base[1].extend(A(f)+idx)
def skin(rings,c,caps=True):
    n=len(rings[0]);p=A(rings).reshape(-1,3).tolist();f=[]
    for k in range(len(rings)-1):
        for i in range(n):
            a=k*n+i;b=k*n+(i+1)%n
            f.extend([(a,b,a+n),(a+n,b,b+n)])
    if caps:
        for o,d in [(0,-1),((len(rings)-1)*n,1)]:
            m=len(p);p.extend(p[o:o+n]);f.extend([(m,m+i,m+i+1) if d==1 else (m,m+i+1,m+i) for i in range(1,n-1)])
    part(p,f,c)
def sweep(rows,c,n=12,shape=None):
    # x y z width depth, with ring axis along tangent
    rows=A(rows,float);P=rows[:,:3]
    ring=[];last=A([0.,1.,0.])
    uv=A(shape if shape is not None else [(cos(t),sin(t)) for t in np.arange(n)*tau/n])
    for t,row in zip(np.gradient(P,axis=0),rows):
        t=unit(t);u=unit(np.cross(last,t))
        if np.linalg.norm(u)<.9:u=unit(np.cross([0,0,1],t))
        last=np.cross(t,u)
        ring.append(row[:3]+uv[:,0:1]*u*row[3]+uv[:,1:2]*last*row[-1])
    skin(ring,c)
def wire(ps,r,c,n=7,s=1):
    rows=[[*p,w,w] for p,w in zip(ps,r if np.ndim(r) else [r]*len(ps))]
    sweep(path(rows,s) if s>1 else rows,c,n)
def lat(q,c,n=20,x=0,y=0,caps=True):
    skin([[(x+r*cos(t),y+r*sin(t),z) for t in np.arange(n)*tau/n] for z,r in q],c,caps)
def rod(a,b,r,c,n=12):lat([(a,r),(b,r)],c,n)
def collar(z,r,h,c=gold,n=16):
    lat([(z+a*h/2,r*b) for a,b in [(-1,.83),(-.68,.98),(-.42,1),(.42,1),(.68,.98),(1,.83)]],c,n)
def orb(o,r,c,n=12,m=8):
    if np.ndim(r)==0:r=[r]*3
    skin([[A(o)+A(r)*[cos(a)*cos(t),cos(a)*sin(t),sin(a)] for t in np.arange(n)*tau/n] for a in np.linspace(-1.558,1.558,m+1)],c)
def jewel(x,y,z,r,c):
    orb((x,y,z),(r*.87,r*.32,r*1.15),brass)
    sgn=1 if y>=0 else -1
    orb((x,y+sgn*r*.14,z),(r*.76,r*.36,r),sun)
    orb((x,y+sgn*r*.31,z),(r*.61,r*.38,r*.82),c,10,6)
def lotus(x,y,z,r,d=1,n=8):
    for t in np.arange(n)*tau/n:
        sweep([[x+r*u*cos(t),y+r*u*sin(t),z+d*r*h,r*w,r*w] for u,h,w in [(.18,0,.16),(.52,.45,.295),(.74,.91,.23),(1,1.23,.025)]],gold,8)
    sweep([[x,y,z+d*r*h,r*w,r*w] for h,w in [(0,.21),(.65,.58),(1,.5),(1.6,.02)]],sun,10)
def helix(a,b,r,w,c,f=4,n=40,off=0):
    wire([(r*cos(t),r*sin(t),a+(b-a)*u) for u in np.linspace(0,1,n) for t in [tau*u*f+off]],w,c,6)
def leaf(ps,c,y=0,s=3,n=10):
    sweep(path([[x,y,z,a,b] for x,z,a,b in ps],s),c,n)
def inlay(ps,y,c=gold,w=1.4):
    wire([(x,y,z) for x,z in ps],w,c,7,4)
manifest={}; geo={}
components={}
(D/"components").mkdir(exist_ok=True)
def normals(p,f):
    sums=np.zeros_like(p)
    a,b,c=p[f].transpose(1,0,2)
    N=np.cross(b-a,c-a)
    for i in range(3):np.add.at(sums,f[:,i],N)
    v=np.linalg.norm(sums,axis=1)
    sums[v<1e-16]=[0,0,1]
    return sums/np.linalg.norm(sums,axis=1)[:,None]
def save(name,role,anchor='Grip',draw=None,component=False,**extra):
    global geo
    binary=bytearray();views=[];acc=[];mats=[];prims=[]
    def buf(a,inds=False,bounds=False):
        while len(binary)%4:binary.extend(b'\0')
        raw=a.astype('<u4' if inds else '<f4').tobytes()
        views.append(dict(buffer=0,byteOffset=len(binary),byteLength=len(raw),target=34963 if inds else 34962));binary.extend(raw)
        entry=dict(bufferView=len(views)-1,componentType=5125 if inds else 5126,count=a.size if inds else len(a),type='SCALAR' if inds else 'VEC3')
        if bounds:entry.update(min=a.astype('f').min(axis=0).tolist(),max=a.astype('f').max(axis=0).tolist())
        acc.append(entry);return len(acc)-1
    def conv(v):return v[:,[0,2,1]]*[.001,.001,-.001]
    count=0;meshdict=dict(name=name,primitives=prims)
    if draw:meshdict.update(weights=[0.],extras={'targetNames':['Draw']})
    for col,(vs,fs) in geo.items():
        vs=A(vs);fs=A(fs);count+=len(fs)
        metal=col in [gold,sun,silver,iron,brass]
        rgb=[(u/255)**2.2 for u in bytes.fromhex(col)]
        mat=dict(name='Inlay_'+col,pbrMetallicRoughness=dict(baseColorFactor=rgb+[1],metallicFactor=.58 if metal else .09,roughnessFactor=.29 if metal else .43))
        if col in [jade,'ff6123','61f3f4','d3fa79','c17af3','fff16e']:mat.update(emissiveFactor=(A(rgb)*.52).tolist())
        p=conv(vs);N=normals(p,fs)
        d=dict(attributes=dict(POSITION=buf(p,bounds=True),NORMAL=buf(N)),indices=buf(fs,True),material=len(mats))
        if draw:
            q=conv(draw(vs.copy()));d.update(targets=[dict(POSITION=buf(q-p,bounds=True),NORMAL=buf(normals(q,fs)-N))])
        mats.append(mat);prims.append(d)
    ext=np.ptp(conv(A([p for v,f in geo.values() for p in v])),axis=0)
    info=dict(role=role,pivot=anchor,dimensionsXYZ_m=ext.round(4).tolist(),triangles=count,**extra)
    (components if component else manifest)[name+'.glb']=info;print(name,count,ext.round(3))
    doc=dict(asset=dict(version="2.0",generator="Ramayana / arsenal.py"),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=name,extras=info)],meshes=[meshdict],materials=mats,buffers=[dict(byteLength=len(binary))],bufferViews=views,accessors=acc)
    j=json.dumps(doc,separators=(',',':')).encode()
    j+=b' '*(-len(j)%4)
    (D/('components' if component else '')/(name+'.glb')).write_bytes(struct.pack('<4s4I',b'glTF',2,28+len(j)+len(binary),len(j),0x4e4f534a)+j+struct.pack('<2I',len(binary),0x004e4942)+binary)
    geo={}
def bow(rama):
    body,stone=(indigo,jade) if rama else (green,red)
    scale=1 if rama else .854
    rod(-110,110,18,body);helix(-85,85,18,1.75,brass,9,80)
    for d in [-1,1]:
        for h in (84,102,124):collar(h*d,26 if h==102 else 22,18)
        lotus(0,0,119*d,27,d)
        # carved recurved limb with flared shoulder and onlaid double rails
        pts=path([(0,0,135,19,16),(-10,0,205,27,18),(-54,0,263,37,20),(-78,0,305,53,22),(-88,0,365,55,21),(-69,0,446,44,19),(-21,0,529,34,17),(55,0,614,26,14),(128,0,682,20,12),(157,0,727,17,11),(159,0,762,16,11),(142,0,784,13,10),(119,0,783,5,7)],4)
        pts[:,2]*=d
        sweep(pts,body,16)
        V=np.gradient(pts[:,:3],axis=0);U=np.cross(A([0,1,0]),V);U/=np.linalg.norm(U,axis=1)[:,None]
        for side in [1,-1]:
            wire(pts[:,:3]+side*pts[:,3:4]*U,4.5,gold)
            for front in [-1,1]:
                wire(pts[:,:3]+side*pts[:,3:4]*U*.86+[0,front*.5,0]*pts[:,4:5],1.8,sun,6)
        for f in [-1,1]:
            y=21*f
            # kirtimukha-inspired framed lotus jewel
            for s in [-1,1]:
                inlay([(-86+u*s,v*d) for u,v in [(0,287),(27,304),(31,353),(21,379),(0,403)]],y*.91,gold,4)
                inlay([(-86+u*s,v*d) for u,v in [(0,301),(16,316),(18,352),(0,374)]],y*1.04,sun,2.6)
            orb((-86,y,338*d),(13,7,23),stone)
            for x,h,w in [(-86,404,6),(-86,282,5),(-55,454,6),(-13,210,5),(35,593,4)]:
                orb((x,y*(1 if h in [404,282] else .76),d*h),w,gold,8,5)
            for line,depth in [([(-75,413),(-40,442),(-31,476),(-9,509),(14,520),(11,504),(-5,505)],17),([(-37,445),(-52,488),(-75,498)],16),([(-23,243),(-21,216),(-2,187),(8,197),(-1,203)],16),([(24,563),(50,595),(78,612),(111,655)],13)]:
                inlay([(u,v*d) for u,v in line],f*depth,gold,2.9)
        lotus(142,0,782*d,42,d)
        wire([(174,0,714*d),(169,0,750*d),(159,0,784*d),(145,0,791*d),(120,0,783*d),(95,0,771*d)],[3,10,14,19,11,1.4],gold,11,3)
        orb((174,0,735*d),7,sun)
    # golden rim guards on each limbs' wedge
        for f in [-1,1]:
            inlay([(-65,415*d),(-46,430*d),(-37,466*d),(-22,491*d)],f*19,sun,2.2)
            inlay([(-96,426*d),(-83,448*d),(-78,462*d),(-71,455*d),(-80,442*d)],f*18,sun,2.4)
    # center jewel on forward face, leaves grip clear
    orb((-18,0,0),(12,24,33),gold)
    orb((-25,0,0),(9,19,26),stone)
    wire([(174,0,z) for z in [-735,0,735]],1.75,ivory,8)
    for col,(vs,fs) in geo.items():geo[col]=[A(vs)*scale,fs]
    def bend(v):
        z=v[:,2]/scale;h=np.abs(z)/735
        is_string=(np.abs(v[:,0]/scale-174)<2)&(h<.05)
        v[:,0]+=scale*np.where(is_string,530,195*h**2.55)
        v[:,2]*=(1-.11*h**2.5)
        return v
    save('Rama_Kodanda' if rama else 'Lakshmana_Bow','Recurved bow',draw=bend,shoot_axis='-X',string_center_X_m=[round(scale*r*.001,5) for r in [174,704]],morph='Draw 0..1')
def quiver():
    lat([(-315,64),(-282,70),(240,85),(306,90),(321,89),(321,81),(302,80),(240,77),(-293,59)],dark,28)
    for z,r,h in [(-306,75,22),(-260,78,14),(-210,79,10),(-119,81,10),(174,88,12),(229,89,16),(266,91,14),(313,95,21)]:
        # empty center at rim
        inner=60+(z+315)/632*21
        lat([(z-h/2,r-3),(z-h/3,r),(z+h/3,r),(z+h/2,r-3),(z+h/2,inner),(z-h/2,inner),(z-h/2,r-3)],gold,28,caps=False)
    for z,r,h in [(-235,72,17),(198,84,19),(289,87,14)]:
        for i in range(24):
            a=tau*i/24
            orb((r*cos(a),r*sin(a),z),(7,7,h),gold,6,4)
    for s in [-1,1]:
        wire([(x*s,y,z) for x,y,z in [(0,-78,-94),(44,-61,-87),(48,-64,-50),(50,-65,73),(43,-71,103),(29,-79,121),(0,-84,151)]],5,gold,8,4)
        wire([(x*s,y,z) for x,y,z in [(0,-78,-54),(24,-76,-7),(33,-74,41),(9,-81,71),(0,-85,117)]],4,sun,8,4)
        for h in [-80,69,84]:orb((s*49,-68,h),(9,8,5),sun,10,5)
    jewel(0,-81,20,26,jade)
    lotus(0,-77,-198,35,1)
    strap=path([(58,0,-236,8,22),(111,0,-171,8,23),(143,0,-69,8,23),(143,0,80,8,23),(113,0,196,8,23),(74,0,261,8,23)])
    sweep(strap,indigo,10)
    for d in [-1,1]:wire(strap[:,:3]+[0,d*22,0],2.4,brass)
    for x,z in [(117,-153),(124,166),(85,245)]:jewel(x,-21,z,17,gold)
    save('Quiver','Empty quiver with strap','Body center',opening_center_m=[0,.321,0],opening_radius_m=.081)
def gada():
    lat([(-294,1),(-267,23),(-230,47),(-182,29),(-163,24),(-133,23),(121,22),(247,26),(305,34),(374,43),(411,60),(452,70)],brass,20)
    for a in np.arange(12)*tau/12:
        wire([(r*cos(a),r*sin(a),z) for z,r in [(-150,22),(108,21),(292,27),(354,35)]],4.5,gold)
    for z,r,h in [(-182,36,21),(-144,31,15),(-90,29,14),(60,29,16),(147,34,20),(286,37,24),(313,42,16),(396,85,26),(688,154,17),(746,104,20),(773,67,22)]:collar(z,r,h,gold,24)
    for z,rx,rz in [(-228,49,47),(354,52,42),(555,189,159)]:orb((0,0,z),(rx,rx,rz),brass,28,16)
    for a in np.arange(16)*tau/16:
        for z,R,h in [(-228,50,45),(350,54,43),(555,203,161)]:
            sweep([[u*R*cos(a),u*R*sin(a),z+h*v,w*R,w*R] for u,v,w in [(.15,-.96,.06),(.48,-.82,.13),(.70,-.60,.17),(.83,-.29,.188),(.87,0,.19),(.83,.29,.188),(.70,.60,.17),(.48,.82,.13),(.15,.96,.06)]],gold,10)
        sweep([[u*cos(a),u*sin(a),z,w,w] for u,z,w in [(82,393,9),(120,405,23),(155,433,18),(177,468,1)]],sun,9)
        sweep([[u*cos(a),u*sin(a),z,w,w] for u,z,w in [(78,750,9),(116,725,25),(154,701,21),(185,672,1)]],gold,9)
    lat([(690,152),(713,132),(751,88),(786,59)],brass,28)
    lotus(0,0,779,45);lotus(0,0,-264,29,-1)
    for f in [-1,1]:
        jewel(0,-f*149,717,34,red);jewel(0,-f*211,555,51,red)
        for s in [-1,1]:
            wire([(x*s,f*y,z) for x,y,z in [(0,156,427),(64,189,486),(82,197,558),(59,183,632),(0,159,679)]],7,sun,8,4)
    save('Hanuman_Gada','Lotus mace')
def sword():
    rod(-85,110,22,dark)
    helix(-69,78,22,2.1,gold,7,100)
    for z in [-85,-68,72,98,168]:collar(z,30,19)
    orb((0,0,-126),(37,23,46),gold)
    for f in [-1,1]:jewel(0,f*20,-126,24,amethyst)
    lotus(0,0,-153,20,-1)
    for s in [-1,1]:
        for f in [-1,1]:
            inlay([(s*x,z) for x,z in [(11,-96),(32,-95),(43,-106),(35,-126),(27,-114)]],16*f,gold,5)
        leaf([(s*x,z,r,r*.72) for x,z,r in [(0,119,34),(36,124,25),(75,133,14),(102,147,16),(112,172,12),(96,195,1)]],gold)
        leaf([(s*x,z,r,r*.75) for x,z,r in [(50,129,10),(87,116,12),(104,94,11),(90,75,1)]],gold)
        for f in [-1,1]:
            inlay([(s*x,z) for x,z in [(6,117),(36,124),(60,133),(97,137),(108,151)]],f*15,sun,3.6)
    # sharpened crescent with central fuller and needle point
    blade=path([(0,0,149,52,13),(3,0,277,45,12),(43,0,410,52,12),(89,0,546,57,10),(94,0,675,50,9),(56,0,791,35,7),(9,0,865,18,4),(-42,0,913,.5,.5)],5)
    sweep(blade,silver,shape=[(1,0),(.29,.98),(0,1),(-.74,.66),(-1,0),(-.74,-.66),(0,-1),(.29,-.98)])
    V=np.gradient(blade[:,:3],axis=0);U=np.cross(A([0,1,0]),V);U/=np.linalg.norm(U,axis=1)[:,None]
    for f in [-1,1]:
        sweep(np.column_stack([blade[:-2,:3]-.28*U[:-2]*blade[:-2,3:4]+[0,f*.85,0]*blade[:-2,4:5],blade[:-2,3]*.45,blade[:-2,4]*.22]),iron,10)
        for h,x in [(252,0),(335,17),(418,46),(637,93),(717,81)]:
            inlay([(x+u,h+v) for u,v in [(-29,-37),(10,-4),(5,13),(-13,16),(-20,-2),(-7,-5)]],f*(13 if h<=420 else 10),silver,2.6)
        leaf([(58,528,.5,.5),(76,504,7,6),(103,506,9,5),(121,531,6,5),(112,561,.5,.5)],gold,f*12)
        for s in [-1,1]:
            for shift in [0,22]:
                inlay([(s*x,h+shift) for x,h in [(0,170),(29,144),(55,138)]],f*19,gold,7)
        jewel(0,f*20,130,20,amethyst)
    save('Chandrahasa','Crescent sword')
def spear():
    lat([(-917,1),(-891,17),(-866,25),(-838,19),(-815,18),(394,20),(567,17)],red)
    for h in [-815,-698,-541,-405,-257,-151,132,212,369,495]:
        collar(h,25,27);collar(h+20,22,9,sun);collar(h-20,22,9,brass)
    orb((0,0,-855),(42,42,42),gold);lotus(0,0,-885,29,-1)
    lotus(0,0,513,50)
    for f in [-1,1]:
        for h in [-617,-332,280,428]:
            jewel(0,f*18,h,16,sun)
            for s in [-1,1]:
                inlay([(s*x,h+z) for x,z in [(0,-54),(14,-7),(10,22),(0,44)]],f*15,gold,3)
    leaf([(0,541,17,12),(0,609,57,17),(0,643,93,18),(0,725,59,16),(0,855,21,9),(0,985,1,.9)],gold)
    for f in [-1,1]:
        leaf([(0,578,4,4),(0,630,56,11),(0,646,71,12),(0,731,43,10),(0,856,10,3),(0,913,.3,.3)],red,f*10)
        wire([(0,f*19,611),(0,f*21,738),(0,f*13,846),(0,0,973)],[6,5,4,.9],sun)
        jewel(0,f*22,666,27,sun)
        for s in [-1,1]:
            inlay([(s*x,z) for x,z in [(0,605),(42,648),(0,726)]],f*18,gold,3)
    save('Shakti_Spear','Lance')
def arrow(name,base,light,kind):
    global geo
    plain=name=='Arrow'
    r=5.5 if plain else 8
    mat=bark if plain else base
    rod(19,679,r,mat)
    lat([(0,3),(4,6),(21,9),(38,6)],gold,12)
    for z in [35,175,189,636,652]:collar(z,r+3.5,12,gold,12)
    for a in np.arange(3)*tau/3:
        for k in range(5):
            z=77+22*k
            sweep([[u*cos(a),u*sin(a),z+v,w,b] for u,v,w,b in [(r-2,0,13,2.5),(r+16,-20,14,3),(r+31,-43,10,2),(r+34,-60,1,.7)]],base,8)
            wire([(u*cos(a),u*sin(a),z+v) for u,v in [(r,8),(r+21,-15),(r+33,-42)]],[1.8,1.6,.4],light,5)
    if not plain:
        helix(198,631,r,1.85,light,5,78)
        helix(198,631,r,1.25,gold,5,78,1)
    # Preserve complete projectiles as well as the snap-fit components.
    shaft=geo
    geo={}
    if plain:
        leaf([(0,661,6,6),(0,682,10,10),(0,702,32,9),(0,732,23,8),(0,792,.5,.5)],gold)
        for f in [-1,1]:
            for s in [-1,1]:inlay([(0,671),(s*4,695),(s*17,707)],7*f,sun,2.1)
            wire([(0,11*f,682),(0,10*f,731),(0,0,788)],[3,2.5,.4],sun)
    else:
        lotus(0,0,657,36)
        orb((0,0,680),(14,14,23),light)
    if name=='Agneyastra':
        leaf([(0,685,5,5),(-9,745,30,18),(5,799,26,15),(-6,861,19,12),(12,924,10,7),(4,960,.4,.5)],base)
        for s in [-1,1]:
            for k in range(3):
                x=72-k*20;z=781+k*53
                leaf([(s*8,702,10,10),(s*x*.85,z-54,14,10),(s*x,z-18,10,8),(s*x*.93,z+23,.3,.3)],base,0)
                leaf([(s*7,717,9,5),(s*x*.8,z-47,10,7),(s*x*.93,z-18,6,4),(s*x*.95,z+5,.5,.5)],light,-8)
        for f in [-1,1]:
            leaf([(0,698,4,3),(-4,748,17,10),(7,813,11,7),(-3,887,.4,.4)],light,f*14)
            leaf([(0,710,1,2),(-5,753,10,7),(4,794,.4,.4)],'fff16e',f*19)
    if name=='Varunastra':
        leaf([(0,691,7,8),(0,738,26,13),(0,797,51,18),(0,845,39,14),(0,949,.4,.5)],base)
        for s in [-1,1]:
            blade=[(s*x,z) for x,z in [(0,705),(20,756),(52,761),(68,741),(53,727),(43,737)]]
            inlay(blade,0,base,[10,19,15,9,6,2])
            for f in [-1,1]:
                inlay(blade,f*12,light,[4,7,6,4,3,1])
                inlay([(s*x,z) for x,z in [(0,750),(34,799),(16,865),(0,930)]],f*12,light,[4,7,4,.5])
        orb((0,0,801),(14,23,23),light);orb((6,0,837),(6,18,7),ivory)
    if name=='Vayavyastra':
        for s in [-1,1]:
            for k in range(5):
                z=774+34*k;x=63+10*k
                leaf([(s*7,727+k*18,11,11),(s*x*.65,z-25,16,12),(s*x,z,.4,.5)],base)
                for f in [-1,1]:inlay([(s*9,727+k*18),(s*x*.65,z-25),(s*x,z)],f*10,light,[4,8,.3])
            leaf([(s*5,727,11,10),(s*17,813,16,12),(s*70,868,12,9),(s*102,925,.3,.4)],light)
        orb((0,0,746),(45,23,45),base)
        for f in [-1,1]:
            inlay([(rad*cos(t),746+rad*sin(t)) for t in np.linspace(0,10,17) for rad in [3+4.1*t]],f*21,light,5)
    if name=='Nagastra':
        leaf([(0,685,6,8),(0,844,20,14),(0,864,34,13),(0,956,.6,.6)],base)
        for s in [-1,1]:
            wire([(s*x,s*y,z) for x,y,z in [(0,-10,400),(15,0,466),(0,16,516),(-17,0,561),(0,-21,612),(21,0,657),(0,25,707),(-36,0,752),(0,-28,798),(54,0,827),(66,0,863),(43,0,877),(26,0,875)]],[2,5,6,7,8,9,9,11,12,14,17,12,5],gold,10,4)
            orb((s*39,-4,877),(18,13,10),sun)
            orb((s*34,-16,879),4,red)
            wire([(s*27,0,872),(s*29,0,861)],[2,.4],ivory)
    if name=='Brahmastra':
        rod(681,819,9,gold)
        orb((0,0,812),(74,20,74),sun,32,10)
        for i in range(20):
            t=tau*i/20
            leaf([(r*cos(t+a),812+r*sin(t+a),w,w*.7) for r,a,w in [(61,0,9),(85,.03,10),(109,-.02,6),(143 if i%2==0 else 124,.05,.4)]],gold)
        for f in [-1,1]:
            for rad in [31,67]:
                wire([(rad*cos(t),f*17,812+rad*sin(t)) for t in np.linspace(0,tau,41)],5,gold)
            for t in np.arange(12)*tau/12:
                leaf([(r*cos(t),812+r*sin(t),w,w*.6) for r,w in [(28,4),(43,10),(59,.2)]],gold,17*f)
        orb((0,0,812),(28,29,28),light)
    head=geo
    geo={c:[A(v)-[0.,0.,657.],f] for c,(v,f) in head.items()}
    save(name+'_Head',kind+' head','Attach to shaft',component=True,travel_axis='+Y',shaft_mount_m=[0,.657,0])
    geo=shaft
    if plain:
        save('Shaft','Bare arrow shaft','Nock',component=True,travel_axis='+Y',mount_m=[0,.657,0])
        geo=shaft
    for c,(v,f) in head.items():
        part(v,f,c)
    save(name,kind,'Nock',travel_axis='+Y')
if __name__=='__main__':
    bow(True);bow(False)
    arrow('Arrow',ivory,silver,'Ordinary broadhead arrow')
    quiver();gada();sword();spear()
    for entry in [('Agneyastra','d72719','ff6123','Fire'),('Varunastra','008bbf','61f3f4','Water'),('Vayavyastra','548837','d3fa79','Wind'),('Nagastra',indigo,'c17af3','Serpent'),('Brahmastra',gold,'fff16e','Divine radiance')]:arrow(*entry)
    (D/'manifest.json').write_text(json.dumps(manifest,indent=2))
    (D/'components'/'manifest.json').write_text(json.dumps(components,indent=2))
