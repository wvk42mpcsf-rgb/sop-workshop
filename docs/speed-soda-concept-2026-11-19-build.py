import bpy, numpy as np, mathutils

def look_at(o,t):
    d=np.array(t)-np.array(o.location)
    o.rotation_euler=mathutils.Vector(d).to_track_quat('-Z','Y').to_euler()

def mat(rgb,rough=0.6,metal=0.0,emit=None):
    m=bpy.data.materials.new('m'); m.use_nodes=True
    b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*[c/255 for c in rgb],1)
    b.inputs['Roughness'].default_value=rough
    if metal: b.inputs['Metallic'].default_value=metal
    if emit:
        b.inputs['Emission Color'].default_value=(*[c/255 for c in emit],1)
        b.inputs['Emission Strength'].default_value=1.0
    return m

RED=mat((220,40,56)); WHITE=mat((245,245,245)); METAL=mat((190,194,200),rough=0.35,metal=0.7); NEON=mat((88,220,255),emit=(88,220,255))

bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.meshes): bpy.data.meshes.remove(m)

def cuboid(name,size,loc,material):
    sx,sy,sz=[s/2 for s in size]
    vs=[(-sx,-sy,-sz),(sx,-sy,-sz),(sx,sy,-sz),(-sx,sy,-sz),(-sx,-sy,sz),(sx,-sy,sz),(sx,sy,sz),(-sx,sy,sz)]
    fs=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    me=bpy.data.meshes.new(name); me.from_pydata(vs,[],fs); me.update()
    ob=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(ob)
    ob.location=loc; me.materials.append(material)
    return ob

def cylY(name,d,h,loc,material,seg=16):
    verts=[]; faces=[]
    for y in (-h/2,h/2):
        for i in range(seg):
            a=2*np.pi*i/seg
            verts.append((d/2*np.cos(a),y,d/2*np.sin(a)))
    for i in range(seg):
        j=(i+1)%seg
        faces.append((i,j,seg+j,seg+i))
    faces.append(tuple(range(seg-1,-1,-1)))
    faces.append(tuple(range(seg,2*seg)))
    me=bpy.data.meshes.new(name); me.from_pydata(verts,[],faces); me.update()
    ob=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(ob)
    ob.location=loc; me.materials.append(material)
    return ob

def ball(name,d,loc,material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=6, radius=d/2, location=loc)
    o=bpy.context.active_object; o.name=name; o.data.materials.append(material); return o

def lathe(name, profile, seg, material):
    verts=[]; faces=[]; n=len(profile)
    for i in range(seg):
        a=2*np.pi*i/seg; ca,sa=np.cos(a),np.sin(a)
        for r,y in profile: verts.append((r*ca,y,r*sa))
    for i in range(seg):
        j=(i+1)%seg
        for k in range(n-1):
            a=i*n+k; b=j*n+k
            faces.append((a,b,b+1,a+1))
    if profile[0][0]==0: faces.append(tuple(i*n for i in range(seg)))
    if profile[-1][0]==0: faces.append(tuple((seg-1-i)*n+(n-1) for i in range(seg)))
    me=bpy.data.meshes.new(name); me.from_pydata(verts,[],faces); me.update()
    ob=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(ob)
    me.materials.append(material)
    return ob

# --- proposed mesh (left, x=0) ---
lathe('Can',[(0.0,0.0),(0.20,0.0),(0.24,0.03),(0.26,0.08),(0.27,0.30),(0.27,0.85),(0.26,1.05),(0.24,1.18),(0.21,1.26),(0.20,1.30),(0.0,1.30)],18,RED)
lathe('Band',[(0.272,0.60),(0.278,0.62),(0.278,0.78),(0.272,0.80)],18,WHITE)
lathe('Lid',[(0.0,1.301),(0.15,1.301),(0.19,1.305),(0.20,1.315),(0.20,1.33),(0.185,1.335),(0.0,1.335)],18,METAL)
cuboid('Tab',(0.16,0.03,0.09),(0.05,1.345,0),METAL)
ball('Rivet',0.055,(-0.02,1.345,0),METAL)
bolt2d=[(-0.06,0.95),(0.10,0.95),(-0.01,0.72),(0.10,0.72),(-0.12,0.40),(0.0,0.62),(-0.09,0.62)]
R=0.272; verts=[]
for depth in (0.0,0.05):
    for x,y in bolt2d:
        a=x/R; verts.append(((R+depth)*np.sin(a),y,(R+depth)*np.cos(a)))
