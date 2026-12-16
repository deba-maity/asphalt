"""Verify the download contents in a clean directory before offline playback checks."""
from review_package import EXPORT, QA, CACHE, REVIEW, MEDIA, WATCH, GALLERY, read, digest
from zipfile import ZipFile
from pathlib import Path
import tempfile

expected = {'Read me.txt', WATCH.name, GALLERY.name, *MEDIA}
target = CACHE/'review-unpacked'
report = read('cast-delivery')['downloads']
with ZipFile(REVIEW) as src:
    files = src.namelist()
    assert set(files) == expected and len(files)==len(expected)
    assert all(Path(name).name==name for name in files)
    target.mkdir(exist_ok=True)
    assert not target.is_symlink() and target.resolve().parent==CACHE.resolve()
    assert not list(target.iterdir()),'Requires a clean target'
    for name in files:
        path=Path(src.extract(name,target))
        assert path.resolve().parent==target.resolve()
        if name in report:
            assert path.stat().st_size==report[name]['bytes'] and digest(path)==report[name]['sha256']
    print('Verified',len(files),'unpacked files')
ledger=[]
for name, info in report.items():
    actual=digest(EXPORT/name)
    assert actual==info['sha256']
    ledger.append(actual+'  '+name+'\n')
(QA/'cast-delivery.sha256').write_text(''.join(ledger),encoding='ascii')
print('Confirmed all',len(ledger),'download hashes')
