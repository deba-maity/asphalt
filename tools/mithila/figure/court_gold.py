"""Model Sita's gold lotus drops and the bridal tikka and pearl chain.

Read the original wedding and garden bodies from ae03f63. Their disconnected
gold pieces are grouped by seam in export order. The small gold nath now
belongs to the animated face, so no part of it is attached to the skull.
"""
import sys
from pathlib import Path

from scipy.interpolate import CubicSpline
from study import (np, PIVOT, Source, copy_scene, reader, save, unit)
from drape_scan import connected
from scan import Skinned
from sita_dress import Layer, tube_grid, petal


def strip(layer, groups, ranges):
    # Work on complete islands. None of the earring links are re-skinned.
    reject = np.zeros(len(groups), dtype=bool)
    for a, b in ranges:
        reject |= (groups>=a) & (groups<=b)
    tri = layer.faces[0].reshape(-1, 3)
    assert np.all(reject[tri].sum(1)%3 == 0)
    remap = np.cumsum(~reject)-1
    layer.faces[0] = remap[tri[~reject[tri[:,0]]]].ravel()
    for arrays in layer.data.values():
        arrays[0] = arrays[0][~reject]
    layer.count = (~reject).sum()


def filament(layer, path, radius, head, sides=6):
    # Parallel transport along a slender, round gold wire.
    direction = unit(np.gradient(path,axis=0))
    across = np.empty_like(direction)
    axis = np.eye(3)[np.argmin(abs(direction[0]))]
    for i, t in enumerate(direction):
        axis = unit(axis-np.dot(axis,t)*t)
        across[i] = axis
    other = np.cross(direction,across)
    i, _, a, b, faces = tube_grid(len(path),sides)
    n = a*across[i]+b*other[i]
    p = PIVOT+.001*(path[i]+n*radius)
    count = len(p)
    layer.add({'POSITION':p,'NORMAL':n,
               'TEXCOORD_0':np.tile([.5,0.],(count,1)),
               'JOINTS_0':np.tile([head,0,0,0],(count,1)),
               'WEIGHTS_0':np.tile([1.,0.,0.,0.],(count,1)),
               'COLOR_0':np.tile([.76,.65,.29,1.],(count,1))},faces)


def lotus_drops(work, mesh, groups):
    """Leave the centre part bare in daylight, with gold lotus pearl drops."""
    # Retain each ear post, ring, pivot and golden cap. The two small
    # moving links already share their endpoint with the cap.
    strip(work, groups, [(1,11), (15,28), (30,40), (44,57),
                         (161,285), (648,697), (876,898)])
    # Ivory jasmine tucked behind the ears, including the large blossoms.
    uv = work.data['TEXCOORD_0'][0]
    uv[uv[:,1] < -5.5,1] = -4.

    def centre(island):
        return mesh.mesh.p[groups == island].mean(0)

    # A lathed nacre bead with two shared poles. Its north pole tucks
    # inside the gold cap and both follow the existing earring joint.
    rows, cols = 10, 16
    y, a = np.mgrid[1:rows,:cols].reshape(2,-1)
    theta, phi = y*np.pi/rows, a*(2.*np.pi/cols)
    shell = np.column_stack((np.cos(phi)*np.sin(theta), np.cos(theta),
                             np.sin(phi)*np.sin(theta)))
    shell = np.vstack(([0.,1.,0.], shell, [0.,-1.,0.]))
    i = np.arange(1,len(shell)-1).reshape(-1,cols)
    j = np.roll(i,-1,axis=1)
    north = np.stack((i[0]*0, j[0], i[0]),1)
    bands = np.stack((i[:-1], j[:-1], i[1:], j[:-1], j[1:], i[1:]), -1)
    south = np.stack((i[-1], j[-1], i[-1]*0+len(shell)-1),1)
    faces = np.vstack((north,bands.reshape(-1,3),south))

    for first in (0, 29):
        # Follow the different mounting angles of the two studs.
        stud = np.flatnonzero(groups == first)[0]
        n = unit(centre(first+2)-centre(first))
        across = unit(np.cross([0.,1.,0.],n))
        up = np.cross(n,across)
        point = centre(first+2)-up*.00121
        for angle in (-1.23, 1.23, -.69, .69, 0.):
            axis = np.sin(angle)*across+np.cos(angle)*up
            pos = point+.00338*axis+.00101*np.cos(angle)*n
            petal(work, mesh, stud, pos, axis, n, [4.86,2.08,1.91])
            petal(work, mesh, stud, pos+n*.0016, axis, n, [3.25,.65,.79])
        petal(work, mesh, stud, point+n*.0014, across, n, [4.42,1.79,1.53])

        pin = np.flatnonzero(groups == first+14)[0]
        assert mesh.names[mesh.joints[pin,0]] == ('BellL' if first==0 else 'BellR')
        origin = centre(first+14)-up*.00583
        size = np.array([.00458,.00531,.00458])
        work.add({'POSITION':origin+shell*size, 'NORMAL':unit(shell/size),
                  'TEXCOORD_0':np.tile([.5,-3.],(len(shell),1)),
                  'COLOR_0':np.tile([.88,.62,.24,1.],(len(shell),1)),
                  'JOINTS_0':np.tile(mesh.joints[pin],(len(shell),1)),
                  'WEIGHTS_0':np.tile(mesh.weights[pin],(len(shell),1))}, faces)
    work.finish()


