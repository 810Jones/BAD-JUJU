#!/usr/bin/env python3
"""Shape the whole map as one continuous ground.

Reads the traced picture (plan.py) and writes way/map/:
  ground.bin  float32 heights, 1 m apart, row by row (x east, then z south)
  water.bin   float32 water surface on the same grid, -99 where there is none
  paint.bin   four bytes a cell: trail, jungle, burned rock, swamp mud
  water.json  river and stream lines, still water, the falls
  land.json   grid size, height scale, named places, trails, boundary
Run: python3 tools/map/build.py     (needs numpy, scipy, pillow)
"""
import os
import json, os
import numpy as np
from scipy import ndimage as nd
from scipy.interpolate import RBFInterpolator, PchipInterpolator, griddata
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw
import plan
from plan import PLACES, LAYOUT, to_plan

X0, Z0, W, H = -136, -24, 553, 505          # metres, 1 m grid
LOW, HIGH = -20.0, 180.0
xs, zs = np.arange(W)+X0, np.arange(H)+Z0
X, Z = np.meshgrid(xs, zs)
P = np.c_[X.ravel(), Z.ravel()].astype(float)

def ss(a, b, v):
    t = np.clip((v-a)/(b-a), 0, 1)
    return t*t*(3-2*t)

def dense(l, step=.5):
    """Round a traced line through its own points and sample it finely."""
    l = np.asarray(l, float)
    run = np.r_[0, np.cumsum(np.hypot(*np.diff(l[:, :2], axis=0).T))]
    t = np.arange(0, run[-1]+step, step).clip(0, run[-1])
    cols = [PchipInterpolator(run, l[:, k])(t) for k in range(l.shape[1])]
    s = np.stack(cols, 1)
    k = 6                                    # light smoothing takes the corners off
    pad = np.pad(s, ((k, k), (0, 0)), 'edge')
    out = nd.uniform_filter1d(pad, 2*k+1, axis=0)[k:-k]
    out[0], out[-1] = s[0], s[-1]
    return out

def field(l):
    d, i = cKDTree(l[:, :2]).query(P)
    return d.reshape(H, W), i.reshape(H, W)

def blob(px, py, hw, hh, h):
    """Soft distance (0 centre, 1 edge) of an ellipse traced on the picture."""
    cx, cz = to_plan(px, py, h)
    ang = np.arctan2(Z-cz, X-cx)
    wob = 1+.13*np.sin(ang*3+px)+.08*np.sin(ang*5+py)
    return np.hypot((X-cx)/(hw/3.31433), (Z-cz)/(hh/3.32232))/wob

def poly(points):
    im = Image.new('L', (W*2, H*2))
    ImageDraw.Draw(im).polygon([((x-X0+.5)*2, (z-Z0+.5)*2) for x, z in points], fill=255)
    return np.asarray(im.resize((W, H), Image.BOX))/255.

def signed(mask):
    m = mask > .5
    return nd.distance_transform_edt(~m)-nd.distance_transform_edt(m)

# --- relief borrowed from the game's own CC0 mountain scan (ambientCG Terrain 002) ---
def scan():
    v = np.array([l.split()[1:4] for l in open(os.path.join(plan.ROOT, 'way', 'Terrain002.obj')) if l.startswith('v ')], float)
    g = np.linspace(-2450, 2450, 700)
    gx, gz = np.meshgrid(g, g)
    return griddata(v[:, [0, 2]], v[:, 1], (gx, gz), 'linear', fill_value=v[:, 1].mean())
S = scan()
def relief(scale, sigma, shift=(0, 0), turn=0.0):
    """Scan detail finer than sigma samples, mirrored so it never shows an edge. About -1..1."""
    d = S-nd.gaussian_filter(S, sigma)
    d /= np.percentile(np.abs(d), 97)
    c, s = np.cos(turn), np.sin(turn)
    u, w = (X*c-Z*s)*scale+shift[0], (X*s+Z*c)*scale+shift[1]
    return nd.map_coordinates(d, [w, u], order=1, mode='mirror').clip(-1.3, 1.3)

