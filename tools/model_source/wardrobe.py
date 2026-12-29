"""Parametric costume geometry for the Ramayana ensemble.
Coordinates are in the shared bind-pose space. Each textile uses period or
boundary curves for its hems, giving the trim the same deformation as the fabric.
"""
from geo import *
import numpy as np
from math import sin,cos,sqrt,pi
PI2=2*pi
PEARL='ffebb9'
BEAD='522417'
SIMPLE={'Shabari','Vasistha','Vishvamitra','Valmiki'}
ARMORED={'Ravana','Indrajit'}
ROYAL={'Tara','Ravana','Indrajit','Dasharatha','Mandodari','Janaka','Bharata','Sita'}
def span(t):
    return [i/t for i in range(t+1)]
def gradient(x,pairs):
    for (a,u),(b,v) in zip(pairs,pairs[1:]):
        if x<=b:
            return u+(v-u)*max(0,(x-a)/(b-a))
    return pairs[-1][1]

def patch(f,xs,zs,palette,bone,periodic=False,flip=False):
    # Rectangular strip; adjacent bands share exact coordinates even across material boundaries.
    n=len(xs)-int(periodic)
    pts=[[f(x,z) for x in xs[:n]] for z in zs]
    groups={}
    for j in range(len(zs)-1):
        for i in range(len(xs)-1):
            k=(i+1)%n
            col=palette(i,j) if callable(palette) else palette
            if col is None: continue
            vert,idx,faces=groups.setdefault(col,([],{},[]))
            face=[]
            for a,b in [(i,j),(k,j),(k,j+1),(i,j+1)]:
                if (a,b) not in idx:
                    idx[a,b]=len(vert)
                    vert.append(pts[b][a])
                face.append(idx[a,b])
            faces.append(tuple(face[::-1] if flip else face))
    for col,(v,_,faces) in groups.items():
        mesh(v,faces,col,bone)

def jewel(p,scale,color,bone,petals=0,gold=GOLD):
    x,y,z=p; r=scale
    # Chased bezel, faceted drop and radially repeated petals.
    if petals:
        for i in range(petals):
            a=PI2*i/petals
            ell((x+.98*r*sin(a),y,z+1.12*r*cos(a)),(.22*r,.19*r,.44*r),LIGHTGOLD if i%2==0 else gold,bone,6,4,rot=(0,a,0))
    ell(p,(r,.42*r,1.14*r),gold,bone,12,6)
    ell((x,y-.20*r,z),(.76*r,.37*r,.9*r),LIGHTGOLD,bone,12,5)
    ell((x,y-.355*r,z),(.62*r,.38*r,.72*r),color,bone,10,5)
    if scale>.026:
        ell((x-.17*r,y-.71*r,z+.27*r),(.11*r,.037*r,.08*r),PEARL,bone,6,4)

def lotus(f,u,v,w,h,normal,bone,color=GOLD):
    # Five raised leaf-shaped silk stitches.
    vv=[];ff=[]
    for side in (-2,-1,0,1,2):
        a=.395*side
        length=1-.13*abs(side)
        ir=len(vv)
        for x,y,d in [(0,0,0),(.143,.42,0),(0,1,0),(-.143,.42,0),(0,.46,.003)]:
            du=w*(x*cos(a)+y*length*sin(a))
            dv=h*(-x*sin(a)+y*length*cos(a))
            vv.append(np.array(f(u+du,v+dv))+np.array(normal)*(.004+d))
        for k in range(4):
            ff.append((ir+k,ir+(k+1)%4,ir+4))
    mesh(vv,ff,color,bone,False)

