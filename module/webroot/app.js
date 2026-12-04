(function(){
  const $=id=>document.getElementById(id);
  const ctl="/data/adb/modules/honk-android/scripts/honk-ctl";
  const hasKSU=!!(window.ksu&&typeof window.ksu.exec==="function");
  function exec(command){
    if(!hasKSU){$("status").textContent="当前页面未检测到 KernelSU WebUI 执行接口。请从 KernelSU 模块页面打开此 WebUI。";return Promise.resolve(null);}
    return Promise.resolve(window.ksu.exec(command));
  }
  function quote(s){return "'"+String(s).replace(/'/g,"'\\''")+"'";}
  async function refresh(){
    const result=await exec(quote(ctl)+" status");
    if(result!==null){const value=typeof result==="string"?result:JSON.stringify(result,null,2);$("status").textContent=value;$("state").textContent=/Honk: running/.test(value)?"Honk 正在运行":"状态已读取";$("dot").className="dot "+(/Honk: running/.test(value)?"ok":"");$("updated").textContent=new Date().toLocaleTimeString();}
  }
  document.querySelectorAll("[data-command]").forEach(button=>button.addEventListener("click",async()=>{
    const cmd=button.dataset.command;button.disabled=true;
    try{const result=await exec(quote(ctl)+" "+cmd);if(result!==null){$("status").textContent=typeof result==="string"?result:JSON.stringify(result,null,2);}await refresh();}
    finally{button.disabled=false;}
  }));
  $("refresh").addEventListener("click",refresh);
  $("logs").addEventListener("click",async()=>{const result=await exec(quote(ctl)+" log 80");if(result!==null)$("log").textContent=typeof result==="string"?result:JSON.stringify(result,null,2);});
  refresh();
})();