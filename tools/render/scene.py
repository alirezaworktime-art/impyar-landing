# impyar sales site: photoreal implant sequence (Blender / Cycles), built fully in code
import bpy, bmesh, math, sys, os, random
from mathutils import Vector, Euler

A = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
OUT = A[0] if len(A) > 0 else '/home/claude/ws/r3d/out'
N = int(A[1]) if len(A) > 1 else 72
FRAMES = [int(x) for x in A[2].split(',')] if len(A) > 2 and A[2] != 'all' else list(range(N))
SAMPLES = int(A[3]) if len(A) > 3 else 40
RX, RY = (int(A[4]), int(A[5])) if len(A) > 5 else (720, 810)
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
C = bpy.context
random.seed(7)

def clamp(x): return 0.0 if x < 0 else 1.0 if x > 1 else x
def seg(p, a, b): return clamp((p - a) / (b - a))
def ease(t): return 4 * t * t * t if t < .5 else 1 - pow(-2 * t + 2, 3) / 2
def smooth(a, b, x): t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t)

def new_obj(name, bm, smooth_shade=True):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); S.collection.objects.link(ob)
    if smooth_shade:
        for p in me.polygons: p.use_smooth = True
    return ob

def principled(name):
    m = bpy.data.materials.new(name); m.use_nodes = True
    return m, m.node_tree, m.node_tree.nodes['Principled BSDF']

def setp(b, **kw):
    for k, v in kw.items():
        b.inputs[k.replace('_', ' ')].default_value = v

# ---------------- materials ----------------
def mat_tooth(name, enamel, root):
    m, nt, b = principled(name)
    tc = nt.nodes.new('ShaderNodeTexCoord'); sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Object'], sep.inputs[0])
    ramp = nt.nodes.new('ShaderNodeMapRange'); ramp.inputs['From Min'].default_value = 0.10; ramp.inputs['From Max'].default_value = 0.30
    nt.links.new(sep.outputs['Z'], ramp.inputs['Value'])
    mix = nt.nodes.new('ShaderNodeMixRGB'); mix.inputs[1].default_value = (*root, 1); mix.inputs[2].default_value = (*enamel, 1)
    nt.links.new(ramp.outputs[0], mix.inputs[0]); nt.links.new(mix.outputs[0], b.inputs['Base Color'])
    rr = nt.nodes.new('ShaderNodeMapRange'); rr.inputs['To Min'].default_value = 0.55; rr.inputs['To Max'].default_value = 0.16
    nt.links.new(ramp.outputs[0], rr.inputs['Value']); nt.links.new(rr.outputs[0], b.inputs['Roughness'])
    setp(b, Subsurface_Weight=0.25, Subsurface_Scale=0.04, IOR=1.62, Coat_Weight=0.25, Coat_Roughness=0.1)
    b.inputs['Subsurface Radius'].default_value = (1.0, 0.8, 0.6)
    # very fine surface texture
    noi = nt.nodes.new('ShaderNodeTexNoise'); noi.inputs['Scale'].default_value = 26; noi.inputs['Detail'].default_value = 3
    nt.links.new(tc.outputs['Object'], noi.inputs['Vector'])
    bump = nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = 0.035; bump.inputs['Distance'].default_value = 0.02
    nt.links.new(noi.outputs['Fac'], bump.inputs['Height']); nt.links.new(bump.outputs[0], b.inputs['Normal'])
    return m

def mat_gum():
    m, nt, b = principled('gum')
    setp(b, Base_Color=(0.74, 0.22, 0.24, 1), Roughness=0.32, Subsurface_Weight=0.6, Subsurface_Scale=0.07, Coat_Weight=0.5, Coat_Roughness=0.12, IOR=1.4)
    b.inputs['Subsurface Radius'].default_value = (1.0, 0.35, 0.25)
    tc = nt.nodes.new('ShaderNodeTexCoord')
    noi = nt.nodes.new('ShaderNodeTexNoise'); noi.inputs['Scale'].default_value = 38; noi.inputs['Detail'].default_value = 4
    nt.links.new(tc.outputs['Object'], noi.inputs['Vector'])
    bump = nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = 0.10; bump.inputs['Distance'].default_value = 0.02
    nt.links.new(noi.outputs['Fac'], bump.inputs['Height']); nt.links.new(bump.outputs[0], b.inputs['Normal'])
    return m

