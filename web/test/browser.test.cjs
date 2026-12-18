'use strict';
const {test, before, after} = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const {chromium} = require('playwright-core');

const root = path.resolve(__dirname, '..');
const store = 'attention_detector_prerelease_096';
let browser, server, base;
const mime={'.html':'text/html; charset=utf-8','.js':'text/javascript; charset=utf-8','.css':'text/css; charset=utf-8','.png':'image/png','.jpg':'image/jpeg','.webp':'image/webp','.wav':'audio/wav'};
before(async()=>{
  server=http.createServer((req,res)=>{
    const name=decodeURIComponent(new URL(req.url,'http://localhost').pathname);
    const file=path.resolve(root, '.'+(name==='/'?'/index.html':name));
    if(!file.startsWith(root+path.sep)){res.writeHead(403);res.end();return;}
    fs.readFile(file,(err,data)=>{if(err){res.writeHead(404);res.end();return;}res.writeHead(200,{'content-type':mime[path.extname(file)]||'application/octet-stream'});res.end(data);});
  });
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
  base=`http://127.0.0.1:${server.address().port}/`;
  browser=await chromium.launch({headless:true,executablePath:process.env.CHROMIUM_PATH||undefined,args:['--no-sandbox']});
});
after(async()=>{if(browser)await browser.close();if(server)await new Promise(resolve=>server.close(resolve));});

async function start(state={}, {time='2027-11-29T12:00:00',viewport={width:1200,height:675}}={}){
  const context=await browser.newContext({viewport});
  await context.addInitScript(({state,time,store})=>{
    if(!sessionStorage.getItem('test-seeded')){localStorage.setItem(store,JSON.stringify(state));sessionStorage.setItem('test-seeded','yes');}
    const RealDate=Date;window.__testNow=new RealDate(time).getTime();
    window.Date=class extends RealDate {constructor(...args){super(...(args.length?args:[window.__testNow]));}static now(){return window.__testNow;}};
    HTMLMediaElement.prototype.play=function(){return Promise.resolve();};
  },{state,time,store});
  const page=await context.newPage();const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('response',r=>{if(r.url().startsWith(base)&&r.status()>=400)errors.push(`HTTP ${r.status()}: ${r.url()}`);});
  await page.goto(base);await page.locator('#loadingScreen').waitFor({state:'detached',timeout:10000});
  return {context,page,errors,done:async()=>{assert.deepEqual(errors,[]);await context.close();}};
}

async function data(page){return page.evaluate(key=>JSON.parse(localStorage.getItem(key)),store);}
async function closeModal(page){await page.locator('#modalClose').click();}

test('home, ranking, settings, analytics and Nova use safe real progress',async()=>{
  const t=await start({playerName:'Мира "<img src=x onerror=alert(1)>',gamesPlayed:6,lastAccuracy:90,history:[{title:'Лунный след',accuracy:80,avg:300,errors:2,time:1700000000000},{title:'Страж сигнала',accuracy:90,avg:250,errors:1,time:1700000000000}]});
  const {page}=t;
  assert.match(await page.title(),/Детектор внимания/);
  await page.locator('[data-page="ranking"]').click();
  assert.match(await page.locator('#modalBody').innerText(),/Ваше место: 6 \/ 8 · Очки: 60/);
  assert.equal(await page.locator('#modalBody img').count(),0);
  assert.match(await page.locator('#modalBody').innerText(),/боты с постоянными/);
  await closeModal(page);
  await page.locator('[data-page="settings"]').click();
  await page.locator('[data-open="analytics"]').click();
  assert.match(await page.locator('#modalBody').innerText(),/85%/);
  await closeModal(page);
  await page.locator('[data-page="settings"]').click();
  await page.locator('[data-open="nova"]').click();
  await page.locator('[data-nova="progress"]').click();
  assert.match(await page.locator('#novaLog').innerText(),/85%/);
  assert.equal(await page.locator('#novaLog img').count(),0);
  await page.locator('[data-nova="ranking"]').click();
  assert.match(await page.locator('#novaLog').innerText(),/соперники — боты/);
  await page.locator('[data-open="settings"]').click();
  assert.equal(await page.locator('#modalTitle').textContent(),'Настройки');
  await closeModal(page);
  await page.locator('#editName').click();
  assert.equal(await page.locator('#nameInput').inputValue(),'Мира "<img src=x onerror=alert(1)>'.slice(0,18));
  assert.equal(await page.locator('#modalBody img').count(),0);
  await t.done();
});

