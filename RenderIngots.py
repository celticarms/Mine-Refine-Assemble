"""Render the shared inventory mesh with one metal finish per element in Blender."""
import bpy,sys,pathlib
from mathutils import Vector
root=pathlib.Path(__file__).parent/'IngotIcons'
root.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=24
scene.cycles.use_denoising=True
scene.cycles.max_bounces=3
scene.render.film_transparent=True
scene.render.resolution_x=scene.render.resolution_y=512
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.world=bpy.data.worlds.new('Studio')
scene.world.color=(.105,.12,.15)
import math,bmesh
# Rounded mold corners, foot bevel, tapered walls and a rolled meniscus.
profile=[(-.47,1.81,.82,.15),(-.455,1.86,.87,.18),(-.415,1.89,.90,.20),
         (-.36,1.89,.90,.20),(.353,1.735,.78,.185),(.414,1.71,.757,.18),
         (.447,1.67,.717,.16),(.457,1.63,.677,.15),(.451,1.59,.637,.14),
         (.431,1.54,.587,.13),(.426,1.47,.54,.12)]
def cast(name):
    verts=[];faces=[];n=52
    for z,a,b,r in profile:
        base=len(verts)
        for j,(x,y) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
            for k in range(13):
                t=(j+k/12)*math.pi/2
                verts.append((x*(a-r)+r*math.cos(t),y*(b-r)+r*math.sin(t),z))
        if base:
            for i in range(n):
                u=base+i;v=base+(i+1)%n
                faces.append((u-n,v-n,v,u))
    faces.extend([list(reversed(range(n))),list(range(base,base+n))])
    mesh=bpy.data.meshes.new(name+' casting')
    mesh.from_pydata(verts,[],faces);mesh.update()
    for f in list(mesh.polygons)[:-2]:f.use_smooth=True
    ob=bpy.data.objects.new(name,mesh);scene.collection.objects.link(ob)
    return ob

def alloy(name,color):
    mat=bpy.data.materials.new(name);mat.use_nodes=True
    nodes=mat.node_tree.nodes;link=mat.node_tree.links.new
    p=nodes['Principled BSDF']
    p.inputs['Metallic'].default_value=.95
    mat.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(color))+(1,)
    p.inputs['Base Color'].default_value=mat.diffuse_color
    coord=nodes.new('ShaderNodeTexCoord').outputs['Object']
    prev=None
    for scale,strength,depth in [(4,.48,.045),(32,.42,.014),(146,.33,.006)]:
        tex=nodes.new('ShaderNodeTexNoise')
        tex.inputs['Scale'].default_value=scale;tex.inputs['Detail'].default_value=4
        link(coord,tex.inputs['Vector'])
        bump=nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value=strength;bump.inputs['Distance'].default_value=depth
        link(tex.outputs['Fac'],bump.inputs['Height'])
        if prev:link(prev,bump.inputs['Normal'])
        prev=bump.outputs['Normal']
        if scale==4:
            ramp=nodes.new('ShaderNodeValToRGB')
            for e,pos,val in zip(ramp.color_ramp.elements,[.29,.69],[.2,.51]):
                e.position=pos;e.color=(val,val,val,1)
            link(tex.outputs['Fac'],ramp.inputs[0]);link(ramp.outputs[0],p.inputs['Roughness'])
    link(prev,p.inputs['Normal'])
    return mat

font=bpy.data.fonts.load('C:/Windows/Fonts/arialbd.ttf')
def engrave(ob,symbol):
    bpy.ops.object.text_add()
    tool=bpy.context.object
    t=tool.data;t.body=symbol;t.font=font;t.resolution_u=10;t.extrude=.08
    bpy.ops.object.convert(target='MESH')
    mesh=tool.data
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(mesh);bm.free();mesh.update()
    center=sum((Vector(pt) for pt in tool.bound_box),Vector())/8
    scale=.88/tool.dimensions.y
    for v in mesh.vertices:
        x,y,z=v.co-center
        v.co=(x*scale*1.15,y*scale,.441+z)
    for mat in ob.data.materials:mesh.materials.append(mat)
    for f in mesh.polygons:f.material_index=1
    mesh.update()
    cut=ob.modifiers.new('Deboss '+symbol,'BOOLEAN')
    cut.operation='DIFFERENCE';cut.object=tool;cut.material_mode='INDEX'
    bpy.context.view_layer.objects.active=ob
    bpy.ops.object.modifier_apply(modifier=cut.name)
    bpy.data.objects.remove(tool,do_unlink=True)
    assert any(f.material_index==1 for f in ob.data.polygons),symbol
    rim=ob.modifiers.new('Strike bevel','BEVEL')
    rim.width=.012;rim.segments=3;rim.use_clamp_overlap=False;rim.material=0
    rim.angle_limit=.69;rim.harden_normals=True
def point(obj,target=(0,0,0)):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(-4.7,-8,7.9))
cam=scene.camera=bpy.context.object
point(cam);cam.data.type='ORTHO';cam.data.ortho_scale=4.62
cam.data.shift_y=.035
for loc,w,h,energy in [((4,6,7),2,6,145),((-3,-4,6),6,2,430),((-5,3,1),1,5,105),((5,-4,1),2,6,220),((0,3,2),6,1,350),((3,-6,0),1,5,48)]:
    bpy.ops.object.light_add(type='AREA',location=loc)
    light=bpy.context.object;point(light);light.data.shape='RECTANGLE';light.data.size=w;light.data.size_y=h;light.data.energy=energy
palette={'Iron':('Fe','87949f'),'Copper':('Cu','e07843'),'Gold':('Au','eba638'),'Cobalt':('Co','506e9e'),'Chromium':('Cr','89becf'),'Lead':('Pb','625b79'),'Nickel':('Ni','c3b385'),'Magnesium':('Mg','d6e8d3'),'Platinum':('Pt','c7b9da'),'Silicon':('Si','394760'),'Silver':('Ag','e6ecfa'),'Titanium':('Ti','867877'),'Uranium':('U','667961')}
args=sys.argv[sys.argv.index('--')+1:]
models=[]
for name,(symbol,color) in palette.items():
    if args and name not in args:continue
    ob=cast(name+' - '+symbol)
    ob.data.materials.append(alloy(name,color))
    ob.data.materials.append(alloy(symbol+' oxide','191917'))
    engrave(ob,symbol)
    scene.render.filepath=str(root/(name+'-'+symbol+'.png'))
    bpy.ops.render.render(write_still=True)
    models.append(ob);ob.hide_render=True;ob.hide_set(True)
if not args:
    models[0].hide_render=False;models[0].hide_set(False)
    bpy.context.view_layer.objects.active=models[0]
    scene.render.filepath='//Ingot-render.png'
    bpy.ops.wm.save_as_mainfile(filepath=str(root.parent/'Etched-Ingots.blend'))

