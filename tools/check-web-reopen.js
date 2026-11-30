// Reopen a browser profile created by check-web.js to verify persisted data.
const {spawn} = require('child_process');
const fs = require('fs');
const path = require('path');
const browserPath = process.argv[2], profile = process.argv[3];
if (!browserPath || !profile) { console.error('Informe o navegador e o perfil de teste.'); process.exit(1); }
const browser=spawn(browserPath,['--headless=new','--no-first-run','--disable-extensions','--use-angle=swiftshader','--enable-unsafe-swiftshader','--remote-debugging-port=9229','--user-data-dir='+path.resolve(profile),'about:blank'],{windowsHide:true,stdio:'ignore'});
const pause=ms=>new Promise(resolve=>setTimeout(resolve,ms));
(async()=>{
  let targets;
  for(let i=0;i<50;i++){try{targets=await(await fetch('http://127.0.0.1:9229/json')).json();break;}catch{await pause(200);}}
  if(!targets) throw Error('Navegador indisponível');
  const ws=new WebSocket(targets.find(t=>t.type==='page').webSocketDebuggerUrl);
  await new Promise((resolve,reject)=>{ws.onopen=resolve;ws.onerror=reject;});
  let id=0; const pending=new Map(), errors=[];
  ws.onmessage=event=>{const m=JSON.parse(event.data);if(m.id&&pending.has(m.id)){const p=pending.get(m.id);pending.delete(m.id);m.error?p.reject(Error(m.error.message)):p.resolve(m.result);} if(m.method==='Runtime.exceptionThrown')errors.push(m.params.exceptionDetails.text);if(m.method==='Log.entryAdded'&&m.params.entry.level==='error')errors.push(m.params.entry.text);};
  const call=(method,params={})=>new Promise((resolve,reject)=>{const key=++id;pending.set(key,{resolve,reject});ws.send(JSON.stringify({id:key,method,params}));});
  await call('Runtime.enable');await call('Log.enable');await call('Page.enable');
  await call('Emulation.setDeviceMetricsOverride',{width:720,height:1280,deviceScaleFactor:1,mobile:false});
  await call('Page.navigate',{url:'http://127.0.0.1:8080/'});await pause(12000);
  if(process.argv.includes('--apply-update')){
    await call('Runtime.evaluate',{expression:`navigator.serviceWorker.getRegistration().then(r=>r.update())`,awaitPromise:true,returnByValue:true});
    let ready=false;
    for(let i=0;i<30;i++){
      const waiting=await call('Runtime.evaluate',{expression:`navigator.serviceWorker.getRegistration().then(r=>({waiting:!!r.waiting,installing:r.installing&&r.installing.state}))`,awaitPromise:true,returnByValue:true});
      if(waiting.result.value.waiting){ready=true;break;}
      await pause(1000);
    }
    if(!ready)throw Error('A nova versão do service worker não ficou disponível');
    await call('Runtime.evaluate',{expression:`navigator.serviceWorker.getRegistration().then(r=>r.waiting.postMessage('update'))`,awaitPromise:true,returnByValue:true});
    await pause(12000);
    console.log('Atualização do service worker aplicada.');
  }
  if(process.argv.includes('--offline')){
    await call('Network.enable');
    await call('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0});
    await call('Page.reload');
    await pause(12000);
    console.log('Página recarregada sem rede.');
    const offlineShot=await call('Page.captureScreenshot',{format:'png'});
    fs.writeFileSync(path.resolve(__dirname,'..','builds','web-offline.png'),Buffer.from(offlineShot.data,'base64'));
    const location=await call('Runtime.evaluate',{expression:'location.href',returnByValue:true});
    console.log('URL offline:',location.result.value);
  }
  const keys=await call('Runtime.evaluate',{expression:`new Promise((resolve,reject)=>{const r=indexedDB.open('/userfs');r.onerror=()=>reject(r.error);r.onsuccess=()=>{const d=r.result;const q=d.transaction('FILE_DATA').objectStore('FILE_DATA').getAllKeys();q.onsuccess=()=>{resolve(q.result);d.close()};q.onerror=()=>reject(q.error)}})`,awaitPromise:true,returnByValue:true});
  const files=keys.result.value.filter(x=>String(x).includes('/Altaris/altaris_'));
  if(!files.some(x=>x.endsWith('/altaris_library.json'))||!files.some(x=>x.includes('altaris_slot_')&&x.endsWith('.json'))) throw Error('Biblioteca ou campanha ausentes após reabertura');
  for(const type of ['mousePressed','mouseReleased'])await call('Input.dispatchMouseEvent',{type,x:360,y:560,button:'left',clickCount:1});
  await pause(1000);
  for(const type of ['mousePressed','mouseReleased'])await call('Input.dispatchMouseEvent',{type,x:360,y:264,button:'left',clickCount:1});
  await pause(2000);
  const shot=await call('Page.captureScreenshot',{format:'png'});
  fs.writeFileSync(path.resolve(__dirname,'..','builds','web-reopened-campaign.png'),Buffer.from(shot.data,'base64'));
  const unexpected=process.argv.includes('--offline') ? errors.filter(e=>!e.includes('net::ERR_INTERNET_DISCONNECTED')) : errors;
  console.log(JSON.stringify({files,errors,unexpected,screenshot:'builds/web-reopened-campaign.png'},null,2));
  ws.close();browser.kill();if(unexpected.length)process.exitCode=1;
})().catch(e=>{console.error(e.message);browser.kill();process.exitCode=1;});