def shoes_and_cuffs(c,side,sgn):
    ankle=c.ankle[side]; w=c.w**.7
    ascetic=c.name in SIMPLE
    if not ascetic:
        p=ankle.copy()+np.array([0,-.002,.008])
        rod(p-[0,0,.012],p+[0,0,.012],.051*w,.052*w,GOLD,'Shin.'+side,14)
        for d in [-.012,.012]:
            torus(p+[0,0,d],.051*w,.051*w,.004,LIGHTGOLD,'Shin.'+side,14,5)
    if c.fat:w*=1.13
    for upper in [True,False]:
        bone=('UpperArm.' if upper else 'Forearm.')+side
        start,end=(c.shoulder[side],c.elbow[side]) if upper else (c.elbow[side],c.wrist[side])
        axis=end-start
        v=axis/np.linalg.norm(axis)
        if c.female and upper:
            # Choli sleeves, tapered to the golden armlet.
            ell(start,(.094*w,.095*w,.094*w),c.accent,bone,16,9)
            rod(start,start+axis*.48,.096*w,.085*w,c.accent,bone,16)
        if upper and ascetic:continue
        if ascetic:
            for i in range(13):
                a=PI2*i/13
                bead=start+.88*axis+np.array([sgn*cos(a)*.036,sin(a)*.051,cos(a)*.036])
                ell(bead,(.012,)*3,BEAD,bone,6,4)
            continue
        heavy=c.name in ARMORED or c.name in {'Parashurama','Shurpanakha','Hanuman','Vali','Sugriva','Kumbhakarna'}
        mid=.472 if upper else (.70 if heavy else .828)
        if c.female and not heavy and not upper: mid=.822
        half=(.027 if upper else (.077 if heavy else .037))
        center=start+axis*mid
        r0=(.092 if upper else (.073 if heavy else .065))*w
        r1=(.084 if upper else .051)*w
        if not upper and c.female and not heavy:
            for t in [-1,-.42,.33,1]:
                p=center+t*half*v
                r=(r1+r0)*.5+(r1-r0)*.5*t
                rod(p-.007*v,p+.007*v,r+.003,r+.003,LIGHTGOLD if t>0 else GOLD,bone,14)
            continue
        ts=[-1,-.79,-.69,.69,.79,1]
        cols=[LIGHTGOLD,BRONZE,'312632' if c.name=='Indrajit' else GOLD,BRONZE,LIGHTGOLD]
        for j,(a,b) in enumerate(zip(ts,ts[1:])):
            rend=.003 if j in (0,4) else 0.
            ra=(r1+r0)*.5+(r1-r0)*.5*a+rend
            rb=(r1+r0)*.5+(r1-r0)*.5*b+rend
            rod(center+a*half*v,center+b*half*v,ra,rb,cols[j],bone,14)
        if upper or heavy:
            radius=.023 if upper or not heavy else .029
            jewel(center+[0,-(r0+r1)*.49,0],radius,c.gem,bone,6 if heavy else 0)
        else:
            for t in (-.43,0,.43):
                ell(center+np.array([.055*sin(t),-.056*w*cos(t),0]),(.008,.006,.013),LIGHTGOLD,bone,6,4,rot=(0,.31*sgn,0))

def dhoti(c):
    # Biased crosswise pleats, tapering outside and lifted at the ankle.
    w=c.w; ascetic=c.name in SIMPLE
    short=c.name in {'Vali','Angada','Nila','Jambavan','Sugriva','Kumbhakarna'}
    hem=.43 if short else (.207 if c.vanara else .166)
    if c.name=='Jambavan':hem=.613
    for side,s in [('R',-1),('L',1)]:
        def cloth(u,t):
            a=u*PI2
            h=hem+(.066 if short else .101)*(1-sin(a))
            z=h+t*(.916-h)
            cx=gradient(z,[(.115,.166),(.47,.133),(.84,.089),(.916,.078)])*w
            cy=gradient(z,[(.115,.02),(.47,-.026),(.84,0)])
            r=gradient(z,[(.14,.062),(.26,.083),(.43,.098),(.54,.11),(.68,.118),(.819,.111),(.916,.084)])*w**.70
            phase=PI2*t*(2.4 if short else 4.35)+.18
            r+=(.003+.015*(sin(phase)+.29*sin(2*phase)))*(.79+.21*sin(a))
            r+=.007*max(0,1-sin(a))*(1-t)*.35
            return s*(cx+r*sin(a)),cy-(r+.012)*cos(a),z
        zs=[0,.008,.016,.055,.063]+[.079+i*.921/26 for i in range(27)]
        edge=[c.main,BRONZE,GOLD,LIGHTGOLD,c.main] if not ascetic else [c.accent,c.main,c.accent,c.main,c.main]
        patch(cloth,span(24),zs,lambda i,j:edge[min(j,4)],'Leg.'+side,True,s==-1)
    # Waistcloth underlayer to cover center join on wider builds.
    loft([(.706,.155*w,.129*w**.65),(.816,.19*w,.136*w**.65),(.943,.158*w,.12*w**.65)],c.main,'Hips')
    hip_drape(c)
    front_fan(c,short)