trails = {k: dense(plan.line(v)) for k, v in plan.TRAILS.items()}
streams = {k: dense(plan.line(v)) for k, v in plan.STREAMS.items()}
river = dense(np.array([[213., 112., 34.]]+[[r[0], r[1], r[2]] for r in LAYOUT['river']]))
# The picture rounds the river's bends more than its control points do.
river = np.c_[nd.gaussian_filter1d(river[:, :2], 9, axis=0, mode='nearest'), river[:, 2]]
run = np.r_[0, np.cumsum(np.hypot(*np.diff(river[:, :2], axis=0).T))]
river[:, 2] = np.minimum.accumulate(river[:, 2])

# --- broad shape: a surface through every height the map gives --------------------------
ctl = []
def pin(x, z, h): ctl.append((x, z, h))
for name, (x, h, z) in PLACES.items():
    if name in ('Farangi', 'Miklat', 'Miklat • lower level', 'Lift', 'Bolan', 'Mapal', 'Agam'): continue
    pin(x, z, h)
for k, l in trails.items():
    for p in l[::16]:
        if k in ('foggy_pass',) and p[1] > 100: continue
        pin(*p)
for l in streams.values():
    for p in l[::20]: pin(p[0], p[1], p[2]+1.3)
for p in river[::24]:
    if p[1] > 150 and p[0] > 14: pin(p[0], p[1], p[2]+1.6)
for x, z, h in [
    # west jungle terrace, higher than the river it drops to
    (4,120,40),(4,150,34),(4,180,27),(4,210,20),(4,240,13),(60,150,28),(62,175,24),(58,200,19),(56,220,15),(52,240,11),(70,300,5),(75,330,4.5),(60,350,4),
    # south jungle and forest floor
    (60,440,3.5),(90,430,4),(120,460,6),(40,458,2.5),(75,405,4.5),(160,460,11),(200,460,12),(240,460,11.5),(290,460,14),(330,455,13),(380,455,12),(395,430,12),(395,380,11),(395,345,10.5),(395,270,13),(395,250,15),
    (330,275,14),(360,280,13),(310,330,12),(330,310,11.5),(235,320,11),(205,330,10),(150,320,9.5),(140,300,9),(165,300,10),(195,300,10),(160,275,11.5),(180,205,18),(200,240,14),(165,215,15),(170,190,19),(190,170,24),
    (250,225,15),(270,200,19),(262,190,20),(240,205,18),(300,262,15.5),(340,258,15.5),(380,256,16),
    # north terrace under the mountain cliff
    (100,110,43),(130,95,43),(150,92,42),(180,110,37),(185,140,33),(120,120,39),(80,110,42),(20,100,44),(150,150,29),(170,160,27),(110,160,28),(90,160,28.5),
    (80,185,9),(140,180,10),(155,200,9.5),(112,172,8.5),
    # the mountain valley that feeds the falls, and the high ground around it
    (200,30,68),(206,45,64),(212,60,62),(214,75,61.5),(226,90,58),(4,60,58),(30,50,62),(30,20,70),(100,70,62),(140,60,68),(170,55,70),(180,75,64),
    (330,60,84),(360,60,80),(390,70,74),(390,20,90),(340,20,100),(10,0,66),(80,0,78),(140,0,88),(220,-10,96),(280,0,110),(330,0,104),(390,-10,92),
]: pin(x, z, h)
ctl = np.array(ctl)
_, keep = np.unique((ctl[:, :2]/3).round(), axis=0, return_index=True)
ctl = ctl[keep]
sw_x = X[::4, ::4]; sw_z = Z[::4, ::4]
rbf = RBFInterpolator(ctl[:, :2], ctl[:, 2], neighbors=40, smoothing=6, kernel='linear')
coarse = rbf(np.c_[sw_x.ravel(), sw_z.ravel()]).reshape(sw_x.shape)
g = nd.map_coordinates(nd.gaussian_filter(coarse, .8), [(Z-Z0)/4, (X-X0)/4], order=1, mode='nearest')

