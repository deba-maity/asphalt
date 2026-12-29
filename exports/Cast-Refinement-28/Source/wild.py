from joints import *
def craft(r):
 M=empty(r)
 kind=r['kind']
 if kind=='bovine':
  from pasture import Zebu
  return Zebu(M,r).anatomy()
 if kind=='elephant':
  from saddle import keeper
  M=keeper(r)
 if kind in ('horse','elephant'):
  from beasts import domesticated
  return domesticated(M,r)
 if kind=='smallbird':
  from aviary import flock
  return flock(M,r)
 if kind=='serpent':
  from hood import adder
  return adder(M,r)
 from hollow import reach
 from abyss import sea
 return reach(M,r) if kind=='longarms' else sea(M,r)