test('old update mail expires without revoking claims; welcome remains independent',async()=>{
  const t=await start({gems:120,claimedMail:['web_update_2026'],mailReceivedAt:{web_update_2026:9999999999999}});const {page}=t;
  await page.locator('[data-page="mail"]').click();
  assert.equal(await page.locator('[data-mail="web_update_2026"]').count(),0);
  await page.locator('[data-mail="gift"]').click();
  assert.equal((await data(page)).gems,130);
  await page.evaluate(()=>{claimMail('web_update_2026');claimMail('gift');});
  assert.equal((await data(page)).gems,130);
  await page.reload();await page.locator('#loadingScreen').waitFor({state:'detached'});
  await page.evaluate(()=>{window.__testNow+=3*24*60*60*1000;});
  await page.locator('[data-page="mail"]').click();
  assert.match(await page.locator('#modalBody').innerText(),/Писем нет/);
  assert.equal((await data(page)).gems,130);
  await t.done();
});

test('update letters use a fixed three-day calendar window',async()=>{
  const t=await start({gems:60,claimedMail:['gift']},{time:'2027-12-30T23:59:00'});const {page}=t;
  await page.evaluate(()=>SYSTEM_MAIL.push({id:'test_update',kind:'update',releaseDate:[2027,12,31],title:'Тест',body:'Тест',gems:20}));
  assert.equal(await page.evaluate(()=>currentMail().some(m=>m.id==='test_update')),false);
  await page.evaluate(()=>{window.__testNow=new Date(2027,11,31).getTime();});
  await page.locator('[data-page="mail"]').click();
  await page.locator('[data-mail="test_update"]').click();
  assert.equal((await data(page)).gems,80);
  await page.evaluate(()=>{window.__testNow=new Date(2028,0,2,23,59).getTime();openPage('mail');});
  assert.equal(await page.locator('[data-mail="test_update"]').isDisabled(),true);
  await page.evaluate(()=>{window.__testNow=new Date(2028,0,3).getTime();openPage('mail');claimMail('test_update');});
  assert.equal(await page.locator('[data-mail="test_update"]').count(),0);
  assert.equal((await data(page)).gems,80);
  await t.done();
});

test('pet birthday is limited to owned pets and the local calendar day',async()=>{
  const t=await start({ownedPets:['shadow_cat'],claimedMail:['gift','web_update_2026']},{time:'2027-01-17T23:59:00'});const {page}=t;
  await page.locator('[data-page="mail"]').click();
  assert.match(await page.locator('#modalBody').innerText(),/День рождения: Сумрак/);
  await page.locator('[data-mail="birthday_shadow_cat_2027"]').click();
  assert.equal((await data(page)).gems,80);
  await page.evaluate(()=>claimMail('birthday_shadow_cat_2027'));
  assert.equal((await data(page)).gems,80);
  await page.evaluate(()=>{window.__testNow+=60*1000;});
  await page.evaluate(()=>openPage('mail'));
  assert.equal(await page.locator('[data-mail="birthday_shadow_cat_2027"]').count(),0);
  await page.evaluate(()=>claimMail('birthday_shadow_cat_2027'));
  assert.equal((await data(page)).gems,80);
  await t.done();
});

