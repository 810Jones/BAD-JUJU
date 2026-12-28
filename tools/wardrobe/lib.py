import json,struct,gzip,glob,re,os
import numpy as np
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation
ROOT=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MH=os.environ.get('MAKEHUMAN_PACKS','/tmp/makehuman')+'/'; DATA=MH+'mpfb/data/'
SURV=ROOT+'/assets/chars/survivor/'
CT={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def read_glb(f):
    d=open(f,'rb').read(); n=struct.unpack('<I',d[12:16])[0]
    return json.loads(d[20:20+n]), d[20+n+8:]
def acc(j,b,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];t=CT[a['componentType']];c=NC[a['type']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0);st=v.get('byteStride',0);sz=t().itemsize*c
    if st and st!=sz:
        raw=np.frombuffer(b,np.uint8,st*(a['count']-1)+sz,o);idx=np.arange(a['count'])[:,None]*st+np.arange(sz)
        return raw[idx].copy().view(t).reshape(-1,c)
    return np.frombuffer(b,t,a['count']*c,o).reshape(-1,c)
def short(n): return re.sub(r'^mixamorig\d*[_:]','',n)
class Char:
    def __init__(s,sex):
        s.sex=sex; j,b=read_glb(SURV+f'survivor_{sex}.glb'); s.j,s.b=j,b
        par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}
        s.G={}
        def g(i):
            if i in s.G: return s.G[i]
            n=j['nodes'][i];M=np.eye(4)
            if 'matrix' in n: M=np.array(n['matrix']).reshape(4,4).T
            else:
                M[:3,:3]=Rotation.from_quat(n.get('rotation',[0,0,0,1])).as_matrix()*np.array(n.get('scale',[1,1,1]))
                M[:3,3]=n.get('translation',[0,0,0])
            s.G[i]=(g(par[i])@M) if i in par else M
            return s.G[i]
        s.joint={}
        for i,n in enumerate(j['nodes']):
            g(i)
            if 'mixamorig' in n['name']: s.joint[short(n['name'])]=i
        s.pos={k:s.G[i][:3,3] for k,i in s.joint.items()}
        s.mesh={}
        for n in j['nodes']:
            if 'mesh' not in n: continue
            p=j['meshes'][n['mesh']]['primitives'][0];A=p['attributes'];sk=j['skins'][n['skin']]
            for ji,ib in zip(sk['joints'],acc(j,b,sk['inverseBindMatrices']).reshape(-1,4,4)):
                assert np.allclose(ib.T@s.G[ji],np.eye(4),atol=2e-3),(n['name'],j['nodes'][ji]['name'])
            v=acc(j,b,A['POSITION']);names=[short(j['nodes'][x]['name']) for x in sk['joints']]
            J=acc(j,b,A['JOINTS_0']);W=acc(j,b,A['WEIGHTS_0'])
            if 'JOINTS_1' in A: J=np.hstack([J,acc(j,b,A['JOINTS_1'])]);W=np.hstack([W,acc(j,b,A['WEIGHTS_1'])])
            s.mesh[re.sub(r'^Ch0\d_','',n['name'])]=dict(v=v.astype(float),n=acc(j,b,A['NORMAL']),uv=acc(j,b,A['TEXCOORD_0']),f=acc(j,b,p['indices']).reshape(-1,3).astype(int),J=J,W=W,names=names,mat=p['material'])
def base():
    V=[];F=[];FT=[];g=None;grp={}
    for l in open(DATA+'3dobjs/base.obj'):
        if l.startswith('v '):V.append([float(x) for x in l.split()[1:4]])
        elif l.startswith('g '):g=l.split()[1]
        elif l.startswith('f '):
            q=[x.split('/') for x in l.split()[1:]];ix=[int(x[0])-1 for x in q]
            grp.setdefault(g,[]).append(ix)
    return np.array(V),grp
def tgt(V,path,w):
    if w==0:return
    for l in gzip.open(DATA+'targets/'+path+'.target.gz','rt'):
        if l[0]=='#' or not l.strip():continue
        a=l.split();V[int(a[0])]+=w*np.array([float(x) for x in a[1:4]])
