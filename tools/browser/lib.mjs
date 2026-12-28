import {chromium} from 'playwright';
// Where the pages are, by the names used in these scripts.
const AT={Home:'home',Reports:'home/numbers',Runs:'files/all',Flows:'automation/flows',Tasks:'automation/tasks',Scripts:'automation/scripts',qBittorrent:'settings/torrents',Hours:'settings/hours',Trash:'settings/trash',Model:'settings/model',Users:'settings/users',Activity:'settings/activity',Backup:'settings/backup',App:'settings/app',Account:'settings/account',About:'settings/about',Settings:'settings'};
export const PAGES=Object.keys(AT);
export async function open(opts={}){const b=await chromium.launch();const c=await b.newContext({viewport:{width:1280,height:800},...opts});const p=await c.newPage();p.setDefaultTimeout(6000);
p.on('console',m=>{if(m.type()==='error')console.log('  console error:',m.text())});p.on('pageerror',e=>console.log('  PAGE ERROR:',e.message));
// Questions are answered with yes; `asked` keeps what was said, and `answer.yes` can be turned off.
const asked=[],answer={yes:true};p.on('dialog',d=>{asked.push(d.message());return answer.yes?d.accept():d.dismiss()});
if(!process.env.REAL)await p.route('http://127.0.0.1:19330/',r=>r.fulfill({path:new URL('../../ui/index.html',import.meta.url).pathname,contentType:'text/html'}));await p.goto('http://127.0.0.1:19330/');await p.waitForTimeout(700);
// By clicking, the way a person gets there.
const nav=async n=>{const path=AT[n],place=path.split('/')[0].replace('files','home');await p.locator(`#nav a:not(.brand)[href="#/${place}"]`).click();await p.waitForTimeout(350);if(path==='files/all'){await p.locator('#main .tabs4 a').first().click();await p.waitForTimeout(400)}if(path!==place&&!(await p.evaluate(x=>location.hash==='#/'+x,path))){await p.locator(`#main a[href="#/${path}"]`).first().click();await p.waitForTimeout(350)}};
// A library stands in the menu, or on a phone above the library that is open. `part` is Settings or Tidy names.
const library=async(name,part)=>{if(await p.locator('#nav .mine').isVisible())await p.locator('#nav .mine a',{hasText:name}).first().click();else{await p.locator('#nav a.narrow').click();await p.waitForTimeout(400);await p.locator('.libs a',{hasText:name}).first().click()}await p.waitForTimeout(450);if(part){await p.locator('.head').getByRole('link',{name:part}).click();await p.waitForTimeout(400)}};
const addLibrary=async()=>{if(await p.locator('#nav .mine').isVisible())await p.locator('#nav a.add').click();else{await p.locator('#nav a.narrow').click();await p.waitForTimeout(400);const plus=p.locator('.libs a[aria-label="Add library"]');if(await plus.count())await plus.click()}await p.waitForTimeout(400)};
// Types labels into the box that keeps them as small tokens.
const token=async(name,...texts)=>{for(const t of texts){const x=p.getByLabel(name,{exact:true}).last();await x.fill(t);await x.press('Enter')}await p.waitForTimeout(100)};
const msg=()=>p.locator('#msg').textContent();const shot=n=>p.screenshot({path:n+'.png'});
const step=async(name,f)=>{const t=Date.now();try{const r=await f();const s=(Date.now()-t)/1000;console.log('ok  ',name,r===undefined?'':r,s>12?`(${Math.round(s)} s)`:'')}catch(e){console.log('FAIL',name,'-',e.message.split('\n')[0]);await shot('fail-'+name.replace(/\W+/g,'-'))}};
const row=t=>p.locator('.row',{hasText:t}).first();
return{b,p,nav,library,addLibrary,token,msg,shot,step,row,asked,answer}}

// Open a section of library settings without changing any of its values.
export async function section(p,title){
 const heading=p.locator('.form.lib details>summary').filter({hasText:new RegExp('^'+title)});
 // What is inside is drawn just after the section has opened.
 if(!await heading.evaluate(e=>e.parentElement.open)){await heading.click();await p.waitForTimeout(200)}
}
