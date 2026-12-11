"""Builds FlexCam's anatomy figure (Resources/Anatomy/Anatomy.bin) from BodyParts3D (CC BY 4.0).

<bp3d dir> holds isa_element_parts.txt and obj/isa_BP3D_4.0_obj_99/ from
https://dbarchive.biosciencedbc.jp/en/bodyparts3d/download.html (isa_BP3D_4.0_obj_99.zip, unzipped).

    Blender -b --factory-startup -P scripts/build_anatomy.py -- <bp3d dir> <out dir> \
        [--preview] [--export Resources/Anatomy/Anatomy.bin] [--weights]

--preview renders the labeled figure, --weights renders it colored by bone, both into <out dir>.
"""
import bpy, bmesh, sys, os, math, struct, heapq
from collections import deque
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import intersect_point_line

args = sys.argv[sys.argv.index("--") + 1:]
BP, OUT = args[0], args[1]
PREVIEW = "--preview" in args
EXPORT = args[args.index("--export") + 1] if "--export" in args else None
OBJ = os.path.join(BP, "obj", "isa_BP3D_4.0_obj_99")
TARGET_FACES = 100000  # about 50k vertices; the file's 16-bit indices allow 65k

files = {}
with open(os.path.join(BP, "isa_element_parts.txt")) as f:
    next(f)
    for line in f:
        _, name, fj = line.rstrip("\n").split("\t")
        files.setdefault(name, []).append(fj)

# Groups match FlexCam's Muscle enum (raw values).
GROUPS = {
    "chest": ["clavicular part of {s} pectoralis major", "sternocostal part of {s} pectoralis major", "abdominal part of {s} pectoralis major"],
    "shoulders": ["clavicular part of {s} deltoid", "acromial part of {s} deltoid", "spinal part of {s} deltoid"],
    "biceps": ["long head of {s} biceps brachii", "short head of {s} biceps brachii", "{s} brachialis"],
    "triceps": ["long head of {s} triceps brachii", "lateral head of {s} triceps brachii", "medial head of {s} triceps brachii", "{s} anconeus"],
    "forearms": ["{s} brachioradialis", "{s} extensor carpi radialis longus", "{s} extensor carpi radialis brevis", "{s} extensor digitorum",
                 "{s} extensor carpi ulnaris", "{s} flexor carpi radialis", "{s} palmaris longus", "humeral head of {s} flexor carpi ulnaris",
                 "ulnar head of {s} flexor carpi ulnaris", "humeral head of {s} pronator teres", "{s} extensor digiti minimi",
                 "{s} abductor pollicis longus", "{s} flexor digitorum superficialis"],
    # Bodybuilding's traps are the upper fibers; the middle and lower ones count as upper back.
    "traps": ["descending part of {s} trapezius"],
    "upperBack": ["transverse part of {s} trapezius", "ascending part of {s} trapezius", "{s} infraspinatus muscle", "{s} teres major", "{s} teres minor", "{s} rhomboid major", "{s} rhomboid minor"],
    "obliques": ["{s} external oblique"],
    "serratus": ["{s} serratus anterior"],
    "glutes": ["{s} gluteus maximus", "{s} gluteus medius"],
    "quads": ["{s} rectus femoris", "{s} vastus lateralis", "{s} vastus medialis"],
    "hamstrings": ["long head of {s} biceps femoris", "short head of {s} biceps femoris", "{s} semitendinosus", "{s} semimembranosus"],
    "calves": ["lateral head of {s} gastrocnemius", "medial head of {s} gastrocnemius", "{s} soleus"],
    "other": ["{s} sternocleidomastoid", "{s} sartorius", "{s} tensor fasciae latae", "{s} adductor longus", "{s} adductor magnus",
              "{s} gracilis", "{s} tibialis anterior", "{s} fibularis longus", "{s} extensor digitorum longus", "{s} levator scapulae",
              "{s} splenius capitis", "{s} iliotibial tract", "{s} coracobrachialis"],
}
MUSCLE_ORDER = ["biceps", "triceps", "forearms", "shoulders", "chest", "lats", "traps", "upperBack",
                "abs", "obliques", "serratus", "glutes", "quads", "hamstrings", "calves"]