def human(sex,muscle=.5,weight=.5):
    V,grp=base();G={'m':'male','f':'female'}[sex]
    tgt(V,f'macrodetails/caucasian-{G}-young',1)
    def parts(x,n):  # min/average/max
        return [(('min' if x<.5 else 'average')+n,1-(x*2)%1 if x<1 else 0),(('average' if x<.5 else 'max')+n,(x*2)%1 if x<1 else 1)]
    for a,wa in parts(muscle,'muscle'):
        for b,wb in parts(weight,'weight'):
            tgt(V,f'macrodetails/universal-{G}-young-{a}-{b}',wa*wb)
    return V*0.1,grp
class Fit:
    """Carries MakeHuman points onto a survivor's own skeleton and proportions."""
    def __init__(s,ch,muscle=.5,weight=.5):
        s.ch=ch;s.V,s.grp=human(ch.sex,muscle,weight)
        rig=json.load(open(DATA+'rigs/standard/rig.mixamo.json'))['bones']
        cube={g:s.V[np.unique(np.array(f))].mean(0) for g,f in s.grp.items() if g.startswith('joint-')}
        def pt(d): return cube[d['cube_name']] if d['strategy']=='CUBE' else s.V[d['vertex_indices']].mean(0)
        s.H={short(k):pt(b['head']) for k,b in rig.items()};s.T={short(k):pt(b['tail']) for k,b in rig.items()}
        w=json.load(open(DATA+'rigs/standard/weights.mixamo.json'))['weights']
        s.names=[k for k in s.H];ix={k:i for i,k in enumerate(s.names)}
        s.W=np.zeros((len(s.V),len(s.names)))
        for k,l in w.items():
            if short(k) in ix:
                a=np.array(l);s.W[a[:,0].astype(int),ix[short(k)]]=a[:,1]
        body=np.unique(np.concatenate([np.array(x).ravel() for x in s.grp['body']]));s.body=body
        # the published right-hand weights also tie some palm points to the shoulder: mirror the left side
        b0,_=base();d_,mi=cKDTree(b0*[-1,1,1]).query(b0);R=(b0[:,0]<-1e-4)&(d_<1e-2)
        sw=[ix[k.replace('Right','Left') if k.startswith('Right') else k.replace('Left','Right')] for k in s.names]
        old=s.W.copy();s.W[R]=old[mi[R]][:,sw]
        z=s.W.sum(1)<1e-6
        if z.any():
            ok=np.where(~z)[0];_,q=cKDTree(s.V[ok]).query(s.V[z]);s.W[z]=s.W[ok[q]]
        s.W/=s.W.sum(1,keepdims=True)
        s.radial={k:1. for k in s.names}
        s.solve()
    CHILD={'Hips':'Spine','Spine':'Spine1','Spine1':'Spine2','Spine2':'Neck','Neck':'Head','Head':'HeadTop_End'}
    def tail(s,k):
        P=s.ch.pos
        if k in s.CHILD:return s.CHILD[k]
        for a,b in(('Shoulder','Arm'),('ForeArm','Hand'),('Arm','ForeArm'),('UpLeg','Leg'),('Foot','ToeBase'),('ToeBase','Toe_End'),('Leg','Foot')):
            if k.endswith(a):return k[:-len(a)]+b
        if k.endswith('Hand'):return k+'Middle1'
        m=re.match(r'(.*Hand\D+)(\d)$',k);return m and m.group(1)+str(int(m.group(2))+1)
    def solve(s):
        P=s.ch.pos;g=(P['Head'][1]-P['LeftToeBase'][1])/(s.H['Head'][1]-s.H['LeftToeBase'][1]);s.g=g
        A=np.zeros((len(s.names),3,3));B=np.zeros((len(s.names),3))
        def frame(p,L):
            x=p[L+'HandMiddle1']-p[L+'Hand'];x=x/np.linalg.norm(x);z=p[L+'HandIndex1']-p[L+'HandPinky1'];z=z-x*(x@z);z/=np.linalg.norm(z);return np.stack([x,np.cross(z,x),z],1)
        palm={L:frame(P,L)@frame(s.H,L).T for L in('Left','Right')}
        for i,k in enumerate(s.names):
            t=s.tail(k);h=s.H[k];r=s.radial[k]*g
            if k=='Head' or t not in P: R=np.eye(3)*r
            else:
                src=(s.H[t] if t in s.H else s.T[k])-h;dst=P[t]-P[k];ls,ld=np.linalg.norm(src),np.linalg.norm(dst)
                u=src/ls;w=dst/ld
                if k in('Hips','Spine','Spine1','Spine2','Neck'): # torso keeps upright, stretch only in y
                    R=np.diag([r,abs(dst[1]/src[1]),r])
                else:
                    pre=palm[k[:4] if k[0]=='L' else 'Right'] if 'Hand' in k else np.eye(3);u0=u;u=pre@u
                    c=np.cross(u,w);d=u@w;K=np.array([[0,-c[2],c[1]],[c[2],0,-c[0]],[-c[1],c[0],0]]);rot=np.eye(3)+K+K@K/(1+d)
                    R=rot@(np.eye(3)*r+(ld/ls-r)*np.outer(u,u))@pre
            A[i]=R;B[i]=P[k]-R@h
        for L in('Left','Right'):   # feet stay flat on the ground: turn about y only
            h,t=s.H[L+'Foot'],s.H[L+'ToeBase'];a,b=t-h,P[L+'ToeBase']-P[L+'Foot'];y=np.arctan2(b[0],b[2])-np.arctan2(a[0],a[2])
            k=np.hypot(b[0],b[2])/np.hypot(a[0],a[2]);gy=s.V[s.body][:,1].min();sy=P[L+'Foot'][1]/(h[1]-gy)
            k=min(max(k,.92*g),1.08*g);c,q=np.cos(y),np.sin(y);R=np.array([[c,0,q],[0,1,0],[-q,0,c]])@np.diag([k,sy,k])
            for n in('Foot','ToeBase'):
                i=s.names.index(L+n);A[i]=R;B[i]=P[L+'Foot']-R@h
        s.A,s.B=A,B
    def warp(s,X,W): return np.einsum('ni,nij->nj',W,np.einsum('ijk,nk->nij',s.A,X)+s.B)
