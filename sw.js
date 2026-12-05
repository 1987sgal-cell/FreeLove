self.addEventListener('push',event=>{
 let data={};try{data=event.data?.json()||{};}catch{}
 const lang=['sk','cs','hu'].includes(data.lang)?data.lang:'sk';
 const labels={sk:['Máš novú správu','Máš novú vzájomnú zhodu'],cs:['Máš novou zprávu','Máš novou vzájemnou shodu'],hu:['Új üzeneted érkezett','Új kölcsönös kedvelésed van']};
 event.waitUntil(self.registration.showNotification('FreeLove',{body:labels[lang][data.kind==='match'?1:0],tag:data.kind==='match'?'fl-match':'fl-message',data:{kind:data.kind==='match'?'match':'message'}}));
});
self.addEventListener('notificationclick',event=>{
 event.notification.close();
 const url=new URL('./?open='+ (event.notification.data?.kind==='match'?'match':'message'),self.registration.scope).href;
 event.waitUntil((async()=>{const windows=await clients.matchAll({type:'window',includeUncontrolled:true});for(const c of windows){if(c.url.startsWith(self.registration.scope)){await c.navigate(url);return c.focus();}}return clients.openWindow(url);})());
});
