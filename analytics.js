// Anonymous, first-party gameplay counts only. No input, saves or URL parameters.
(() => {
  'use strict';
  const hostname = 'play.hwj123hwj.asia';
  const website = '5b9e02ac-5bff-431b-b19c-5db4c0ea9178';
  function excluded() {
    try {
      return (document.cookie || '').split(';').some(part => part.trim() === '__Secure-hwj_stats_off=1');
    } catch { return true; }
  }
  if (location.hostname !== hostname || excluded() || navigator.doNotTrack === '1' || navigator.globalPrivacyControl) return;
  const games = ['firefly', 'bakery', 'deepfront'];
  const section = location.pathname.split('/')[1];
  const game = games.includes(section) ? section : '';
  const url = game ? '/' + game + '/' : section === 'download' ? '/download/' : '/';
  let referrer = '';
  try { referrer = new URL(document.referrer).origin; } catch {}
  const source = new URLSearchParams(location.search).get('utm_source')?.toLowerCase();
  const channel = {x:'x', twitter:'x', xhs:'xiaohongshu', xiaohongshu:'xiaohongshu', blog:'blog'};
  const utm = Object.hasOwn(channel, source) ? '?utm_source=' + channel[source] : '';
  let disabled = false;
  async function send(name, data) {
    if (excluded()) disabled = true; // A setting changed in a different tab.
    if (disabled) return;
    try {
      const payload = {website, hostname, url:url + utm, title:document.title, referrer, language:navigator.language};
      if (name) Object.assign(payload, {name, data:{...(game && {game}), ...data}});
      const response = await fetch('https://stats.hwj123hwj.asia/api/send', {
        method:'POST', keepalive:true, credentials:'omit', referrerPolicy:'no-referrer',
        headers:{'Content-Type':'application/json','x-umami-website-id':website,'x-umami-hostname':hostname},
        body:JSON.stringify({type:'event', payload})
      });
      if (response.ok && (await response.json()).disabled) disabled = true;
    } catch { /* Metrics must never delay or interrupt play. */ }
  }
  send();
  // A day number, never a visitor ID. Count the first return on a later day.
  try {
    const today = Math.floor(Date.now()/86400000);
    const last = Number(localStorage.getItem('arcade-last-day'));
    if (last > 0 && last < today) send('game-return');
    if (today !== last) localStorage.setItem('arcade-last-day', String(today));
  } catch {}
  document.addEventListener('click', e => {
    const link = e.target.closest('a[href]');
    if (!link) return;
    const target = link.pathname.split('/')[1];
    if (link.origin === location.origin) {
      if (games.includes(target)) send('game-click', {game:target, from:section || 'home'});
      if (target === 'download') send('download-open');
    } else if (link.matches('a.file[download]')) {
      const file = /^(CloudBakery|Deepfront)-(macOS-universal|Windows-x64)\.zip$/.exec(link.download);
      if (file) send('download-click', {game:file[1] === 'CloudBakery' ? 'bakery' : 'deepfront', platform:file[2]});
    }
  }, true);
  if (!game) return;

  let loaded = false, played = false, active = false, paused = false;
  let since = null, total = 0, checkpoint = 0;
  function update() {
    const now = performance.now();
    if (since !== null) total += now - since;
    since = active && !paused && !document.hidden ? now : null;
  }
  function saveTime() {
    update();
    const elapsed = Math.floor(total/1000);
    if (elapsed > checkpoint) {
      send('game-time', {seconds:elapsed-checkpoint});
      checkpoint = elapsed;
    }
  }
  function end(result) {
    if (!active) return;
    active = false;
    saveTime();
    send('game-end', {result, seconds:Math.floor(total/1000)});
  }
  addEventListener('visibilitychange', () => document.hidden ? saveTime() : update());
  addEventListener('pagehide', e => e.persisted ? saveTime() : end('exit'));
  addEventListener('pageshow', update);
  function load(result) {
    if (loaded) return;
    loaded = true;
    send(result === 'ready' ? 'game-ready' : 'game-load-failed',
         {status:result, seconds:Math.round(performance.now()/1000)});
  }
  window.arcadeStats = {
    load,
    signalGame(action) {
      switch (action) {
        case 'start':
          end('restart');
          active = true;
          paused = false;
          total = checkpoint = 0;
          update();
          if (played) send('game-retry');
          send('game-start', {repeat:played});
          played = true;
          break;
        case 'pause': case 'resume': paused = action === 'pause'; update(); break;
        case 'win': case 'lose': case 'exit': end(action); break;
      }
    }
  };
})();