def mat_bone():
    m, nt, b = principled('bone')
    tc = nt.nodes.new('ShaderNodeTexCoord')
    vor = nt.nodes.new('ShaderNodeTexVoronoi'); vor.feature = 'DISTANCE_TO_EDGE'; vor.inputs['Scale'].default_value = 8.5
    # warp so the cells look organic
    noi = nt.nodes.new('ShaderNodeTexNoise'); noi.inputs['Scale'].default_value = 3.0; noi.inputs['Detail'].default_value = 2
    nt.links.new(tc.outputs['Object'], noi.inputs['Vector'])
    add = nt.nodes.new('ShaderNodeMixRGB'); add.blend_type = 'ADD'; add.inputs[0].default_value = 0.7
    nt.links.new(tc.outputs['Object'], add.inputs[1]); nt.links.new(noi.outputs['Color'], add.inputs[2])
    nt.links.new(add.outputs[0], vor.inputs['Vector'])
    pore = nt.nodes.new('ShaderNodeMapRange'); pore.inputs['From Min'].default_value = 0.10; pore.inputs['From Max'].default_value = 0.20
    nt.links.new(vor.outputs['Distance'], pore.inputs['Value'])          # 0 = trabecula wall ... 1 = pore centre
    sep = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Object'], sep.inputs[0])
    cort = nt.nodes.new('ShaderNodeMapRange'); cort.inputs['From Min'].default_value = -0.42; cort.inputs['From Max'].default_value = -0.22
    nt.links.new(sep.outputs['Z'], cort.inputs['Value'])                 # 1 = dense cortical layer near the crest
    inv = nt.nodes.new('ShaderNodeMath'); inv.operation = 'SUBTRACT'; inv.inputs[0].default_value = 1.0
    nt.links.new(cort.outputs[0], inv.inputs[1])
    pm = nt.nodes.new('ShaderNodeMath'); pm.operation = 'MULTIPLY'
    nt.links.new(pore.outputs[0], pm.inputs[0]); nt.links.new(inv.outputs[0], pm.inputs[1])
    col = nt.nodes.new('ShaderNodeMixRGB'); col.inputs[1].default_value = (0.78, 0.64, 0.42, 1); col.inputs[2].default_value = (0.30, 0.10, 0.07, 1)
    nt.links.new(pm.outputs[0], col.inputs[0]); nt.links.new(col.outputs[0], b.inputs['Base Color'])
    bump = nt.nodes.new('ShaderNodeBump'); bump.invert = True; bump.inputs['Strength'].default_value = 0.9; bump.inputs['Distance'].default_value = 0.06
    nt.links.new(pm.outputs[0], bump.inputs['Height']); nt.links.new(bump.outputs[0], b.inputs['Normal'])
    setp(b, Roughness=0.7, Subsurface_Weight=0.0)
    return m

def mat_ti(name, rough, tint=(0.62, 0.64, 0.66)):
    m, nt, b = principled(name)
    setp(b, Base_Color=(*tint, 1), Metallic=1.0, Roughness=rough)
    if rough > 0.3:   # blasted, slightly grainy surface on the threaded body
        tc = nt.nodes.new('ShaderNodeTexCoord'); noi = nt.nodes.new('ShaderNodeTexNoise'); noi.inputs['Scale'].default_value = 160
        nt.links.new(tc.outputs['Object'], noi.inputs['Vector'])
        bump = nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = 0.12; bump.inputs['Distance'].default_value = 0.005
        nt.links.new(noi.outputs['Fac'], bump.inputs['Height']); nt.links.new(bump.outputs[0], b.inputs['Normal'])
    return m