SKIN, TRUNKS, OTHER = 15, 16, 17

bpy.ops.wm.read_factory_settings(use_empty=True)


def load(fj):
    path = os.path.join(OBJ, fj + ".obj")
    if not os.path.exists(path):
        return None
    bpy.ops.wm.obj_import(filepath=path, forward_axis='Y', up_axis='Z')
    return bpy.context.selected_objects[0]


def load_named(name):
    return [o for o in (load(fj) for fj in files.get(name, [])) if o]


def world_verts(objs):
    return [o.matrix_world @ v.co for o in objs for v in o.data.vertices]


def centroid(points):
    return sum(points, Vector()) / len(points)


# --- Landmarks (BodyParts3D frame: mm, x = left, -y = front, z = up) ---
def bone(name):
    objs = load_named(name)
    pts = world_verts(objs)
    for o in objs:
        bpy.data.objects.remove(o)
    assert pts, name
    return pts


joints = {}
for side, key in (("right", "right"), ("left", "left")):
    humerus = bone(f"{side} humerus")
    top = max(p.z for p in humerus)
    bottom = min(p.z for p in humerus)
    joints[f"{key}Shoulder"] = centroid([p for p in humerus if p.z > top - 45])
    joints[f"{key}Elbow"] = centroid([p for p in humerus if p.z < bottom + 25])
    radius = bone(f"{side} radius") + bone(f"{side} ulna")
    rb = min(p.z for p in radius)
    joints[f"{key}Wrist"] = centroid([p for p in radius if p.z < rb + 15])
    joints[f"{key}HandTip"] = centroid(bone(f"distal phalanx of {side} middle finger"))
    femur = bone(f"{side} femur")
    ft = max(p.z for p in femur)
    cap = [p for p in femur if p.z > ft - 60]
    mid_x = sorted(abs(p.x) for p in cap)[len(cap) // 2]
    joints[f"{key}Hip"] = centroid([p for p in cap if abs(p.x) < mid_x])  # the head, not the trochanter
    fb = min(p.z for p in femur)
    tibia = bone(f"{side} tibia")
    tt, tb = max(p.z for p in tibia), min(p.z for p in tibia)
    joints[f"{key}Knee"] = (centroid([p for p in femur if p.z < fb + 25]) + centroid([p for p in tibia if p.z > tt - 25])) / 2
    joints[f"{key}Ankle"] = centroid([p for p in tibia if p.z < tb + 15])
    joints[f"{key}Toe"] = centroid(bone(f"distal phalanx of {side} second toe"))
for o in list(bpy.context.scene.objects):
    bpy.data.objects.remove(o)

skin = load("FJ2810")
skin_top = max(v.co.z for v in skin.data.vertices)
shoulder_mid = (joints["rightShoulder"] + joints["leftShoulder"]) / 2
hip_mid = (joints["rightHip"] + joints["leftHip"]) / 2
joints["neck"] = shoulder_mid
joints["headTop"] = Vector((shoulder_mid.x, shoulder_mid.y, skin_top))
torso_mm = (shoulder_mid - hip_mid).length
trunk_top = hip_mid.z + 35
trunk_bottom = hip_mid.z - 95
hip_half = abs(joints["rightHip"].x - joints["leftHip"].x) / 2 + 70


def leg_cut(x):
    """The briefs' lower hem, riding up the outer thigh."""
    return trunk_bottom - 30 + 75 * min(1, abs(x) / hip_half)


print("torso mm", torso_mm, {k: tuple(round(c) for c in v) for k, v in joints.items()})

# --- Muscle parts for labeling ---
parts = []  # (part name, group)
part_polys, part_verts, poly_part = [], [], []
for group, names in GROUPS.items():
    for template in names:
        for side in ("left", "right"):
            name = template.replace("{s}", side)
            for o in load_named(name):
                pid = len(parts)
                parts.append((name, group))
                base = len(part_verts)
                part_verts += [o.matrix_world @ v.co for v in o.data.vertices]
                for p in o.data.polygons:
                    part_polys.append([base + i for i in p.vertices])
                    poly_part.append(pid)
                bpy.data.objects.remove(o)
muscle_tree = BVHTree.FromPolygons(part_verts, part_polys)

# --- Skin: decimate, then label every vertex ---
bpy.context.view_layer.objects.active = skin
dec = skin.modifiers.new("dec", 'DECIMATE')
dec.ratio = TARGET_FACES / len(skin.data.polygons)
dec.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="dec")
bm = bmesh.new()
bm.from_mesh(skin.data)
# Closes the eye openings into smooth lids, like a mannequin's.
bmesh.ops.holes_fill(bm, edges=bm.edges, sides=80)
bmesh.ops.triangulate(bm, faces=bm.faces)
# The source mesh's winding isn't consistent; without this, bulges push inward in places.
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
# Cuts the skin twice along the trunks' hem, HEM_GAP apart: vertex colors blend only across that thin strip,
# so the edge is crisp and straight without splitting the mesh (which would tear the skin weights apart).
HEM_GAP = 1.5
slope = 75 / hip_half
for co, no, out, keep in (((0, 0, trunk_top), (0, 0, 1), 1, lambda v: True),
                          ((0, 0, trunk_bottom - 30), (slope, 0, 1), -1, lambda v: -hip_half - 10 < v.x < 10),
                          ((0, 0, trunk_bottom - 30), (-slope, 0, 1), -1, lambda v: -10 < v.x < hip_half + 10),
                          ((0, 0, trunk_bottom + 45), (0, 0, 1), -1, lambda v: abs(v.x) > hip_half - 10)):
    for offset in (0, out * HEM_GAP):
        faces = [f for f in bm.faces if all(abs(v.co.x) < hip_half + 45 and trunk_bottom - 60 < v.co.z < trunk_top + 30
                                            and keep(v.co) for v in f.verts)]
        edges = list({e for f in faces for e in f.edges})
        verts = list({v for f in faces for v in f.verts})
        bmesh.ops.bisect_plane(bm, geom=faces + edges + verts, plane_co=Vector(co) + Vector((0, 0, offset)), plane_no=Vector(no))
