import {readFileSync} from 'node:fs'
import {createHash} from 'node:crypto'
import assert from 'node:assert/strict'
const read = name => readFileSync(new URL('../public/'+name,import.meta.url),'utf8')
const {version,lessons,questions} = JSON.parse(read('catalog.json'))
const counter = read('counter.jsonl').trim().split('\n').map(line=>JSON.parse(line))
for(const [rows,count] of [[lessons,26],[questions,100],[counter,20]]){
  assert.equal(rows.length,count)
  assert(rows.every(row=>typeof row.id==='string' && row.id.length))
  assert.equal(new Set(rows.map(row=>row.id)).size,count)
}
const payload = JSON.stringify({version,lessons,questions,counter})
const digest = createHash('sha256').update(payload).digest('hex')
const hex = Buffer.from(payload).toString('hex')
console.log(`insert into bot_preview.learning_releases(digest,payload)
values ('${digest}',convert_from(decode('${hex}','hex'),'UTF8'))
on conflict (digest) do nothing;`)
