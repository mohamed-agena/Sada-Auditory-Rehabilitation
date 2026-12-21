"""Sada local accounts API. Bind only to loopback during development."""
import hashlib
import json
import os
import re
import secrets
import sqlite3
import time
from datetime import datetime
from pathlib import Path

from flask import Flask, g, request, jsonify, send_from_directory
from werkzeug.security import check_password_hash, generate_password_hash
from waitress import serve

WEB = Path(__file__).resolve().parents[1] / 'build' / 'web'
DB = Path(os.environ.get('LOCALAPPDATA', str(Path.home()))) / 'SadaLocal' / 'accounts.db'
SOUNDS = ('doorbell','knock','drum','piano','bike','shaker')
SCHEMA = """
CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, password TEXT NOT NULL, role TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS logins(key TEXT PRIMARY KEY, user INTEGER REFERENCES users, expires INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS children(id TEXT PRIMARY KEY, owner INTEGER NOT NULL REFERENCES users, name TEXT NOT NULL, age INTEGER NOT NULL, specialist INTEGER REFERENCES users, UNIQUE(owner,name));
CREATE TABLE IF NOT EXISTS invites(child TEXT PRIMARY KEY REFERENCES children, target INTEGER REFERENCES users, key TEXT UNIQUE NOT NULL, expires INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS sessions(child TEXT REFERENCES children, author INTEGER REFERENCES users, payload TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS plans(child TEXT REFERENCES children, specialist INTEGER REFERENCES users, payload TEXT NOT NULL, PRIMARY KEY(child,specialist));
CREATE TABLE IF NOT EXISTS limits(action TEXT PRIMARY KEY, since INTEGER, hits INTEGER);
"""
def digest(value):
    return hashlib.sha256(value.encode()).hexdigest()

class Invalid(Exception):
    def __init__(self, msg, status=400):
        self.msg, self.status = msg, status

def require(condition, message='تحقق من البيانات المدخلة', status=400):
    if not condition:
        raise Invalid(message, status)

def clean(value, limit=48, optional=False):
    require(isinstance(value,str) and len(value)<=limit and (optional or value.strip()))
    return value.strip()

