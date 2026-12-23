"""Execute actual named SELECT templates with all on/off filter combinations.
Default uses SQLite in memory with simplified MySQL schema and compatibility functions.
This tests SELECT/filter logic only, NOT MySQL DDL, constraints, collation or driver behavior.
--login-path runs the identical fixture and cases against a disposable native MySQL database.
"""
import argparse
import itertools
import re
import sqlite3
import subprocess
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BOOT = [ROOT / p for p in re.findall(r'^SOURCE (.*?);', (ROOT/'database/bootstrap.sql').read_text(), re.M)]
FIXTURES = [ROOT/'tests/database/fixtures'/p for p in ('example.sql','filter_cases.sql')]

def load_query(label):
    path, name = label.split(':')
    text = (ROOT/'database/02_Queries'/path).read_text()
    statement = re.search(r'^-- name: '+re.escape(name)+r'\n(.*?)(?=^-- name: |\Z)',text,re.M|re.S)[1]
    return re.sub(r'^--.*$', '',statement,flags=re.M).strip()

def sqlite_setup():
    db = sqlite3.connect(':memory:')
    db.create_function('LOCATE',2,lambda needle,hay: None if needle is None or hay is None else hay.find(needle)+1)
    db.create_function('CONCAT_WS',-1,lambda sep,*args:sep.join(str(x) for x in args if x is not None))
    db.create_function('CONCAT',-1,lambda *args:None if None in args else ''.join(map(str,args)))
    db.create_function('IF',3,lambda p,y,n:y if p else n)
    db.create_function('UTC_TIMESTAMP',1,lambda _: '2026-12-23 00:00:00')
    for file in BOOT:
        sql=file.read_text()
        if '01_Schema' in str(file):
            # Preserve real names and numeric/text affinity; omit constraints and generated expressions.
            for table, body in re.findall(r'CREATE TABLE (\w+) \(\n(.*?)\n\) ENGINE',sql,re.S):
                cols=[]
                for line in body.splitlines():
                    m=re.match(r'  (\w+) (BIGINT|TINYINT|INT|VARCHAR|CHAR|TEXT|ENUM|DECIMAL|DATETIME|DATE|BOOLEAN)\b',line)
                    if not m: continue
                    key, typ=m.groups()
                    affinity='INTEGER' if typ in ('BIGINT','TINYINT','INT','BOOLEAN') else 'REAL' if typ=='DECIMAL' else 'TEXT'
                    cols.append(key+' '+affinity+(' PRIMARY KEY' if 'AUTO_INCREMENT' in line else ''))
                db.execute(f'CREATE TABLE {table} ({", ".join(cols)})')
        else: db.executescript(sql)
    for f in FIXTURES: db.executescript(re.sub(r'^SET time_zone=.*?;\s*','',f.read_text(),flags=re.M))
    return db

# Each expected record declares independently which selected filter values it matches.
# Any unlisted record (other mentor, draft, withdrawn etc.) must never appear.
# Filter order is meaningful only for the compact match masks below.
specs=[]
def spec(label,key,fixed,selected,records):
    specs.append((label,key,fixed,selected,records))
def mask(ids, bits): return {i:set(bits) for i in ids}
spec('Admin/students.sql:list_students',0,{'limit':100,'offset':0},
     dict(status='active',prant_id=1,district='Example District',city='Example City',standard_id=6,search='Sample'),
     {9001:set('012345'),9002:set('012345'),9011:set('05'),9012:set('1234')})
spec('Admin/mentors.sql:list_mentors',0,{'limit':100,'offset':0},
     dict(status='active',prant_id=1,district='Example District',city='Example City',search='science'),
     {9003:set('01234'),9005:set('0')})
spec('Mentor/students.sql:roster',1,{'actor_id':9003,'limit':100,'offset':0},
     dict(standard_id=6,search='One'),{9001:set('01'),9011:set('')})
spec('Mentor/assignments.sql:list_assignments',0,{'actor_id':9003,'limit':100,'offset':0},
     dict(standard_id=6,status='active',search='science'),{9001:set('012'),9003:set('012'),9011:set(''),9012:set('01')})
