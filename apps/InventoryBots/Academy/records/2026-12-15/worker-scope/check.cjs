// Local diagnostic only. No network clients, URL arguments or hosted credentials.
const {readFileSync} = require('node:fs')
const {resolve} = require('node:path')
const {createRequire} = require('node:module')
const assert = require('node:assert/strict')
const root = resolve(__dirname, '../../../../../..')
const lab = resolve(root, 'apps/InventoryBots/Lab')
const {PGlite} = createRequire(resolve(lab, 'package.json'))('@electric-sql/pglite')

async function check() {
  const db = new PGlite('memory://')
  try {
    for (const file of ['tests/supabase_shim.sql','migrations/0001_tenant_core.sql',
                         'migrations/0002_count_drafts.sql']) {
      await db.exec(readFileSync(resolve(root, 'inventory_service', file), 'utf8'))
    }
    await db.exec(readFileSync(resolve(lab,'seed.sql'), 'utf8'))
    const id = (kind, shop) => kind + '0000000-0000-0000-0000-00000000000' + shop
    const tenant = shop => id(1, shop)
    const visible = async table => (await db.query(
      'select distinct tenant_id from inventory.' + table + ' order by tenant_id'
    )).rows.map(row => row.tenant_id)
    await db.exec('set role count_assist')
    assert.deepEqual(await visible('products'), [tenant(1), tenant(2)])
    console.log('Baseline reproduced. Unscoped worker reads both synthetic catalogs.')
    await db.exec('reset role')
    for (const shop of [1,2]) {
      await db.query('insert into inventory.count_sessions (tenant_id,id) values ($1,$2)',
        [tenant(shop),id(5,shop)])
      await db.query("insert into inventory.suggestions (tenant_id,product_id,suggested_quantity,model_ref,prompt_version) values ($1,$2,3,'fixture','v1')",
        [tenant(shop),id(4,shop)])
    }

    // Lab-only stand-in for a trusted dispatcher. A session variable does
    // not authenticate a worker. Never give a worker arbitrary SQL access.
    const match = "tenant_id::text = current_setting('lab.company', true)"
    for (const table of ['products','suggestions']) {
      await db.exec('create policy lab_read on inventory.' + table +
        ' as restrictive for select to count_assist using (' + match + ')')
    }
    for (const table of ['suggestions','count_sessions','count_lines']) {
      await db.exec('create policy lab_write on inventory.' + table +
        ' as restrictive for insert to count_assist with check (' + match + ')')
    }
    const writes = shop => [
      ["insert into inventory.suggestions (tenant_id,product_id,suggested_quantity,model_ref,prompt_version) values ($1,$2,5,'fixture','v1')", id(4,shop)],
      ['insert into inventory.count_sessions (tenant_id,id) values ($1,$2)', id(6,shop)],
      ['insert into inventory.count_lines (tenant_id,session_id,product_id) values ($1,$2,$3)', id(5,shop),id(4,shop)]
    ]
    let allowed = 0, denied = 0
    async function job(scope, expected, end) {
      await db.exec('begin; set local role count_assist')
      if (scope !== null) await db.query("select set_config('lab.company',$1,true)", [scope])
      for (const table of ['products','suggestions']) {
        assert.deepEqual(await visible(table), expected.map(tenant))
      }
      for (const shop of [1,2]) {
        for (const [sql,...args] of writes(shop)) {
          await db.exec('savepoint probe')
          const attempt = () => db.query(sql, [tenant(shop),...args])
          if (expected.includes(shop)) {
            assert.equal((await attempt()).affectedRows, 1)
            allowed++
          } else {
            await assert.rejects(attempt, {code:'42501', message:/row-level security/})
            denied++
          }
          await db.exec('rollback to probe; release probe')
        }
      }
      await db.exec(end)
    }
    await job(null, [], 'commit')
    await job(tenant(1), [1], 'commit')
    await job(null, [], 'commit')
    await job(tenant(2), [2], 'rollback')
    await job(null, [], 'commit')
    for (const bad of ['', 'malformed', tenant(9)]) await job(bad, [], 'commit')
    console.log(JSON.stringify({utc:new Date().toISOString(),mode:'memory-only simulation',
      jobs:8, readChecks:16, allowed, denied}))
  } finally {
    await db.close()
  }
}
check().catch(error => { console.error(error.message); process.exitCode = 1 })
