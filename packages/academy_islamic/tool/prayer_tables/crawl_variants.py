#!/usr/bin/env python3
"""Fetch the second timetables («Name 1») for every non-calculated place.
Matches a place to a sitemap URL by the page's own title and coordinates.

Run from a scratch directory that holds `russia.txt` (the city paths of the
Russian sitemap); tables already in `../sajda/cities` only name their URL
first. Writes `cities/<id>.json`, skips what is there; then add_variants.py."""
import json,re,html,subprocess,sys,os,time,glob,math
from pathlib import Path
P=str(Path(__file__).resolve().parent/'sources')+'/'
doc=json.load(open(P+'namaz-times-cities-2026.json'))
co=json.load(open(P+'coordinates.json'))
UA='prayer-times-check/1.0'
PAUSE=6  # seconds between requests: one at a time, the site limits the rate
def get(url):
    for i in range(3):
        time.sleep(PAUSE)
        r=subprocess.run(['curl','-sL','-m','60','-A',UA,url,'-w','\n%{http_code}'],capture_output=True)
        out=r.stdout.decode('utf-8','replace'); body,_,code=out.rpartition('\n')
        if code=='200' and len(body)>50000: return body
        if code in('403','429'):
            print('STOP: refused',code,flush=True); sys.exit(2)
        if code=='404': return None
    return None
norm=lambda s:re.sub(r'[^а-я0-9]','',s.lower().replace('ё','е').replace('\u0301',''))
def meta(t):
    s=t.replace('\\"','"')
    g=lambda p:(re.search(p,s) or [None,None])[1]
    title=html.unescape(g(r'<title>([^<]+)</title>') or '')
    return {'title':title,'lat':float(g(r'"latitude":([\d.\-]+)') or 0),'lon':float(g(r'"longitude":([\d.\-]+)') or 0),
            'method':g(r'"methodName":"([^"]+)"'),'tz':g(r'"timeZone":"([^"]+)"')}
def rows_of(t):
    rows=[]
    for tr in re.findall(r'<tr[^>]*>(.*?)</tr>',t,flags=re.S):
        c=[re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>','',x))).strip() for x in re.findall(r'<t[dh][^>]*>(.*?)</t[dh]>',tr,flags=re.S)]
        if len(c)>=7 and re.search(r'^\D+ \d+',c[0]) and all(re.fullmatch(r'\d\d:\d\d',x) for x in c[1:7]):
            rows.append((int(re.search(r'(\d+)',c[0]).group(1)),c[1:7]))
    return rows
TR=dict(zip('абвгдежзийклмнопрстуфхцчшщъыьэюя',['a','b','v','g','d','e','zh','z','i','y','k','l','m','n','o','p','r','s','t','u','f','kh','ts','ch','sh','shch','','y','','e','yu','ya']))
tr=lambda s:''.join(TR.get(c,c if c.isalnum() else '') for c in s.lower().replace('ё','е'))
urls=open('russia.txt').read().split()
slug=lambda u:u.split('/')[-2].replace('-','')
non=[c for c in doc['cities'] if c['dataKind']!='calculated']
have={}
for f in glob.glob('../sajda/cities/*.json'):
    d=json.load(open(f)); have.setdefault(norm(d['name']),[]).append(d['url'])
import difflib
def km(a,b,c,d): return math.hypot((a-c)*111,(b-d)*111*math.cos(math.radians(a)))
def candidates(c):
    key=tr(c['name'])
    known=have.get(norm(c['name']),[])
    def score(u):
        s=slug(u); tail=s[-len(key)-2:]
        return max(difflib.SequenceMatcher(None,key,s[-n:]).ratio() for n in range(max(3,len(key)-2),len(key)+4))
    ranked=sorted(urls,key=score,reverse=True)
    return known+[u for u in ranked[:4] if score(u)>0.6 and u not in known]
def do(c):
    out=f"cities/{c['id']}.json"
    if os.path.exists(out): return c['name'],'cached'
    w=co.get(c['id'])
    if not w: return c['name'],'no coords'
    for u in candidates(c):
        t=get(f'https://sajda.com{u}/2026-01')
        if t is None: continue
        m=meta(t); dist=km(w['lat'],w['lon'],m['lat'],m['lon'])
        if norm(c['name']) not in norm(m['title']) or dist>40: continue
        res={'id':c['id'],'name':c['name'],'url':u,'km':round(dist,1),**m,'months':{'1':rows_of(t)}}
        for mo in range(2,13):
            t=get(f'https://sajda.com{u}/2026-{mo:02d}')
            res['months'][str(mo)]=rows_of(t) if t else None
        json.dump(res,open(out,'w'),ensure_ascii=False)
        return c['name'],'ok '+u
    return c['name'],'NOT FOUND'
for c in non:
    n,s=do(c); print(n,s,flush=True)
print('DONE')