spec('Mentor/quizzes.sql:list_quizzes',0,{'actor_id':9003},dict(standard_id=6),{9001:set('0'),9011:set('')})
spec('Mentor/resources.sql:list_resources',0,{'actor_id':9003},
     dict(standard_id=6,subject_id=9001,kind='notes',status='published',search='science'),
     {9001:set('01234'),9003:set('3'),9004:set('01234'),9006:set('02'),9008:set('0134')})
spec('Mentor/review_work.sql:review_list',8,{'actor_id':9003},
     dict(standard_id=6,assignment_id=9001,work_status='marked',submission_id=9001),
     {9001:set('0123'),9011:set(''),9012:set('0')})
for query in ('roster_progress','own_assignment_counts'):
    spec('Mentor/progress.sql:'+query,0,{'actor_id':9003},dict(standard_id=6),{9001:set('0'),9011:set('')})
spec('Student/assignments.sql:assignments_list',1,{'actor_id':9001},
     dict(assignment_id=9001,work_status='marked',subject_id=9001,search='science'),
     {9001:set('0123'),9003:set('23'),9012:set('')})
spec('Student/submissions.sql:submissions',8,{'actor_id':9001},
     dict(submission_id=9001,work_status='marked',search='science'),{9001:set('012'),9012:set('')})
spec('Student/lectures.sql:lecture_list',0,{'actor_id':9001},
     dict(resource_id=9001,subject_id=9001,kind='notes',search='science'),
     {9001:set('0123'),9004:set('123'),9008:set('13')})
spec('Admin/assignments.sql:assignment_list',0,{},dict(mentor_id=9003,status='active',search='science'),
     {9001:set('012'),9002:set('12'),9003:set('012'),9011:set('0'),9012:set('01')})
spec('Admin/resources.sql:list',0,{},dict(source_role='admin',type='pdf',search='science'),
     {9001:set('2'),9002:set('2'),9003:set(''),9004:set('012'),9005:set('02'),9006:set(''),9007:set('2'),9008:set('2')})
spec('Admin/achievements.sql:list',0,{},dict(type='achievement',search='Science'),{9001:set('01'),9002:set('')})
spec('Admin/scholarships.sql:program_list',0,{},dict(status='open',search='fictional'),{9001:set('01')})
spec('Admin/leaderboard.sql:ranked',0,{'limit':100,'offset':0},
     dict(standard_id=6,prant_id=1,school_id=9001),{9001:set('012'),9002:set('012'),9011:set('')})
spec('Mentor/leaderboard.sql:roster_rank',0,{'actor_id':9003,'limit':100},dict(standard_id=6),{9001:set('0'),9011:set('')})

def cases():
    for label,key,fixed,selected,rows in specs:
        names=list(selected)
        for subset in itertools.product([False,True],repeat=len(names)):
            active={str(i) for i,x in enumerate(subset) if x}
            args={**fixed,**{n:selected[n] if on else None for n,on in zip(names,subset)}}
            yield label,key,args,{i for i,match in rows.items() if active<=match}
        for n,value in selected.items():
            # Impossible choices must not widen an authorized result set.
            args={**fixed,**dict.fromkeys(names),n:999999 if isinstance(value,int) else 'no_such_Fixture_value'}
            yield label,key,args,({9004} if label=='Mentor/resources.sql:list_resources' and n=='standard_id' else set())
        if 'search' in selected:
            yield label,key,{**fixed,**dict.fromkeys(names),'search':''},set(rows)
    # Alternative enum choices, mentor/admin visibility and student authorization.
    yield 'Admin/resources.sql:list',0,dict(source_role=None,type='document',search=None),{9001,9002,9005,9006,9007}
    yield 'Mentor/resources.sql:list_resources',0,dict(actor_id=9003,standard_id=None,subject_id=None,kind='video',status='published',search=None),{9003,9008}
    yield 'Mentor/resources.sql:list_resources',0,dict(actor_id=9003,standard_id=None,subject_id=None,kind=None,status='draft',search=None),{9006}
    yield 'Student/lectures.sql:lecture_list',0,dict(actor_id=9002,resource_id=None,subject_id=None,kind='notes',search=None),{9004,9007}
    yield 'Student/lectures.sql:lecture_list',0,dict(actor_id=9001,resource_id=9007,subject_id=None,kind=None,search=None),set()
    yield 'Mentor/review_work.sql:review_list',8,dict(actor_id=9003,standard_id=None,assignment_id=None,work_status='under_review',submission_id=None),{9011,9012}
    yield 'Student/assignments.sql:assignments_list',1,dict(actor_id=9001,assignment_id=9002,work_status=None,subject_id=None,search=None),set()
    # Literal wildcard search and pagination; selected query must not match other scopes.
    yield 'Mentor/resources.sql:list_resources',0,dict(actor_id=9003,standard_id=None,subject_id=None,kind=None,status=None,search='%'),{9008}
    yield 'Admin/students.sql:list_students',0,dict(limit=1,offset=1,status=None,prant_id=None,district=None,city=None,standard_id=None,search=None),{9002}

