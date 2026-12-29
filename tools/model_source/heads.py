"""Ramayana portrait sculpts. Design units are mm about the eyes, +Y audience."""
from geo import *

def head(c):
    name=c.name
    def isone(*names): return name in names
    van, femme, skin, hair, jewel=c.vanara,c.female,c.skin,c.hair,c.gem
    bear=name=='Jambavan'
    if name in ('Hanuman','Sugriva','Vali'):jewel='D52624'
    old=isone('Valmiki','Parashurama','Manthara','Trijata','Dasharatha','Janaka','Shabari','Vasistha','Vishvamitra','Maricha')
    sage=isone('Valmiki','Parashurama','Vasistha','Vishvamitra','Shabari')
    queen=isone('Kaikeyi','Kaushalya','Sumitra','Mandodari')
    demon=isone('Trijata','Ravana','Shurpanakha','Indrajit','Kumbhakarna')
    fierce=demon or isone('Vali','Maricha','Nila','Lakshmana','Vishvamitra','Kaikeyi')
    kind=isone('Lava','Kusha','Tara','Ahalya','Rama','Sita','Urmila','Bharata','Hanuman','Kaushalya','Sumitra','Shabari','Vasistha')
    king=isone('Tara','Ravana','Bharata','Mandodari','Vibhishana','Dasharatha','Janaka','Sugriva','Vali','Hanuman','Angada','Kaikeyi')
    tiara=isone('Ahalya','Shatrughna','Sita','Urmila','Indrajit','Kumbhakarna','Sumitra','Kaushalya','Nala','Nila') or king
    high=king and name!='Angada'
    knot=isone('Lava','Kusha','Valmiki','Parashurama','Manthara','Trijata','Rama','Lakshmana','Urmila','Indrajit','Kumbhakarna','Vasistha','Vishvamitra','Shabari','Hanuman','Nala','Nila')
    long=isone('Parashurama','Valmiki','Tara','Ahalya','Trijata','Rama','Sita','Shurpanakha','Kumbhakarna','Maricha','Vishvamitra','Indrajit','Mandodari','Kaushalya')
    moustache=isone('Ravana','Kumbhakarna') or (old and not femme)
    beard=old and not femme
    w=(1.28 if c.fat else 1.18 if van or name=='Ravana' else .935 if femme else 1.06 if name in ('Vibhishana','Dasharatha') else 1)
    h=.95 if name in ('Nala','Angada') else 1.05 if name=='Ravana' else 1
    if name in ('Lava','Kusha'):w*=1.12;h*=1.08
    b='Head'
    dark='23162A' if name=='Rama' else '25151e'
    ink='140E1A'
    ivory='FFF1CB'
    def P(x,y,z): return (w*x*.001,-y*.001,1.640+z*.001*h)
    def E(p,r,col,n=12,m=7,rot=None):
        ell(P(*p),(w*r[0]*.001,r[1]*.001,h*r[2]*.001),col,b,n,m,rot)
    def T(ps,rs,col,n=7):
        tube([P(*p) for p in ps],rs*.001 if np.isscalar(rs) else [x*.001 for x in rs],col,b,n)
    def L(prof,col,n=24):
        loft([(1.64+h*z*.001,w*x*.001,y*.001,0.,-o[0]*.001 if o else 0.) for z,x,y,*o in prof],col,b,n)
    def O(p,radx,rady,r,col,face=False,n=26,m=6):
        torus(P(*p),radx*w*.001,rady*.001,r*.001,col,b,n,m,(pi/2,0,0) if face else None)
    def tint(hexcol,t):
        s=hexcol.strip('#')
        return ''.join(f'{int(max(0,min(255,int(s[i:i+2],16)+t))):02x}' for i in (0,2,4))
    inner=tint(skin,-36)
    hairlight=tint(hair,16)
    # Cheek, jaw & brow planes
    jaw=.88 if femme else 1.09 if c.fat or name=='Ravana' else 1.
    face=[(-145,18*jaw,24,67),(-137,40*jaw,55,46),(-115,67*jaw,78,28),(-85,88*jaw,99,12),(-50,100*jaw,113,1),(-25,106,119,-4),(5,109,120,-9),(28,109,125,-9),(62,109,125,-12),(92,104,117,-18),(120,88,101,-22),(146,56,69,-19),(157,30,43,-13),(160,11,12,-8)]
    L(face,skin,32)
    def F(x,z):
        for (z0,a0,b0,y0),(z1,a1,b1,y1) in zip(face,face[1:]):
            if z1>=z:
                k=(z-z0)/(z1-z0)
                a=a0+(a1-a0)*k
                return y0+(y1-y0)*k+(b0+(b1-b0)*k)*sqrt(max(.001,1-(x/a)**2))
        return 0
    # ears & jeweled drops
    for s in (-1,1):
        if van:
            E((s*112,4,94 if bear else -8),(38,23,40),hair if bear else skin)
            E((s*118,19,94 if bear else -8),(20,10,24),inner)
        else:
            E((s*110,1,-20),(23,15,39),skin,rot=(0,-s*.28,0))
            E((s*116,11,-17),(12,7,23),inner,rot=(0,-s*.28,0))
            E((s*106,16,-30),(9,6,12),skin)
            if demon:
                T([(s*105,0,-21),(s*125,-5,1),(s*149,-12,32)],[20,15,1],skin)
        if not bear and not sage:
            x=s*116
            z=-44 if van else -49
            E((x,18,z),(10,9,11),LIGHTGOLD,10,6)
            if femme and name!='Shurpanakha':
                T([(x,18,z),(x,18,z-19)],4,GOLD)
                E((x,18,z-24),(16,14,17),GOLD)
                E((x,30,z-23),(8,6,9),jewel,10,6)
                O((x,18,z-33),15,13,3,LIGHTGOLD,False,12,5)
                E((x,18,z-43),(6,6,9),ivory,8,5)
            else:
                O((x,17,z-22),14,21,5,GOLD,True,16)
                E((x,18,z-42),(8,8,10),LIGHTGOLD,8,5)
        elif sage and name!='Shabari':
            O((s*115,16,-68),10,17,3,BRONZE,True,14)
    for side in (-1,1):
        def fp(x,z,offset=0):return side*x,F(x,z)+offset,z
        # Pointed almond-shaped whites, iris, catchlight and kohl
        x0=46 if not van else 47
        eyeZ=-3 if not old else -6
        slope=11 if demon or name=='Vali' else 7 if fierce else 4 if femme else 2
        half=32 if femme or van else 29
        a=16.5 if femme and not old else 12 if old or demon else 14.5
        def eye(t,q):
            x=x0+t*half
            z=eyeZ+slope*t+(a if q>0 else .77*a)*q*(1-t*t)
            return fp(x,z,2.0+4*(1-t*t)*(1-q*q))
        ss=[i/6 for i in range(-6,7)]
        vv=[P(*eye(t,q)) for q in (-1,-.5,0,.5,1) for t in ss]
        ff=[(i,i+1,i+14,i+13)[::side] for i in range(52) if i%13!=12]
        mesh(vv,ff,'FFEFDA' if not demon else 'FFD87A',b)
        # iris disc follows tilted face surface
        rot=(0,0,.47*side)
        X=x0-1
        Y=F(X,eyeZ)+6
        R=a*(.94 if kind else .88)
        E((side*X,Y,eyeZ+1),(R*1.08,2.5,R),ink,14,7,rot)
        E((side*(X+1),Y+1.7,eyeZ+.6),(R*.85,2.0,R*.83),'F99115' if demon or name=='Vali' else '77422C',12,6,rot)
        E((side*(X+1),Y+3,eyeZ+1.8),(R*.58,1.4,R*.67),ink,12,6,rot)
        E((side*X-2,Y+4.4+side,eyeZ+5),(2.7,1.55,2.8),'FFFCEB',8,5)
        T([eye(t,1) for t in ss]+[fp(x0+half+7,eyeZ+slope+6,2)], [1.1+(1-t*t)*1.5+(t+1)*(.95 if femme else .45) for t in ss]+[.2],ink,6)
        T([eye(t,-1) for t in ss], [1.1 if not femme else 1.45]*len(ss),dark,5)
        # brows
        dz=-6 if fierce else 4 if kind else 0
        brow=hair if old and name!='Maricha' else dark
        r=4.3 if femme else 10 if demon or van else 7.2
        T([fp(14,25+dz,3),fp(22,26+dz,4),fp(45,32,4),fp(63,35-dz*.5,3),fp(78,30-dz*.5,3),fp(90,19,1)], [r*.4,r,r*1.12,r*.9,r*.55,.7],brow,8)
        if old:
            T([fp(x,z,2) for x,z in [(27,-22),(48,-26),(71,-20)]],[.3,1.4,.3],inner,5)
    # Nose bridge, alae and mouth
    if not van:
        ns=.84 if femme else 1.20 if c.fat else 1
        L([(-61,5*ns,6,113),(-55,14*ns,15,117),(-47,16*ns,20,118),(-38,12*ns,17,117),(-6,9*ns,10,111),(20,11*ns,8,108)],skin,14)
        for s in (-1,1):
            E((s*13*ns,114,-52),(9*ns,10,7),skin,10,6)
            E((s*11*ns,121,-56),(4.5*ns,3,2.2),inner,8,4)
        k=6 if kind else -6 if fierce else 1
        lip='884434' if name=='Shabari' else 'B83945' if femme else '75445e' if name=='Rama' else tint(skin,-44)
        T([(x,F(x,z)+2,z) for x,z in [(-33,-82+k),(-21,-81),(-9,-77),(0,-79),(9,-77),(21,-81),(33,-82+k)]],[.6,3,5,4,5,3,.6],lip)
        T([(x,F(x,z)+2,z) for x,z in [(-27,-83+k*.65),(-12,-87),(0,-88),(12,-87),(27,-83+k*.65)]],[.6,4.7,5.5,4.7,.6],tint(lip,17))
        T([(x,F(x,z)+6,z) for x,z in [(-34,-82+k),(-18,-83),(0,-83.5),(18,-83),(34,-82+k)]],[.5,1.4,1.7,1.4,.5],'551E31' if femme else dark,6)
    else:
        # simian or bear form
        fur='AF7958' if bear else 'E49B76' if name!='Hanuman' else 'FFA77C'
        E((0,103,-79),(69,56,62),fur,20,12)
        E((0,122,-58),(73,47,37),fur,20,9)
        E((0,153,-41),(35,19,20) if bear else (21,11,10),ink if bear else 'B66656',12,7)
        for s in (-1,1):
            E((s*11,162,-41),(6,3,4),dark,8,6)
        T([(x,166-22*(x/55)**2,-80+(7 if kind else -3)*(x/55)**2) for x in range(-55,56,11)],[1,2,2,2,2,2,2,2,2,2,1],dark,6)
    if beard:
        extra={'Maricha':6,'Dasharatha':36,'Janaka':52,'Vishvamitra':103,'Vasistha':126}.get(name,25)
        T([(0,97,-103),(0,113,-133),(0,120,-144-extra*.55),(0,124,-146-extra)],[18,24,20,1],hair,10)
        for s in (-1,1):
            for i in range(4):
                T([(s*(97-17*i),39+i*18,-40-i*22),(s*(76-16*i),77+i*13,-101-i*9),(s*(50-13*i),102+i*6,-132-extra*.46),(s*(22-6*i),97+i*13,-148-extra*(.6+i*.14))],[16,23,19,2],hair if i%2==0 else hairlight,9)
    if moustache:
        for s in (-1,1):
            curl=26 if demon else 5
            T([(s*1,124,-67),(s*17,125,-69),(s*38,118,-74),(s*59,103,-87),(s*77,88,-86),(s*88,82,-85+curl)],[8,14,14,10,6,1],hair,9)
            if demon:
                k=1 if c.fat else .6
                T([(s*60,89,-92),(s*77,107,-94),(s*96,108,-85),(s*(95+8*k),108,-82+48*k)],[15*k,16*k,10*k,.5],ivory,10)
    # Sculpted swept locks. Their bases sink into an occipital hair cap.
    E((0,-60,12),(118,98,116 if high else 150),hair,20,13)
    if not high and not bear:E((0,-18,118),(112,133,61),hair,18,9)
    if bear:
        E((0,-38,-46),(122,111,142),hair,16,10)
        E((0,-20,68),(113,121,101),skin,18,12)
    for s in (-1,1):
        for i in range(1 if high or bear else 3):
            a=14*i
            xx=0 if not isone('Shurpanakha','Nila','Maricha','Shatrughna') else -s*29
            zz=-6 if femme else 7
            pts=[(s*xx,107-8*i,95+zz+a),(s*(30+xx*.7),106-9*i,101+zz+a),(s*65,90-7*i,90+zz+a),(s*90,67-9*i,66+zz+a),(s*110,40-9*i,39+a),(s*123,12-15*i,26+a),(s*(133+7*i),-21-18*i,37+a)]
            if i==2 and not queen and not king:
                pts[0]=(s*xx,88,115)
                pts[1]=(s*(40+xx),83,149)
                pts[2]=(s*76,70,132)
            if high:pts=[(x,y,z-8) for x,y,z in pts]
            if bear:pts=[(x,y-58,z-34) for x,y,z in pts]
            T(pts,[14,20,23,23,19,14,1],hair if i!=1 else hairlight,9)
        if van:
            for i in range(3):
                x=78-i*19
                T([(s*(92-i*13),28+i*21,-32-i*25),(s*x,53+i*14,-78-i*21),(s*(x-18),46+i*13,-129-i*13),(s*(x-35),22+i*13,-148-9*i-60*bear)],[22,26,21,1],hairlight if not bear else '918378',9)
            for i in range(3):
                T([(s*(34-13*i),79,-107),(s*(36-16*i),93,-138),(s*(32-12*i),83,-158-i*8-70*bear)],[21,17,.8],hair if not bear else '9C8B7E',8)
        for i in range(4):
            a=i*pi*.157
            x=100*cos(a)
            y=-51-92*sin(a)
            length=370 if long or bear else 180 if van or name!='Shatrughna' else 132
            if name in ('Shurpanakha','Sita'):length=485
            if name in ('Shabari','Urmila'):length=118
            if bear:length=295
            start=17-13*i
            sidekick=20 if long or van else 10
            if name=='Shurpanakha':sidekick=51
            sidekick*=cos(a)
            length*=1+(.08 if i%2 else -.025)
            pts=[(s*x,y,start),(s*(x-5),y,start-.24*length),(s*(x+sidekick),y-25,start-.41*length),(s*(x+sidekick*1.7),y-42,start-.55*length),(s*(x+sidekick),y-62,start-.68*length),(s*(x+sidekick*1.4),y-73,start-.87*length),(s*(x+sidekick*2.5),y-83,start-length)]
            T(pts,[32,36,34,37,32,22,1],hair if i%2==0 else hairlight,9)
    if long:
        T([(0,-120,55),(0,-154,-85),(0,-179,-167),(0,-197,-230),(0,-214,-310),(0,-202,-407 if name!='Sita' else -520)],[36,42,44,45,39,2],hair,10)
    if name=='Kaushalya':
        for s in (-1,1):
            for k in range(7):
                E((s*(120+10*sin(k)),1-8*k,37-16*k),(12,11,14),ivory if k%3 else 'D54931',8,5)
    if name=='Shabari':
        for s in (-1,1):
            T([(s*22,108,-52),(s*39,99,-67),(s*43,94,-88)],[.3,1.8,.5],inner,5)
            E((s*112,18,-53),(7,8,9),GOLD,9,5)
    if knot and name not in ('Nala','Nila','Hanuman'):
        rear=isone('Manthara','Urmila','Shabari')
        y=-144 if rear else -41
        z=90 if rear else 188 if name=='Lakshmana' else 212
        E((0,y,z),(73,70,62),hair,16,9)
        for i in range(-2,3):
            T([(i*18,y+39,z-42),(i*24,y+59-4*i*i,z),(i*26,y+43-3*i*i,z+35),(i*25,y,z+53-3*i*i),(i*18,y-49,z+34),(i*18,y-52,z-23)],[12,22,22,22,20,5],hair if i%2==0 else hairlight,9)
        if not rear:
            O((0,y,z-37),68,77,10,BRONZE if sage else GOLD)
            O((0,y,z-26),71,80,6,LIGHTGOLD if not sage else '825039')
            if name=='Lakshmana':
                T([(-119,-9,80),(-94,61,118),(-57,91,141),(0,108,147),(67,82,127),(105,43,90),(115,-16,70)],13,c.accent,8)
    if name=='Nala':
        for s in (-1,1):
            E((s*10,-9,116),(127,149,75),'FCAC23' if s>0 else c.main,18,9,(0,s*.47,0))
            T([(s*106,61,66),(s*65,108,94),(s*15,141,128),(s*-53,103,170),(s*-79,53,174)],16,'F8A313',9)
    # gold tiaras, pyramidal kirita and forehead chains
    if tiara and name not in ('Nila','Nala'):
        bandZ=80 if not high else 91
        if high:
            # central bell and tiered finial
            height={'Ravana':183,'Hanuman':193,'Sugriva':135,'Vali':157,'Bharata':164,'Vibhishana':126,'Mandodari':124,'Kaikeyi':116,'Dasharatha':164,'Janaka':138}.get(name,143)
            prof=[(0,120,140),(.14,131,153),(.26,126,146),(.34,114,130),(.48,100,116),(.55,77,96),(.68,60,70),(.76,38,46),(.78,53,66),(.85,37,46),(1.,18,22)]
            L([(bandZ+t*height,x,y,-15) for t,x,y in prof],GOLD,24)
            for t,x,y in [(.27,125,146),(.50,99,116),(.69,60,70),(.84,39,51)]:
                O((0,-15,bandZ+height*t),x,y,7,LIGHTGOLD)
            for i in range(12):
                a=i*2*pi/12
                T([(x*sin(a),y*cos(a)-15,bandZ+t*height) for t,x,y in [(.27,125,146),(.43,107,126),(.54,79,97),(.68,60,70)]],[4,6,4,1],LIGHTGOLD,6)
            top=bandZ+height
            O((0,-15,top-6),22,26,7,BRONZE)
            E((0,-15,top+5),(24,27,21),LIGHTGOLD,12,6)
            L([(top+13,21,23,-15),(top+51,1,1,-15)],GOLD,12)
        else:
            bandZ=118 if isone('Urmila','Sita','Sumitra','Kaushalya') else 98 if demon else 85
        L([(bandZ-9,125,149,-12),(bandZ-3,131,154,-12),(bandZ+20,130,154,-12),(bandZ+25,125,147,-12)],GOLD,30)
        for dz in (-6,19): O((0,-12,bandZ+dz),130,154,5,LIGHTGOLD)
        for i in range(-5,6):
            a=i*.30
            if i==0:continue
            E((133*sin(a),156*cos(a)-12,bandZ+7),(8,8,9),LIGHTGOLD,8,5)
            if high and abs(i) in (2,4):
                E((130*sin(a),153*cos(a)-12,bandZ+27),(18,18,27),GOLD,9,6)
                E((140*sin(a),164*cos(a)-12,bandZ+27),(11,11,17),jewel,8,5)
        rz=bandZ+13
        # central lotus bezel with faceted stone
        size=1 if high else .76 if not femme else .54
        for s in (-1,1):
            T([(0,148,rz-36*size),(s*26*size,151,rz-14*size),(s*31*size,148,rz+9*size),(s*18*size,136,rz+29*size),(0,116,rz+58*size)],[4,6,6,5,2],LIGHTGOLD,7)
        E((0,147,rz),(32*size,15,38*size),BRONZE,12,7)
        E((0,158,rz),(27*size,10,32*size),LIGHTGOLD,12,7)
        E((0,164,rz),(21*size,9,25*size),jewel,10,6)
        E((-6*size,172,rz+10*size),(4*size,2,5*size),ivory,8,5)
        if femme:
            T([(0,144,bandZ-8),(0,134,78),(0,115,62)],4,GOLD)
            E((0,118,63),(13,8,15),LIGHTGOLD)
            E((0,125,63),(8,5,10),jewel,9,5)
    if bear:
        for s in (-1,1):
            for i in range(3):
                T([(s*(90-16*i),48+12*i,17-18*i),(s*(101-i*21),62+i*15,-77-i*17),(s*(88-i*19),67+i*12,-128-i*22),(s*(109-i*20),59+i*7,-171-i*24)],[16,22,22,1],'918378',8)
    # Vaishnava tilaka, vibhuti, or bindi
    if femme:
        E((0,F(0,34)+2,34),(7,3.5,8),jewel if name=='Urmila' else 'B41023',10,6)
    elif sage:
        for z in (40,49,58):
            T([(x,F(x,z)+1,z) for x in (-29,-13,0,13,29)],[1,3,3,3,1],ivory,6)
        E((0,118,47),(6,3,10),'D72B13',8,5)
    else:
        mx=58 if name=='Nala' else 71
        T([(x,F(x,z)+2,z) for x,z in [(-15,mx),(-13,43),(-10,30),(0,22),(10,30),(13,43),(15,mx)]],[3.4,5,4,4,4,5,3.4],'FFF1D7',8)
        T([(0,F(0,z)+3,z) for z in (31,46,mx-3)],[2,5,3],'D4201C',7)