def fit(out, bride):
    mesh = Skinned(reader(out),'Jewellery')
    work = Layer(out,'Jewellery')
    groups = connected(mesh.mesh)
    assert groups.max() == (913 if bride else 898)
    if not bride:
        lotus_drops(work, mesh, groups)
        return

    # Preserve the bridal veil's separate row of leaf settings.
    strip(work,groups,[(58,101),(256,321),(330,397),(406,437),(704,814)])
    head = mesh.names.index('Head')
    pin = np.flatnonzero((mesh.joints[:,0]==head)&(mesh.weights[:,0]>.9999))[0]
    gold, ruby, pearl = 0, 2, 3
    scale = 1.096

    def setting(pos, axis, outward, size, colour=gold):
        petal(work, mesh, pin, PIVOT+.001*pos, axis, outward, np.array(size), colour)

    # Arc across the parting and down over each temple. The two panels of
    # hair are deliberately asymmetric where they cross the ear.
    for side in (-1.,1.):
        z = ([91.,92.,93.,93.6,92.,90.,87.,84.,81.,79.,73.,61.,45.,27.] if side<0.
             else [91.,92.,93.,93.6,92.,90.,89.,91.,88.,84.,74.,61.,45.,27.])
        x = np.array([0.,8.,16.,24.,32.,40.,46.,52.,59.,65.,72.,80.,84.,83.])
        y = 153.2-31.4*(x/77.)**1.5
        line = np.column_stack((side*x,y,z))
        length = np.r_[0.,np.linalg.norm(np.diff(line,axis=0),axis=1).cumsum()]
        curve = CubicSpline(length,line)
        filament(work,curve(np.linspace(0.,length[-1],43)),.724*scale,head)
        for i,d in enumerate(np.arange(5.5, length[-1]-7., 5.47)):
            direct = unit(curve(d,1))
            pos = curve(d)
            n = unit(pos-[0.,127.,26.])
            sideway = unit(np.cross(direct,n))*side
            setting(pos,direct,n,scale*np.array([3.34,2.46,1.39]))
            stone = ruby if i%5==3 else pearl
            setting(pos+n*.91,direct,n,scale*np.array([2.13,1.51,1.23]),stone)
            setting(pos+sideway*1.95,direct,n,[1.18,1.05,.96])

    # The spine follows the valley between the two swept sections of hair.
    centers = np.array([[0.,136.,107.8],[0.,140.,105.1],[0.,145.,100.1],
                        [0.,149.,96.],[0.,153.,92.],[0.,162.,84.],[0.,173.,72.],
                        [0.,182.,56.],[0.,190.,36.],[0.,195.,14.],[0.,196.,-2.]])
    length = np.r_[0.,np.linalg.norm(np.diff(centers,axis=0),axis=1).cumsum()]
    curve = CubicSpline(length,centers)
    filament(work,curve(np.linspace(0.,length[-1],49)),.72*scale,head)
    for i,d in enumerate(np.arange(16.,length[-1],4.42)):
        direction = unit(curve(d,1))
        n = unit(np.cross(np.array([1.,0.,0.]),direction))
        setting(curve(d),direction,n,[2.56,1.51,.99])
        if i%2==0:
            setting(curve(d)+n*.62,direction,n,[1.41,.99,.74],pearl)

    # The pendant tips down with the forehead. A cabochon inside a raised
    # bezel and a single pearl leave a clear gap above the vermilion mark.
    o = np.array([0.,140.,106.4])
    up = unit(np.array([0.,1.,-.79]))
    n = unit(np.array([0.,.79,1.]))
    right = np.array([1.,0.,0.])
    for i in range(10):
        phi = i*np.pi/5.
        axis = np.cos(phi)*up+np.sin(phi)*right
        pos = o+scale*(axis*6.44+n*.4)
        setting(pos,axis,n,scale*np.array([2.62,2.23,1.36]))
        setting(pos+n*.94,axis,n,scale*np.array([1.38,1.21,.94]),pearl)
    setting(o+n*.85,up,n,scale*np.array([6.88,5.74,2.84]))
    setting(o+n*2.48,up,n,scale*np.array([5.63,4.12,2.48]), ruby)
    setting(o+up*12.7+n*.58,up,n,scale*np.array([3.95,3.71,2.07]))
    setting(o+up*12.7+n*1.92,up,n,scale*np.array([2.38,2.29,1.36]),pearl)
    setting(o-up*9.62*scale+n*.93,up,n,[1.94,1.57,1.3])
    setting(o-up*11.57*scale+n*2.15,up,n,[2.1,1.73,1.66],pearl)
    work.finish()


def assemble(src, dest):
    if src.resolve() == dest.resolve():
        raise ValueError('Use separate source and output directories')
    dest.mkdir(exist_ok=True,parents=True)
    for body in ['bride','videha']:
        name = 'promise-'+body+'.glb'
        out = copy_scene(Source(src/name))
        fit(out,body=='bride')
        save(out,dest/name)


if __name__=='__main__':
    assemble(*map(Path, sys.argv[1:]))
