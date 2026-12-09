self.addEventListener('push',event=>{
 let data={};try{data=event.data?.json()||{};}catch{}
 const lang=['sk','cs','hu'].includes(data.lang)?data.lang:'sk';
 const kind=['match','like','recommendation'].includes(data.kind)?data.kind:'message';
 const labels={sk:['Máš novú správu','Máš novú vzájomnú zhodu','Niekto ti poslal srdiečko!','Pribudli nové profily, ktoré by ťa mohli zaujať!'],cs:['Máš novou zprávu','Máš novou vzájemnou shodu','Někdo ti poslal srdíčko!','Přibyly nové profily, které by tě mohly zaujmout!'],hu:['Új üzeneted érkezett','Új kölcsönös kedvelésed van','Valaki kedvel téged!','Új profilok érkeztek, amelyek érdekelhetnek!']};
 event.waitUntil(self.registration.showNotification('FreeLove',{body:labels[lang][kind==='recommendation'?3:kind==='like'?2:kind==='match'?1:0],tag:'fl-'+kind+(['message','match','like'].includes(kind)&&data.sender?'-'+data.sender:''),data:{kind,sender:data.sender,recipient:data.recipient}}));
});
self.addEventListener('notificationclick',event=>{
 event.notification.close();
 const target=new URL('./?open='+ (['match','like','recommendation'].includes(event.notification.data?.kind)?event.notification.data.kind:'message'),self.registration.scope);const d=event.notification.data||{};if(['message','match','like'].includes(d.kind)&&d.sender&&d.recipient){target.searchParams.set('sender',d.sender);target.searchParams.set('recipient',d.recipient);}const url=target.href;
 event.waitUntil((async()=>{const windows=await clients.matchAll({type:'window',includeUncontrolled:true});for(const c of windows){if(c.url.startsWith(self.registration.scope)){try{if(d.sender&&d.recipient&&['like','match'].includes(d.kind)){await c.focus();c.postMessage({type:'fl-notification-open',kind:d.kind,sender:d.sender,recipient:d.recipient});return;}const next=await c.navigate(url);if(next)return await next.focus();}catch{}try{await c.focus();c.postMessage({type:'fl-notification-open',kind:event.notification.data?.kind||'message',sender:d.sender,recipient:d.recipient});return;}catch{}}}return clients.openWindow(url);})());
});

const FL_CACHE='freelove-static-v3';
self.addEventListener('install',event=>{
 event.waitUntil((async()=>{const cache=await caches.open(FL_CACHE);await cache.add(new Request(new URL('manifest.json',self.registration.scope),{cache:'reload'}));await self.skipWaiting();})());
});
self.addEventListener('activate',event=>{
 event.waitUntil((async()=>{for(const key of await caches.keys()){if(key.startsWith('freelove-static-')&&key!==FL_CACHE)await caches.delete(key);}await clients.claim();})());
});
self.addEventListener('fetch',event=>{
 const req=event.request;
 const icon=new URL('icon.svg',self.registration.scope).href;
 const manifest=new URL('manifest.json',self.registration.scope).href;
 if(req.method==='GET'&&req.mode==='navigate'&&req.url.startsWith(self.registration.scope)){event.respondWith((async()=>{try{return await fetch(req,{cache:'no-store'});}catch{return new Response('<!doctype html><html lang="sk"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>FreeLove</title><body style="font:18px system-ui;padding:24px"><h1>FreeLove</h1><p id="offline-title">Bez internetu</p><p id="offline-help">Skontrolujte pripojenie.</p><button id="offline-retry" onclick="location.reload()">Skúsiť znova</button><script>let l=(navigator.language||"sk").slice(0,2);try{l=localStorage.getItem("fl-language-explicit")||l}catch{}const t={sk:["Bez internetu","Skontrolujte pripojenie.","Skúsiť znova"],cs:["Bez internetu","Zkontrolujte připojení.","Zkusit znovu"],hu:["Nincs internetkapcsolat","Ellenőrizze a kapcsolatot.","Újra"]};if(!t[l])l="sk";document.documentElement.lang=l;["offline-title","offline-help","offline-retry"].forEach((id,i)=>document.getElementById(id).textContent=t[l][i]);</script></body></html>',{status:503,headers:{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-store'}});}})());return;}
 if(req.method!=='GET'||![icon,manifest].includes(req.url))return;
 if(req.url===icon){event.respondWith((async()=>{const cache=await caches.open(FL_CACHE);const saved=await cache.match(req);if(saved)return saved;const response=await fetch(req);if(response.ok)await cache.put(req,response.clone());return response;})());return;}
 event.respondWith((async()=>{const cache=await caches.open(FL_CACHE);try{const response=await fetch(req);if(response.ok)await cache.put(req,response.clone());return response;}catch(error){const saved=await cache.match(req);if(saved)return saved;throw error;}})());
});
