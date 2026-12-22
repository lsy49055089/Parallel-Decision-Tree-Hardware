#!/usr/bin/env python3
"""Independent reference for Figure 2 and regression fixtures; not RTL simulation."""
from collections import defaultdict

COMMON = {0:(1,2),1:(3,4),2:(5,6),3:(7,8)}
TREES = [
    ({**COMMON,5:(9,10),6:(11,12),7:(13,14),12:(15,16)},
     {4:0,8:1,9:2,10:1,11:0,13:1,14:2,15:2,16:0},
     [(-1,1,1,1),(-1,-1,1,1),(-1,-1,-1,-1),(-1,-1,-1,1),
      (1,-1,-1,1),(1,-1,1,1),(1,1,-1,1),(1,1,1,-1),(1,1,1,1)],
     [4,8,13,14,9,10,11,15,16]),
    ({**COMMON,5:(11,12),6:(13,14),7:(15,16),12:(25,26)},
     {4:0,8:1,11:2,13:0,14:1,15:0,16:2,25:2,26:1},
     [(-1,1,1,1),(-1,-1,1,1),(-1,-1,-1,-1),(-1,-1,-1,1),
      (1,-1,-1,1),(1,-1,1,-1),(1,-1,1,1),(1,1,-1,1),(1,1,1,1)],
     [4,8,15,16,11,25,26,13,14])
]
FEATURE={0:0,1:1,2:1,3:2,5:2,6:2,7:3,12:3}
for mode,(tree,classes,vectors,expected) in enumerate(TREES):
    depths=defaultdict(int)
    for i in range(37):
        x=vectors[i%9]
        path=[0]
        while path[-1] in tree:
            node=path[-1]
            path.append(tree[node][int(x[FEATURE[node]]>=0)])
        leaf=path[-1]
        assert leaf==expected[i%9], (mode,i,path)
        assert leaf in classes
        depths[len(path)-1]+=1
    assert set(depths)=={2,3,4}
    print(f"REFERENCE only fixture={mode}: 37/37 expected paths; depths {dict(sorted(depths.items()))}")
print("REFERENCE expected (NOT measured RTL): LV2 6/4, LV3 9/8, LV4 12/8; arithmetic-mean 1.375")