n=len(bolt2d); faces=[tuple(range(n)),tuple(range(n,2*n))[::-1]]
for i in range(n):
    j=(i+1)%n; faces.append((i,j,n+j,n+i))
me=bpy.data.meshes.new('Bolt'); me.from_pydata(verts,[],faces); me.update()
bolt=bpy.data.objects.new('Bolt',me); bpy.context.collection.objects.link(bolt); me.materials.append(NEON)

# --- saved procedural fallback, verbatim spec (right, x=2) ---
G=2.0; off=np.array([G,0,0])
def mv(o): o.location=o.location+mathutils.Vector(off); return o
mv(cylY('pCan',0.4,0.95,(0,0.55,0),RED))
mv(cylY('pBand',0.42,0.16,(0,0.7,0),WHITE))
mv(cuboid('pBolt',(0.12,0.4,0.04),(0,0.55,0.18),NEON))
mv(cylY('pTop',0.38,0.06,(0,1.02,0),METAL))
mv(cuboid('pTab',(0.12,0.04,0.06),(0.08,1.08,0),METAL))
mv(cuboid('pStripe',(0.22,0.05,0.04),(0,0.78,0.18),NEON))
mv(ball('pBubble',0.08,(0.1,0.4,0.16),NEON))
mv(cuboid('pLabel',(0.16,0.28,0.04),(0,0.55,0.16),WHITE))

# match displayed size: scale proposal to fallback's built height (1.11 vs 1.348)
SC=1.11/1.348
import mathutils as _mu
for o in list(bpy.context.scene.objects):
    if o.type=='MESH' and o.location.x < G/2:
        for vtx in o.data.vertices:
            vtx.co = vtx.co * SC
        o.location = o.location * SC
        o.scale = (1,1,1)
# verify world bboxes
for grp,cond in [('proposal',lambda x:x<1.0),('fallback',lambda x:x>=1.0)]:
    lo=[1e9]*3; hi=[-1e9]*3
    for o in bpy.context.scene.objects:
        if o.type!='MESH' or not cond(o.location.x): continue
        for c in o.bound_box:
            wpt=o.matrix_world @ _mu.Vector(c)
            for i in range(3):
                lo[i]=min(lo[i],wpt[i]); hi[i]=max(hi[i],wpt[i])
    print('BBOX',grp,[round(x,3) for x in lo],[round(x,3) for x in hi])

# rotate both groups 180 deg about Y (group centers x=0 and x=G) so emblem faces -Z camera
for o in bpy.context.scene.objects:
    if o.type=='MESH':
        gx=0.0 if o.location.x < G/2 else G
        p=o.location
        o.location=(2*gx-p.x, p.y, -p.z)
        o.rotation_euler=(o.rotation_euler.x, o.rotation_euler.y+3.14159265, o.rotation_euler.z)

sc=bpy.context.scene
sc.view_settings.view_transform='Standard'
sc.render.engine='BLENDER_EEVEE_NEXT'; sc.render.resolution_x=900; sc.render.resolution_y=640
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
w.node_tree.nodes['Background'].inputs[0].default_value=(0.09,0.09,0.11,1)
sun=bpy.data.objects.new('sun',bpy.data.lights.new('s','SUN')); sun.data.energy=1.6; sun.rotation_euler=(0.6,0.25,-0.5); bpy.context.collection.objects.link(sun)
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('c')); cam.data.lens=45; bpy.context.collection.objects.link(cam); sc.camera=cam
for name,loc,energy in [('fill',(2.0,3.0,3.0),280),('fill2',(-3.0,1.5,-2.5),180)]:
    L=bpy.data.objects.new(name,bpy.data.lights.new(name,'AREA')); L.data.energy=energy; L.data.size=2.0
    L.location=loc; bpy.context.collection.objects.link(L); look_at(L,(G/2,0.7,0))
VIEWS={'front':(G/2,0.62,-3.8),'iso':(G/2+1.6,1.55,-2.9),'top':(G/2,4.2,-0.9)}
for vn,pos in VIEWS.items():
    cam.location=pos; look_at(cam,(G/2,0.6,0))
    sc.render.filepath=f'/home/sandbox/sop/redesign/soda_v7_{vn}.png'
    bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath='/home/sandbox/sop/redesign/soda_v2.blend')
print('done')
