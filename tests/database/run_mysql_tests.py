"""Integration smoke tests against a uniquely named disposable database.
No production DB name accepted. mysql client credentials supplied outside Git
through an existing mysql_config_editor login path. Deletes only its own DB.
"""
import argparse, json, re, subprocess, uuid
from pathlib import Path
root=Path(__file__).resolve().parents[2]
args=argparse.ArgumentParser()
args.add_argument('--login-path',required=True,help='Existing isolated test-server MySQL login path')
a=args.parse_args()
database='srijan_test_'+uuid.uuid4().hex[:16]
base=['mysql','--login-path='+a.login_path,'--batch','--raw','--skip-column-names','--default-character-set=utf8mb4']
def run(sql,db=True):
    cmd=base+([database] if db else [])
    return subprocess.run(cmd,input="SET time_zone='+00:00';\n"+sql+'\n',text=True,capture_output=True,cwd=root)
def require(sql,db=True):
    r=run(sql,db)
    if r.returncode: raise RuntimeError(r.stderr)
    return r.stdout.strip()
def fixture_literal(v):
    # Only fixed JSON test fixtures, never runtime API data. Hex avoids SQL quoting issues.
    if v is None:return 'NULL'
    if isinstance(v,(int,float)):return str(v)
    if not isinstance(v,str):raise TypeError(v)
    return 'CONVERT(0x'+v.encode().hex()+' USING utf8mb4)' if v else "''"
def statement(case):
    if 'sql' in case:return case['sql']
    path,name=case['query'].split(':')
    data=(root/'database/02_Queries'/path).read_text()
    m=re.search(r'^-- name: '+re.escape(name)+r'\n(.*?)(?=^-- name: |\Z)',data,re.M|re.S)
    assert m,case['query']
    stmt=re.sub(r'^--.*$','',m[1],flags=re.M).strip()
    return re.sub(r':([a-zA-Z_]\w*)',lambda x:fixture_literal(case['params'][x[1]]),stmt)
print('Server version:',require('SELECT VERSION();',False))
created=False; failures=[]; passed=0
try:
    require('CREATE DATABASE '+database+' CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;',False)
    created=True
    # mysql SOURCE is a client command; concatenate ordered files instead so errors fail fast.
    paths=re.findall(r'^SOURCE (.*?);',(root/'database/bootstrap.sql').read_text(),re.M)
    require('\n'.join((root/p).read_text() for p in paths))
    require((root/'tests/database/fixtures/example.sql').read_text())
    for suite in ['schema','queries','scholarship']:
        for case in json.loads((root/'tests/database'/suite/'cases.json').read_text()):
            sql=statement(case).rstrip(';')+';'
            if case.get('after'):sql+='\n'+case['after'].rstrip(';')+';'
            r=run(sql)
            ok=(r.returncode!=0 if case.get('reject') else (r.returncode==0 and r.stdout.strip()==case['expect']))
            if ok:passed+=1;print('PASS',case['name'])
            else:failures.append(case['name']);print('FAIL',case['name'],r.stdout,r.stderr)
    print(f'{passed} passed, {len(failures)} failed.')
finally:
    if created:require('DROP DATABASE '+database+';',False)
if failures:raise SystemExit(1)
