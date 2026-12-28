import sys; from simview import *
P=[(-9*.6-1.,-8*.0-6.5,1.9)]
for i,k in enumerate(sys.argv[1:]):
    view([k],[((-4.5,-6.0,1.5),(.0,0,.80),-1.9),((5.5,-5,1.4),(.1,0,.80),-1.9)],f'/tmp/v_{k}.jpg',(800,760),16)
