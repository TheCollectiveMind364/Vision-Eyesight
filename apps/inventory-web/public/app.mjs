import {calculate,tasks} from './math.mjs'
const el=id=>document.getElementById(id)
function node(tag,text){const n=document.createElement(tag);n.textContent=text;return n}
const pages=[...document.querySelectorAll('[data-page]')]
for(const button of pages)button.onclick=()=>{
 for(const b of pages){
  const show=b===button
  el(b.dataset.page).hidden=!show
  if(show)b.setAttribute('aria-current','page')
  else b.removeAttribute('aria-current')
 }
}
pages[0].click()
function compute(){
 try{
  const r=calculate(el('task').selectedIndex,[...el('fields').querySelectorAll('input')].map(x=>x.value))
  el('answer').textContent=r.total.toLocaleString('en-US')+' '+r.unit
  el('formula').textContent=r.formula
 }catch(e){el('answer').textContent='Check inputs';el('formula').textContent=e.message}
}
el('task').onchange=()=>{
 const i=el('task').selectedIndex
 el('fields').replaceChildren()
 tasks[i][0].split('|').forEach((label,j)=>{
  const l=node('label',label),input=document.createElement('input')
  input.inputMode='numeric';input.maxLength=7;input.oninput=compute
  if(i===0)input.value=['3','6','4','0'][j]
  l.append(input);el('fields').append(l)
 })
 el('hint').textContent=tasks[i][1];compute()
}
el('task').onchange()
async function load(){
 const {questions,lessons}=await (await fetch('/catalog.json')).json()
 const counter=(await (await fetch('/counter.jsonl')).text()).trim().split('\n').map(line=>{
  const row=JSON.parse(line)
  const m=/^(\d+) cases of (\d+) plus (\d+) loose [a-z]+\. (One case was partly used\. )?How many [a-z]+\?$/.exec(row.question)
  if(!m)throw Error('Unexpected lesson version')
  const answer=m[4]?'UNKNOWN':String(calculate(0,[m[1],m[2],m[3],'0']).total)
  return {...row,answer,industry:'Counter lesson',reason:m[4]?'Confirm the contents of the opened case.':'Count the cases once, then add loose units.'}
 })
 const sets=['All industries',...new Set(questions.map(q=>q.industry)),'Counter lesson']
 for(const s of sets)el('set').add(new Option(s,s))
 let pool=questions,i=0
 function show(){
  el('number').textContent=pool[i].industry+' · '+(i+1)+' / '+pool.length
  el('question').textContent=pool[i].question;el('reply').value='';el('feedback').textContent=''
 }
 el('set').onchange=()=>{pool=el('set').value==='Counter lesson'?counter:el('set').selectedIndex?questions.filter(q=>q.industry===el('set').value):questions;i=0;show()}
 el('next').onclick=()=>{i=(i+1)%pool.length;show()}
 el('grade').onsubmit=e=>{
  e.preventDefault()
  const q=pool[i],correct=el('reply').value.trim().toUpperCase()===q.answer
  el('feedback').textContent=(correct?'Correct. ':'Review this count. ')+'Expected '+q.answer+'. '+q.reason
 }
 show()
 el('search').oninput=()=>{
  const query=el('search').value.trim().toLowerCase()
  el('lessons').replaceChildren()
  for(const l of lessons.filter(x=>(x.title+' '+x.text).toLowerCase().includes(query))){
   const d=document.createElement('details')
   d.append(node('summary',l.title),node('p',l.text),node('small',l.basis));el('lessons').append(d)
  }
  if(!el('lessons').children.length)el('lessons').textContent='No matching lessons.'
 }
 el('search').oninput()
}
load().catch(()=>el('question').textContent='Unable to load the practice catalog.')
async function connect(){
 const config=await (await fetch('/config.json',{cache:'no-store'})).json()
 const {url,key}=config
 if(!url||!key)throw Error()
 let token='',generation=0,timer
 const message=text=>el('status').textContent=text
 const api=async(path,options={})=>{
  const headers={apikey:key,'Content-Type':'application/json'}
  if(token)headers.Authorization='Bearer '+token
  const r=await fetch(url+path,{...options,headers,cache:'no-store',redirect:'error'})
  if(!r.ok)throw Error()
  return r.status===204?null:r.json()
 }
 function clear(){
  ++generation;clearTimeout(timer);token=''
  el('stock').replaceChildren();el('stores').replaceChildren();el('selector').hidden=true
  el('login').reset();el('login').hidden=false;el('exit').hidden=true
  message('Use a fictional staging account. Sessions are kept in memory only.')
 }
 el('exit').onclick=()=>{if(token)api('/auth/v1/logout?scope=local',{method:'POST'}).catch(()=>{});clear()}
 window.addEventListener('pagehide',clear)
 el('stores').onchange=async()=>{
  const id=el('stores').value,run=++generation
  el('stock').replaceChildren()
  if(!id)return
  message('Checking stock…')
  try{
   const rows=await api('/rest/v1/bot_counts?select=tenant_id,name,sku,barcode,on_hand,updated_at&tenant_id=eq.'+encodeURIComponent(id)+'&order=name,id&limit=101')
   if(run!==generation)return
   if(rows.some(x=>x.tenant_id!==id))throw Error()
   message(rows.length>100?'Showing the first 100 items.':rows.length?'Latest recorded quantities.':'No accessible records. Check membership and stock.')
   for(const x of rows.slice(0,100))el('stock').append(node('p',x.name+' · '+x.sku+' · '+(x.barcode??'No barcode')+' · '+(x.on_hand??'Uncounted')))
  }catch{if(run===generation){clear();message('Could not verify shop access. Sign in again.')}}
 }
 el('login').onsubmit=async e=>{
  e.preventDefault()
  const run=++generation,body=JSON.stringify({email:el('email').value,password:el('password').value})
  el('password').value='';el('login').hidden=true;el('exit').hidden=false;message('Checking membership…')
  try{
   const auth=await api('/auth/v1/token?grant_type=password',{method:'POST',body})
   if(run!==generation)return
   if(!auth.access_token||!(auth.expires_in>0))throw Error()
   token=auth.access_token;timer=setTimeout(clear,Math.min(900,auth.expires_in)*1000)
   const shops=await api('/rest/v1/bot_shops?select=id,name,role&order=name')
   if(run!==generation)return
   message(shops.length?'Choose an authorized shop.':'No active shop memberships.')
   el('stores').add(new Option('Select a shop',''))
   for(const s of shops)el('stores').add(new Option(s.name+' · '+s.role,s.id))
   el('selector').hidden=!shops.length
  }catch{if(run===generation){clear();message('Could not verify this account or its memberships.')}}
 }
 clear()
}
connect().catch(()=>el('status').textContent='Practice mode. A staging project has not been connected.')
