import bpy as b, numpy as np, os
assert len(b.data.scenes)==11
assert len(b.data.armatures)==39
assert len(b.data.actions)>=80
cnt=0
for s in sorted(b.data.scenes,key=lambda s:s.name):
    b.context.window.scene=s
    graph=b.context.evaluated_depsgraph_get()
    print('SCENE',s.name, len(s.objects))
    for o in s.objects:
        if o.type!='ARMATURE':continue
        assert len(o.children)>=1 and o.animation_data.action
        child=next(ch for ch in o.children if ch.type=='MESH')
        assert len(child.data.color_attributes)>0
        assert child.modifiers[0].type=='ARMATURE'
        if len(o.pose.bones)>20:
            assert all(x in o.pose.bones for x in ['Grip.L','Grip.R','BackSocket','Head'])
        m=[]
        for frame in [0,22]:
            s.frame_set(frame)
            mesh=child.evaluated_get(b.context.evaluated_depsgraph_get()).data
            v=np.empty(3*len(mesh.vertices),dtype=np.float32)
            mesh.vertices.foreach_get('co',v)
            assert np.isfinite(v).all()
            m.append(v)
        assert np.max(abs(m[0]-m[1]))>.001
        cnt+=1
    if s.name.startswith('11'):
        dg=b.context.evaluated_depsgraph_get()
        bow=next(o for o in s.objects if o.type=='MESH' and o.data.shape_keys)
        arrow=next(o for o in s.objects if o.type=='MESH' and not o.data.shape_keys)
        for f,v in [(0,0),(38,1),(72,0)]:
            s.frame_set(f)
            assert abs(bow.data.shape_keys.key_blocks['Draw'].value-v)<.001
            assert abs(arrow.location.x-(.174+.53*v))<.001
assert cnt==39
print('PASSED',cnt,'skinned meshes deform. Action count',len(b.data.actions))
