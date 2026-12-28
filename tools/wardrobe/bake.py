import sys,base64,io;sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from lib import *;from items import I
from PIL import Image
OUT=os.environ.get('WARDROBE_OUT',ROOT+'/assets/chars/wardrobe')+'/'
SZ={'top':1024,'bottom':1024,'full':1024,'hair':1024}
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
srgb=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-9)**(1/2.4)-.055)
def decimate(X,uv,f,n):
    import bpy
    me=bpy.data.meshes.new('d');me.from_pydata(X.tolist(),[],f[:,:,0].tolist());l=me.uv_layers.new()
    l.data.foreach_set('uv',uv[f[:,:,1]].reshape(-1).astype(np.float32));ob=bpy.data.objects.new('d',me);bpy.context.scene.collection.objects.link(ob)
    m=ob.modifiers.new('d','DECIMATE');m.ratio=n/len(f);m.use_collapse_triangulate=True
    e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();e.calc_loop_triangles()
    v=np.array([p.co[:] for p in e.vertices]);u=np.array([q.uv[:] for q in e.uv_layers[0].data])
    fv=np.array([t.vertices[:] for t in e.loop_triangles]);fl=np.array([t.loops[:] for t in e.loop_triangles])
    return v,u,np.stack([fv,fl],2)
def subdivide(X,W,uv,f):
    ed={};Xn=list(X);Wn=list(W);un=list(uv);ue={}
    def mid(a,b,d,L):
        k=(min(a,b),max(a,b))
        if k not in d:
            d[k]=len(L);L.append((L[a]+L[b])/2)
            if L is Xn:Wn.append((Wn[a]+Wn[b])/2)
        return d[k]
    out=[]
    for t in f:
        v=t[:,0];u=t[:,1];m=[(mid(v[i],v[(i+1)%3],ed,Xn),mid(u[i],u[(i+1)%3],ue,un)) for i in range(3)];c=[tuple(x) for x in t]
        out+=[(c[0],m[0],m[2]),(m[0],c[1],m[1]),(m[2],m[1],c[2]),tuple(m)]
    return np.array(Xn),np.array(Wn),np.array(un),np.array(out)
def push(X,surf,c,reach=.035,sign=1,where=None):
    """Keep every point at least c outside (or inside, sign=-1) the given surface."""
    P,N=surf;t=cKDTree(P);X=X.copy()
    for _ in range(3):
        d,j=t.query(X,k=3);s=np.einsum('nki,nki->nk',X[:,None]-P[j],N[j])*sign;s=s.mean(1);n=N[j].mean(1);n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
        m=(s<c)&(d[:,0]<reach)
        if where is not None:m&=where(X)
        X[m]+=n[m]*sign*(c-s[m])[:,None]
    return X
def weld(X,f):
    _,i=np.unique(np.round(X,5),axis=0,return_inverse=True);return i.reshape(-1)[f]
def boundary(X,f):
    w=weld(X,f);e=np.sort(np.concatenate([w[:,[0,1]],w[:,[1,2]],w[:,[2,0]]]),1);r=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]])
    _,ix,c=np.unique(e,axis=0,return_index=True,return_counts=True);q=r[ix[c==1]]
    if len(q)==0:return np.zeros((0,3))
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    wf=np.zeros(len(X),int);wf[f.reshape(-1)]=w.reshape(-1);z=wf[q];lab=connected_components(coo_matrix((np.ones(len(z)),(z[:,0],z[:,1])),shape=(wf.max()+1,)*2),directed=False)[1][z[:,0]]
    big=[l for l in np.unique(lab) if np.linalg.norm(np.ptp(X[q[lab==l].reshape(-1)],axis=0))>.12];q=q[np.isin(lab,big)]
    if len(q)==0:return np.zeros((0,3))
    t=np.linspace(0,1,8)[:,None,None];return (X[q[:,0]]*(1-t)+X[q[:,1]]*t).reshape(-1,3)
def ordered(v,h):
    """One bit per distinct position, sorted by x, y, z."""
    u,i=np.unique(v.astype(np.float32),axis=0,return_inverse=True);r=np.zeros(len(u),bool);r[i.reshape(-1)]=h;return r
