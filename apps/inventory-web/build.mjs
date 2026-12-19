import {writeFileSync,readFileSync} from 'node:fs'
const {SUPABASE_URL:url,SUPABASE_PUBLISHABLE_KEY:key,VERCEL_ENV:stage}=process.env
if(url||key){
 if(stage==='production'||!/^https:\/\/[a-z0-9]{20}\.supabase\.co$/.test(url??'')||
    url==='https://jrdsvofrfvivlimaruru.supabase.co'||!/^sb_publishable_[\w-]+$/.test(key??''))
   throw Error('Use a separate Supabase staging URL and publishable key in Preview only.')
}
const catalog=JSON.parse(readFileSync('public/catalog.json'))
if(catalog.questions.length!==100||!catalog.lessons.length) throw Error('Missing lesson content')
writeFileSync('public/config.json',JSON.stringify(url?{url,key}:{}))
console.log(catalog.lessons.length,'lessons',catalog.questions.length,'questions',url?'staging':'offline practice')
