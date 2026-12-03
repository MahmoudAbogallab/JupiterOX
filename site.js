(function(){
var MN=["Applications","Drivers","Printers","Backup","File organizer","System cleaner","Force delete & wipe","Disk repair","Device health","Upgrade readiness","Forensic audit","Network reset","Licensing"];
var CH=[["Browsers","Communication","Remote","Media","Productivity","Development","Graphics","Games","Runtimes","Security","Utilities","IT / Network tools"],["Scan","Windows Update","Backup","Restore","Rescan","Tools"],["Found","Installed","Ports"],["Source","Destination","Method","Options","Summary","7-Zip"],["Folder","History"],["Background job","Report"],["Targets","Options","Remaining"],["Scan","Surface (read-only)","Repair"],["Battery","Disk space","Disk health","Events","System"],["Background job","Report"],["Recent files","Recycle bin","Health","Events","Logons","Users","USB","Installs & startup","Defender"],["Repair","Speed test","Site visits report"],["Windows","Office"]];
var HERO=[0,1,2,3,8,11,12],GR=[1,1,1,2,2,2,2,2,3,3,3,4,5];
function mock(i){var r=CH[i].slice(0,6).map(function(c,j){var d=j*.45;return'<div class="mr"><span>'+c+'</span><div class="pb"><i style="animation-delay:'+d+'s"></i></div><em style="animation-delay:'+(d+1.1)+'s">OK</em></div>'}).join("");return"<h4>"+MN[i]+"</h4>"+r}
var d=document.getElementById("demo");
if(d){var sd=d.querySelector(".side"),mn=d.querySelector(".main"),k=0,t;
sd.innerHTML=HERO.map(function(i,j){return'<button data-k="'+j+'">'+MN[i]+"</button>"}).join("");
var show=function(j){k=j;[].forEach.call(sd.children,function(c,x){c.className=x==j?"on":""});mn.innerHTML=mock(HERO[j])};
var run=function(){clearInterval(t);t=setInterval(function(){show((k+1)%HERO.length)},4800)};
sd.addEventListener("click",function(e){var j=e.target.dataset.k;if(j!=null){clearInterval(t);show(+j)}});
show(0);if(!matchMedia("(prefers-reduced-motion:reduce)").matches){run();d.addEventListener("mouseenter",function(){clearInterval(t)});d.addEventListener("mouseleave",run)}}
if(!matchMedia("(prefers-reduced-motion:reduce)").matches&&window.IntersectionObserver){var io=new IntersectionObserver(function(es){es.forEach(function(e){if(!e.isIntersecting)return;io.unobserve(e.target);var n=+e.target.dataset.n,s=performance.now();(function f(x){var p=Math.min((x-s)/1200,1);e.target.textContent=Math.round(n*(1-Math.pow(1-p,3)));if(p<1)requestAnimationFrame(f)})(s)})});
document.querySelectorAll("[data-n]").forEach(function(e){e.textContent="0";io.observe(e)})}
var M=document.getElementById("mx"),cur=0;
function fromHash(){var m=location.hash.match(/^#m(\d+)$/);if(m&&m[1]>=1&&m[1]<=13)cur=m[1]-1}
function render(){var T=window.JXT;if(!M||!T)return;var a="",g=0;
for(var i=0;i<13;i++){if(GR[i]!=g){g=GR[i];a+='<h3 class="gh">'+T["g"+g]+"</h3>"}a+='<button class="mb'+(i==cur?" on":"")+'" data-i="'+i+'">'+T["m"+(i+1)]+"</button>"}
M.querySelector("aside").innerHTML=a;
M.querySelector(".detail").innerHTML="<small>"+T["g"+GR[cur]]+"</small><h2>"+T["m"+(cur+1)]+'</h2><p class="lead">'+T["d"+(cur+1)]+'</p><h4 class="ch">'+T.ex+'</h4><div class="chips">'+CH[cur].map(function(c){return"<span>"+c+"</span>"}).join("")+'</div><div class="win"><div class="bar"><i></i>JupiterOX</div><div class="main">'+mock(cur)+"</div></div>"}
if(M){fromHash();M.addEventListener("click",function(e){var b=e.target.closest(".mb");if(!b)return;cur=+b.dataset.i;history.replaceState(null,"","#m"+(cur+1));render()});
addEventListener("hashchange",function(){fromHash();render()})}
document.addEventListener("jxlang",render);
})();