def hidden(v,n,f,GX,gf,lo=-.02,side=.008):
    P,_,_=samples(GX,gf,.004);t=cKDTree(P);h=np.zeros(len(v),bool)
    for o in np.arange(lo,.061,.004):h|=t.query(v+n*o)[0]<side
    b=boundary(GX,gf)
    if len(b):h&=cKDTree(b).query(v)[0]>.012
    return ordered(v,h)
def b64(m):return _b(m)
_b=lambda m:base64.b64encode(np.packbits(m,bitorder='little').tobytes()).decode()
def ring(X,ax,lo=True,bins=24):
    """Height of an opening all the way round: the edge everything beyond is covered by."""
    a=np.arctan2(X[:,2]-X[:,2].mean(),X[:,0]-X[:,0].mean());k=((a+np.pi)/(2*np.pi)*bins).astype(int)%bins
    v=[(X[k==i,1].min()) for i in range(bins) if (k==i).any()];return float(np.percentile(v,90))
def write_glb(path,ch,prims,name):
    """prims: (X,N,uv,W,f,col). Skeleton nodes are copied from the survivor, so rest poses are identical."""
    j=ch.j;nodes=[{k:v for k,v in n.items() if k not in('mesh','skin')} for n in j['nodes']]
    keep=[i for i,n in enumerate(j['nodes']) if 'mesh' not in n];re_={o:i for i,o in enumerate(keep)}
    nn=[]
    for i in keep:
        n=dict(nodes[i])
        if 'children' in n:n['children']=[re_[c] for c in n['children'] if c in re_]
        nn.append(n)
    names=list(ch.joint);root=re_[j['scenes'][0]['nodes'][0]]
    buf=bytearray();bv=[];ac=[]
    def add(a,t,target=None,mm=False):
        while len(buf)%4:buf.append(0)
        o=len(buf);buf.extend(a.tobytes());v=dict(buffer=0,byteOffset=o,byteLength=a.nbytes)
        if target:v['target']=target
        bv.append(v);q=dict(bufferView=len(bv)-1,componentType={v:k for k,v in CT.items()}[a.dtype.type],count=len(a),type=t)
        if mm:q['min']=a.min(0).tolist();q['max']=a.max(0).tolist()
        ac.append(q);return len(ac)-1
    ib=np.array([np.linalg.inv(ch.G[ch.joint[k]]).T for k in names],np.float32).reshape(-1,16)
    ps=[]
    for X,N,uv,W,f,col in prims:
        o=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,o,1);w=(w/w.sum(1,keepdims=True)).astype(np.float32);o=np.where(w>0,o,0).astype(np.uint16)
        A=dict(POSITION=add(X.astype(np.float32),'VEC3',34962,True),NORMAL=add(N.astype(np.float32),'VEC3',34962),TEXCOORD_0=add(uv.astype(np.float32),'VEC2',34962),JOINTS_0=add(o,'VEC4',34962),WEIGHTS_0=add(w,'VEC4',34962))
        if col is not None:A['COLOR_0']=add(col.astype(np.float32),'VEC4',34962)
        ps.append(dict(attributes=A,indices=add(f.astype(np.uint32).reshape(-1),'SCALAR',34963)))
    nn.append(dict(name=name,mesh=0,skin=0));nn[root]=dict(nn[root]);nn[root]['children']=nn[root].get('children',[])+[len(nn)-1]
    d=dict(asset=dict(version='2.0',generator='Bad Juju wardrobe'),scene=0,scenes=[dict(nodes=[root])],nodes=nn,meshes=[dict(name=name,primitives=ps)],
        skins=[dict(joints=[re_[ch.joint[k]] for k in names],inverseBindMatrices=add(ib,'MAT4'))],accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(buf))])
    js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4);buf+=b'\0'*(-len(buf)%4)
    os.makedirs(os.path.dirname(path),exist_ok=True)
    open(path,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+buf)
def split(X,N,uv,W,f):
    k,i=np.unique(f.reshape(-1,2),axis=0,return_inverse=True);u=uv[k[:,1]].copy();u[:,1]=1-u[:,1]
    return X[k[:,0]],N[k[:,0]],u,W[k[:,0]],i.reshape(-1,3)
def to_names(W,B,ch):
    names=list(ch.joint);R=np.zeros((len(W),len(names)))
    for i,k in enumerate(B.names):R[:,names.index(k)]+=W[:,i]
    return R