on_trail = np.full((H, W), 1e9)
trail_h = np.zeros((H, W))
for l in trails.values():
    d, i = field(l)
    near = d < on_trail
    on_trail[near] = d[near]
    trail_h[near] = l[i, 2][near]

# --- the cliff between the forest and Harim, broken at the Gate House ---------------------
lip = [to_plan(px, py, 45) for px, py in [(440,490),(520,508),(560,490),(610,455),(652,446)]]
lip2 = [to_plan(px, py, 45) for px, py in [(684,446),(760,476),(830,482),(890,505),(930,508),(965,480),(1000,450),(1040,480),(1075,520),(1105,590),(1118,640)]]
def over_cliff(edge):
    e = dense(np.c_[np.array(edge), np.zeros(len(edge))])
    d, i = field(e)
    t = np.gradient(e[:, :2], axis=0)[i]
    side = t[..., 0]*(Z-e[i, 1])-t[..., 1]*(X-e[i, 0])
    return np.where(side < 0, d, -d)*1.0, ss(1.0, .86, i/len(e))
rock = relief(1.5, 14, (90, 130), .4)
fine = relief(3.1, 5, (20, 400), 1.1)
north = 1-ss(52, 96, Z)
cl1, _ = over_cliff(lip); cl2, fade2 = over_cliff(lip2)
up = np.zeros((H, W))
for c, m, f in ((cl1, X < 60, 1), (cl2, X >= 58, fade2)):
    e = c+rock*2.2
    up = np.maximum(up, np.where(m, ss(-1, 4.5, e)*(1-ss(26, 60, e))*f, 0))
g += 13*up*ss(5, 15, on_trail)

# --- Harim: peaks away from the passes ---------------------------------------------------
big = relief(.62, 60, (300, 260), .25)
open_ = ss(4, 26, on_trail)
stream_v = np.hypot((X-(207+(Z-60)*.09))/1.0, 0)
valley = 1-ss(20, 34, stream_v)*1.0
valley *= (1-ss(84, 96, Z))*ss(10, 22, Z)
high = np.maximum(1-ss(40, 88, Z), ss(296, 318, X)*(1-ss(80, 100, Z)))
g += high*open_*(1-valley)*(9+30*np.clip(big*.75+.35, 0, 1.4)+7*rock+2.2*fine)
g += high*ss(24, -12, Z)*(24+16*np.clip(big, -.5, 1))*open_
# lowlands get a gentle roll
g += (1-high)*ss(3, 14, on_trail)*(1.5*relief(.5, 40, (10, 90), .9)+.35*fine)

# --- escarpment above the clan's river loop, and the west jungle bank -----------------------
rd, ri = field(river)
rz = river[ri, 2]

# --- Kamena: the burned mesa and the ravine cut into it --------------------------------------
mesa_px = [(1392,640),(1372,740),(1385,830),(1430,905),(1490,960),(1560,985),(1650,950),(1740,880),(1788,790),(1798,690),(1790,600),(1765,530),(1700,470),(1610,444),(1540,452),(1500,480),(1455,520),(1415,570)]
mesa = signed(poly([to_plan(a, b, 70) for a, b in mesa_px]))
mesa = nd.gaussian_filter(mesa, 1.5)
wall = mesa+rock*2.4+fine*.7
top = 70+.7*relief(.6, 30, (50, 60), .2)+np.clip(-mesa-20, 0, 30)*.02
joins = (1-ss(10, 17, np.hypot((X-309)*1.0, np.maximum(Z-97, 0)*.8)))*(Z < 112)   # Foggy Pass meets the lip
k = 1-ss(-1.0, 5.5, wall)
k = np.maximum(k*(1-joins), 0)
g = np.where(joins > 0, g*joins+(g*(1-k)+top*k)*(1-joins), g*(1-k)+np.maximum(top, 0)*k)
fp, fi = field(trails['foggy_pass'])
# a gully under the lip west of the pass, so the pass is the only way off the heights
g = g-13*ss(.5, 5.0, wall)*ss(20, 9, wall)*(X < 306)*ss(5.5, 10, fp)*ss(136, 122, Z)*ss(80, 86, Z)
w = (1-ss(3.5, 11, fp))
g = g*(1-w)+trails['foggy_pass'][fi, 2]*w

