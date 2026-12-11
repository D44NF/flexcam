# Anatomy figure

`Anatomy.bin` is the 3D figure FlexCam shows for each pose, with the muscles the pose flexes in red.

## Source and license

Built from **BodyParts3D, © The Database Center for Life Science licensed under CC Attribution 4.0 International**
([license](https://creativecommons.org/licenses/by/4.0/), [download](https://dbarchive.biosciencedbc.jp/en/bodyparts3d/download.html)).
`Anatomy.bin` is an adapted work and is licensed under CC BY 4.0 as well.

## Changes from the original

- Uses the skin mesh (FJ2810), reduced to about 106,000 triangles, with the eye openings closed.
- Each skin vertex is labeled with the BodyParts3D muscle right under it. Rectus abdominis and latissimus
  dorsi aren't in BodyParts3D, so those regions, and the visible part of serratus anterior, are drawn by
  position instead. The trapezius's upper fibers count as traps, its middle and lower ones as upper back.
- Muscles are raised slightly and the grooves between them darkened, and the figure wears posing trunks.
- Rescaled to torso lengths, with a skeleton and skin weights added so the figure can take every pose.

## Rebuilding

Download and unzip `isa_BP3D_4.0_obj_99.zip` and `isa_element_parts.txt`, then run Blender:

```sh
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P scripts/build_anatomy.py -- \
    <bodyparts3d dir> <preview dir> --preview --export Resources/Anatomy/Anatomy.bin
```
