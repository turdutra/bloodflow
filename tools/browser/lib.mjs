import {chromium} from 'playwright';
export async function open(opts={}){const b=await chromium.launch();const c=await b.newContext({viewport:{width:1280,height:800},...opts});const p=await c.newPage();p.setDefaultTimeout(6000);
p.on('console',m=>{if(m.type()==='error')console.log('  console error:',m.text())});p.on('pageerror',e=>console.log('  PAGE ERROR:',e.message));
if(!process.env.REAL)await p.route('http://127.0.0.1:19330/',r=>r.fulfill({path:new URL('../../ui/index.html',import.meta.url).pathname,contentType:'text/html'}));await p.goto('http://127.0.0.1:19330/');await p.waitForTimeout(700);
const nav=async n=>{await p.locator('#nav button',{hasText:new RegExp('^'+n+'$')}).click();await p.waitForTimeout(400)};
const msg=()=>p.locator('#msg').textContent();const shot=n=>p.screenshot({path:n+'.png'});
const step=async(name,f)=>{try{const r=await f();console.log('ok  ',name,r===undefined?'':r)}catch(e){console.log('FAIL',name,'-',e.message.split('\n')[0]);await shot('fail-'+name.replace(/\W+/g,'-'))}};
return{b,p,nav,msg,shot,step}}