rim_px = [(1600,505),(1655,490),(1700,500),(1735,530),(1740,570),(1715,600),(1685,632),(1640,650),(1622,690),(1612,740),(1640,760),(1652,790),(1630,812),(1608,840),(1590,890),(1560,915),(1525,895),(1492,855),(1484,810),(1510,770),(1535,750),(1515,710),(1512,670),(1540,625),(1572,560)]
rim = nd.gaussian_filter(signed(poly([to_plan(a, b, 70) for a, b in rim_px])), 1.2)
rav = dense(np.array([[a, b, 30.] for a, b in LAYOUT['ravine']]))
vd, _ = field(rav)
# Zero at the foot of the wall (ten metres from the middle), one at the traced rim.
foot = vd-10.0
reach_ = np.maximum(-rim, 0)
t = np.clip(foot/np.maximum(foot+np.maximum(reach_, .01), .01), 0, 1)
t = np.where(foot < 0, 0, np.where(rim > 0, 1, t))
t = nd.gaussian_filter(t, .8)
steep = np.clip(ss(.05, .62, t+.10*rock*np.sin(np.pi*t)), 0, 1)      # sheer lower wall, broken rim
inside = (mesa < 3)
g = np.where(inside, 30+.25*fine*(1-steep)+(g-30)*steep, g)

# --- lakes, pool, sinkhole -----------------------------------------------------------------
def basin(cx, cz, rx, rz_, surface, depth, shore=4., lift=.7, wob=.06):
    global g
    ang = np.arctan2(Z-cz, X-cx)
    r = np.hypot((X-cx)/rx, (Z-cz)/rz_)/(1+wob*np.sin(ang*3+1)+wob*.6*np.sin(ang*5))
    m = (r-1)*min(rx, rz_)
    bank = np.where(m > 0, np.maximum(surface+lift*ss(0, 2.5, m), surface+lift+(g-surface-lift)*ss(1.5, shore+4, m)), surface-depth*ss(.6, -5, m)+lift*ss(-.6, 1, m)*0)
    k = ss(shore+5, shore, m)
    g = g*(1-k)+bank*k
    return m
lake = basin(339, 395, 29.5, 17.5, 10.0, 1.3)
sink = np.hypot(X-352, Z-429)
sk = sink+rock*1.1
g = np.where(sink < 24, np.minimum(g, -2+15*ss(5.5, 12.5, sk)+np.where(sk > 12.5, 40, 0)), g)
# a slope down the north-west side so nobody is trapped
ramp = dense(np.array([[336, 421, 11.6], [341, 420, 9.5], [347, 419.5, 6.6], [353, 421.5, 3.2], [355, 426, 0], [352, 429, -1.8]]))
d, i = field(ramp); w = 1-ss(1.6, 3.4, d); g = g*(1-w)+ramp[i, 2]*w