def skirt(c):
    w=c.w
    plain=c.name in SIMPLE
    def cloth(u,t):
        a=PI2*u
        z=.057+.893*t+.012*cos(12*a)*(1-t)
        rx=gradient(z,[(.04,.336),(.29,.294),(.52,.267),(.68,.26),(.819,.241),(.95,.183)])*w
        ry=gradient(z,[(.04,.207),(.32,.176),(.53,.169),(.82,.148),(.95,.133)])*w**.6
        fold=(.017*(1-t)+.007)*(cos(18*a)+.24*cos(36*a))
        return (rx+fold)*sin(a),-(ry+fold)*cos(a)-.012*sin(t*pi),z
    cols=[c.main,BRONZE,GOLD,LIGHTGOLD,GOLD,c.main,GOLD,c.main]
    if plain:cols=[c.main,c.accent,c.main,c.main,c.accent,c.main,c.main,c.main]
    patch(cloth,span(72),[0,.012,.024,.077,.087,.094,.105,.113,.2,.35,.52,.68,.8,.91,1],lambda i,j:cols[min(j,7)],'Skirt',True)
    if not plain:
        for i in range(18):
            a=PI2*i/18
            lotus(cloth,i/18,.132,.021,.079 if i%2==0 else .045,(sin(a),-cos(a),0),'Skirt')
    hip_drape(c)
    # The continuation of the diagonal pallu is tucked below the girdle,
    # then swept around the opposite knee over the vertical sari pleats.
    side=1 if c.name!='Kaikeyi' else -1
    def pallu(u,t):
        a=(-1.31*(1-t)**1.39+(.17-.88*(1-u))*(.66+.34*t))
        z=.397+.514*t+.052*cos(u*pi)*(1-t)
        rx=gradient(z,[(.26,.31),(.52,.293),(.63,.289),(.75,.272),(.82,.233),(.92,.169)])*w**.85
        ry=gradient(z,[(.26,.212),(.52,.209),(.635,.204),(.752,.195),(.82,.18),(.92,.151)])*w**.65
        r=.008*sin(u*PI2*2.26+.5*t)*(1-t)
        return side*(rx+r)*sin(a),-(ry+r)*cos(a),z
    def trim(i,j):
        if plain:return c.accent if i in (0,12) else c.main
        if i==12:return LIGHTGOLD
        if i in (1,10,11) or j==1:return GOLD
        if i==9:return BRONZE
        return c.main
    patch(pallu,[0,.038,.1,.19,.27,.37,.45,.56,.66,.72,.75,.82,.9,.926,1],[0,.02,.056,.105,.164,.23,.295,.364,.43,.502,.573,.645,.712,.79,.852,.916,.965,1],trim,'Skirt',False,side==-1)
    if not plain:
        for t in [.32,.5,.668,.819]:
            lotus(pallu,.57,t,.149,.061,(-.6*side,-.8,0),'Skirt')
        for i in range(0,18,2):
            a=PI2*i/18
            lotus(cloth,i/18,.353,.013,.037,(sin(a),-cos(a),0),'Skirt')

def hip_drape(c):
    w=c.w; plain=c.name in SIMPLE
    base=.604 if c.name not in {'Nila','Jambavan'} else .709
    if c.name in {'Lava','Kusha'}:base=.482
    tone=c.main if c.female and c.name!='Shurpanakha' else c.accent
    def wrap(u,t):
        a=PI2*u
        drop=abs(sin(a/2))**.85
        if c.female:drop=min(1,drop*(1.41+(.53 if c.name=='Kaikeyi' else -.53)*sin(a)))
        z=.887-(.887-base)*drop
        z=z+(.96-z)*t
        rx=gradient(z,[(.55,.26),(.695,.25),(.817,.22),(.885,.199),(.964,.159)])*w**.86
        ry=gradient(z,[(.55,.192),(.695,.18),(.812,.161),(.88,.153),(.964,.139)])*w**.65
        r=(.017*sin(2.35*PI2*t+.38)+.005*sin(4.7*PI2*t))*(1-t)*.94
        return (rx+r)*sin(a),-(ry+r)*cos(a),z
    cols=[tone,BRONZE,GOLD,LIGHTGOLD,tone]
    if plain:cols=[tone,c.main,c.main,tone,tone]
    patch(wrap,span(40),[0,.02,.05,.15]+[.18+i*.82/16 for i in range(17)],lambda i,j:cols[min(j,4)],'Skirt',True)