def validate(execute):
    passed=0; fails=[]
    for label,key,args,expected in cases():
        try:
            rows=execute(load_query(label),args)
            actual=[int(r[key]) for r in rows]
            if len(actual)!=len(expected) or set(actual)!=expected:
                raise AssertionError(f'expected {expected}; got {actual}')
            passed+=1
        except Exception as e: fails.append((label,args,str(e)))
    # Cascade options and tie/filtered ranks; verify ordered rows, not just ID sets.
    extra=[
      ('Admin/students.sql:filter_districts',{'prant_id':1},[('Example District',)]),
      ('Admin/students.sql:filter_cities',{'prant_id':2,'district':'Example District'},[]),
      ('Admin/students.sql:filter_cities',{'prant_id':2,'district':'Other District'},[('Other City',)]),
      ('Admin/mentors.sql:filter_districts',{'prant_id':2},[('Other District',)]),
      ('Admin/mentors.sql:filter_cities',{'prant_id':1,'district':'Example District'},[('Example City',)]),
    ]
    for label,args,expected in extra:
        try:
            assert list(map(tuple,execute(load_query(label),args)))==expected
            passed+=1
        except Exception as e: fails.append((label,args,str(e)))
    for standard,expected in [(6,[(9001,1),(9002,1)]),(7,[(9011,1)]),(None,[(9001,1),(9002,1),(9011,3)])]:
        label='Admin/leaderboard.sql:ranked';args=dict(standard_id=standard,prant_id=None,school_id=None,limit=100,offset=0)
        try:
            result=[(int(r[0]),int(r[-1])) for r in execute(load_query(label),args)]
            assert result==expected,(result,expected)
            passed+=1
        except Exception as e: fails.append((label,args,str(e)))
    for f in fails: print('FAIL',*f)
    print(f'Filter matrix: {passed} passed, {len(fails)} failed.')
    return bool(fails)

def native(login):
    database='srijan_filter_test_'+uuid.uuid4().hex[:16]
    base=['mysql','--login-path='+login,'--batch','--raw','--skip-column-names','--default-character-set=utf8mb4']
    def run(sql,db=True):
        result=subprocess.run(base+([database] if db else []),input="SET time_zone='+00:00';\n"+sql+'\n',text=True,capture_output=True,cwd=ROOT,check=True)
        return [tuple(l.split('\t')) for l in result.stdout.splitlines()]
    def lit(v):
        if v is None:return 'NULL'
        if isinstance(v,int):return str(v)
        return "CONVERT(0x"+v.encode().hex()+" USING utf8mb4)" if v else "''"
    # Fixed fixture bindings only; production must use prepared statements.
    def execute(stmt,args):return run(re.sub(r':([a-zA-Z_]\w*)',lambda m:lit(args[m[1]]),stmt))
    run('CREATE DATABASE '+database+' CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;',False)
    try:
        run('\n'.join(p.read_text() for p in BOOT))
        run('\n'.join(p.read_text() for p in FIXTURES))
        return validate(execute)
    finally:run('DROP DATABASE '+database+';',False)
if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--login-path',help='Approved disposable MySQL-server login path; default SQLite logic-only mode')
    args=parser.parse_args()
    if args.login_path: raise SystemExit(native(args.login_path))
    with sqlite_setup() as db:
        print('SQLite compatibility mode: NOT native MySQL validation.')
        raise SystemExit(validate(lambda sql,params:db.execute(sql,params).fetchall()))
