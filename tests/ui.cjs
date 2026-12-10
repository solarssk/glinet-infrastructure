const fs=require('node:fs');const vm=require('node:vm');const assert=require('node:assert/strict');
const source=fs.readFileSync('ui/native.js','utf8');let sent;
const component=vm.runInNewContext(source,{document:{cookie:'Admin-Token=abc123'},fetch:async(url,request)=>{sent={url,request};return {ok:true,json:async()=>({config:{enabled:'0'},version:'test'})}}}, {filename:require('node:path').resolve('ui/native.js')});
assert.equal(component.name,'glinfra');assert.equal(typeof component.render,'function');
const context=component.data();for(const [k,v] of Object.entries(component.methods))context[k]=v.bind(context);
(async()=>{await context.load();assert.equal(context.config.enabled,'0');assert.equal(sent.request.headers['X-GL-Admin-Token'],'abc123');assert.equal(sent.request.method,'POST');assert.equal(JSON.parse(sent.request.body).action,'status');
const vdom=component.render.call(context,(tag,props,children)=>({tag,props,children}));assert.equal(vdom.tag,'div');
await context.action('apply');assert.equal(context.error,'');console.log('Native eval loader, render and authenticated requests passed');})().catch(e=>{console.error(e);process.exit(1)});
