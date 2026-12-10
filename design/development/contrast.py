#!/usr/bin/env python3
"""WCAG contrast of the inks and typed colour on each ply, plus mixes for secondary text."""
def hx(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def lin(c): return c/12.92 if c<=0.04045 else ((c+0.055)/1.055)**2.4
def L(h): r,g,b=map(lin,hx(h)); return 0.2126*r+0.7152*g+0.0722*b
def cr(a,b):
    la,lb=L(a),L(b); hi,lo=max(la,lb),min(la,lb); return (hi+0.05)/(lo+0.05)
def mix(a,b,t):
    A,B=hx(a),hx(b); return '#'+''.join(f'{round((x+(y-x)*t)*255):02X}' for x,y in zip(A,B))
plies={'pink':'#F4C7D0','white':'#F9F9F6','canary':'#F5E79B'}
inks={'red':'#8C1D33','blue':'#1F45A8','violet':'#5A3DA3','green':'#1C6A4C','black':'#26262B'}
typed='#20243A'
for pn,p in plies.items():
    row=[f'{pn:7}']
    for n,i in inks.items(): row.append(f'{n}:{cr(i,p):.1f}')
    row.append(f'typed:{cr(typed,p):.1f}')
    for n,i in inks.items():
        s=mix(i,p,0.28); row.append(f'{n}2:{cr(s,p):.1f}')
    print(' '.join(row))
# pill text: ply colour on ink
for n,i in inks.items():
    print(n,'pink-on-ink',f"{cr(plies['pink'],i):.1f}",'white-on-ink',f"{cr(plies['white'],i):.1f}",'canary-on-ink',f"{cr(plies['canary'],i):.1f}")
# carbon dark mode
carbon='#17181D'
for pn,p in plies.items(): print('carbon',pn,f'{cr(p,carbon):.1f}', 'mix60', f'{cr(mix(p,carbon,0.38),carbon):.1f}', mix(p,carbon,0.38))
