"""Separate rigs for Jatayu, Sampati and Maricha's deer manifestation."""
from geo import *
from export import save
import json
def bead(p,r,col,b,rad=.9):
    ell(p,(r,.63*r,r*1.2),GOLD,b,12,6)
    ell(np.array(p)+[0,-.44*r,0],(.7*r,.42*r,r*rad),col,b,12,6)
def plume(a,b,width,col,bone,t=.35):
    a=np.array(a);b=np.array(b);z=norm(b-a);x=norm(np.cross([0,-1,0],z))
    if np.linalg.norm(x)<.1:x=np.array([1.,0,0])
    y=np.cross(z,x)
    rr=[.08,.66,.97,1,.82,.45,.02]
    v=[]
    for f,r in zip([0,.15,.38,.55,.75,.91,1],rr):
        for ang in np.arange(8)*pi/4:
            v.append(mix(a,b,f)+width*(x*cos(ang)+y*sin(ang)*t)*r)
    mesh(v,grid(8,len(rr))+[tuple(reversed(range(8))),tuple(range(len(v)-8,len(v)))],col,bone)
def bird(old):
    clear()
    name='Sampati' if old else 'Jatayu'
    joint('Root',[0,0,0]);joint('Breast',[0,0,.67],'Root');joint('Neck',[0,-.14,.948],'Breast')
    joint('Head',[0,-.234,1.274],'Neck');joint('Beak',[0,-.34,1.303],'Head');joint('Fan',[0,.21,.63],'Breast')
    fur='A74931' if old else 'F5DFBD';ruf='C39875' if old else 'FFEDCC'
    dark='352530' if old else '47271F';brown='563333' if old else '844124';light='B34229' if old else 'BD7238'
    ink='281926';fire='CF233C';tan='D79038'
    ell((0,.012,.72),(.328,.39,.485),brown,'Breast',26,18,(.56,0,0))
    for i in range(-4,5):
        plume((0,.13,.7),(.062*i,.85-.025*abs(i),.12+.041*abs(i)),.078,[dark,brown][i%2],'Fan')
    for k in range(3):
        for i in range(-4,5):
            x=i*.05
            y=-.366+.103*(i/4)**2
            z=.601+k*.104+abs(x)*.48
            plume((x,y+.02,z+.16),(x*1.16,y-.016,z-.10),.058,[dark,brown,light][k],'Breast')
    tube([[0,-.09,.863],[0,-.17,1.04],[0,-.223,1.236],[0,-.225,1.343]],[.222,.19,.12,.131],fur,'Neck',24)
    for k in range(2):
        for i in range(18):
            a=(i+.5*k)*pi/9
            plume((.13*sin(a),-.16-.125*cos(a),1.17+k*.071),(.325*sin(a),-.122-.292*cos(a),.864+k*.087-.052*cos(a)),.074,ruf if k else 'C59F7A','Neck',.54)
    tube([(.307*sin(a),-.136-.31*cos(a),.928-.104*cos(a)) for a in np.arange(32)*pi/16],.023,GOLD,'Breast',10,True)
    bead((0,-.456,.818),.078,fire,'Breast')
    ell((0,-.249,1.361),(.185,.193,.173),fur,'Head',24,14)
    for i in range(-4,5):
        plume((i*.022,-.315,1.477),(.051*i,.053,1.472-.015*abs(i)),.05,fur if i%2 else ruf,'Head',.68)
    tube([(0,-.346,1.335),(0,-.463,1.34),(0,-.542,1.311),(0,-.576,1.276),(0,-.569,1.206)],[.092,.071,.047,.03,.003],tan,'Head',18)
    tube([(0,-.36,1.268),(0,-.481,1.27),(0,-.552,1.25)],[.054,.039,.007],BRONZE,'Beak',14)
    if not old:
        torus((0,-.25,1.464),.168,.165,.017,GOLD,'Head')
        bead((0,-.42,1.471),.037,fire,'Head')
    flap={};idle={'Head':([0,0,1],[0,17,0,-12,0]),'Neck':([1,0,0],[0,5,0]),'Beak':([1,0,0],[0,0,8,0,0])}
    for s,d in zip('LR',[1,-1]):
        for col,y,r in [(ink,-.387,.043),('DC8D31',-.397,.032),(ink,-.41,.022),('FFF5E9',-.429,.008)]:
            ell((d*.103,y,1.381+(.011 if r<.01 else 0)),(r,.71*r,r),col,'Head',14,8)
        tube([(d*.054,-.429,1.402),(d*.115,-.411,1.431),(d*.173,-.352,1.448)],[.014,.025,.004],dark,'Head')
        ell((d*.054,-.47,1.369),(.012,.018,.009),ink,'Head')
        leg='Leg.'+s;foot='Foot.'+s
        joint(leg,[.139*d,.02,.5],'Breast');joint(foot,[.16*d,-.04,.087],leg)
        ell((.144*d,.012,.413),(.108,.12,.215),brown,leg)
        rod((.14*d,.01,.386),(.16*d,-.04,.074),.053,.043,tan,leg)
        for i in range(5):torus((.16*d,-.034,.101+.024*i),.044,.043,.005,BRONZE,leg,14,6)
        for i in [-1,0,1,2]:
            a=np.array([.16*d,-.04,.078]);b=a+[.087*i,-.165+.044*abs(i),-.04] if i<2 else a+[0,.136,-.04]
            tube([a,mix(a,b,.73)+[0,0,.012],b],[.04,.031,.023],tan,foot)
            tube([b,b+(b-a)*.2+[0,0,.006],b+(b-a)*.28+[0,0,-.026]],[.026,.017,.001],ink,foot)
        span=.674 if old else 1.
        def point(x,y,z):return np.array([d*(.2+span*(x-.2)),y,z])
        seg=['Wing.'+s,'Elbow.'+s,'Tip.'+s]
        for i,(x,y,z) in enumerate([(.206,0,.954),(.607,.025,1.113),(1.03,.054,.98)]):
            joint(seg[i],point(x,y,z),seg[i-1] if i else 'Breast')
            flap[seg[i]]=([0,d,0],[0,-[41,12,10][i],0,[34,16,11][i],0])
            idle[seg[i]]=([0,d,0],[0,3 if not i else -1,0])
        for i in range(3):
            lo=[.18,.58,1.01][i];hi=[.64,1.086,1.49][i]
            def h(x):return 1.18-.33*(x-.61)**2-.212*abs(x-.61)
            a=point(lo,0,h(lo)-.084);b=point(hi,.014,h(hi)-.084)
            tube([a,mix(a,b,.43),b],[.13,.141,.108 if i!=2 else .009],brown,seg[i],14)
            for k in range(3):
                for j in range(5):
                    x=lo+(hi-lo)*j/5
                    base=point(x,-k*.051,h(x)-.088+.052*k)
                    end=point(x+.118+(.213-.074*k)*x,.084-k*.102,h(x)-(.77-.248*k)*(.973-.307*(x-.77)**2)+.054*cos(5*x))
                    plume(base,end,.093*span**.52,[[dark,brown],[brown,light],[light,brown]][k][j%2],seg[i],.69)
                    if k==2 and j%2==0:
                        tube([base+[0,-.046,0],mix(base,end,.55)+[0,-.065,0],end],[.008,.006,.001],GOLD,seg[i],6)
        bead(point(.499,-.165,1.132),.059,GOLD,seg[0])
    return save(name,1.03 if old else 1.35,None,[('Look',3.2,idle),('Wingbeat',1.28,flap)])
