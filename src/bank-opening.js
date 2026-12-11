import * as THREE from "three";
import {getawayCastMember,getawayPerformer} from "./getaway-cast.js";
import {getawayProps} from "./getaway-props.js";
import {warmBank,buildBank} from "./bank-interior.js";

let reservation;
function createCast(){
  const group=new THREE.Group(),actors=[],props=getawayProps();
  group.name="Getaway crew";group.visible=false;group.add(props.bag);
  let closed=false,clerk,bank;
  const ready=Promise.allSettled(["courier","lookout"].map(async(role,i)=>{
    const actor=await getawayCastMember(role,true);
    if(closed){actor.dispose();return;}
    actors[i]=actor;group.add(actor.root);props.dress(actor);
  }));
  const cashier=getawayPerformer("courier",true).then(actor=>{
    if(closed){actor.dispose();return;}
    clerk=actor;
  }).catch(()=>{});
  const interior=Promise.all([ready,cashier,warmBank()]).then(([, ,maps])=>{
    if(!closed && actors[0] && actors[1])bank=buildBank(maps,clerk);return bank;
  }).catch(error=>{console.warn("Meridian interior could not load",error);return null;});
  return {group,actors,props,ready,interior,dispose(){
    if(closed)return;closed=true;bank?.dispose();clerk?.dispose();props.dispose();for(const a of actors)a?.dispose();group.removeFromParent();
  }};
}
export function reserveBankOpening(game){
  if(reservation)return;
  const cast=createCast();reservation=cast;
  cast.interior.then(bank=>{if(reservation===cast && bank && game.renderer&&!game.displayLost)bank.prepare(game,cast);});
}
export function clearBankOpening(){const cast=reservation;reservation=null;cast?.dispose();}
export function takeBankOpening(){const cast=reservation??createCast();reservation=null;return cast;}
