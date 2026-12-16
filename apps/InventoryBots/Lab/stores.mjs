import assert from 'node:assert/strict'
import { readFile, readdir } from 'node:fs/promises'
import { PGlite } from '@electric-sql/pglite'

// No connection string or filesystem database. Each invocation owns an empty DB.
const db = new PGlite('memory://')
const service = new URL('../../../inventory_service/', import.meta.url)
const sql = async url => db.exec(await readFile(url, 'utf8'))
const id = (kind, n) => kind + '0000000-0000-0000-0000-00000000000' + n
try {
  await sql(new URL('tests/supabase_shim.sql', service))
  const migrations = new URL('migrations/', service)
  for (const file of (await readdir(migrations)).filter(f => f.endsWith('.sql')).sort()) {
    await sql(new URL(file, migrations))
  }
  await sql(new URL('seed.sql', import.meta.url))
  await sql(new URL('authorization.sql', import.meta.url))
  const company = n => id(1,n), user = n => id(2,n), site = n => id(3,n)
  await db.query("insert into inventory.locations(tenant_id,id,name) values ($1,$2,'North annex')",[company(1),site(3)])
  await db.query("insert into inventory.products(tenant_id,location_id,id,name,sku,barcode) values ($1,$2,$3,'Practice tin','A8','008')",[company(1),site(3),id(4,3)])
  await db.query('update inventory.stock_levels set on_hand=23 where tenant_id=$1 and product_id=$2',[company(1),id(4,3)])
  // User 3 manages all three sites. Users 1 and 2 have one site each.
  for (const c of [1,2]) {
    await db.query("insert into inventory.memberships(tenant_id,user_id,role) values ($1,$2,'owner')",[company(c),user(3)])
  }
  const contexts = [[1,1,1],[2,2,2],[3,1,1],[3,1,3],[3,2,2]]
  for (const [u,c,s] of contexts) {
    await db.query('insert into job_private.access values ($1,$2,$3)',[company(c),user(u),site(s)])
  }
  // One pooled connection. Identity and role expire at every transaction boundary.
  const request = (u,query,params) => db.transaction(async tx => {
    await tx.exec('set local role authenticated')
    await tx.query("select set_config('request.jwt.claim.sub',$1,true)",[user(u)])
    return (await tx.query(query,params)).rows
  })
  const issue = async ([u,c,s],code=s===3?'008':'007') =>
    (await request(u,'select inventory.request_lookup($1,$2,$3) as t',[company(c),site(s),code]))[0].t
  const redeem = ([u,c,s],t) => request(u,'select * from inventory.consume_lookup($1,$2,$3)',[company(c),site(s),t])
  const expected = s => [{product:id(4,s),quantity:[0,14,7,23][s]}]
  const deny = promise => assert.rejects(promise,{code:'42501'})
  await deny(issue([1,1,3]))
  await deny(issue([2,1,1]))
  for (const [ctx,code] of [[contexts[2],'008'],[contexts[3],'007']]) {
    assert.deepEqual(await redeem(ctx,await issue(ctx,code)),[])
  }
  console.log('PASS ungranted store, wrong company and two wrong-store barcode lookups')
  const jobs = Array.from({length:50},(_,i)=>contexts[i%contexts.length])
  const tickets = await Promise.all(jobs.map(ctx=>issue(ctx)))
  assert.equal(new Set(tickets).size,jobs.length)
  // Change one aspect of each context before consuming the right ticket.
  const wrong = [contexts[2],contexts[4],contexts[3],contexts[4],contexts[2]]
  await Promise.all(tickets.map((t,i)=>deny(redeem(wrong[i%5],t))))
  await Promise.all(tickets.map(async (_,i)=>{
    const k = (i*17)%jobs.length
    assert.deepEqual(await redeem(jobs[k],tickets[k]),expected(jobs[k][2]))
  }))
  console.log('PASS 50 outstanding tickets, 50 mismatched contexts denied, 50 exact results in shuffled order')
  const t = await issue(contexts[3])
  const attempts = await Promise.allSettled(Array.from({length:10},()=>redeem(contexts[3],t)))
  assert.deepEqual(attempts.filter(a=>a.status==='fulfilled').map(a=>a.value),[expected(3)])
  assert.equal(attempts.filter(a=>a.reason?.code==='42501').length,9)
  assert.equal((await db.query('select * from job_private.lookup')).rows.length,0)
  assert.equal((await db.query('select auth.uid() as u')).rows[0].u,null)
  console.log('PASS 1 redemption, 9 replays denied, no residual tickets or identity. PGlite serializes transactions.')
} finally {
  await db.close()
}
