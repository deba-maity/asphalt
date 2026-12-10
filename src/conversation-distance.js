// When two people are within earshot, a guest in front of the driver is
// easier to address. A small preference keeps the prompt steady at a tie.
export function conversationDistance(dx,dz,yaw,reach,current=false){
  const distance=Math.hypot(dx,dz);
  if(distance>reach)return Infinity;
  const facing=distance>.001?(dx*Math.sin(yaw)+dz*Math.cos(yaw))/distance:1;
  return distance+.73*(1-facing)-(current?.085:0);
}
