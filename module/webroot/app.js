(function(){
  const $=id=>document.getElementById(id);
  const ctl="/data/adb/honk-android/scripts/honk-ctl";
  const hasKSU=!!(window.ksu&&typeof window.ksu.exec==="function");
  function quote(s){return "'"+String(s).replace(/'/g,"'\\''")+"'";}
  async function exec(command){
    if(!hasKSU){
      $("status").textContent="未检测到 KernelSU WebUI 执行接口，请从 KernelSU 模块页面打开此页面。";
      return null;
    }
    try{return await window.ksu.exec(command);}
    catch(e){$("status").textContent="命令执行失败："+String(e);return null;}
  }
  function valueOf(result){return typeof result==="string"?result:JSON.stringify(result,null,2);}
  function applyStatus(value){
    $("status").textContent=value;
    const running=/running:\s+yes/i.test(value);
    $("state").textContent=running?"Honk 正在运行":"状态已读取";
    $("dot").className="dot "+(running?"ok":"");
    $("updated").textContent=new Date().toLocaleTimeString();
    const ipv6=/IPv6 proxy:\s+enabled/i.test(value);
    const cellular=/cellular-only:\s+enabled/i.test(value);
    $("ipv6-proxy").checked=ipv6;
    $("cellular-only").checked=cellular;
    $("ipv6-state").textContent=ipv6?"已启用":"IPv6 直连";
    $("cellular-state").textContent=cellular?"仅移动数据":"跟随默认网络";
  }
  async function refresh(){
    const result=await exec(quote(ctl)+" status");
    if(result!==null)applyStatus(valueOf(result));
  }
  async function run(command){
    const result=await exec(quote(ctl)+" "+command);
    if(result!==null)applyStatus(valueOf(result));
    await refresh();
  }
  document.querySelectorAll("[data-command]").forEach(button=>button.addEventListener("click",async()=>{
    button.disabled=true;
    try{await run(button.dataset.command);}
    finally{button.disabled=false;}
  }));
  async function setSwitch(name,checked,input,state){
    input.disabled=true;
    try{
      const result=await exec(quote(ctl)+" config set "+name+" "+(checked?"1":"0"));
      if(result!==null){state.textContent=checked?"已启用":"已关闭";await refresh();}
    }finally{input.disabled=false;}
  }
  $("ipv6-proxy").addEventListener("change",e=>setSwitch("ipv6_proxy",e.target.checked,e.target,$("ipv6-state")));
  $("cellular-only").addEventListener("change",e=>setSwitch("cellular_only",e.target.checked,e.target,$("cellular-state")));
  $("refresh").addEventListener("click",refresh);
  $("logs").addEventListener("click",async()=>{
    const result=await exec(quote(ctl)+" log 80");
    if(result!==null)$("log").textContent=valueOf(result);
  });
  refresh();
})();