test('quests pay once and game intro, running and results exit correctly',async()=>{
  const t=await start({gamesPlayed:3});const {page}=t;
  await page.locator('[data-page="quests"]').click();
  await page.locator('[data-claim="games"]').click();
  assert.equal((await data(page)).gems,80);
  assert.equal(await page.locator('[data-claim="games"]').isDisabled(),true);
  await page.evaluate(()=>claimQuest('games'));
  assert.equal((await data(page)).gems,80);
  await closeModal(page);
  await page.locator('[data-page="games"]').click();await page.locator('[data-game="schulte"]').click();
  await page.locator('#gameExit').click();
  assert.equal(await page.locator('#gameShade').isVisible(),false);
  await page.locator('[data-page="games"]').click();await page.locator('[data-game="schulte"]').click();await page.locator('#beginChallenge').click();
  page.once('dialog',dialog=>dialog.dismiss());await page.locator('#gameExit').click();
  assert.equal(await page.locator('#gameShade').isVisible(),true);
  for(let i=1;i<=25;i++) await page.locator(`[data-num="${i}"]`).click();
  assert.match(await page.locator('#gameCounter').innerText(),/Результат/);
  assert.equal((await data(page)).gamesPlayed,4);
  await page.evaluate(()=>finishChallenge());
  assert.equal((await data(page)).gamesPlayed,4);
  await page.locator('#gameExit').click();
  assert.equal(await page.locator('#gameShade').isVisible(),false);
  await t.done();
});

test('compact landscape supports rating and all settings entries',async()=>{
  const t=await start({}, {viewport:{width:720,height:360}});const {page}=t;
  await page.locator('[data-page="ranking"]').click();
  assert.match(await page.locator('#modalBody').innerText(),/Ваше место/);
  await closeModal(page);await page.locator('[data-page="settings"]').click();
  await page.locator('[data-open="nova"]').click();
  await page.locator('[data-nova="story"]').click();
  assert.match(await page.locator('#novaLog').innerText(),/проводник/);
  await t.done();
});


test('daily login reward resets at local midnight without replaying legacy claims',async()=>{
  const t=await start({coins:120,dailyClaimed:true},{time:'2027-11-29T23:59:00'});const {page}=t;
  await page.locator('[data-page="calendar"]').click();
  assert.equal(await page.locator('[data-action="daily"]').count(),0);
  assert.equal((await data(page)).dailyClaimDay,'2027-11-29');
  await page.evaluate(()=>{window.__testNow+=60000;openPage('calendar');});
  await page.locator('[data-action="daily"]').click();
  assert.equal((await data(page)).coins,170);
  await page.evaluate(()=>handleAction('daily'));
  assert.equal((await data(page)).coins,170);
  await t.done();
});

test('all six game introductions start and exit without saving incomplete progress',async()=>{
  const t=await start();const {page}=t;
  for(const game of ['orbit','echo','wind','schulte','stroop','gono']){
    await page.locator('[data-page="games"]').click();await page.locator(`[data-game="${game}"]`).click();
    await page.locator('#beginChallenge').click();
    page.once('dialog',dialog=>dialog.accept());await page.locator('#gameExit').click();
    assert.equal(await page.locator('#gameShade').isVisible(),false);
  }
  assert.equal((await data(page)).gamesPlayed,0);
  await t.done();
});


test('every home section opens without missing resources or script errors',async()=>{
  const t=await start();const {page}=t;
  for(const id of ['mail','calendar','settings','events','quests','achievements','ranking','summon','collection','shop','games','inventory','evolution']){
    await page.locator(`[data-page="${id}"]`).first().click();
    assert.equal(await page.locator('#modalShade').getAttribute('aria-hidden'),'false');
    assert.ok((await page.locator('#modalTitle').innerText()).length>0,id);
    await page.waitForTimeout(100);
    await closeModal(page);
    assert.equal(await page.locator('#modalShade').getAttribute('aria-hidden'),'true');
  }
  await t.done();
});


test('pet strokes count once and survive a reload',async()=>{
  const t=await start();const {page}=t;
  const rect=await page.locator('#petImage').boundingBox();
  const x=rect.x+rect.width*.4,y=rect.y+rect.height*.5;
  for(let i=0;i<5;i++){
    await page.mouse.move(x,y);await page.mouse.down();await page.mouse.move(x+40,y);await page.mouse.up();
  }
  assert.equal((await data(page)).affection,5);
  await page.reload();await page.locator('#loadingScreen').waitFor({state:'detached'});
  await page.locator('[data-page="quests"]').click();
  assert.equal(await page.locator('[data-claim="pet"]').isEnabled(),true);
  await page.locator('[data-claim="pet"]').click();
  assert.equal((await data(page)).gems,70);
  await t.done();
});

