'use strict';
const {URL}=require('node:url');
const SOURCES=[
{domain:'myscheme.gov.in',roots:['https://www.myscheme.gov.in/','https://www.myscheme.gov.in/search','https://www.myscheme.gov.in/sitemap.xml']},
{domain:'pib.gov.in',roots:['https://www.pib.gov.in/','https://www.pib.gov.in/sitemap.xml']},
{domain:'punjab.gov.in',roots:['https://punjab.gov.in/recruitments/','https://www.punjab.gov.in/recruitments/','https://punjab.gov.in/government/departments/department-of-personnel/']},
{domain:'india.gov.in',roots:['https://www.india.gov.in/']},
{domain:'ssc.gov.in',roots:['https://ssc.gov.in/home/notice-board','https://ssc.gov.in/']},
{domain:'upsc.gov.in',roots:['https://upsc.gov.in/']},
{domain:'rrb.indianrailways.gov.in',roots:['https://rrb.indianrailways.gov.in/','https://indianrailways.gov.in/railwayboard/']},
{domain:'ibps.in',roots:['https://www.ibps.in/']},
{domain:'sssb.punjab.gov.in',roots:['https://sssb.punjab.gov.in/','https://www.punjabsssb.gov.in/']}];
const limits={'myscheme.gov.in':60,'pib.gov.in':30},hosts=new Set(SOURCES.flatMap(s=>[s.domain,'www.'+s.domain]));
const UA='Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';
function safe(raw,base){try{const u=new URL(raw,base);if(u.protocol!=='https:'||!hosts.has(u.hostname))return null;u.hash='';return u.href;}catch{return null;}}
function plain(h){return h.replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi,' ').replace(/<style\b[^>]*>[\s\S]*?<\/style>/gi,' ').replace(/<[^>]+>/g,' ').replace(/&nbsp;|&#160;/gi,' ').replace(/&amp;/gi,'&').replace(/\s+/g,' ').trim().slice(0,6500);}
function links(h,b){const a=new Set();let m;const re=/(?:href|loc)\s*=\s*["']([^"']+)["']/gi;while((m=re.exec(h))){const u=safe(m[1],b);if(u&&!/\\.(?:png|jpe?g|gif|svg|ico|webp|woff2?|ttf|css|js|json)$/i.test(new URL(u).pathname))a.add(u);}return [...a];}
async function page(raw){let last;for(let n=0;n<2;n++){const c=new AbortController(),t=setTimeout(()=>c.abort(),18000);try{const r=await fetch(raw,{redirect:'follow',signal:c.signal,headers:{'User-Agent':UA,'Accept':'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8','Accept-Language':'en-IN,en;q=0.9,hi;q=0.8'}});const u=safe(r.url,raw);if(!u)throw Error('redirect outside official allowlist: '+r.url);if(!r.ok)throw Error('HTTP '+r.status+' '+r.statusText);const ct=r.headers.get('content-type')||'';if(!/html|xml|text/i.test(ct))throw Error('unsupported content-type: '+ct);const h=(await r.text()).slice(0,160000);return {domain:new URL(u).hostname,url:u,text:plain(h),links:links(h,u)};}catch(e){last=e;}finally{clearTimeout(t);}}throw Error(String(last?.message||last)+(last?.cause?' | cause='+String(last.cause.code||'')+' '+String(last.cause.message||last.cause):''));}
async function crawl(){const pages=[],counts=[];for(const s of SOURCES){const limit=limits[s.domain]||20,q=[...s.roots],seen=new Set(),errors=[];let opened=0;while(q.length&&seen.size<limit){const u=q.shift();if(seen.has(u))continue;seen.add(u);try{const p=await page(u);opened++;pages.push(p);for(const l of p.links)if(!seen.has(l)&&!q.includes(l)&&seen.size+q.length<limit*2)q.push(l);}catch(e){errors.push(u+' => '+String(e.message||e));}}counts.push({website:s.domain,attempted:seen.size,opened,errors});console.log('SITE '+s.domain+' opened='+opened+'/'+seen.size);if(!opened)console.error('SITE_ERROR '+s.domain+' '+(errors[0]||'no page opened'));}return {pages,counts};}
function batches(pages){const m=new Map();for(const p of pages){if(!m.has(p.domain))m.set(p.domain,[]);m.get(p.domain).push(p);}const out=[];for(const [domain,ps] of m)for(let i=0;i<ps.length;i+=4)out.push({domain,pages:ps.slice(i,i+4)});return out;}
module.exports={crawl,batches};
