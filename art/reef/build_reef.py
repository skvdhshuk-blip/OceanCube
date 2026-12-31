"""Build the four single-surface reef GLBs with Blender 3.3 in background mode."""
import bpy
import random
from math import sin, cos, tau
from mathutils import Vector
from pathlib import Path

out = Path(__file__).resolve().parents[2] / "assets/models/reef"
rng = random.Random(814)
rand = rng.uniform
verts, faces, colors = [], [], []


def point(p, rgb, light=1):
    verts.append(tuple(p))
    colors.append(tuple(min(1, c * light) for c in rgb) + (1,))
    return len(verts) - 1


def join(a, b):
    for i in range(len(a)):
        faces.append((a[i-1], a[i], b[i], b[i-1]))


def mound(center, radii, dark, cap, rough=.15, n=9, layers=5):
    # Uneven concentric shelves with a skewed crown and a darker underside.
    x, y, z = center
    rx, ry, rz = radii
    skew = rand(-.3, .3)
    for j in range(layers+1):
        t = j/layers
        h = 2*t-1
        r = max(.025, (1-h*h)**.38)
        ring = []
        for i in range(n):
            a = tau*i/n + j*.09
            k = r*rand(1-rough, 1+rough)
            pos = (x+rx*(k*cos(a)+skew*h), y+ry*k*sin(a), z+rz*(h+rand(-.09,.09)*r))
            ring.append(point(pos, cap if t+rand(-.12,.12) > .62 else dark, rand(.72,1.17)))
        if j:
            join(prev, ring)
        else:
            faces.append(tuple(reversed(ring)))
        prev = ring
    faces.append(tuple(ring))


def branch(p, q, r, end, c, tip):
    axis = (q-p).normalized()
    u = axis.cross(Vector((0,1,0))).normalized()
    v = axis.cross(u)
    rings = []
    for center, radius, color in [(p,r,c), (q,end,tip)]:
        rings.append([point(center+radius*(u*cos(i*tau/5)+v*sin(i*tau/5)),color) for i in range(5)])
    join(*rings)
    faces.append(tuple(rings[1]))


def fan(p, angle, length, radius, level, twist):
    a = angle+rand(-.14,.14)
    q = p+Vector((sin(a)*cos(twist),sin(a)*sin(twist)+rand(-.12,.12),cos(a)))*length
    color = (1,.085,.055) if level > 1 else (1,.19,.1)
    branch(p,q,radius,radius*.72,color,(1,.72,.38) if not level else color)
    if level:
        for side in [-1,1]:
            fan(q, a*.69+side*rand(.24,.68), length*rand(.69,.94), radius*.79, level-1, twist+rand(-.26,.26))


def save(name, radius, height):
    # Bake the pivot and dimensions into vertices so instances need only yaw and scale.
    z0 = min(v[2] for v in verts)
    z1 = max(v[2] for v in verts)
    k = radius/max((x*x+y*y)**.5 for x,y,z in verts)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([(x*k,y*k,height*((z-z0)/(z1-z0)-.5)) for x,y,z in verts],[],faces)
    mesh.update()
    attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for loop in mesh.loops:
        attr.data[loop.index].color = colors[loop.vertex_index]
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')), use_selection=True, export_colors=True, export_materials='NONE')
    verts.clear()
    colors.clear()
    faces.clear()


stone = (.095,.115,.155)
moss = (.26,.51,.17)
mound((0,0,.17),(.47,.4,.23),stone,moss)
mound((.1,.04,.4),(.37,.36,.27),stone,moss)
mound((.04,0,.59),(.47,.32,.12),stone,moss)
for i in range(8):
    a = i*2.4
    r = rand(.1,.23)
    mound((.42*cos(a),.38*sin(a),.15),(r,r,r),stone,moss,n=7,layers=4)
for i in range(5):
    mound((-.26,.08*i-.2,.36+.057*i),(.18,.12,.035),(.5,.13,.04),(1,.52,.07),n=8,layers=3)
# A small colony anchored on the shelf, with finger sponges at its foot.
for a in [-.9, -.24, .6]:
    fan(Vector((.18,.04,.63)),a,.13,.026,3,.75)
for i in range(12):
    a = i*2.4
    p = Vector((-.16+.14*cos(a),-.26+.09*sin(a),.15))
    branch(p,p+Vector((.04*cos(a),.04*sin(a),rand(.16,.35))),.036,.025,(.93,.24,.012),(1,.84,.15))
save('ledge',.56,1.06)

mound((0,0,.085),(.26,.21,.12),stone,moss)
for a,twist in [(-.83,0),(-.22,.12),(.56,-.12),(.74,1.4)]:
    fan(Vector((0,0,.12)),a,rand(.165,.22),.035,4,twist)
save('sea_fan',.43,.94)

mound((0,0,.09),(.36,.31,.16),stone,moss)
for i in range(19):
    a = i*2.4
    r = .07*i**.5
    h = rand(.15,.24)-r*.22
    mound((r*cos(a),r*sin(a),.18+h-r*.32),(h,h,h),(.018,.32,.32),(.12,1,.79),.2,8,5)
for i in range(11):
    a = i*2.4
    p = Vector((.25+.08*cos(a),.05+.09*sin(a),.18))
    branch(p,p+Vector((.04*cos(a),.04*sin(a),rand(.18,.34))),.031,.022,(.86,.19,.04),(1,.8,.16))
save('lagoon',.42,.59)

for i in range(15):
    a = i*2.4
    length = rand(.42,1)
    side = Vector((-sin(a),cos(a),0))
    radial = Vector((cos(a),sin(a),0))
    tint = rng.choice([(.08,.51,.21),(.37,.69,.08),(.04,.49,.36)])
    for j in range(9):
        t = j/8
        mid = radial*(.03+.21*t*t*(1.25-length)+.03*sin(t*7+i))+Vector((0,0,t*length))
        width = .003+.035*sin(t*3.14)**.6
        ring = [point(mid+side*width*s+radial*(.014 if s==0 else 0),tint,(.35+t)*(.78 if s else 1)) for s in [-1,0,1]]
        if j:
            for e in range(2):
                faces.append((prev[e],prev[e+1],ring[e+1],ring[e]))
        prev = ring
save('eelgrass',.21,.89)