test('buy and hatch an egg once using the actual ritual',async()=>{
  const t=await start();const {page}=t;
  await page.evaluate(()=>{Math.random=()=>.99;});
  await page.locator('[data-page="summon"]').click();
  await page.locator('[data-action="buy-egg"]').click();
  assert.equal((await data(page)).eggs,1);
  await page.locator('#openEgg').click();
  for(let i=0;i<6;i++){
    await page.locator('#crackEgg').click({force:true});
    await page.waitForTimeout(260);
  }
  await page.locator('#revealDone').waitFor({timeout:10000});
  const result=await data(page);
  assert.equal(result.totalSummons,1);assert.equal(result.eggs,0);
  assert.ok(result.ownedPets.length>=1);
  await page.locator('#revealDone').click();
  assert.equal((await data(page)).totalSummons,1);
  await t.done();
});

test('all remaining games can finish and save one result each', {timeout:150000},async()=>{
  const t=await start();const {page}=t;
  async function begin(id){
    await page.locator('[data-page="games"]').click();await page.locator(`[data-game="${id}"]`).click();
    if(id==='wind')await page.keyboard.press('ArrowUp'); // must be harmless before start
    await page.locator('#beginChallenge').click();
  }
  async function finish(expected){
    await page.locator('#toValley').waitFor({state:'visible',timeout:40000});
    assert.equal((await data(page)).gamesPlayed,expected);
    await page.locator('#toValley').click();
  }
  await begin('orbit');
  for(let round=1;round<=8;round++){
    await page.waitForFunction(n=>document.querySelector('#gameCounter').textContent===`${n} / 8`,round);
    const target=await page.locator('.track-orb.highlight').getAttribute('data-orb');
    await page.waitForFunction(()=>document.querySelector('.wind-instruction')?.textContent==='Выбери отмеченный кристалл');
    await page.locator(`[data-orb="${target}"]`).click();
  }
  await finish(1);
  await begin('stroop');
  for(let round=1;round<=10;round++){
    await page.waitForFunction(n=>document.querySelector('#gameCounter').textContent===`${n} / 10`,round);
    await page.locator('[data-col]').first().click();
  }
  await finish(2);
  // Let timed challenges finish naturally; no fabricated answers are recorded.
  await begin('wind');await finish(3);
  await begin('gono');await finish(4);
  await begin('echo');await finish(5);
  assert.equal((await data(page)).history.length,5);
  await t.done();
});

test('closing and reopening an egg ritual cancels stale animations',async()=>{
  const t=await start({eggs:1});const {page}=t;
  await page.locator('[data-page="summon"]').click();await page.locator('#openEgg').click();
  // Close and reopen while the first hit is still waiting for its animation.
  await page.evaluate(()=>{eggHit();closeGame();beginEggCrack();});
  await page.waitForTimeout(350);
  assert.equal((await data(page)).eggActionCount,1);
  await page.locator('#crackEgg').click({force:true});await page.waitForTimeout(250);
  assert.equal((await data(page)).eggActionCount,2);
  await page.evaluate(()=>{Math.random=()=>.99;});
  for(let i=0;i<4;i++){await page.locator('#crackEgg').click({force:true});await page.waitForTimeout(260);}
  await page.locator('#revealDone').waitFor({timeout:10000});
  await page.keyboard.press('Escape');
  assert.equal(await page.locator('#gameShade .egg-blackout').count(),0);
  assert.equal((await data(page)).totalSummons,1);
  await t.done();
});


test('collection hides birthdays and Nova does not refer to dates there',async()=>{
  const t=await start();const {page}=t;
  await page.locator('[data-page="collection"]').click();
  assert.doesNotMatch(await page.locator('#modalBody').innerText(),/День рождения|17\.01/);
  await closeModal(page);
  await page.locator('[data-page="settings"]').click();
  await page.locator('[data-open="nova"]').click();
  await page.locator('[data-nova="pets"]').click();
  assert.doesNotMatch(await page.locator('#novaLog').innerText(),/День рождения/);
  await t.done();
});
