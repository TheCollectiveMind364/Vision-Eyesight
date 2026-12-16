// Local in-memory replay of this revision's SQL tests, including their psql UUID variables.
import { readFile, readdir } from 'node:fs/promises'
import { resolve } from 'node:path'
import { pathToFileURL } from 'node:url'
const {PGlite} = await import(pathToFileURL(resolve('../apps/InventoryBots/Lab/node_modules/@electric-sql/pglite/dist/index.js')))
const root = process.argv[2] || '.'
let assertions = 0
const db = new PGlite('memory://')
let active
async function sql(file) {
  active = file
  const data = await readFile(root+'/'+file,'utf8')
  const vars = {}
  const content = data.split('\n').map(line=>{
    const m = line.match(/^\\set\s+(\w+)\s+'''([0-9a-f-]+)'''$/)
    if(m) vars[m[1]]="'"+m[2]+"'"
    if(/^\\(set |o\b|echo )/.test(line))return ''
    return line.replace(/(?<!:):(\w+)/g,(s,k)=>vars[k]||s)
  }).join('\n')
  const before = assertions
  for (const part of content.split(/(?=^begin;$)|(?<=^rollback;$)/mi)) {
    if (part.replace(/--.*/g,'').trim()) {
      const results = await db.exec(part)
      assertions += results.filter(x=>['ok','throws'].includes(x.fields?.[0]?.name)).length
    }
  }
  console.log(file,assertions-before,'assertions passed')
}
try{
  console.log((await db.query('select version() as v')).rows[0].v)
  await sql('tests/supabase_shim.sql')
  for(const file of (await readdir(root+'/migrations')).filter(n=>n.endsWith('.sql')).sort())await sql('migrations/'+file)
  await sql('tests/helpers.sql')
  for(const file of (await readdir(root+'/tests')).filter(n=>/^test_.*sql$/.test(n)).sort())await sql('tests/'+file)
  if (assertions < 130) throw new Error('Incomplete test suite')
  console.log('Total',assertions)
}catch(e){
  console.error(active,e.message,e.code,e.position,e.where?.slice(0,400));process.exitCode=1
} finally {await db.close()}
