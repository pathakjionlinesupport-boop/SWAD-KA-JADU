'use strict';
const {URL}=require('node:url');
const {MODEL_NAME,generateContent}=require('./gemini-config');
const UNAVAILABLE='उपलब्ध नहीं';
function dateAfterToday(value,now){const t=Date.parse(String(value||''));return Number.isFinite(t)&&t>now.getTime();}
function sourcePage(item,batch){return batch.pages.find(p=>p.url===item.sourceUrl);}
function safeApply(item,page){const value=String(item.applyUrl||'').trim();return value&&page.links.includes(value)&&/^https:\/\//.test(value)?value:UNAVAILABLE;}
function clean(value){const s=String(value??'').trim();return s||UNAVAILABLE;}
async function extractBatch(batch,now=new Date()){
 const prompt='केवल नीचे दिए गए इसी वेबसाइट के अधिकतम दो वास्तविक पन्नों से तथ्य निकालें। JSON object लौटाएँ: {"schemes":[],"jobs":[]}। कोई अनुमान या सामान्य परिचय नहीं। हर scheme में name, benefit, eligibility, sourceUrl अनिवार्य हैं। विभाग/दस्तावेज़/अंतिम तारीख/आवेदन लिंक न मिले तो खाली छोड़ें। हर job में name, deadline, sourceUrl अनिवार्य हैं; केवल वास्तविक भर्ती/विज्ञापन, संगठन का परिचय नौकरी नहीं है। deadline YYYY-MM-DD में दें और केवल भविष्य की अंतिम तारीख वाली नौकरी शामिल करें। sourceUrl दिए गए URL में से हूबहू चुनें। applyUrl केवल उसी पन्ने की LINKS सूची से चुनें, अन्यथा खाली। PIB से jobs कभी न निकालें।\nआज की तारीख: '+now.toISOString().slice(0,10)+'\nDOMAIN: '+batch.domain+'\n'+batch.pages.map(p=>'PAGE_URL: '+p.url+'\nLINKS: '+p.links.join('\n')+'\nPAGE_TEXT: '+p.text).join('\n---NEXT_PAGE---\n');
 const d=await generateContent(prompt,process.env.GEMINI_API_KEY);
 let parsed;try{parsed=JSON.parse(d.candidates?.[0]?.content?.parts?.map(p=>p.text||'').join('')||'{}');}catch(e){throw Error('Gemini JSON parse error for '+batch.domain+': '+e.message);}
 const schemes=[],jobs=[];
 for(const x of Array.isArray(parsed.schemes)?parsed.schemes:[]){const p=sourcePage(x,batch);if(!p||!x.name||!x.benefit||!x.eligibility)continue;if(batch.domain==='myscheme.gov.in'&&!/^https:\/\/www\.myscheme\.gov\.in\/schemes\/.+/.test(p.url))continue;schemes.push({type:'scheme',name:clean(x.name),department:clean(x.department),category:clean(x.category),benefit:clean(x.benefit),eligibility:clean(x.eligibility),documents:clean(x.documents),deadline:clean(x.deadline),applyUrl:safeApply(x,p),sourceUrl:p.url,region:clean(x.region),priority:Number(x.priority)||0});}
 if(batch.domain!=='pib.gov.in')for(const x of Array.isArray(parsed.jobs)?parsed.jobs:[]){const p=sourcePage(x,batch);if(!p||!x.name||!dateAfterToday(x.deadline,now))continue;jobs.push({type:'job',name:clean(x.name),department:clean(x.department),posts:clean(x.posts),education:clean(x.education),age:clean(x.age),fee:clean(x.fee),formStart:clean(x.formStart),deadline:clean(x.deadline),examDate:clean(x.examDate),documents:clean(x.documents),applyUrl:safeApply(x,p),sourceUrl:p.url,region:clean(x.region),category:'सरकारी नौकरी',priority:Number(x.priority)||0});}
 return {schemes,jobs};
}
module.exports={extractBatch,UNAVAILABLE};
