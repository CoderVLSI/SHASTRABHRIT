"""Parametric surface library. Coordinates are right-handed Z up, -Y forward, in metres."""
import numpy as np, math
from math import sin,cos,pi,sqrt
GOLD='E6A233'
LIGHTGOLD='FFDB76'
BRONZE='A15422'
SILVER='D2D5DC'
parts=[]
bones={}
def clear():
    parts.clear();bones.clear()
def joint(name,point,parent=None):
    assert name not in bones and (not parent or parent in bones), (name,parent)
    bones[name]=(np.asarray(point,float),parent)
def mix(a,b,t):return np.array(a)*(1-t)+np.array(b)*t
def norm(a):return a/max(1e-10,np.linalg.norm(a))
def matrix(rot):
    if rot is None:return np.eye(3)
    if np.shape(rot)==(3,3):return np.asarray(rot)
    a,b,c=rot
    return np.array([[cos(c),-sin(c),0],[sin(c),cos(c),0],[0,0,1]])@np.array([[cos(b),0,sin(b)],[0,1,0],[-sin(b),0,cos(b)]])@np.array([[1,0,0],[0,cos(a),-sin(a)],[0,sin(a),cos(a)]])
def mesh(verts,faces,color,bone,smooth=True):
    v=np.asarray(verts,float).reshape(-1,3)
    fs=np.array([(f[0],f[i],f[i+1]) for f in faces for i in range(1,len(f)-1)],np.int32)
    if len(fs):parts.append((v,fs,color,bone,smooth))
def grid(n,m,loop=False):
    return [(i*n+j,i*n+(j+1)%n,((i+1)%m)*n+(j+1)%n,((i+1)%m)*n+j) for i in range(m if loop else m-1) for j in range(n)]
def ell(center,radii,color,bone,n=16,m=10,rot=None):
    a=np.arange(n)*2*pi/n
    b=np.arange(1,m)*pi/m-pi/2
    ca,cb=np.cos(a),np.cos(b)[:,None]
    v=np.stack([cb*ca,cb*np.sin(a),np.sin(b)[:,None]+0*ca],-1).reshape(-1,3)
    v=np.vstack([v,[0,0,-1],[0,0,1]])*radii
    p=len(v)-2
    f=grid(n,m-1)+[(p,(j+1)%n,j) for j in range(n)]+[(p+1,p-n+j,p-n+(j+1)%n) for j in range(n)]
    mesh(v@matrix(rot).T+center,f,color,bone)
def loft(rings,color,bone,n=24):
    a=np.arange(n)*2*pi/n
    v=[]
    for z,rx,ry,*offset in rings:
        cx,cy=offset or (0,0)
        v.extend(zip(cx+rx*np.cos(a),cy+ry*np.sin(a),np.full(n,z)))
    mesh(v,grid(n,len(rings))+[tuple(reversed(range(n))),tuple(range(len(v)-n,len(v)))],color,bone)
def tube(points,radius,color,bone,n=8,closed=False):
    p=np.asarray(points,float)
    rr=np.broadcast_to(radius,(len(p),))
    if closed and np.linalg.norm(p[0]-p[-1])<1e-7:p=p[:-1];rr=rr[:-1]
    if len(p)<2:return
    t=np.roll(p,-1,axis=0)-np.roll(p,1,axis=0)
    if not closed:t[0]=p[1]-p[0];t[-1]=p[-1]-p[-2]
    t/=np.maximum(1e-10,np.linalg.norm(t,axis=1)[:,None])
    a=np.arange(n)*2*pi/n
    u=np.eye(3)[np.argmin(abs(t[0]))]
    v=[]
    for x,d,r in zip(p,t,rr):
        u=norm(u-np.dot(u,d)*d)
        if np.linalg.norm(u)<.2:u=norm(np.cross(d,np.eye(3)[np.argmin(abs(d))]))
        v.extend(x+max(1e-6,r)*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*np.cross(d,u)))
    f=grid(n,len(p),closed)
    if not closed:f.extend([tuple(reversed(range(n))),tuple(range(len(v)-n,len(v)))])
    mesh(v,f,color,bone)
def rod(a,b,r1,r2,color,bone,n=16):tube([a,b],[r1,r2],color,bone,n)
def torus(center,rx,ry,r,color,bone,n=32,m=8,rot=None):
    a=np.arange(n)*2*pi/n
    tube(np.stack((rx*np.cos(a),ry*np.sin(a),0*a),1)@matrix(rot).T+center,r,color,bone,m,True)
