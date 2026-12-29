"""Sample skin and moving props directly from a cast study GLB.

Sole heights are world millimetres, measured on skin before any sandals.
Other measurements are rig millimetres or degrees. A negative dish clearance indicates skin
through the idealised metal or leaf surface. Gemstones, filigree and leaf
edges still require inspection in the viewport. No artistic scores here.
"""
import argparse
import json
from pathlib import Path
import numpy as np
from deformation import blend, models, pose, rotate, xyz, norm
from posecheck import Body, angle


def string_gap(triangles,ray):
    """Minimum pad clearance in mm against the 2 mm radius serving.

    Input is in nock space. Measure the closest point on the skin, not
    just the nearest vertex. Treat both cords as straight with a circular
    section. Include the thicker serving beyond its end for a conservative
    estimate on the little finger.
    """
    axis = ray/np.linalg.norm(ray)
    # Each of Rama's three hooked pads stays on its own side of the nock.
    # Exclude the web at the base of a finger from the opposite half-line.
    q = triangles[(triangles@axis).min(1)>0.]
    if not len(q):
        return np.inf
    plane = q-(q@axis)[:,:,None]*axis
    end = np.roll(plane,-1,axis=1)
    sides = np.cross(plane,end)@axis
    if ((sides>0.).all(1)|(sides<0.).all(1)).any():
        return -2.
    segment = end-plane
    t = -(plane*segment).sum(2)/np.maximum(1.e-16,(segment*segment).sum(2))
    foot = plane+t.clip(0.,1.)[:,:,None]*segment
    return 1000.*np.sqrt((foot*foot).sum(2).min())-2.


