"""Package the tested offline executable. Verify extraction before replacing the ZIP."""
import hashlib,zipfile,tempfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[3]
directory=ROOT/'exports'
names=['Mithila/Mithila.exe','Mithila/How to play.txt']


def digest(file):
    with file.open('rb') as stream:
        return hashlib.file_digest(stream,'sha256').hexdigest()


def deliver():
    destination=directory/'Mithila-Windows.zip'
    cache=ROOT/'tools/cache/cast16'
    target=cache/'extracted'
    target.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=cache) as scratch:
        package=Path(scratch)/destination.name
        with zipfile.ZipFile(package,'w',zipfile.ZIP_DEFLATED,compresslevel=5) as archive:
            for path in names:
                archive.write(directory/path,path)
        with zipfile.ZipFile(package,'r') as archive:
            assert archive.namelist()==names and archive.testzip() is None
            for name in names:
                check=Path(archive.extract(name,target))
                assert digest(check)==digest(directory/name)
                print(name,digest(check),check.stat().st_size)
        package.replace(destination)
    ledger=directory/'ramayana-evidence/cast-windows.sha256'
    ledger.parent.mkdir(parents=True,exist_ok=True)
    ledger.write_text(''.join(f"{digest(directory/name)}  {name}\n" for name in names+[destination.name]))
    print(destination.name,digest(destination),destination.stat().st_size)


if __name__=='__main__':
    deliver()