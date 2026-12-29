const admin = require('firebase-admin');
const https = require('https');
const { URL } = require('url');
admin.initializeApp({credential:admin.credential.applicationDefault(),projectId:'swad-ka-jadu'});
const db=admin.firestore();
const allowed=['myscheme.gov.in','pib.gov.in','punjab.gov.in','india.gov.in'];
async function get(url){return new Promise((resolve,reject)=>{const u=new URL(url);if(!allowed.includes(u.hostname))return reject(Error('Blocked domain '+u.hostname));https.get(u,{headers:{'User-Agent':'SEVA-SANGAM-scheme-reader/1.0'}},r=>{let b='';r.setEncoding('utf8');r.on('data',c=>b+=c);r.on('end',()=>{if(r.statusCode<200||r.statusCode>=300)return reject(Error('HTTP '+r.statusCode+' '+url));resolve({url,html:b.slice(0,160000)});});}).on('error',reject);});}
async function main(){
 const reqs=await db.collection('governmentSchemeRequests').where('status','==','queued').limit(2).get();
 for(const doc of reqs.docs){await doc.ref.update({status:'processing',startedAt:admin.firestore.FieldValue.serverTimestamp()});
  const results=[],errors=[];
  for(const domain of allowed){try{const page=await get('https://'+domain+'/');const text=page.html.replace(/<script[\s\S]*?<\/script>/gi,' ').replace(/<style[\s\S]*?<\/style>/gi,' ').replace(/<[^>]+>/g,' ').replace(/&nbsp;/g,' ').replace(/\s+/g,' ').slice(0,22000);results.push({domain,url:page.url,text});}catch(e){errors.push({domain,error:String(e.message||e)});}}
  if(!process.env.GEMINI_API_KEY)throw Error('GEMINI_API_KEY repository secret is missing');
  const prompt='आप सरकारी सूचना extractor हैं। केवल नीचे दिए गए सरकारी वेबसाइट HTML text से सत्यापित योजनाएँ और भर्ती सूचनाएँ निकालें। तथ्य न गढ़ें। हर रिकॉर्ड में exact sourceUrl उसी allowlisted domain का होना चाहिए। अनिश्चित/अनुपस्थित field खाली string हो। केवल JSON array दें। स्कीम fields: type=scheme,region central|punjab,name,department,category,benefit,eligibility,documents,startDate,deadline,sourceUrl,priority. नौकरी fields: type=job,region,name,department,posts,education,age,fee,formStart,deadline,examDate,documents,sourceUrl,category=सरकारी नौकरी,priority. कोई link न हो तो record न दें.\n'+JSON.stringify(results);
  const response=await fetch('https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key='+encodeURIComponent(process.env.GEMINI_API_KEY),{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({contents:[{parts:[{text:prompt}]}],generationConfig:{responseMimeType:'application/json',temperature:0.1}})});
  if(!response.ok)throw Error('Gemini API '+response.status+': '+(await response.text()).slice(0,800));
  const payload=await response.json();const raw=payload.candidates?.[0]?.content?.parts?.[0]?.text||'[]';const items=JSON.parse(raw);
  let count=0;for(const item of items){let u;try{u=new URL(item.sourceUrl);}catch{continue;}if(!allowed.includes(u.hostname)||!item.name||!item.type)continue;const jobFields=['posts','education','age','fee','formStart','deadline','examDate','documents'];const validJob=item.type==='job'&&jobFields.every(k=>item[k]!==undefined&&String(item[k]).trim()!=='');const validScheme=item.type==='scheme';if(!validJob&&!validScheme)continue;
   const id=require('crypto').createHash('sha256').update(item.sourceUrl+'|'+item.name).digest('hex');
   await db.collection('governmentSchemeDrafts').doc(id).set({...item,status:'pending',createdAt:admin.firestore.FieldValue.serverTimestamp(),sourceDomain:u.hostname,requestId:doc.id,deleteAfter:item.deadline?admin.firestore.Timestamp.fromDate(new Date(new Date(item.deadline).getTime()+7*86400000)):null},{merge:true});count++;
  }
  await doc.ref.update({status:'completed',draftCount:count,sourceErrors:errors,completedAt:admin.firestore.FieldValue.serverTimestamp()});
 }
 for(const collection of ['governmentSchemes','governmentSchemeDrafts']){const expired=await db.collection(collection).where('deleteAfter','<=',admin.firestore.Timestamp.now()).limit(200).get();for(const d of expired.docs)await d.ref.delete();}
}
main().catch(e=>{console.error(e);process.exit(1);});
