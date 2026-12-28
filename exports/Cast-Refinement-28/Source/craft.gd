extends SceneTree
func _init():
 var lib=load("res://kosala-craft.res")
 var stream=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 for key in lib.get_meta_list():
  if not (key.begins_with("gaja") or key.begins_with("cow_") or key in ["dhvaja","mare","crest","pinna","switch","hind","fore","hoof","shoe"]):continue
  var mesh=lib.get_meta(key)
  var arrays=mesh.surface_get_arrays(0)
  var data=String(key).to_utf8_buffer()
  stream.store_32(data.size())
  stream.store_buffer(data)
  for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:
   if arrays[k]==null:
    stream.store_32(0)
   else:
    var block=arrays[k].to_byte_array()
    stream.store_32(block.size())
    stream.store_buffer(block)
  print(key," ",arrays[0].size())
 stream.close()
 quit()
