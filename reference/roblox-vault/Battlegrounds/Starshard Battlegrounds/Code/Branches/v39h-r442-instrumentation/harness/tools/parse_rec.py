import re,json,sys,collections
def parse(path):
    recs=collections.defaultdict(dict); other=[]
    for line in open(path,encoding='utf-8',errors='replace'):
        line=line.rstrip('\n')
        m=re.match(r'^(C\[(\w+)\]|S) (REC|DECODER) (\S+) (\d+)/(\d+) (.*)$',line)
        if m:
            who=m.group(2) or 'server'; key=(m.group(3),who,m.group(4))
            recs[key][int(m.group(5))]=(int(m.group(6)),m.group(7)); continue
        other.append(line)
    out={}
    for (kind,who,name),parts in recs.items():
        n=next(iter(parts.values()))[0]
        if len(parts)!=n: out[f'{kind} {name} {who}']={'INCOMPLETE':sorted(parts)}; continue
        txt=''.join(parts[i][1] for i in range(1,n+1))
        try: out[f'{kind} {name} {who}']=json.loads(txt)
        except Exception as e: out[f'{kind} {name} {who}']={'UNPARSED':txt[:300],'err':str(e)}
    return out,other
if __name__=='__main__':
    o,other=parse(sys.argv[1])
    for k,v in o.items(): print(k, json.dumps(v)[:400])