def load_obj(p):
    v=[];vt=[];f=[];
    for l in open(p,errors='replace'):
        if l.startswith('v '):v.append([float(x) for x in l.split()[1:4]])
        elif l.startswith('vt '):vt.append([float(x) for x in l.split()[1:3]])
        elif l.startswith('f '):
            q=[(int(a[0])-1,int(a[1])-1 if len(a)>1 and a[1] else 0) for a in (x.split('/') for x in l.split()[1:])]
            for i in range(1,len(q)-1):f.append((q[0],q[i],q[i+1]))
    return np.array(v),np.array(vt),np.array(f)  # f: n,3,2
def garment(name,fit):
    """mhclo: every garment vertex is tied to three body vertices plus an offset."""
    d=glob.glob(MH+f'*/clothes/{name}')+glob.glob(MH+f'*/hair/{name}');d=d[0]
    cl=glob.glob(d+'/*.mhclo')[0];V=fit.V;sc=np.ones(3);ref=[];dele=set();obj=None;mode=None
    for l in open(cl,errors='replace'):
        a=l.split()
        if not a or a[0][0]=='#':continue
        if a[0] in('x_scale','y_scale','z_scale'):
            i='xyz'.index(a[0][0]);sc[i]=abs(V[int(a[1])][i]-V[int(a[2])][i])/float(a[3])
        elif a[0]=='obj_file':obj=a[1]
        elif a[0]=='material':mat=a[1]
        elif a[0]=='verts':mode='v'
        elif a[0]=='delete_verts':mode='d'
        elif mode=='v' and re.match(r'^-?\d',a[0]):
            if len(a)==1:ref.append((int(a[0]),)*3+(1,0,0,0,0,0))
            else:ref.append(tuple(map(int,a[:3]))+tuple(map(float,a[3:9])))
    r=np.array(ref);I=r[:,:3].astype(int);w=r[:,3:6]
    X=np.einsum('nk,nkc->nc',w,V[I])+r[:,6:9]*sc
    wp=np.clip(w,0,1);wp/=wp.sum(1,keepdims=True)
    W=np.einsum('nk,nkb->nb',wp,fit.W[I])
    v,vt,f=load_obj(d+'/'+obj);assert len(v)==len(X),(name,len(v),len(X))
    return dict(name=name,dir=d,X=X,W=W,vt=vt,f=f,mat=glob.glob(d+'/'+mat)[0] if glob.glob(d+'/'+mat) else glob.glob(d+'/*.mhmat')[0])
