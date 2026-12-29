import bpy as b,sys,os,math
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
args=sys.argv[sys.argv.index('--')+1:]
out=args.pop(0);wid=int(args.pop(0));samp=int(args.pop(0));opts=args.pop(0)
scene=b.context.scene
figs=[]
for i,n in enumerate(args):
    b.ops.import_scene.gltf(filepath=os.path.abspath('characters/'+n+'.glb'), bone_heuristic='BLENDER')
    arm=next(ob for ob in b.context.selected_objects if ob.type=='ARMATURE')
    print(n,arm.name,len(arm.data.bones),arm.animation_data and arm.animation_data.action)
    if arm.animation_data:
        arm.animation_data.action=None
        for t in arm.animation_data.nla_tracks:t.mute=True
    if 'idle' in opts:
        a=next((a for a in b.data.actions if a.name.startswith('Idle') and a not in [o.animation_data.action for o in figs if o.animation_data]),None)
        if a:arm.animation_data_create().action=a
    scene.frame_set(17)
    ob=next(ob for ob in b.context.selected_objects if ob.type=='MESH')
    height=max(p[2] for p in ob.bound_box)
    print(n,height)
    scale=1.97/height
    arm.scale=(scale,)*3
    arm.rotation_mode="XYZ"
    arm.rotation_euler[2]+=(.23 if i<len(args)/2 else -.23) if 'side' in opts else (1.01 if n=='GoldenDeer' else .0)
    figs.append(arm)
scene.frame_set(17)
step=1.82 if 'idle' not in opts else 1.32
if 'birds' in opts:step=4.83
w=step*len(args)+.54
for i,o in enumerate(figs):
    o.location.x=(i-(len(args)-1)/2)*step
b.ops.object.camera_add(location=(0,-13,2.6),rotation=(math.pi/2-.122,0,0))
cam=scene.camera=b.context.object
cam.data.type='ORTHO';cam.data.ortho_scale=w
if len(args)==1:cam.data.ortho_scale=max(w,2.34)
scene.world=b.data.worlds.new('Warm fill')
scene.world.color=(.42,.435,.52)
b.ops.mesh.primitive_plane_add(size=100)
floor=b.context.object
mat=b.data.materials.new('Stone');mat.diffuse_color=(.045,.078,.109,1)
floor.data.materials.append(mat)
for pos,power,size,color in [((-2.8,-4,6),550,4,(1,.82,.63)),((3,-3,2.8),280,3,(.65,.79,1)),((.2,2.5,4),830,3,(1,.82,.56))]:
    b.ops.object.light_add(type='AREA',location=pos)
    light=b.context.object
    light.rotation_euler=(Vector((0,0,1.2))-light.location).to_track_quat('-Z','Y').to_euler()
    light.data.energy=power;light.data.shape='DISK';light.data.size=size;light.data.color=color
scene.render.engine='CYCLES';scene.cycles.samples=samp;scene.cycles.sample_clamp_indirect=1.5;scene.cycles.adaptive_threshold=.021;scene.cycles.max_bounces=3;scene.cycles.use_denoising=False
scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
scene.render.resolution_x=wid;scene.render.resolution_y=round(wid*2.32/cam.data.ortho_scale);scene.render.resolution_percentage=100
scene.render.filepath=os.path.abspath(out+'.png')
b.ops.render.render(write_still=True)