def front_fan(c,short=False):
    # Layered hanging end and front pleats.
    w=c.w
    for outer in [False,True]:
        def cloth(u,t):
            h=(.423 if short else .292)+.13*outer
            h+=.079*abs(2*u-1)+.012*sin(PI2*u*2)
            z=h+(.954-h)*t
            x=((u-.5)*(.149-.071*t)+(.01-.038*outer)*(1-t))*w
            y=-(.181-.036*t+.011*cos(PI2*u*2.6)+.021*outer+.018*sin(pi*t))*w**.65
            return x,y,z
        tone=c.accent if outer and c.name not in {'Hanuman','Nala','Sugriva','Lava','Kusha'} else c.main
        def paint(i,j):
            if c.name in SIMPLE:return tone if j!=2 and i not in (0,13) else c.main
            if j==0:return tone
            if i in (1,12) or j==2:return GOLD
            if i in (0,13) or j==1:return BRONZE
            if j==3:return LIGHTGOLD
            return tone
        patch(cloth,[0,.022,.083,.15,.23,.31,.4,.5,.6,.69,.77,.85,.917,.978,1],[0,.013,.025,.087,.099,.26,.52,.75,.86,1],paint,'Skirt')
        if outer and c.name not in SIMPLE:
            lotus(cloth,.5,.135,.242,.139,(0,-1,0),'Skirt')
    if c.name in {'Hanuman','Vibhishana'}:
        def side_end(u,t):
            a=.762+.57*(u-.5)
            r=(.283-.142*t**5+.010*cos(PI2*u*2))*w**.81
            return r*sin(a),-r*.89*cos(a),.36+.552*t+.035*cos(pi*u)*(1-t)
        patch(side_end,span(12),[0,.017,.084,.097,.3,.61,.82,1],lambda i,j:GOLD if j==1 or i in (0,11) else c.accent,'Skirt')

def belt(c):
    w=c.w; plain=c.name in SIMPLE
    def zone(u,t):
        a=PI2*u
        rx=(.192-.029*t)*w**.86
        ry=(.173-.018*t+(.034 if c.fat else 0))*w**.65
        z=.889+.071*t+.014*(1-cos(a))
        if t>1:
            rx-=.048;ry-=.059;z-=.005
        return rx*sin(a),-ry*cos(a),z
    cols=[BRONZE,LIGHTGOLD,BRONZE,GOLD,BRONZE,LIGHTGOLD,BRONZE]
    if c.name in ARMORED:cols[3]='3F2130'
    if plain:cols=[c.main,c.main,c.accent,c.main,c.accent,c.main,c.main]
    patch(zone,span(36),[0,.09,.19,.27,.73,.81,.91,1,1.025],lambda i,j:cols[min(j,6)],'Hips',True)
    if plain or c.name in {'Manthara','Trijata'}:return
    for j in range(20):
        u=j/20
        a=PI2*u
        x,y,z=zone(u,.5)
        ell((x,y,z),(.019,.008,.014),LIGHTGOLD,'Hips',6,4,rot=(0,0,a))
        if j%2==0:ell((x+.007*sin(a),y-.007*cos(a),z),(.01,.004,.01),c.gem,'Hips',6,4,rot=(0,0,a))
    x,y,z=zone(0,.5)
    jewel((x,y-.018,z),(.049 if c.name in ARMORED or c.fat else .042)*w**.51,c.gem,'Hips',12)
    if c.name in ROYAL:
        ell((0,y-.018,z-.069),(.012,.011,.023),GOLD,'Hips',8,5)

def contour(c,z):
    rx=gradient(z,[(r[0],r[1]) for r in c.torso])
    ry=gradient(z,[(r[0],r[2]) for r in c.torso])
    return rx,ry

def surface(c,x,z,front=True):
    # Depth of projected torso, taking in the curve of the deltoid.
    rx,ry=contour(c,z)
    body=ry*sqrt(max(0,1-(x/rx)**2))
    shoulder=sqrt(max(0,(.099*c.w**.7*(1.13 if c.fat else 1))**2-(abs(x)-.225*c.w)**2-(z-1.327)**2))
    if c.female:
        body+=gradient(z,[(1.11,0),(1.139,.008),(1.22,.018),(1.28,.026),(1.35,.014),(1.408,.006),(1.42,0)]) if front else .008
    if not c.female and front:
        # Match the rounded ribcage and keep space for the shoulder during idle.
        body+=.023*c.w*math.exp(-((abs(x)/c.w-.086)/.115)**4-((z-1.288)/.067)**4)
    if c.name in ARMORED:body+=.022
    return max(body,shoulder)

