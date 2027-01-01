# сервер как GitHub Pages (gzip, куски по Range: сжатый кусок — от сжатого файла, поэтому мусор), с искусственными обрывами: srv.py dir port [flaky|safari]; safari — куски всегда сжаты
import http.server,sys,random,gzip,os,re
D,P,F=sys.argv[1],int(sys.argv[2]),len(sys.argv)>3 and sys.argv[3]=='flaky'; SF=len(sys.argv)>3 and sys.argv[3]=='safari'; random.seed(4); Z={}; C={}
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s,*a,**k): super().__init__(*a,directory=D,**k)
    def log_message(s,*a): pass
    def do_GET(s):
        f=D+s.path.split('?')[0]
        if f.endswith('.bin') and os.path.exists(f):
            if f not in Z: Z[f]=gzip.compress(open(f,'rb').read(),1)
            r=re.match(r'bytes=(\d+)-(\d+)',s.headers.get('Range') or ''); z=SF or 'gzip' in (s.headers.get('Accept-Encoding') or ''); b=Z[f] if z else open(f,'rb').read(); bad=F and random.random()<.35
            s.send_response(206 if r else 200); s.send_header('Content-Type','application/octet-stream')
            if z: s.send_header('Content-Encoding','gzip')
            if r: s.send_header('Content-Range',f'bytes {r[1]}-{r[2]}/{len(b)}'); b=b[int(r[1]):int(r[2])+1]
            C[s.headers.get('Accept-Encoding'),bool(r),bad]=C.get((s.headers.get('Accept-Encoding'),bool(r),bad),0)+1; print(C,file=sys.stderr,flush=True)
            s.send_header('Content-Length',str(len(b))); s.end_headers()
            try: s.wfile.write(b[:len(b)//3] if bad else b); s.wfile.flush()
            except OSError: pass
            if bad: s.connection.close()
            return
        super().do_GET()
http.server.ThreadingHTTPServer(('',P),H).serve_forever()
