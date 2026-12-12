import * as THREE from "three";
import {getawayCastMember,getawayPerformer} from "./getaway-cast.js";
import {getawayProps} from "./getaway-props.js";
import {warmBank,buildBank} from "./bank-interior.js";
import {sceneBuildTurns,warmTextures} from "./course-warmup.js";

let reservation;
function createCast(){
  const group=new THREE.Group(),actors=[],props=getawayProps();
  group.name="Getaway crew";group.visible=false;group.add(props.bag);
  let closed=false,clerk,bank,room;
  const beforeRig=sceneBuildTurns(()=>closed);
  const ready=Promise.allSettled(["courier","lookout"].map(async(role,i)=>{
    const actor=await getawayCastMember(role,true,beforeRig);
    if(!actor)return;
    if(closed){actor.dispose();return;}
    actors[i]=actor;group.add(actor.root);props.dress(actor);
  }));
  function interior(){
    const cashier=getawayPerformer("courier",true,beforeRig).then(actor=>{
      if(!actor)return;
      if(closed){actor.dispose();return;}
      clerk=actor;
    }).catch(()=>{});
    return Promise.all([ready,cashier,warmBank()]).then(([, ,maps])=>{
      if(!closed && actors[0] && actors[1])bank=buildBank(maps,clerk);return bank;
    }).catch(error=>{console.warn("Meridian interior could not load",error);return null;});
  }
  return {group,actors,props,ready,get interior(){return room??=interior();},dispose(){
    if(closed)return;closed=true;bank?.dispose();clerk?.dispose();props.dispose();for(const a of actors)a?.dispose();group.removeFromParent();
  }};
}
export function reserveBankOpening(game,prepareRoom=true){
  if(reservation)return;
  const cast=createCast();reservation=cast;
  if(prepareRoom)cast.interior.then(bank=>{if(reservation===cast && bank && game.renderer&&!game.displayLost)bank.prepare(game,cast);});
  else cast.ready.then(()=>{
    if(reservation!==cast || !game.renderer || game.displayLost)return;
    // The same two actors board the selected vehicle. Their wardrobe can
    // reach the GPU while the driver is still looking through the garage.
    const textures=new Set(),materials=new Set();
    cast.group.traverse(object=>{
      if(object.material)for(const material of [object.material].flat())materials.add(material);
    });
    for(const material of materials)for(const value of Object.values(material)){
      if(value?.isTexture && value.image)textures.add(value);
    }
    function prepare(){
      if(reservation===cast && !game.displayLost && !warmTextures(game.renderer,textures))requestAnimationFrame(prepare);
    }
    requestAnimationFrame(prepare);
  });
}
export function clearBankOpening(){const cast=reservation;reservation=null;cast?.dispose();}
export function takeBankOpening(){const cast=reservation??createCast();reservation=null;return cast;}
