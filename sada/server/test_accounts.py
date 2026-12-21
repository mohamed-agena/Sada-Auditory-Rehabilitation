import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from app import create_app

class Accounts(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.c=create_app(Path(self.tmp.name)/'test.sqlite').test_client()

    def call(self,action,token='',status=200,**data):
        r=self.c.post('/api/'+action,json=data,headers={'Authorization':'Bearer '+token})
        self.assertEqual(r.status_code,status,r.get_json())
        return r.get_json()

    def register(self,name,role='parent'):
        return self.call('register',name=name,password='test-password-12345',role=role)['token']

    def test_pairing(self):
        parent=self.register('family')
        doctor=self.register('doctor','specialist')
        other=self.register('doctor2','specialist')
        outsider=self.register('family2')
        for name in ('أ','ب'):
            self.call('create',parent,name=name,age=4)
        cid=self.call('list',parent)['children'][0]['id']
        self.call('save',parent,id=cid,rows=[{'id':'bike','answer':1}],role='specialist')
        self.call('invite',outsider,403,id=cid,name='doctor')
        self.call('save',doctor,403,id=cid,rows=[{'id':'bike','answer':1}])
        code=self.call('invite',parent,id=cid,name='doctor')['code']
        self.call('accept',other,400,code=code)
        self.assertFalse(self.call('list',doctor)['children'])
        self.call('accept',doctor,code=code)
        self.call('accept',doctor,400,code=code)
        records=self.call('list',doctor)['children']
        self.assertEqual(len(records),1)
        self.assertEqual(records[0]['sessions'][0]['role'],'ولي الأمر')
        self.call('plan',parent,403,id=cid,note='x')
        self.call('plan',doctor,id=cid,plan=['drum'],goal=4)
        self.call('plan',doctor,id=cid,note='private')
        self.call('save',doctor,id=cid,rows=[{'id':'drum','answer':2}])
        file=self.call('list',parent)['children'][0]
        self.assertNotIn('notes',file)
        self.assertEqual(file['plan'],['drum'])
        self.assertEqual(len(file['sessions']),2)
        self.call('revoke',parent,id=cid)
        self.assertFalse(self.call('list',doctor)['children'])
        self.call('plan',doctor,403,id=cid,note='x')
        self.call('save',doctor,403,id=cid,rows=[{'id':'bike','answer':1}])
        code=self.call('invite',parent,id=cid,name='doctor2')['code']
        with patch('app.time.time',return_value=__import__('time').time()+901):
            self.call('accept',other,400,code=code)
        self.call('revoke',parent,id=cid)
        self.call('accept',other,400,code=code)

    def test_login(self):
        self.call('list',status=401)
        original=self.register('demo_test')
        self.call('login',status=401,name='demo_test',password='incorrect-password')
        self.call('logout',original)
        self.call('list',original,401)
        session=self.call('login',name='demo_test',password='test-password-12345',role='specialist')
        self.assertEqual(session['role'],'parent')
        self.assertFalse(self.call('list',session['token'])['children'])