def smooth(X,f,Q,n,a=.5):
    from scipy.sparse import coo_matrix,diags
    _,i=np.unique(np.round(X,5),axis=0,return_inverse=True);i=i.reshape(-1);g=i[f];m=i.max()+1
    e=np.concatenate([g[:,[0,1]],g[:,[1,2]],g[:,[2,0]]]);A=coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(m,m)).tocsr();A.data[:]=1
    A=diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A;c=np.bincount(i,minlength=m);Y=np.zeros((m,Q.shape[1]));np.add.at(Y,i,Q);Y/=c[:,None]
    has=np.asarray(A.sum(1)).ravel()>0
    for _ in range(n):Y[has]=((1-a)*Y+a*(A@Y))[has]
    return Y[i]
def borrow(ch,X,parts):
    """Skin weights of the survivor's own clothes and skin nearest to each point, so new clothes bend as theirs do."""
    names=list(ch.joint);P=[];Q=[]
    for k in parts:
        m=ch.mesh[k];w=np.zeros((len(m['v']),len(names)));ix=np.array([names.index(n) for n in m['names']])
        for c in range(m['J'].shape[1]):np.add.at(w,(np.arange(len(w)),ix[m['J'][:,c]]),m['W'][:,c])
        P.append(m['v']);Q.append(w)
    P=np.vstack(P);Q=np.vstack(Q);d,j=cKDTree(P).query(X,k=120,workers=-1);k=np.exp(-(d**2-d[:,:1]**2)/(2*.018**2));k/=k.sum(1,keepdims=True);return np.einsum('nk,nkb->nb',k,Q[j])
def maps(g):
    t={x.split()[0]:x.split()[1] for x in open(g['mat'],errors='replace') if len(x.split())>1 and x.split()[0].endswith('Texture')}
    p=lambda k:(g['dir']+'/'+t[k]) if k in t and os.path.exists(g['dir']+'/'+t[k]) else None
    return p('diffuseTexture'),p('normalmapTexture') ,p('aomapTexture')
def tex_at(img,uv):
    h,w=img.shape[:2];u=(uv%1.0);return img[np.minimum((u[:,1]*h).astype(int),h-1),np.minimum((u[:,0]*w).astype(int),w-1)]
