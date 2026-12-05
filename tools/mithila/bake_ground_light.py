"""Bake sunlight and contact occlusion from the set geometry onto the walking surface."""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image


SIZE = 1024
SPAN = 48.0
SUN_CAST = (.491, -.755)


def project_surfaces(scene, slope, leaves, low_only=False):
    """Project opaque triangles and the cutout foliage, retaining gaps between leaves."""
    result = np.zeros((SIZE, SIZE), np.uint8)
    for zone, materials in scene.zones.items():
        if zone.endswith('-colonly') or zone in ('MarbleCourt', 'Riverbank', 'River', 'DistantHillPainting'):
            continue
        for material, (points, _, coords, _) in materials.items():
            if material in ('horizon','herbs') or (low_only and material == 'leaves'):
                continue
            vertices = np.asarray(points, dtype=np.float32).reshape(-1, 3, 3)
            uv = np.asarray(coords, np.float32).reshape(-1, 3, 2)
            height = vertices[:, :, 1]
            keep = height.max(axis=1) > .09
            if low_only:
                keep &= height.min(axis=1) < 1.10
            vertices, uv, height = vertices[keep], uv[keep], height[keep]
            triangles = (vertices[:, :, [0, 2]] + height[:, :, None] * slope) * (SIZE / SPAN) + SIZE * .5
            for tri, tex in zip(triangles, uv):
                corners = np.rint(tri).astype(np.int32)
                if material != 'leaves':
                    cv2.fillConvexPoly(result, corners, 255)
                    continue
                x, y, w, h = cv2.boundingRect(corners)
                x0, y0 = max(0, x), max(0, y)
                x1, y1 = min(SIZE, x + w), min(SIZE, y + h)
                if x0 >= x1 or y0 >= y1:
                    continue
                local = (tri - (x0, y0)).astype(np.float32)
                src = (tex * (leaves.shape[1] - 1, leaves.shape[0] - 1)).astype(np.float32)
                transform = cv2.getAffineTransform(src, local)
                shadow = cv2.warpAffine(leaves, transform, (x1 - x0, y1 - y0))
                mask = np.zeros(shadow.shape, np.uint8)
                cv2.fillConvexPoly(mask, np.rint(local).astype(np.int32), 255)
                region = result[y0:y1, x0:x1]
                np.maximum(region, np.minimum(mask, shadow), out=region)
    return result


def height_map(scene, slope, leaves, size=768, span=65.0):
    """Height nearest the sun at each sample of an orthographic view of the actual set."""
    heights = np.full((size, size), -50., dtype=np.float32)
    scale = size / span
    for zone, materials in scene.zones.items():
        if zone.endswith('-colonly') or zone in ('MarbleCourt', 'Riverbank', 'River', 'DistantHillPainting'):
            continue
        for material, (points, _, coords, _) in materials.items():
            if material in ('herbs', 'horizon', 'water'):
                continue
            tris = np.asarray(points, dtype=np.float32).reshape(-1,3,3)
            tex = np.asarray(coords, dtype=np.float32).reshape(-1,3,2)
            y = tris[:,:,1]
            xy = (tris[:,:,[0,2]] + y[:,:,None]*slope)*scale + size*.5
            mins = np.maximum(0, np.floor(xy.min(axis=1)).astype(int))
            maxes = np.minimum(size-1, np.ceil(xy.max(axis=1)).astype(int))
            for pts, uv, z, lo, hi in zip(xy,tex,y,mins,maxes):
                x0,y0=lo; x1,y1=hi
                if x0>x1 or y0>y1: continue
                v=pts[1]-pts[0]; w=pts[2]-pts[0]
                area=v[0]*w[1]-v[1]*w[0]
                if abs(area)<.02: continue
                x=np.arange(x0,x1+1)-pts[0,0]
                row=np.arange(y0,y1+1)[:,None]-pts[0,1]
                b=(w[1]*x-w[0]*row)/area
                c=(v[0]*row-v[1]*x)/area
                inside=(b>=-.001)&(c>=-.001)&(b+c<=1.001)
                if material=='leaves':
                    u=uv[0,0]+b*(uv[1,0]-uv[0,0])+c*(uv[2,0]-uv[0,0])
                    vt=uv[0,1]+b*(uv[1,1]-uv[0,1])+c*(uv[2,1]-uv[0,1])
                    inside &= leaves[np.clip((vt*(leaves.shape[0]-1)).astype(int),0,leaves.shape[0]-1),
                                     np.clip((u*(leaves.shape[1]-1)).astype(int),0,leaves.shape[1]-1)]>128
                region=heights[y0:y1+1,x0:x1+1]
                np.maximum(region,np.where(inside,z[0]+b*(z[1]-z[0])+c*(z[2]-z[0]),-50.),out=region)
    return heights


def vertex_light(scene, artwork):
    """Bake arcade shade and sky visibility into existing vertex colours, adding no draw passes."""
    size=768; span=65.
    leaves=np.asarray(Image.open(artwork/'mango.webp').getchannel('A').resize((160,160)))
    views=[]
    for slope in (SUN_CAST,(.03,-.07)):
        views.append((np.asarray(slope),height_map(scene,np.asarray(slope),leaves,size,span)))
    for zone, materials in scene.zones.items():
        if zone.endswith('-colonly') or zone in ('MarbleCourt','Riverbank','River','DistantHillPainting'): continue
        for material, (positions,normals,_,colors) in materials.items():
            if material in ('leaves','herbs','banner','horizon','water'): continue
            p=np.asarray(positions); n=np.asarray(normals)
            offsets=p+n*.05
            shade=[]
            for i,(slope,depth) in enumerate(views):
                coords=(offsets[:,[0,2]]+offsets[:,1,None]*slope)*(size/span)+size*.5
                amount=np.zeros(len(coords),dtype=float)
                for dx,dy in [(0,0),(-1.2,-.6),(.6,-1.2),(1.2,.6),(-.6,1.2)]:
                    tex=np.rint(coords+np.array([dx,dy])*(2.4 if i else 1.)).astype(int)
                    depths=depth[np.clip(tex[:,1],0,size-1),np.clip(tex[:,0],0,size-1)]
                    amount+=np.clip((depths-offsets[:,1]-.11)/.22,0.,1.)*.2
                shade.append(amount)
            direct=shade[0][:,None]; ambient=shade[1][:,None]
            tint=(1.-direct*np.array([.34,.26,.18]))*(1.-ambient*np.array([.13,.14,.14]))
            baked=np.asarray(colors,dtype=float)
            baked[:,:3]*=tint
            colors[:]=baked.tolist()


def bake(scene, output: Path):
    leaves = np.asarray(Image.open(output.parent / 'mango.webp').getchannel('A').resize((256, 256)))
    leaves = np.uint8(leaves > 100) * 255
    sun = project_surfaces(scene, SUN_CAST, leaves)
    # A warm stone colonnade produces a compact contact shadow even on its sunlit side.
    near = np.zeros(sun.shape, np.float32)
    for direction in ((.23, .14), (-.31, .19), (.04, -.28)):
        near += project_surfaces(scene, direction, leaves, low_only=True) / 3.
    sun = cv2.GaussianBlur(sun, (0, 0), 1.25)
    shade = cv2.GaussianBlur(near, (0, 0), 3.2)
    light = np.empty((SIZE, SIZE, 3), np.uint8)
    light[:, :, 0] = sun
    light[:, :, 1] = shade.astype(np.uint8)
    light[:, :, 2] = 0
    Image.fromarray(light).save(output, lossless=True, method=6)
