"""Blender CPU contact sheet of actual imported production GLBs (no session/camera dependency).
blender -b -t 2 -P tools/art/model_contact_sheet.py -- --root . --out /tmp/sheet.png --models ... [--full]
"""
import bpy, math, sys, argparse
from pathlib import Path
from mathutils import Vector
p=argparse.ArgumentParser()
p.add_argument('--root',type=Path,required=True);p.add_argument('--out',type=Path,required=True)
p.add_argument('--idle',type=Path,help='A project UAL Idle_Loop GLB, to pose all actors identically');p.add_argument('--models',nargs='+',required=True);p.add_argument('--full',action='store_true');p.add_argument('--cols',type=int,default=4);p.add_argument('--px',type=int,default=360);p.add_argument('--samples',type=int,default=10)
a=p.parse_args(sys.argv[sys.argv.index('--')+1:]);n=len(a.models);rows=math.ceil(n/a.cols);step=1.8 if a.full else 0.77
bpy.ops.wm.read_factory_settings(use_empty=True); scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=a.samples;scene.cycles.use_denoising=False
scene.world=bpy.data.worlds.new("Twilight studio");scene.world.use_nodes=True;bg=scene.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(0.12,0.16,0.22,1);bg.inputs[1].default_value=0.46
action=None
if a.idle:
 before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(a.idle.resolve()))
 action=next(act for act in bpy.data.actions if "Idle_Loop" in act.name)
 for o in set(bpy.data.objects)-before:bpy.data.objects.remove(o,do_unlink=True)
for k,s in enumerate(a.models):
 # Optional plus combines the production body and its own skinned garment.
 before=set(bpy.data.objects)
 for spec in s.split('+'):
  path=list((a.root/'assets/models').glob(spec));assert len(path)==1,(spec,path)
  bpy.ops.import_scene.gltf(filepath=str(path[0].resolve()))
 new=set(bpy.data.objects)-before
 if action:
  for rig in (o for o in new if o.type=='ARMATURE'):
   rig.animation_data_create().action=action
  scene.frame_set(10);bpy.context.view_layer.update()
 dep=bpy.context.evaluated_depsgraph_get();m=[o.evaluated_get(dep) for o in new if o.type=='MESH'];pts=[o.matrix_world@Vector(c) for o in m for c in o.bound_box]
 xmin,xmax=min(t.x for t in pts),max(t.x for t in pts);ymin,ymax=min(t.y for t in pts),max(t.y for t in pts);zmin,zmax=min(t.z for t in pts),max(t.z for t in pts)
 h=zmax-zmin; factor=(step*0.9 if a.full else 1.82)/max(h,.001)
 # True front view with a slight turn, same angle before/after.
 rig=bpy.data.objects.new("Display grouping",None);scene.collection.objects.link(rig)
 for o in new:
  if o.parent is None: o.parent=rig
 rig.scale=(factor,)*3;rig.rotation_euler[2]=math.radians(-8);xmid=(xmin+xmax)*.5; zmid=(zmin+zmax)*.5 if a.full else zmin+h*.84
 rig.location=(step*((k%a.cols)-(a.cols-1)*.5)-xmid*factor,-(ymin+ymax)*.5*factor,step*((rows-1)*.5-k//a.cols)-factor*zmid)
 # Opaque studio partitions keep lower rows from overlapping the heads above them.
 if not a.full:
  # Separate each row in depth: nearest row at bottom. Natural crops only.
  rig.location.y=-(k//a.cols)*2
def aim(o,t):
 o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
def area(name,pos,energy,col,size):
 d=bpy.data.lights.new(name,'AREA');d.energy=energy;d.color=col;d.shape='DISK';d.size=size;o=bpy.data.objects.new(name,d);scene.collection.objects.link(o);o.location=pos;aim(o,(0,-(rows-1),0))
width=step*a.cols;height=step*rows
area('Warm softbox',(-width*.9,-6,4),560,(1,.83,.72),5);area('Cool return',(width*.75,-4,2),320,(.63,.71,1),4);area('Edge',(-.3,3,3),440,(.6,.86,1),3)
camd=bpy.data.cameras.new('Proof camera');cam=bpy.data.objects.new('Proof camera',camd);scene.collection.objects.link(cam);cam.location=(0,-16,0);aim(cam,(0,0,0));camd.type='ORTHO';camd.ortho_scale=max(width,height);scene.camera=cam
scene.render.resolution_x=a.px*a.cols;scene.render.resolution_y=a.px*rows;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX'
scene.render.image_settings.file_format='PNG';scene.render.filepath=str(a.out.resolve());a.out.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.render.render(write_still=True)
