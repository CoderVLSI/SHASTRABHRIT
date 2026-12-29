from geo import *
from types import SimpleNamespace
palette="""Rama 1.03 1.04 689DE4 201B28 FFB61D ED5419 006FAF
Lakshmana 1 1 D99059 241C21 F57D13 086446 08846C
Sita .923 .84 EBA467 231920 BE0F30 9F142F 08846C
Bharata .985 .99 BE7345 2A1B1B FCE3AA 273DA4 006FAF
Shatrughna .97 .98 D4824E 211B24 147478 9B1242 CF233C
Urmila .91 .83 E1965F 231A19 008C87 F09712 08846C
Ravana 1.24 1.23 714854 15121F 95122A 510E1B CF233C
Kumbhakarna 2.14 1.45 995032 291C1C D98A26 9B231E CF233C
Indrajit 1.06 1.09 A06470 211521 642449 A61A35 9437BD
Vibhishana 1.025 1.02 BC7849 1D1823 FFE5B1 007C72 08846C
Mandodari .957 .88 DA9058 211922 194D39 881931 08846C
Shurpanakha 1.01 .93 93526B 281429 742342 9C3555 9437BD
Maricha 1.03 1.03 AB623B 493D41 E6952B 663425 CF233C
Hanuman 1.125 1.19 EDD1AC F2DBBD D52A1D 087049 08846C
Sugriva 1.055 1.13 C1652C 9A411D B61E25 EF5532 08846C
Vali 1.155 1.22 D9933A B7601C 264DB4 17378C 006FAF
Angada .96 1.03 985B38 462621 546C1F 335422 08846C
Jambavan 1.23 1.34 463B3B 79665A 614442 E4AB5A CF233C
Nala .93 .94 AE907B 51423F 244C96 FFAB14 08846C
Nila .977 1.04 504952 27222B 46383B F2650B CF233C
Dasharatha .998 1.1 BB754B E4D2BF FDE2A5 70236C 9437BD
Kaushalya .938 .88 D99364 362429 B51F45 8F1C3B CF233C
Kaikeyi .94 .865 E69D64 221827 183B94 213477 006FAF
Sumitra .925 .86 E2A26B 37212A 17634D 28482E 08846C
Janaka .99 1.07 C87F52 E4D3C5 FFF0C9 16626D 08846C
Vishvamitra 1.03 .958 B9693D 5C4843 ED751B FF9F2F CF233C
Vasistha .972 .94 C18359 F2E1D5 FFF0C8 F1D59F 08846C
Shabari .825 .815 A05B3D C9B6A7 AC492B 893C27 D39042
Lava .741 .83 D9905E 241A20 FFB621 173E9A 006FAF
Kusha .758 .85 D18451 221B23 E6A334 AF1221 CF233C
Valmiki .969 .98 C77B4B E4DFD4 EFA329 FFAD26 D39042
Parashurama 1.09 1.18 AC5C37 201B1D B34E16 B6410F CF233C
Tara .96 .865 E3A65F 342225 703597 571984 CF233C
Ahalya .921 .848 E79C67 261B22 FFE7BF C06963 CF233C
Manthara .77 1.03 A7623B BFB4AC 572043 401B35 CF233C
Trijata .978 .925 986593 CBC2C7 293675 232C56 9437BD"""
def make(row):
    name,scale,w,skin,hair,main,accent,gem=row.split()
    w=float(w);fat=name=='Kumbhakarna'
    c=SimpleNamespace(name=name,scale=float(scale),w=w,skin=skin,hair=hair,main=main,accent=accent,gem=gem,female=name in 'Sita Urmila Mandodari Shurpanakha Kaushalya Kaikeyi Sumitra Shabari Tara Manthara Trijata Ahalya'.split(),vanara=name in 'Hanuman Sugriva Vali Angada Jambavan Nala Nila Tara'.split(),fat=fat)
    c.torso=[(z,x*w,(.175 if fat and .96<=z<=1.14 else y)*w**.65) for z,x,y in [(.79,.15,.109),(.89,.163,.12),(.96,.143,.106),(1.04,.142,.10),(1.14,.166,.116),(1.25,.21,.136),(1.32,.226,.139),(1.368,.222,.115),(1.401,.175,.093),(1.434,.080,.07)]]
    if fat:
        c.torso[2:5]=[(.96,.235,.215),(1.01,.27,.246),(1.083,.285,.26),(1.14,.28,.25),(1.205,.268,.211)]
    for k,x,y,z in [('shoulder',.225*w,0,1.327),('elbow',.225*w+.227,0,1.093),('wrist',.225*w+.431,-.045,.882),('hip',.089*w,0,.84),('knee',.133*w,-.026,.47),('ankle',.166*w,.02,.115)]:
        setattr(c,k,{s:np.array([x*d,y,z]) for s,d in zip('LR',[1,-1])})
    return c
cast={c.name:c for c in map(make,palette.splitlines())}