def mat_holo():
    m = bpy.data.materials.new('holo'); m.use_nodes = True; nt = m.node_tree
    for n in list(nt.nodes): nt.nodes.remove(n)
    out = nt.nodes.new('ShaderNodeOutputMaterial'); tr = nt.nodes.new('ShaderNodeBsdfTransparent'); em = nt.nodes.new('ShaderNodeEmission')
    em.inputs['Color'].default_value = (0.10, 0.95, 0.80, 1); em.inputs['Strength'].default_value = 2.2
    lw = nt.nodes.new('ShaderNodeLayerWeight'); lw.inputs['Blend'].default_value = 0.22
    val = nt.nodes.new('ShaderNodeValue'); val.name = 'amount'; val.outputs[0].default_value = 0
    mul = nt.nodes.new('ShaderNodeMath'); mul.operation = 'MULTIPLY'
    adda = nt.nodes.new('ShaderNodeMath'); adda.operation = 'ADD'; adda.inputs[1].default_value = 0.10
    nt.links.new(lw.outputs['Facing'], adda.inputs[0]); nt.links.new(adda.outputs[0], mul.inputs[0]); nt.links.new(val.outputs[0], mul.inputs[1])
    mix = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(mul.outputs[0], mix.inputs[0]); nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs['Surface'])
    return m

