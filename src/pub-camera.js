import {Ray,Vector3} from "three";

// Choose a mark on the same side of the eyeline for both speakers. Test the
// sightline to each face before planting the camera among the other guests.
export function conversationCamera(people,blocks){
  const ray=new Ray(),foot=new Vector3(),hit=new Vector3(),eye=new Vector3(),secondEye=new Vector3(),candidate=new Vector3();
  const adjustments=[[0,1],[.46,1],[-.46,1],[.80,.90],[-.80,.90],[.16,.75],[-.16,.75]];
  let key=null,kept=0,side=1;
  function clearCost(from,to,guest){
    ray.origin.copy(from);ray.direction.subVectors(to,from);
    const length=ray.direction.length();ray.direction.divideScalar(Math.max(.001,length));
    let cost=0;
    for(const block of blocks){
      if(ray.intersectBox(block,hit) && hit.distanceTo(from)<length-.14)cost+=18;
    }
    for(const [id,person] of people){
      if(id===guest)continue;
      const at=person.root.position;
      foot.set(at.x,1.52,at.z);
      const along=foot.sub(from).dot(ray.direction);
      if(along<-.32 || along>length+.02)continue;
      ray.at(Math.max(0,along),hit);
      const distance=Math.hypot(hit.x-at.x,hit.z-at.z);
      cost+=Math.max(0,.64-distance)*19+Math.max(0,.92-Math.hypot(from.x-at.x,from.z-at.z))*9;
    }
    return cost;
  }
  return function frame({driver,guest,role,shot,portrait,distance,preferred,ux,uz},position,look){
    const partner=people.get(guest),single=role!=="pair",talker=role==="driver"?driver:partner;
    const midX=(driver.root.position.x+partner.root.position.x)*.5,midZ=(driver.root.position.z+partner.root.position.z)*.5;
    talker.bones.Bip01LEye.getWorldPosition(eye);driver.bones.Bip01REye.getWorldPosition(secondEye);
    const sign=role==="driver"?1:-1;
    function place(chosen,index,out){
      const [slide,scale]=adjustments[index],sx=-chosen*uz,sz=chosen*ux;
      if(single){
        const forward=(portrait?1.73:1.86)*scale,lateral=(portrait?.54:.66)+slide*.47;
        out.set(eye.x+ux*sign*forward+sx*lateral,eye.y+.065,eye.z+uz*sign*forward+sz*lateral);
      }else{
        out.set(midX+sx*distance*scale+ux*slide,1.56,midZ+sz*distance*scale+uz*slide);
      }
    }
    if(key!==shot){
      let best=Infinity,choice=kept,chosen=side;
      for(const direction of [preferred,-preferred])for(let i=0;i<adjustments.length;i++){
        place(direction,i,candidate);
        let score=clearCost(candidate,eye,guest);
        if(!single)score+=clearCost(candidate,secondEye,guest);
        score+=.12*i+(direction===preferred?0:2.5);
        if(score<best){best=score;choice=i;chosen=direction;}
      }
      kept=choice;side=chosen;key=shot;
    }
    place(side,kept,position);
    if(single)look.set(eye.x+ux*sign*.14,eye.y-.125,eye.z+uz*sign*.14);
    else look.set(midX,1.41,midZ);
    return side;
  };
}
