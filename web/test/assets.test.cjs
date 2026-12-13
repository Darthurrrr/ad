'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const root=path.resolve(__dirname,'..');

test('local HTML, pet, egg, UI and audio assets exist',()=>{
  const html=fs.readFileSync(path.join(root,'index.html'),'utf8');
  const app=fs.readFileSync(path.join(root,'app.js'),'utf8');
  const paths=new Set([...html.matchAll(/(?:src|href)="(assets\/[^"#?]+|style\.css|app\.js)"/g)].map(m=>m[1]));
  for(const match of app.matchAll(/'(\w+_form\d+\.png)'/g)) paths.add('assets/pets/'+match[1]);
  for(const skin of ['silver','blue','purple','gold','red']) for(let i=1;i<=3;i++) paths.add(`assets/pets/egg_${skin}_stage${i}.png`);
  for(const match of app.matchAll(/(?:playSfx|audioFile)\('([a-z_]+)'/g)) paths.add(`assets/audio/${match[1]}.wav`);
  for(let i=0;i<=4;i++) paths.add(`assets/audio/egg_tap_tier${i}.wav`);
  for(const file of ['nova_happy.png']) paths.add('assets/ui/nova/'+file);
  for(const file of paths) assert.ok(fs.existsSync(path.join(root,file)),`Missing ${file}`);
});
