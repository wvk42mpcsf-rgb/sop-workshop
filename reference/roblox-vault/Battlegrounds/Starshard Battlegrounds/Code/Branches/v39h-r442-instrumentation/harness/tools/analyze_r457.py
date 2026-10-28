import re,json,sys,hashlib,collections
def load(path):
    chunks=collections.defaultdict(dict); tot={}
    trials={}
    for l in open(path,encoding='utf-8',errors='replace'):
        l=l.rstrip('\n')
        m=re.match(r'C\[([^\]]+)\] PROBE (\S+) (\d+)/(\d+) (.*)$',l)
        if m:
            k=(m.group(1),m.group(2)); chunks[k][int(m.group(3))]=m.group(5); tot[k]=int(m.group(4)); continue
        m=re.match(r'S TRIAL (\S+) flag=(\S+) mode=(\S+) contactExpected=(\S+) hp0=(\S+) hp1=(\S+) serverHits=(\d+)',l)
        if m: trials[m.group(1)]={'flag':m.group(2),'mode':m.group(3),'contactExpected':m.group(4)=='true','hp0':float(m.group(5)),'hp1':float(m.group(6)),'serverHits':int(m.group(7))}
    recs={}
    for k,c in chunks:
        pass
    for k in chunks:
        parts=chunks[k]
        if len(parts)!=tot[k]: recs[k]={'error':'incomplete chunks'}; continue
        recs[k]=json.loads(''.join(parts[i] for i in range(1,tot[k]+1)))
    return trials,recs
def judge(rec,trial):
    r={'role':rec.get('role')}
    ev=rec.get('events') or []
    if rec.get('armError') or rec.get('finishError'): r['verdict']='INVALID'; r['why']=rec.get('armError') or rec.get('finishError'); return r
    tags=[e['tag'] for e in ev]
    r['clip']=rec.get('clip'); r['m1Calls']=rec.get('m1Calls'); r['initialCallSpeed']=rec.get('initialCallSpeed'); r['overflow']=bool(rec.get('overflow')); r['otherM1Track']=bool(rec.get('otherM1Track'))
    r['tags']=[t for t in tags if t not in('pre_animation','pre_render')]
    dl=[e for e in ev if e['tag']=='deadline']
    pa=[e for e in ev if e['tag']=='pause_after']
    ra=[e for e in ev if e['tag']=='restore_after']
    re_=[e for e in ev if e['tag']=='replay_entry']
    inj=[e for e in ev if e['tag']=='injected_play_zero']
    renders=[e['dt'] for e in ev if e['tag']=='pre_render' and e.get('dt')]
    r['renderDtMedianMs']=round(sorted(renders)[len(renders)//2]*1000,1) if renders else None
    r['measuredFps']=round(1/sorted(renders)[len(renders)//2],1) if renders else None
    problems=[]
    if not rec.get('clip'): problems.append('no authored M1 track bound')
    if trial and trial['contactExpected'] and trial['serverHits']<1: problems.append('no server contact')
    if trial and trial['contactExpected'] and not dl: problems.append('no Feel deadline')
    if trial and trial['contactExpected'] and not pa: problems.append('hold never paused the SAME track')
    if r['overflow']: problems.append('overflow')
    if any(e['tag']=='timeout' for e in ev): problems.append('probe timeout')
    if trial and not trial['contactExpected']:
        r['holdOnSameTrack']=bool(pa); r['deadlineSeen']=bool(dl)
        r['verdict']='INVALID' if problems else ('BASELINE-NO-HOLD' if not pa and not dl else 'BASELINE-HOLD-UNEXPECTED')
        if problems: r['why']=problems
        return r
    if problems: r['verdict']='INVALID'; r['why']=problems; return r
    deadline=dl[-1]['deadline']; spd=rec.get('initialCallSpeed')
    r['zeroReplayEntries']=sum(1 for e in re_ if e.get('speed')==0)
    r['replayEntries']=len(re_); r['injected']=bool(inj)
    post=[e for e in ev if e['t']>deadline and e.get('speed') is not None]
    last=[e for e in ev if e.get('speed') is not None][-1]
    r['finalSpeed']=last.get('speed'); r['finalPlaying']=last.get('playing')
    if ra:
        e=ra[0]; render_iv=(r['renderDtMedianMs'] or 16.7)/1000
        r['restoreSpeed']=e.get('speed'); r['restoreSpeedOk']=spd is not None and abs((e.get('speed') or 0)-spd)<=1e-4
        r['restoreLagMs']=round((e['t']-deadline)*1000,2)
        r['restoreTimingOk']= e['t']>=deadline-0.001 and e['t']<=deadline+2*render_iv+0.005
        after=[x for x in ev if x['t']>e['t'] and x['tag']=='pre_animation' and x.get('position') is not None][:2]
        r['progressAfterRestore']= round(after[-1]['position']-e['position'],5) if after and e.get('position') is not None else None
        r['progressOk']= r['progressAfterRestore'] is not None and r['progressAfterRestore']>1e-4
    else:
        r['restoreSpeed']=None; r['restoreSpeedOk']=False; r['progressOk']=False
        pp=[x for x in post if x['tag']=='pre_animation']
        r['progressAfterDeadline']= round(pp[-1]['position']-pp[0]['position'],5) if len(pp)>1 else None
    r['resumedAtOwnedSpeed']= spd is not None and r['finalSpeed'] is not None and abs(r['finalSpeed']-spd)<=1e-3 and (r['finalPlaying'] or r['finalSpeed']==0)
    r['stuckAtZero']= r['finalSpeed']==0 and bool(r['finalPlaying'])
    r['verdict']='OBSERVED'
    return r
if __name__=='__main__':
    out={}
    for path in sys.argv[1:]:
        trials,recs=load(path)
        rows=[]
        for (cl,row),rec in sorted(recs.items(),key=lambda x:(x[0][1],x[0][0])):
            j=judge(rec,trials.get(row)); j['client']=cl; j['trial']=row; j['server']=trials.get(row)
            j['rawSha256']=hashlib.sha256(json.dumps(rec,sort_keys=True).encode()).hexdigest()[:16]
            rows.append(j)
        out[path]=rows
        for j in rows:
            print(j['trial'],j['client'],j['role'],j['verdict'],{k:j.get(k) for k in ('clip','initialCallSpeed','zeroReplayEntries','injected','restoreSpeed','restoreSpeedOk','restoreLagMs','restoreTimingOk','progressAfterRestore','finalSpeed','stuckAtZero','measuredFps','why')})
    json.dump(out,open('/tmp/r457_analysis.json','w'),indent=1)
