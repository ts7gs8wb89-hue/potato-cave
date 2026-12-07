(() => {
 const $=id=>document.getElementById(id);
 const defaults={hunger:82,mood:86,curiosity:58,day:1,log:"Сегодня Бульба обустроился в своей пещере и познакомился с тобой.",last:Date.now(),events:0};
 let state;
 try{state={...defaults,...JSON.parse(localStorage.getItem("bulba-save")||"{}")}}catch{state={...defaults}}
 const clamp=n=>Math.max(0,Math.min(100,n));
 const save=()=>{state.last=Date.now();localStorage.setItem("bulba-save",JSON.stringify(state));render()};
 function say(text,caption=text){$("speech").textContent=text;$("scene-caption").textContent=caption;state.log=text;save()}
 function render(){
  for(const [key,label] of [["hunger","hunger"],["mood","mood"],["curiosity","curiosity"]]){
   $(label+"-val").textContent=Math.round(state[key])+"%";
   $(label+"-bar").style.width=state[key]+"%";
  }
  $("day").textContent="День "+state.day;$("journal").textContent=state.log;
 }
 const events=[
  {icon:"🦋",name:"бабочка",text:"Бульба заметил бабочку и осторожно потянулся за ней. Она улетела, а он ещё долго смотрел ей вслед.",mood:8,curiosity:12},
  {icon:"💎",name:"кристалл",text:"Бульба нашёл маленький кристалл. Он считает, что это сокровище, и очень им гордится.",mood:10,curiosity:15},
  {icon:"🐌",name:"улитка",text:"В гости приползла улитка. Бульба решил, что это очень медленный, но интересный сосед.",mood:7,curiosity:10},
  {icon:"🍄",name:"гриб",text:"Бульба обнаружил гриб и долго его изучал. Кажется, он нашёл себе новое любимое место.",mood:5,curiosity:13},
  {icon:"🪶",name:"пёрышко",text:"С потолка упало пёрышко. Бульба попытался поймать его и смешно завалился на бок.",mood:9,curiosity:8},
  {icon:"🕷️",name:"паучок",text:"Маленький паучок спустился с потолка. Бульба спрятался за камешек, но потом выглянул из любопытства.",mood:-5,curiosity:12}
 ];
 let active=null;
 function explore(){
  if(active){say("Подожди, Бульба ещё изучает находку!");return}
  active=events[Math.floor(Math.random()*events.length)];
  const el=document.createElement("button");el.className="found";el.textContent=active.icon;el.setAttribute("aria-label","Найдено: "+active.name);el.style.left=(Math.random()*65+15)+"%";el.style.top=(Math.random()*30+43)+"%";
  el.addEventListener("click",()=>{const e=active;active=null;$("objects").innerHTML="";state.mood=clamp(state.mood+e.mood);state.curiosity=clamp(state.curiosity+e.curiosity);state.events++;say(e.text,"Бульба исследовал: "+e.name);});
  $("objects").append(el);say("Ой! Что-то появилось... Нажми на находку!","Новая находка в пещере");
 }
 $("pet-btn").addEventListener("click",()=>{state.mood=clamp(state.mood+9);say(["Бульба довольно жмурится. Кажется, ему приятно.","Бульба прижался к твоей руке. Мр-р-р!","Бульба подпрыгнул от радости. Ещё погладь!"][Math.floor(Math.random()*3)]);});
 $("explore-btn").addEventListener("click",explore);
 $("food-btn").addEventListener("click",()=>{state.hunger=clamp(state.hunger+18);state.mood=clamp(state.mood+4);say("Бульба с аппетитом съел ягодку. Ням-ням!");});
 $("reset-btn").addEventListener("click",()=>{if(confirm("Начать жизнь Бульбы заново? Его дневник и показатели сбросятся.")){state={...defaults,last:Date.now()};active=null;$("objects").innerHTML="";say("Бульба проснулся в своей уютной пещере. Привет!");}});
 // Time passes gently while the app is open; elapsed time is also applied on return.
 const elapsed=Math.max(0,Date.now()-state.last);const hours=Math.min(24,elapsed/3600000);
 state.hunger=clamp(state.hunger-hours*2);state.mood=clamp(state.mood-hours*1.2);state.curiosity=clamp(state.curiosity+hours*.7);state.day+=Math.floor(hours/24);
 render();setInterval(()=>{state.hunger=clamp(state.hunger-.35);state.curiosity=clamp(state.curiosity+.2);if(state.hunger<25)state.mood=clamp(state.mood-.3);save()},60000);
 if("serviceWorker" in navigator && location.protocol!=="file:"){navigator.serviceWorker.register("./sw.js").catch(()=>{});}
})();