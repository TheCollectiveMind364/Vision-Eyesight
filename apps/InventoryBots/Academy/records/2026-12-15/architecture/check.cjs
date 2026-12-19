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
    const scalar = async sql => (await db.query(sql)).rows[0].n
    const shops = "select count(distinct tenant_id)::int as n from inventory.products where barcode='007'"
    assert.equal(await scalar(shops), 2)
    await db.exec('set role count_assist')
    let visible
    try {
      visible = await scalar(shops)
    } catch (error) {
      if (error.code !== '42501') throw error
      visible = 0
    } finally {
      await db.exec('reset role')
    }
    // A second location of the first fictional company needs the same barcode.
    // Use a different SKU to distinguish barcode uniqueness from SKU uniqueness.
    await db.exec("insert into inventory.locations(tenant_id, name) select id, 'Second shelf' from inventory.tenants where name='North practice'")
    assert.equal(await scalar("select count(*)::int as n from inventory.locations where name='Second shelf'"), 1)
    let constraint = null
    try {
      await db.exec("insert into inventory.products(tenant_id, location_id, name, sku, barcode) select tenant_id, id, 'Demo bottle', 'SECOND-007', '007' from inventory.locations where name='Second shelf'")
    } catch (error) {
      if (error.code !== '23505' || error.constraint !== 'products_barcode_uq') throw error
      constraint = error.constraint
    }
    await db.exec("set role authenticated; set request.jwt.claim.sub='20000000-0000-0000-0000-000000000001'")
    const locations = await scalar('select count(*)::int as n from inventory.locations')
    console.log(JSON.stringify({time: new Date().toISOString(), syntheticOnly:true,
      tenantsVisibleToWorkerWithoutJob: visible, expected:0,
      secondLocationDuplicateBarcodeConstraint:constraint, locationsVisibleToNorthManager:locations}, null, 2))
    if (visible !== 0) process.exitCode = 1
  } finally {
    await db.close()
  }
}
check().catch(error => { console.error(error.message); process.exitCode = 2 })
