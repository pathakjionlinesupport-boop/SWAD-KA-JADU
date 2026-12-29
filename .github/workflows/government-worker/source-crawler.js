'use strict';
const {URL}=require('node:url');

const HOSTS=new Set([
  'myscheme.gov.in','www.myscheme.gov.in',
  'upsc.gov.in','www.upsc.gov.in',
  'ibps.in','www.ibps.in','ibpsreg.ibps.in'
]);
const UA='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';
const MYSCHEME_FALLBACK=[
  'https://www.myscheme.gov.in/schemes/pmmvy',
  'https://www.myscheme.gov.in/schemes/pmuy2'
];
const LIMITS={'myscheme.gov.in':60,'upsc.gov.in':1,'ibps.in':20};

function safe(raw,base){
  try{
    const u=new URL(raw,base);
    if(u.protocol!=='https:'||!HOSTS.has(u.hostname))return null;
    u.hash='';
    return u.href;
  }catch{return null;}
}
function plain(html){
  return html
    .replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi,' ')
    .replace(/<style\b[^>]*>[\s\S]*?<\/style>/gi,' ')
    .replace(/<[^>]*>/g,' ')
    .replaceAll('&nbsp;',' ').replaceAll('&#160;',' ')
    .replaceAll('&amp;','&').replaceAll('&quot;','"')
    .replaceAll('&#39;',"'").replaceAll('&#8217;',"'")
    .replaceAll('&#8211;','-').replaceAll('&#8377;','₹')
    .replace(/\s+/g,' ').trim().slice(0,14000);
}
function links(html,base,domain){
  const found=new Set();
  const re=/href\s*=\s*["']([^"']+)["']/gi;
  let m;
  while((m=re.exec(html))){
    const u=safe(m[1],base);
    if(!u)continue;
    const parsed=new URL(u),p=parsed.pathname.toLowerCase();
    if(/\.(?:png|jpe?g|gif|svg|ico|webp|woff2?|ttf|css|js|json|pdf|zip)$/i.test(p))continue;
    if(domain==='myscheme.gov.in'&&!/^\/schemes\/[a-z0-9-]+\/?$/i.test(parsed.pathname))continue;
    if(domain==='ibps.in'&&!['ibps.in','www.ibps.in','ibpsreg.ibps.in'].includes(parsed.hostname))continue;
    found.add(u);
  }
  return [...found];
}
async function request(raw,timeoutMs=7000){
  const controller=new AbortController();
  const timer=setTimeout(()=>controller.abort(),timeoutMs);
  try{
    const response=await fetch(raw,{
      redirect:'follow',signal:controller.signal,
      headers:{'User-Agent':UA,'Accept':'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8','Accept-Language':'en-IN,en;q=0.9,hi;q=0.8'}
    });
    if(!response.ok)throw Error('HTTP '+response.status+' '+response.statusText);
    const finalUrl=safe(response.url,raw);
    if(!finalUrl)throw Error('redirect outside official allowlist: '+response.url);
    const contentType=response.headers.get('content-type')||'';
    if(!/html|xml|text/i.test(contentType))throw Error('unsupported content-type: '+contentType);
    return {url:finalUrl,contentType,body:(await response.text()).slice(0,3000000)};
  }finally{clearTimeout(timer);}
}
async function page(raw,domain){
  const result=await request(raw);
  const parsed=new URL(result.url);
  if(domain==='myscheme.gov.in'&&!/^\/schemes\/[a-z0-9-]+\/?$/i.test(parsed.pathname))
    throw Error('not a myScheme detail page: '+result.url);
  const text=plain(result.body);
  const normalizedText=domain==='ibps.in'
    ?text.replace(/\bEnds On\b/gi,'Last Date').replace(/\bEnd Date\b/gi,'Last Date').replace(/\bClosing Date\b/gi,'Last Date')
    :text;
  return {domain,url:result.url,text:normalizedText,links:links(result.body,result.url,domain)};
}
function sitemapLocations(xml){
  const out=[];
  const re=/<loc>\s*([\s\S]*?)\s*<\/loc>/gi;
  let m;
  while((m=re.exec(xml))){
    const raw=m[1].trim().replaceAll('&amp;','&').replaceAll('&lt;','<').replaceAll('&gt;','>');
    const u=safe(raw,'https://www.myscheme.gov.in/');
    if(u)out.push(u);
  }
  return [...new Set(out)];
}
async function mySchemeUrls(errors){
  const sitemap='https://www.myscheme.gov.in/sitemap.xml';
  const detail=new Set();
  try{
    const root=await request(sitemap);
    let locations=sitemapLocations(root.body);
    for(const u of locations){
      const p=new URL(u).pathname;
      if(/^\/schemes\/[a-z0-9-]+\/?$/i.test(p))detail.add(u);
    }
    const childMaps=locations.filter(u=>/\.xml(?:$|\?)/i.test(u)).slice(0,8);
    if(!detail.size){
      for(const child of childMaps){
        try{
          const childResult=await request(child);
          for(const u of sitemapLocations(childResult.body)){
            if(/^\/schemes\/[a-z0-9-]+\/?$/i.test(new URL(u).pathname))detail.add(u);
          }
        }catch(e){
          errors.push(child+' => '+String(e.message||e));
          console.warn('SITEMAP_CHILD_SKIPPED '+child+' '+String(e.message||e));
        }
        if(detail.size>=LIMITS['myscheme.gov.in'])break;
      }
    }
    console.log('MYSCHEME_SITEMAP '+root.url+' detail_links='+detail.size);
  }catch(e){
    errors.push(sitemap+' => '+String(e.message||e));
    console.warn('SITEMAP_ERROR '+sitemap+' '+String(e.message||e));
  }
  if(!detail.size){
    console.log('MYSCHEME_SITEMAP_EMPTY_USING_VERIFIED_FALLBACKS '+MYSCHEME_FALLBACK.length);
    for(const u of MYSCHEME_FALLBACK)detail.add(u);
  }
  return [...detail].slice(0,LIMITS['myscheme.gov.in']);
}
async function crawl(){
  const pages=[],counts=[];
  const schemeErrors=[];
  const schemeUrls=await mySchemeUrls(schemeErrors);
  let schemeOpened=0;
  for(const u of schemeUrls){
    try{const p=await page(u,'myscheme.gov.in');pages.push(p);schemeOpened++;}
    catch(e){schemeErrors.push(u+' => '+String(e.message||e));console.warn('SOURCE_SKIPPED myscheme.gov.in '+u+' => '+String(e.message||e));}
  }
  counts.push({website:'myscheme.gov.in',attempted:schemeUrls.length,opened:schemeOpened,errors:schemeErrors});

  const upscErrors=[];
  const upscUrl='https://www.upsc.gov.in/active-examinations/';
  try{pages.push(await page(upscUrl,'upsc.gov.in'));}
  catch(e){upscErrors.push(upscUrl+' => '+String(e.message||e));console.warn('SOURCE_SKIPPED upsc.gov.in '+upscUrl+' => '+String(e.message||e));}
  counts.push({website:'upsc.gov.in',attempted:1,opened:upscErrors.length?0:1,errors:upscErrors});

  const ibpsErrors=[];
  const ibpsUrl='https://www.ibps.in/index.php/recruitment/';
  let ibpsOpened=0;
  try{
    const listing=await page(ibpsUrl,'ibps.in');
    pages.push(listing);
    ibpsOpened++;
    const registrations=listing.links.filter(u=>new URL(u).hostname==='ibpsreg.ibps.in').slice(0,LIMITS['ibps.in']-1);
    console.log('IBPS_ACTIVE_RECRUITMENT_LINKS '+registrations.length);
    for(const u of registrations){
      try{pages.push(await page(u,'ibps.in'));ibpsOpened++;}
      catch(e){ibpsErrors.push(u+' => '+String(e.message||e));console.warn('SOURCE_SKIPPED ibps.in '+u+' => '+String(e.message||e));}
    }
  }catch(e){
    ibpsErrors.push(ibpsUrl+' => '+String(e.message||e));
    console.warn('SOURCE_SKIPPED ibps.in '+ibpsUrl+' => '+String(e.message||e));
  }
  counts.push({website:'ibps.in',attempted:1+Math.max(0,ibpsOpened-1)+ibpsErrors.length,opened:ibpsOpened,errors:ibpsErrors});

  for(const c of counts){
    console.log('SITE '+c.website+' opened='+c.opened+'/'+c.attempted);
    if(!c.opened)console.warn('SITE_SKIPPED '+c.website);
  }
  return {pages,counts};
}
function batches(pages){
  const grouped=new Map();
  for(const p of pages){
    if(!grouped.has(p.domain))grouped.set(p.domain,[]);
    grouped.get(p.domain).push(p);
  }
  const out=[];
  for(const [domain,items] of grouped){
    for(let i=0;i<items.length;i+=2)out.push({domain,pages:items.slice(i,i+2)});
  }
  return out;
}
module.exports={crawl,batches};
