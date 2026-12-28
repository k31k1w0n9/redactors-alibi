"""an eye as our other people have it: a clear iris with a dark edge, a big pupil, one point of light. points, triangles, colours (linear), in the measure of the eye"""
import numpy as np; from shapes import *
def eye(k,iris=(.205,.300,.370),look=(0.,0.)):
    a=np.concatenate([np.linspace(0,.62,46),np.linspace(.66,np.pi,26)]); b=np.linspace(0,2*np.pi,72,endpoint=False); A,B=np.meshgrid(a,b,indexing='ij'); d=np.stack([np.sin(A)*np.cos(B),np.sin(A)*np.sin(B),-np.cos(A)],-1); V,F=grid(d,True); t=np.arccos(np.clip(-V[:,2],-1,1)); w=np.arctan2(V[:,1],V[:,0]); s_=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
    white=np.array([.70,.67,.62])*(1-.30*s_(.8,1.35,t))[:,None]; ray=.5+.5*np.sin(w*19+2*np.sin(w*5)); ir=np.array(iris)*(.70+.35*ray*s_(.20,.34,t)+.30*np.clip(-np.sin(w),0,1))[:,None]; ir=ir*(1-.82*s_(.40,.475,t))[:,None]; c=np.where((t<.475)[:,None],ir,white); k_=s_(.455,.50,t)[:,None]; c=ir*(1-k_)+white*k_; p_=s_(.215,.175,t)[:,None]; c=c*(1-p_)+np.array([.010,.010,.012])*p_
    g=np.arccos(np.clip(V@np.array([-.17,.24,-.956])/np.linalg.norm([-.17,.24,-.956]),-1,1)); q=s_(.075,.050,g)[:,None]; c=c*(1-q)+np.array([.95,.95,.93])*q; return V*k*.985,F,c