def choli(c):
    def cloth(u,t):
        a=PI2*u
        z=1.122+t*(.289-.014*(1+cos(a))*t)
        rx,ry=contour(c,z)
        bust=gradient(z,[(1.12,0),(1.139,.001),(1.22,.010),(1.28,.018),(1.35,.006),(1.408,0)])
        return (rx+.007)*sin(a),-(ry+.008+bust*max(0,cos(a)))*cos(a),z
    rows=[0,.023,.069,.097,.22,.386,.52,.667,.81,.865,.901,.937,.974,1]
    cols=[BRONZE,GOLD,LIGHTGOLD]+[c.accent]*8+[GOLD,LIGHTGOLD]
    if c.name in SIMPLE:cols=[c.accent]*len(cols)
    patch(cloth,span(32),rows,lambda i,j:cols[j],'Body',True)

def shawl(c):
    # Uttariya or pallu, front/back cuts joined across the left shoulder.
    female=c.female; w=c.w
    plain=c.name in SIMPLE
    side=1 if c.name not in {'Kaikeyi','Shatrughna','Vasistha'} else -1
    tone=c.main if female and c.name!='Shurpanakha' else c.accent
    if c.name=='Vibhishana':side=1
    def cloth(u,t):
        front=t<=.5
        v=min(t,1-t)*2
        sign=-1 if front else 1
        a=min(1,v/.85)
        z=.909+.460*a
        # Pleats gather into the belt.
        shift=gradient(a,[(0,-.03),(.35,.024),(.7,.124),(.92,.177),(1,.183)])
        if female:shift-=.036*sin(a*pi)
        if c.name in {'Kumbhakarna','Vibhishana'}:shift+=.085*(1-a)
        wide=.123+(.13 if female else .032)*sin(pi*a)**.8
        x=(shift+(u-.5)*wide)*w**.85
        fold=(.007+.004*cos(PI2*u*2.3)+.002*sin(PI2*u*4.6))
        y=surface(c,x,z,front)+.012+fold
        if female and a<.5:y+=.007*(1-a*2)
        if a<.24:y+=.003*(1-a/.24)
        if a<.115:y-=.013*(1-a/.115)
        if v>.85:
            b=(v-.85)/.15*pi/2
            # Rounded cap projecting above the shoulder and the neckline.
            z+=sin(b)*(.071+.022*(w-1)-.018*(u-.4)+.5*fold)
            y*=cos(b)
        return x*side,y*sign,z
    cols=[0,.037,.086,.13,.214,.31,.388,.493,.58,.671,.748,.807,.834,.934,.967,1]
    zs=[.0,.045,.11,.16,.23,.312,.41,.459,.537,.63,.692,.761,.807,.85,.8875,.925,.9625,1]
    zs=[j*.5 for j in zs]+[1-j*.5 for j in zs[-2::-1]]
    def paint(i,j):
        if plain:return c.main if i in (1,12) else tone
        if i in (1,12):return GOLD
        if i==13:return LIGHTGOLD
        if i in (0,11):return BRONZE
        return tone
    patch(cloth,cols,zs,paint,'Body',False,side==-1)
    if not plain:
        for t in [.076,.158,.238,.318,.397]:
            lotus(cloth,.662,t,.112,.023,(0,-1,0),'Body',LIGHTGOLD)
    if female or c.name in {'Rama','Bharata','Shatrughna','Lakshmana'}:
        # Folded hanging end behind the shoulder.
        def tail(u,t):
            z=.563+.774*t+.052*sin(u*pi)*(1-t)
            x=(.151+.169*(u-.5)+.026*sin(t*pi))*w**.8
            y=.153+.027*sin(t*pi)+.012*cos(PI2*u*2.5)-.07*t**4
            return side*x,y*w**.65,z
        colors=lambda i,j: (GOLD if j==1 or i in (1,10) else tone) if not plain else tone
        patch(tail,span(12),[0,.015,.071,.084,.196,.275,.35,.46,.58,.72,.87,.992,1],colors,'Body',False,side==1)

