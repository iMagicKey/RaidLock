from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import re
root=Path(__file__).resolve().parents[1]
toc=(root/'RaidLock/RaidLock.toc').read_text(encoding='utf-8')
version=re.search(r'^## Version: (.+)$',toc,re.M)[1]
assert '## Interface: 16001, 16002' in toc
assert version in (root/'RaidLock/Data.lua').read_text(encoding='utf-8')
assert version in (root/'RaidLock/CHANGELOG.txt').read_text(encoding='utf-8').splitlines()[0]
dist=root/'dist';dist.mkdir(exist_ok=True)
out=dist/('RaidLock-'+version+'.zip')
with ZipFile(out,'w',ZIP_DEFLATED) as z:
    for p in sorted((root/'RaidLock').iterdir()):
        if p.is_file() and p.suffix in {'.lua','.toc','.txt'}:
            z.write(p,'RaidLock/'+p.name)
    if (root/'LICENSE').is_file(): z.write(root/'LICENSE','RaidLock/LICENSE.txt')
with ZipFile(out) as z:
    assert z.testzip() is None
    assert {p.split('/')[0] for p in z.namelist()}=={'RaidLock'}
    for line in toc.splitlines():
        if line.endswith('.lua'): assert 'RaidLock/'+line in z.namelist()
print(out, out.stat().st_size, 'bytes')