# --- upper lake, the falls and the plunge pool ---------------------------------------------
up_edges = [(20, 200, 208), (30, 198, 211), (45, 197, 215), (60, 196.5, 221), (75, 196, 228), (86, 197, 229), (92, 198, 228)]
L = np.interp(Z, [e[0] for e in up_edges], [e[1] for e in up_edges])
R = np.interp(Z, [e[0] for e in up_edges], [e[2] for e in up_edges])
cx = (L+R)/2
half = (R-L)/2*ss(15, 26, Z)
off = np.abs(X-cx)-half
UP, POOL = 60.0, 34.0
LIPZ = 89.0+3.0*((X-212)/15.0)**2*-1            # the lip bows south in the middle
k = ss(9, 3, off)*(Z < LIPZ+1)*(Z > 13)
g = g*(1-k)+np.where(off > 0, np.maximum(UP+.8, g*ss(0, 8, off)+(UP+.8)*(1-ss(0, 8, off))), UP-1.4*ss(.5, -4, off))*k
pool = np.hypot((X-213)/17.5, (Z-109)/20.5)
pm = (pool-1)*17.5
south = Z > LIPZ
face = ss(0, 2.2, Z-LIPZ+rock*.5)
k = ss(9, 2, pm)*south
bed = np.where(pm > 0, np.maximum(POOL+1.0, POOL+1.0+(g-POOL-1.0)*ss(2, 9, pm)), POOL-1.5*ss(.4, -5, pm))
g = np.where(south, g*(1-k)+bed*k, g)
strip = (np.abs(X-212) < 17.5) & (Z > LIPZ) & (Z < 100)
g = np.where(strip, np.minimum(g, UP-1.2+(POOL-1.2-(UP-1.2))*face), g)

# --- river and streams ----------------------------------------------------------------------
wide = np.interp(run, [0, 15, 60, 200, 500, run[-1]], [3.4, 3.6, 4.6, 6.0, 6.8, 7.2])     # half width
def carve(l, half, depth, bank=1.0, shore=9.0, mask=None):
    global g
    d, i = field(l)
    hw = half[i] if np.ndim(half) else half
    m = d-hw-rock*.35
    surf = l[i, 2]
    high = np.maximum(g, surf+bank)
    side = surf+bank*ss(-.4, 1.8, m)+(high-surf-bank)*ss(1.2, shore, m)
    under = surf-depth*ss(.3, -hw*.65, m)
    out = np.where(m > 0, side, under)
    k = ss(shore+2, shore-1, m)
    if mask is not None: k = k*mask
    g = g*(1-k)+out*k
    return m
in_swamp_x = river[:, 0] > 8
last = np.argmax(~in_swamp_x) if (~in_swamp_x).any() else len(river)
rl = river[:last]; rhalf = wide[:last]
start = np.argmax(rl[:, 1] > 119)
rl, rhalf = rl[start:], rhalf[start:]
river_m = carve(rl, rhalf, 1.25, bank=1.1, shore=9, mask=ss(.5, 3, pm)+(Z > 126)*(1-ss(.5, 3, pm)))
for name, l in streams.items():
    if name == 'swamp_out': continue
    carve(l, 1.9, .55, bank=.7, shore=5, mask=ss(-1, .6, river_m))
pond_cells = []
for px, py, hw, hh, s, dep in plan.PONDS:
    r = blob(px, py, hw, hh, s)
    m = (r-1)*min(hw, hh)/3.3
    k = ss(6, 2.5, m)*ss(1.5, 4, on_trail)*ss(-1, 3, rd-9)
    out = np.where(m > 0, np.maximum(s+.45*ss(0, 1.5, m), s+.45+(g-s-.45)*ss(1, 6, m)), s-dep*ss(.3, -2, m))
    g = g*(1-k)+out*k

# --- Valtos: knee-deep flats, waist-deep channel, dry islands, a low bank to the jungle -------
sw_px = [(470,1128),(522,1130),(526,1160),(540,1200),(570,1262),(566,1290),(545,1330),(520,1345),(490,1380),(478,1420),(500,1470),(545,1500),(560,1530),(545,1580),(520,1625),(508,1660),(512,1720),(505,1770),(500,1900),(-200,1900),(-200,1050),(470,1050)]
swp = nd.gaussian_filter(signed(poly([to_plan(a, b, 1) for a, b in sw_px])), 1.2)+rock*.8
KNEE, WAIST = .45, 1.0
mud = np.full((H, W), -KNEE)+.10*relief(.9, 20, (70, 310), .5)
for a in plan.SWAMP_DRY:
    r = blob(*a, .5); mud = np.maximum(mud, -KNEE+(KNEE+.75)*ss(1.12, .62, r))
