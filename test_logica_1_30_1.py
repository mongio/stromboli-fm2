#!/usr/bin/env python3
"""Independent integer-mapping regression tests, no firmware or hardware required."""
def old_loop(x, fb):
    a=(x*256*(327*fb))//32768
    a=max(-32768,min(32767,a))
    return a//256

def new_loop(x, fb):
    a=(x*256*(327*fb))//32768
    a=max(-32768,min(32767,a))
    return (a+255)//256 if a<0 and fb<100 else a//256

def new_pd_index(wave):
    return min(wave+1,5)-1  # new PD table index after subtracting 5

for w in range(8):
    idx=new_pd_index(w)
    assert 0<=idx<=4,(w,idx)
assert [new_pd_index(i) for i in range(8)]==[0,1,2,3,4,4,4,4]
for fb in (1,10,30,50,80,99):
    assert old_loop(-1,fb)==-1,(fb,old_loop(-1,fb))
    assert new_loop(-1,fb)==0,(fb,new_loop(-1,fb))
    # A finite, isolated 8-bit impulse must eventually decay to zero for Fb < 100.
    for x in range(-128,128):
        v=x
        for _ in range(500):
            v=new_loop(v,fb)
            if v==0:break
        assert v==0,(fb,x,v)
assert new_loop(-1,100)==-1
print('PASS: PD wave maps 0..7 -> 0..4; -1 LSB disappears at Fb 1..99; feedback 100 unchanged.')
