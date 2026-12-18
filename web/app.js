'use strict';
const $ = (s) => document.querySelector(s);
const $$ = (s) => [...document.querySelectorAll(s)];
const ASSET = 'assets/';
const clamp = (n,a,b) => Math.max(a,Math.min(b,n));
const fmt = n => Math.floor(n||0).toLocaleString('ru-RU');
const random = arr => arr[Math.floor(Math.random()*arr.length)];
const escapeHTML = value => String(value).replace(/[&<>"']/g, ch => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));

const PETS = [
  {id:'shadow_cat',name:'Сумрак',title:'Кот сумеречных троп',rarity:'common',desc:'Тихий разведчик, замечающий движение в полумраке.',forms:['shadow_cat_form1.png','shadow_cat_form2.png','shadow_cat_form3.png']},
  {id:'moss_turtle',name:'Терри',title:'Хранитель мшистого сада',rarity:'common',desc:'Спокойный страж зелёных долин.',forms:['moss_turtle_form1.png','moss_turtle_form2.png','moss_turtle_form3.png']},
  {id:'tide_axolotl',name:'Акви',title:'Дух лазурного прилива',rarity:'rare',desc:'Слышит самые тихие колебания воды.',forms:['tide_axolotl_form1.png','tide_axolotl_form2.png','tide_axolotl_form3.png']},
  {id:'cloud_fox',name:'Небби',title:'Лисица небесных островов',rarity:'epic',desc:'Оставляет за собой воздушные ленты и звёздную пыль.',forms:['cloud_fox_form1.png','cloud_fox_form2.png','cloud_fox_form3.png']},
  {id:'starlight_cat',name:'Астра',title:'Кошка звёздного сада',rarity:'epic',desc:'Собирает созвездия и чувствует ритм небес.',forms:['starlight_cat_form1.png','starlight_cat_form2.png','starlight_cat_form3.png']},
  {id:'aurora_stag',name:'Аурия',title:'Олень сияющей короны',rarity:'legendary',desc:'Зажигает северное сияние над долиной.',forms:['aurora_stag_form1.png','aurora_stag_form2.png','aurora_stag_form3.png']},
  {id:'sun_lion',name:'Сол',title:'Лев солнечного зала',rarity:'legendary',desc:'Хранитель света, который не теряет ориентир.',forms:['sun_lion_form1.png','sun_lion_form2.png','sun_lion_form3.png']},
  {id:'dusk_moth',name:'Селена',title:'Мотылёк сумеречных созвездий',rarity:'epic',desc:'Раскрывает крылья, когда в небе загораются первые звёзды.',forms:['dusk_moth_form1.png','dusk_moth_form2.png','dusk_moth_form3.png']},
  {id:'kitsune',name:'Кицунэ',title:'Девятихвостая хранительница',rarity:'mythic',desc:'Мифический дух сакуры и лунного пламени.',forms:['kitsune_form1.png','kitsune_form2.png','kitsune_form3.png']},
  {id:'fenrir',name:'Фенрир',title:'Волк древних рун',rarity:'mythic',desc:'Мифический страж северных врат.',forms:['fenrir_form1.png','fenrir_form2.png','fenrir_form3.png']},
];
const RARITY = {
  common:{title:'Обычный',weight:50,gems:2}, uncommon:{title:'Необычный',weight:25,gems:4}, rare:{title:'Редкий',weight:15,gems:8},
  epic:{title:'Эпический',weight:7,gems:20}, legendary:{title:'Легендарный',weight:2,gems:60}, mythic:{title:'Мифический',weight:1,gems:250}
};
const GAME_META = [
  {id:'orbit',icon:'◉',title:'Лунный след',tag:'Зрительное слежение',desc:'Запомни отмеченный кристалл, проследи за ним во время перемешивания и найди его среди одинаковых.'},
  {id:'echo',icon:'♫',title:'Эхо-перехват',tag:'Слуховое внимание',desc:'Слушай короткие сигналы и перехватывай только восходящее двухнотное эхо. Лишнее нажатие тоже ошибка.'},
  {id:'wind',icon:'➤',title:'Курьер ветра',tag:'Скорость + моторный ответ',desc:'Проводи жестом в сторону яркого порыва. Бледные стрелки — отвлекающие потоки.'},
  {id:'schulte',icon:'▦',title:'Таблица Шульте',tag:'Поиск и темп',desc:'Находи числа по порядку в перемешанном поле 5×5, не теряя темп.'},
  {id:'stroop',icon:'◈',title:'Струп: цветовой обман',tag:'Избирательное внимание',desc:'Выбирай цвет букв, а не слово, которое они образуют.'},
  {id:'gono',icon:'✦',title:'Страж сигнала',tag:'Торможение реакции',desc:'Перехватывай лунные сигналы и удерживайся от нажатия на метеоры.'},
];

// Birthday dates match the shared characters in the Android version. Astra is web-only.
const BIRTHDAYS={shadow_cat:[1,17],moss_turtle:[2,8],tide_axolotl:[3,12],cloud_fox:[6,7],starlight_cat:[11,15],aurora_stag:[7,21],sun_lion:[8,10],dusk_moth:[9,18],kitsune:[10,9],fenrir:[12,21]};
const BOT_SCORES=[['Лунный след',600],['Искорка',440],['Северный ветер',310],['Звёздочка',200],['Лисёнок',120],['Туман',60],['Капелька',20]];
const SYSTEM_MAIL=[
 {id:'web_update_2026',kind:'expiredUpdate',title:'Обновление веб-версии',body:'Рейтинг с ботами, разговор с Новой и письма со сроком действия теперь доступны в браузере. Прими 60 алмазов!',gems:60},
 {id:'gift',title:'Подарок долины',body:'Спасибо, что путешествуешь по долине! Прими небольшой подарок.',gems:10},
];
const MAIL_LIFETIME=3*24*60*60*1000;
const STORE_KEY = 'attention_detector_prerelease_096';
const defaultState = () => ({coins:120,gems:60,eggs:0,eggTierIndex:0,eggActionCount:0,playerName:'Артур',playerLevel:1,playerXP:0,activePet:'shadow_cat',avatar:'assets/ui/01_avatar.png',
  ownedPets:['shadow_cat'],petProgress:{shadow_cat:{level:1,xp:0,stage:0}},mythicPity:0,legendaryPity:0,epicPity:0,totalSummons:0,
  gamesPlayed:0,totalErrors:0,lastAccuracy:0,bestReaction:0,history:[],soundOn:true,musicOn:true,particlesOn:true,affection:0,
  inventory:{},claimedQuests:[],claimedMail:[],mailReceivedAt:{},dailyClaimed:false,dailyClaimDay:'',chapterProgress:0});
let S;
try { const raw=JSON.parse(localStorage.getItem(STORE_KEY)||'null'); S=raw?{...defaultState(),...raw}:defaultState(); }
catch { S=defaultState(); }
S.ownedPets=(S.ownedPets||[]).filter(id=>PETS.some(p=>p.id===id)); if(!S.ownedPets.length)S.ownedPets=['shadow_cat'];
if(!PETS.some(p=>p.id===S.activePet)||!S.ownedPets.includes(S.activePet))S.activePet=S.ownedPets[0];
S.petProgress=S.petProgress||{};
S.claimedMail=Array.isArray(S.claimedMail)?S.claimedMail:[];
S.claimedQuests=Array.isArray(S.claimedQuests)?S.claimedQuests:[];
S.history=Array.isArray(S.history)?S.history:[];
S.mailReceivedAt=S.mailReceivedAt && typeof S.mailReceivedAt==='object' && !Array.isArray(S.mailReceivedAt)?S.mailReceivedAt:{};
S.playerName=typeof S.playerName==='string'?S.playerName.slice(0,18):'Артур';
for(const mail of SYSTEM_MAIL) if(!mail.kind && !Number.isFinite(S.mailReceivedAt[mail.id])) S.mailReceivedAt[mail.id]=Date.now();
function save(){localStorage.setItem(STORE_KEY,JSON.stringify(S));}
function localDay(now=new Date()){return `${now.getFullYear()}-${String(now.getMonth()+1).padStart(2,'0')}-${String(now.getDate()).padStart(2,'0')}`;}
function refreshDailyClaim(){const today=localDay();if(!S.dailyClaimDay && S.dailyClaimed){S.dailyClaimDay=today;save();}else if(S.dailyClaimDay && S.dailyClaimDay!==today){S.dailyClaimed=false;S.dailyClaimDay='';save();}}
function petDef(id=S.activePet){return PETS.find(p=>p.id===id)||PETS[0];}
function petStage(id=S.activePet){const d=S.petProgress[id]||{level:1,xp:0,stage:0};return clamp(d.stage||0,0,2);}
function petLevel(id=S.activePet){return (S.petProgress[id]||{level:1}).level||1;}
function petImage(id=S.activePet){const p=petDef(id);return ASSET+'pets/'+p.forms[petStage(id)];}
function rarityClass(r){return `rarity ${r}`;}

// Audio is fully local: no network, no streaming, and no external account.
let audioUnlocked=false, ambience=null, mutedByFocus=false;
function audioFile(name){return new Audio(ASSET+'audio/'+name+'.wav');}
function playSfx(name,volume=.5){if(!S.soundOn)return;try{const a=audioFile(name);a.volume=volume;a.play().catch(()=>showAudioUnlock());}catch{}}
function showAudioUnlock(){if(!audioUnlocked)$('#audioUnlock').classList.add('show');}
async function unlockAudio(){if(audioUnlocked)return;audioUnlocked=true;$('#audioUnlock').classList.remove('show');if(S.musicOn)startAmbience();playSfx('ui_open',.35);}
function startAmbience(){if(!audioUnlocked||!S.musicOn)return;if(!ambience){ambience=audioFile('valley_ambience');ambience.loop=true;ambience.volume=.12;}ambience.play().catch(()=>{});}
function stopAmbience(){if(ambience){ambience.pause();ambience.currentTime=0;}}
function refreshAudio(){if(S.musicOn){startAmbience();}else{stopAmbience();}}
document.addEventListener('pointerdown',()=>{if(!audioUnlocked)unlockAudio();},{once:true});
$('#audioUnlock').addEventListener('click',unlockAudio);

// Home screen, resource HUD and local-time world lighting.
function xpNeeded(level=S.playerLevel){return 100+level*25;}
function renderHome(){
  const p=petDef(),stage=petStage(),pp=S.petProgress[p.id]||{level:1,xp:0};
  $('#playerName').textContent=S.playerName;$('#playerLevel').textContent=`УР. ${S.playerLevel}`;
  $('#xpText').textContent=`${fmt(S.playerXP)} / ${fmt(xpNeeded())} XP`;$('#playerXP').style.width=(S.playerLevel>=99?100:100*S.playerXP/xpNeeded())+'%';
  $('#coinsValue').textContent=fmt(S.coins);$('#gemsValue').textContent=fmt(S.gems);
  $('#petImage').src=petImage();$('#petName').textContent=p.name;$('#petMeta').textContent=`${RARITY[p.rarity].title} дух · Ур. ${pp.level||1} · Форма ${stage+1}/3`;
  $('#playedCount').textContent=S.gamesPlayed;$('#accuracyValue').textContent=S.gamesPlayed?`${S.lastAccuracy}%`:'—';
  $('#progressLabel').textContent=S.gamesPlayed?`Последняя тренировка · ${S.lastAccuracy}% точности`:'Начни первую тренировку';
  $('#progressFill').style.width=(S.gamesPlayed?Math.min(100,S.lastAccuracy):0)+'%';
  $('#avatarImage').src=S.avatar||'assets/ui/01_avatar.png';
  $('#chatBubble').style.opacity=S.gamesPlayed?1:.72;
  setTimePhase();updateFestivalTimer();save();
}
function setTimePhase(){
  const now=new Date(),h=now.getHours(),m=now.getMinutes();let phase;
  if(h>=5&&h<9)phase='morning';else if(h>=9&&h<17)phase='day';else if(h>=17&&h<21)phase='sunset';else phase='night';
  const night=phase==='night'||phase==='sunset';
  const scene=night?'assets/backgrounds/sakura_valley.jpg':'assets/backgrounds/sunlit_valley.png';
  if($('#sceneBg').getAttribute('src')!==scene) $('#sceneBg').src=scene;
  const tint={morning:'rgba(255,174,92,.13)',day:'rgba(111,186,255,.035)',sunset:'rgba(190,70,148,.19)',night:'rgba(15,5,45,.37)'};
  $('#phaseTint').style.background=`linear-gradient(180deg,${tint[phase]},rgba(18,6,47,${phase==='night'?.18:.04}))`;
  $('#localClock').textContent=`${String(h).padStart(2,'0')}:${String(m).padStart(2,'0')} · ${{morning:'Утро',day:'День',sunset:'Закат',night:'Ночь'}[phase]}`;
}
function nextFestival(){const now=new Date();let start=new Date(now.getFullYear(),now.getMonth(),1,0,0,0);if(now>=new Date(now.getFullYear(),now.getMonth(),8)){start=new Date(now.getFullYear(),now.getMonth()+1,1,0,0,0);}let end=new Date(start.getFullYear(),start.getMonth(),8,0,0,0);return {start,end,active:now>=start&&now<end};}
function updateFestivalTimer(){const f=nextFestival(),target=f.active?f.end:f.start,ms=Math.max(0,target-Date.now());let d=Math.floor(ms/86400000),h=Math.floor(ms/3600000)%24,m=Math.floor(ms/60000)%60;$('#festivalTimer').textContent=(f.active?'До конца: ':'Старт через: ')+(d?`${d}д ${h}ч`:`${h}ч ${m}м`);}

// Ambient particle field: sakura, sparkles, and drifting wind strokes are drawn, not sprites.
const fxCanvas=$('#worldFx'),fx=fxCanvas.getContext('2d');let particles=[],gusts=[],slashTrails=[];
function resizeFx(){fxCanvas.width=1536;fxCanvas.height=864;}
function initFx(){particles=[];for(let i=0;i<48;i++)particles.push({x:Math.random()*1536,y:Math.random()*864,r:2+Math.random()*5,v:.25+Math.random()*.8,phase:Math.random()*6.28,rot:Math.random()*6.28,kind:Math.random()<.72?'petal':'spark'});}
function addSlash(x1,y1,x2,y2){slashTrails.push({x1,y1,x2,y2,life:1,color:Math.random()<.5?'#e8b7ff':'#ffe1a1'});for(let i=0;i<18;i++)particles.push({x:x2+(Math.random()-.5)*50,y:y2+(Math.random()-.5)*50,r:1+Math.random()*3,v:.7+Math.random()*1.6,phase:Math.random()*6,rot:0,kind:'spark',life:.8});}
function fxLoop(t){fx.clearRect(0,0,1536,864);if(S.particlesOn){
  for(const p of particles){p.y+=p.v;p.x+=Math.sin(t/1000+p.phase)*.48+Math.sin(t/3500)*.36;p.rot+=.008;
    if(p.y>880||p.x>1560||p.x<-30){p.y=-15;p.x=Math.random()*1536;p.life=undefined;}
    const alpha=p.life!==undefined?p.life:.45+.3*Math.sin(t/700+p.phase);
    fx.save();fx.translate(p.x,p.y);fx.rotate(p.rot);
    if(p.kind==='petal'){fx.fillStyle=`rgba(255,177,211,${alpha*.68})`;fx.beginPath();fx.ellipse(0,0,p.r*1.4,p.r*.72,0,0,Math.PI*2);fx.fill();}
    else{fx.globalAlpha=alpha;fx.fillStyle='#ffe8a4';fx.shadowBlur=9;fx.shadowColor='#ffd77a';fx.fillRect(-p.r/2,-p.r/2,p.r,p.r);}
    fx.restore();if(p.life!==undefined){p.life-=.014;if(p.life<=0){p.x=Math.random()*1536;p.y=-20;p.kind='petal';delete p.life;}}
  }
  for(let i=slashTrails.length-1;i>=0;i--){const s=slashTrails[i];fx.globalAlpha=s.life;fx.strokeStyle=s.color;fx.lineWidth=4*s.life;fx.lineCap='round';fx.shadowBlur=18;fx.shadowColor=s.color;fx.beginPath();fx.moveTo(s.x1,s.y1);fx.quadraticCurveTo((s.x1+s.x2)/2-18,(s.y1+s.y2)/2-35,s.x2,s.y2);fx.stroke();s.life-=.055;if(s.life<=0)slashTrails.splice(i,1);}
  if(Math.sin(t/1900)>.998){gusts.push({x:-100,y:130+Math.random()*570,life:1});}
  for(let i=gusts.length-1;i>=0;i--){const g=gusts[i];g.x+=8;g.life-=.022;fx.globalAlpha=g.life*.22;fx.strokeStyle='#d5c7ff';fx.lineWidth=2;fx.beginPath();fx.moveTo(g.x,g.y);fx.quadraticCurveTo(g.x+45,g.y-14,g.x+110,g.y+2);fx.stroke();if(g.life<=0||g.x>1700)gusts.splice(i,1);}
  fx.globalAlpha=1;
 }requestAnimationFrame(fxLoop);}
resizeFx();initFx();requestAnimationFrame(fxLoop);
let petPointer=null;
$('#petImage').addEventListener('pointerdown',e=>{petPointer={x:e.clientX,y:e.clientY,t:performance.now()};$('#petImage').classList.remove('pressed');void $('#petImage').offsetWidth;$('#petImage').classList.add('pressed');});
$('#petImage').addEventListener('pointerup',e=>{if(!petPointer)return;const dx=e.clientX-petPointer.x,dy=e.clientY-petPointer.y;const box=$('#stage').getBoundingClientRect();const sx=1536/box.width,sy=864/box.height;const x=e.clientX-box.left,y=e.clientY-box.top;if(Math.hypot(dx,dy)>28)addSlash(petPointer.x?((petPointer.x-box.left)*sx):x,(petPointer.y-box.top)*sy,x*sx,y*sy);else{$('#petImage').classList.remove('pressed');void $('#petImage').offsetWidth;$('#petImage').classList.add('happy');playSfx('ui_open',.25);$('#petHint').textContent=random(['Мур-р…','Ещё раз! ✨','Я поймал искру!','Вместе быстрее!']);setTimeout(()=>$('#petImage').classList.remove('happy','pressed'),650);}S.affection++;save();petPointer=null;});
$('#petImage').addEventListener('pointercancel',()=>petPointer=null);

// Modal navigation. No inert tiles: every visible card performs an action.
function openModal(title,html,eyebrow='ДОЛИНА'){ $('#modalTitle').textContent=title;$('#modalEyebrow').textContent=eyebrow;$('#modalBody').innerHTML=html;$('#modalShade').classList.add('open');$('#modalShade').setAttribute('aria-hidden','false');playSfx('ui_open',.3);bindModalActions(); }
function closeModal(){ $('#modalShade').classList.remove('open');$('#modalShade').setAttribute('aria-hidden','true'); }
$('#modalClose').onclick=closeModal;$('#modalShade').addEventListener('pointerdown',e=>{if(e.target===$('#modalShade'))closeModal();});
function bindModalActions(){
  $$('[data-game]').forEach(b=>b.onclick=()=>startGame(b.dataset.game));
  $$('[data-open]').forEach(b=>b.onclick=()=>openPage(b.dataset.open));
  $$('[data-avatar]').forEach(b=>b.onclick=()=>{S.avatar=b.dataset.avatar;save();renderHome();closeModal();playSfx('correct',.4);});
  $$('[data-pet]').forEach(b=>b.onclick=()=>{const id=b.dataset.pet;if(!S.ownedPets.includes(id)){toast('Этот дух пока скрыт в яйце');playSfx('error',.3);return;}S.activePet=id;renderHome();closeModal();playSfx('correct',.4);});
  $$('[data-buy]').forEach(b=>b.onclick=()=>buyProduct(b.dataset.buy));
  $$('[data-claim]').forEach(b=>b.onclick=()=>claimQuest(b.dataset.claim));
  $$('[data-mail]').forEach(b=>b.onclick=()=>claimMail(b.dataset.mail));
  $$('[data-nova]').forEach(b=>b.onclick=()=>askNova(b.dataset.nova));
  $$('[data-action]').forEach(b=>b.onclick=()=>handleAction(b.dataset.action));
  const edit=$('#saveName');if(edit)edit.onclick=()=>{const n=$('#nameInput').value.trim();if(n){S.playerName=n.slice(0,18);save();renderHome();closeModal();toast('Имя обновлено');}};
  const toggles=$$('.switch[data-setting]');toggles.forEach(b=>b.onclick=()=>{const k=b.dataset.setting;S[k]=!S[k];save();refreshAudio();openPage('settings');});
}
function openPage(page){
 if(page==='nova') novaMessages=[];
 switch(page){
  case 'games': return openModal('Игровые испытания',`<p class="muted" style="margin:0 0 14px">Шесть полноценных режимов: три необычные авторские тренировки и три классические методики. У каждого свой темп, правила и статистика.</p><div class="cards-grid">${GAME_META.map(g=>`<button class="feature-card" data-game="${g.id}"><span class="fc-icon">${g.icon}</span><h3>${g.title}</h3><p>${g.desc}</p><small>${g.tag} · ▶ Играть</small></button>`).join('')}</div>`,'ТРЕНИРОВКИ');
  case 'collection': return collectionPage();
  case 'summon': return summonPage();
  case 'shop': return openModal('Магазин долины',`<div class="row-card"><div class="fc-icon">🥚</div><div class="grow"><h3>Серебряное яйцо пробуждения</h3><p>Начинает серым и постепенно может улучшиться до мифического. За 60 кристаллов, по одному.</p></div><button class="btn" data-action="buy-egg">Купить · 60 ♦</button></div><div class="row-card"><div class="fc-icon">✨</div><div class="grow"><h3>Пыль сияния</h3><p>Косметический след для эффектов долины.</p></div><button class="btn secondary" data-buy="trail">Купить · 30 ♦</button></div><div class="row-card"><div class="fc-icon">🌙</div><div class="grow"><h3>Лунный фонарь</h3><p>Декоративный предмет инвентаря.</p></div><button class="btn secondary" data-buy="lantern">Купить · 180 ◉</button></div>`,'ТОРГОВЛЯ');
  case 'inventory': return inventoryPage();
  case 'evolution': return evolutionPage();
  case 'events': return eventsPage();
  case 'quests': return questsPage();
  case 'achievements': return achievementsPage();
  case 'ranking': return rankingPage();
  case 'nova': return novaPage();
  case 'analytics': return analyticsPage();
  case 'settings': return settingsPage();
  case 'mail': return mailPage();
  case 'calendar': return calendarPage();
 }
}
function collectionPage(){openModal('Коллекция духов',`<p class="muted" style="margin:0 0 13px">Десять семейств духов, у каждого — три формы развития. Мифические отмечены бордово-красным цветом.</p><div class="pet-grid">${PETS.map(p=>{const owned=S.ownedPets.includes(p.id),pr=S.petProgress[p.id]||{level:1,stage:0};return `<button class="pet-card ${p.id===S.activePet?'selected':''}" data-pet="${p.id}"><img src="${ASSET}pets/${p.forms[owned?pr.stage||0:0]}" alt=""><b>${p.name}</b><span class="${rarityClass(p.rarity)}">${RARITY[p.rarity].title}</span><small>${owned?`Ур. ${pr.level||1} · Форма ${(pr.stage||0)+1}/3`:'Пока не найден'}</small></button>`;}).join('')}</div>`,'КОЛЛЕКЦИЯ');}
function summonPage(){
 const skins=['silver','blue','purple','gold','red'];
 const tierNames=['Обычное','Редкое','Эпическое','Легендарное','Мифическое'];
 const req=[6,9,13,18,24], odds=[55,42,30,18,0];
 const tier=clamp(S.eggTierIndex||0,0,4), count=clamp(S.eggActionCount||0,0,EGG_ACTIONS[tier]-1), frame=count%3+1;
 const current=`${ASSET}pets/egg_${skins[tier]}_stage${frame}.png`;
 openModal('Пробуждение питомца',`<div class="summon-info">
   <div class="summon-preview"><img src="${current}" alt="Яйцо"><b>${tierNames[tier]} ступень</b><small>${S.eggs} яиц в запасе · ${count}/${req[tier]} действий</small></div>
   <div class="summon-details"><h3>Пять ступеней одного яйца</h3>
   <p class="muted">Начинай с серебряного яйца. Нажимай или проводи по нему — скорлупа меняет вид, пока не достигнет порога. На пороге яйцо либо улучшается с указанным шансом, либо вылупляется питомец текущей редкости. Серое яйцо не может сразу выдать легендарного или мифического питомца.</p>
   <div class="egg-ladder">${skins.map((skin,i)=>`<div class="egg-step ${i===tier?'active':''}"><img src="${ASSET}pets/egg_${skin}_stage1.png"><b>${tierNames[i]}</b><small>${req[i]} ударов${i<4?` · ${odds[i]}% выше`:''}</small></div>`).join('')}</div>
   <div class="row-card"><div class="grow"><b>Текущий шанс улучшения</b><p>${odds[tier]}%${tier===4?' · финальная ступень':''}</p></div><span class="rarity ${['common','rare','epic','legendary','mythic'][tier]}">${tierNames[tier]}</span></div>
   <div class="row-card"><div class="grow"><b>Яиц в инвентаре</b><p>${S.eggs} шт. · покупка по одному</p></div><button class="btn" data-action="buy-egg">Купить · 60 ♦</button></div>
   ${S.eggs>0?'<button id="openEgg" class="btn" style="width:100%;margin-top:8px">Начать открытие</button>':'<p class="tiny">Купи одно серебряное яйцо, чтобы начать путь к мифическому.</p>'}</div></div>`,'ПРИЗЫВ');
 const open=$('#openEgg');if(open)open.onclick=beginEggCrack;
}

function inventoryPage(){
 const items=[['trail','✨','Пыль сияния'],['lantern','🏮','Лунный фонарь'],['evolutionStone','💎','Камень эволюции']].filter(([id])=>Number(S.inventory[id])>0);
 openModal('Инвентарь',items.length?items.map(([id,icon,name])=>`<div class="row-card"><div class="fc-icon">${icon}</div><div class="grow"><h3>${name}</h3><p>Количество: ${S.inventory[id]}</p></div>${id==='evolutionStone'?'':`<button class="btn secondary" data-action="use-${id}">Применить</button>`}</div>`).join(''):'<div class="game-result"><div style="font-size:54px">🎒</div><h3>Пока пусто</h3><p class="muted">Купленные эффекты и предметы будут храниться здесь.</p></div>','ИНВЕНТАРЬ');
}
function evolutionPage(){const p=petDef(),pr=S.petProgress[p.id]||{level:1,stage:0,xp:0};const next=pr.stage<2?(pr.stage===0?33:66):99;const ready=pr.level>=next&&pr.stage<2;openModal('Эволюция',`<div style="display:grid;grid-template-columns:1fr 1fr;gap:20px;align-items:center"><img src="${petImage()}" style="width:100%;height:300px;object-fit:contain;filter:drop-shadow(0 0 20px #ab6bff77)"><div><span class="${rarityClass(p.rarity)}">${RARITY[p.rarity].title}</span><h3 style="font-size:25px;color:#ffe0a1">${p.name}</h3><p class="muted">${p.desc}</p><p>Уровень питомца: <b>${pr.level}/99</b></p><div class="bar"><i style="width:${Math.min(100,pr.level/99*100)}%"></i></div><p>Следующая форма: <b>${pr.stage===0?'33':pr.stage===1?'66':'99'} уровень</b></p>${ready?'<button class="btn" data-action="evolve">Открыть следующую форму</button>':'<p class="tiny">Эволюция откроется при достижении нужного уровня и наличии предмета эволюции. Предметы выдаются за главы и события.</p>'}</div></div>`,'РАЗВИТИЕ');}
function eventsPage(){const f=nextFestival();openModal('Лунный фестиваль',`<div class="banner" style="border:1px solid #f2c776;border-radius:18px;overflow:hidden"><img src="${ASSET}ui/10_festival.png" style="width:100%;height:155px;object-fit:cover;object-position:center"></div><h3 style="color:#ffdda0">${f.active?'Фестиваль уже идёт':'Фестиваль скоро начнётся'}</h3><p class="muted">${f.active?'Играй в тренировки. В веб-версии это обзор прогресса, отдельных наград фестиваля пока нет.':'До начала нового цикла: '+formatCountdown(f.start-Date.now())}. Сезонные задания обновляются автоматически по локальному времени устройства.</p><div class="row-card"><div class="fc-icon">🌙</div><div class="grow"><h3>Лунные искры</h3><p>Сыграй 3 авторские мини-игры.</p><div class="bar"><i style="width:${Math.min(100,S.gamesPlayed/3*100)}%"></i></div></div><b>${Math.min(3,S.gamesPlayed)}/3</b></div><button class="btn" data-open="games">К испытаниям</button>`,'СОБЫТИЕ');}
function questsPage(){const tasks=[['games','Заверши 3 тренировки',3,S.gamesPlayed,'♦ 20'],['accuracy','Заверши игру с точностью от 80%',80,S.lastAccuracy,'◉ 100'],['pet','Погладь активного духа 5 раз',5,S.affection,'♦ 10']];openModal('Задания',tasks.map(([id,title,need,have,reward])=>`<div class="row-card"><div class="fc-icon">${id==='games'?'🎮':id==='accuracy'?'🎯':'💜'}</div><div class="grow"><h3>${title}</h3><div class="bar"><i style="width:${Math.min(100,have/need*100)}%"></i></div><p>${Math.min(need,have)} / ${need} · Награда ${reward}</p></div><button class="btn secondary" ${have<need||S.claimedQuests.includes(id)?'disabled':''} data-claim="${id}">${S.claimedQuests.includes(id)?'Получено':'Забрать'}</button></div>`).join(''),'ЗАДАНИЯ');}
function achievementsPage(){const arr=[['Первый шаг',S.gamesPlayed>=1,'Заверши первое испытание'],['Следопыт',S.gamesPlayed>=10,'Заверши 10 тренировок'],['Точный ответ',S.lastAccuracy>=90,'Достигни точности 90%'],['Собиратель',S.ownedPets.length>=5,'Открой 5 разных духов'],['Мифический след',S.ownedPets.some(id=>['kitsune','fenrir'].includes(id)),'Найди Кицунэ или Фенрира']];openModal('Достижения',`<div class="cards-grid">${arr.map(([name,done,desc])=>`<div class="feature-card"><span class="fc-icon">${done?'🏆':'🔒'}</span><h3>${name}</h3><p>${desc}</p><small>${done?'Получено':'Ещё впереди'}</small></div>`).join('')}</div>`,'НАГРАДЫ');}
function analyticsPage(){const avg=S.history.length?Math.round(S.history.reduce((a,b)=>a+b.accuracy,0)/S.history.length):0;const recent=S.history.slice(0,8);openModal('Аналитика тренировок',`<div class="metric-grid"><div class="metric"><b>${S.gamesPlayed}</b><small>Игр завершено</small></div><div class="metric"><b>${S.history.length?avg+'%':'—'}</b><small>Средняя точность</small></div><div class="metric"><b>${S.bestReaction||'—'}${S.bestReaction?' мс':''}</b><small>Лучшая реакция</small></div></div><h3 style="color:#ffe0a0">Последние результаты</h3>${recent.length?recent.map(h=>`<div class="row-card"><div class="grow"><b>${escapeHTML(h.title)}</b><p>${new Date(h.time).toLocaleString('ru-RU')} · ${h.errors} ошибок</p></div><b>${h.accuracy}%</b><small>${h.avg?`${h.avg} мс`:''}</small></div>`).join(''):'<p class="muted">История появится после первой тренировки. Здесь будут точность, ошибки, скорость ответа и динамика.</p>'}`,'СТАТИСТИКА');}
function settingsPage(){openModal('Настройки',`<div class="settings-row"><div><b>Музыка долины</b><p class="tiny">Тихая фоновая атмосфера и ветер</p></div><button class="switch ${S.musicOn?'on':''}" data-setting="musicOn"></button></div><div class="settings-row"><div><b>Звуковые эффекты</b><p class="tiny">Касания, правильные ответы, призыв и награды</p></div><button class="switch ${S.soundOn?'on':''}" data-setting="soundOn"></button></div><div class="settings-row"><div><b>Частицы и лепестки</b><p class="tiny">Лёгкие эффекты на главной сцене</p></div><button class="switch ${S.particlesOn?'on':''}" data-setting="particlesOn"></button></div><div class="settings-row"><div><b>Локальное сохранение</b><p class="tiny">Прогресс хранится на этом устройстве</p></div><span class="pill-label">Активно</span></div><div class="settings-row"><div><b>Аналитика</b><p class="tiny">Результаты и история тренировок</p></div><button class="btn secondary" data-open="analytics">Открыть</button></div><div class="settings-row"><div><b>Диалог с Новой</b><p class="tiny">О сюжете, игре и рейтинге</p></div><button class="btn secondary" data-open="nova">Поговорить</button></div><button class="btn danger" style="margin-top:17px" data-action="reset">Сбросить локальный прогресс</button>`,'ПАРАМЕТРЫ');}
// Dated update letters use local calendar midnights, including DST changes.
// Add new ones as {kind:'update', releaseDate:[year,month,day], ...}.
function updateWindow(mail){
 const d=mail.releaseDate;
 if(mail.kind!=='update'||!Array.isArray(d)||d.length!==3||!d.every(Number.isInteger))return null;
 const start=new Date(d[0],d[1]-1,d[2]);
 if(start.getFullYear()!==d[0]||start.getMonth()!==d[1]-1||start.getDate()!==d[2])return null;
 return {start:start.getTime(),deadline:new Date(d[0],d[1]-1,d[2]+3).getTime()};
}
function currentMail(now=new Date()){
 const t=now.getTime(),day=now.getDate(),month=now.getMonth()+1,year=now.getFullYear();
 const birthdays=PETS.filter(p=>S.ownedPets.includes(p.id)&&BIRTHDAYS[p.id]?.[0]===month&&BIRTHDAYS[p.id]?.[1]===day).map(p=>({
   id:`birthday_${p.id}_${year}`,title:`День рождения: ${p.name}`,body:`Сегодня день рождения питомца ${p.name}! Спасибо, что путешествуешь вместе с нами. Прими праздничный подарок!`,gems:20,sender:p.name,deadline:new Date(year,now.getMonth(),day+1).getTime()
 }));
 const messages=SYSTEM_MAIL.flatMap(m=>{
   if(m.kind==='expiredUpdate')return [];
   if(m.kind){const window=updateWindow(m);return window && t>=window.start && t<window.deadline?[{...m,sender:'команда долины',deadline:window.deadline}]:[];}
   return [{...m,sender:'команда долины',deadline:S.mailReceivedAt[m.id]+MAIL_LIFETIME}];
 });
 return [...birthdays,...messages].filter(m=>t<m.deadline);
}
function mailPage(){
 const mails=currentMail();
 openModal('Почта',`<p class="muted">Письма об обновлениях действуют 3 календарных дня с даты обновления; приветственный подарок — 72 часа после первого входа. Поздравления доступны до полуночи по времени устройства. Неполученные награды сгорают.</p><div class="mail-actions"><button class="btn secondary" data-action="claim-all-mail" ${mails.some(m=>!S.claimedMail.includes(m.id))?'':'disabled'}>Получить всё</button></div>${mails.length?mails.map(m=>`<div class="row-card"><div class="fc-icon">${m.id.startsWith('birthday_')?'🎂':'💌'}</div><div class="grow"><h3>${escapeHTML(m.title)}</h3><p>От: ${escapeHTML(m.sender)} · ${escapeHTML(m.body)}</p><span class="mail-countdown">Осталось: ${formatCountdown(m.deadline-Date.now())}</span></div><button class="btn" data-mail="${escapeHTML(m.id)}" ${S.claimedMail.includes(m.id)?'disabled':''}>${S.claimedMail.includes(m.id)?'Получено':`Забрать +${m.gems} ♦`}</button></div>`).join(''):'<p class="muted">Писем нет.</p>'}`,'СООБЩЕНИЯ');
}
function claimMail(id){
 const mail=currentMail().find(m=>m.id===id);
 if(!mail || S.claimedMail.includes(id)) return;
 S.claimedMail.push(id);S.gems+=mail.gems;save();renderHome();mailPage();playSfx('reward');
}
function claimAllMail(){
 const available=currentMail().filter(m=>!S.claimedMail.includes(m.id));
 if(!available.length)return;
 for(const mail of available){S.claimedMail.push(mail.id);S.gems+=mail.gems;}
 save();renderHome();mailPage();playSfx('reward');
}
function rankingScore(){return Math.max(0,Number(S.gamesPlayed)||0)*10;}
function rankingEntries(){
 return [...BOT_SCORES.map(([name,score])=>({name,score,player:false})),{name:S.playerName,score:rankingScore(),player:true}]
   .sort((a,b)=>b.score-a.score || Number(b.player)-Number(a.player) || a.name.localeCompare(b.name,'ru'));
}
function rankingPlace(){return rankingEntries().findIndex(e=>e.player)+1;}
function rankingPage(){
 const entries=rankingEntries();
 openModal('Тренировочный рейтинг',`<p class="muted">Соперники — боты с постоянными результатами, не реальные игроки. За каждую завершённую тренировку — 10 очков. При равенстве вы выше бота.</p><p class="rating-score">Ваше место: ${rankingPlace()} / ${entries.length} · Очки: ${rankingScore()}</p>${entries.map((e,i)=>`<div class="row-card ${e.player?'ranking-player':''}"><b>${i+1}</b><div class="grow"><b>${escapeHTML(e.name)} · ${e.player?'Вы':'бот'}</b></div><b class="rating-score">${e.score}</b></div>`).join('')}`,'РЕЙТИНГ');
}
const NOVA_TOPICS=[['progress','Как я справляюсь?'],['ranking','Как устроен рейтинг?'],['games','Как тренироваться?'],['pets','Как растут питомцы?'],['story','Расскажи о себе']];
let novaMessages=[];
function novaAnswer(id){
 if(id==='progress'){
   if(!S.gamesPlayed)return `${S.playerName}, ты ещё не завершил ни одной тренировки. Выбери испытание — начнём вместе!`;
   const recent=S.history.filter(h=>Number.isFinite(h.accuracy));
   const avg=recent.length?`Средняя точность за последние ${recent.length} тренировок — ${Math.round(recent.reduce((a,h)=>a+h.accuracy,0)/recent.length)}%.`:'История пока недоступна.';
   return `${S.playerName}, завершено тренировок: ${S.gamesPlayed}. Последняя точность — ${S.lastAccuracy}%. ${avg} Регулярность важнее идеального результата.`;
 }
 if(id==='ranking')return `В тренировочном рейтинге соперники — боты, не реальные игроки. За завершённую тренировку даётся 10 очков. Сейчас у тебя ${rankingScore()} очков и ${rankingPlace()} место из ${BOT_SCORES.length+1}.`;
 if(id==='games')return 'Открой раздел «Игры» или нажми «Начать игру». Выбери испытание и прочитай правила перед началом.';
 if(id==='pets')return `Выбранный питомец — ${petDef().name}. Тренировки дают ему опыт, а эволюция открывает новые формы.`;
 if(id==='story')return 'Я Нова, твой проводник в Лунной долине. Давай исследовать этот волшебный мир вместе!';
 return 'Выбери один из вопросов.';
}
function novaPage(){
 if(!novaMessages.length)novaMessages=[{player:false,text:'Привет! Выбери вопрос — расскажу об игре и твоих тренировках.'}];
 openModal('Разговор с Новой',`<p class="tiny">Готовые вопросы и ответы · без сети. История не сохраняется.</p><div class="nova-chat"><img src="${ASSET}ui/nova/nova_happy.png" alt="Нова"><div><div class="nova-log" id="novaLog" aria-live="polite">${novaMessages.map(m=>`<div class="nova-message ${m.player?'player':''}"><b>${m.player?'Вы':'Нова'}</b><p>${escapeHTML(m.text)}</p></div>`).join('')}</div><div class="nova-topics">${NOVA_TOPICS.map(([id,question])=>`<button class="btn secondary" data-nova="${id}">${question}</button>`).join('')}</div></div></div><button class="btn secondary" data-open="settings">← В настройки</button>`,'ДИАЛОГ');
 const log=$('#novaLog');log.scrollTop=log.scrollHeight;
}
function askNova(id){
 const topic=NOVA_TOPICS.find(t=>t[0]===id);if(!topic)return;
 novaMessages.push({player:true,text:topic[1]},{player:false,text:novaAnswer(id)});
 if(novaMessages.length>31)novaMessages=novaMessages.slice(-31);
 novaPage();
}
function calendarPage(){refreshDailyClaim();openModal('Календарь',`<div class="cards-grid">${Array.from({length:7},(_,i)=>`<div class="feature-card"><span class="fc-icon">${['🌱','🪙','💎','✨','🥚','🌙','🎁'][i]}</span><h3>День ${i+1}</h3><p>${['Приветственный бонус','Небольшой запас монет','Кристаллы','Пыль сияния','Серебряное яйцо пробуждения','Лунный фонарь','Награда недели'][i]}</p><small>${i===0&&!S.dailyClaimed?'Доступно сейчас':'Награда за вход'}</small>${i===0&&!S.dailyClaimed?'<button class="btn" data-action="daily">Забрать</button>':''}</div>`).join('')}</div>`,'ЕЖЕДНЕВНО');}
function claimQuest(id){if(S.claimedQuests.includes(id))return;if(id==='games'&&S.gamesPlayed>=3){S.gems+=20;}else if(id==='accuracy'&&S.lastAccuracy>=80){S.coins+=100;}else if(id==='pet'&&S.affection>=5){S.gems+=10;}else return;S.claimedQuests.push(id);save();renderHome();openPage('quests');playSfx('reward',.45);}
function buyProduct(id){if(id==='trail'){if(S.gems<30)return toast('Не хватает кристаллов');S.gems-=30;S.inventory.trail=(S.inventory.trail||0)+1;}else{if(S.coins<180)return toast('Не хватает монет');S.coins-=180;S.inventory.lantern=(S.inventory.lantern||0)+1;}save();renderHome();openPage('shop');playSfx('correct',.4);}
function handleAction(action){
 if(action==='buy-egg'){if(S.gems<60){toast('Нужно 60 кристаллов');playSfx('error');return;}if(S.eggs===0){S.eggTierIndex=0;S.eggActionCount=0;}S.gems-=60;S.eggs++;save();renderHome();summonPage();toast('Серебряное яйцо добавлено в инвентарь');playSfx('correct',.4);}
 if(action==='evolve'){const p=S.activePet,pr=S.petProgress[p]||{level:1,xp:0,stage:0};if(pr.level<(pr.stage===0?33:66)||pr.stage>=2){toast('Условие эволюции пока не выполнено');return;}if(!S.inventory.evolutionStone){toast('Нужен предмет эволюции из наград главы');return;}S.inventory.evolutionStone--;pr.stage++;S.petProgress[p]=pr;save();renderHome();openPage('evolution');playSfx('reward');}
 if(action==='use-trail'||action==='use-lantern'){const k=action.slice(4);if(!S.inventory[k])return;S.inventory[k]--;if(!S.inventory[k])delete S.inventory[k];if(k==='trail')S.inventory.activeTrail=true;else S.inventory.activeLantern=true;save();inventoryPage();playSfx('correct');}
 if(action==='claim-all-mail')claimAllMail();
 if(action==='daily'){refreshDailyClaim();if(S.dailyClaimed)return;S.dailyClaimed=true;S.dailyClaimDay=localDay();S.coins+=50;save();renderHome();calendarPage();playSfx('reward');}
 if(action==='reset'){if(confirm('Удалить локальный прогресс? Это действие нельзя отменить.')){localStorage.removeItem(STORE_KEY);location.reload();}}
}
function formatCountdown(ms){const s=Math.floor(Math.max(0,ms)/1000),d=Math.floor(s/86400),h=Math.floor(s/3600)%24,m=Math.floor(s/60)%60;return d?`${d} дн. ${h} ч.`:`${h} ч. ${m} мин.`;}

// Tiered egg ritual. Every tier has its own action count and upgrade chance.
const EGG_SKINS=['silver','blue','purple','gold','red'];
const EGG_NAMES=['Обычное','Редкое','Эпическое','Легендарное','Мифическое'];
const EGG_RARITIES=['common','rare','epic','legendary','mythic'];
const EGG_ACTIONS=[6,9,13,18,24], EGG_UPGRADE=[55,42,30,18,0];
let crackState=null;
function eggPanel(){return document.querySelector('#gameShade .game-panel');}
function beginEggCrack(){
 if(S.eggs<1){toast('В инвентаре нет яйца');return;}
 S.eggTierIndex=clamp(S.eggTierIndex||0,0,4);S.eggActionCount=clamp(S.eggActionCount||0,0,EGG_ACTIONS[S.eggTierIndex]-1);save();
 closeModal();crackState={busy:false,startX:null,startY:null};
 const shade=$('#gameShade'),panel=eggPanel();
 shade.classList.add('open','egg-ritual');shade.setAttribute('aria-hidden','false');
 panel.style.backgroundImage=`linear-gradient(180deg,#09031a22,#09031a66),url("${ASSET}backgrounds/bg_egg_opening.webp")`;
 $('#gameCategory').textContent='ПРИЗЫВ';$('#gameTitle').textContent='Пробуждение питомца';$('#gameCounter').textContent=`${S.eggs} в запасе`;
 $('#gameIntro').textContent='Нажимай или проводи по яйцу, чтобы пробудить его редкость.';
 $('#gameFeedback').textContent='';
 renderCrackStage();playSfx('ui_open',.35);
}
function renderCrackStage(){
 const tier=clamp(S.eggTierIndex||0,0,4),count=clamp(S.eggActionCount||0,0,EGG_ACTIONS[tier]-1),frame=count%3+1;
 const colors=['#d6dce9','#57b8ff','#b66bff','#ffc65d','#b51f4a'];
 const panel=eggPanel();if(panel)panel.style.backgroundImage=`linear-gradient(180deg,#09031a22,#09031a66),url("${ASSET}backgrounds/bg_egg_opening.webp")`;
 $('#gameCounter').textContent='';
 $('#gameBody').innerHTML=`<div class="egg-ritual-minimal" style="--egg-glow:${colors[tier]}">
   <div class="egg-aura"></div>
   <div class="egg-particle-ring" aria-hidden="true"></div>
   <img id="crackEgg" class="egg-main-image" src="${ASSET}pets/egg_${EGG_SKINS[tier]}_stage${frame}.png" alt="Яйцо">
   <div class="egg-impact-flash" aria-hidden="true"></div>
 </div>`;
 const area=$('#crackEgg');
 let sx=null,sy=null;
 area.onpointerdown=e=>{if(crackState.busy)return;sx=e.clientX;sy=e.clientY;area.setPointerCapture(e.pointerId);};
 area.onpointerup=async e=>{if(sx===null||crackState.busy)return;sx=sy=null;await eggHit();};
}
async function eggHit(){
 if(!crackState||crackState.busy||S.eggs<1)return false;
 const session=crackState;
 crackState.busy=true;
 const tier=clamp(S.eggTierIndex||0,0,4),next=(S.eggActionCount||0)+1;
 const image=$('#crackEgg');if(image){image.classList.remove('egg-impact');void image.offsetWidth;image.classList.add('egg-impact');}
 if(next<EGG_ACTIONS[tier]){
   S.eggActionCount=next;save();playSfx(`egg_tap_tier${tier}`,.42+tier*.06);
   await new Promise(resolve=>setTimeout(resolve,200));
   if(crackState!==session)return false;
   crackState.busy=false;renderCrackStage();return true;
 }
 if(tier<4&&Math.random()*100<EGG_UPGRADE[tier]){
   S.eggTierIndex=tier+1;S.eggActionCount=0;save();playSfx('egg_upgrade',.68);
   await new Promise(resolve=>setTimeout(resolve,300));
   if(crackState!==session)return false;
   crackState.busy=false;renderCrackStage();return false;
 }
 await new Promise(resolve=>setTimeout(resolve,220));
 if(crackState!==session)return false;
 hatchEgg(tier);return false;
}
function hatchEgg(tier){
 const rarity=EGG_RARITIES[tier],candidates=PETS.filter(p=>p.rarity===rarity);
 if(!candidates.length){crackState.busy=false;toast('Для этой редкости пока нет питомца');return;}
 const pet=random(candidates),isNew=!S.ownedPets.includes(pet.id);
 if(isNew){S.ownedPets.push(pet.id);S.petProgress[pet.id]={level:1,xp:0,stage:0};}
 else S.gems+=RARITY[rarity].gems;
 S.eggs=Math.max(0,S.eggs-1);S.eggTierIndex=0;S.eggActionCount=0;S.totalSummons=(S.totalSummons||0)+1;
 save();renderHome();playSfx('egg_hatch',.8);
 const panel=eggPanel();const blackout=document.createElement('div');blackout.className='egg-blackout';$('#gameShade').appendChild(blackout);
 requestAnimationFrame(()=>blackout.classList.add('active'));
 gameTimeout(()=>{
   if(panel)panel.style.backgroundImage=`linear-gradient(180deg,#10051c22,#10051c44),url("${ASSET}backgrounds/bg_egg_reveal.png")`;
   $('#gameCounter').textContent='НАГРАДА';$('#gameBody').innerHTML=`<div class="egg-reveal-card"><div class="egg-reveal-stars">✦ ✧ ✦</div><span class="rarity ${rarity}">${RARITY[rarity].title.toUpperCase()}</span><h2>${isNew?'НОВЫЙ ПИТОМЕЦ':'ДУБЛИКАТ КОЛЛЕКЦИИ'}</h2><img class="egg-reveal-pet" src="${ASSET}pets/${pet.forms[0]}" alt="${pet.name}"><h3>${pet.name}</h3><p>${pet.title}</p><b>${isNew?'Питомец добавлен в коллекцию':`Дубликат превращён в +${RARITY[rarity].gems} кристаллов`}</b><button class="btn" id="revealDone">Продолжить</button></div>`;
   gameTimeout(()=>{blackout.classList.remove('active');gameTimeout(()=>blackout.remove(),850);},100);
   $('#revealDone').onclick=()=>{closeGame();summonPage();};
 },330);
}

// Game framework: each challenge records correct actions, errors, time, and XP.
let G=null,gameTimers=[];
function clearGameTimers(){gameTimers.forEach(clearTimeout);gameTimers=[];}
function gameTimeout(fn,ms){const t=setTimeout(fn,ms);gameTimers.push(t);return t;}
function showGame(id){G={id,correct:0,errors:0,total:0,times:[],started:performance.now(),round:0};$('#gameShade').classList.add('open');$('#gameShade').setAttribute('aria-hidden','false');const meta=GAME_META.find(g=>g.id===id);$('#gameTitle').textContent=meta.title;$('#gameCategory').textContent=meta.tag.toUpperCase();$('#gameCounter').textContent='Готов?';$('#gameIntro').textContent=meta.desc;$('#gameFeedback').textContent='';const body=$('#gameBody');body.innerHTML=`<div class="game-result"><div style="font-size:54px">${meta.icon}</div><h3>Готов к испытанию?</h3><p class="muted">После короткого объяснения начнётся раунд. Результат сохранится в аналитике.</p><button class="btn" id="beginChallenge">Начать</button></div>`;$('#beginChallenge').onclick=()=>{playSfx('ui_open',.3);startChallenge(id);};}
function startGame(id){closeModal();showGame(id);}
function closeGame(){clearGameTimers();document.querySelectorAll('#gameShade .egg-blackout').forEach(e=>e.remove());crackState=null;$('#gameShade').classList.remove('open','egg-ritual');$('#gameShade').setAttribute('aria-hidden','true');const panel=document.querySelector('#gameShade .game-panel');if(panel){panel.style.backgroundImage='';panel.style.backgroundColor='';}G=null;}
function requestCloseGame(){if(G?.inProgress && !confirm('Выйти из испытания? Результат незавершённого раунда не сохранится.'))return;closeGame();}
$('#gameExit').onclick=requestCloseGame;
function startChallenge(id){clearGameTimers();G={id,correct:0,errors:0,total:0,times:[],started:performance.now(),round:0,inProgress:true};if(id==='orbit')orbitRound();if(id==='echo')echoStart();if(id==='wind')windRound();if(id==='schulte')schulteStart();if(id==='stroop')stroopRound();if(id==='gono')gonoRound();}
function pushReaction(ms){if(Number.isFinite(ms)&&ms>0&&ms<10000)G.times.push(ms);}
function gameHUD(round,total){$('#gameCounter').textContent=`${round} / ${total}`;}
function finishChallenge(){if(!G||!G.inProgress)return;G.inProgress=false;clearGameTimers();const accuracy=Math.round(100*G.correct/Math.max(1,G.correct+G.errors));const duration=Math.round(performance.now()-G.started);const avg=G.times.length?Math.round(G.times.reduce((a,b)=>a+b,0)/G.times.length):0;recordGame(G.id,accuracy,avg,duration,G.errors);const title=GAME_META.find(g=>g.id===G.id).title;$('#gameCounter').textContent='Результат';$('#gameIntro').textContent='Испытание завершено. Результат сохранён в аналитике.';$('#gameBody').innerHTML=`<div class="game-result"><div style="font-size:54px;color:#ffe2a0">✦</div><div class="score">${accuracy}%</div><h3>${accuracy>=90?'Безупречный перехват!':accuracy>=70?'Хорошая работа!':'Практика делает точнее'}</h3><div class="metric-grid"><div class="metric"><b>${G.correct}</b><small>Верных действий</small></div><div class="metric"><b>${G.errors}</b><small>Ошибок и пропусков</small></div><div class="metric"><b>${avg||'—'}${avg?'мс':''}</b><small>Средний ответ</small></div></div><p class="muted">+${Math.min(20,8+Math.floor(accuracy/8))} XP игроку и питомцу. Монеты и кристаллы за повышение уровня не начисляются.</p><button class="btn" id="toValley">Вернуться в долину</button> <button class="btn secondary" id="againGame">Повторить</button></div>`;$('#toValley').onclick=()=>closeGame();$('#againGame').onclick=()=>showGame(G.id);playSfx('reward',.55);}
function recordGame(id,accuracy,avg,duration,errors){const xp=Math.min(20,8+Math.floor(accuracy/8));S.gamesPlayed++;S.totalErrors+=errors;S.lastAccuracy=accuracy;if(avg>0&&(!S.bestReaction||avg<S.bestReaction))S.bestReaction=avg;
 const p=S.activePet;S.petProgress[p]=S.petProgress[p]||{level:1,xp:0,stage:0};let pr=S.petProgress[p];let pXP=(pr.xp||0)+xp;while(pr.level<99&&pXP>=100+pr.level*8){pXP-=100+pr.level*8;pr.level++;}if(pr.level>=99)pXP=0;pr.xp=pXP;
 let playerXP=S.playerXP+Math.round(8+accuracy/8);while(S.playerLevel<99&&playerXP>=xpNeeded(S.playerLevel)){playerXP-=xpNeeded(S.playerLevel);S.playerLevel++;}if(S.playerLevel>=99)playerXP=0;S.playerXP=playerXP;
 S.history.unshift({title:GAME_META.find(g=>g.id===id).title,accuracy,avg,duration,errors,time:Date.now()});S.history=S.history.slice(0,30);S.chapterProgress++;save();renderHome();}

// 1. Lunar Trail: continuous object tracking after a moving shuffle.
function orbitRound(){const total=8;if(G.round>=total)return finishChallenge();G.round++;gameHUD(G.round,total);const targetId=Math.floor(Math.random()*5);let order=[0,1,2,3,4];G.orbitDone=false;const glyphs=['✧','◇','✦','⬡','✥'];$('#gameIntro').textContent='Следи за кристаллом с золотой меткой. После перемешивания выбери, где он оказался.';
 const render=(highlight,active)=>{const positions=order.map((id,slot)=>({id,slot}));$('#gameBody').innerHTML=`<div class="game-hud"><span>Раунд ${G.round} из ${total}</span><span>Попадания: ${G.correct}</span></div><div class="track-board">${positions.map(({id})=>`<button class="track-orb ${highlight&&id===targetId?'highlight':''}" data-orb="${id}">${glyphs[id]}</button>`).join('')}</div><div class="wind-instruction">${active?'Выбери отмеченный кристалл':'Запомни знак и не теряй его из виду'}</div>`;if(active)$$('[data-orb]').forEach(b=>b.onclick=()=>{if(G.orbitDone)return;G.orbitDone=true;const ms=performance.now()-G.shownAt;if(+b.dataset.orb===targetId){G.correct++;pushReaction(ms);b.classList.add('correct');playSfx('correct',.35);$('#gameFeedback').textContent='Есть! След не потерян.';}else{G.errors++;playSfx('error',.3);$('#gameFeedback').textContent='Это другой кристалл. Следи за целью, а не за местом.';}G.total++;gameTimeout(orbitRound,450);});};
 render(true,false);gameTimeout(()=>{order=order.sort(()=>Math.random()-.5);render(false,false);gameTimeout(()=>{G.shownAt=performance.now();render(false,true);$('#gameFeedback').textContent='';},650);},950);
}
// 2. Echo Intercept: target is an ascending two-note motif; decoys are single notes.
function echoStart(){G.trials=Array.from({length:12},(_,i)=>({target:i===1||i===4||i===7||i===10})).sort(()=>Math.random()-.5);G.current=0;G.signalActive=false;G.responded=false;$('#gameIntro').textContent='Слушай внимательно: перехватывай только восходящее двухнотное эхо. На одиночные сигналы не нажимай.';echoRender();echoNext();}
function echoRender(){gameHUD(G.current+1,12);$('#gameBody').innerHTML=`<div class="signal-pad" id="signalPad"><i></i><small>Слушай интервал</small></div><button class="catch-button" id="echoCatch">ПЕРЕХВАТИТЬ СИГНАЛ</button><div class="wind-instruction">Два тона вверх — цель. Один тон — отвлекающий сигнал.</div>`;$('#echoCatch').onclick=echoTap;}
function echoNext(){if(G.current>=12)return finishChallenge();G.responded=false;G.signalActive=false;const target=G.trials[G.current].target;gameTimeout(()=>{if(!G)return;G.activeTarget=target;G.signalActive=true;G.signalAt=performance.now();$('#signalPad')?.classList.add('active');playSfx(target?'echo_target':'echo_decoy',.75);gameTimeout(()=>{if(!G)return;G.signalActive=false;$('#signalPad')?.classList.remove('active');if(!G.responded){if(target)G.errors++;else G.correct++;}G.total++;G.current++;if(G.current>=12)finishChallenge();else gameTimeout(()=>{echoRender();echoNext();},360);},650);},500+Math.random()*450);}
function echoTap(){if(!G)return;if(G.signalActive&&!G.responded){G.responded=true;if(G.activeTarget){G.correct++;pushReaction(performance.now()-G.signalAt);$('#gameFeedback').textContent='Верный сигнал!';playSfx('correct',.35);}else{G.errors++;$('#gameFeedback').textContent='Ложный перехват: это был отвлекающий тон.';playSfx('error',.3);}}else if(!G.signalActive){G.errors++;$('#gameFeedback').textContent='Слишком рано. Дождись самого сигнала.';playSfx('error',.3);}}
// 3. Wind Courier: directional swipe under time pressure, with dim decoy gusts.
const DIRS=[{k:'up',glyph:'↑',dx:0,dy:-1},{k:'right',glyph:'→',dx:1,dy:0},{k:'down',glyph:'↓',dx:0,dy:1},{k:'left',glyph:'←',dx:-1,dy:0}];
function windRound(){const total=12;if(G.round>=total)return finishChallenge();G.round++;gameHUD(G.round,total);const dir=random(DIRS);G.direction=dir;G.windAt=performance.now();G.windDone=false;const limit=980-(G.round-1)*32;$('#gameIntro').textContent='Свайпни по направлению яркого потока. Бледные следы — ложные порывы.';$('#gameBody').innerHTML=`<div class="game-hud"><span>Порыв ${G.round}/${total}</span><span>Время ответа: ${limit} мс</span></div><div class="wind-pad" id="windPad"><div class="wind-arrow">${dir.glyph}</div></div><div class="wind-instruction">Проведи пальцем по площадке на расстояние не меньше 50 пикселей.</div>`;const pad=$('#windPad');let sx=null,sy=null;
 pad.onpointerdown=e=>{sx=e.clientX;sy=e.clientY;pad.setPointerCapture(e.pointerId);};pad.onpointerup=e=>{if(sx===null||G.windDone)return;const dx=e.clientX-sx,dy=e.clientY-sy;const direction=Math.max(Math.abs(dx),Math.abs(dy))<50?null:(Math.abs(dx)>Math.abs(dy)?(dx>0?'right':'left'):(dy>0?'down':'up'));windAnswer(direction);sx=sy=null;};
 gameTimeout(()=>{if(!G||G.windDone)return;G.windDone=true;G.errors++;G.total++;$('#gameFeedback').textContent='Порыв ушёл — попробуй быстрее.';playSfx('error',.28);gameTimeout(windRound,420);},limit);
}
function windAnswer(direction){if(!G||!G.inProgress||G.id!=='wind'||G.windDone)return;G.windDone=true;const ms=performance.now()-G.windAt;if(direction===G.direction.k){G.correct++;pushReaction(ms);$('#gameFeedback').textContent='Точно по ветру!';playSfx('correct',.3);}else{G.errors++;$('#gameFeedback').textContent='Неверный поток. Следи за яркой стрелкой.';playSfx('error',.28);}G.total++;gameTimeout(windRound,420);}
// 4. Schulte table: classic visual search with time and false selection count.
function schulteStart(){G.next=1;G.order=Array.from({length:25},(_,i)=>i+1).sort(()=>Math.random()-.5);G.times=[];G.prev=performance.now();$('#gameIntro').textContent='Найди числа от 1 до 25 по порядку как можно быстрее.';schulteRender();}
function schulteRender(){gameHUD(G.next,25);$('#gameBody').innerHTML=`<div class="game-hud"><span>Найди: ${G.next}</span><span>Ошибки: ${G.errors}</span></div><div class="schulte-grid">${G.order.map(n=>`<button data-num="${n}" class="${n<G.next?'done':''}">${n}</button>`).join('')}</div>`;$$('[data-num]').forEach(b=>b.onclick=()=>{const n=+b.dataset.num;if(n===G.next){G.correct++;pushReaction(performance.now()-G.prev);G.prev=performance.now();b.classList.add('done');G.next++;playSfx('correct',.18);if(G.next>25){G.total=25;finishChallenge();}else{G.total++;$('#gameCounter').textContent=`${G.next-1} / 25`;}}else{G.errors++;playSfx('error',.18);$('#gameFeedback').textContent='Не по порядку — следующий номер подсвечен сверху.';}});}
// 5. Stroop: choose ink colour, not the printed word.
const COLOR_SET=[{name:'КРАСНЫЙ',code:'#f05a72',key:'red'},{name:'СИНИЙ',code:'#57a8f4',key:'blue'},{name:'ЗЕЛЁНЫЙ',code:'#4bd49a',key:'green'},{name:'ЖЁЛТЫЙ',code:'#ffce61',key:'yellow'}];
function stroopRound(){if(G.round>=10)return finishChallenge();G.round++;gameHUD(G.round,10);const word=random(COLOR_SET),ink=random(COLOR_SET.filter(c=>c.key!==word.key));G.ink=ink.key;G.stroopAt=performance.now();G.stroopDone=false;$('#gameIntro').textContent='Назови цвет букв, не читай само слово. Выбери цвет, которым напечатан текст.';$('#gameBody').innerHTML=`<div class="game-hud"><span>Задание ${G.round}/10</span><span>Точность: ${G.correct}/${G.total+1}</span></div><div class="stroop-word" style="color:${ink.code}">${word.name}</div><div class="color-options">${COLOR_SET.map(c=>`<button data-col="${c.key}" aria-label="${c.name}" style="background:${c.code}"></button>`).join('')}</div>`;$$('[data-col]').forEach(b=>b.onclick=()=>{if(G.stroopDone)return;G.stroopDone=true;const ms=performance.now()-G.stroopAt;if(b.dataset.col===G.ink){G.correct++;pushReaction(ms);$('#gameFeedback').textContent='Цвет определён верно.';playSfx('correct',.2);}else{G.errors++;$('#gameFeedback').textContent='Не читай слово — смотри на цвет букв.';playSfx('error',.2);}G.total++;gameTimeout(stroopRound,350);});}
// 6. Signal Guardian: act on moon sigils, withhold on meteor marks.
function gonoRound(){if(G.round>=16)return finishChallenge();G.round++;gameHUD(G.round,16);const target=Math.random()<.52;G.signalTarget=target;G.signalAt=performance.now();G.signalResponded=false;$('#gameIntro').textContent='Коснись лунного знака. Метеор — ложный сигнал, его нужно пропустить.';$('#gameBody').innerHTML=`<div class="game-hud"><span>Сигнал ${G.round}/16</span><span>Ошибки: ${G.errors}</span></div><button id="gonoTap" class="gono-symbol" style="border-color:${target?'#a4f3d0':'#f4a0b3'};box-shadow:0 0 34px ${target?'#5ee4ac88':'#e3487888'}">${target?'☾':'◆'}</button><div class="wind-instruction">${target?'Лунный сигнал — перехвати!':'Метеор — не нажимай!'}</div>`;$('#gonoTap').onclick=()=>{if(G.signalResponded)return;G.signalResponded=true;if(target){G.correct++;pushReaction(performance.now()-G.signalAt);$('#gameFeedback').textContent='Лунный сигнал принят.';playSfx('correct',.2);}else{G.errors++;$('#gameFeedback').textContent='Ложный сигнал — нужно было удержаться.';playSfx('error',.2);}G.total++;};gameTimeout(()=>{if(!G)return;if(target&&!G.signalResponded){G.errors++;G.total++;}else if(!target&&!G.signalResponded){G.correct++;G.total++;}if(G.round>=16)finishChallenge();else gonoRound();},850);}

// Egg-opening overlay and modal controls share the same close behaviour.
function closeActiveGame(){if($('#gameShade').classList.contains('open'))requestCloseGame();}
$$('[data-page]').forEach(b=>b.addEventListener('click',()=>openPage(b.dataset.page)));
$('#startGame').onclick=()=>{openPage('games');playSfx('ui_open',.35);};
$('#avatarBtn').onclick=()=>{const choices=[{src:'assets/ui/01_avatar.png',label:'Аватар игрока'},...PETS.map(p=>({src:petImage(p.id),label:p.name}))];openModal('Выбери аватар',`<p class="muted">Аватар можно менять в любой момент. Он не влияет на характеристики и редкость питомца.</p><div class="avatar-grid">${choices.map(c=>`<button class="avatar-choice ${S.avatar===c.src?'selected':''}" data-avatar="${c.src}"><img src="${c.src}"><b>${c.label}</b></button>`).join('')}</div>`,'ПРОФИЛЬ');};
$('#editName').onclick=()=>openModal('Имя игрока',`<div style="display:flex;gap:10px;align-items:center;flex-wrap:wrap"><input id="nameInput" maxlength="18" value="${escapeHTML(S.playerName)}" style="flex:1;min-width:180px;background:#16092e;color:white;border:1px solid #d1aaee;border-radius:12px;padding:12px;font:inherit"><button id="saveName" class="btn">Сохранить</button></div>`,'ПРОФИЛЬ');
$('#coinButton').onclick=()=>openPage('shop');$('#gemButton').onclick=()=>openPage('shop');$('#fullscreenBtn').onclick=()=>{if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});else document.documentElement.requestFullscreen?.().catch(()=>toast('Полный экран недоступен'));};
$('#chatBubble').onclick=()=>{openModal('Совет питомца',`<div class="game-result"><div style="font-size:48px">💜</div><h3>${S.gamesPlayed?'Отличная работа!':'Начнём с небольшого испытания?'}</h3><p class="muted">${S.gamesPlayed?'После каждой игры смотри на точность, ошибки и время ответа. Развивай навык постепенно.':'Попробуй «Лунный след»: нужно не терять цель среди движущихся кристаллов.'}</p><button class="btn" data-open="games">К играм</button></div>`,'ПОДСКАЗКА');};
function toast(text){const t=$('#toast');t.textContent=text;t.classList.add('show');clearTimeout(toast._timer);toast._timer=setTimeout(()=>t.classList.remove('show'),2400);}