# ---------------- geometry ----------------
def add_ball(bm, c, r, sx=1, sy=1, sz=1, seg_=24):
    res = bmesh.ops.create_uvsphere(bm, u_segments=seg_, v_segments=seg_ // 2, radius=r)
    for v in res['verts']:
        v.co = Vector((v.co.x * sx + c[0], v.co.y * sy + c[1], v.co.z * sz + c[2]))

def add_cone(bm, p0, p1, r0, r1, segs=20, rings=10):
    # tapered tube from p0 (radius r0) to p1 (radius r1) with a rounded tip
    p0 = Vector(p0); p1 = Vector(p1); ax = (p1 - p0); L = ax.length; ax.normalize()
    side = ax.orthogonal().normalized(); up = ax.cross(side)
    prev = None
    for i in range(rings + 1):
        t = i / rings; r = r0 + (r1 - r0) * t
        if t > 0.85: r *= math.sqrt(max(0.0, 1 - ((t - 0.85) / 0.15) ** 2)) * 0.999 + 0.001
        ring = [bm.verts.new(p0 + ax * (L * t) + (side * math.cos(a) + up * math.sin(a)) * r) for a in [2 * math.pi * k / segs for k in range(segs)]]
        if prev:
            for k in range(segs): bm.faces.new((prev[k], prev[(k + 1) % segs], ring[(k + 1) % segs], ring[k]))
        else:
            bm.faces.new(list(reversed(ring)))
        prev = ring
    bm.faces.new(prev)

def crown_bm(bm, a=0.50, b=0.47, z0=0.16, z1=0.98):
    # molar crown: rounded box, narrower at the neck, four cusps and a cross-shaped groove on top
    n0 = len(bm.verts)
    res = bmesh.ops.create_cube(bm, size=2.0)
    bmesh.ops.subdivide_edges(bm, edges=list({e for v in res['verts'] for e in v.link_edges}), cuts=20, use_grid_fill=True)
    bm.verts.ensure_lookup_table()
    verts = bm.verts[n0:]
    n = 3.4
    for v in verts:
        d = v.co.normalized()
        k = (abs(d.x) ** n + abs(d.y) ** n + abs(d.z) ** n) ** (-1 / n)
        X, Y, Z = d.x * k, d.y * k, d.z * k                   # superellipsoid in [-1,1]
        h = (Z + 1) / 2                                         # 0 neck .. 1 top
        taper = 0.74 + 0.26 * smooth(0.0, 0.55, h)
        belly = 1 + 0.06 * math.sin(math.pi * clamp(h / 0.9))
        x = X * a * taper * belly; y = Y * b * taper * belly
        top = smooth(0.55, 1.0, h)
        cusp = sum(math.exp(-(((X - sx * 0.52) ** 2) + ((Y - sy * 0.50) ** 2)) / 0.10) for sx in (-1, 1) for sy in (-1, 1))
        groove = math.exp(-(X / 0.16) ** 2) * (1 - 0.3 * Y * Y) + math.exp(-(Y / 0.16) ** 2) * (1 - 0.3 * X * X)
        z = z0 + (z1 - z0) * h + top * (0.085 * cusp - 0.075 * groove)
        v.co = Vector((x, y, z))

def make_tooth(name, x, mat, rot=0.0, sc=1.0):
    bm = bmesh.new()
    crown_bm(bm)
    add_ball(bm, (0, 0, 0.10), 0.36, 1.05, 0.98, 0.80)                     # neck / trunk
    add_cone(bm, (-0.20, 0, 0.10), (-0.30, 0.02, -1.36), 0.24, 0.07)       # two roots
    add_cone(bm, (0.20, 0, 0.10), (0.33, -0.02, -1.30), 0.24, 0.07)
    ob = new_obj(name, bm)
    rm = ob.modifiers.new('rm', 'REMESH'); rm.mode = 'VOXEL'; rm.voxel_size = 0.022; rm.use_smooth_shade = True
    sm = ob.modifiers.new('sm', 'SMOOTH'); sm.factor = 0.8; sm.iterations = 6
    ob.data.materials.append(mat)
    ob.location = (x, 0, 0); ob.rotation_euler = (0, 0, rot); ob.scale = (sc, sc, sc)
    return ob

def make_crown(name, mat):
    bm = bmesh.new(); crown_bm(bm, z0=0.20, z1=1.00)
    ob = new_obj(name, bm)
    ss = ob.modifiers.new('ss', 'SUBSURF'); ss.levels = 1; ss.render_levels = 1
    ob.data.materials.append(mat)
    return ob

def lathe(name, prof, mat, segs=64):
    # prof: list of (radius, z) from bottom to top
    bm = bmesh.new(); prev = None
    for r, z in prof:
        ring = [bm.verts.new((r * math.cos(2 * math.pi * k / segs), r * math.sin(2 * math.pi * k / segs), z)) for k in range(segs)]
        if prev:
            for k in range(segs): bm.faces.new((prev[k], prev[(k + 1) % segs], ring[(k + 1) % segs], ring[k]))
        else: bm.faces.new(list(reversed(ring)))
        prev = ring
    bm.faces.new(prev)
    ob = new_obj(name, bm); ob.data.materials.append(mat)
    e = ob.modifiers.new('es', 'EDGE_SPLIT'); e.split_angle = math.radians(50)
    return ob

def make_fixture(mat_body, mat_collar, L=1.16, r_top=0.215, r_apex=0.13, pitch=0.105, depth=0.035):
    segs, rings = 96, 420
    bm = bmesh.new(); prev = None
    for i in range(rings + 1):
        t = i / rings; z = -L * t                                # 0 platform .. -L apex
        core = r_top + (r_apex - r_top) * smooth(0.25, 1.0, t)
        if t > 0.955: core *= math.sqrt(max(0.0, 1 - ((t - 0.955) / 0.045) ** 2)) * 0.98 + 0.02
        thr_on = smooth(0.085, 0.13, t) * (1 - smooth(0.93, 0.97, t))
        ring = []
        for k in range(segs):
            a = 2 * math.pi * k / segs
            ph = ((-z) / pitch + k / segs) % 1.0
            prof = max(0.0, 1 - abs(ph - 0.5) / 0.30)             # sharp V thread
            r = core + depth * (prof ** 0.8) * thr_on
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        if prev:
            for k in range(segs): bm.faces.new((ring[k], ring[(k + 1) % segs], prev[(k + 1) % segs], prev[k]))
        else: bm.faces.new(ring)
        prev = ring
    bm.faces.new(list(reversed(prev)))
    body = new_obj('fixture', bm); body.data.materials.append(mat_body)
    # internal connection: dark hex socket seen from above
    sock = lathe('socket', [(0.10, -0.16), (0.10, 0.001), (0.0001, 0.001)], mat_collar, segs=6); sock.parent = body
    return body

# ---------------- scene ----------------
M_tooth = mat_tooth('tooth', (0.84, 0.79, 0.66), (0.70, 0.57, 0.36))
M_crown = mat_tooth('crown', (0.90, 0.88, 0.80), (0.90, 0.88, 0.80))
M_gum, M_bone = mat_gum(), mat_bone()
M_ti_body, M_ti_pol = mat_ti('ti_body', 0.46), mat_ti('ti_pol', 0.16, (0.70, 0.71, 0.73))
M_holo = mat_holo()

PITCH = 1.13
teeth_x = [-3 * PITCH, -2 * PITCH, -PITCH, PITCH, 2 * PITCH, 3 * PITCH]
for i, x in enumerate(teeth_x):
    make_tooth('tooth%d' % i, x, M_tooth, rot=random.uniform(-0.10, 0.10), sc=random.uniform(0.96, 1.03))

# bone block (cut face at y = 0)
bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
for v in bm.verts: v.co = Vector((v.co.x * 9.0, v.co.y * 1.5 + 0.75, v.co.z * 3.4 - 1.70 - 0.02))
bone = new_obj('bone', bm, smooth_shade=False); bone.data.materials.append(M_bone)

# gum: slab above the bone, raised into papillae between neighbouring teeth
def gum_h(x, y):
    h = 0.31
    mids = [(teeth_x[i] + teeth_x[i + 1]) / 2 for i in (0, 1, 3, 4)] + [-PITCH / 2 - 0.02, PITCH / 2 + 0.02]
    for mx in mids: h += 0.10 * math.exp(-((x - mx) ** 2) / 0.022)
    h -= 0.05 * math.exp(-(x ** 2) / 0.10)                      # healed ridge at the gap sits a little lower
    return h * (1 - 0.25 * smooth(1.0, 1.5, y))
bm = bmesh.new(); nx, ny = 360, 30; grid = []
for j in range(ny + 1):
    row = []
    for i in range(nx + 1):
        x = -4.5 + 9.0 * i / nx; y = 1.5 * j / ny
        row.append(bm.verts.new((x, y, gum_h(x, y))))
    grid.append(row)
for j in range(ny):
    for i in range(nx): bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
ext = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:])
for v in [g for g in ext['geom'] if isinstance(g, bmesh.types.BMVert)]: v.co.z = -0.04
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
gum = new_obj('gum', bm); gum.data.materials.append(M_gum)