for a in plan.SWAMP_DEEP:
    r = blob(*a, 0); mud = np.minimum(mud, np.where(r < 1.2, -KNEE-(WAIST-KNEE)*ss(1.15, .7, r), 9))
rs = river[max(0, last-20):]
d, i = field(rs)
mud = np.minimum(mud, np.where(d < 11, -WAIST*ss(9.5, 5.5, d)+(-KNEE)*(1-ss(9.5, 5.5, d)), 9))
d, i = field(streams['swamp_out']); mud = np.where(d < 4, np.minimum(mud, -KNEE-.35*ss(3.2, 1.5, d)), mud)
ks = ss(1.8, -1.8, swp)
g = np.maximum(g, np.where((swp > 0) & (swp < 14) & (rd > 10), 1.1*ss(0, 3, swp), -99))
g = g*(1-ks)+mud*ks
d, i = field(streams['swamp_out'])
m = d-2.0; k = ss(6, 2, m)*(1-ks); g = g*(1-k)+np.where(m > 0, .5+(np.maximum(g, .5)-.5)*ss(0, 6, m), -.6)*k

# --- trails: level across, blended into the slope ---------------------------------------------
water_d = np.full((H, W), 1e9)
for l, hw in [(rl, 7.0)]+[(v, 2.4) for k, v in streams.items()]:
    water_d = np.minimum(water_d, field(l)[0]-hw)
for name, l in trails.items():
    d, i = field(l)
    h = l[i, 2]
    if name == 'swamp':
        k = ss(3.2, 1.5, d); g = np.maximum(g, -.28*k+(-9)*(1-k)); continue
    k = ss(6.5, 1.9, d)*ss(-.5, 3.0, water_d)*(ks < .5)
    g = g*(1-k)+h*k

# --- fords: where a trail meets water without a bridge the bed is shallow ----------------------
fords = []
def ford(x, z, r=5.0, wade=.45):
    global g
    dd = np.hypot(X-x, Z-z)
    s = rz if np.isscalar(rz) else rz
    d, i = field(rl); surf = rl[i, 2]
    k = ss(r+3, r, dd)*(d < 9)
    g = np.where(k > 0, g*(1-k)+np.maximum(g, surf-wade)*k, g)
    fords.append((x, z))
for x, z in [(100, 270), (249, 254), (140, 251.5), (30, 345)]: ford(x, z, 6)

# --- level ground ready for each named place ----------------------------------------------------
PADS = {'Miklat':6,'Pir':6,'Oplo':8,'Pyrgos':11,'Pezouli':5,'Thea':6,'Shaar':8,'Ptosi':9,'Dendro':15,'Naos':12,'Fylakas':8,'Telos':13,'Horvot':12,'Livadi':14,'Xylo':11,'Kfar':9,'Vythos':8,'Foggy Pass':4,'Campsite 1':6,'Campsite 2':6,'Farangi':7}
for n in plan.BENCHES: PADS[n] = 3
def pad(x, z, h, r, blend=6.0):
    global g
    d = np.hypot(X-x, Z-z)
    k = ss(r+blend, r, d)*ss(-1, 2, water_d if r > 4 or blend > 6 else water_d+3)
    g = g*(1-k)+h*k
for n, r in PADS.items():
    x, h, z = PLACES[n]; pad(x, z, h, r, 14.0 if n == 'South woods' else 9.0 if n == 'North park clearing' else 6.0 if r > 4 else 3.0)
pad(332, 424, 11.8, 6)      # story: the Army survey sign above the sinkhole
pad(plan.SCHOOL[0], plan.SCHOOL[2], plan.SCHOOL[1], 17, 7)
# the drain's mouth: a waist-deep cut from the school's bank into the swamp
cut_ = dense(np.array([[30, 405, -1.0], [20, 408, -1.0], [6, 412, -1.0], [-6, 414, -.5]]))
d, i = field(cut_); k = ss(4.2, 2.4, d); g = np.where(d < 5, g*(1-k)+np.minimum(g, cut_[i, 2])*k, g)