def deer():
    clear()
    joint('Root',(0,0,0));joint('Rump',(0,.227,.77),'Root')
    joint('Chest',(0,-.082,.779),'Rump');joint('Neck',(0,-.303,.85),'Chest')
    joint('Head',(0,-.467,1.203),'Neck');joint('Tail',(0,.451,.851),'Rump')
    och='CC7725';fur='E18A2A';white='FFE2A8';tan='91461D';green='08846C';ink='2D1B23'
    ell((0,.033,.788),(.193,.512,.206),och,'Rump',24,14)
    ell((0,.006,.713),(.171,.421,.164),white,'Rump',20,12)
    ell((0,-.278,.799),(.194,.244,.251),fur,'Chest',20,12)
    tube([(0,-.265,.782),(0,-.359,.968),(0,-.443,1.137),(0,-.47,1.241)],[.178,.137,.085,.081],fur,'Neck',22)
    tube([(0,-.424,.834),(0,-.476,.961),(0,-.496,1.099),(0,-.532,1.223)],[.074,.057,.047,.062],white,'Neck',16)
    tube([(0,.454,.862),(0,.594,.79),(0,.664,.689),(0,.748,.655),(0,.798,.702)],[.049,.056,.044,.026,.001],fur,'Tail',12)
    ell((0,-.518,1.251),(.12,.159,.149),fur,'Head',24,14)
    tube([(0,-.551,1.253),(0,-.664,1.222),(0,-.778,1.198)],[.109,.082,.056],fur,'Head',20)
    ell((0,-.687,1.174),(.071,.128,.051),white,'Head',18,10,(.131,0,0))
    ell((0,-.798,1.216),(.049,.033,.026),ink,'Head')
    torus((0,-.357,.968),.166,.176,.021,GOLD,'Neck',rot=(.32,0,0))
    bead((0,-.54,.9),.064,green,'Neck')
    bead((0,-.649,1.335),.032,green,'Head')
    clips={'Tail':([0,0,1],[0,22,-13,25,0]),'Head':([0,0,1],[0,12,-14,0]),'Neck':([1,0,0],[0,6,0])}
    graze={'Neck':([1,0,0],[0,53,69,65,0]),'Head':([1,0,0],[0,-24,-28,-25,0])}
    for s,d in zip('LR',[1,-1]):
        ear='Ear.'+s
        joint(ear,(d*.085,-.469,1.318),'Head')
        clips[ear]=([0,d,0],[0,0,(-15 if d==1 else 12),-5,0])
        plume((d*.057,-.477,1.299),(d*.285,-.356,1.453),.061,fur,ear,.52)
        plume((d*.086,-.496,1.317),(d*.27,-.39,1.45),.041,'BA4D35',ear,.43)
        ell((d*.092,-.601,1.269),(.031,.04,.029),ink,'Head')
        ell((d*.104,-.618,1.272),(.022,.022,.022),tan,'Head')
        ell((d*.111,-.633,1.274),(.014,.013,.017),ink,'Head')
        ell((d*.116,-.645,1.282),(.005,)*3,'FFFFFF','Head',8,5)
        tube([(d*.061,-.634,1.299),(d*.096,-.603,1.309),(d*.119,-.564,1.293)],[.011,.014,.002],white,'Head')
        tube([(d*.048,-.794,1.174),(d*.068,-.705,1.174),(d*.073,-.679,1.19)],[.001,.004,.001],tan,'Head')
        a=np.array([[.061,-.492,1.353],[.106,-.421,1.452],[.176,-.306,1.549],[.233,-.167,1.572],[.267,-.078,1.651],[.265,-.105,1.749]])*[d,1,1]
        tube(a,[.034,.031,.026,.019,.012,.001],GOLD,'Head',12)
        for i in range(1,4):
            p=a[i];tube([p,p+[d*.03,-.042,.087],p+[d*.035,-.062,.162]],[.023,.014,.001],GOLD,'Head',10)
            rod(p,p-[0,0,.071],.004,.004,LIGHTGOLD,'Head',6)
            bead(p-[0,0,.081],.015,green,'Head')
        for i in range(3):
            for j in range(7):
                y=-.156+.064*j+.031*(i%2);z=.768+.066*i
                x=.193*sqrt(max(0,1-((y-.033)/.512)**2-((z-.788)/.206)**2))
                ell((d*x,y,z),(.009,.019,.014),white,'Rump',9,5)
        for front in [True,False]:
            k='Front' if front else 'Hind';b=k+'Leg.'+s;shin=k+'Shin.'+s;foot=k+'Hoof.'+s
            y=-.309 if front else .317
            a=np.array([.118*d,y,.775]);knee=np.array([.135*d,y+(.014 if front else -.111),.505]);hock=np.array([.14*d,y+(.022 if front else .082),.298]);ank=np.array([.141*d,y,.103])
            joint(b,a,'Chest' if front else 'Rump');joint(shin,knee,b);joint(foot,ank,shin)
            ell(a,(.092,.128 if front else .168,.204),fur,b,16,10)
            tube([a,mix(a,knee,.5),knee],[.094,.073 if front else .094,.044],fur,b,12)
            ell(knee,[.049]*3,fur,shin)
            tube([knee,hock,ank],[.044,.038,.031],fur,shin,12)
            rod(ank-[0,0,.012],ank+[0,0,.036],.042,.041,GOLD,shin)
            bead(ank+[0,-.038,.015],.018,green,shin)
            tube([ank,ank+[0,-.011,-.043],ank+[0,-.036,-.10]],[.034,.032,.046],tan,foot,12)
            rod(ank+[0,-.034,-.10],ank+[0,-.02,-.04],.048,.034,ink,foot)
    return save('GoldenDeer',.94,None,[('Listen',3.6,clips),('Bow',3.9,graze)])
if __name__=='__main__':
    json.dump([bird(False),bird(True),deer()],open('characters/forest.json','w'),indent=2)