def thread(c):
    # Sacred thread crosses the torso from left shoulder to opposite hip.
    path=[]
    for back in [False,True]:
        points=[]
        for u in span(27):
            z=.887+.504*u
            x=(-.157+.31*u+.052*sin(pi*(u-.5))*.14)*c.w
            y=surface(c,x,z,not back)+.009
            if u<.27:y+=.085*(1-u/.27)
            points.append((x,y if back else -y,z))
        if back:
            p=path[-1];path.extend([(p[0],-.038,1.407),(p[0],0,1.413),(p[0],.038,1.407)])
        path.extend(points[::-1] if back else points)
    path.append((-.197*c.w,0,.886))
    tube(path,.0065,PEARL,'Body',6,True)

def necklaces(c):
    plain=c.name in SIMPLE or c.name in {'Parashurama','Manthara'}
    second=c.name not in ARMORED and (not c.vanara or c.female) and c.name!='Kumbhakarna'
    for long in ([False,True] if second else [False]):
        white=c.name in {'Ahalya','Tara','Vibhishana','Mandodari','Kaushalya','Janaka','Sumitra','Sita'} and long
        color=GOLD if c.name=='Manthara' else BEAD if plain else PEARL if white else GOLD
        points=[]
        r=(.0082 if long else .012)
        # Follow body surface, with the front vertex holding a pendant.
        for i in range(27):
            t=2*i/26-1
            x=(.11 if long else .094)*c.w*sin(t*pi*.5)
            z=1.427-(.233 if long else (.122 if c.vanara else .082))*(1-abs(t)**1.33)
            y=surface(c,x,z)+.015
            if long or c.name in ARMORED:y+=.009
            points.append((x,-y,z))
        points+=[(.101*c.w,0,1.43),(.078*c.w,.072,1.43),(0,.09,1.43),(-.078*c.w,.072,1.43),(-.101*c.w,0,1.43)]
        tube(points,r*.66 if long or plain else r,color,'Body',7,True)
        for i,p in enumerate(points[:27]):
            if i%2==0 or long:
                s=.009 if long else .012
                ell(p,(s,s,s),color if long or plain or i%4 else LIGHTGOLD,'Body',6,4)
        if plain:continue
        p=np.array(points[13])+[0,-.011,-.021]
        jewel(p,.025 if long else (.038 if c.vanara else .032),c.gem,'Body',8 if long else 10)
        if c.name in ROYAL or c.vanara:
            ell(p+[0,0,-.051 if not long else -.039],(.009,.007,.016),GOLD,'Body',7,4)

def armor(c):
    w=c.w
    king=c.name=='Ravana'
    metal=GOLD if king else '322836'
    def plate(u,t):
        a=PI2*u
        h=(1.214 if king else 1.08)-.078*abs(cos(a))**7
        z=h+(1.415-h)*t
        rx,ry=contour(c,z)
        flare=.027+.007*cos(PI2*t*2.75)+.004*sin(7*a)+.019*max(0,cos(a))
        return (rx+flare)*sin(a),-(ry+flare)*cos(a),z
    cols=[BRONZE,LIGHTGOLD,metal,metal,BRONZE,GOLD,metal,metal,metal,BRONZE,LIGHTGOLD,metal,metal,metal,metal,GOLD,LIGHTGOLD]
    rows=[0,.025,.049,.09,.177,.198,.224,.26,.4,.485,.502,.524,.6,.67,.76,.88,.954,1]
    patch(plate,span(40),rows,lambda i,j:cols[j],'Body',True)
    for s,side in [(1,'L'),(-1,'R')]:
        for u in (.052,.108):
            lotus(plate,u*s,.543,.061,.275,(s*.42,-1,.2),'Chest',LIGHTGOLD)
        if not king and s==1:continue
        # Scalloped spaulders formed as concentric overlapping ridges.
        center=c.shoulder[side]
        bone='UpperArm.'+side
        def scale(u,t):
            a=PI2*u
            r=gradient(t,[(0,.158),(.2,.14),(.25,.127),(.302,.144),(.5,.11),(.58,.124),(.75,.093),(.95,.055),(1,.004)])
            r*=w**.7
            z=-.037+.164*t-.012*(1-t)*cos(5*a)-.041*s*sin(a)*(1-t)
            return center+[r*sin(a),-r*cos(a),z]
        rows=[0,.058,.22,.25,.31,.377,.506,.578,.638,.762,.872,.955,1]
        cols=[LIGHTGOLD,GOLD,BRONZE,BRONZE,LIGHTGOLD,GOLD,BRONZE,LIGHTGOLD,GOLD,GOLD,LIGHTGOLD,GOLD]
        patch(scale,span(24),rows,lambda i,j:cols[j],bone,True)
        jewel(center+[.025*s,-.145*w**.7,.016],.034,c.gem,bone,8)
    if king:
        # A stylized lion-face crest on the breastplate.
        x,y,z=plate(0,.34)
        y-=.021;z-=.005
        jewel((0,y,z),.064,BRONZE,'Chest',12)
        y-=.048
        for s in [-1,1]:
            ell((.023*s,y,z+.01),(.026,.011,.012),LIGHTGOLD,'Chest',8,5,rot=(0,-s*.34,0))
            ell((.021*s,y-.008,z+.005),(.011,.008,.006),c.gem,'Chest',7,4)
            ell((.012*s,y-.011,z-.017),(.018,.013,.015),GOLD,'Chest',8,5)
            rod((.014*s,y-.015,z-.019),(.011*s,y-.013,z-.048),.008,.0008,LIGHTGOLD,'Chest',8)
        ell((0,y-.018,z-.007),(.011,.009,.011),BRONZE,'Chest',7,4)
    else:
        pts=[]
        for t in span(20):
            x=(.147-.36*t)*w; z=1.12+.272*t
            y=-surface(c,x,z)-.021
            pts.append((x,y,z))
        tube(pts,.017,'652436','Chest',8)
        tube([(x,y-.012,z) for x,y,z in pts],.008,GOLD,'Chest',7)

