let installPrompt;
let installedThisSession=false;
window.addEventListener(
  'beforeinstallprompt',
  e=>{
    e.preventDefault();
    installPrompt=e;
  }
);
window.addEventListener(
  'appinstalled',
  ()=>{
    installPrompt=null;
    installedThisSession=true;
  }
);
const installed=()=>matchMedia('(display-mode: standalone)').matches||navigator.standalone===true;
window.infernosInstall=async()=>{
  if(installed()||installedThisSession)return 'Infernos is already installed.';
  if(installPrompt){
    const p=installPrompt;
    installPrompt=null;
    await p.prompt();
    const result=await p.userChoice;
    if(result.outcome==='accepted')installedThisSession=true;
    return result.outcome==='accepted'?'Installation accepted.':'Installation cancelled.';
  }
  return /iPad|iPhone|iPod/.test(navigator.userAgent)||navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1?'In Safari, tap Share → Add to Home Screen → Add.':'Open in normal Chrome or Edge, then menu → Install app / Add to Home screen. If absent, check manifest and browser support.';
};
const registration='serviceWorker' in navigator?navigator.serviceWorker.register(
  '/sw.js',
  {scope:'/'}
).catch(
  e=>{
    console.warn('Infernos worker registration',e);
    return null;
  }
):Promise.resolve(null);
function decodeKey(key){
  const s=key.replace(/-/g,'+').replace(/_/g,'/');
  return Uint8Array.from(atob(s+'='.repeat((4-s.length%4)%4)),x=>x.charCodeAt(0));
}
async function request(url,body){
  const r=await fetch(
    url,
    {method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)}
  );
  if(!r.ok)throw Error('Notification server HTTP '+r.status);
}
window.infernosNotifications=async(base,enable)=>{
  try{
    if(!('Notification' in window)||!('PushManager' in window)||!('serviceWorker' in navigator))return 'Web push not supported here. On iPhone, install using Safari first (iOS 16.4+).';
    // Ask while the click still has user activation (important for iOS).
    const permission=enable?await Notification.requestPermission():Notification.permission;
    if(enable&&permission!=='granted')return 'Notifications not allowed. Check your browser settings.';
    const registered=await registration;
    if(!registered)return 'Service worker unavailable. Reload online.';
    const reg=await Promise.race(
      [
        navigator.serviceWorker.ready,
        new Promise((_,reject)=>setTimeout(()=>reject(Error('Service worker not ready')),15000))
      ]
    );
    let sub=await reg.pushManager.getSubscription();
    if(!enable){
      if(sub){
        await request(base+'/api/push/unsubscribe',{endpoint:sub.endpoint});
        await sub.unsubscribe();
      }
      return 'Notifications disabled.';
    }
    const response=await fetch(base+'/api/push/key');
    if(!response.ok)throw Error('Notification server HTTP '+response.status);
    const {publicKey}=await response.json();
    if(!publicKey)return 'Admin has not configured notifications yet.';
    if(!sub)sub=await reg.pushManager.subscribe(
      {userVisibleOnly:true,applicationServerKey:decodeKey(publicKey)}
    );
    await request(base+'/api/push/subscribe',sub.toJSON());
    return 'Notifications enabled.';
  }catch(e){
    return 'Notifications: '+e.message;
  }
};
window.infernosStatus=async()=>{
  const ios=/iPad|iPhone|iPod/.test(navigator.userAgent)||(
    navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1
  );
  let alerts='unsupported';
  if('Notification' in window && 'PushManager' in window && 'serviceWorker' in navigator){
    alerts=Notification.permission==='denied'?'blocked':'off';
    try{
      const reg=await navigator.serviceWorker.getRegistration('/');
      if(reg && await reg.pushManager.getSubscription())alerts=Notification.permission==='granted'?'on':alerts;
    }catch(e){
      console.warn(e);
    }
  }
  return JSON.stringify(
    {installed:installed()||installedThisSession,canInstall:!!installPrompt,ios,alerts}
  );
};
