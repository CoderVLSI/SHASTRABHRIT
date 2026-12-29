"""Create the multi-scene Blender workshop from the exported GLBs."""
import bpy as b, numpy as np, math, json, sys, os
from mathutils import Vector, Quaternion
from pathlib import Path
b.ops.wm.read_factory_settings(use_empty=True)
groups=[
('01  Main cast','Hanuman Lakshmana Rama Sita Ravana Kumbhakarna'),
('02  Ayodhya and Mithila','Bharata Urmila Shatrughna Dasharatha Kaushalya Kaikeyi Sumitra Janaka'),
('03  Kishkindha','Sugriva Vali Angada Jambavan Nala Nila Tara'),
('04  Lanka','Indrajit Vibhishana Mandodari Shurpanakha Maricha Trijata'),
('05  Sages and court','Vishvamitra Vasistha Shabari Valmiki Parashurama Ahalya Manthara'),
('06  The twins','Lava Kusha'),
('07  Forest','Jatayu GoldenDeer Sampati'),
('08  Equipment','Rama_Kodanda Lakshmana_Bow Arrow Quiver Hanuman_Gada Chandrahasa Shakti_Spear'),
('09  Astras','Agneyastra Varunastra Vayavyastra Nagastra Brahmastra'),
('10  Interchangeable parts','Shaft Arrow_Head Agneyastra_Head Varunastra_Head Vayavyastra_Head Nagastra_Head Brahmastra_Head')]
scenes=[]
def newscene(num,label,width,mid):
    scene=b.context.scene if num==0 else b.data.scenes.new(label)
    scene.name=label
    b.context.window.scene=scene
    scenes.append(scene)
    scene.frame_start=0;scene.frame_end=86;scene.render.fps=24
    scene.world=b.data.worlds.new('Studio')
    scene.world.color=(.45,.45,.5)
    b.ops.object.camera_add(location=(0,-15,mid),rotation=(math.pi/2,0,0))
    cam=scene.camera=b.context.object
    cam.data.type='ORTHO';cam.data.ortho_scale=width
    cam.name='Front view • '+label
    scene.render.resolution_x=2400;scene.render.resolution_y=1120
    scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=False
    for pos,power,sz in [((-3,-4,6),800,6),((3,-3,3),340,4),((1,3,4),900,5)]:
        b.ops.object.light_add(type='AREA',location=pos)
        l=b.context.object
        l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
        l.data.energy=power;l.data.size=sz
    return scene
def load(name,folder):
    path=folder+name+'.glb'
    b.ops.object.select_all(action='DESELECT')
    b.ops.import_scene.gltf(filepath=os.path.abspath(path),bone_heuristic='BLENDER',merge_vertices=False)
    obs=list(b.context.selected_objects)
    obj=next(o for o in obs if o.type=='MESH')
    if not obj.data.color_attributes:
        # Add a display-only attribute for Solid mode. Surface shader inputs are unchanged.
        me=obj.data
        cols=np.array([m.node_tree.nodes.get('Principled BSDF').inputs[0].default_value[:] for m in me.materials],dtype=np.float32)
        attr=me.color_attributes.new(name='Preview',type='FLOAT_COLOR',domain='CORNER')
        ids=np.zeros(len(me.polygons),np.int32);me.polygons.foreach_get('material_index',ids)
        attr.data.foreach_set('color',np.repeat(cols[ids],3,axis=0).ravel())
    coll=b.data.collections.new(name);b.context.scene.collection.children.link(coll)
    for o in obs:
        for p in list(o.users_collection):p.objects.unlink(o)
        coll.objects.link(o)
    return obj,next((o for o in obs if o.type=='ARMATURE'),None)
for k,(label,ns) in enumerate(groups):
    names=ns.split()
    widths=[1.74 if n not in ('Ravana','Kumbhakarna','Jatayu','Sampati','GoldenDeer') else {'Ravana':2.12,'Kumbhakarna':4.02,'Jatayu':5.8,'Sampati':3.35,'GoldenDeer':2.1}[n] for n in names] if k<7 else [(.73 if k==7 else .378) for n in names]
    total=sum(widths)
    scene=newscene(k,label,max(total*1.06,[10,5,5,5,5,4.1,5,4.5,2.3,2][k]),[1.97,1.02,1.11,1,1, .72,1.02,.98,.52,.45][k])
    for i,name in enumerate(names):
        mesh,rig=load(name,'characters/' if k<7 else 'equipment/' if k<9 else 'equipment/components/')
        x=sum(widths[:i])+.5*widths[i]-total/2
        if rig:
            rig.location.x=x;rig.data.display_type='STICK';rig.show_in_front=True
            rig.data.show_names=False
            rig['Source']=name+'.glb'
            if name=='GoldenDeer':
                rig.rotation_mode='XYZ';rig.rotation_euler[2]=1.17
            assert rig.animation_data and rig.animation_data.action
            for tr in rig.animation_data.nla_tracks:tr.mute=True
            print('RIG CHECK',name,len(rig.data.bones),rig.animation_data.action.name)
        else:
            mesh.location.x=x;mesh.location.z=.01-min(p[2] for p in mesh.bound_box)
    scene.frame_set(0)
    b.ops.object.select_all(action='DESELECT')
# Bow draw example. The projectile and bow remain distinct objects.
scene=newscene(10,'11  Bow draw study',4.3,1)
scene.frame_end=72
bow,_=load('Rama_Kodanda','equipment/')
arr,_=load('Arrow','equipment/')
bow.location=(0,0,1)
arr.rotation_mode='XYZ';arr.rotation_euler[1]=-math.pi/2
draw=bow.data.shape_keys.key_blocks['Draw']
for frame,w in [(0,0),(10,0),(38,1),(48,1),(65,0),(72,0)]:
    draw.value=w;draw.keyframe_insert('value',frame=frame)
    arr.location=(.174+.53*w,-.036,1.024);arr.keyframe_insert('location',frame=frame)
scene.frame_set(0)
b.context.window.scene=scenes[0]
for a in b.data.actions:a.use_fake_user=True
for area in b.context.screen.areas:
    if area.type=='VIEW_3D':
        s=area.spaces.active;s.overlay.show_overlays=False;s.shading.type='SOLID';s.shading.color_type='VERTEX'
        s.shading.light='STUDIO';s.shading.show_cavity=True;s.shading.cavity_type='SCREEN'
        s.shading.background_type='VIEWPORT';s.shading.background_color=(.024,.04,.065)
        s.region_3d.view_rotation=Quaternion((1,0,0),math.pi/2)
        s.region_3d.view_location=(0,0,1.96);s.region_3d.view_distance=7.97;s.region_3d.view_perspective='ORTHO'
note=b.data.texts.new('START HERE')
note.write("""RAMAYANA  /  Character workshop
Select a scene at the upper right. Scenes 01 to 07 are character groups at their actual relative sizes.
Press Home for the whole scene or Numpad 0 to frame the camera. Press Space for the active action.
Use the viewport Overlays icon to see armatures.
Select an armature in the Outliner and enter Pose Mode. Use the Action Editor to switch from Idle to Grip.
Scene 11 demonstrates synchronized bow and arrow motion. Equipment remains separate in all scenes.
For a clean game import use the individual GLBs in the companion ZIP. Their origins are at ground level.
""".replace('Shift Alt Z','Shift Alt Z'))
b.ops.wm.save_as_mainfile(filepath=os.path.abspath(sys.argv[-1]),compress=True)
