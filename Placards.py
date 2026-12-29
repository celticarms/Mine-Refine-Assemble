import bpy, pathlib, sys, addon_utils
root=pathlib.Path(__file__).resolve().parent
assert not bpy.data.filepath and not bpy.data.is_dirty and '--factory-startup' in sys.argv, 'Use a fresh Blender process with --factory-startup'
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
sys.path.insert(0,str(root/'.se2-tools'/'vrage031'))
addon=addon_utils.enable('vrage_tools',default_set=True)
assert addon, 'Enable Keen VRAGE Tools before exporting'
verts,faces,front=[],[],[]
for side in (True,False):
    k=len(verts)
    for n in (.007,-.006):
        for x,y in ((-.29,-.041),(.29,-.041),(.29,.041),(-.29,.041)):
            a,b,c=(1.252+n,-.456+y,-1.136-x) if side else (-.009-x,.896+y,-2.456-n)
            verts.append((a,-c,b))
    for f in [(0,1,2,3),(4,5,1,0),(6,7,3,2),(5,6,2,1),(7,4,0,3),(7,6,5,4)]:
        faces.append(tuple(k+i for i in f));front.append(f[0]==0)
m=bpy.data.meshes.new('Placards')
m.from_pydata(verts,[],faces);m.update()
ob=bpy.data.objects.new('Placards',m);bpy.context.collection.objects.link(ob)
mat=bpy.data.materials.new('Sign')
mat.use_nodes=True
tex=mat.node_tree.nodes.new('ShaderNodeTexImage')
tex.image=bpy.data.images.load(str(root/'Sign.png'))
tex.image.pack()
tex.location=(-450,300)
mat.node_tree.links.new(tex.outputs['Color'],mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
m.materials.append(mat)
uv=m.uv_layers.new()
for poly,printed in zip(m.polygons,front):
    for j,(u,v) in zip(poly.loop_indices,((0,0),(1,0),(1,1),(0,1))):
        uv.data[j].uv=(u,v) if printed else (.005+.01*u,.01+.05*v)
ob.select_set(True)
bpy.context.view_layer.objects.active=ob
vrt=bpy.context.scene.vrt
vrt.export_name='Placards'
vrt.export_directory=str(root)
vrt.export_variant='NONE'
vrt.export_limit='SELECTED_OBJECTS'
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.shading.color_type='TEXTURE'
        area.spaces.active.region_3d.view_distance=4
        area.spaces.active.region_3d.view_location=(.6,1.8,.2)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Disassembler-Placards.blend'))
assert bpy.ops.scene.vrt_quick_export(export_lod=0)=={'FINISHED'}
print('Keen VRAGE Tools Quick Export complete',addon.__file__)
bpy.ops.wm.quit_blender()