document.addEventListener('click',e=>{const btn=e.target.closest('button');if(btn&&!btn.classList.contains('switch'))playSfx('ui_tap',.18);});
window.addEventListener('keydown',e=>{if(e.key==='Escape'){closeModal();closeActiveGame();}if(G&&G.id==='wind'){const m={ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right'};if(m[e.key])windAnswer(m[e.key]);}});
window.addEventListener('resize',fitStage);document.addEventListener('visibilitychange',()=>{if(document.hidden&&ambience)ambience.pause();else if(!document.hidden){refreshAudio();if($('#modalShade').classList.contains('open') && $('#modalTitle').textContent==='Почта')mailPage();}});
function fitStage(){const s=Math.min(innerWidth/1536,innerHeight/864);$('#stage').style.transform=`translate(-50%,-50%) scale(${s})`;}
function showLoading(){const imgs=['loading_kitsune_1.jpg','loading_kitsune_2.jpg','loading_winter.jpg'];$('#loadingArt').src=ASSET+'loading/'+random(imgs);let n=0;const iv=setInterval(()=>{$('#loadingProgress').style.width=(n+=14)+'%';if(n>=100){clearInterval(iv);$('#loadingScreen').style.opacity='0';setTimeout(()=>$('#loadingScreen').remove(),550);}},110);}
fitStage();renderHome();showLoading();setInterval(()=>{setTimePhase();updateFestivalTimer();},1000);setInterval(()=>{if($('#modalShade').classList.contains('open') && $('#modalTitle').textContent==='Почта')mailPage();},60000);showAudioUnlock();
