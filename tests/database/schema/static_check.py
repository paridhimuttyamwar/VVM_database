"""Static SQL inventory and FK checks. NOT a MySQL runtime parser."""
from pathlib import Path
import re
ROOT=Path(__file__).resolve().parents[3]
D=ROOT/'database'
tables={}; fks=[]; views=set()
for p in sorted((D/'01_Schema').glob('*.sql')):
    sql=p.read_text()
    for m in re.finditer(r'CREATE TABLE (\w+) \(\n(.*?)\n\) ENGINE=',sql,re.S):
        t,body=m.groups(); assert t not in tables,t
        cols={}; unique=[]
        for line in body.splitlines():
            line=line.strip().rstrip(',')
            if line.startswith(('PRIMARY KEY','UNIQUE (')):
                unique.append(tuple(re.search(r'\((.*?)\)',line).group(1).replace(' ','').split(',')))
            elif line.startswith('FOREIGN KEY'):
                a,b,c=re.fullmatch(r'FOREIGN KEY \((.*?)\) REFERENCES (\w+) \((.*?)\)',line).groups()
                fks.append((t,a.replace(' ','').split(','),b,c.replace(' ','').split(',')))
            elif not line.startswith(('CHECK','INDEX')):
                name,typ=re.match(r'(\w+) (ENUM\([^)]*\)|[A-Z]+(?:\(\d+(?:,\d+)?\))?(?: UNSIGNED)?)',line).groups()
                cols[name]=typ
        tables[t]=(cols,unique)
    for m in re.finditer(r'ALTER TABLE (\w+) ADD CONSTRAINT \w+ FOREIGN KEY \((.*?)\) REFERENCES (\w+)\((.*?)\)',sql):
        t,a,b,c=m.groups(); fks.append((t,a.split(','),b,c.split(',')))
assert len(tables)==47,len(tables)
for t,a,b,c in fks:
    assert len(a)==len(c),(t,a,b,c)
    assert tuple(c) in tables[b][1],(t,a,b,c,'target not unique')
    for x,y in zip(a,c): assert tables[t][0][x]==tables[b][0][y],(t,x,b,y,tables[t][0][x],tables[b][0][y])
for p in (D/'03_Views').glob('*.sql'):
    views.update(re.findall(r'CREATE VIEW (\w+)',p.read_text()))
queryfiles=list((D/'02_Queries').rglob('*.sql')); names=0
for p in queryfiles:
    q=p.read_text(); labels=re.findall(r'^-- name: (\w+)$',q,re.M)
    assert labels and len(labels)==len(set(labels)),p
    names+=len(labels)
    # Basic referenced object checks; not syntax checking or authorization testing.
    clean=re.sub(r'^--.*$','',q,flags=re.M)
    for t in re.findall(r'\b(?:FROM|JOIN|INTO|UPDATE)\s+([a-z][a-z_0-9]*)\b',clean,re.I):
        if t.lower() in ('set','email','marks','language','updated_by'):continue
        assert t in tables or t in views or t in ('answer', 'title'),(p,t)
for source in re.findall(r'^SOURCE (.*?);', (D/'bootstrap.sql').read_text(),re.M):
    assert (ROOT/source).is_file(),source
print(f'PASS: {len(tables)} tables; {len(fks)} FK definitions reference matching unique key types; {len(views)} views; {len(queryfiles)} query files / {names} statements; bootstrap paths present.')