def bake(sex,only=None):
    from scipy.ndimage import gaussian_filter
    ch=Char(sex);B=Body(ch);body=ch.mesh['Body'];fit={}
    BP=samples(body['v'],body['f'],.005)[:2];b=np.isin(np.arange(len(B.X)),B.body)
    # --- skin under the clothes, where the survivor model has none
    _,vt,F=load_obj(DATA+'3dobjs/base.obj');F=F[b[F[:,:,0]].all(1)];fv=F[:,:,0]
    dom=lambda *k:sum(B.W[:,B.names.index(x)] for x in B.names if any(x.endswith(q) or q in x for q in k))
    d,_=cKDTree(BP[0]).query(B.X);near=B.snapped if len(B.snapped)==len(B.X) else None
    edge=boundary(body['v'],body['f']);de,_=cKDTree(edge).query(B.X)
    own=np.zeros(len(B.X),bool);own[B.body]=B.snapped;own&=(d<.012)&(de>.06)
    drop=own|(B.W[:,B.names.index('Head')]>.4)|(dom('Hand')>.5)|(B.X[:,1]<.085)
    keep=~drop[fv].all(1)&~(B.W[:,B.names.index('Head')]>.4)[fv].any(1)&~(B.X[:,1]<.085)[fv].any(1);F=F[keep];fv=F[:,:,0]
    sm=np.zeros(len(B.X),bool);sm[B.body]=B.snapped;SX=B.X-B.N*np.where(sm&(d<.012),.0015,0)[:,None]
    im=np.asarray(Image.open(MH+f'makehuman_system_assets/skins/young_caucasian_{"male" if sex=="m" else "female"}/'+[x for x in os.listdir(MH+f'makehuman_system_assets/skins/young_caucasian_{"male" if sex=="m" else "female"}') if 'diffuse' in x][0]).convert('RGB').resize((1024,1024),Image.LANCZOS))/255.
    L=lin(im);G=np.stack([gaussian_filter(L[:,:,k],20) for k in range(3)],2);det=np.clip(.78*L/np.maximum(G,.02),0,1);det=det.mean(2,keepdims=True)*.6+det*.4
    os.makedirs(OUT+'tex',exist_ok=True)
    mt=ch.j['materials'][body['mat']]['pbrMetallicRoughness'].get('baseColorTexture') or ch.j['materials'][body['mat']]['extensions']
    iv=ch.j['images'][ch.j['textures'][mt['index']]['source']];bvw=ch.j['bufferViews'][iv['bufferView']];o=bvw.get('byteOffset',0)
    alb=lin(np.asarray(Image.open(io.BytesIO(ch.b[o:o+bvw['byteLength']])).convert('RGB'))/255.)
    db,_=cKDTree(edge).query(body['v']);sel=(db>.012)&(db<.14)&(body['v'][:,1]<ch.pos['Head'][1]-.02)&(body['v'][:,1]>.3);col=tex_at(alb,body['uv'][sel]);lum=col.mean(1);ok=(lum>np.percentile(lum,45))
    ref_=body['v'][sel][ok];col=col[ok];dd,jj=cKDTree(ref_).query(SX,k=60);kk=1/(dd+.02)**2;vc=(kk[:,:,None]*col[jj]).sum(1)/kk.sum(1)[:,None]/.78
    vc=np.hstack([np.clip(vc,0,1),np.ones((len(vc),1))]);SN=B.N
    k,i=np.unique(F.reshape(-1,2),axis=0,return_inverse=True);u=vt[k[:,1]].copy();u[:,1]=1-u[:,1];sf=i.reshape(-1,3);CL=['Shirt','Pants','Body'] if sex=='m' else ['Cloth','Body'];RW=borrow(ch,SX,CL)
    # paint that colour into the texture, matching the survivor's own skin wherever the two meet
    g_=(np.stack(np.meshgrid(np.arange(512),np.arange(512)),2).reshape(-1,2)+.5)/512;dq,jq=cKDTree(u).query(g_,k=4);kq=1/(dq+.002)**2
    tint=((kq[:,:,None]*vc[k[:,0]][jq][:,:,:3]).sum(1)/kq.sum(1)[:,None]).reshape(512,512,3).repeat(2,0).repeat(2,1);tint=np.stack([gaussian_filter(tint[:,:,q],3) for q in range(3)],2)
    Image.fromarray((srgb(np.clip(det*tint,0,1))*255).round().astype(np.uint8)).save(OUT+f'tex/skin_{sex}_color.webp',quality=88)
    write_glb(OUT+f'{sex}/skin.glb',ch,[(SX[k[:,0]],SN[k[:,0]],u,RW[k[:,0]],sf,None)],'skin');skin=(SX[k[:,0]],SN[k[:,0]],sf)
    # --- everything a garment must stay clear of
    SP=samples(SX,fv,.005)[:2];ALL=(np.vstack([BP[0],SP[0]]),np.vstack([BP[1],SP[1]]))
    M={k:samples(m['v'],m['f'],.005)[:2] for k,m in ch.mesh.items()}
    from_parts={}
    if sex=='m':top0,bot0,sho0=M['Shirt'],M['Pants'],M['Sneakers'];tv,bv_=ch.mesh['Shirt']['v'],ch.mesh['Pants']['v']
    else:
        c=ch.mesh['Cloth'];w=weld(c['v'],c['f']);lab=loose(dict(X=c['v'],f=np.stack([w,w],2)));lt=lab[w[:,0]]
        # the shorts are the pieces whose top sits below the sweater
        low=np.array([c['v'][c['f'][lt==q]][:,:,1].max() for q in range(lab.max()+1)] if False else [0]);par={}
        sh=np.zeros(len(c['f']),bool)
        for q in np.unique(lt):
            y=c['v'][c['f'][lt==q]][:,:,1]
            if y.max()<1.1:sh[lt==q]=True
        print('f cloth: shorts tris',sh.sum(),'of',len(sh));q_=np.zeros(len(c['v']),bool);q_[np.unique(c['f'][sh])]=True;from_parts['shorts']=b64(ordered(c['v'],q_))
        top0=samples(c['v'],c['f'][~sh],.005)[:2];bot0=samples(c['v'],c['f'][sh],.005)[:2];sho0=(np.vstack([M['Sneakers'][0],M['Socks'][0]]),np.vstack([M['Sneakers'][1],M['Socks'][1]]))
        tv=c['v'][np.unique(c['f'][~sh])];bv_=c['v'][np.unique(c['f'][sh])]
    fit['original']=dict(hem=round(ring(tv[abs(tv[:,0])<.25],1),4),cuff=round(max(ring(bv_[(bv_[:,0]*q>.02)&(bv_[:,1]<bv_[:,1].min()+.25)],1) for q in(1,-1)),4),sleeve=round(float(abs(tv[:,0]).max()),4),**from_parts)
    # what the survivor's own clothes already cover
    P0=[('top',top0),('bottom',bot0),('shoes',sho0)];tr={}
    if sex=='m':tr={'top':(ch.mesh['Shirt']['v'],ch.mesh['Shirt']['f']),'bottom':(ch.mesh['Pants']['v'],ch.mesh['Pants']['f'])}
    else:tr={'top':(c['v'],c['f'][~sh]),'bottom':(c['v'],c['f'][sh])}
    db_,_=cKDTree(edge).query(body['v']);fit['original']['trim']=b64(ordered(body['v'],db_<.035))
    for k_,(gx,gf) in tr.items():fit['original']['skin_'+k_]=b64(hidden(skin[0],skin[1],skin[2],gx,gf,-.04,.009))
    env={'shoes':[sho0],'bottom':[bot0],'gloves':[]}
    order={'shoes':0,'bottom':1,'gloves':1,'top':2,'full':2}
    hem0=fit['original']['hem']
    low0=top0[0][abs(top0[0][:,0])<.2][:,1].min()-.004
    # hems are double: only the outer face says which side is out
    q_=((top0[0]-[0,0,np.median(top0[0][:,2])])*top0[1]*[1,0,1]).sum(1)>.02;top0=(top0[0][q_],top0[1][q_])
    for it in sorted(I,key=lambda x:order.get(x[1],3)):
        id,slot,_,src,parts,opt=it
        if opt.get('sex',sex)!=sex:continue
        g=garment(src,B);l=loose(g);uq,c=np.unique(l,return_counts=True);o=uq[np.argsort(-c,kind='stable')];f=g['f']
        if parts:f=f[np.isin(l[f[:,0,0]],o[parts])]
        X=B.carry(g['X'],g['W']);W=g['W'];uv=g['vt'];plain=np.isin(l[f[:,0,0]],o[opt['plain']]) if 'plain' in opt else np.zeros(len(f),bool)
        if id=='jacket':   # only the striped shirt keeps its own colour; lapels and pockets take the dye
            c_=uv[f[:,:,1]].mean(1)*900;c_[:,1]=900-c_[:,1];plain=np.zeros(len(f),bool)
            for x0,x1,y0,y1 in((0,145,105,155),(0,190,155,200),(518,625,0,275),(750,862,225,500),(548,722,500,570)):plain|=(c_[:,0]>x0)&(c_[:,0]<x1)&(c_[:,1]>y0)&(c_[:,1]<y1)
        rim=X[l==o[0]]
        for _ in range(opt.get('subdiv',0)):X,W,uv,f=subdivide(X,W,uv,f);plain=np.repeat(plain,4)
        if 'tris' in opt and len(f)>opt['tris']:
            X2=X
            for _ in range(5):
                if len(f)>opt['tris']*1.15:X2,uv,f=decimate(X2,uv,f,opt['tris'])
            W=W[cKDTree(X).query(X2)[1]];X=X2;plain=np.zeros(len(f),bool)
        if 'drop' in opt:   # a little longer in the body, so it meets the waistband
            t_=np.clip((1.2-X[:,1])/.2,0,1)*(abs(X[:,0])<.25);X[:,1]-=opt['drop']*t_*t_*(3-2*t_)
        used=np.unique(f[:,:,0]);mp=np.zeros(len(X),int);mp[used]=np.arange(len(used));X=X[used];W=W[used];f=f.copy();f[:,:,0]=mp[f[:,:,0]]
        X00=X.copy()
        if slot in('top','full','bottom','shoes','gloves'):
            X=push(X,ALL,reach=.008 if slot=='gloves' else .035,c={'shoes':.002,'gloves':.0015,'bottom':.004,'top':.005,'full':.005}[slot])
            if slot=='shoes':
                if sex=='m':X=push(X,bot0,.003,sign=-1,where=lambda x:x[:,1]>fit['original']['cuff']-.005)
                env['shoes'].append(samples(X,f[:,:,0],.005)[:2])
            if slot=='bottom':
                for e in env['shoes']:X=push(X,e,.003,reach=.05,where=lambda x:(x[:,1]<.3)&(x[:,1]>.06))
                X=push(X,top0,.007,reach=.06,sign=-1,where=lambda x:x[:,1]>low0);env['bottom'].append(samples(X,f[:,:,0],.005)[:2])
            if slot=='gloves':
                if sex=='f':X=push(X,top0,.002,sign=-1,where=lambda x:abs(x[:,0])<fit['original']['sleeve']+.01)
                env['gloves'].append(samples(X,f[:,:,0],.005)[:2])
            if slot=='top':
                for e in env['bottom']:X=push(X,e,.004,reach=.05,where=lambda x:x[:,1]<1.12)
            if slot in('top','full'):
                for e in env['gloves']:X=push(X,e,.002,where=lambda x:abs(x[:,0])>.5)
            if slot=='full':
                for e in env['shoes']:X=push(X,e,.003,reach=.05,where=lambda x:(x[:,1]<.3)&(x[:,1]>.06))
            if slot in('top','bottom','full') and id!='jacket':
                X=push(X00+smooth(X00,f[:,:,0],X-X00,4),ALL,.003)
                if slot!='bottom':
                    # sleeves sit close over the shoulder instead of standing up when the arm comes down
                    P_,N_=ALL;d_,j_=cKDTree(P_).query(X,k=3);n_=N_[j_].mean(1);sd=np.einsum('nki,nki->nk',X[:,None]-P_[j_],N_[j_]).mean(1);lim=.022 if id in('jacket','blazer') else .012
                    ax=abs(X[:,0]);w_=np.clip((ax-.12)/.06,0,1)*np.clip((.5-ax)/.12,0,1)*np.clip(n_[:,1]*2+.4,0,1)*(X[:,1]>1.3);X=X-n_*(np.clip(sd-lim,0,.06)*w_)[:,None]
                    inner=np.zeros(len(X),bool);inner[np.unique(f[plain][:,:,0])]=True
                    if inner.any():
                        S_=samples(X,f[~plain][:,:,0],.004)[:2];q=((S_[0]-[0,0,np.median(S_[0][:,2])])*S_[1]*[1,0,1]).sum(1)>.01;S_=(S_[0][q],S_[1][q])
                        Y=push(X,S_,.004,reach=.02,sign=-1,where=lambda x:(x[:,1]<1.44));X=np.where(inner[:,None],Y,X)
                    if slot=='top':
                        for e in env['bottom']:X=push(X,e,.004,reach=.05,where=lambda x:x[:,1]<1.12)
                if slot=='bottom':X=push(push(X,top0,.006,reach=.06,sign=-1,where=lambda x:x[:,1]>low0),top0,.006,reach=.06,sign=-1,where=lambda x:x[:,1]>low0);env['bottom'][-1]=samples(X,f[:,:,0],.005)[:2]
        elif slot in('hat',):X=push(X,ALL,.004,reach=.05)
        elif slot=='hair':X=push(X,ALL,.002,reach=.015)
        elif slot=='mask':X=push(X,ALL,.002,reach=.015)
        if id=='jacket':   # tuck the shirt back where the jacket front covers it
            i_=np.unique(f[plain][:,:,0]);x_=X[i_];z0=np.median(x_[:,2]);X[i_,2]-=.014*np.clip((abs(x_[:,0])-.035)/.02,0,1)*np.clip((1.42-x_[:,1])/.04,0,1)*(x_[:,2]>z0)
        fx=f[:,:,0];N=vnorm(X,weld_faces(X,fx)) if False else smooth_normals(X,fx)
        rec={}
        if slot in('top','full','bottom','shoes','gloves','hat'):
            hb=hidden(body['v'],body['n'],body['f'],X,fx);hs=hidden(skin[0],skin[1],skin[2],X,fx);rec['body']=b64(hb);rec['skin']=b64(hs)
        if slot in('top',):t=X[abs(X[:,0])<.25];rec['hem']=round(ring(t,1),4)
        if slot in('top','full'):rec['sleeve']=round(float(abs(X[:,0]).max()),4)
        if slot in('bottom','full'):rec['cuff']=round(max(ring(X[(X[:,0]*q>.02)&(X[:,1]<X[:,1].min()+.25)],1) for q in(1,-1)),4)
        if slot=='hat':
            a=np.arctan2(rim[:,2]-rim[:,2].mean(),rim[:,0]);kb=((a+np.pi)/(2*np.pi)*16).astype(int)%16;lo=np.array([rim[kb==q][rim[kb==q][:,1].argmin()] for q in range(16) if (kb==q).any()])
            q=np.linalg.lstsq(np.c_[lo[:,0],lo[:,2],np.ones(len(lo))],lo[:,1],rcond=None)[0];rec['plane']=[round(float(z),4) for z in q]
        RWg=borrow(ch,X,CL) if slot in('top','bottom','full') else to_names(W,B,ch);pr=[]
        for m in(~plain,plain):
            if m.any():
                a=split(X,N,uv,RWg,f[m]);pr.append((*a,None))
        write_glb(OUT+f'{sex}/{id}.glb',ch,pr,id);fit[id]=rec
        print(sex,id,len(f),'tris',{k:v for k,v in rec.items() if k not in('body','skin')},'hides',(int(hb.sum()),int(hs.sum())) if 'body' in rec else '')
        if not os.path.exists(OUT+f'tex/{id}_color.webp') or sex=='m' or opt.get('sex')==sex:textures(it,g,uv,f[~plain])
    return fit
