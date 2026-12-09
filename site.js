(function(){
var VIEWS=["apps","drivers","printers","backup","organizer","cleaner","eraser","diskfix","device","upgrade","forensic","netreset","license","diagnose","fleet","security","handover","offline","settings"];
var GR=[1,1,1,2,2,2,2,2,3,3,3,4,5,6,6,6,6,6,6];
var CH=[["Browsers","Communication","Remote","Media","Productivity","Development","Utilities","IT & Network","Security","Runtimes","Graphics","Databases","Cloud & DevOps","AI Tools","Backup & Disk","Hardware & Drivers","Games"],
["Scan drivers","Windows Update","Restore point","Driver backup","Driver restore","Hardware scan"],
["Installed printers","Network scan","Add printer"],
["Folder / File / Partition","Copy","Cut (move)","Fast copy","Compressed archive","VSS snapshot"],
["Preview","Categories","Undo"],
["Recommended cleanup","Windows.old","Space recovered","Files in use"],
["Programs found","Leftovers","Overwrite","Recoverable?"],
["Disk hardware","Read test","Surface (read-only)","Repair"],
["Battery","Storage space","Disk health","Event logs","Blue screens","Crashes","Memory usage","Uptime"],
["Memory (RAM)","Storage","Processor (CPU)","Motherboard","Graphics","Windows 11 readiness","Current Windows"],
["Recycle Bin","Key services","System events","Remote sign-ins","Accounts","USB history","Startup programs","Microsoft Defender","Threat detections"],
["Repair","Speed test","Site visits report","Winsock","TCP/IP","DNS","Proxy"],
["Windows","Office","Product key","KMS server"],
["Slow PC","Network","Printer","Disk full","Crashes","Windows Update","General health"],
["Disk space","Security score","Uptime","Last report","CSV export","Daily agent"],
["Security score","Encryption","Firewall","Antivirus","SMBv1","UAC","Safe fixes"],
["Device","Disks","Network","Windows license","Security score","Installed programs"],
["Selected programs","Installers folder","Install script"],
["Change password","Check for updates","Activity log"]];
var reduce=matchMedia("(prefers-reduced-motion:reduce)").matches;
function uiLang(){return document.documentElement.lang==="ar"?"ar":"en"}
function same(e,w){return e.source===w}
/* ---- count-up numbers ---- */
if(!reduce&&window.IntersectionObserver){var io=new IntersectionObserver(function(es){es.forEach(function(e){if(!e.isIntersecting)return;io.unobserve(e.target);var n=+e.target.dataset.n,s=performance.now();(function f(x){var p=Math.min((x-s)/1200,1);e.target.textContent=Math.round(n*(1-Math.pow(1-p,3)));if(p<1)requestAnimationFrame(f)})(s)})});
document.querySelectorAll("[data-n]").forEach(function(e){e.textContent="0";io.observe(e)})}
/* ---- home: live preview of the real interface ---- */
var live=document.querySelector(".live");
if(live){var lf=live.querySelector("iframe"),seq=[["go('apps');applyPreset(0)"],["go('backup')"],["go('device');toolStart('device',{},'end')"],["go('netreset')"],["go('license')"]],k=0,timer=null,ready=false;
function fit(){var sc=live.clientWidth/1280;lf.style.transform="scale("+sc+")";live.style.height=Math.round(800*sc)+"px"}
function step(){if(!ready||document.hidden)return;lf.contentWindow.postMessage({jx:"eval",code:seq[k%seq.length][0]},"*");k++}
fit();addEventListener("resize",fit);var started=false;
addEventListener("message",function(e){if(!same(e,lf.contentWindow))return;var d=e.data||{};if(d.jx==="ready"&&!ready){ready=true;if(!reduce){setTimeout(function(){step()},1200);timer=setInterval(step,6500)}}});
document.addEventListener("jxlang",function(){if(!started){started=true;lf.src="demo/app.html?lang="+uiLang()+"&embed=1#apps";return}if(ready)lf.contentWindow.postMessage({jx:"lang",lang:uiLang()},"*")})}
/* ---- modules page: the real interface, live ---- */
var M=document.getElementById("mx");
if(M){var fr=document.getElementById("jxf"),cur=0,loaded=false;
function fromHash(){var m=location.hash.match(/^#m(\d+)$/);if(m&&m[1]>=1&&m[1]<=19)cur=m[1]-1}
function demoUrl(){return "demo/app.html?lang="+uiLang()+"#"+VIEWS[cur]}
function info(){var T=window.JXT;if(!T)return;var a="",g=0;
 for(var i=0;i<19;i++){a+='<button class="pill'+(i==cur?" on":"")+'" data-i="'+i+'"><span>'+("0"+(i+1)).slice(-2)+"</span>"+T["m"+(i+1)]+"</button>"}
 document.getElementById("pills").innerHTML=a;
 document.getElementById("info").innerHTML='<div><small>'+T["g"+GR[cur]]+"</small><h2>"+T["m"+(cur+1)]+'</h2><p class="lead">'+T["d"+(cur+1)]+'</p><p class="expl">'+T["e"+(cur+1)]+'</p></div><div><h4 class="ch">'+T.ex+'</h4><div class="chips">'+CH[cur].map(function(c){return"<span>"+c+"</span>"}).join("")+"</div></div>";
 document.getElementById("fs").href=demoUrl();
 var on=document.querySelector(".pill.on");if(on&&on.parentNode.scrollTo){var p=on.parentNode;p.scrollTo({left:on.offsetLeft-p.clientWidth/2+on.clientWidth/2,behavior:"smooth"})}}
function boot(){if(loaded)return;loaded=true;fromHash();fr.src=demoUrl();info()}
document.getElementById("pills").addEventListener("click",function(e){var b=e.target.closest(".pill");if(!b)return;cur=+b.dataset.i;history.replaceState(null,"","#m"+(cur+1));info();fr.contentWindow.postMessage({jx:"go",view:VIEWS[cur]},"*")});
document.getElementById("rs").addEventListener("click",function(){fr.src=demoUrl()});
addEventListener("message",function(e){if(!same(e,fr.contentWindow))return;var d=e.data||{};if(d.jx==="view"){var i=VIEWS.indexOf(d.view);if(i>=0&&i!==cur){cur=i;history.replaceState(null,"","#m"+(cur+1));info()}}else if(d.jx==="lang"&&d.lang!==uiLang()){}});
document.addEventListener("jxlang",function(){if(!loaded){boot();return}info();try{fr.contentWindow.postMessage({jx:"lang",lang:uiLang()},"*")}catch(x){}});
addEventListener("hashchange",function(){fromHash();info();fr.contentWindow.postMessage({jx:"go",view:VIEWS[cur]},"*")})}
})();
