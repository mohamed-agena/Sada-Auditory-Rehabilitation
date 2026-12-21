"""Local presentation server for Sada. Only compiled web assets are served."""
from pathlib import Path
from http.server import ThreadingHTTPServer,SimpleHTTPRequestHandler
import os,subprocess,urllib.request,webbrowser,sys
from server.start import ensure
ensure()
folder=Path(__file__).resolve().parent/'build'/'web'
url='http://127.0.0.1:8765/'
def show():
    if '--quiet' in sys.argv: return
    if os.name=='nt':os.startfile('microsoft-edge:'+url)
    else:webbrowser.open(url)
if not (folder/'main.dart.js').is_file():
    subprocess.run(['flutter.bat' if os.name=='nt' else 'flutter','build','web','--no-web-resources-cdn','--no-wasm-dry-run','--no-tree-shake-icons'],cwd=folder.parent.parent,check=True)
class Files(SimpleHTTPRequestHandler):
    def __init__(self,*args,**kwargs):super().__init__(*args,directory=str(folder),**kwargs)
    def end_headers(self):
        self.send_header('Cache-Control','no-store')
        super().end_headers()
    def list_directory(self,path):self.send_error(404)
    def log_message(self,*args):pass
class LocalServer(ThreadingHTTPServer):
    allow_reuse_address=False
try: server=LocalServer(('127.0.0.1',8765),Files)
except OSError:
    if 'صدى' not in urllib.request.urlopen(url,timeout=3).read().decode():raise
    print('Sada:',url,flush=True)
    if '--quiet' in sys.argv:
        import time
        time.sleep(1)
    show()
else:
    print('Sada:',url,'  Ctrl+C to stop',flush=True)
    show()
    try:server.serve_forever()
    except KeyboardInterrupt:pass
    finally:server.server_close()
