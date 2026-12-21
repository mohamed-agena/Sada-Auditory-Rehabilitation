"""Start the local account service only when needed."""
from pathlib import Path
import json
import os
import subprocess
import sys
import time
from urllib.request import urlopen

def alive():
    try:
        with urlopen('http://127.0.0.1:8789/api/health',timeout=0.6) as r:
            return json.load(r).get('service')=='sada-local-v1'
    except (OSError, ValueError):
        return False

def ensure():
    if alive():
        return
    opts={'creationflags':subprocess.CREATE_NO_WINDOW} if os.name=='nt' else {'start_new_session':True}
    p=subprocess.Popen([sys.executable,str(Path(__file__).with_name('app.py'))],
                       stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,**opts)
    for _ in range(25):
        time.sleep(.2)
        if alive():
            return
        if p.poll() is not None:
            break
    raise RuntimeError('Cannot start account service. Run python server/app.py for details.')

if __name__=='__main__':
    ensure()