def smooth_normals(X,f):
    _,i=np.unique(np.round(X,5),axis=0,return_inverse=True);i=i.reshape(-1);Y=np.zeros((i.max()+1,3));Y[i]=X;return vnorm(Y,i[f])[i]
REF={}
def textures(it,g,uv,f):
    id,slot=it[0],it[1];dp,np_,ao=maps(g);n=SZ.get(slot,512);im=Image.open(dp);im=im.convert('RGBA' if slot in('hair','beard','glasses','top','full') and im.mode in('RGBA','LA','P') else 'RGB')
    if max(im.size)>n:im=im.resize((n,n),Image.LANCZOS)
    a=np.asarray(im).astype(float)/255
    if id=='jacket':   # unpainted black areas under the pockets and round the panels take the nearest cloth colour
        from scipy.ndimage import distance_transform_edt as edt,binary_opening as bo,binary_dilation as bd
        k_=bd(bo(a[:,:,:3].max(2)<.03,iterations=4),iterations=6)&(a[:,:,:3].max(2)<.17);j_=edt(k_,return_distances=False,return_indices=True);a=a[j_[0],j_[1]]
    if ao:
        o=np.asarray(Image.open(ao).convert('L').resize(im.size,Image.LANCZOS))/255.;a=a.copy();a[:,:,:3]=srgb(lin(a[:,:,:3])*(.35+.65*o[:,:,None]));
    alpha=a.shape[2]==4 and a[:,:,3].min()<.95
    if not alpha:a=a[:,:,:3]
    Image.fromarray((np.clip(a,0,1)*255).round().astype(np.uint8)).save(OUT+f'tex/{id}_color.webp',quality=86,alpha_quality=90,exact=True)
    if np_:Image.open(np_).convert('RGB').resize((min(n,1024),)*2,Image.LANCZOS).save(OUT+f'tex/{id}_normal.webp',quality=88)
    c=uv[f[:,:,1]].mean(1).copy();c[:,1]=1-c[:,1];s=tex_at(a,c);w=s[:,3] if alpha else np.ones(len(s));u_=uv[f[:,:,1]];w=w*abs((u_[:,1,0]-u_[:,0,0])*(u_[:,2,1]-u_[:,0,1])-(u_[:,1,1]-u_[:,0,1])*(u_[:,2,0]-u_[:,0,0]));L_=lin(s[:,:3]);h_=L_@[.299,.587,.114];k_=np.argsort(h_);cw=np.cumsum(w[k_])/max(w.sum(),1e-9);b_=(cw>.35)&(cw<.75);b_=k_[b_] if b_.any() else k_;r=(L_[b_]*w[b_,None]).sum(0)/max(w[b_].sum(),1e-9)
    REF[id]=dict(slot=slot,name=it[2],tint=bool(it[5].get('tint',1)),ref=[round(float(x),4) for x in r],alpha=bool(alpha),normal=bool(np_),source=it[3],sex=it[5].get('sex',''),hides=it[5].get('hides',[]))
if __name__=='__main__':
    s=sys.argv[1];fit=bake(s);json.dump(dict(fit=fit,ref=REF),open(OUT+f'fit_{s}.json','w'))