class Probe:
    def __init__(self, path):
        self.name = path.stem
        self.body = b = Body(path)
        from clipcheck import sandals
        self.pads = sandals(b)
        m = b.model
        if self.name in ('Kaikeyi','Kausalya','Mandodari','Shurpanakha','TrijataLanka'):
            from palm_rest import Resting
            self.resting = Resting(m)
        self.channels = {}
        for c in m.j['animations'][0]['channels']:
            target = c['target']
            key = m.j['nodes'][target['node']]['name'],target['path']
            sampler = m.j['animations'][0]['samplers'][c['sampler']]
            self.channels[key] = (m.arr(sampler['input']).ravel(),m.arr(sampler['output']))
        self.props = {node['name']:node for node in m.j['nodes'] if 'name' in node}
        from battle import FIGHTERS, SHAFTS
        from village import VILLAGE,PLANTED
        self.armoured = self.name in FIGHTERS or self.name in VILLAGE
        self.fighter = self.name in FIGHTERS and self.name!='ThirdClaimant'
        self.plant = SHAFTS.get(self.name) or PLANTED.get(self.name)
        self.buckler = None
        if self.fighter and 'Shield handle' in self.props:
            node = self.props['Shield handle']
            radius = .27 if 'Grip Shield' in self.props else .217
            axes = np.stack([rotate(np.asarray(node['rotation']),e) for e in xyz],axis=1)
            self.buckler = radius,axes
        self.parcel_key = next((k for k in ('Fabric','Silk','Bundle') if 'Held '+k in self.props),None)
        if self.parcel_key:
            from parcel import Parcel
            self.parcel = Parcel(m,self.parcel_key)
        # pose() includes the rig's translation but intentionally omits the
        # wrapper scale for joint-local measurements. Apply that scale only
        # to the distance above its origin when measuring ground contact.
        wrapper = self.props.get('KnightRig',{})
        self.scale_y = wrapper.get('scale',[1.,1.,1.])[1]
        self.origin_y = wrapper.get('translation',[0.,0.,0.])[1]
        a = b.prim['attributes']
        joints = m.arr(a['JOINTS_0'])
        weights = m.arr(a['WEIGHTS_0'])
        x,y,z = b.points.T
        elbows = np.zeros(len(x),dtype=bool)
        for side in 'rl':
            pivot = b.bind[b.names.index('lowerarm_'+side),0,3]
            elbows |= (abs(x-pivot)<.104)&(y>1.31)
        hands = (abs(x)>.58)&(y>1.3)
        feet = (y<.178)
        scan_caps = self.name in VILLAGE or self.name in ('Rama','Lakshmana')
        shoulders = (abs(x)>.143)&(abs(x)<.368)&(y>1.299) if scan_caps else np.zeros_like(elbows)
        idx = np.flatnonzero(hands|elbows|feet|shoulders)
        self.vertices = b.points[idx]
        self.feet = feet[idx]
        self.joints = joints[idx]
        self.weights = weights[idx]
        self.digits = {}
        names = self.joints[np.arange(len(idx)),self.weights.argmax(1)]
        for side in 'rl':
            for digit in ('thumb','index','middle','ring','pinky'):
                keys = [i for i,k in enumerate(b.names) if k.startswith(digit+'_') and k.endswith('_'+side)]
                self.digits[digit,side] = np.flatnonzero(np.isin(names,keys))
        faces = m.arr(b.prim['indices']).reshape(-1,3)
        if self.name=='Rama':
            draw = (x<-.605)&(y>1.31)
            tri = np.searchsorted(idx,faces[draw[faces].all(1)])
            self.hooks = {d:tri[np.isin(tri,self.digits[d,'r']).sum(1)>=2]
                          for d in ('index','middle','ring','pinky')}
        self.faces = np.searchsorted(idx,faces[elbows[faces].all(1)])
        before = self.area(self.vertices)
        self.ref = before
        self.ref_area = np.maximum(1.e-10,np.linalg.norm(before,axis=1))
        # Keep wrist, palm and fingertip counts separate from the elbow.
        # A near-contact of the fingertips can disguise a collapsed thumb.
        self.zones = {}
        if shoulders.any():
            triangles = np.searchsorted(idx,faces[shoulders[faces].all(1)])
            ref = self.area(self.vertices,triangles)
            self.zones['shoulder'] = (triangles,ref,np.linalg.norm(ref,axis=1))
        for sign,side in [(1,'l'),(-1,'r')]:
            pivot = b.bind[b.names.index('hand_'+side),0,3]
            d = sign*(self.vertices[:,0]-pivot)
            block = np.searchsorted(idx,faces[hands[faces].all(1)])
            for label,lo,hi in [('wrist',-.057,.022),('palm',.022,.076),('fingers',.076,.24)]:
                x = d[block].mean(1)
                triangles = block[(x>lo)&(x<=hi)]
                ref = self.area(self.vertices,triangles)
                self.zones[label+'_'+side] = (triangles,ref,np.linalg.norm(ref,axis=1))
        self.hands = ((np.abs(self.vertices[:,0])>.69)&(self.vertices[:,1]>1.32))
        trunk = [i for i,k in enumerate(b.names) if k in ('root','pelvis','spine_01','spine_02','spine_03')]
        stray = np.isin(self.joints[self.hands],trunk)*self.weights[self.hands]
        self.stray = stray.sum(1).max(initial=0.)
        if 'Bowstring' in self.props:
            self.arrow_in_hand = any(node.get('name')=='hand_lFitting' and
                                    m.nameid('The arrow') in node.get('children',[]) for node in m.j['nodes'])
            prim = m.j['meshes'][self.props['Bowstring']['mesh']]['primitives'][0]
            self.cord = m.arr(prim['attributes']['POSITION']).reshape(3,9,3).mean(1)
            self.morph = m.arr(prim['targets'][0]['POSITION']).reshape(3,9,3).mean(1)

    def area(self,p,faces=None):
        a,b,c = p[self.faces if faces is None else faces].transpose(1,0,2)
        return np.cross(b-a,c-a)

    def track(self,t,node,key):
        times,values = self.channels[node,key]
        j = np.searchsorted(times,t)
        if j==0 or j==len(times):
            return values[0 if not j else -1]
        frac = (t-times[j-1])/(times[j]-times[j-1])
        if key=='rotation':
            return blend(values[j-1],values[j],frac)
        return (1.-frac)*values[j-1]+frac*values[j]

    def relative(self,p,t,node):
        shift = self.track(t,node,'translation')
        basis = self.track(t,node,'rotation')
        return 1000*(p-shift)@np.stack([rotate(basis,axis) for axis in xyz],axis=1)

    def offering(self,p,t,result):
        forest = self.name=='SitaForest'
        node = 'Sal leaf bowl' if forest else ('Five lights' if self.name=='SitaQueen' else 'Lotus')
        x,y,z = self.relative(p,t,node).T
        r = np.hypot(x,z)
        if forest:
            lower = np.interp(r,[1.,44.,66.,78.,87.],[-4.,-3.,0.,3.,13.])
            upper = np.interp(r,[1.,54.,72.,83.,87.],[.1,4.,11.,15.,13.])
        else:
            lower = -3.43+18.*(r/88.)**2.4
            upper = lower+1.6
        for (k,side),ids in self.digits.items():
            gap = y-upper if k=='thumb' else lower-y
            near = ids[r[ids]<= (87. if forest else 88.)]
            result[side+'_'+k+'_gap'] = gap[near].min(initial=100.)
            if self.name=='Sita' and k=='thumb':
                # The circular bead on the lip rises above the plate.
                result[side+'_rim_gap'] = (np.hypot(r[ids]-88.1,y[ids]-15.42)-1.94).min()

    def grip(self,p,t,result,transform,joints):
        bow = hasattr(self,'cord')
        hand = 'hand_l' if bow else 'hand_r'
        b = self.body
        orient = transform[b.names.index(hand),:,:3]
        sword = next((self.props[key] for key in ('The watch','Grip Sword','Grip Shield','Grip Lance','Royal sceptre','Grip Colossus','Grip Staff','Grip Axe','Divine sign','Grip Reins','Grip Oarsman') if key in self.props),None)
        if self.fighter:
            # An older shield shared its node name with the sword. Identify
            # the right hand by parent even when checking an archived GLB.
            nodes = b.model.j['nodes']
            socket = self.props['hand_rFitting']
            sword = next(nodes[i] for i in socket['children']
                         if nodes[i]['name'].startswith(('Grip ','Handpiece ')))
        center = [.073,-.0365,-.005] if bow else sword['translation']
        x,y,z = (1000*((p-joints[hand])@orient-center)).T
        distance = np.hypot(x-.103*z if bow else x,y)
        for (k,side),ids in self.digits.items():
            if side==hand[-1]:
                result[k+'_radius'] = distance[ids[abs(z[ids])<58]].min(initial=100.)
        if 'Shield handle' in self.props:
            left = transform[b.names.index('hand_l'),:,:3]
            offset = self.props['Shield handle']['translation']
            x,y,z = (1000*((p-joints['hand_l'])@left-offset)).T
            distance = np.hypot(x,y)
            if self.buckler is not None:
                # Signed distance along the depth and radius of the shield.
                # Only the sampled skin is tested here. Inspect loose cloth,
                # metal ornaments and the straps separately in the viewport.
                radius,axes = self.buckler
                u,v,h = (((p-joints['hand_l'])@left-offset)@axes).T
                radial = np.hypot(u,v)
                back = radius*(.46-.41*(radial/radius)**2)-.006
                gap = np.maximum(radial-radius,back-h)
                result['shield_skin_margin'] = 1000.*gap.min()
            for (k,side),ids in self.digits.items():
                if side=='l':
                    result['shield_'+k+'_radius'] = distance[ids[abs(z[ids])<58]].min(initial=100.)
        if self.name=='GroveGuard':
            # The bronze shoe pivots about a fixed centre. Record sliding
            # separately from vertical contact so neither masks the other.
            shoe = rotate(np.asarray(sword['rotation']),[0.,-1.135,0.])
            centre = joints[hand]+orient@(center+shoe)
            expected = np.asarray([-.351,self.origin_y+.078+.0197,.326])
            drift = (centre-expected)*self.props['KnightRig']['scale']
            result['lance_slide'] = 1000*np.hypot(drift[0],drift[2])
            result['lance_floor'] = 1000*drift[1]
        if sword and (sword['name'] in ('Grip Staff','Grip Axe') or self.name=='Ocean' or self.plant):
            from ashrama import STAFF,SHOE
            if self.name in STAFF or self.name=='Ocean' or self.plant:
                gx,gz,h,*_=self.plant or STAFF.get(self.name,(-.417,.281,1.086))
                toe = rotate(np.asarray(sword['rotation']),[0.,-h,0.])
                centre = joints[hand]+orient@(center+toe)
                goal = np.array([gx,self.origin_y+.078+SHOE,gz])
                d = 1000*(centre-goal)*self.props['KnightRig']['scale']
                result['ferrule_slide'] = np.hypot(d[0],d[2])
                result['ferrule_floor'] = d[1]
        if not bow:
            return
        # Evaluate the actual three wire rings after the draw morph.
        weight = self.track(t,'Bowstring','weights')[0]
        cord = joints[hand]+(self.cord+weight*self.morph)@orient.T
        rest = self.track(t,'The arrow','translation')
        if self.arrow_in_hand:
            rest = joints[hand]+orient@rest
        result['nock_error'] = 1000*np.linalg.norm(rest-cord[1])
        for digit,tri in getattr(self,'hooks',{}).items():
            end = cord[2 if digit=='index' else 0]
            result[digit+'_serving_gap'] = string_gap(p[tri]-cord[1],end-cord[1])
        for digit in ('index','middle','ring'):
            points = p[self.digits[digit,'r']]-cord[1]
            def distance_to(end):
                v = end-cord[1]
                u = np.clip(points@v/(v@v),0.,1.)
                return 1000*np.linalg.norm(points-u[:,None]*v,axis=1).min()
            result[digit+'_to_string_axis'] = min(distance_to(cord[0]),distance_to(cord[2]))

    def flowers(self,p,t,result):
        # Measure the grasp and the clearance of the neighbouring buds
        # separately. The radii refer to the cores, not the petal tips.
        for side,idx,step,radius in [('r',0,1,5.15),('l',34,-1,4.39)]:
            line = np.array([self.track(t,'Mala | %02d'%(idx+i*step),'translation')
                             for i in range(6)])
            # World-space Sita tracks include the origin. The market
            # characters thread their garlands under the rig wrapper.
            if self.name!='SitaCourtyard':
                line[:,1] += self.origin_y
            for d in ('thumb','index'):
                pad = p[self.digits[d,side]]
                result[side+'_'+d+'_knot_gap'] = 1000*np.linalg.norm(pad-line[0],axis=1).min()-radius
            other = np.concatenate([self.digits[d,side] for d in ('middle','ring','pinky')])
            dist = 1000*np.linalg.norm(p[other,None,:]-line[None,1:],axis=2).min(0)
            result[side+'_flower_clearance'] = (dist-[6.,9.9,13.5,13.5,9.9]).min()

    def mounted(self,p,key,transform,joints):
        node = self.props[key]
        basis = np.array(node['rotation'])
        rot = transform[self.body.names.index('hand_r'),:,:3]
        origin = joints['hand_r']+rot@node['translation']
        axes = rot@np.stack([rotate(basis,u) for u in xyz],axis=1)
        return (p-origin)@axes

    def basket(self,p,result,transform,joints):
        from offering import clearance, jar_gap, BASKET, VESSELS
        key = next(k for k in VESSELS if 'Held '+k in self.props)
        subset = np.concatenate(list(self.digits.values()))
        q = 1000.*self.mounted(p[subset],'Held '+key,transform,joints)
        gap = np.empty(len(p))
        gap[subset] = jar_gap(q) if key=='Terracotta' else clearance(q,key in BASKET)
        for (digit,side),ids in self.digits.items():
            result[side+'_'+digit+'_dish_gap'] = gap[ids].min()

    def flute(self,p,result,transform,joints):
        from bansuri import RADIUS
        q = self.mounted(p,'Bansuri',transform,joints)
        gap = 1000.*(np.hypot(q[:,1],q[:,2])-RADIUS)
        for (digit,side),ids in self.digits.items():
            result[side+'_'+digit+'_reed_gap'] = gap[ids].min()

    def wrapped(self,p,result,transform,joints):
        q = self.mounted(p,'Held '+self.parcel_key,transform,joints)*1000.
        for (digit,side),ids in self.digits.items():
            gap = self.parcel.clearance(side,q[ids])
            result[side+'_'+digit+'_parcel_gap'] = gap.min()

    def instrument(self,p,t,result,transform,joints):
        # Signed clearances in the instrument frame. The support points
        # move with the thorax and the strings with the right palm.
        q = 1000.*self.mounted(p,'Held Veena',transform,joints)
        x,y,z=q.T
        neck=np.maximum.reduce((abs(x-160.)-331.,abs(y-28.5)-29.,abs(z)-43.5))
        pitch=548./23.
        offset=(x+135.+pitch*.5)%pitch-pitch*.5
        fret=np.maximum.reduce((abs(x-139.)-276.,np.hypot(y-64.,offset)-3.7,abs(z)-36.))
        bridge=np.max(abs(q-[-217.,53.,0.])-[18.5,19.5,57.],1)
        box=np.maximum(np.hypot(x+223.,z)-163.,y-38.)
        spacing=68./6.
        off=np.maximum(abs(z)-34.,abs((z+spacing*.5)%spacing-spacing*.5))
        wire=np.maximum(abs(x-110.)-323.,np.hypot(y-(74.-(x+213.)*3./646.),off)-.79)
        gaps=np.minimum.reduce((neck,fret,bridge,box,wire))
        for (finger,side),ids in self.digits.items():
            result[side+'_'+finger+'_veena_gap']=gaps[ids].min()
            if finger in ('index','middle'):
                result[side+'_'+finger+'_string_gap']=wire[ids].min()
        breast=transform[self.body.names.index('spine_03'),:,:3]
        for side in (-1,1):
            key='Instrument sling '+str(side)
            if key not in self.props:continue
            target=joints['spine_03']+breast@[.131*side,.104,.162 if side<0 else .15]
            local=self.mounted(target,'Held Veena',transform,joints)
            scale=self.track(t,key,'scale')
            pivot=self.props[key]['translation']
            end=pivot+rotate(self.track(t,key,'rotation'),[0.,.354*scale[1],0.])
            result[key+'_slip']=1000.*np.linalg.norm(local-end)

    def sari(self,transform,result):
        from palm_rest import envelope
        def at(arrays):
            p,j,w = arrays
            mat = (transform[j]*w[:,:,None,None]).sum(1)
            return (mat[:,:,:3]@p[:,:,None])[:,:,0]+mat[:,:,3]
        cloth = np.vstack([at(a)[tri] for a,tri in self.resting.parts])
        for side in ('l' if self.name in ('Kaikeyi','Shurpanakha','TrijataLanka') else 'lr'):
            pad = at(self.resting.hands[side])
            result[side+'_silk_gap'] = 1000.*(pad[:,2]-envelope(pad,cloth)).min()

    def sample(self,t,transform=None):
        b = self.body
        if transform is None:
            transform = pose(b.model,t)
        mat = (transform[self.joints]*self.weights[:,:,None,None]).sum(1)
        p = (mat[:,:,:3]@self.vertices[:,:,None])[:,:,0]+mat[:,:,3]
        joints = dict(zip(b.names,(transform@b.bind)[:,:3,3]))
        normals = norm((mat[self.faces,:,:3].mean(1)@self.ref[:,:,None])[:,:,0])
        relative = (self.area(p)*normals).sum(1)/self.ref_area
        result = {'elbow_reversed':np.sum(relative<0),'elbow_below_fifth':np.sum(relative<.20)}
        result['hand_trunk_percent'] = 100.*self.stray
        for label,(indices,ref,area) in self.zones.items():
            mean = mat[indices,:,:3].mean(1)
            normal = norm((mean@ref[:,:,None])[:,:,0])
            signed = (self.area(p,indices)*normal).sum(1)
            result[label+'_reversed'] = np.sum((signed<0)&(area>1.e-10))
        if self.name in ('RamaGroom','BharataRegent','Sumitra'):
            fingers = self.hands
            if self.name=='Sumitra':
                fingers = (abs(self.vertices[:,0])>.653)&(self.vertices[:,1]>1.32)
            midpoint = p[fingers,0]*np.sign(self.vertices[fingers,0])
            result['palm_to_centre'] = 1000.*midpoint.min()
        for side in 'rl':
            upper,elbow,wrist,finger = [joints[key+'_'+side] for key in ('upperarm','lowerarm','hand','middle_01')]
            result['wrist_'+side] = angle(wrist-elbow,finger-wrist)
            result['elbow_'+side] = angle(elbow-upper,wrist-elbow)
            mask = self.feet & (self.vertices[:,0]*(1 if side=='l' else -1)>0.)
            low = p[mask,1].min()
            result['sole_'+side] = 1000*((low-self.origin_y)*self.scale_y+self.origin_y)
            foot = 'foot_'+side
            if foot in self.pads:
                if self.armoured:
                    result['ankle_x_'+side]=1000.*joints[foot][0]
                    result['ankle_z_'+side]=1000.*joints[foot][2]
                vertical = transform[b.names.index(foot),1,:3]
                for label,points in zip(('heel','toe'),self.pads[foot]):
                    low = (points@vertical).min()+joints[foot][1]
                    result[label+'_'+side] = 1000*((low-self.origin_y)*self.scale_y+self.origin_y)
        if self.fighter or hasattr(self,'cord') or any(key in self.props for key in ('The watch','Grip Sword','Grip Staff','Grip Axe','Divine sign','Grip Reins','Grip Oarsman')) or self.name in ('GroveGuard','Lankini','Ravana','Kumbhakarna'):
            self.grip(p,t,result,transform,joints)
        if self.name in ('Sita','SitaForest','SitaQueen'):
            self.offering(p,t,result)
        if 'Mala | 00' in self.props:
            self.flowers(p,t,result)
        if 'Bansuri' in self.props:
            self.flute(p,result,transform,joints)
        if 'Held Veena' in self.props:
            self.instrument(p,t,result,transform,joints)
        from offering import BEARERS
        if self.name in BEARERS:
            self.basket(p,result,transform,joints)
        from trade import TOOLS,CRATE,CROWN
        from village import DRUMS
        if self.name in DRUMS:
            from wares import GOODS as cargo
            from dhol import gap
            node='Held '+cargo[self.name]
            chest=transform[b.names.index('spine_03'),:,:3]
            local=(p-joints['spine_03'])@chest
            q=self.relative(local,t,node)
            for (digit,side),ids in self.digits.items():
                result[side+'_'+digit+'_head_gap']=gap(q[ids]).min()
            result['palm_head_gap']=gap(q[self.hands]).min()
        if self.name in TOOLS:
            key=TOOLS[self.name]
            q=1000.*self.mounted(p,'Held '+key,transform,joints)
            y=1000.*CROWN if key in ('Hawser','Fishing line') else 0.
            for side,sign in [('l',1.),('r',-1.)]:
                if side=='l' and key!='Box':continue
                x=sign*1000.*CRATE if key=='Box' else 0.
                distance=np.hypot(q[:,0]-x,q[:,2])-18.7
                for (digit,hand),ids in self.digits.items():
                    if side!=hand:continue
                    near=ids[abs(q[ids,1]-y)<57.]
                    result[side+'_'+digit+'_grip_gap']=distance[near].min(initial=99.)
            if key=='Box':
                body=np.maximum.reduce(np.abs(q[self.hands]-[0.,-18.,0.])-[174.,136.,131.],axis=1)
                result['plank_clearance']=body.min()
        from samagri import GOODS, distance
        if self.name in GOODS:
            key = GOODS[self.name]
            q = 1000.*self.mounted(p,'Held '+key,transform,joints)
            for (digit,side),ids in self.digits.items():
                result[side+'_'+digit+'_dish_gap'] = distance(q[ids],key).min()
        if self.parcel_key:
            self.wrapped(p,result,transform,joints)
        if hasattr(self,'resting'):
            self.sari(transform,result)
        if not all(np.isfinite(v) for v in result.values()):
            raise ValueError('Nonfinite skin or landmark')
        return result

    def sweep(self,frames):
        stop = max(row[0][-1] for row in self.channels.values())
        times = np.linspace(0.,stop,frames)
        from clipcheck import table
        samples = [self.sample(t,u) for t,u in zip(times,table(self.body.model,times))]
        out = {}
        for key in samples[0]:
            v = np.asarray([row[key] for row in samples])
            out[key] = [round(float(q),3) for q in (v.min(),v.max(),times[v.argmin()],times[v.argmax()])]
        return out


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('names',nargs='+')
    parser.add_argument('--library',type=Path,default=models)
    parser.add_argument('--frames',type=int,default=97)
    parser.add_argument('--write',type=Path)
    args = parser.parse_args()
    if args.frames<2:
        parser.error('sample at least two frames')
    data = {'samples':args.frames,'columns':['min','max','min_at','max_at'],'models':{}}
    for name in args.names:
        row = Probe(args.library/(name+'.glb')).sweep(args.frames)
        data['models'][name] = row
        print(name,{k:v[:2] for k,v in row.items()},flush=True)
    if args.write:
        args.write.write_text(json.dumps(data,indent=2)+'\n',encoding='utf8')
