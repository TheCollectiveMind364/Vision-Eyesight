const {PGlite}=require('@electric-sql/pglite')
const assert=require('node:assert/strict')
const read=path=>require('node:fs').readFileSync(path,'utf8')
async function check(){
 const db=new PGlite('memory://')
 try {
  for (const path of ['tests/supabase_shim.sql','migrations/0001_tenant_core.sql','migrations/0002_count_drafts.sql']) await db.exec(read('../../inventory_service/'+path))
  await db.exec(read('db/preview.sql'))
  await db.exec(read('../InventoryBots/Lab/seed.sql'))
  const rows=async q=>(await db.query(q)).rows
  await db.exec('set role anon')
  await assert.rejects(rows('select * from public.bot_shops'),{code:'42501'})
  await db.exec('reset role; set role authenticated')
  for (const n of [1,2,3]){
   await db.exec("set request.jwt.claim.sub='20000000-0000-0000-0000-00000000000"+n+"'")
   const shops=await rows('select * from public.bot_shops')
   assert.equal(shops.length,n===3?0:1)
   const result=await rows("select * from public.bot_counts where barcode='007'")
   assert.deepEqual(result.map(x=>x.on_hand),n===1?[14]:n===2?[7]:[])
   if(n!==3) assert.equal(result[0].tenant_id,shops[0].id)
  }
  await db.exec("reset role; update inventory.memberships set active=false; set role authenticated; set request.jwt.claim.sub='20000000-0000-0000-0000-000000000001'")
  assert.deepEqual(await rows('select * from public.bot_counts'),[])
  assert.deepEqual(await rows('select * from public.bot_shops'),[])
  assert.equal((await rows("select has_table_privilege('public.bot_counts','UPDATE') as allowed"))[0].allowed,false)
  console.log('PASS • anonymous denied, same barcode isolated, stranger and revoked member blocked, read-only')
 } finally { await db.close() }
}
check().catch(e=>{console.error(e.message); process.exitCode=1})