def create_app(path=DB):
    app=Flask(__name__,static_folder=None)
    app.config.update(MAX_CONTENT_LENGTH=65536,TRUSTED_HOSTS=['localhost','127.0.0.1'])
    path=Path(path)
    path.parent.mkdir(parents=True,exist_ok=True)
    setup=sqlite3.connect(path)
    setup.executescript(SCHEMA)
    setup.close()

    @app.get('/')
    def index():
        return send_from_directory(WEB,'index.html')

    @app.get('/<path:file>')
    def assets(file):
        return send_from_directory(WEB,file)

    @app.get('/api/health')
    def health():
        return {'service':'sada-local-v1'}

    @app.after_request
    def headers(response):
        origin=request.headers.get('Origin','')
        if re.fullmatch(r'http://(localhost|127[.]0[.]0[.]1):(8765|8766|8767|8789)',origin):
            response.headers['Access-Control-Allow-Origin']=origin
            response.headers['Vary']='Origin'
            response.headers['Access-Control-Allow-Headers']='Authorization, Content-Type'
            response.headers['Access-Control-Allow-Methods']='POST, GET, OPTIONS'
        response.headers['Cache-Control']='no-store'
        response.headers['X-Content-Type-Options']='nosniff'
        return response

    @app.teardown_request
    def finish(error):
        if hasattr(g,'db'):
            g.db.close()

    @app.errorhandler(Invalid)
    def bad(error):
        return jsonify(error=error.msg),error.status

    @app.post('/api/<action>')
    def api(action):
        data=request.get_json(silent=True)
        require(isinstance(data,dict))
        db=g.db=sqlite3.connect(path,timeout=8)
        db.row_factory=sqlite3.Row
        db.execute('PRAGMA foreign_keys=ON')
        now=int(time.time())
        def one(sql,*args):
            return db.execute(sql,args).fetchone()
        def ok(**body):
            db.commit()
            return jsonify(body)

        if action in ('login','register','accept'):
            with db:
                db.execute('BEGIN IMMEDIATE')
                row=one('SELECT * FROM limits WHERE action=?',action)
                since,hits=(row['since'],row['hits']) if row and row['since']>now-60 else (now,0)
                require(hits<20,'محاولات كثيرة. انتظر دقيقة ثم أعد المحاولة.',429)
                db.execute('INSERT OR REPLACE INTO limits VALUES(?,?,?)',(action,since,hits+1))
        if action in ('login','register'):
            name=clean(data.get('name'),32).lower()
            require(re.fullmatch('[a-z0-9_]{3,32}',name),'استخدم ٣ إلى ٣٢ حرفًا إنجليزيًا أو رقمًا أو _')
            password=data.get('password')
            require(isinstance(password,str) and 12<=len(password)<=128 and password.strip(),'كلمة المرور من ١٢ إلى ١٢٨ حرفًا')
            if action=='register':
                role=data.get('role')
                require(role in ('parent','specialist'))
                hashed=generate_password_hash(password,method='scrypt:32768:8:3')
                try:
                    db.execute('INSERT INTO users(name,password,role) VALUES(?,?,?)',(name,hashed,role))
                except sqlite3.IntegrityError:
                    raise Invalid('اسم المستخدم مستخدم بالفعل')
            user=one('SELECT * FROM users WHERE name=?',name)
            if action=='login':
                require(user and check_password_hash(user['password'],password),'اسم المستخدم أو كلمة المرور غير صحيحة',401)
            token=secrets.token_urlsafe(32)
            db.execute('DELETE FROM logins WHERE expires<=?',(now,))
            db.execute('INSERT INTO logins VALUES(?,?,?)',(digest(token),user['id'],now+28800))
            return ok(token=token,role=user['role'],name=name)
        db.execute('BEGIN IMMEDIATE')
        key=digest(request.headers.get('Authorization','').removeprefix('Bearer '))
        u=one('SELECT users.* FROM users JOIN logins ON users.id=logins.user WHERE key=? AND expires>?',key,now)
        require(u,'انتهت الجلسة. سجّل الدخول مجددًا.',401)
        uid=u['id']
        parent=u['role']=='parent'
        if action=='logout':
            db.execute('DELETE FROM logins WHERE key=?',(key,))
            return ok()
        if action=='list':
            result=[]
            for c in db.execute('SELECT * FROM children WHERE owner=? OR specialist=? ORDER BY rowid',(uid,uid)):
                cid=c['id']
                info={'id':cid,'name':c['name'],'age':c['age']}
                if parent:
                    linked=one('SELECT name FROM users WHERE id=?',c['specialist'])
                    pending=one('SELECT name FROM users JOIN invites ON users.id=invites.target WHERE child=? AND expires>?',cid,now)
                    info.update(linked=linked['name'] if linked else None,pending=pending['name'] if pending else None)
                plan=one('SELECT payload FROM plans WHERE child=? AND specialist=?',cid,c['specialist'])
                if plan:
                    settings=json.loads(plan['payload'])
                    if parent:
                        settings.pop('notes',None)
                    info.update(settings)
                info['sessions']=[json.loads(r[0]) for r in db.execute('SELECT payload FROM sessions WHERE child=? ORDER BY rowid DESC',(cid,))]
                result.append(info)
            return ok(children=result)
        if action=='create':
            require(parent,'خاص بولي الأمر',403)
            age=data.get('age')
            require(type(age)==int and age in (3,4,5))
            try:
                db.execute('INSERT INTO children(id,owner,name,age) VALUES(?,?,?,?)',(secrets.token_hex(12),uid,clean(data.get('name'),22),age))
            except sqlite3.IntegrityError:
                raise Invalid('اختر اسمًا مختلفًا للطفل')
            return ok()
        if action=='accept':
            require(not parent,'خاص بالأخصائي',403)
            code=clean(data.get('code'),32).upper()
            inv=one('SELECT * FROM invites WHERE key=? AND target=? AND expires>?',digest(code),uid,now)
            require(inv,'رمز غير صحيح أو منتهي أو مخصص لحساب آخر')
            db.execute('UPDATE children SET specialist=? WHERE id=? AND specialist IS NULL',(uid,inv['child']))
            db.execute('DELETE FROM invites WHERE child=?',(inv['child'],))
            return ok()
        cid=clean(data.get('id'))
        child=one('SELECT * FROM children WHERE id=? AND (owner=? OR specialist=?)',cid,uid,uid)
        require(child,'الملف غير متاح لهذا الحساب',403)
        if action in ('invite','revoke'):
            require(parent,'خاص بولي الأمر',403)
            db.execute('DELETE FROM invites WHERE child=?',(cid,))
            if action=='revoke':
                db.execute('UPDATE children SET specialist=NULL WHERE id=?',(cid,))
                return ok()
            require(child['specialist'] is None,'ألغِ الربط السابق أولًا')
            target=one("SELECT id FROM users WHERE role='specialist' AND name=?",clean(data.get('name')).lower())
            require(target,'تحقق من اسم مستخدم الأخصائي المسجّل')
            code=secrets.token_hex(6).upper()
            db.execute('INSERT INTO invites VALUES(?,?,?,?)',(cid,target['id'],digest(code),now+900))
            return ok(code=code)
        if action=='save':
            rows=data.get('rows')
            require(isinstance(rows,list) and 1<=len(rows)<=200)
            checked=[]
            for row in rows:
                require(isinstance(row,dict) and type(row.get('answer'))==int and row['answer'] in range(4))
                checked.append({'id':clean(row.get('id'),250),'answer':row['answer']})
            item={'date':datetime.now().isoformat(),'role':'ولي الأمر' if parent else 'الأخصائي','note':clean(data.get('note',''),200,True),'rows':checked}
            if data.get('stage') is not None:
                stage=data['stage']
                require(type(stage)==int and stage in range(9) and len(checked)==stage%3+2)
                item['stage']=stage
            db.execute('INSERT INTO sessions VALUES(?,?,?)',(cid,uid,json.dumps(item)))
            return ok(session=item)
        if action=='plan':
            require(not parent,'خاص بالأخصائي',403)
            existing=one('SELECT payload FROM plans WHERE child=? AND specialist=?',cid,uid)
            obj=json.loads(existing['payload']) if existing else {}
            if 'note' in data:
                obj.setdefault('notes',[]).insert(0,{'date':datetime.now().isoformat(),'body':clean(data['note'],350)})
            else:
                goal,plan,review=data.get('goal'),data.get('plan'),data.get('review')
                require(type(goal)==int and goal in range(1,8))
                require(isinstance(plan,list) and 1<=len(plan)<=6 and all(x in SOUNDS for x in plan))
                if review is not None:
                    try: datetime.fromisoformat(clean(review))
                    except ValueError: raise Invalid('تاريخ غير صحيح')
                obj.update(goal=goal,plan=plan,review=review)
            db.execute('INSERT OR REPLACE INTO plans VALUES(?,?,?)',(cid,uid,json.dumps(obj)))
            return ok()
        raise Invalid('طلب غير معروف',404)
    return app

if __name__=='__main__':
    print('Sada accounts: http://127.0.0.1:8789/phone.html',flush=True)
    serve(create_app(),host='127.0.0.1',port=8789,threads=4,max_request_body_size=65536)
