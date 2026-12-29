"""Build calibrated humanoids. Run with Python and numpy, or pass character names as arguments."""
from cast import *
from export import save
from scipy.interpolate import CubicSpline
import sys,json
def ramp(a,b,x):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3-2*t)
def weights(tag,v):
    x,y,z=v.T
    if tag=='Body':
        h=ramp(1.045,.904,z);t=ramp(1.062,1.24,z)
        return {'Hips':h,'Spine':1-h-t,'Chest':t}
    if tag=='Skirt' or tag.startswith('Leg.'):
        h=ramp(.716,.892,z)
        l=ramp(-.104,.104,x) if tag=='Skirt' else np.full(len(v),float(tag=='Leg.L'))
        k=ramp(.405,.526,z)
        return {'Hips':h,'Thigh.L':(1-h)*k*l,'Shin.L':(1-h)*(1-k)*l,'Thigh.R':(1-h)*k*(1-l),'Shin.R':(1-h)*(1-k)*(1-l)}
    if tag.startswith('Arm.'):
        s=tag[-1]
        a,b,d=[bones[t+'.'+s][0] for t in ['UpperArm','Forearm','Hand']]
        along=(v-a)@norm(b-a)
        sh=ramp(.07,-.062,along);el=ramp(-.073,.073,(v-b)@norm(b-a));wr=ramp(-.045,.036,(v-d)@norm(d-b))
        return {'Chest':sh,'UpperArm.'+s:1-sh-el,'Forearm.'+s:el-wr,'Hand.'+s:wr}
    if tag=='Tail':
        spline=CubicSpline(range(9),[bones['Tail'+str(i)][0] for i in range(9)])
        u=np.linspace(0,8,129)
        t=u[((v[:,None,:]-spline(u))**2).sum(2).argmin(1)]
        return {'Tail'+str(i):np.maximum(0,1-np.abs(i-t)) for i in range(9)}
    raise ValueError(tag)
def hand(c,s,d,grip):
    w=c.w**.7
    p=c.wrist[s];f=norm(np.array([.63*d,-.14,-.83]));r=norm(np.cross(f,[0,1,0]))*d;up=np.cross(f,r)*d
    def at(u,v=0,t=0):return p+w*(f*u+r*v+up*t)
    bone='Hand.'+s
    color=c.skin
    mat=np.stack([r,up*d,f],1)
    ell(at(.048),np.array([.05,.028,.071])*w,color,bone,16,9,mat)
    joint('Grip.'+s,at(.102,0,.037),bone)
    for i,name in enumerate(['Index','Middle','Ring','Little','Thumb']):
        thumb=i==4
        if thumb:
            pts=[at(.028,-.031,.003),at(.05,-.056,.024),at(.079,-.062,.036),at(.10,-.055,.04)]
        else:
            off=(i-1.5)*.021
            length=[.091,.099,.089,.074][i]
            pts=[at(.085+length*t,off*(1.0+t*.18),y) for t,y in zip([0,.435,.765,1],[0,.005,.016,.029])]
        parent=bone
        for j in range(3):
            bn=name+str(j+1)+'.'+s
            joint(bn,pts[j],parent);parent=bn
            a,b=pts[j:j+2];rad=(.016 if thumb else .0117)*w*(1-j*.119)
            rod(a,b,rad,rad*.91,color,bn,9);ell(a,[rad]*3,color,bn,9,5)
            grip[bn]=(-r*d,[0,26 if thumb else [43,52,33][j],26 if thumb else [43,52,33][j],0])
        ell(pts[-1],[rad*.91]*3,color,parent,9,5)