# the trail doubles back here and left a step where its two legs meet
k = ss(13, 6, np.hypot(X-270, Z-60)); g = g*(1-k)+nd.gaussian_filter(g, 3.5)*k

g = np.clip(g, LOW, HIGH)

# --- paint ------------------------------------------------------------------------------------
gz, gx = np.gradient(g)
slope = np.hypot(gx, gz)
trail_mask = ss(2.0, .8, on_trail+fine*.35)
# the picture's trails are broken where they are overgrown
jungle_px = [(0,1130),(0,440),(486,440),(560,500),(640,445),(700,440),(830,470),(835,520),(805,560),(805,610),(870,690),(860,800),(980,900),(1010,960),(990,1040),(930,1100),(940,1240),(950,1380),(960,1480),(1000,1560),(1010,1640),(960,1740),(930,1850),(480,1850),(480,1660),(560,1500),(480,1400),(560,1300),(486,1130),(400,1130)]
jungle = ss(5, -5, signed(poly([to_plan(a, b, 14) for a, b in jungle_px]))+rock*2)*(1-ks)
burn = ss(5, -1, mesa)
paint = np.stack([trail_mask, jungle, burn, np.maximum(ks, ss(.6, -.6, river_m)*0)], -1)

# --- water surface, as a grid ------------------------------------------------------------------
level = np.full((H, W), -99.0)
def fill(where, h):
    global level
    level = np.where(where & (level < -50), h, level)
fill((Z <= LIPZ+.5) & (Z > 13) & (off < 3), UP)
fill((Z > LIPZ+.5) & (pm < 2.5) & (rd > 0), POOL)
d, i = field(rl); fill(d < rhalf[i]+2.2, rl[i, 2])
for name, l in streams.items():
    d, i = field(l); fill(d < 3.6, l[i, 2])
fill(np.hypot((X-339)/33.5, (Z-395)/21.5) < 1, 10.0)
fill(np.hypot(X-352, Z-429) < 8, -1.2)
fill(ks > .02, 0.0)
for px, py, hw, hh, s_, dep in plan.PONDS: fill(blob(px, py, hw, hh, s_) < 1.45, s_)
# where the ground stands well clear the level is kept only as a margin for the shoreline
has = level > -50
_, near_i = nd.distance_transform_edt(~has, return_indices=True)
level_all = level[near_i[0], near_i[1]]

out = os.path.join(plan.ROOT, 'way', 'map'); os.makedirs(out, exist_ok=True)
g = np.round(g*64)/64                      # 1/64 m steps keep the file small once zipped
open(os.path.join(out, 'ground.bin'), 'wb').write(g.astype('<f4').tobytes())
open(os.path.join(out, 'paint.bin'), 'wb').write((paint*255).round().astype('u1').tobytes())
open(os.path.join(out, 'water.bin'), 'wb').write((np.round(np.where(nd.binary_dilation(has, iterations=2), level_all, -99)*64)/64).astype('<f4').tobytes())
r3 = lambda a: [[round(float(v), 2) for v in p] for p in a]
water = {'river': [r+[round(float(w), 2)] for r, w in zip(r3(rl[::4]), rhalf[::4])],
         'streams': {k: r3(v[::4]) for k, v in streams.items()},
         'still': [{'name': 'Agam', 'x': 339, 'z': 395, 'rx': 33, 'rz': 21, 'y': 10.0}, {'name': 'Bolan', 'x': 352, 'z': 429, 'rx': 8, 'rz': 8, 'y': -1.2}]
                  + [dict(name='pond%d' % n, x=round(to_plan(p[0], p[1], p[4])[0], 1), z=round(to_plan(p[0], p[1], p[4])[1], 1), rx=round(p[2]/3.31*1.35, 1), rz=round(p[3]/3.32*1.35, 1), y=p[4]) for n, p in enumerate(plan.PONDS) if p[4] > .01],
         'swamp': 0.0, 'upper': UP, 'pool': POOL, 'lip': [round(float(89-3*((x-212)/15)**2), 2) for x in range(196, 230)]}
