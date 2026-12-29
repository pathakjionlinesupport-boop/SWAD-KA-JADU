'use strict';
const {URL}=require('node:url');
const SOURCES=[
{domain:'myscheme.gov.in',roots:['https://www.myscheme.gov.in/search']},
{domain:'pib.gov.in',roots:['https://www.pib.gov.in/','https://www.pib.gov.in/sitemap.xml']},
{domain:'punjab.gov.in',roots:['https://punjab.gov.in/recruitments/']},
{domain:'india.gov.in',roots:['https://www.india.gov.in/']},
{domain:'ssc.gov.in',roots:['https://ssc.gov.in/home/notice-board']},
{domain:'upsc.gov.in',roots:['https://upsc.gov.in/']},
{domain:'rrb.indianrailways.gov.in',roots:['https://rrb.indianrailways.gov.in/']},
{domain:'ibps.in',roots:['https://www.ibps.in/']},
{domain:'sssb.punjab.gov.in',roots:['https://sssb.punjab.gov.in/']}];
const limits={'myscheme.gov.in':60,'pib.gov.in':30};
const hosts=new Set(SOURCES.flatMap(s=>[s.domain,'www.'+s.domain]));
const UA='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';
function safe(raw,base){try{const u=new URL(raw,base);if(u.protocol!=='https:'||!hosts.has(u.hostname))return null;u.hash='';return u.href;}catch{return null;}}
function plain(h){return h.replace(/<[^>]*>/g,' ').replaceAll('&nbsp;',' ').replaceAll('&#160;',' ').replaceAll('&amp;','&').replaceAll('&quot;','"').replaceAll('&#39;',"'").replaceAll('\n',' ').replaceAll('\r',' ').replaceAll('\t',' ').split(' ').filter(Boolean).join(' ').slice(0,9000);}
function links(h,b,domain){const a=new Set();let m;const re=/href=["']([^"']+)["']/gi;while((m=re.exec(h))){const u=safe(m[1],b);if(!u)continue;const path=new URL(u).pathname.toLowerCase();if(['.png','.jpg','.jpeg','.gif','.svg','.ico','.webp','.woff','.woff2','.ttf','.css','.js','.json','.pdf'].some(ext=>path.endsWith(ext)))continue;if(domain==='myscheme.gov.in'&&!path.startsWith('/schemes/'))continue;a.add(u);}return [...a];}
async function page(raw,domain,allowIndex=false){const c=new AbortController(),timer=setTimeout(()=>c.abort(),9000);try{const r=await fetch(raw,{redirect:'follow',signal:c.signal,headers:{'User-Agent':UA,'Accept':'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8','Accept-Language':'en-IN,en;q=0.9,hi;q=0.8'}});if(!r.ok)throw Error('HTTP '+r.status+' '+r.statusText);const u=safe(r.url,raw);if(!u)throw Error('redirect outside official allowlist: '+r.url);if(domain==='myscheme.gov.in'&&!allowIndex&&!new URL(u).pathname.startsWith('/schemes/'))throw Error('not a myScheme detail page: '+u);const ct=r.headers.get('content-type')||'';if(!ct.includes('html')&&!ct.includes('xml')&&!ct.includes('text'))throw Error('unsupported content-type: '+ct);const h=(await r.text()).slice(0,200000);return {domain,url:u,text:plain(h),links:links(h,u,domain)};}finally{clearTimeout(timer);}}
async function crawl(){const pages=[],counts=[];for(const s of SOURCES){const limit=limits[s.domain]||20,q=[],seen=new Set(),errors=[];let opened=0;if(s.domain==='myscheme.gov.in'){try{const index=await page(s.roots[0],s.domain,true);q.push(...index.links);console.log('MYSCHEME_INDEX links='+index.links.length+' source='+index.url);}catch(e){errors.push(s.roots[0]+' => '+String(e.message||e));console.error('FETCH_ERROR '+s.domain+' '+s.roots[0]+' => '+String(e.message||e));}}else q.push(...s.roots);while(q.length&&seen.size<limit){const u=q.shift();if(seen.has(u))continue;seen.add(u);try{const p=await page(u,s.domain);if(s.domain==='myscheme.gov.in'&&!new URL(p.url).pathname.startsWith('/schemes/'))continue;opened++;pages.push(p);for(const l of p.links)if(!seen.has(l)&&!q.includes(l)&&seen.size+q.length<limit*2)q.push(l);}catch(e){errors.push(u+' => '+String(e.message||e));console.error('FETCH_ERROR '+s.domain+' '+u+' => '+String(e.message||e));}}counts.push({website:s.domain,attempted:seen.size,opened,errors});console.log('SITE '+s.domain+' opened='+opened+'/'+seen.size);if(!opened)console.warn('SITE_SKIPPED '+s.domain+' '+(errors[0]||'no page opened'));}return {pages,counts};}
function batches(pages){const grouped=new Map();for(const p of pages){if(!grouped.has(p.domain))grouped.set(p.domain,[]);grouped.get(p.domain).push(p);}const out=[];for(const [domain,ps] of grouped){for(let i=0;i<ps.length;i+=2)out.push({domain,pages:ps.slice(i,i+2)});}return out;}
module.exports={crawl,batches};
