import csv, json, subprocess, concurrent.futures, pathlib
from collections import defaultdict
prompts = [
"Give me the overall Boost CTR","How high was the click-through rate for Boost","Show me click through rate by city","What was the Boost CTR by date","Boost click rate",
"Give me the overall cost per click","How much was the Boost CPC","Show the CPC for Boost by city","Give me cost per click by date","Average cost per recorded click",
"Show me the attributed ROAS for Boost","How high is the sales ROAS","Give me attributed ROAS by city","Show the attributed ROAS by date","Return on recorded spend",
"How much is the total ad spend for Boost","Show the Boost ad spend","Give me total ad spend for Boost","What was the recorded advertising cost","Boost spend in rupees"]
old=' '.join(p.read_text().lower() for p in pathlib.Path('reports').glob('M6*.csv') if 'fresh' not in p.name)
sums=defaultdict(lambda:[0.]*5)
for row in csv.DictReader(open('dashboard/ads_performance.csv',encoding='utf-8-sig')):
    for k in ('all',row['city'],row['date']):
        for i,f in enumerate('clicks impressions ad_spend_inr recorded_clicks attributed_gmv_inr'.split()):
            sums[k][i]+=float(row[f])
def check(pair):
    i,q=pair
    dim=next((d for d in ('city','date') if q.endswith('by '+d)),None)
    def expected(k):
        a,b,c,d,e=sums[k]
        return [100*a/b if b else None,c/d if d else None,e/c if c else None,c][i//5]
    keys=[k for k in sums if k!='all' and k[0].isdigit()==(dim=='date')] if dim else ['all']
    ref={k:expected(k) for k in keys}
    try:
        r=json.loads(subprocess.check_output(['curl','-fsS','--max-time','80','--retry','1','https://tomato-ads-api.onrender.com/api/ask','-H','Content-Type: application/json','-d',json.dumps({'question':q})]))
        v=r['value']
        actual={p[dim]:p['value'] for p in v} if dim and v else {'all':v}
        passed=bool(r.get('sql')) and ref.keys()==actual.keys() and all(x==actual[k] or abs(x-actual[k])<0.005 for k,x in ref.items())
        return q,q.lower() in old,len(keys),r['answer'],passed
    except Exception as exc:return q,q.lower() in old,len(keys),str(exc),False
with concurrent.futures.ThreadPoolExecutor(3) as pool,open('reports/M6_fresh.csv','w') as out:
    writer=csv.writer(out)
    writer.writerow(['prompt','prior substring','expected points','response','pass'])
    for r in pool.map(check,enumerate(prompts)):writer.writerow(r);out.flush();print(r)
