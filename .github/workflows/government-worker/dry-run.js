'use strict';
const fs=require('node:fs/promises');

const PAGE='https://www.myscheme.gov.in/schemes/pmmvy';
const UA='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

async function get(url,timeoutMs=9000){
  const controller=new AbortController();
  const timer=setTimeout(()=>controller.abort(),timeoutMs);
  try{
    const r=await fetch(url,{redirect:'follow',signal:controller.signal,headers:{
      'User-Agent':UA,
      'Accept':'text/html,application/xhtml+xml,application/javascript,*/*;q=0.8',
      'Accept-Language':'hi,en-US;q=0.9,en;q=0.8'
    }});
    const body=await r.text();
    return {status:r.status,url:r.url,type:r.headers.get('content-type')||'',body};
  }finally{clearTimeout(timer);}
}
function decode(s){
  return s.replace(/&nbsp;|&#160;/gi,' ')
    .replace(/&amp;/gi,'&').replace(/&quot;/gi,'"')
    .replace(/&#39;|&apos;/gi,"'")
    .replace(/&lt;/gi,'<').replace(/&gt;/gi,'>')
    .replace(/&#(\d+);/g,(_,n)=>String.fromCodePoint(Number(n)))
    .replace(/&#x([0-9a-f]+);/gi,(_,n)=>String.fromCodePoint(parseInt(n,16)));
}
function visibleText(html){
  return decode(html
    .replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi,' ')
    .replace(/<style\b[^>]*>[\s\S]*?<\/style>/gi,' ')
    .replace(/<svg\b[^>]*>[\s\S]*?<\/svg>/gi,' ')
    .replace(/<noscript\b[^>]*>[\s\S]*?<\/noscript>/gi,' ')
    .replace(/<!--[\s\S]*?-->/g,' ')
    .replace(/<[^>]*>/g,' '))
    .replace(/\s+/g,' ').trim();
}
function apiMatches(source){
  const found=new Set();
  const patterns=[
    /https?:\\?\/\\?\/api\.myscheme\.gov\.in[^\s"'`<>\\]+/gi,
    /(?:https?:\\?\/\\?\/)?api\.myscheme\.gov\.in[^\s"'`<>\\]+/gi
  ];
  for(const re of patterns){
    let m;
    while((m=re.exec(source))){
      found.add(m[0].replace(/\\u0026/g,'&').replace(/\\\//g,'/').replace(/[),;]+$/,''));
      if(found.size>=30)return [...found];
    }
  }
  return [...found];
}
function scriptUrls(html,base){
  const found=new Set();
  const re=/<script\b[^>]*\bsrc\s*=\s*["']([^"']+)["']/gi;
  let m;
  while((m=re.exec(html))){
    try{
      const u=new URL(m[1],base);
      if(u.protocol==='https:'&&u.hostname==='www.myscheme.gov.in')found.add(u.href);
    }catch{}
  }
  return [...found].slice(0,35);
}
async function main(){
  console.log('DIAGNOSTIC_ONLY_NO_GEMINI_NO_FIRESTORE');
  console.log('PAGE '+PAGE);
  const page=await get(PAGE);
  console.log('PAGE_HTTP_STATUS '+page.status);
  console.log('PAGE_FINAL_URL '+page.url);
  console.log('PAGE_CONTENT_TYPE '+page.type);
  if(page.status<200||page.status>=300)throw Error('PMMVY page HTTP '+page.status);
  const text=visibleText(page.body);
  console.log('VISIBLE_TEXT_CHARACTERS '+text.length);
  console.log('VISIBLE_TEXT_FIRST_1000_BEGIN');
  console.log(text.slice(0,1000));
  console.log('VISIBLE_TEXT_FIRST_1000_END');
  console.log('HAS_MAATRI '+(/मातृ/i.test(text)?'YES':'NO'));
  console.log('HAS_5000 '+(/5000/.test(text)?'YES':'NO'));
  const structural=text.length<250||!/(scheme|योजना|मातृ|प्रधानमंत्री|benefit|eligib|लाभ)/i.test(text);
  console.log('PAGE_EMPTY_OR_STRUCTURE_ONLY '+(structural?'YES':'NO'));
  let api=[...apiMatches(page.body)];
  const scripts=scriptUrls(page.body,page.url);
  console.log('SAME_SITE_SCRIPT_BUNDLES '+scripts.length);
  if(structural||api.length===0){
    for(const src of scripts){
      try{
        const bundle=await get(src,6500);
        if(bundle.status>=200&&bundle.status<300){
          for(const u of apiMatches(bundle.body))api.push(u);
        }
      }catch(e){console.log('BUNDLE_SKIPPED '+src+' '+String(e.message||e));}
      api=[...new Set(api)];
      if(api.length>=30)break;
    }
  }
  api=[...new Set(api)];
  console.log('API_MYScheme_ENDPOINT_COUNT '+api.length);
  for(const u of api)console.log('API_MYScheme_ENDPOINT '+u);
  const summary={
    mode:'PMMVY_PAGE_DIAGNOSTIC_ONLY_NO_GEMINI_NO_FIRESTORE',
    page:PAGE,status:page.status,finalUrl:page.url,contentType:page.type,
    visibleTextCharacters:text.length,first1000:text.slice(0,1000),
    hasMaatri:/मातृ/i.test(text),has5000:/5000/.test(text),
    emptyOrStructureOnly:structural,scriptBundlesChecked:scripts.length,
    apiEndpoints:api
  };
  await fs.writeFile('pmmvy-page-diagnostic.json',JSON.stringify(summary,null,2)+'\n');
}
main().catch(async e=>{
  console.error('DIAGNOSTIC_ERROR '+(e.stack||e));
  try{await fs.writeFile('pmmvy-page-diagnostic.json',JSON.stringify({mode:'PMMVY_PAGE_DIAGNOSTIC_ONLY_NO_GEMINI_NO_FIRESTORE',error:String(e.stack||e)},null,2)+'\n');}catch{}
  process.exitCode=1;
});