def body(c):
    w=c.w; skin=c.skin
    joint('Root',(0,0,0))
    joint('Hips',(0,0,.845),'Root');joint('Spine',(0,0,.98),'Hips')
    joint('Chest',(0,0,1.165),'Spine');joint('Neck',(0,0,1.41),'Chest')
    joint('Head',(0,0,1.506),'Neck');joint('BackSocket',(0,.159*w**.65,1.244),'Chest')
    joint('CrownSocket',(0,0,1.8),'Head')
    torso=c.torso
    if c.female:
        loft(torso[:5],skin,'Body')
        loft(torso[4:9],c.accent,'Body')
        loft(torso[8:],skin,'Body')
    else:
        # Anatomical ribcage and paired pectoral contours, blended into the torso.
        pts=[]; n=48
        zs=sorted(set([r[0] for r in torso]+[round(z,4) for z in np.linspace(1.14,1.401,19)]))
        for z in zs:
            rx,ry=[np.interp(z,*zip(*[(row[0],row[j]) for row in torso])) for j in [1,2]]
            for a in np.arange(n)*2*pi/n:
                x=rx*sin(a);y=-ry*cos(a)
                if y<0:
                    y-=.019*w*math.exp(-((abs(x)/w-.092)/.093)**4-((z-1.288)/.061)**4)*ramp(.00,.036,abs(x))*ramp(.2,.65,cos(a))
                pts.append([x,y,z])
        mesh(pts,grid(n,len(zs))+[tuple(reversed(range(n))),tuple(range(len(pts)-n,len(pts)))],skin,'Body')
    loft([(1.36,.098*w,.081*w),(1.435,.074*w,.07*w),(1.485,.069*w,.065*w),(1.582,.083*w,.077*w)],skin,'Neck')
    grip={};idle={'Spine':([1,0,0],[0,-1.35,0]),'Chest':([1,0,0],[0,-1.5,0]),'Head':([0,0,1],[0,3,0,-3,0]),'Neck':([1,0,0],[0,2,0])}
    for s,d in zip('LR',[1,-1]):
        a,b,e=c.shoulder[s],c.elbow[s],c.wrist[s]
        joint('Clavicle.'+s,(.073*d*w,0,1.36),'Chest')
        joint('UpperArm.'+s,a,'Clavicle.'+s);joint('Forearm.'+s,b,'UpperArm.'+s);joint('Hand.'+s,e,'Forearm.'+s)
        idle['UpperArm.'+s]=([0,d,0],[29,26,29])
        idle['Forearm.'+s]=([-1,0,0],[9,14,9])
        idle['Hand.'+s]=([0,d,0],[-4,-7,-4])
        q=w**.7*(1.13 if c.fat else 1)
        tag='Arm.'+s
        ell(a,[.092*q,.092*q,.088*q],skin,tag,18,11)
        prof=[(-.08,.078),(.10,.089),(.23,.087),(.38,.078),(.55,.079),(.67,.075),(.8,.065),(.94,.058),(1,.059),(1.09,.062),(1.23,.067),(1.34,.064),(1.51,.057),(1.68,.05),(1.83,.044),(1.97,.04),(2.04,.038)]
        tube([mix(a,b,t) if t<=1 else mix(b,e,t-1) for t,r in prof],[r*q for t,r in prof],skin,tag,18)
        hand(c,s,d,grip)
        a,b,e=c.hip[s],c.knee[s],c.ankle[s]
        joint('Thigh.'+s,a,'Hips');joint('Shin.'+s,b,'Thigh.'+s);joint('Foot.'+s,e,'Shin.'+s)
        joint('Toes.'+s,e+[.01*d,-.123,-.075],'Foot.'+s)
        leg='Leg.'+s;foot='Foot.'+s;q=w**.6
        prof=[(0,.09),(.2,.093),(.43,.089),(.75,.071),(.9,.062),(1,.064),(1.11,.061),(1.31,.073),(1.43,.074),(1.61,.061),(1.85,.043),(2,.041),(2.135,.045)]
        tube([mix(a,b,t) if t<=1 else mix(b,e,t-1) for t,r in prof],[r*q for t,r in prof],skin,leg,16)
        x=e[0]
        loft([(z,rx*q,ry*q,x+off*d,y*q) for z,rx,ry,off,y in [(.004,.047,.098,.01,-.031),(.015,.06,.115,.012,-.04),(.038,.06,.118,.01,-.04),(.058,.056,.105,.009,-.03),(.084,.046,.07,.003,0),(.115,.041,.042,0,.02)]],skin,foot,20)
        for i in range(5):
            rr=[.016,.0135,.0128,.0115,.0108][i]
            toe=(x+d*q*(-.032+.024*i),(-.152+.006*i)*q,.021)
            ell(toe,(rr*q,.036*q,.019-i*.0016),skin,'Toes.'+s,10,6)
            if c.name=='Jambavan':rod(toe,np.array(toe)+[0,-.066,-.016],rr,.001,'DCC59B','Toes.'+s,7)
    if c.vanara and c.name!='Jambavan':
        ps=np.array([[0,.10,.833],[-.085,.31,.74],[-.295,.37,.785],[-.424,.372,.989],[-.49,.344,1.234],[-.56,.31,1.455],[-.642,.27,1.616],[-.767,.24,1.54],[-.753,.206,1.391]])
        for i,p in enumerate(ps):
            joint('Tail'+str(i),p,'Hips' if not i else 'Tail'+str(i-1))
            if i in [1,3,5,7]:idle['Tail'+str(i)]=([0,1,0],[0,3,0,-3,0])
        u=np.linspace(0,8,59)
        tube(CubicSpline(range(9),ps)(u),np.interp(u,[0,3,6.4,7.05,7.4,7.78,8],[.036,.027,.025,.042,.046,.034,.001]),skin,'Tail',12)
        for t in [6.59,6.71]:
            a,b=CubicSpline(range(9),ps)([t,t+.075])
            rod(a,b,.035,.036,GOLD,'Tail7')
    return [('Idle',3.6,idle),('Grip',1.5,grip)]
def build(c,test=False,path='characters'):
    clear()
    clips=body(c)
    if not test:
        import wardrobe,heads
        wardrobe.dress(c)
        k=len(parts)
        heads.head(c)
        if c.name=='Ravana':
            master=parts[k:]
            for i,(x,z) in enumerate([(-.251,1.678),(.251,1.678),(-.468,1.645),(.468,1.645),(-.43,1.885),(-.215,1.941),(.215,1.941),(.43,1.885),(0,2.046)]):
                b='CrownHead'+str(i+1)
                loc=np.array([x,.118 if i<4 else .246,z])
                joint(b,loc-[0,0,.08],'Head')
                for v,f,col,_,sm in master:
                    parts.append(((v-[0,0,1.65])@matrix((0,0,x*.78)).T*.64+loc,f,col,b,sm))
                rod([0,.19,1.50],loc+[0,.046,-.062],.077,.062,c.hair,'Head',10)
                clips[0][2][b]=([0,0,1],[0,4*(-1)**i,0])
    return save(c.name,c.scale,weights,clips,path)
if __name__=='__main__':
    selected=sys.argv[1:] or list(cast)
    res=[build(cast[name]) for name in selected]
    if len(res)==len(cast):json.dump(res,open('characters/characters.json','w'),indent=2)