def loose(g):
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    f=g['f'][:,:,0];n=len(g['X'])
    e=np.vstack([f[:,:2],f[:,1:]]);return connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(n,n)),directed=False)[1]
def vnorm(v,f):
    n=np.zeros_like(v);c=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
    for k in range(3):np.add.at(n,f[:,k],c)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
def samples(v,f,step=.006):
    """Points and normals spread over a surface."""
    a,b,c=v[f[:,0]],v[f[:,1]],v[f[:,2]];n=np.cross(b-a,c-a);A=np.linalg.norm(n,axis=1);ok=A>1e-12
    a,b,c,n,A=a[ok],b[ok],c[ok],n[ok]/A[ok,None],A[ok]/2;fi=np.where(ok)[0]
    k=np.maximum(1,np.ceil(A/step**2)).astype(int);i=np.repeat(np.arange(len(a)),k);r=np.random.default_rng(1);u,w=r.random((2,len(i)));q=u+w>1;u[q]=1-u[q];w[q]=1-w[q]
    return a[i]+u[:,None]*(b-a)[i]+w[:,None]*(c-a)[i],n[i],fi[i]
class Body(Fit):
    """Fit plus a fine alignment of the MakeHuman surface to the survivor's own visible skin."""
    def __init__(s,ch,**k):
        super().__init__(ch,**k)
        q=np.array([x for x in s.grp['body']]);s.F=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]])
        m=ch.mesh['Body'];P,N,_=samples(m['v'],m['f'],.004);head=P[:,1]>ch.pos['Head'][1]-.03
        tree=cKDTree(P[head]);hi=s.names.index('Head')
        for it in range(25):   # head: uniform-axis affine alignment
            X=s.warp(s.V,s.W);n=vnorm(X,s.F);o=np.array([i for i in s.body if s.W[i,hi]>.95 and abs(X[i,0])<.066 and X[i,1]>ch.pos['Head'][1]+.0])
            d,j=tree.query(X[o]);T=P[head][j];g=(np.einsum('ij,ij->i',n[o],N[head][j])>.5)&(d<.03);src,dst=X[o][g],T[g]
            c0,c1=src.mean(0),dst.mean(0);c0[0]=c1[0]=0;S=np.array([((src-c0)[:,a]@(dst-c1)[:,a])/((src-c0)[:,a]@(src-c0)[:,a]) for a in range(3)])
            M=np.diag(1+(S-1)*.7);s.A[hi]=M@s.A[hi];s.B[hi]=M@(s.B[hi]-c0)+c0+(c1-c0)*.7
        s.headfit=float(np.median(d[g]))
        X=s.warp(s.V,s.W);n=vnorm(X,s.F);b=s.body;t=cKDTree(P);d,j=t.query(X[b],k=8)
        al=np.einsum('ij,ikj->ik',n[b],N[j]);best=np.where(al>.4,d,9).argmin(1);r=np.arange(len(b));ok=(al[r,best]>.4)&(d[r,best]<.025)
        D=np.where(ok[:,None],P[j[r,best]]-X[b],0);w=ok.astype(float)
        nb=cKDTree(X[b]);dd,jj=nb.query(X[b],k=24);kern=np.exp(-(dd/.012)**2)
        for _ in range(2):
            ww=(kern*w[jj]);D=(ww[:,:,None]*D[jj]).sum(1)/np.maximum(ww.sum(1),1e-9)[:,None]*np.clip(ww.sum(1)/kern.sum(1)*1.6,0,1)[:,None]
        s.X=X.copy();s.X[b]+=D;s.D=D;s.tree=nb;s.N=vnorm(s.X,s.F);s.snapped=ok
    def carry(s,X,W):
        """A garment point follows the skeleton, then the local skin correction."""
        Y=s.warp(X,W);d,j=s.tree.query(Y,k=12);k=1/(d+.004)**2;k/=k.sum(1,keepdims=True)
        return Y+(k[:,:,None]*s.D[j]).sum(1)*np.exp(-(d[:,:1]/.08)**2)
