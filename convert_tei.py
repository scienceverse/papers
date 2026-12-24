# Convert the PDFs of a corpus to GROBID XML (TEI), several at a time, with the
# same request as metacheck's convert_grobid(). Files already there are skipped.
# Usage: python convert_tei.py <PDF folder> <TEI folder> [--workers 4] [--grobid URL]
import sys,os,csv,time,subprocess,argparse,xml.dom.minidom as x
from concurrent.futures import ThreadPoolExecutor
a=argparse.ArgumentParser(); a.add_argument('pdf'); a.add_argument('tei'); a.add_argument('--workers',type=int,default=4); a.add_argument('--grobid',default='http://localhost:8070'); a=a.parse_args()
os.makedirs(a.tei,exist_ok=True)
def one(f):
    out=os.path.join(a.tei,f[:-4]+'.xml'); tmp=out+'.part'; t=time.time(); err=''
    for k in range(4):
        r=subprocess.run(['curl','-s','-m','600','-o',tmp,'-w','%{http_code}','--form',f'input=@"{os.path.join(a.pdf,f)}"']+sum([['--form-string',s] for s in ('start=-1','end=-1','consolidateCitations=0','consolidateHeader=0','consolidateFunders=0','includeRawCitations=1')],[])+[a.grobid+'/api/processFulltextDocument'],capture_output=True,text=True)
        err=r.stdout
        if r.stdout=='200':
            try: x.parse(tmp); os.replace(tmp,out); return f,True,'',round(time.time()-t,1)
            except Exception as e: err='not valid XML: '+str(e)[:80]
        elif r.stdout in('204','400','500'):
            err+=' '+(open(tmp,encoding='utf8',errors='replace').read(150) if os.path.exists(tmp) else '')
            if k==1: break
        time.sleep(5 if r.stdout=='503' else 15)
    return f,False,err,round(time.time()-t,1)
todo=[f for f in sorted(os.listdir(a.pdf)) if f.endswith('.pdf') and not os.path.exists(os.path.join(a.tei,f[:-4]+'.xml'))]
print('to convert',len(todo),flush=True); t0=time.time(); bad=0; log=os.path.join(os.path.dirname(os.path.abspath(a.tei)),'convert_log.csv'); new=not os.path.exists(log)
with open(log,'a',newline='',encoding='utf8') as h, ThreadPoolExecutor(a.workers) as p:
    w=csv.writer(h); new and w.writerow(['pdf_file','converted','error','seconds','time'])
    for r in p.map(one,todo):
        w.writerow(list(r)+[time.strftime('%Y-%m-%d %H:%M:%S')]); h.flush()
        if not r[1]: bad+=1; print('FAILED',r[0],r[2],flush=True)
print('converted',len(todo)-bad,'failed',bad,'minutes',round((time.time()-t0)/60,1))
