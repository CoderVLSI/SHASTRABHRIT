"""Audit binary glTF buffers, weights, joint counts, clips and modular attachment pivots."""
import json,struct,numpy as np
from pathlib import Path
def audit(path):
    payload=path.read_bytes()
    magic,ver,total,sz,typ=struct.unpack_from('<4s4I',payload)
    assert magic==b'glTF' and ver==2 and total==len(payload) and typ==0x4e4f534a
    doc=json.loads(payload[20:20+sz])
    arrays=[]
    for a in doc['accessors']:
        view=doc['bufferViews'][a['bufferView']]
        assert 'byteStride' not in view
        d={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
        n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        v=np.frombuffer(payload,d,count=n*a['count'],offset=28+sz+view.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
        assert np.isfinite(v).all()
        arrays.append(v)
    tris=0
    for m in doc['meshes']:
        for p in m['primitives']:
            a=p['attributes']
            vs=arrays[a['POSITION']];ind=arrays[p['indices']].ravel().reshape(-1,3)
            assert ind.min()>=0 and ind.max()<len(vs)
            assert np.allclose(np.linalg.norm(arrays[a['NORMAL']],axis=1),1,atol=.0002)
            tris+=len(ind)
            if 'skins' in doc:
                W=arrays[a['WEIGHTS_0']];J=arrays[a['JOINTS_0']]
                assert len(vs)==len(W)==len(J)
                assert W.min()>=0 and np.allclose(W.sum(1),1,atol=1e-5)
                assert J.max()<len(doc['skins'][0]['joints'])
                assert (arrays[a['COLOR_0']]>=0).all() and (arrays[a['COLOR_0']]<=1).all()
    if path.parent.name=='characters':
        skin=doc['skins'][0];j=skin['joints']
        names=[doc['nodes'][i]['name'] for i in j]
        assert len(names)==len(set(names))
        inv=arrays[skin['inverseBindMatrices']].reshape(-1,4,4)
        def test(i,position):
            node=doc['nodes'][i]
            pos=position+node['translation']
            assert np.allclose(inv[j.index(i)][3,:3],-pos,atol=1e-6)
            for c in node.get('children',[]):test(c,pos)
        test(skin['skeleton'],np.zeros(3))
        if len(j)>20:
            assert set(['Grip.L','Grip.R','BackSocket','Hand.L','Hand.R','Foot.L','Foot.R']).issubset(names)
        assert len(doc['animations'])==2
        for an in doc['animations']:
            for sm in an['samplers']:
                t=arrays[sm['input']].ravel();q=arrays[sm['output']]
                assert (np.diff(t)>0).all() and len(t)==len(q)
                assert np.allclose(np.linalg.norm(q,axis=1),1,atol=1e-6)
                assert np.allclose(q[0],q[-1])
    print(path,tris,'triangles',len(doc.get('animations',[])),'clips')
if __name__=='__main__':
    for path in sorted([*Path('characters').glob('*.glb'),*Path('equipment').rglob('*.glb')]):audit(path)
