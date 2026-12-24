// Decisions made from the read-only travel snapshot. Directions here are
// stick input, except for the outdoor walk, which uses the live camera yaw.
const clamp=x=>Math.max(-1,Math.min(1,x));
const unit=([x,y])=>{const scale=Math.max(.0001,Math.hypot(x,y));return [x/scale,y/scale];};

function decide(a,east=false){
 const use={act:true},still={};
 const move=(v,act=false)=>({axis:unit(v),act});
 const {mode,ready,open,count}=a;
 if(a.retry>0)return still;
 if(a.watch){
   const w=a.watch;
   if(w.state==='safe')return still;
   if(w.ready)return use;
   return move(w.state==='choose'?(east?w.east:w.west):w.seek);
 }
 if(a.escort){
   const g=a.escort;
   if(g.state==='screen')return move(g.seek);
   if(g.state==='pass')return mode==='knots'&&g.ready||mode==='reeds'&&g.close?use:move(g.seek);
   if(g.state!=='lead')return still;
   if(!g.close)return move(g.seek);
   return g.ready?use:still;
 }
 if(a.harvest){
   const h=a.harvest;
   if(h.ready)return use;
   if(h.state==='catch')return Math.abs(h.seek[0])<.09?still:move(h.seek);
   if(h.state==='save')return move(east?h.east:h.west);
   if(h.state==='gate')return move(h.seek);
   return still;
 }
 if(a.home){
   const h=a.home;
   if(h.state==='offer'||h.state==='lift')return still;
   if(h.state==='bank')return h.ready?use:move(east?h.east:h.west);
   if(h.state==='carry'&&h.end)return h.ready&&h.selected===(east?1:0)?use:move(east?h.brother:h.rama);
   return h.ready?use:move(h.seek);
 }
 if(a.cave){
   const v=a.cave;
   if(v.state!=='shelter'&&v.state!=='listen')return still;
   return v.ready?use:move(v.seek);
 }
 if(a.trust){
   const t=a.trust;
   if(t.ready)return use;
   return move(t.state==='lower'?[0,1]:[east?1:-1,0]);
 }
 if(a.soar){
   const b=a.soar;
   if(b.state!=='flight')return still;
   if(b.ready||(!b.assist&&ready))return use;
   return b.assist?still:move(b.seek);
 }
 if(a.silk){
   if(!open)return still;
   const desired=east?0:2;
   return a.silk.chosen===desired?use:move([east?-1:1,0]);
 }
 if(a.seat){
   if(open&&ready)return use;
   if(a.seat.state==='carry')return move(a.seat.seek);
   if(a.seat.state==='turn')return move([a.seat.angle,0]);
   return still;
 }
 if(a.snare){
   const b=a.snare;
   if(open&&ready)return use;
   if(b.state==='approach')return !b.quiet&&ready?use:move(b.seek);
   if(b.state==='feed')return move([1,0]);
   if(b.state==='slip')return move([0,1]);
   return still;
 }
 if(a.tracks){
   const g=a.tracks;
   if(g.state==='lead')return move(g.seek);
   if(g.state==='compare'&&!g.release)return g.pair?use:move([g.pick===0?1:-1,0]);
   return still;
 }
 if(a.gift){
   const g=a.gift;
   if(g.state==='gifts')return g.considered.every(Boolean)?use:move([1,0]);
   if(g.state==='draw')return g.ready||!g.assisted?use:still;
   return still;
 }
 if(a.posts){
   const p=a.posts;
   if(!ready||p.total>=3)return still;
   const slot=[4,0,3][p.total];
   return {point:p.points[slot]};
 }
 if(a.rope){
   const g=a.rope;
   if(g.state==='sight')return g.ready?use:{point:a.goal};
   if(g.state==='lower')return move([clamp(-.98-g.offset),-1],g.ready);
   return still;
 }
 if(a.melee){
   const m=a.melee;
   let act=ready&&open;
   if(mode==='rearm')act=act&&m.state==='open';
   if(mode==='barrage'){
     if(ready&&open&&m.progress>.726)return use;
     return move(m.seek);
   }
   if(mode==='last'){
     act=ready&&((m.state==='windup'&&m.progress>.782)||m.state==='back'||
        (m.state==='open'&&(open||a.need_draw)));
     if(m.state==='back')return act?use:still;
   }
   return move(m.seek,act);
 }
 if(a.crossing){
   const g=a.crossing;
   if(g.phase==='back')return g.close&&g.elapsed>.777?use:move(g.seek);
   if(g.phase==='lift')return move([0,-1]);
   return move([Math.max(-.82,Math.min(.82,(a.rail-a.x)*2.14)),-1],true);
 }
 if(a.flight_lane?.struck){
   return !a.aligned&&!a.flight_lane.past?move([a.footing[0]-a.x,0]):still;
 }
 if(mode==='build')return move(a.adjust,ready&&open);
 if(a.chariot?.charge)return ready&&a.phase>.81?{roll:true}:still;
 if(!a.aligned)return move([a.footing[0]-a.x,a.footing[1]-a.z]);
 if(!ready)return still;
 if(a.snag?.perched)return use;
 if(a.arc&&a.arc.marked<7)return a.arc.active?move([a.arc.axis??1,0]):use;
 return open||a.need_draw?use:still;
}
module.exports=decide;
