import assert from 'node:assert/strict'
import { readFile, readdir } from 'node:fs/promises'
import { PGlite } from '@electric-sql/pglite'

// No connection string or filesystem database. Each invocation owns an empty DB.
const db = new PGlite('memory://')
const service = new URL('../../../inventory_service/', import.meta.url)
const sql = async url => db.exec(await readFile(url, 'utf8'))
const id = (kind, n) => kind + '0000000-0000-0000-0000-00000000000' + n
const rows = async query => (await db.query(query)).rows
try {
  await sql(new URL('tests/supabase_shim.sql', service))
  const migrations = new URL('migrations/', service)
  for (const file of (await readdir(migrations)).filter(f => f.endsWith('.sql')).sort()) {
    await sql(new URL(file, migrations))
  }
  await sql(new URL('seed.sql', import.meta.url))
  await sql(new URL('authorization.sql', import.meta.url))
  const company = n => id(1,n), user = n => id(2,n), site = n => id(3,n)
  const admin = query => db.exec('reset role; reset request.jwt.claim.sub; ' + query)
  const login = n => admin("set role authenticated; set request.jwt.claim.sub='" + user(n) + "'")
  const issue = async (n,s=n,code='007') => (await db.query(
    'select inventory.request_lookup($1,$2,$3) as ticket',[company(n),site(s),code])).rows[0].ticket
  const run = async (n,t) => (await db.query('select * from inventory.consume_lookup($1,$2,$3)',[company(n),site(n),t])).rows
  let denied = 0
  async function reject(promise) {
    await assert.rejects(promise,{code:'42501'})
    denied++
  }
  await login(1)
  await reject(issue(1))
  await reject(rows('select * from job_private.lookup'))
  await admin("insert into job_private.access select tenant_id,user_id,location_id from inventory.memberships join inventory.products using(tenant_id)")
  for (const n of [1,2]) {
    await login(n)
    await reject(issue(3-n))
    await reject(issue(n,3-n))
    const ticket = await issue(n)
    await reject(run(3-n,ticket))
    await login(3-n)
    await reject(run(n,ticket))
    await login(n)
    assert.deepEqual(await run(n,ticket),[{product:id(4,n),quantity:n===1?14:7}])
    await reject(run(n,ticket))
    assert.deepEqual(await run(n,await issue(n,n,'missing')),[])
  }
  console.log('PASS same barcode, distinct balances 14 and 7, unknown barcode empty')
  await login(3)
  await reject(issue(1))
  await login(1)
  const expired = await issue(1)
  await admin('update job_private.lookup set expires=now()')
  await login(1)
  await reject(run(1,expired))
  for (const change of ["update inventory.memberships set active=false",
                        "update inventory.memberships set role='staff'",
                        "delete from job_private.access"]) {
    const t = await issue(1)
    await admin(change)
    await login(1)
    await reject(run(1,t))
    await reject(issue(1))
    await admin("update inventory.memberships set active=true,role='manager'")
    await login(1)
    if (change.startsWith('delete')) {
      await admin("insert into job_private.access select tenant_id,user_id,location_id from inventory.memberships join inventory.products using(tenant_id)")
      await login(1)
    }
    await reject(run(1,t))
    assert.equal((await run(1,await issue(1)))[0].quantity,14)
  }
  console.log('PASS expiry, membership revocation, role downgrade and site removal')
  await admin("insert into inventory.suggestions(tenant_id,product_id,suggested_quantity,model_ref,prompt_version) select tenant_id,id,1,'fixture','v1' from inventory.products")
  await admin('set role anon')
  await reject(issue(1))
  await admin('set role count_assist')
  await reject(issue(1))
  await reject(run(1,expired))
  for (const table of ['products','suggestions']) {
    assert.deepEqual(await rows('select tenant_id from inventory.'+table),[])
  }
  await reject(db.query('insert into inventory.count_sessions(tenant_id) values ($1)',[company(1)]))
  console.log('PASS worker isolation and anonymous denial.',denied,'expected denials overall')
} finally {
  await db.close()
}
