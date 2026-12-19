const {PGlite}=require('@electric-sql/pglite')
const assert=require('node:assert/strict')
const db=new PGlite('memory://')
async function run(){
 await db.exec('create schema bot_preview; create role anon; create role authenticated; create role service_role; grant usage on schema bot_preview to authenticated')
 await db.exec(require('node:fs').readFileSync('db/learning.sql','utf8'))
 const sql=require('node:child_process').execFileSync(process.execPath,['db/release.mjs'],{encoding:'utf8'})
 await db.exec(sql)
 await db.exec(sql)
 await db.exec(require("node:fs").readFileSync("db/model.sql","utf8"))
 const {rows}=await db.query('select payload from bot_preview.learning_releases')
 assert.equal(rows.length,1)
 const {lessons,questions,counter}=JSON.parse(rows[0].payload)
 assert.deepEqual([lessons.length,questions.length,counter.length],[26,100,20])
 await assert.rejects(db.exec("update bot_preview.learning_releases set payload='{}'"),{code:'23514'})
 for(const role of ['anon','authenticated','service_role']){
   await db.exec('reset role; set role '+role)
   await assert.rejects(db.query("select * from bot_preview.model_profiles"),{code:"42501"})
   await assert.rejects(db.query('select * from bot_preview.learning_releases'),{code:'42501'})
 }
 console.log('PASS release replay, content integrity and private access')
}
run().finally(()=>db.close())
