# сервер как GitHub Pages (gzip), с искусственными обрывами: srv.py dir port [flaky]
import http.server,sys,random,gzip,os
D,P,F=sys.argv[1],int(sys.argv[2]),len(sys.argv)>3; random.seed(4); Z={}
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s,*a,**k): super().__init__(*a,directory=D,**k)
    def log_message(s,*a): pass
    def do_GET(s):
        f=D+s.path.split('?')[0]
        if f.endswith('.bin') and os.path.exists(f):
            if f not in Z: Z[f]=gzip.compress(open(f,'rb').read(),1)
            b=Z[f]; bad=F and random.random()<.35
            s.send_response(200); s.send_header('Content-Type','application/octet-stream'); s.send_header('Content-Encoding','gzip'); s.send_header('Content-Length',str(len(b))); s.end_headers()
            try: s.wfile.write(b[:len(b)//3] if bad else b); s.wfile.flush()
            except OSError: pass
            if bad: s.connection.close()
            return
        super().do_GET()
http.server.ThreadingHTTPServer(('',P),H).serve_forever()
