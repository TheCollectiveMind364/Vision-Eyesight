import assert from 'node:assert/strict'
import { readFile, readdir } from 'node:fs/promises'
import { PGlite } from '@electric-sql/pglite'

// No connection string or filesystem database. Each invocation owns an empty DB.
const db = new PGlite('memory://')
const service = new URL('../../../inventory_service/', import.meta.url)
const sql = async url => db.exec(await readFile(url, 'utf8'))
const id = (kind, n) => kind + '0000000-0000-0000-0000-00000000000' + n
const rows = async query => (await db.query(query)).rows
const stock = `select s.tenant_id, s.product_id, s.on_hand, s.version, s.updated_at,
    json_build_object('tenant_id',p.tenant_id,'location_id',p.location_id,
    'id',p.id,'name',p.name,'sku',p.sku,'barcode',p.barcode) as products
    from inventory.stock_levels s join inventory.products p
    on (s.tenant_id,s.product_id)=(p.tenant_id,p.id) where p.barcode='007'`
try {
  await sql(new URL('tests/supabase_shim.sql', service))
  const migrations = new URL('migrations/', service)
  for (const file of (await readdir(migrations)).filter(f => f.endsWith('.sql')).sort()) {
    await sql(new URL(file, migrations))
  }
  await sql(new URL('seed.sql', import.meta.url))
  await db.exec('set role authenticated')
  for (const [n, quantity] of [[1, 14], [2, 7], [3, null]]) {
    await db.query("select set_config('request.jwt.claim.sub',$1,false)", [id(2,n)])
    const result = await rows(stock)
    assert.equal(result.length, quantity === null ? 0 : 1)
    if (quantity !== null) {
      assert.equal(result[0].on_hand, quantity)
      assert.equal(result[0].tenant_id, id(1,n))
      assert.equal(result[0].products.location_id, id(3,n))
      assert.equal(result[0].product_id, id(4,n))
      assert.equal(result[0].products.barcode, '007')
      assert.deepEqual(await rows(stock + " and s.tenant_id='" + id(1,3-n) + "'"), [])
    }
    console.log('User', n, 'visible stock', result.map(r => r.on_hand))
  }
  await db.exec(`reset role; update inventory.memberships set active=false where user_id='${id(2,1)}';
    set role authenticated; set request.jwt.claim.sub='${id(2,1)}'`)
  assert.deepEqual(await rows(stock), [])
  console.log('PASS — revoked user sees no stock')
} finally {
  await db.close()
}
