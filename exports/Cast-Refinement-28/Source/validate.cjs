const path=require("node:path"),fs=require("node:fs")
const {validateBytes}=require(path.resolve(process.env.CHECKER||'tools/cache/caststudio26/check/node_modules/gltf-validator'))
const root=path.dirname(__dirname)
async function main(){
 const results=[]
 const requested=new Set(process.argv.slice(2))
 for(let f of fs.readdirSync(path.join(root,'Models')).filter(s=>s.endsWith('.glb'))){
 if(process.argv.length>2&&!requested.delete(path.parse(f).name))continue
 let data=fs.readFileSync(path.join(root,'Models',f))
 const report=await validateBytes(new Uint8Array(data),{uri:f,maxIssues:3500,writeTimestamp:false})
 let {numErrors,numWarnings,numInfos,messages}=report.issues
 let kinds={}
 for(let {code,severity,pointer,message} of messages)if(severity<=1){
 if(!kinds[code])kinds[code]={count:0,pointer,message}
 kinds[code].count++
 }
 console.log(f,numErrors,numWarnings,Object.keys(kinds).join(','))
 results.push({name:f,bytes:data.length,errors:numErrors,warnings:numWarnings,notes:numInfos,kinds})
 }
 fs.writeFileSync(path.join(root,process.argv.length>2?'Reports/Validation-sample.json':'Checks.json'),JSON.stringify(results,null,2))
 if(requested.size)throw new Error('Missing models '+Array.from(requested).join(', '))
 if(!results.length||results.some(record=>record.errors))process.exitCode=1
}
main().catch(e=>{console.error(e);process.exitCode=1})
