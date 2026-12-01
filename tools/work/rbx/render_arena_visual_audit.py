#!/usr/bin/env python3
import csv, math, sys
from pathlib import Path
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
from matplotlib.colors import to_rgba

src = Path(sys.argv[1]); out = Path(sys.argv[2]); out.parent.mkdir(parents=True, exist_ok=True)
rows=[]
with src.open() as f:
    for row in csv.DictReader(f, delimiter='\t'):
        for k in ('px','py','pz','sx','sy','sz','r','g','b','transparency'):
            row[k]=float(row[k])
        rows.append(row)

def rgba(row, alpha=1.0):
    return (row['r'], row['g'], row['b'], alpha * (1-row['transparency']))

fig = plt.figure(figsize=(16,9), facecolor='#0b2030')
ax = fig.add_subplot(121, facecolor='#8dd9e6')
side = fig.add_subplot(122, facecolor='#8dd9e6')
seen=set(); pillar_centers={}
for row in rows:
    parent=row['parent']
    # Keep the four intended visual surfaces for the outer pillars; ignore decorative rings in the overview.
    m=next((p for p in parent.split('.') if p.startswith('Outer') and p[5:].isdigit()), None)
    if not m or row['transparency'] >= .98: continue
    x,z=row['px'],row['pz']; w,d=row['sx'],row['sz']
    key=(m, round(x,1), round(z,1))
    if key in seen: continue
    seen.add(key); pillar_centers.setdefault(m,(x,z,row));
    ax.add_patch(Rectangle((x-w/2,z-d/2),w,d,facecolor=rgba(row),edgecolor='#132337',linewidth=1.2))
    if row['sy'] > 50:
        ax.text(x,z,m.replace('Outer',''),ha='center',va='center',fontsize=9,fontweight='bold',color='white',
                bbox=dict(boxstyle='round,pad=.22',facecolor='#132337',alpha=.78,edgecolor='none'))
# Center pillar if present
for row in rows:
    if 'MiddlePillar' in row['parent'] and row['sy'] > 50 and row['transparency'] < .98:
        ax.add_patch(Rectangle((row['px']-row['sx']/2,row['pz']-row['sz']/2),row['sx'],row['sz'],facecolor=rgba(row),edgecolor='#132337',linewidth=2))
        ax.text(row['px'],row['pz'],'CENTER',ha='center',va='center',fontsize=8,fontweight='bold',color='#132337')
        break
ax.set_title('LIVE ARENA — TOP-DOWN READ',color='white',fontsize=14,fontweight='bold',pad=12)
ax.set_xlabel('X position'); ax.set_ylabel('Z position'); ax.set_aspect('equal','box'); ax.grid(alpha=.18,color='white')
# Side profile: every pillar's tallest nontransparent surface, normalized by x/z center.
for name,(x,z,_) in sorted(pillar_centers.items()):
    parts=[r for r in rows if name in r['parent'] and r['transparency'] < .98]
    if not parts: continue
    top=max(parts,key=lambda r:r['py']+r['sy']/2); lo=min(r['py']-r['sy']/2 for r in parts); hi=max(r['py']+r['sy']/2 for r in parts)
    side.add_patch(Rectangle((x-top['sx']/2,lo),top['sx'],hi-lo,facecolor=rgba(top),edgecolor='#132337',linewidth=1))
    side.text(x,(lo+hi)/2,name.replace('Outer',''),ha='center',va='center',fontsize=8,color='white',fontweight='bold')
side.set_title('LIVE ARENA — SIDE / SILHOUETTE READ',color='white',fontsize=14,fontweight='bold',pad=12)
side.set_xlabel('X position'); side.set_ylabel('Y height'); side.grid(alpha=.18,color='white'); side.set_aspect('auto')
for a in (ax,side):
    a.tick_params(colors='white');
    for s in a.spines.values(): s.set_color('#29465b')
fig.suptitle('Survive On Pillars — deterministic geometry audit from current private place',color='white',fontsize=18,fontweight='bold')
fig.text(.5,.02,'Geometry and colors are extracted from the live .rbxl; this is not a Roblox client screenshot.',ha='center',color='#d2edf2',fontsize=10)
fig.tight_layout(rect=(0,0.04,1,.94)); fig.savefig(out,dpi=180); print(out)
