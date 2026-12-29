#!/usr/bin/env python3
"""Draw the generated ground in the picture's own projection, to lay beside it."""
import json, os, sys
import numpy as np
from PIL import Image
import plan
from scipy import ndimage as nd
d = os.path.join(plan.ROOT, 'way', 'map')
L = json.load(open(d+'/land.json')); Wt = json.load(open(d+'/water.json'))
W, H = L['w'], L['h']
g = np.fromfile(d+'/ground.bin', '<u2').reshape(H, W)/65535*(L['high']-L['low'])+L['low']
p = np.fromfile(d+'/paint.bin', 'u1').reshape(H, W, 4)/255
K = 4
G = nd.zoom(g, K, order=1); PT = nd.zoom(p, (K, K, 1), order=1)
h2, w2 = G.shape
zz, xx = np.mgrid[0:h2, 0:w2]
xx = xx*(W-1)/(w2-1)+L['x0']; zz = zz*(H-1)/(h2-1)+L['z0']
s = np.gradient(G, axis=1)*K, np.gradient(G, axis=0)*K
n = np.stack([-s[0], np.ones_like(G), -s[1]], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
light = np.clip((n*np.array([-.5, .65, -.4])/np.linalg.norm([.5, .65, .4])).sum(-1), 0, 1)
def C(*a): return np.array(a, float)
col = np.broadcast_to(C(96, 125, 62), G.shape+(3,)).copy()
def mix(c, a): global col; col = col*(1-a[..., None])+c*a[..., None]
sl = np.hypot(*s)
ss = lambda a, b, v: (lambda t: t*t*(3-2*t))(np.clip((v-a)/(b-a), 0, 1))
mix(C(60, 140, 50), PT[..., 1]); mix(C(150, 140, 120), ss(52, 66, G)*(1-PT[..., 2])); mix(C(240, 240, 245), ss(80, 92, G)*(1-PT[..., 2]))
mix(C(140, 110, 90), PT[..., 2]); mix(C(118, 104, 60), PT[..., 3]); mix(C(120, 105, 92), ss(.9, 1.5, sl)); mix(C(225, 200, 145), PT[..., 0])
wet = np.zeros(G.shape); surf = np.full(G.shape, -99.)
from scipy.spatial import cKDTree
Q = np.c_[xx.ravel(), zz.ravel()]
r = np.array(Wt['river']); dd, i = cKDTree(r[:, :2]).query(Q); dd = dd.reshape(G.shape); i = i.reshape(G.shape)
a = (dd < r[i, 3]+3); surf[a] = r[i, 2][a]
for k, v in Wt['streams'].items():
    v = np.array(v); dd, i = cKDTree(v[:, :2]).query(Q); a = dd.reshape(G.shape) < 3.2; surf[a] = np.maximum(surf, v[i, 2].reshape(G.shape))[a]
for q in Wt['still']:
    a = np.hypot((xx-q['x'])/q['rx'], (zz-q['z'])/q['rz']) < 1; surf[a] = np.maximum(surf[a], q['y'])
a = PT[..., 3] > .4; surf[a] = np.maximum(surf[a], 0)
a = (zz < 92) & (zz > 14) & (xx > 192) & (xx < 234); surf[a] = 60
a = (zz > 88) & (zz < 133) & (xx > 192) & (xx < 234) & (G < 36); surf[a] = 34
dep = surf-G; w = dep > 0
wc = C(120, 185, 200)*(1-ss(.1, 1.1, dep))[..., None]+C(35, 110, 145)*ss(.1, 1.1, dep)[..., None]
sw = PT[..., 3] > .5; wc[sw] = (C(120, 150, 130)*(1-ss(.4, .9, dep))[..., None]+C(50, 85, 80)*ss(.4, .9, dep)[..., None])[sw]
col = np.where(w[..., None], wc, col*(.35+.95*light[..., None]))
Gs = np.where(w, surf, G)
px = (473.54+3.31433*xx).round().astype(int); py = (299.35+3.32232*zz-2*Gs)
img = np.zeros((1932, 1910, 3))+C(16, 32, 30)
from PIL import ImageDraw
m = Image.new('L', (W*K, H*K)); ImageDraw.Draw(m).polygon([((a-L['x0'])*K, (b-L['z0'])*K) for a, b in L['outline']], fill=1)
show = np.asarray(m.resize((w2, h2)))>0
if '--all' in sys.argv: show[:] = True
for row in range(h2):
    x = px[row]; ok = (x >= 0) & (x < 1909) & show[row]
    y = py[row]
    ylow = py[min(row+1, h2-1)]
    for off in range(0, 26):
        yy = (y+off).round().astype(int)
        o = ok & (yy >= 0) & (yy < 1932) & ((off < 2) | (yy < ylow+1))
        img[yy[o], x[o]] = col[row][o]
im = Image.fromarray(img.clip(0, 255).astype('u1')); im.save('/tmp/w/mine.png')
ref = Image.open('/tmp/w/ref.png')
c = Image.new('RGB', (3820, 1932)); c.paste(ref, (0, 0)); c.paste(im, (1910, 0)); c.save('/tmp/w/side.png')