def robe(c):
    # Seated kings use a silk tunic and long stole.
    loft([(z,rx+.012,ry+.032) for z,rx,ry in c.torso if z>=.89],c.accent,'Body')
    for s,side in [(1,'L'),(-1,'R')]:
        p=c.shoulder[side]
        ell(p,(.103*c.w,.106*c.w,.103*c.w),c.accent,'UpperArm.'+side,14,8)
        rod(p,mix(p,c.elbow[side],.436),.108*c.w,.093*c.w,c.accent,'UpperArm.'+side)
        def stole(u,t):
            z=.284+1.153*t+.061*u*(1-t)-.008*u*t**6
            x=(.27-.113*t+.142*(u-.5))*c.w
            depth=gradient(z,[(.26,.125),(.64,.168),(.9,.15),(1.04,.108),(1.31,.148),(1.375,.124),(1.44,.035)])
            y=-depth-.014*cos(u*PI2*2.3)-.025*t**4
            return s*x,y,z
        patch(stole,span(12),[0,.015,.062,.09,.21,.4,.52,.61,.67,.8,.89,.941,.978,1],lambda i,j:GOLD if j in (1,) or i in (1,10) else c.accent,'Body',False,s==-1)
        lotus(stole,.5,.099,.29,.077,(0,-1,0),'Body')
        def crease(u,t):
            x,y,z=stole(u,1)
            return x,y*(1-t)+.087*t,z+.011*sin(pi*t)-.068*t**3
        patch(crease,span(12),span(7),lambda i,j:GOLD if i in (1,10) else c.accent,'Body',False,s==-1)
        def reverse(u,t):
            x,y,z=crease(u,1)
            return x*(1+.38*(1-t)),y+.076*(1-t)+.064*sin(pi*t),z*t+(.427+.056*u)*(1-t)
        patch(reverse,span(12),[0,.026,.081,.19,.37,.51,.69,.76,.88,.94,1],lambda i,j:GOLD if j==1 or i in (1,10) else c.accent,'Body',False,s==1)

def dress(c):
    long_skirt=c.female and c.name!='Shurpanakha'
    if long_skirt:skirt(c)
    else:dhoti(c)
    belt(c)
    for side,s in [('R',-1),('L',1)]:shoes_and_cuffs(c,side,s)
    if c.female:choli(c)
    if c.vanara and not c.female:
        if c.name!='Jambavan':thread(c)
        if c.name=='Nila':shawl(c)
    elif c.name in ARMORED:armor(c)
    elif c.name in {'Janaka','Dasharatha'}:robe(c)
    else:shawl(c)
    necklaces(c)
