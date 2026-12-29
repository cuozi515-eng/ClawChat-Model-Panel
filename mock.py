from http.server import BaseHTTPRequestHandler,HTTPServer
from threading import Thread
import subprocess,json
class Handler(BaseHTTPRequestHandler):
 def send(self,b):
  self.send_response(200);self.send_header('Content-Type','application/json');self.end_headers();self.wfile.write(json.dumps(b).encode())
 def do_GET(self):
  assert self.path=='/v1/models'
  assert (self.headers.get('Authorization')=='Bearer local-test-key' or self.headers.get('x-api-key')=='local-test-key' or self.headers.get('x-goog-api-key')=='local-test-key')
  self.send({'data':[{'id':'demo'}],'models':[{'name':'models/demo'}]})
 def do_POST(self):
  req=json.loads(self.rfile.read(int(self.headers['Content-Length'])))
  assert 'Reply only OK' in str(req)
  self.send({'/v1/chat/completions':{'choices':[{'message':{'content':'OK'}}]},'/v1/responses':{'output':[{'content':[{'text':'OK'}]}]},'/v1/messages':{'content':[{'text':'OK'}]},'/v1/models/demo:generateContent':{'candidates':[{'content':{'parts':[{'text':'OK'}]}}]}}[self.path])
server=HTTPServer(('127.0.0.1',0),Handler)
Thread(target=server.serve_forever,daemon=True).start()
subprocess.run(['Verify.exe','http://127.0.0.1:%d/v1'%server.server_port],check=True,timeout=100)

