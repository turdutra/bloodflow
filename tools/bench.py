#!/usr/bin/env python3
"""Measures BloodFlow on generated files, never on a real library.
Usage: tools/bench.py NEW_EMPTY_FOLDER [files ...]     (default 1000 10000 50000)
Build first: blood build bloodflow.main -o build/bloodflow"""
import atexit, functools, json, os, pathlib, re, signal, sqlite3, statistics, subprocess, sys, time, urllib.request
print = functools.partial(print, flush=True)
signal.signal(signal.SIGTERM, lambda *_: sys.exit('stopped'))
ROOT = pathlib.Path(__file__).resolve().parent.parent
HERE = pathlib.Path(sys.argv[1]).resolve(); HERE.mkdir(parents=True, exist_ok=True)
if any(HERE.iterdir()): sys.exit('give a new, empty folder')
SIZES = [int(x) for x in sys.argv[2:]] or [1000, 10000, 50000]
TICK = os.sysconf('SC_CLK_TCK')

class Server:
    def __init__(s, folder, port, **env):
        s.url = f'http://127.0.0.1:{port}'; s.log = open(folder / 'server.log', 'a'); t = time.time()
        s.p = subprocess.Popen([os.environ.get('BF_BENCH', ROOT / 'build/bloodflow')], stdout=s.log, stderr=s.log, env={**os.environ, 'PATH': f'{ROOT}/build:' + os.environ['PATH'], 'BF_DATA': str(folder / 'data'), 'BF_PORT': str(port), **env})
        atexit.register(s.p.terminate)
        while True:
            try: s.get('state'); break
            except OSError: time.sleep(0.01)
        s.start = time.time() - t
    def ask(s, path, body=None):
        r = urllib.request.Request(f'{s.url}/api/{path}', None if body is None else json.dumps(body).encode(), {'x-bloodflow': '1'})
        with urllib.request.urlopen(r, timeout=120) as f: return f.read()
    def get(s, path): return json.loads(s.ask(path))
    def counts(s): return {x['status']: x['files'] for x in s.get('state')['counts']}
    def mem(s, what='VmRSS'): return int(re.search(what + r':\s+(\d+)', open(f'/proc/{s.p.pid}/status').read())[1]) / 1024
    def cpu(s):
        f = open(f'/proc/{s.p.pid}/stat').read().rsplit(')', 1)[1].split(); return (int(f[11]) + int(f[12])) / TICK
    def quiet(s, limit=600):
        """Waits until the server has been idle for three seconds; returns the processor time it used."""
        a = s.cpu(); last = a; end = time.time() + limit
        while time.time() < end:
            time.sleep(3); now = s.cpu()
            if now - last < 0.06: break
            last = now
        return now - a
    def flow(s, name, steps):
        doc = {'nodes': [{'id': str(i), 'kind': k, 'config': c} for i, (k, c) in enumerate(steps)], 'edges': [{'from': str(i), 'out': 1, 'to': str(i + 1)} for i in range(len(steps) - 1)]}
        return json.loads(s.ask('flows', {'id': 0, 'name': name, 'doc': json.dumps(doc)}))['id']
    def library(s, path, flow, ext, **more):
        return json.loads(s.ask('libraries', {'id': 0, 'name': path.name, 'path': str(path), 'flow_id': flow, 'enabled': True, 'extensions': ext, 'settle_s': 0, 'scan_s': 100000, **more}))['id']
    def until(s, done, limit=3600, every=0.05):
        t = time.time()
        while not done(s.counts()):
            if time.time() - t > limit: sys.exit('it took too long')
            time.sleep(every)
        return time.time() - t
    def stop(s): s.p.terminate(); s.p.wait()

def speed(s, path, n=30):
    t = []
    for _ in range(n): a = time.time(); size = len(s.ask(path)); t.append((time.time() - a) * 1000)
    return f'{statistics.median(t):.1f} ms (worst {max(t):.1f}, {size / 1024:.0f} KB)'

