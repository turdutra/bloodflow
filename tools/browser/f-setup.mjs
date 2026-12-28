// New library defaults, optional settings, and changes of library type.
// Run with a fresh server.sh and its disposable folder.
import {open,section} from './lib.mjs';
import assert from 'node:assert/strict';
import fs from 'node:fs';
for(const width of [1280,360]){
 const {b,p,addLibrary,library,shot}=await open({viewport:{width,height:800}});
 const name='Archive '+width,path=process.argv[2]+'/archive-'+width;
 fs.mkdirSync(path);
 const button=name=>p.getByRole('button',{name,exact:true});
 const field=name=>p.getByLabel(name,{exact:true});
 const summary=title=>p.locator('.option>summary',{hasText:title});
 const fits=async()=>assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth-innerWidth),0);
 const save=async()=>{
  const result=p.waitForResponse(r=>r.url().endsWith('/api/libraries')&&r.request().method()==='POST');
  await button('Save library').click();
  const response=await result;
  assert(response.ok(),await response.text());
  await p.locator('.form.lib').waitFor({state:'detached'});
  return p.evaluate(async n=>(await(await fetch('/api/libraries')).json()).find(x=>x.name===n),name)
 };
 try{
  await addLibrary();
  assert.equal(await p.locator('.option[open]').count(),0);
  assert.equal(await field('Convert existing files').isChecked(),false);
  await fits();await shot('setup-'+width);
  await field('Name').fill(name);
  await field('Folder on the server').fill(path);await p.keyboard.press('Escape');
  await p.waitForTimeout(600);
  assert.equal(await field('Folder on the server').getAttribute('aria-expanded'),'false');
  await section(p,'qBittorrent');await summary('qBittorrent').click();
  await section(p,'Subtitles');await p.getByRole('combobox',{name:'Preferred language'}).selectOption('fr');
  await summary('Subtitles').click();assert.match(await summary('Subtitles').innerText(),/French/);
  await section(p,'Scanning and schedule');
  await field('Look for new files every (seconds)').fill('600');
  await summary('Scanning').click();assert.match(await summary('Scanning').innerText(),/Every 10 min/);
  const first=await save();
  assert(first.only_new&&!first.waiting&&first.torrents==='[]'&&first.more==='[]');
  assert(first.want==='fr'&&first.scan_s===600);
  await library(name,'Settings');
  assert.match(await summary('Subtitles').innerText(),/French/);
  assert.match(await summary('Scanning').innerText(),/Every 10 min/);
  await addLibrary();await p.getByRole('combobox',{name:'Library type'}).selectOption('books');
  await button('Music and audiobooks').click();await button('+ Add file group').click();
  await button('Photos').last().click();
  await p.getByRole('combobox',{name:'Library type'}).selectOption('audiobooks');
  assert.equal(await field('Flow').count(),2);
  assert.equal(await button('Books').first().getAttribute('aria-pressed'),'true');
  assert.equal(await button('Music and audiobooks').first().getAttribute('aria-pressed'),'true');
  assert.equal(await button('Photos').last().getAttribute('aria-pressed'),'true');
  await section(p,'Scanning and schedule');
  const folders=field('Each folder is one item, instead of each file');
  await folders.check();assert.equal(await field('Flow').count(),1);
  await folders.uncheck();assert.equal(await field('Flow').count(),2);
  await fits();
  console.log('ok  ',width,'library defaults, collapsed settings and custom file types')
 }finally{await b.close()}
}
