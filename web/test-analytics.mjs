// node web/test-analytics.mjs [path to an exported gh-pages site]
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { runInNewContext } from 'node:vm';
const source = process.argv[2] ? readFileSync(process.argv[2]+'/analytics.js','utf8')
  : execFileSync('git',['show','origin/gh-pages:analytics.js'],{ encoding:'utf8' });
const hostname = 'play.hwj123hwj.asia';
function simulate(pathname, prefs={}) {
  const events=[], listeners={};
  let clock=0;
  const addEventListener=(key,fn)=>listeners[key]=fn;
  const env={
    window:{}, URL, URLSearchParams, document:{hidden:false,addEventListener,title:'Test',referrer:'https://x.com/private?token=test'},
    location:{hostname,pathname,origin:'https://'+hostname,search:'?token=test&utm_source=xhs'},
    navigator:prefs, addEventListener, performance:{now:()=>clock},localStorage:{getItem:()=>1,setItem(){}},
    fetch:async (url,options)=>{
      events.push(JSON.parse(options.body).payload);
      throw new Error('offline');
    }
  };
  runInNewContext(source,env);
  return {events,listeners,stats:env.window.arcadeStats,env,advance:ms=>clock+=ms};
}
const {events,stats,listeners,advance,env}=simulate('/firefly/');
stats.load('ready'); stats.load('startup');
stats.signalGame('start');
advance(3000); stats.signalGame('pause'); advance(6000); stats.signalGame('resume');
advance(1000); env.document.hidden=true; listeners.visibilitychange(); advance(20000);
env.document.hidden=false; listeners.visibilitychange(); advance(2000);
stats.signalGame('win'); stats.signalGame('lose'); stats.signalGame('start');
advance(1000); stats.signalGame('lose'); listeners.pagehide({persisted:false});
assert.deepEqual(events.map(v=>v.name),[undefined,'game-return','game-ready','game-start','game-time','game-time','game-end','game-retry','game-start','game-time','game-end']);
assert.deepEqual(events.filter(v=>v.name==='game-end').map(v=>[v.data.result,v.data.seconds]),[['win',6],['lose',1]]);
assert.ok(events.every(v=>v.referrer==='https://x.com' && v.url==='/firefly/?utm_source=xiaohongshu'));
const failed=simulate('/deepfront/'); failed.stats.load('unsupported');
assert.equal(failed.events.at(-1).name,'game-load-failed');
for (const pref of [{globalPrivacyControl:true},{doNotTrack:'1'}]) assert.equal(simulate('/',pref).events.length,0);
const hub=simulate('/');
for(const [pathname,download] of [['/bakery/'],['/download/'],['/releases','Deepfront-macOS-universal.zip']]){
  hub.listeners.click({target:{closest:()=>({pathname,download,origin:download?'https://github.com':hub.env.location.origin,matches:()=>!!download})}});
}
assert.deepEqual(hub.events.slice(-3).map(v=>v.name),['game-click','download-open','download-click']);
assert.equal(hub.events.at(-1).data.platform,'macOS-universal');
console.log('OK: ready/failure, timing, pause, background, results, retry, return, clicks, privacy, offline');
