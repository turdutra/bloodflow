import {chromium} from 'playwright';
// Where the pages are, by the names used in these scripts.
const AT={Home:'home',Reports:'home/numbers',Files:'files',Films:'files/films',Libraries:'automation/libraries',Flows:'automation/flows',Tasks:'automation/tasks',Scripts:'automation/scripts',Torrents:'torrents/downloads',Tidy:'torrents/tidy','Torrent settings':'torrents/settings',Hours:'settings/hours',Trash:'settings/trash',Model:'settings/model',Users:'settings/users',Activity:'settings/activity',Backup:'settings/backup',App:'settings/app',Account:'settings/account',About:'settings/about',Settings:'settings'};
export const PAGES=Object.keys(AT);
export async function open(opts={}){const b=await chromium.launch();const c=await b.newContext({viewport:{width:1280,height:800},...opts});const p=await c.newPage();p.setDefaultTimeout(6000);
p.on('console',m=>{if(m.type()==='error')console.log('  console error:',m.text())});p.on('pageerror',e=>console.log('  PAGE ERROR:',e.message));
// Questions are answered with yes; `asked` keeps what was said, and `answer.yes` can be turned off.
const asked=[],answer={yes:true};p.on('dialog',d=>{asked.push(d.message());return answer.yes?d.accept():d.dismiss()});
if(!process.env.REAL)await p.route('http://127.0.0.1:19330/',r=>r.fulfill({path:new URL('../../ui/index.html',import.meta.url).pathname,contentType:'text/html'}));await p.goto('http://127.0.0.1:19330/');await p.waitForTimeout(700);
// By clicking, the way a person gets there.
const nav=async n=>{const path=AT[n],place=path.split('/')[0];await p.locator(`#nav a:not(.brand)[href="#/${place}"]`).click();await p.waitForTimeout(350);if(path!==place&&!(await p.evaluate(x=>location.hash==='#/'+x,path))){await p.locator(`#main a[href="#/${path}"]`).first().click();await p.waitForTimeout(350)}};
const msg=()=>p.locator('#msg').textContent();const shot=n=>p.screenshot({path:n+'.png'});
const step=async(name,f)=>{try{const r=await f();console.log('ok  ',name,r===undefined?'':r)}catch(e){console.log('FAIL',name,'-',e.message.split('\n')[0]);await shot('fail-'+name.replace(/\W+/g,'-'))}};
const row=t=>p.locator('.row',{hasText:t}).first();
return{b,p,nav,msg,shot,step,row,asked,answer}}