# drill site: one cutter removes material from bone and gum
cutter = lathe('cutter', [(0.0001, -1.0), (0.205, -1.0), (0.215, -0.06), (0.235, 0.0), (0.235, 1.0), (0.0001, 1.0)], M_bone, segs=40)
cutter.hide_render = True; cutter.display_type = 'WIRE'
for ob in (bone, gum):
    md = ob.modifiers.new('cut', 'BOOLEAN'); md.operation = 'DIFFERENCE'; md.object = cutter
    try: md.solver = 'EXACT'
    except Exception: pass

fixture = make_fixture(M_ti_body, M_ti_pol)
cap = lathe('cap', [(0.0001, -0.02), (0.205, -0.02), (0.215, 0.05), (0.265, 0.22), (0.27, 0.30), (0.25, 0.345), (0.20, 0.37), (0.0001, 0.375)], M_ti_pol)
abut = lathe('abut', [(0.0001, -0.02), (0.205, -0.02), (0.215, 0.04), (0.275, 0.20), (0.275, 0.25), (0.215, 0.29), (0.165, 0.70), (0.145, 0.735), (0.0001, 0.74)], M_ti_pol)
crown = make_crown('crown', M_crown)
holo = make_crown('holo', M_holo); holo.visible_shadow = False

# lights: soft key, cool rim, low fill, plus softboxes that only metal reflects
def area(name, loc, target, size, energy, color=(1, 1, 1), sy=None):
    L = bpy.data.lights.new(name, 'AREA'); L.energy = energy; L.color = color; L.size = size
    if sy: L.shape = 'RECTANGLE'; L.size_y = sy
    ob = bpy.data.objects.new(name, L); S.collection.objects.link(ob); ob.location = loc
    ob.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return ob
area('key', (-3.6, -5.2, 4.6), (0, 0, 0.1), 3.2, 420, (1.0, 0.97, 0.93))
area('fill', (4.8, -4.6, 0.6), (0, 0, -0.3), 5.0, 70, (0.80, 0.90, 1.0))
area('rim', (2.6, 3.6, 3.4), (0, 0, 0.4), 3.0, 520, (0.45, 0.95, 0.88))
area('low', (0, -5.0, -3.2), (0, 0, -0.8), 5.0, 45, (0.75, 0.85, 1.0))
area('strip', (-1.2, -3.2, 1.2), (0, 0, 0.3), 0.35, 60, (1, 1, 1), sy=3.2)

W = bpy.data.worlds.new('w'); W.use_nodes = True; S.world = W
W.node_tree.nodes['Background'].inputs['Color'].default_value = (0.006, 0.016, 0.036, 1)
W.node_tree.nodes['Background'].inputs['Strength'].default_value = 1.0