json.dump(water, open(os.path.join(out, 'water.json'), 'w'), separators=(',', ':'))
ground_at = lambda x, z: float(nd.map_coordinates(g, [[z-Z0], [x-X0]], order=1)[0])
names = {p[0]: p[1] for p in LAYOUT['places']}
marks = []
for n, (x, h, z) in PLACES.items():
    if n in ('Miklat • lower level', 'Lift'): continue
    marks.append({'name': n, 'about': names[n], 'x': x, 'z': z, 'y': round(ground_at(x, z), 2), 'map_height': h, 'level_radius': PADS.get(n, 0)})
marks.append({'name': 'School', 'about': 'Abandoned school (not on the picture)', 'x': plan.SCHOOL[0], 'z': plan.SCHOOL[2], 'y': round(ground_at(plan.SCHOOL[0], plan.SCHOOL[2]), 2), 'map_height': plan.SCHOOL[1], 'level_radius': 17})
land = {'x0': X0, 'z0': Z0, 'w': W, 'h': H, 'low': LOW, 'high': HIGH, 'places': marks,
        'trails': {k: r3(v[::6]) for k, v in trails.items()},
        'ravine': LAYOUT['ravine'],
        'outline': [[round(v, 1) for v in to_plan(*p)] for p in plan.OUTLINE],
        'bench_view': plan.BENCH_VIEW}
json.dump(land, open(os.path.join(out, 'land.json'), 'w'), separators=(',', ':'))
# --- the game's own trees, spread by region: kind, x, z, height, turn ----------------------------
KINDS = ['pine', 'fir', 'dead', 'CecropiaTree01', 'Banana01', 'Bamboo01']
rng = np.random.default_rng(811)
inside = signed(poly(land['outline']))
dry = nd.distance_transform_edt(~((level > -50) & (g < level+.05)))
near_place = np.full((H, W), 99.)
for m in marks: near_place = np.minimum(near_place, np.hypot(X-m['x'], Z-m['z'])-max(m['level_radius'], 3))
STEP = 5.6
trees = []
for z in np.arange(Z0+4, Z0+H-4, STEP):
    for x in np.arange(X0+4, X0+W-4, STEP):
        a, b, roll, size, turn, kind = rng.random(6)
        px, pz = x+(a-.5)*4.6, z+(b-.5)*4.6
        i, j = int(round(pz-Z0)), int(round(px-X0))
        h = g[i, j]
        if on_trail[i, j] < 2.8 or near_place[i, j] < 1.5 or slope[i, j] > .95 or inside[i, j] > 34: continue
        if vd[i, j] < 24: continue
        if ks[i, j] > .5:
            if roll < .16: trees.append((2 if kind < .72 else 3, px, pz, .9+.7*size, turn*6.283))
            continue
        if dry[i, j] < 1.6: continue
        if burn[i, j] > .4:
            if roll < .10: trees.append((2, px, pz, .9+size, turn*6.283))
        elif jungle[i, j] > .5 and h < 52:
            if roll < .74: trees.append((3 if kind < .72 else 4 if kind < .9 else 5, px, pz, .65+.55*size, turn*6.283))
        elif roll < .74*(1-ss(44, 74, h)):
            trees.append((0 if kind < .5 else 1, px, pz, 9+9*size, turn*6.283))
np.array(trees, '<f4').tofile(os.path.join(out, 'trees.bin'))
print(len(trees), 'trees')
os.makedirs('/tmp/w', exist_ok=True)
np.savez_compressed('/tmp/w/g.npz', g=g, paint=paint, trail=on_trail)
if __name__ == '__main__':
    for m in marks: print('%-34s map %5.1f  ground %6.2f' % (m['name'], m['map_height'], m['y']))