bmesh.ops.triangulate(bm, faces=bm.faces)
bm.verts.ensure_lookup_table()
bm.normal_update()
N = len(bm.verts)
assert N < 65536, N
print("skin verts", N, "faces", len(bm.faces))

neighbors = [[e.other_vert(v).index for e in v.link_edges] for v in bm.verts]
pos = [v.co.copy() for v in bm.verts]
nrm = [v.normal.copy() for v in bm.verts]

label = [-1] * N  # part id, or one of the synthetic ids below
synthetic = {}


def synth(name, group):
    if name not in synthetic:
        synthetic[name] = len(parts)
        parts.append((name, group))
    return synthetic[name]


chest_pts = [p for poly, pid in zip(part_polys, poly_part) if parts[pid][0].startswith("abdominal part") for p in poly]
abs_top = min(part_verts[i].z for i in chest_pts) + 25
scap_bottom = min(p.z for p in bone("right scapula"))
armpit_z = scap_bottom + 40  # the back of the armpit, where the lats reach the arm
waist_z = hip_mid.z + 95  # top of the hip bone

# Posing trunks press the groin flat: nothing in front of the thighs' front plane.
groin_band = [pos[i].y for i in range(N) if 70 < abs(pos[i].x) < 120 and trunk_bottom < pos[i].z < hip_mid.z and nrm[i].y < -0.5]
# Just in front of the pubic bone, well behind the thighs' front.
groin_plane = max(sorted(groin_band)[len(groin_band) // 2] - 12, hip_mid.y - 85)
hanging = []
for i in range(N):
    p = pos[i]
    if abs(p.x) < 80 and leg_cut(p.x) - 5 < p.z < hip_mid.z + 10 and p.y < groin_plane:
        pos[i] = Vector((p.x, groin_plane, p.z))
    elif abs(p.x) < 40 and trunk_bottom - 150 < p.z <= leg_cut(p.x) - 5 and p.y < hip_mid.y - 30:
        hanging.append(i)
# What hangs below the briefs relaxes into a smooth surface spanning its rim, like a mannequin's.
# Pushing it up into the briefs instead stretches long triangles down the inner thighs.
for _ in range(300):
    for i in hanging:
        pos[i] = sum((pos[j] for j in neighbors[i]), Vector()) / len(neighbors[i])
print("groin plane", groin_plane, "relaxed", len(hanging))


def tree_of(names):
    verts, polys = [], []
    for name in names:
        for o in load_named(name):
            base = len(verts)
            verts += [o.matrix_world @ v.co for v in o.data.vertices]
            polys += [[base + i for i in p.vertices] for p in o.data.polygons]
            bpy.data.objects.remove(o)
    assert polys, names
    return BVHTree.FromPolygons(verts, polys)


# Whether skin is an arm's or the trunk's goes by the nearest bone: the hanging arms touch the ribs.
ORDINALS = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth"]
SIDES = ("left", "right")
torso_bones = tree_of([f"{s} {o} rib" for s in SIDES for o in ORDINALS] + [f"{s} {b}" for s in SIDES for b in ("scapula", "hip bone")]
                      + [f"{o} thoracic vertebra" for o in ORDINALS] + [f"{o} lumbar vertebra" for o in ORDINALS[:5]]
                      + ["body of sternum", "manubrium"])
arm_bones = tree_of([f"{s} {b}" for s in SIDES for b in ("humerus", "radius", "ulna")])
on_arm = [arm_bones.find_nearest(pos[i])[3] < torso_bones.find_nearest(pos[i])[3] for i in range(N)]

TRAPEZIUS = {pid for pid, (name, _) in enumerate(parts) if "trapezius" in name}
ARM_GROUPS = {"biceps", "triceps", "forearms", "shoulders"}


def ramp(v, a, b):
    return min(1.0, max(0.0, (v - a) / (b - a)))


for i in range(N):
    p, n = pos[i], nrm[i]
    # The muscle right under the skin. On the back it lies up to 45 mm deep, so look inward along the normal.
    hit = muscle_tree.ray_cast(p + n * 8, -n, 70)
    if hit[0] is None:
        hit = muscle_tree.find_nearest(p, 30)
    if hit[0] is not None:
        label[i] = poly_part[hit[2]]

    g = parts[label[i]][1] if label[i] >= 0 else None
    if g in ARM_GROUPS or g == "chest" or label[i] in TRAPEZIUS or not trunk_top < p.z < armpit_z + 20:
        continue
    if on_arm[i]:
        continue
    ax, side = abs(p.x), ("right" if p.x < 0 else "left")
    if ax < 65 + 20 * ramp(p.z, trunk_top, abs_top) and p.z < abs_top + 60 and n.y < -0.2:
        # Rectus abdominis isn't in BodyParts3D: rebuild it as a six-pack of bands, over the oblique's
        # aponeurosis that is what lies under the belly's skin. It reaches up to the chest's lower edge.
        band = max(0, min(3, int((abs_top - p.z) / ((abs_top - trunk_top) / 4))))
        label[i] = synth(f"abs {band} {side}", "abs")
    elif (ax > 30 and n.y > -0.1 - 0.35 * ramp(p.z, abs_top - 80, armpit_z)
          and waist_z + 140 * (1 - ramp(ax, 40, 150)) < p.z < scap_bottom - 35 + 75 * ramp(ax, 40, 140)):
        # Nor is latissimus dorsi: a V from the armpits down to the waist that wraps around the flanks.
        label[i] = synth(f"lats {side}", "lats")
    elif ax > 100 and abs_top - 70 < p.z < armpit_z and n.y < -0.3:
        # Serratus shows on the ribs' side below the chest, in front of the lats; the oblique starts under it.
        label[i] = synth(f"serratus {side}", "serratus")

# Hands are skin; only the forearm's muscles count as forearms.
for side in SIDES:
    elbow, wrist, tip = joints[f"{side}Elbow"], joints[f"{side}Wrist"], joints[f"{side}HandTip"]
    for i in range(N):
        if label[i] >= 0 and parts[label[i]][1] == "forearms":
            _, t = intersect_point_line(pos[i], elbow, wrist)
            if t > 0.97 and (pos[i] - wrist).length < (tip - wrist).length + 40:
                label[i] = -1

# Majority filter smooths the ragged edges between parts.
for _ in range(6):
    new = label[:]
    for i in range(N):
        counts = {}
        for j in neighbors[i] + [i]:
            counts[label[j]] = counts.get(label[j], 0) + 1
        best = max(counts.items(), key=lambda kv: kv[1])
        if best[1] >= 3:
            new[i] = best[0]
    label = new

# The colored regions' outlines get a wider smoothing, so they read as clean shapes: each vertex takes the
# group most common around it, then borrows a part of that group from its neighbors.
SKIN_COL, OTHER_COL = len(MUSCLE_ORDER), len(MUSCLE_ORDER) + 1


def column(l):
    if l < 0:
        return SKIN_COL
    g = parts[l][1]
    return OTHER_COL if g == "other" else MUSCLE_ORDER.index(g)


deg = max(len(nb) for nb in neighbors) + 1
ring = np.array([nb + [i] * (deg - len(nb)) for i, nb in enumerate(neighbors)])
share = np.eye(OTHER_COL + 1, dtype=np.float32)[[column(l) for l in label]]
for _ in range(10):
    share = share[ring].mean(axis=1)
smooth = share.argmax(axis=1).tolist()
settled = [column(label[i]) == smooth[i] for i in range(N)]
queue = deque(i for i in range(N) if settled[i])
while queue:
    i = queue.popleft()
    for j in neighbors[i]:
        if not settled[j] and smooth[j] == smooth[i]:
            label[j] = label[i]
            settled[j] = True
            queue.append(j)
print("unsettled after smoothing", settled.count(False))

# The trunks go on last, along the hem the skin was cut on.
trunks = synth("trunks", "trunks")
for i in range(N):
    p = pos[i]
    if leg_cut(p.x) - 0.1 < p.z < trunk_top + 0.1 and abs(p.x) < hip_half + 40:
        label[i] = trunks

group_of = []
for i in range(N):
    if label[i] == -1:
        group_of.append(SKIN)
    else:
        g = parts[label[i]][1]
        group_of.append(TRUNKS if g == "trunks" else OTHER if g == "other" else MUSCLE_ORDER.index(g))

# --- Muscle definition: distance to the nearest region edge, along the surface ---
INF = 1e9
dist = [INF] * N
heap = []
for i in range(N):
    if any(label[j] != label[i] for j in neighbors[i]):
        dist[i] = 0
        heap.append((0.0, i))
heapq.heapify(heap)
while heap:
    d, i = heapq.heappop(heap)
    if d > dist[i]:
        continue
    for j in neighbors[i]:
        if label[j] != label[i]:
            continue
        nd = d + (pos[i] - pos[j]).length
        if nd < dist[j]:
            dist[j] = nd
            heapq.heappush(heap, (nd, j))
max_in_part = {}
for i in range(N):
    if dist[i] < INF:
        max_in_part[label[i]] = max(max_in_part.get(label[i], 0), dist[i])

shade = [1.0] * N
for i in range(N):
    g = group_of[i]
    if g == SKIN:
        continue
    if g == TRUNKS:
        pos[i] = pos[i] + nrm[i] * 2.5
        continue
    d = min(dist[i], 60)
    reach = max(10.0, 0.75 * max_in_part.get(label[i], 10))
    t = min(1.0, d / reach)
    bulge = (7.0 if g != OTHER else 3.5) * t * (2 - t) - 1.2
    pos[i] = pos[i] + nrm[i] * bulge
    shade[i] = 1 - 0.38 * max(0.0, 1 - d / 7.0)

for i, v in enumerate(bm.verts):
    v.co = pos[i]
# Irons out the decimated skin's noise; the muscles' bulges are broader and survive.
for _ in range(3):
    bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
bm.normal_update()
bm.to_mesh(skin.data)
skin.data.update()

# --- Convert to FlexCam's figure frame: torso lengths, origin between the shoulders, y up, z front ---
def to_figure(p):
    q = p - shoulder_mid
    return Vector((q.x, q.z, -q.y)) / torso_mm


fig_pos = [to_figure(v.co) for v in bm.verts]
fig_nrm = [Vector((v.normal.x, v.normal.z, -v.normal.y)) for v in bm.verts]
fig_joints = {k: to_figure(v) for k, v in joints.items()}

if PREVIEW:
    flexed = {MUSCLE_ORDER.index(m) for m in ("biceps", "shoulders", "chest", "abs", "quads")}
    mesh = bpy.data.meshes.new("preview")
    mesh.from_pydata([(p.x, -p.z, p.y) for p in fig_pos], [], [[v.index for v in f.verts] for f in bm.faces])
    mesh.shade_smooth()
    attr = mesh.color_attributes.new("c", 'FLOAT_COLOR', 'POINT')
    for i in range(N):
        g = group_of[i]
        base = (0.88, 0.22, 0.17) if g in flexed else (0.13, 0.13, 0.15) if g == TRUNKS else (0.74, 0.74, 0.76) if g != SKIN else (0.7, 0.7, 0.72)
        attr.data[i].color = (*[c * shade[i] for c in base], 1)
    obj = bpy.data.objects.new("preview", mesh)
    bpy.context.scene.collection.objects.link(obj)
    skin.hide_render = True
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'VERTEX'
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 700, 1100
    scene.world = bpy.data.worlds.new("w")
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = 'ORTHO'
    cam_data.ortho_scale = 3.9
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    for name, angle in (("front", 20), ("back", 200), ("side", 270)):
        a = math.radians(angle)
        # The preview mesh is in Blender's z-up space with the figure's front toward -y.
        cam.location = (6 * math.sin(a), -6 * math.cos(a), -1.05)
        cam.rotation_euler = (math.pi / 2, 0, a)
        scene.render.filepath = os.path.join(OUT, f"anatomy-{name}.png")
        bpy.ops.render.render(write_still=True)

if EXPORT:
    # Bones for skinning, rigged with Blender's automatic (bone heat) weights.
    BONES = [("torso", "hipMid", "neck", None), ("head", "neck", "headTop", "torso")]
    for side in ("right", "left"):
        BONES += [(f"{side}UpperArm", f"{side}Shoulder", f"{side}Elbow", "torso"),
                  (f"{side}Forearm", f"{side}Elbow", f"{side}Wrist", f"{side}UpperArm"),
                  (f"{side}Hand", f"{side}Wrist", f"{side}HandTip", f"{side}Forearm"),
                  (f"{side}Thigh", f"{side}Hip", f"{side}Knee", "torso"),
                  (f"{side}Shin", f"{side}Knee", f"{side}Ankle", f"{side}Thigh"),
                  (f"{side}Foot", f"{side}Ankle", f"{side}Toe", f"{side}Shin")]
    fig_joints["hipMid"] = (fig_joints["rightHip"] + fig_joints["leftHip"]) / 2

    # Skin weights from distances along the surface, so an arm hanging by the ribs doesn't drag them along.
    # Each bone claims the skin around the middle of its segment; joints blend between neighbors' claims.
    from mathutils.geometry import intersect_point_line
    LIMB_GROUPS = {"biceps", "triceps", "forearms", "quads", "hamstrings", "calves"}
    TORSO_GROUPS = {"chest", "lats", "traps", "upperBack", "abs", "obliques", "serratus"}
    limb_bones = {i for i, b in enumerate(BONES) if b[0] not in ("torso", "head")}
    arm_bone_ids = {i for i, b in enumerate(BONES) if b[0].endswith(("UpperArm", "Forearm", "Hand"))}
    leg_bones = limb_bones - arm_bone_ids

    def segment(b):
        return fig_joints[BONES[b][1]], fig_joints[BONES[b][2]]

    # How far from its bone a limb's skin reaches, in torso lengths; skin farther out isn't that limb's,
    # however close the bone is (a hanging forearm runs right past the flank).
    REACH = {"UpperArm": 0.12, "Forearm": 0.1, "Hand": 0.1, "Thigh": 0.22, "Shin": 0.14, "Foot": 0.12}

    def reach(b):
        name = BONES[b][0]
        return next((r for k, r in REACH.items() if name.endswith(k)), None)

    seeds = [[] for _ in BONES]
    nearest_bone = []
    torso, head = 0, 1
    for i, p in enumerate(fig_pos):
        d, t = [], []
        for b in range(len(BONES)):
            a, c = segment(b)
            _, tb = intersect_point_line(p, a, c)
            tb = min(1, max(0, tb))
            d.append((p - (a + (c - a) * tb)).length)
            t.append(tb)
        best = min(range(len(BONES)), key=lambda b: d[b])
        nearest_bone.append(best)
        g = parts[label[i]][1] if label[i] >= 0 else None
        # The deltoid rides with the arm, right up to the shoulder's top.
        lo = 0.0 if g == "shoulders" else 0.12 if BONES[best][0].endswith("UpperArm") else 0.3
        # Skin by the ribs stays with the trunk even where a hanging arm is closer: dragged along, the flank
        # stretches into a cape once the arm goes up.
        arm_ok = best not in arm_bone_ids or on_arm[i] or g == "shoulders"
        if best in limb_bones and arm_ok and d[best] < reach(best) + (0.04 if g == "shoulders" else 0) and lo <= t[best] <= 0.7 and g not in TORSO_GROUPS:
            seeds[best].append(i)
        elif best == head and d[head] < 0.3 and t[head] >= 0.45:
            seeds[head].append(i)
        elif (0.05 <= t[torso] <= 0.95 and g not in LIMB_GROUPS and not on_arm[i]
              and all(d[b] - reach(b) > 0.02 for b in leg_bones)):
            seeds[torso].append(i)

    edge_len = [[(fig_pos[i] - fig_pos[j]).length for j in neighbors[i]] for i in range(N)]
    geo = []
    for b in range(len(BONES)):
        d = [1e9] * N
        heap = [(0.0, i) for i in seeds[b]]
        for _, i in heap:
            d[i] = 0.0
        heapq.heapify(heap)
        while heap:
            dist_i, i = heapq.heappop(heap)
            if dist_i > d[i]:
                continue
            for j, l in zip(neighbors[i], edge_len[i]):
                nd = dist_i + l
                if nd < d[j]:
                    d[j] = nd
                    heapq.heappush(heap, (nd, j))
        geo.append(d)
        print("bone", BONES[b][0], "seeds", len(seeds[b]))

    SPREAD = 0.08  # about 40 mm of blending where two bones' claims meet
    influences = []
    for i in range(N):
        # Relative to the closest claim, so skin far from every seed still follows its nearest bone along the
        # surface, never one that's merely close through the air (a hanging hand next to the hip).
        closest = min(geo[b][i] for b in range(len(BONES)))
        if closest >= 1e9:
            ws = [(1.0, nearest_bone[i])]
        else:
            ws = sorted(((math.exp(-((geo[b][i] - closest) / SPREAD) ** 2), b) for b in range(len(BONES))), reverse=True)[:4]
            ws = [(w, b) for w, b in ws if w > 0.01]
        total = sum(w for w, _ in ws)
        ws = [(w / total, b) for w, b in ws] + [(0.0, 0)] * (4 - len(ws))
        influences.append(ws)

    if "--weights" in args:
        palette = [(0.6, 0.6, 0.6), (0.9, 0.9, 0.3), (0.9, 0.2, 0.2), (0.2, 0.8, 0.2), (0.2, 0.3, 0.9), (0.9, 0.5, 0.1), (0.6, 0.2, 0.8), (0.1, 0.8, 0.8)]
        mesh = bpy.data.meshes.new("weights")
        mesh.from_pydata([(p.x, -p.z, p.y) for p in fig_pos], [], [[v.index for v in f.verts] for f in bm.faces])
        mesh.shade_smooth()
        attr = mesh.color_attributes.new("c", 'FLOAT_COLOR', 'POINT')
        for i, ws in enumerate(influences):
            c = [0.0, 0.0, 0.0]
            for w, b in ws:
                k = palette[(b if b < 2 else 2 + (b - 2) % 6)]
                c = [c[n] + w * k[n] for n in range(3)]
            attr.data[i].color = (*c, 1)
        wobj = bpy.data.objects.new("weights", mesh)
        bpy.context.scene.collection.objects.link(wobj)
        skin.hide_render = True
        scene = bpy.context.scene
        scene.render.engine = 'BLENDER_WORKBENCH'
        scene.display.shading.light = 'STUDIO'
        scene.display.shading.color_type = 'VERTEX'
        scene.render.resolution_x, scene.render.resolution_y = 700, 1100
        scene.world = bpy.data.worlds.new("w")
        cam_data = bpy.data.cameras.new("cam")
        cam_data.type = 'ORTHO'
        cam_data.ortho_scale = 3.9
        cam = bpy.data.objects.new("cam", cam_data)
        scene.collection.objects.link(cam)
        scene.camera = cam
        for name, angle in (("front", 0), ("side", 270)):
            a = math.radians(angle)
            cam.location = (6 * math.sin(a), -6 * math.cos(a), -1.05)
            cam.rotation_euler = (math.pi / 2, 0, a)
            scene.render.filepath = os.path.join(OUT, f"weights-{name}.png")
            bpy.ops.render.render(write_still=True)

    with open(EXPORT, "wb") as f:
        f.write(b"FCAN")
        f.write(struct.pack("<I", 1))
        names = list(fig_joints.keys())
        f.write(struct.pack("<I", len(names)))
        for k in names:
            raw = k.encode()
            f.write(struct.pack("<B", len(raw)) + raw + struct.pack("<3f", *fig_joints[k]))
        f.write(struct.pack("<I", len(BONES)))
        for name, head, tail, parent in BONES:
            for s in (name, head, tail, parent or ""):
                raw = s.encode()
                f.write(struct.pack("<B", len(raw)) + raw)
        f.write(struct.pack("<I", N))
        for p in fig_pos:
            f.write(struct.pack("<3f", *p))
        for n in fig_nrm:
            f.write(struct.pack("<3f", *n))
        f.write(bytes(group_of))
        f.write(bytes(int(round(s * 255)) for s in shade))
        for ws in influences:
            f.write(bytes(b for _, b in ws))
        for ws in influences:
            f.write(bytes(int(round(w * 255)) for w, _ in ws))
        faces = [[v.index for v in face.verts] for face in bm.faces]
        f.write(struct.pack("<I", len(faces)))
        for tri in faces:
            f.write(struct.pack("<3H", *tri))
    print("exported", EXPORT, os.path.getsize(EXPORT))
print("DONE")