cam_d = bpy.data.cameras.new('cam'); cam = bpy.data.objects.new('cam', cam_d); S.collection.objects.link(cam); S.camera = cam
cam_d.lens = 58; cam_d.sensor_fit = 'VERTICAL'; cam_d.sensor_height = 36
cam_d.dof.use_dof = True; cam_d.dof.aperture_fstop = 5.6
focus = bpy.data.objects.new('focus', None); S.collection.objects.link(focus); cam_d.dof.focus_object = focus

S.render.engine = 'CYCLES'; S.cycles.device = 'CPU'
S.cycles.samples = SAMPLES; S.cycles.use_adaptive_sampling = True; S.cycles.adaptive_threshold = 0.03
S.cycles.use_denoising = True
S.cycles.max_bounces = 6; S.cycles.diffuse_bounces = 2; S.cycles.glossy_bounces = 3; S.cycles.transparent_max_bounces = 6; S.cycles.transmission_bounces = 2
S.cycles.caustics_reflective = False; S.cycles.caustics_refractive = False
S.render.resolution_x = RX; S.render.resolution_y = RY; S.render.resolution_percentage = 100
S.render.film_transparent = True
S.render.image_settings.file_format = 'PNG'; S.render.image_settings.color_mode = 'RGBA'; S.render.image_settings.compression = 30
S.view_settings.view_transform = 'AgX'; S.view_settings.look = 'AgX - Medium High Contrast'; S.view_settings.exposure = -0.25
S.render.threads_mode = 'AUTO'; S.render.use_persistent_data = True

HIGH = 3.3    # parts wait this far above the site, outside the picture

def pose(p):
    # p in 0..1 follows the scroll; the same breakpoints are used by the page script
    # camera: slow arc around the site with a gentle push-in while the fixture goes in
    az = math.radians(-13 + 26 * p)
    R = 8.6 - 0.9 * smooth(0.28, 0.50, p) + 0.5 * smooth(0.80, 1.0, p)
    el = 1.7 + 0.5 * smooth(0.80, 1.0, p)
    tgt = Vector((0, 0.05, -0.16 + 0.22 * smooth(0.6, 1.0, p)))
    cam.location = Vector((R * math.sin(az), -R * math.cos(az), el)) + Vector((0, 0, tgt.z))
    cam.rotation_euler = (tgt - cam.location).to_track_quat('-Z', 'Y').to_euler()
    focus.location = (0, -0.15, 0.1)

    # 1) planned tooth (hologram)
    M_holo.node_tree.nodes['amount'].outputs[0].default_value = seg(p, 0.10, 0.16) * (1 - seg(p, 0.29, 0.335))
    holo.hide_render = not (0.10 < p < 0.335)

    # 2) drill site opens, fixture screws in
    d = ease(seg(p, 0.30, 0.365))
    cutter.location = (0, 0, 1.2 * (1 - d) - 0.17 * d)        # cutter bottom: +0.2 (nothing cut) -> -1.17
    for ob in (bone, gum): ob.modifiers['cut'].show_render = d > 0.001
    fd = ease(seg(p, 0.345, 0.485))
    fixture.hide_render = p < 0.335
    fixture.location = (0, 0, -0.02 + (1 - fd) * HIGH)
    fixture.rotation_euler = (0, 0, -fd * 2 * math.pi * 3.0)

    # 3) healing cap on, later off again
    cd = ease(seg(p, 0.52, 0.60)); cu = ease(seg(p, 0.655, 0.705))
    cap.hide_render = not (0.515 < p < 0.705)
    cap.location = (0, 0, (1 - cd) * HIGH + cu * HIGH)

    # 4) abutment
    ad = ease(seg(p, 0.70, 0.79))
    abut.hide_render = p < 0.695
    abut.location = (0, 0, (1 - ad) * HIGH)
    abut.rotation_euler = (0, 0, (1 - ad) * 2.5)

    # 5) crown
    kd = ease(seg(p, 0.83, 0.935))
    crown.hide_render = p < 0.825
    crown.location = (0, 0, (1 - kd) * HIGH)
    holo.location = (0, 0, 0)

for i in FRAMES:
    p = i / (N - 1)
    pose(p)
    S.render.filepath = os.path.join(OUT, 'f%03d.png' % i)
    bpy.ops.render.render(write_still=True)
    print('FRAME', i, 'p=%.3f' % p, flush=True)