def many(n, port):
    d = HERE / f'many-{n}'; lib = d / 'lib'
    for i in range(n):
        if i % 100 == 0: (lib / f'show {i // 100}').mkdir(parents=True)
        (lib / f'show {i // 100}' / f'episode {i}.mkv').write_bytes(b'x')
    s = Server(d, port); s.quiet(); print(f'\n## {n} files (machine load {os.getloadavg()[0]:.0f})\nidle, nothing added yet: {s.mem():.1f} MB')
    s.ask('pause', {}); f = s.flow('log', [('input.file', {}), ('tool.log', {'text': '{file.Name}'})])
    s.library(lib, f, 'mkv'); u = s.cpu(); t = s.until(lambda c: c.get('queued', 0) >= n); print(f'first scan: {t:.1f} s, {s.cpu() - u:.1f} s of processor time')
    s.quiet(); print(f'memory after it: {s.mem():.1f} MB (peak {s.mem("VmHWM"):.1f}); database {sum(x.stat().st_size for x in (d / "data").glob("bloodflow.db*")) / 1e6:.1f} MB')
    s.ask('scan', {}); print(f'scan with nothing new: {s.quiet():.2f} s of processor time')
    for p in ('state', 'files/all', 'report'): print(f'/{p}: {speed(s, p)}')
    s.stop()
    # As after months of work: most files are done, and the rest still waits.
    c = sqlite3.connect(d / 'data/bloodflow.db'); c.execute("UPDATE files SET status = 'done', finished = 1700000000 + id, size_after = 1 WHERE id <= ?", (n * 7 // 10,)); c.commit(); c.close()
    s = Server(d, port); print(f'/state with most files done: {speed(s, "state")}'); print(f'start with this database: {s.start:.2f} s'); s.quiet()
    # The rest of a run without any real work: claiming, logging, recording.
    s.ask('resume', {}); k = min(n, 2000); a = s.counts().get('done', 0); u = s.cpu(); t = time.time(); s.until(lambda c: c.get("done", 0) >= min(a + k, n), every=0.5); t = time.time() - t; u = s.cpu() - u; done = s.counts()['done'] - a
    print(f'files through a flow that does nothing: {done / t:.0f} per second, {t / done * 1000:.1f} ms each, {u / done * 1000:.1f} ms of processor time'); s.ask('pause', {}); s.stop()

def encode(port):
    d = HERE / 'encode'; lib = d / 'lib'; lib.mkdir(parents=True); clip = d / 'clip.mkv'; secs = 60
    subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi', '-i', f'testsrc2=size=1920x1080:rate=24:duration={secs}', '-f', 'lavfi', '-i', f'sine=duration={secs}', '-vf', 'noise=alls=3:allf=t', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '21', '-c:a', 'aac', clip], check=True)
    print(f'\n## One encode ({secs} s of 1080p, {clip.stat().st_size / 1e6:.0f} MB, H.264 to HEVC; machine load {os.getloadavg()[0]:.0f})')
    gpu = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi', '-i', 'color=size=256x256:duration=0.1', '-c:v', 'hevc_nvenc', '-f', 'null', '-'], capture_output=True).returncode == 0
    s = Server(d, port); s.quiet()
    for device, preset in ([('nvidia', 'p5')] if gpu else []) + [('cpu', 'veryfast')]:
        for check in ('yes', 'no'):
            name = f'{device}-{check}'; sub = lib / name; sub.mkdir(); subprocess.run(['cp', '--reflink=never', clip, sub / 'a.mkv'], check=True)
            f = s.flow(name, [('input.video', {}), ('ff.start', {}), ('ff.video', {'device': device, 'preset': preset, 'quality': '28'}), ('ff.run', {'decode': check}), ('file.replace', {})])
            done = s.counts().get('done', 0); s.library(sub, f, 'mkv'); s.until(lambda c: c.get('done', 0) > done or c.get('failed', 0)); row = [x for x in s.get('files/all') if name in x['path']][0]
            if row['status'] != 'done': sys.exit(row['reason'])
            log = s.ask(f'files/{row["id"]}/log').decode(); T = [(float(m[1]) * 3600 + float(m[2]) * 60 + float(m[3]), m[4]) for m in re.finditer(r'T(\d+):(\d+):([\d.]+)Z (.*)', log)]
            start = next(t for t, x in T if x.startswith('ffmpeg ') and '-c:0' in x); ready = next((t for t, x in T if x.startswith('checking')), None) or next(t for t, x in T if x.startswith('made'))
            made = next(t for t, x in T if x.startswith('made')); end = T[-1][0]
            print(f'{device}, full check {check}: {end - T[0][0]:.1f} s in all: encode {ready - start:.1f}, check {made - ready:.1f}, the rest {end - T[0][0] - (made - start):.1f}. Server memory {s.mem():.1f} MB')
    s.stop()

print(f'BloodFlow {subprocess.run(["git", "-C", ROOT, "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()}, {os.cpu_count()} cores')
for i, n in enumerate(SIZES): many(n, 19500 + i)
encode(19520)
