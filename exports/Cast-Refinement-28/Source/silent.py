"""Run only the study in a separate, non-interactive Windows desktop.
Never switch desktops, access the user's display or accept input from it.
The only images saved are the Godot scene's own viewport.
"""
from pathlib import Path as P
import ctypes as ct
import ctypes.wintypes as wt
import os,sys,subprocess,uuid,json
class STARTUP(ct.Structure):
 _fields_=[('cb',wt.DWORD),('reserved',wt.LPWSTR),('desktop',wt.LPWSTR),('title',wt.LPWSTR)]+[(field,wt.DWORD) for field in ('x','y','width','height','x_char','y_char','fill','flags')]+[('show',wt.WORD),('unused',wt.WORD),('extra',ct.c_void_p)]+[(f,wt.HANDLE) for f in ('input','output','error')]
class CHILD(ct.Structure):
 _fields_=[('process',wt.HANDLE),('thread',wt.HANDLE),('id',wt.DWORD),('threadid',wt.DWORD)]
u=ct.WinDLL('user32',use_last_error=True)
k=ct.WinDLL('kernel32',use_last_error=True)
def proc(dll,name,typ,args):
 f=getattr(dll,name);f.argtypes=args;f.restype=typ;return f
desktop=proc(u,'CreateDesktopW',wt.HANDLE,[wt.LPCWSTR,ct.c_void_p,ct.c_void_p,wt.DWORD,wt.DWORD,ct.c_void_p])
close=proc(u,'CloseDesktop',wt.BOOL,[wt.HANDLE])
launch=proc(k,'CreateProcessW',wt.BOOL,[wt.LPCWSTR,wt.LPWSTR,ct.c_void_p,ct.c_void_p,wt.BOOL,wt.DWORD,ct.c_void_p,wt.LPCWSTR,ct.POINTER(STARTUP),ct.POINTER(CHILD)])
wait=proc(k,'WaitForSingleObject',wt.DWORD,[wt.HANDLE,wt.DWORD])
code=proc(k,'GetExitCodeProcess',wt.BOOL,[wt.HANDLE,ct.POINTER(wt.DWORD)])
done=proc(k,'CloseHandle',wt.BOOL,[wt.HANDLE])
end=proc(k,'TerminateProcess',wt.BOOL,[wt.HANDLE,wt.DWORD])
def run(godot,cwd,params):
 # Each study has its own session, desktop and log, but shares one GPU.
 mutex=proc(k,'CreateMutexW',wt.HANDLE,[ct.c_void_p,wt.BOOL,wt.LPCWSTR])
 release=proc(k,'ReleaseMutex',wt.BOOL,[wt.HANDLE])
 handle=mutex(None,False,'Local\\RamayanaCastViewport')
 if not handle:raise ct.WinError(ct.get_last_error())
 try:
  status=wait(handle,600000)
  if status not in (0,128):raise RuntimeError('Cannot acquire the studio viewport',status)
  try:return isolated_view(godot,cwd,params)
  finally:release(handle)
 finally:done(handle)

def isolated_view(godot,cwd,params):
 name="PortraitReview"+uuid.uuid4().hex
 handle=desktop(name,None,None,0,0x0002|0x0001|0x0040|0x0080,None)
 if not handle:raise ct.WinError(ct.get_last_error())
 try:
  startup=STARTUP()
  startup.cb=ct.sizeof(STARTUP);startup.desktop=name
  startup.flags=1;startup.show=0
  child=CHILD()
  cmd=ct.create_unicode_buffer(subprocess.list2cmdline([str(godot),*map(str,params)]))
  if not launch(str(godot),cmd,None,None,False,0x08000000,None,str(cwd),ct.byref(startup),ct.byref(child)):
   raise ct.WinError(ct.get_last_error())
  try:
   result=wait(child.process,int(os.getenv("LIMIT","300000")))
   if result:
    end(child.process,2)
    raise RuntimeError("Godot review timed out.")
   status=wt.DWORD()
   code(child.process,ct.byref(status))
   return status.value
  finally:
   done(child.thread);done(child.process)
 finally:close(handle)
if __name__=='__main__':
 q=P(__file__).resolve().parent.parent
 work=P(os.environ.get('CAST_STAGE_CACHE','tools/cache/cast-review28')).resolve()
 executable=P(sys.argv[1]).resolve()
 log=P(os.environ.get('CAST_CAPTURE_LOG',work/'native.log'))
 os.environ['APPDATA']=str(work/"user")
 output=P(os.getenv("OUTPUT",work/"native")).resolve()
 output.mkdir(exist_ok=True,parents=True)
 width=int(os.getenv("WIDTH","1152"))
 shots=json.loads((q/'Shots.json').read_text(encoding='utf8'))
 packets=[]
 for role in sys.argv[2:] or shots.keys():
  for mark in os.getenv("VIEWS","123"):
   extra=json.loads(os.getenv("ANGLE","{}"))
   i=int(extra.get("base",(int(mark)-1)%3))
   opt=shots[role][i].copy()
   opt.update(extra)
   if "series" in opt:opt.update(opt.pop("series")[int(mark)-1])
   packets.append(dict(name=role,id=i,width=width,options=opt,output=str(output/(role+'-'+mark+'.png'))))
 # Build jobs can finish together. The queue lock covers the GPU but each
 # caller must keep its shot list intact until its own viewport exits.
 batch=work/('session-'+uuid.uuid4().hex+'.json')
 batch.write_text(json.dumps(packets),encoding='utf8')
 cmd=['--audio-driver','Dummy','--log-file',log,'--disable-vsync','--rendering-method','gl_compatibility','--rendering-driver','opengl3','--resolution','768x432','--path',work/'Stage','--','--library',q,'--capture',batch]
 if executable.name=="Cast.exe":del cmd[cmd.index('--path'):cmd.index('--')]
 if os.getenv("CHECK_ALL"):
  args=['--proof',output,'--check-all']
  if os.getenv('USE_LIBRARY'):args+=['--library',q]
  cmd=cmd[:cmd.index('--')+1]+args
  cmd[cmd.index('768x432')]='1280x720'
 try:
  n=run(executable,work,cmd)
 finally:
  batch.unlink(missing_ok=True)
 if log.is_file():
  lines=log.read_text(encoding="utf8",errors="replace").splitlines()
  print('\n'.join(lines[:16]+(lines[-8:] if len(lines)>16 else [])),flush=True)
 sys.exit(n)
