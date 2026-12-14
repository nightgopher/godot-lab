'use strict';
// Godot expects this interface even when privacy settings or a blocker skip analytics.
window.arcadeStats ??= {load() {}, signalGame() {}};
const el = id => document.getElementById(id);
const canvas=el('canvas'), screenBox=el('screen'), pad=el('pad'), stick=el('stick');
const cfg=JSON.parse(el('config').textContent);
const touch=matchMedia('(pointer:coarse)').matches || (navigator.maxTouchPoints>0 && !matchMedia('(hover:hover)').matches);
document.body.classList.toggle('touch',touch);
el('loading').style.setProperty('--poster','url("'+new URL('cover.png',location.href)+'")');
let lockBlocked=false;
let current='', stickID=null, dragID=null, drag=null;
const controls = window.webPad = {
  touch, tap:'', lost:false, turn:0, lean:0, x:0,y:0, fire:false, use:false, draw:false,
  get locked(){return document.pointerLockElement===canvas},
  set mode(value) {
    if(value===current) return;
    current=value;
    resetControls();
    pad.dataset.mode=value;
    if(!value && document.pointerLockElement===canvas)document.exitPointerLock();
    el('lock').hidden = value!=='expedition'||this.touch||!!document.pointerLockElement||lockBlocked;
  },
  get mode(){return current}
};
function resetControls(){
  Object.assign(controls,{tap:'',lost:false,turn:0,lean:0,x:0,y:0,fire:false,use:false,draw:false});
  stickID=dragID=null;
  stick.firstChild.style.transform='none';
}
window.addEventListener('blur',resetControls);
canvas.addEventListener('contextmenu',e=>e.preventDefault());
pad.addEventListener('contextmenu',e=>e.preventDefault());
function moveStick(e){
  const r=stick.getBoundingClientRect();
  let x=(e.clientX-r.left-r.width/2)/(r.width*.34),y=(e.clientY-r.top-r.height/2)/(r.height*.34);
  const d=Math.max(1,Math.hypot(x,y));
  controls.x=x/d;controls.y=y/d;
  stick.firstChild.style.transform='translate('+controls.x*76+'%,'+controls.y*76+'%)';
}
pad.addEventListener('pointerdown', e=>{
  e.preventDefault();
  const b=e.target.closest('button,#stick,#look');
  if(!b)return;
  b.setPointerCapture(e.pointerId);
  if(b.id==='stick'){stickID=e.pointerId;moveStick(e)}
  else if(b.id==='look'){dragID=e.pointerId;drag=[e.clientX,e.clientY]}
  else if(b.dataset.hold) controls[b.dataset.hold]=true;
  else if(b.dataset.tap) controls.tap=b.dataset.tap;
});
pad.addEventListener('pointermove',e=>{
  if(e.pointerId===stickID)moveStick(e);
  if(e.pointerId===dragID){
    const rate=canvas.width/canvas.getBoundingClientRect().width;
    controls.turn+=(e.clientX-drag[0])*rate;controls.lean+=(e.clientY-drag[1])*rate;
    drag=[e.clientX,e.clientY];
  }
});
for(const type of ['pointerup','pointercancel','lostpointercapture']){
  pad.addEventListener(type,e=>{
    if(e.pointerId===stickID){
      stickID=null;controls.x=controls.y=0;stick.firstChild.style.transform='none';
    }
    if(e.pointerId===dragID)dragID=null;
    if(e.target.dataset.hold)controls[e.target.dataset.hold]=false;
  });
}
function unlockHint(){
  lockBlocked=true;
  el('lock').hidden=true;
}
canvas.addEventListener('mousedown',event=>{
  if(controls.mode!=='expedition'||controls.touch||lockBlocked||document.pointerLockElement)return;
  if(!canvas.requestPointerLock){unlockHint();return}
  try{canvas.requestPointerLock()?.catch(unlockHint)}catch{unlockHint()}
},true);
document.addEventListener('pointerlockerror',unlockHint);
document.addEventListener('pointerlockchange',()=>{
  el('lock').hidden=true;
  if(!document.pointerLockElement && controls.mode==='expedition' && !touch)controls.lost=true;
});
function fullState(){
  const on=!!document.fullscreenElement||screenBox.classList.contains('expanded');
  el('exitFull').hidden=!on || (!touch && document.fullscreenEnabled);
  canvas.focus({preventScroll:true});
}
async function toggleSize(){
  if(document.fullscreenElement)await document.exitFullscreen();
  else if(screenBox.classList.contains('expanded'))screenBox.classList.remove('expanded');
  else if(screenBox.requestFullscreen && document.fullscreenEnabled){
    try{await screenBox.requestFullscreen()}catch{screenBox.classList.add('expanded')}
  }else screenBox.classList.add('expanded');
  fullState();
}
el('full').onclick=el('exitFull').onclick=toggleSize;
document.addEventListener('fullscreenchange',fullState);
window.addEventListener('keydown',e=>{
 if(e.key==='Escape'&&screenBox.classList.contains('expanded'))toggleSize();
});
async function run(){
  const missing=Engine.getMissingFeatures({threads:false});
  if(missing.length || !window.DecompressionStream)throw Error('此浏览器不支持游戏所需功能，请用新版 Chrome、Edge 或 Safari 打开。');
  let last=0;
  const game = new Engine(cfg);
  await game.startGame({
    canvas,
    onProgress:(n,d)=>{
      const v=d?Math.min(100,Math.round(n/d*100)):0;
      last=Math.max(last,v);
      el('bar').style.width=Math.max(5,last)+'%';
      el('status').textContent=last===100?'正在唤醒游戏…':'正在载入游戏　'+last+'%';
    },
    onPrintError:message=>{console.error(message);if(/ERROR:|SCRIPT ERROR|Failed to load/i.test(message))canvas.dataset.error=message.slice(0,300)}
  });
  canvas.focus({preventScroll:true});
  requestAnimationFrame(()=>requestAnimationFrame(()=>{el('loading').hidden=true;canvas.dataset.ready='yes';window.arcadeStats?.load('ready')}));
}
run().catch(err=>{
  window.arcadeStats?.load(err.message?.startsWith('此浏览') ? 'unsupported' : 'startup');
  console.error(err);el('retry').hidden=false;
  el('status').textContent=err.message?.startsWith("此浏览")?err.message:"加载中断，请刷新重试，或用电脑浏览器打开。";
});
