'use strict';
const MODEL_NAME='gemini-3.5-flash-lite';
let lastRequestAt=0;
const sleep=ms=>new Promise(resolve=>setTimeout(resolve,ms));
async function generateContent(prompt,key){
 const gap=5000-(Date.now()-lastRequestAt);if(gap>0)await sleep(gap);
 let last;
 for(let attempt=1;attempt<=4;attempt++){
  lastRequestAt=Date.now();
  let response;
  try{response=await fetch('https://generativelanguage.googleapis.com/v1beta/models/'+MODEL_NAME+':generateContent?key='+encodeURIComponent(key),{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({contents:[{parts:[{text:prompt}]}],generationConfig:{responseMimeType:'application/json',temperature:0}})});}
  catch(error){last=error;if(attempt===4)break;const wait=Math.min(60000,10000*Math.pow(2,attempt-1));console.warn('GEMINI_RETRY NETWORK wait_ms='+wait+' attempt='+attempt+'/4');await sleep(wait);continue;}
  if(response.ok)return response.json();
  const body=await response.text();last=new Error('Gemini HTTP '+response.status+' '+body.slice(0,900));
  if(![429,500,502,503,504].includes(response.status)||attempt===4)break;
  const match=body.match(/retry in ([0-9.]+)s/i);
  const wait=match?Math.min(60000,Math.ceil(Number(match[1])*1000)+1000):Math.min(60000,10000*Math.pow(2,attempt-1));
  console.warn('GEMINI_RETRY HTTP '+response.status+' wait_ms='+wait+' attempt='+attempt+'/4');
  await sleep(wait);
 }
 throw last||new Error('Gemini request failed after four attempts');
}
module.exports=Object.freeze({MODEL_NAME,generateContent});
