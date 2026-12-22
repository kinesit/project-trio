const $=s=>document.querySelector(s),calm=matchMedia("(prefers-reduced-motion: reduce)").matches;
/* ---------- Règles ---------- */
const PA=5; // renouvelés à chaque tour
const HEROES={
 guerrier:{n:"Guerrier",hp:150,spd:9,c:"#d8342b",at:[-2.1,1.6],sk:["frappe","brise","rempart","croix","tourbillon","ombre"]},
 mage:{n:"Mage",hp:90,spd:11,c:"#8a63e6",at:[-6,.3],sk:["arcane","feu","givre","foudre","siphon","neant"]},
 rodeuse:{n:"Rôdeuse",hp:105,spd:13,c:"#3aa86c",at:[-4.6,-2.2],sk:["tir","marque","baume","double","pluie","vent"]}};
// Le premier sort de chaque classe est connu dès le départ. Un sort monte jusqu'au rang 3, +20 % par rang.
const SKILLS={
 frappe:{n:"Frappe",pa:2,d:16,mel:1,t:"foe",txt:"Un coup rapide."},
 brise:{n:"Brise-garde",pa:3,d:19,mel:1,fx:"brise",t:"foe",txt:"Brise la cible. Un sort du Mage déclenche alors un combo."},
 rempart:{n:"Rempart",pa:2,t:"self",guard:1,txt:"Attire les attaques et réduit de moitié les dégâts reçus jusqu'à son prochain tour."},
 croix:{n:"Croix écarlate",pa:4,d:36,mel:1,t:"foe",txt:"Deux coups croisés sur la même cible."},
 tourbillon:{n:"Tourbillon",pa:4,d:17,t:"foes",txt:"Tournoie et touche tous les ennemis."},
 ombre:{n:"Pas de l'ombre",pa:5,d:46,t:"foe",txt:"Disparaît et frappe la cible dans le dos."},
 arcane:{n:"Trait d'arcane",pa:2,d:16,t:"foe",txt:"Un éclat d'énergie violette."},
 feu:{n:"Boule de feu",pa:3,d:21,fx:"feu",t:"foe",txt:"Enflamme la cible. Une flèche de la Rôdeuse déclenche alors un combo."},
 givre:{n:"Givre",pa:4,d:15,fx:"gel",t:"foes",txt:"Touche tous les ennemis et retarde leur prochain tour."},
 foudre:{n:"Foudre",pa:4,d:35,t:"foe",txt:"Un éclair tombe du ciel."},
 siphon:{n:"Siphon",pa:3,d:18,leech:.6,t:"foe",txt:"Rend au Mage 60 % des dégâts infligés."},
 neant:{n:"Néant",pa:5,d:27,t:"foes",txt:"Une sphère aspire tous les ennemis, puis explose."},
 tir:{n:"Tir",pa:2,d:15,t:"foe",txt:"Une flèche."},
 marque:{n:"Marque",pa:1,fx:"marque",t:"foe",txt:"La cible subit 20 % de dégâts en plus. Un coup du Guerrier déclenche alors un combo."},
 baume:{n:"Baume",pa:3,heal:36,t:"ally",txt:"Soigne un allié."},
 double:{n:"Double tir",pa:3,d:25,t:"foe",txt:"Deux flèches à la suite."},
 pluie:{n:"Pluie de flèches",pa:4,d:15,t:"foes",txt:"Touche tous les ennemis."},
 vent:{n:"Flèche du vent",pa:4,d:29,fx:"gel",t:"foe",txt:"Une flèche tourbillonnante qui retarde le prochain tour de la cible."},
 potion:{n:"Potion",pa:1,heal:50,item:"potion",t:"ally",txt:"Rend 50 PV à un allié."},
 plume:{n:"Plume de réveil",pa:2,item:"plume",t:"down",txt:"Relève un allié à terre avec la moitié de ses PV."}};
// Attaques ennemies. w : secondes d'élan avant chaque impact, c'est le rythme à apprendre.
const FOES={
 champi:{n:"Champignard",hp:195,spd:10,at:[{n:"Coup de chapeau",d:32,w:[1.05]},{n:"Double rebond",d:20,w:[.95,.7]}]},
 cloche:{n:"Chauve-cloche",hp:150,spd:15,at:[{n:"Piqué traître",d:30,w:[1.45]},{n:"Carillon",d:12,w:[.8,.5,.5]},{n:"Cri strident",d:19,w:[1.2],all:1}]},
 golem:{n:"Gros-Caillou",hp:1250,spd:17,boss:1,at:[{n:"Poing lent",d:57,w:[1.75]},{n:"Martèlement",d:23,w:[1,.6,.95]},{n:"Séisme",d:32,w:[1.3],all:1},{n:"Avalanche",d:20,w:[.9,.5,.5,1.05],late:1}]}};
const FIGHTS=[ // hp, d : force des monstres ; xp ; tier : équipement gagné la première fois
 {n:"L'orée du bois",hp:1,d:.75,xp:80,tier:1,f:[["champi",2.9,1.1],["champi",4.9,-.9]]},
 {n:"La clairière d'automne",hp:1.1,d:.95,xp:110,tier:1,f:[["champi",2.5,1.5],["cloche",4,-1.9],["champi",5.4,.2]]},
 {n:"Le sentier des cloches",hp:1.6,d:1.15,xp:220,tier:2,f:[["cloche",2.7,1.5],["champi",4,-1.7],["cloche",5.5,.2]]},
 {n:"Le gardien de la tour",hp:1.65,d:.98,xp:320,tier:2,f:[["golem",3.9,-.2]]},
 {n:"Le gardien en colère",hp:2.1,d:1.2,xp:380,tier:2,f:[["golem",4.6,-.4],["champi",2.6,1.8]]}];
const MAXLVL=10,xpFor=l=>40+30*l,PTS=2,BAR=4,MAXRANK=3;
const PARRY=.13,PERFECT=.055,DODGE=.3,GRACE=.06; // fenêtres en secondes

/* ---------- Scène ---------- */
const canvas=$("#c"),ren=new THREE.WebGLRenderer({canvas,antialias:true});ren.shadowMap.enabled=true;ren.shadowMap.type=THREE.PCFSoftShadowMap;
const sc=new THREE.Scene(),cam=new THREE.PerspectiveCamera(38,1,.1,200);const hemi=new THREE.HemisphereLight("#ffe9d0","#8a6a9a",1.5);sc.add(hemi);
const sun=new THREE.DirectionalLight("#fff0cf",2.1);sun.position.set(-7,11,8);sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);Object.assign(sun.shadow.camera,{left:-10,right:10,top:9,bottom:-7,far:40});sun.shadow.bias=-.002;sun.shadow.normalBias=.03;sc.add(sun);
const forest=new THREE.Group(),inn=new THREE.Group();sc.add(forest,inn);scenery(forest);const innFx=tavern(inn);
// Change de lieu : la forêt pour les combats, la taverne pour tout le reste.
function place(tav){forest.visible=!tav;inn.visible=tav;hemi.color.set(tav?"#ffd9b0":"#ffe9d0");hemi.groundColor.set(tav?"#6a3a48":"#8a6a9a");hemi.intensity=tav?1.25:1.5;sun.color.set(tav?"#ffd2a0":"#fff0cf");sun.intensity=tav?1.25:2.1}
const camTo={x:0,y:1.5,z:0,k:1},camAt={x:0,y:1.5,z:0,k:1.25};let shake=0,W=1,H=1;
const size=()=>{W=innerWidth;H=innerHeight;ren.setPixelRatio(Math.min(devicePixelRatio,2));ren.setSize(W,H,false);cam.aspect=W/H;cam.setViewOffset(W,H,0,H*(W>900?.1:.02),W,H)};addEventListener("resize",size);size();
const focus=(x=0,k=1,y=1.5)=>Object.assign(camTo,{x,k,y});
const project=(x,y,z)=>{const p=V(x,y,z).project(cam);return[(p.x+1)/2*W,(1-p.y)/2*H]};

/* Horloge du jeu : ralentie pour les coups forts, arrêtée en pause. */
let T=0,auto=true,rate=1,rateEnd=0,paused=false,last=0;const tw=new Set();
const ease={out:t=>1-(1-t)**3,in:t=>t*t*t,io:t=>t<.5?2*t*t:1-2*(1-t)**2,lin:t=>t};
const run=(dur,fn,e="io")=>new Promise(ok=>tw.add({a:T,dur,fn,e:ease[e],ok})),sleep=s=>run(s,()=>{});
const slow=(r,real)=>{rate=r;rateEnd=performance.now()+real*1000};
function step(dt){
 T+=dt;if(dt){for(const t of[...tw]){const k=Math.min(1,(T-t.a)/t.dur);t.fn(t.e(k));if(k>=1){tw.delete(t);t.ok()}}defend()}for(const u of units)idle(u);sparks(dt);if(inn.visible)innFx.tick(T)}
function tick(now){
 if(!auto)return;requestAnimationFrame(tick);const real=Math.min(.05,(now-last)/1000||0);last=now;
 if(rate<1&&now>rateEnd)rate=1;step(paused?0:real*rate);view(real,now)}
function view(real,now){
 const s=1-Math.exp(-real*4);for(const k in camTo)camAt[k]+=(camTo[k]-camAt[k])*s;shake*=Math.exp(-real*9);const q=calm?0:shake,z=12.6*Math.max(1,1.62/cam.aspect)/camAt.k;
 cam.position.set(camAt.x+Math.sin(now*.09)*q,camAt.y+z*.17+Math.cos(now*.11)*q,z);cam.lookAt(camAt.x,camAt.y-(cam.aspect<1?1:.2),0);
 ren.render(sc,cam);plates()}
/* Particules */
const bits=[];const bitGeo=new THREE.OctahedronGeometry(1,0);
function burst(p,c,n,sp=5,s=.09){for(let i=0;i<n;i++){const m=new THREE.Mesh(bitGeo,glow(c));m.position.copy(p);const a=Math.random()*6.28,b=Math.random()*2-1;bits.push({m,v:V(Math.cos(a)*Math.sqrt(1-b*b),b+.35,Math.sin(a)*Math.sqrt(1-b*b)).multiplyScalar(sp*(.4+Math.random()*.6)),l:.7,s:s*(.5+Math.random())});sc.add(m)}}
function sparks(dt){for(let i=bits.length;i--;){const b=bits[i];b.l-=dt;b.v.y-=9*dt;b.m.position.addScaledVector(b.v,dt);b.m.scale.setScalar(Math.max(.001,b.s*b.l*1.4));b.m.rotation.x+=dt*9;if(b.l<=0){sc.remove(b.m);bits.splice(i,1)}}}
function wave(p,c,r=2.2){const m=new THREE.Mesh(new THREE.RingGeometry(.8,1,40),new THREE.MeshBasicMaterial({color:c,transparent:true,side:THREE.DoubleSide,depthTest:false}));m.position.copy(p);m.quaternion.copy(cam.quaternion);sc.add(m);run(.35,k=>{m.scale.setScalar(.2+k*r);m.material.opacity=1-k},"out").then(()=>{sc.remove(m);m.geometry.dispose();m.material.dispose()})}

/* ---------- Son : tout est synthétisé ---------- */
let ac=null,mute=false;try{mute=localStorage.getItem("trio-muet")==="1"}catch{}
const wake=()=>{try{ac??=new(window.AudioContext||webkitAudioContext)();if(ac.state==="suspended")ac.resume()}catch{}};
function tone(f,d,o={}){if(!ac||mute)return;const t=ac.currentTime+(o.at||0),g=ac.createGain(),s=ac.createOscillator();s.type=o.w||"sine";s.frequency.setValueAtTime(f,t);if(o.to)s.frequency.exponentialRampToValueAtTime(o.to,t+d);g.gain.setValueAtTime(o.v||.15,t);g.gain.exponentialRampToValueAtTime(.0001,t+d);s.connect(g).connect(ac.destination);s.start(t);s.stop(t+d)}
function noise(d,f,v=.2,ty="bandpass"){if(!ac||mute)return;const n=ac.sampleRate*d|0,b=ac.createBuffer(1,n,ac.sampleRate),a=b.getChannelData(0);for(let i=0;i<n;i++)a[i]=(Math.random()*2-1)*(1-i/n)**2;const s=ac.createBufferSource(),q=ac.createBiquadFilter(),g=ac.createGain();s.buffer=b;q.type=ty;q.frequency.value=f;g.gain.value=v;s.connect(q).connect(g).connect(ac.destination);s.start()}
const SND={perfect(){for(const[f,v]of[[1320,.2],[1980,.14],[2970,.1],[4400,.05]])tone(f,.9,{v});noise(.08,5000,.35)},parry(){tone(990,.35,{v:.16,w:"triangle"});tone(1480,.25,{v:.08});noise(.06,3500,.25)},dodge(){noise(.25,1100,.22)},hurt(){tone(150,.25,{to:50,v:.35,w:"triangle"});noise(.12,500,.3,"lowpass")},hit(){tone(220,.14,{to:80,v:.25,w:"square"});noise(.1,1800,.25)},cast(){tone(420,.35,{to:1250,v:.09,w:"triangle"})},combo(){[523,659,784,1047].forEach((f,i)=>tone(f,.4,{at:i*.07,v:.12,w:"triangle"}))},heal(){[660,880,1100].forEach((f,i)=>tone(f,.35,{at:i*.08,v:.09}))},ui(){tone(700,.06,{v:.05})},win(){[523,659,784,1047,1319].forEach((f,i)=>tone(f,.7,{at:i*.13,v:.12,w:"triangle"}))}};

/* ---------- Combattants ---------- */
let units=[],party=[],stage=0,items={},gen=0,nid=0;
/* Pose de repos de chaque classe. L'angle négatif d'un bras ou d'une jambe le porte vers l'avant. */
const STANCE={
 guerrier:{arm:.42,rz:-.5,er:-.35,arl:-.5,lz:.42,el:-.45,lean:.16,turn:.3,y:-.07,ll:-.42,lr:.36},
 mage:{arm:-.3,rz:-.32,er:-.65,arl:-.45,lz:.4,el:-1.1,lean:-.05,turn:-.2,y:0,ll:-.14,lr:.1},
 rodeuse:{arm:.5,rz:-.42,er:-1.05,arl:-.3,lz:.26,el:-.3,lean:.02,turn:.5,y:-.02,ll:-.24,lr:.14}};
const GUARD={arm:-1.15,er:-1.25,rz:.15,arl:-1.15,el:-1.25,lz:-.15,lean:.2};
const WINPOSE={guerrier:{arm:-2.9,er:0,rz:-.25,arl:.2,lean:-.08},mage:{arl:-2.2,el:-.5,lz:.6,arm:-.8,lean:-.12},rodeuse:{arl:-2.7,el:0,lz:.3,arm:.4,er:-1.4,lean:-.05}};
// Chaque canal d'animation : comment le lire et l'écrire sur le modèle.
const CH={arm:r=>[r.armR.rotation,"x"],rz:r=>[r.armR.rotation,"z"],er:r=>r.foreR&&[r.foreR.rotation,"x"],arl:r=>[r.armL.rotation,"x"],lz:r=>[r.armL.rotation,"z"],el:r=>r.foreL&&[r.foreL.rotation,"x"],lean:r=>[r.body.rotation,"x"],turn:r=>[r.body.rotation,"y"],y:r=>[r.body.position,"y"],ll:r=>r.legL&&[r.legL.rotation,"x"],lr:r=>r.legR&&[r.legR.rotation,"x"]};
function rest(u){const r=u.r,s=STANCE[u.key];u.rest={};for(const k in CH){const c=CH[k](r);if(c)u.rest[k]=s?(k==="y"?r.body.position.y+s.y:s[k]):c[0][c[1]]}if(s)for(const k in u.rest){const c=CH[k](r);c[0][c[1]]=u.rest[k]}}
const turned=u=>u.dir*(u.boss?.75:u.team==="hero"?.72:1.02);
function gear(k){const o={atk:0,pv:0,vit:0,def:0};for(const s in SLOTS){const i=ITEMS[P.h[k].eq[s]];if(i)for(const q in o)o[q]+=i[q]||0}return o}
const statsOf=k=>{const g=gear(k),b=HEROES[k];return{hp:Math.round(b.hp*(1+.07*(P.lvl-1)))+g.pv,atk:(1+.07*(P.lvl-1))*(1+g.atk/100),spd:b.spd+g.vit,def:g.def/100,g}};
function spawn(team,key,at,F){
 const me=team==="hero",d=me?HEROES[key]:FOES[key],r=me?hero(key,P.h[key].eq):MODEL[key](),st=me?statsOf(key):{hp:Math.round(d.hp*F.hp),atk:F.d,spd:d.spd,def:0},u={id:++nid,team,key,n:d.n,hp:st.hp,max:st.hp,spd:st.spd,atk:st.atk,def:st.def,boss:d.boss,r,home:V(at[0],0,at[1]),h:r.h||1.95,fx:{},pa:0,bonus:0,next:0,ph:Math.random()*6,dir:me?1:-1,bar:me?[...P.h[key].bar]:[]};
 r.root.position.copy(u.home);r.root.rotation.y=turned(u);sc.add(r.root);rest(u);return u}
const alive=t=>units.filter(u=>u.team===t&&u.hp>0),mid=u=>V(u.r.root.position.x,u.h*.52,u.r.root.position.z+.2),who=k=>units.find(u=>u.key===k&&u.hp>0);
function idle(u){const r=u.r;if(r.tails)sway(r,T+u.ph);if(r.orb)r.orb.scale.setScalar(.12+Math.sin(T*4)*.012);if(u.hp<=0||u.busy)return;const t=T*2.1+u.ph,s=Math.sin(t);
 if(r.fly){r.body.position.y=u.rest.y+Math.sin(t*1.3)*.13;const f=Math.sin(T*11+u.ph)*.45;r.armL.rotation.z=f;r.armR.rotation.z=-f;return}
 const k=1+s*.012;r.body.scale.set(1/k,k,1/k);if(!r.legL){r.head.rotation.z=s*.05;return}
 const g=u.guard?GUARD:{},v=q=>g[q]??u.rest[q],w=u.key==="guerrier"?.09:.05;r.armL.rotation.x=v("arl")+s*w;r.armR.rotation.x=v("arm")-s*w;r.foreL.rotation.x=v("el")+Math.sin(t+.8)*w;r.foreR.rotation.x=v("er")+Math.sin(t+.8)*w*(u.key==="mage"?0:1);r.armL.rotation.z=v("lz");r.armR.rotation.z=v("rz");
 // Le guerrier rebondit, le mage se balance lentement, la rôdeuse surveille autour d'elle.
 r.body.position.y=u.rest.y+(u.key==="guerrier"?Math.abs(s)*.025:0);r.head.rotation.y=u.key==="rodeuse"?Math.sin(t*.45)*.35-.35:u.key==="guerrier"?-.2:.15;r.body.rotation.x=v("lean")??u.rest.lean;if(u.key==="mage")r.body.rotation.z=s*.02}
const go=(u,x,z,d,hop=.35)=>{const p=u.r.root.position,a=p.clone();return run(d,k=>{p.x=a.x+(x-a.x)*k;p.z=a.z+(z-a.z)*k;p.y=Math.abs(Math.sin(k*Math.PI*2))*hop*(u.boss?.3:1);if(u.r.legL){u.r.legL.rotation.x=Math.sin(k*18)*.9;u.r.legR.rotation.x=-Math.sin(k*18)*.9}}).then(()=>{p.y=0;if(u.r.legL){u.r.legL.rotation.x=u.rest.ll;u.r.legR.rotation.x=u.rest.lr}})};
const pose=(u,d,to,e="io")=>{const L=[];for(const k in u.rest){const c=CH[k](u.r),b=k==="y"?u.rest.y+(to.dy||0):to[k]??u.rest[k];L.push([c[0],c[1],c[0][c[1]],b])}return run(d,k=>{for(const[o,p,a,b]of L)o[p]=a+(b-a)*k},e)};
function flinch(u){const p=u.r.root.position,x=p.x;run(.22,k=>{p.x=x-u.dir*Math.sin(k*Math.PI)*.35;u.r.body.rotation.z=Math.sin(k*Math.PI)*.25*u.dir})}
function fall(u){u.r.body.scale.set(1,1,1);const r=u.r.root;if(u.team==="foe"){burst(mid(u),"#fff0c0",22,5);run(.5,k=>{r.scale.setScalar(Math.max(.001,1-k));r.rotation.y+=.2},"in").then(()=>{r.visible=false})}else run(.45,k=>{r.rotation.z=k*1.45;r.position.y=k*.25},"out")}

/* ---------- Interface ---------- */
const ui=$("#ui"),say=(t,c="")=>{const e=$("#banner");e.className="";void e.offsetWidth;e.textContent=t;e.className="on "+c};
function pop(u,t,c=""){const e=document.createElement("b");e.className="pop "+c;e.textContent=t;const[x,y]=project(u.r.root.position.x,u.h+.1,u.r.root.position.z);e.style.left=x+(Math.random()*30-15)+"px";e.style.top=y+"px";ui.append(e);setTimeout(()=>e.remove(),1000)}
const FXN={brise:"Brisé",feu:"En feu",gel:"Ralenti",marque:"Marqué"};
function plates(){for(const u of units)if(u.el){const p=u.r.root.position,[x,y]=project(p.x,u.h+.35,p.z),w=u.el.offsetWidth/2+4;u.el.style.transform=`translate(${Math.max(w,Math.min(W-w,x))}px,${Math.max(118,y)}px) translate(-50%,-100%)`}
 if(act){const h=act.hits,k=(act.I-T);for(const t of act.on){const[x,y]=project(t.r.root.position.x,t.h*.5,t.r.root.position.z),s=Math.max(0,Math.min(1,k/.7));t.ring.hidden=!aid||k>.7||act.done;t.ring.style.transform=`translate(${x}px,${y}px) translate(-50%,-50%) scale(${1+s*2.2})`;t.ring.classList.toggle("now",k<PARRY)}}}
function cards(){
 $("#party").innerHTML=party.map(u=>`<div class="card ${u.hp<=0?"ko":""} ${now===u?"now":""}" style="--c:${HEROES[u.key].c}"><h3>${u.n}</h3><div class="hp"><i style="width:${u.hp/u.max*100}%"></i></div><p>${u.hp>0?`${u.hp} / ${u.max} PV`:"À terre"}${u.guard?", rempart":""}${u.bonus&&now!==u?`, +${u.bonus} PA`:""}</p></div>`).join("");
 for(const u of units)if(u.team==="foe"&&u.el){u.el.hidden=u.hp<=0;u.el.querySelector("i").style.width=u.hp/u.max*100+"%";u.el.querySelector("small").textContent=Object.keys(u.fx).map(k=>FXN[k]).join(", ");u.el.setAttribute("aria-label",`${u.n}, ${u.hp} PV`)}}
function order(){const s=units.filter(u=>u.hp>0).map(u=>({u,t:u.next,sp:u.spd})),o=now?[now]:[];while(o.length<8&&s.length){s.sort((a,b)=>a.t-b.t);o.push(s[0].u);s[0].t+=100/s[0].sp}
 $("#order").innerHTML=o.map((u,i)=>`<li class="${u.team} ${i?"":"now"}" style="--c:${u.team==="hero"?HEROES[u.key].c:"#4b2a3a"}">${u.n}</li>`).join("")}

/* ---------- Tour d'un héros ---------- */
let now=null,choice=null; // choice : ce que le joueur est en train de choisir
let aid=true,seen=false;try{aid=localStorage.getItem("trio-aide")!=="0"}catch{}
const usable=(u,id)=>{const s=SKILLS[id];return u.pa>=s.pa&&!(s.item&&!items[s.item])&&!(s.guard&&u.guard)&&(s.t!=="down"||party.some(p=>p.hp<=0))};
const pool=s=>s.t==="foe"?alive("foe"):s.t==="ally"?alive("hero"):s.t==="down"?party.filter(p=>p.hp<=0):[];
function menu(u){
 const L=[...u.bar,"potion","plume"];if(!choice)return;
 const s=choice.id&&SKILLS[choice.id];
 $("#menu").innerHTML=`<div class="head"><h2>${u.n}</h2><p class="pa" aria-label="${u.pa} PA">${Array.from({length:Math.max(PA,u.pa)},(_,i)=>`<i class="${i<u.pa?"on":""}"></i>`).join("")}<b>${u.pa} PA</b></p></div>
 ${s?`<p class="tip">${s.n} : choisis la cible.</p><div class="list">${pool(s).map((t,i)=>`<button data-t="${t.id}" id="t${i}" class="${choice.t===t?"sel":""}"><b>${t.n}</b><span>${t.hp} PV</span></button>`).join("")}<button id="back"><b>Retour</b><span>Échap</span></button></div>`
 :`<div class="list">${L.map((id,i)=>`<button data-s="${id}" id="s${i}" ${usable(u,id)?"":"disabled"}><b>${SKILLS[id].n}${SKILLS[id].item?` × ${items[SKILLS[id].item]}`:""}</b><span>${SKILLS[id].pa} PA</span></button>`).join("")}</div><div class="foot"><p class="tip" id="tip">Choisis une action. Tu peux en faire plusieurs tant qu'il te reste des PA.</p><button class="end" id="end">Finir le tour</button></div>`}`;
 $("#menu").hidden=false;const M=$("#menu");
 M.querySelectorAll("[data-s]").forEach(b=>{b.onclick=()=>pick(b.dataset.s);b.onpointerenter=b.onfocus=()=>{$("#tip").textContent=SKILLS[b.dataset.s].txt}});
 M.querySelectorAll("[data-t]").forEach(b=>{const t=units.find(x=>x.id==b.dataset.t);b.onclick=()=>target(t);b.onpointerenter=()=>aim(t)});
 if(s)$("#back").onclick=back;else $("#end").onclick=()=>answer(null)}
const aim=t=>{if(!choice)return;choice.t=t;for(const u of units)u.el?.classList.toggle("sel",u===t);document.querySelectorAll("#menu [data-t]").forEach(b=>b.classList.toggle("sel",b.dataset.t==t?.id))};
function pick(id){if(!choice||choice.id||!usable(now,id))return;SND.ui();const s=SKILLS[id],p=pool(s);if(s.t==="self"||s.t==="foes")return answer({id,t:null});if(p.length===1)return answer({id,t:p[0]});choice.id=id;choice.t=p[0];menu(now);aim(p[0])}
function target(t){if(choice?.id&&pool(SKILLS[choice.id]).includes(t))answer({id:choice.id,t})}
function back(){if(choice?.id){aim(null);choice.id=null;menu(now)}}
function answer(a){if(!choice)return;const c=choice;aim(null);choice=null;$("#menu").hidden=true;c.ok(a)}
const ask=u=>new Promise(ok=>{choice={ok,id:null};menu(u)});
async function heroTurn(u,g){
 u.guard=false;u.pa=PA+u.bonus;u.bonus=0;cards();focus(0,1.03);await go(u,u.home.x+.7,u.home.z,.25);
 for(;;){if(![...u.bar,"potion","plume"].some(id=>usable(u,id)))break;const a=await ask(u);if(g!==gen)return;if(!a)break;await perform(u,a.id,a.t);if(g!==gen)return;cards();if(!alive("foe").length)break;await sleep(.15)}
 u.pa=0;if(u.hp>0)go(u,u.home.x,u.home.z,.25)}

/* ---------- Actions ---------- */
function damage(by,t,d,o={}){
 let v=d*(by?by.atk:1)*(1-t.def)*(.93+Math.random()*.14);if(t.fx.marque)v*=1.2;if(t.guard)v*=.5;v=Math.max(1,Math.round(v));t.hp=Math.max(0,t.hp-v);pop(t,"-"+v,t.team==="hero"?"bad":o.big?"big":"");
 burst(mid(t),o.col||"#fff3c0",o.big?26:12,o.big?7:5);t.team==="hero"?SND.hurt():SND.hit();shake=o.big?.22:.1;slow(.08,o.big?.12:.06);flinch(t);if(t.hp<=0){t.fx={};t.guard=false;fall(t)}cards();return v}
function heal(t,v){v=Math.min(v,t.max-t.hp);t.hp+=v;pop(t,"+"+v,"good");burst(mid(t),"#9dff9a",16,3);SND.heal();cards()}
const shoot=(u,t,col,big)=>bolt(hand(u),mid(t),{c:col,r:big?.26:.15});
const rank=(u,id)=>1+.2*((P.h[u.key]?.known[id]||1)-1);
const hand=u=>{const p=V();(u.r.orb||u.r.foreR||u.r.root).getWorldPosition(p);if(!u.r.orb&&u.r.foreR)p.y-=.1;return p};
const CASTUP={arm:-2.3,er:-.3,rz:-.35,arl:-1.2,el:-.8,lean:-.16},CASTGO={arm:-1.35,er:-.05,rz:-.1,arl:-1.55,el:-.05,lz:.1,lean:.22,turn:.1};
const DRAW={arl:-1.6,el:0,lz:-.35,arm:-1.5,er:-1.9,rz:-.75,turn:-.75,lean:-.04},LOOSE={arl:-1.6,el:0,lz:-.35,arm:-.9,er:-1.2,rz:-1.2,turn:-.75,lean:-.1};
const UP1={arm:-2.7,er:-.5,rz:-.3,arl:.4,el:-.4,lean:-.22,turn:-.55},DN1={arm:.3,er:0,rz:.35,arl:.6,lean:.42,turn:.55};
const UP2={arl:-2.6,el:-.5,lz:.4,arm:.5,lean:-.15,turn:.6},DN2={arl:.3,el:0,lz:-.4,arm:.5,lean:.42,turn:-.4},BOTH={arm:-2.9,er:-.4,rz:-.05,arl:-2.9,el:-.4,lz:.05,lean:-.35,dy:.35},SLAM={arm:-.1,er:0,rz:0,arl:-.1,el:0,lz:0,lean:.6,dy:-.12};
// Une fonction par sort : hit(L, part, fin) inflige « part » des dégâts et, à la fin, applique états et combos.
const ANIM={
 async frappe(u,t,hit){await pose(u,.17,UP1,"out");pose(u,.09,DN1,"in");await sleep(.05);slash(mid(t),"#ff3b4e",-.6,1.35);await hit([t])},
 async brise(u,t,hit){await pose(u,.28,BOTH,"out");await sleep(.08);pose(u,.1,SLAM,"in");await sleep(.06);slash(mid(t),"#ffb43a",-1.57,1.9,.3);circle(feet(t),"#ff9a2e",1.2,.5);boom(mid(t),"#ffb43a",1);burst(feet(t),"#8d93a8",16,5,.12);await hit([t])},
 async croix(u,t,hit){await pose(u,.17,UP1,"out");pose(u,.08,DN1,"in");await sleep(.04);slash(mid(t),"#ff1f3d",-.75,1.8,.4);await hit([t],.5,false);if(t.hp<=0)return;await sleep(.1);await pose(u,.13,UP2,"out");pose(u,.08,DN2,"in");await sleep(.04);slash(mid(t),"#ff1f3d",.75,1.8,.4,-1);boom(mid(t),"#ff1f3d",1.2);for(let i=0;i<10;i++)burst(mid(t),"#ffd9e2",1,3,.08);await hit([t],.5)},
 async tourbillon(u,_,hit){const L=alive("foe");focus(1.6,1.1);await go(u,2,0,.32);const y=u.r.root.rotation.y;pose(u,.15,{arm:-.2,rz:-1.5,er:0,arl:-.2,lz:1.5,el:0,dy:.1});for(const[c,q,h]of[["#ff3b4e",2.6,.9],["#ffffff",2.1,1.1],["#ff8a96",3.1,.7]])fx(SH.disc,solid(c,.6),.62,(o,k)=>{o.position.set(u.r.root.position.x,h,u.r.root.position.z);o.rotation.set(-Math.PI/2+.12,0,-k*20);o.scale.setScalar(q*Math.min(1,k*3));o.material.opacity=.55*(1-k)});SND.dodge();await run(.4,k=>{u.r.root.rotation.y=y-k*Math.PI*6});await hit(L);u.r.root.rotation.y=y},
 async ombre(u,t,hit){await pose(u,.15,{lean:.5,dy:-.25,arm:.6,arl:.6});burst(mid(u),"#3a2148",26,4,.11);SND.dodge();u.r.root.visible=false;const p=u.r.root.position;focus(t.home.x,1.4);await sleep(.28);p.set(t.home.x+(t.boss?2.2:1.3),0,t.home.z-.1);u.r.root.rotation.y=-turned(u);u.r.root.visible=true;burst(mid(u),"#3a2148",20,4,.14);await pose(u,.12,UP1,"out");pose(u,.07,DN1,"in");await sleep(.03);for(const q of[-.2,.5,-.9])slash(mid(t),"#b01638",q,2.1,.34);jag(V(p.x+.8,1.4,p.z),V(t.home.x-1.8,1,t.home.z),"#ff3b4e",.25,.03,4);await hit([t]);await sleep(.15);u.r.root.visible=false;burst(mid(u),"#3a2148",16,3,.14);await sleep(.12);p.copy(u.home);p.x+=.7;u.r.root.rotation.y=turned(u);u.r.root.visible=true;burst(mid(u),"#3a2148",12,3,.12)},
 async arcane(u,t,hit){circle(feet(u),"#b14dff",1.1,.6);await pose(u,.24,CASTUP,"out");pose(u,.1,CASTGO,"in");await bolt(hand(u),mid(t),{c:"#a93dff",core:"#f6dcff",r:.17,curl:.16,d:.3});boom(mid(t),"#a93dff",.9);await hit([t])},
 async feu(u,t,hit){circle(feet(u),"#ff7a2e",1.3,.9);await pose(u,.25,CASTUP,"out");const p=hand(u).add(V(.2,.5,0));await fx(G.ball,fxMat("#ff7a2e",.9),.32,(o,k)=>{o.position.copy(p);o.scale.setScalar(.06+k*.34)});pose(u,.1,CASTGO,"in");await bolt(p,mid(t),{c:"#ff6a1e",core:"#fff0a8",r:.38,d:.34,arc:.7});boom(mid(t),"#ff8a2e",1.7,.45);column(feet(t),"#ff5a1e",1,3.6,.5);burst(mid(t),"#ffcf4a",26,7,.12);await hit([t])},
 async givre(u,_,hit){const L=alive("foe");circle(feet(u),"#8fe6ff",1.6,1);await pose(u,.3,CASTUP,"out");focus(2.2,1.12);pose(u,.12,SLAM,"in");for(const t of L){circle(feet(t),"#8fe6ff",t.boss?1.9:1.1,.9);for(let i=0;i<7;i++){const a=i*.9,q=t.boss?1.2:.65,h=.9+(i*37%10)/10*(t.boss?1.8:.9);fx(SH.shard,solid(i%2?"#c9f4ff":"#79cdf2",.92),.85,(o,k)=>{const g=Math.min(1,k*6);o.position.set(t.r.root.position.x+Math.cos(a)*q,h*g/2-.05,t.r.root.position.z+Math.sin(a)*q);o.rotation.set(Math.sin(a)*.4,a,-Math.cos(a)*.4);o.scale.set(.17,h*g+.01,.17);o.material.opacity=k<.75?.92:(1-k)*3.6})}}await sleep(.16);for(const t of L)burst(mid(t),"#dff8ff",16,5,.1);await hit(L)},
 async foudre(u,t,hit){circle(feet(u),"#ffe45c",1.2,.9);circle(feet(t),"#ffe45c",1.5,.9);await pose(u,.35,{...CASTUP,arm:-2.9,dy:.12},"out");await sleep(.15);pose(u,.1,CASTGO,"in");const f=feet(t);for(let i=0;i<3;i++){jag(V(f.x+(i-1)*.7,8,f.z-.5),f.clone().add(V(0,t.h*.4,0)),"#ffe45c",.3,.07-.015*i);await sleep(.06)}column(f,"#fff3a0",.9,8,.3);boom(mid(t),"#ffe45c",1.4);flash();tone(70,.5,{to:35,v:.35,w:"sawtooth"});await hit([t])},
 async siphon(u,t,hit){circle(feet(t),"#e04dff",1.2,1);await pose(u,.25,{arl:-1.55,el:-.05,lz:0,arm:-.9,lean:.12},"out");for(let i=0;i<4;i++)jag(mid(t),hand(u),"#c24dff",.35,.022,8);await hit([t]);const a=mid(t);await Promise.all([0,1,2,3,4].map(i=>sleep(i*.06).then(()=>bolt(a.clone().add(V(0,(i-2)*.25,0)),mid(u),{c:"#e04dff",core:"#ffd9ff",r:.12,d:.42,arc:.5+.2*i,curl:.1}))))},
 async neant(u,_,hit){const L=alive("foe"),x=L.reduce((s,t)=>s+t.home.x,0)/L.length,c=V(x,2.1,0);circle(feet(u),"#8d2be0",1.8,1.4);await pose(u,.35,{...BOTH,dy:.3},"out");focus(x*.7,1.15);circle(V(x,0,0),"#8d2be0",2.6,1.2);const B=new THREE.Mesh(G.ball,solid("#0d0616"));sc.add(B);B.position.copy(c);for(let i=0;i<3;i++)fx(SH.ring,fxMat(["#b14dff","#f0c4ff","#6a22c0"][i],.95),.95,(o,k)=>{o.position.copy(c);o.rotation.set(1.2+i*.35,i*.5,k*12);o.scale.setScalar((1+i*.28)*Math.min(1,k*3)*(k>.85?(1-k)*6.6:1))});for(let i=0;i<26;i++){const a=Math.random()*6.3,q=3+Math.random()*2;fx(G.ball,fxMat("#b14dff",1),.45+Math.random()*.45,(o,k)=>{o.position.set(c.x+Math.cos(a+k*3)*q*(1-k),c.y+Math.sin(a+k*3)*q*.6*(1-k),Math.sin(a)*1.5*(1-k));o.scale.setScalar(.07*(1.2-k))},"in")}tone(300,.9,{to:40,v:.2,w:"sawtooth"});await run(.85,k=>{B.scale.setScalar(.01+.85*k);for(const t of L){t.r.root.position.x=t.home.x+(c.x-t.home.x)*k*.25;t.r.body.rotation.z=Math.sin(T*40)*.06*k}});sc.remove(B);B.material.dispose();pose(u,.1,CASTGO,"in");for(const t of L){t.r.root.position.x=t.home.x;t.r.body.rotation.z=0}boom(c,"#c77bff",3.2,.5);flash();shake=.3;await hit(L)},
 async tir(u,t,hit){await pose(u,.26,DRAW,"out");await sleep(.06);pose(u,.06,LOOSE,"in");SND.dodge();await arrow(bowAt(u),mid(t));await hit([t])},
 async marque(u,t,hit){await pose(u,.2,{arl:-1.6,el:0,lz:0,lean:.1},"out");const g=t.boss?1.5:1;for(let i=0;i<2;i++)fx(i?SH.ring:SH.plane,fxMat("#ff3b6a",1,i?null:runeTex),.8,(o,k)=>{o.position.copy(mid(t));o.position.z+=.7;o.quaternion.copy(cam.quaternion);o.rotateZ(i?0:k*3);o.scale.setScalar((i?1:1.8)*g*(1+(1-Math.min(1,k*4))*1.6));o.material.opacity=k<.7?1:(1-k)*3.3});await sleep(.3);tone(1200,.12,{v:.12});await hit([t]);await sleep(.25)},
 async baume(u,t){await pose(u,.25,{arm:-2.4,arl:-2.4,rz:-.5,lz:.5,el:-.2,er:-.2,lean:-.1},"out");circle(feet(t),"#6fe08a",1.3,1);spiral(t,"#8dffa0",20,G.cone,.09);column(feet(t),"#6fe08a",.8,3,.8);await sleep(.35)},
 async double(u,t,hit){for(let i=0;i<2;i++){await pose(u,i?.15:.24,DRAW,"out");pose(u,.05,LOOSE,"in");SND.dodge();await arrow(bowAt(u),mid(t).add(V(0,i?.25:-.15,0)),{glowC:"#ffe08a"});await hit([t],.5,i===1);if(t.hp<=0)break}},
 async pluie(u,_,hit){const L=alive("foe");await pose(u,.26,{...DRAW,arl:-2.5,arm:-2.3,lean:-.3},"out");for(let i=0;i<3;i++)arrow(bowAt(u),V(u.home.x+2+i*.5,9,-1),{d:.3,arc:0,glowC:"#9dffb0"});await sleep(.3);focus(2.5,1.1);for(const t of L)circle(feet(t),"#6fe08a",t.boss?1.8:1,.9);const A=[];for(const t of L)for(let i=0;i<(L.length>1?5:9);i++)A.push(sleep(Math.random()*.4).then(()=>{const f=feet(t).add(V((Math.random()-.5)*1.5,.2,(Math.random()-.5)*1.2));return arrow(f.clone().add(V(-1.6,7,0)),f,{d:.2,arc:0,glowC:"#9dffb0"})}).then(()=>burst(feet(t),"#d9ad6c",3,3)));await sleep(.42);await hit(L);await Promise.all(A)},
 async vent(u,t,hit){circle(feet(u),"#9dffe0",1.2,.8);await pose(u,.34,DRAW,"out");spiral(u,"#9dffe0",10,G.ball,.05,.4);await sleep(.2);pose(u,.06,LOOSE,"in");const a=bowAt(u),b=mid(t);for(let i=0;i<7;i++)fx(SH.ring,fxMat("#9dffe0",.8),.5,(o,k)=>{o.position.lerpVectors(a,b,i/6);o.rotation.set(0,Math.PI/2,k*9);const q=Math.max(0,k*2-i*.12);o.scale.setScalar(.15+Math.min(1,q)*.75);o.material.opacity=q>0?.8*(1-k):0});await arrow(a,b,{d:.22,arc:0,glowC:"#9dffe0"});boom(b,"#9dffe0",1.3);for(let i=0;i<3;i++)fx(SH.ring,fxMat("#d8fff4",.9),.5,(o,k)=>{o.position.set(b.x,.3+i*.6+k*.6,b.z);o.rotation.set(Math.PI/2,0,k*10);o.scale.setScalar(.5+i*.25+k*.5);o.material.opacity=.9*(1-k)});await hit([t])}
};
const bowAt=u=>{const p=V();u.r.foreL.getWorldPosition(p);p.x+=.4;return p};
const flash=()=>{const f=$("#flash");f.className="";void f.offsetWidth;f.className="on"};
async function perform(u,id,t){
 const s=SKILLS[id];u.pa-=s.pa;if(s.item)items[s.item]--;cards();u.busy=true;say(s.n);const foes=()=>alive("foe").length;
 if(s.guard){u.guard=true;SND.parry();pose(u,.18,GUARD);fx(G.rock,fxMat("#ffd35c",.45),.75,(o,k)=>{o.position.copy(mid(u));o.scale.setScalar(1.5*Math.min(1,k*6));o.rotation.y=k*1.5;o.material.opacity=.45*(1-k)});circle(feet(u),"#ffd35c",1.4,.8);wave(mid(u),"#ffd35c");await sleep(.5)}
 else if(s.item==="plume"){t.hp=Math.round(t.max/2);const r=t.r.root;column(feet(t),"#ffe9a0",.9,6,.8);spiral(t,"#fff3c0",14);await run(.4,k=>{r.rotation.z=1.45*(1-k);r.position.y=.25*(1-k)});t.next=T0()+100/t.spd;pop(t,"Debout !","good");SND.heal()}
 else if(s.heal){SND.cast();if(s.item){pose(u,.22,{arm:-2.2,er:-.6,lean:-.1});spiral(t,"#ff9ac0",14);await sleep(.35)}else await ANIM[id](u,t);heal(t,Math.round(s.heal*(s.item?1:rank(u,id)*(1+(u.atk-1)*.5))));await sleep(.3)}
 else{let dealt=0;const hit=(L,part=1,end=true)=>strike(u,s,L,part*rank(u,id),end).then(v=>{dealt+=v});
  if(s.mel){focus(1.6,1.32);await go(u,t.home.x-(t.boss?2.1:1.45),t.home.z+.1,.32)}else{focus(id==="ombre"?1:.6,1.12);if(!["tir","double","marque","ombre","tourbillon"].includes(id))SND.cast()}
  await ANIM[id](u,t,hit);if(s.leech&&dealt)heal(u,Math.round(dealt*s.leech));await sleep(.18);if(foes())focus(0,1.03);
  if(s.mel||id==="tourbillon")await Promise.all([pose(u,.2,{}),go(u,u.home.x+.7,u.home.z,.32)])}
 await pose(u,.15,{});u.busy=false}
const T0=()=>Math.min(...units.filter(x=>x.hp>0).map(x=>x.next));
async function strike(u,s,L,part=1,end=true){
 const combo=[];let sum=0;for(const t of L){if(t.hp<=0)continue;if(s.d)sum+=damage(u,t,s.d*part,{big:s.d>30});if(t.hp<=0||!end)continue;
  // Combos automatiques : un état posé par un héros, exploité par un autre.
  if(s.d&&u.key==="mage"&&t.fx.brise)combo.push(["brise",t]);if(s.d&&u.key==="rodeuse"&&t.fx.feu)combo.push(["feu",t]);if(s.d&&u.key==="guerrier"&&t.fx.marque&&who("rodeuse"))combo.push(["marque",t]);
  if(s.fx&&!t.fx[s.fx]){t.fx[s.fx]=3;if(s.fx==="gel")t.next+=(t.boss?25:50)/t.spd;pop(t,FXN[s.fx],"st")}}
 cards();order();
 for(const[k,t]of combo.slice(0,2)){if(t.hp<=0)continue;delete t.fx[k];await sleep(.12);SND.combo();stats.combo++;
  if(k==="brise"){say("Combo : Éclat arcanique","combo");circle(feet(t),"#c9a0ff",1.8,.8);await sleep(.3);boom(mid(t),"#c9a0ff",2);column(feet(t),"#a93dff",1,6,.4);damage(u,t,30,{big:1,col:"#c9a0ff"})}
  if(k==="feu"){say("Combo : Flèche ardente","combo");circle(feet(t),"#ff8a3c",2.6,.8);await sleep(.3);for(const x of alive("foe")){boom(mid(x),"#ff8a3c",1.8);column(feet(x),"#ff5a1e",1,4,.5)}for(const x of alive("foe"))damage(u,x,18,{big:1,col:"#ff8a3c"})}
  if(k==="marque"){const r=who("rodeuse");say("Combo : Tir d'exécution","combo");r.busy=true;await pose(r,.2,DRAW);pose(r,.05,LOOSE);await arrow(bowAt(r),mid(t),{glowC:"#ff5a7a"});boom(mid(t),"#ff5a7a",1.5);damage(r,t,28,{big:1,col:"#ff5a7a"});await pose(r,.15,{});r.busy=false}
  await sleep(.25)}
 return sum}

/* ---------- Tour d'un ennemi et défense active ---------- */
let act=null,lock=0;const stats={hits:0,par:0,perf:0,dod:0,combo:0};
function press(kind){ // appelée au moment exact de l'appui
 if(!act||act.def||act.done||paused||T<lock)return;const d=act.I-T,win=kind==="parade"?PARRY:DODGE;
 if(d>1.2)return;if(d<=win&&d>=-GRACE){act.def={kind,perfect:kind==="parade"&&Math.abs(d)<=PERFECT};if(kind==="esquive")hop(act.on);else for(const t of act.on)pose(t,.05,{arm:-1.5,er:-1.3,rz:.1,arl:-1.5,el:-1.3,lz:-.1,lean:-.12})}
 else{lock=T+.4;for(const t of act.on)pop(t,"Trop tôt","st")}}
const hop=L=>{SND.dodge();for(const t of L){t.busy=true;const p=t.r.root.position,x=p.x;run(.42,k=>{p.x=x-Math.sin(k*Math.PI)*1.05;p.y=Math.sin(k*Math.PI)*.45;t.r.body.rotation.x=-Math.sin(k*Math.PI)*.4}).then(()=>{t.r.body.rotation.x=t.rest.lean;t.busy=false})}};
function defend(){ // résout l'impact, avec une courte tolérance pour les appuis tardifs
 const a=act;if(!a||a.done||T<a.I+(a.def?0:GRACE))return;a.done=true;const d=a.def;
 for(const t of a.on){stats.hits++;t.ring.hidden=true;
  if(!d){a.seq.clean=false;damage(a.by,t,a.d,{big:a.d>30})}
  else if(d.kind==="esquive"){a.seq.clean=false;stats.dod++;pop(t,"Esquive","good")}
  else{stats.par++;t.bonus=Math.min(2,t.bonus+1);burst(mid(t).add(V(.5,.2,.2)),d.perfect?"#fff6b0":"#bfe6ff",d.perfect?34:14,d.perfect?8:5);wave(mid(t).add(V(.4,.1,.2)),d.perfect?"#fff2a0":"#d6f0ff",d.perfect?3.4:1.8);
   if(d.perfect){stats.perf++;SND.perfect();slow(.05,.17);shake=.16;pop(t,"Parade parfaite","big");flash()}else{SND.parry();slow(.1,.07);pop(t,"Parade","good")}
   setTimeout(()=>t.hp>0&&!t.busy&&pose(t,.15,{}),260)}}
 cards();a.ok()}
async function foeTurn(u,g){
 const D=FOES[u.key];if(u.fx.feu){damage(null,u,(u.boss?14:9)*(1+.07*(P.lvl-1)),{col:"#ff7a2e"});column(feet(u),"#ff7a2e",.6,2.4,.4);if(u.hp<=0){await sleep(.5);return}await sleep(.35)}
 for(const k in u.fx)if(--u.fx[k]<=0)delete u.fx[k];cards();
 const L=D.at.filter(a=>!a.late||u.hp<u.max/2),a=L[Math.random()*L.length|0],heroes=alive("hero"),war=heroes.find(h=>h.guard),t=a.all?null:war||heroes[Math.random()*heroes.length|0];
 const on=()=>a.all?alive("hero"):[t];u.busy=true;say(a.n+(a.all?" (tous)":""),"foe");$("#defs").hidden=false;if(!seen){seen=true;await tutorial();if(g!==gen)return}
 if(a.all){focus(-1.4,1.12);await go(u,.9,0,.4)}else{focus(t.home.x+1.2,1.4);await go(u,t.home.x+(u.boss?2.35:1.5),t.home.z+.05,.4)}
 const seq={clean:true};
 for(const w of a.w){const L=on().filter(x=>x.hp>0);if(!L.length)break;await new Promise(ok=>{
   act={by:u,on:L,d:a.d*(u.boss&&u.hp<u.max/2?1.12:1),I:T+w,seq,ok};const y=a.all?.7:0;
   // L'élan prend presque toute la durée ; le coup part dans les 0,13 dernières secondes.
   pose(u,w*.55,{arm:-2.6,arl:u.key==="golem"||a.all?-2.6:-.6,lean:-.38,dy:y,turn:-.35},"out").then(()=>sleep(w*.45-.13)).then(()=>pose(u,.13,{arm:-.5,arl:-.6,lean:.62,turn:.3,dy:-.05},"in"))});
  if(g!==gen)return;if(a.all){shake=.25;burst(V(0,.2,.5),"#d9ad6c",18,5)}}
 act=null;$("#defs").hidden=true;units.forEach(x=>{if(x.ring)x.ring.hidden=true});await sleep(.15);
 // Tout parer déclenche une contre-attaque.
 if(seq.clean&&alive("hero").length){const c=a.all?alive("hero"):[t];say("Contre-attaque","combo");SND.combo();for(const h of c){h.busy=true;await pose(h,.12,UP1);await pose(h,.08,DN1,"in");if(u.hp>0){slash(mid(u),HEROES[h.key].c,-.6,1.5);damage(h,u,a.all?14:26,{big:1})}await pose(h,.12,{});h.busy=false}}
 await pose(u,.15,{});if(u.hp>0)await go(u,u.home.x,u.home.z,.38);u.busy=false}
const tutorial=()=>new Promise(ok=>panel(`<h2>Défends-toi au bon moment</h2><p>Quand un monstre frappe, un cercle se referme sur ton héros. Appuie quand il touche le héros.</p><p><b>E : parade.</b> Difficile, mais donne 1 PA au prochain tour. Si tu pares tous les coups, ton héros contre-attaque.</p><p><b>Espace : esquive.</b> Plus facile, mais ne rapporte rien.</p>`,"J'ai compris",ok));

/* ---------- Combat et écrans ---------- */
function panel(html,btn,ok,alt){paused=true;const p=$("#panel");p.innerHTML=`<div>${html}<div class="btns"><button class="end" id="ok">${btn}</button>${alt?`<button id="alt">${alt[0]}</button>`:""}</div></div>`;p.hidden=false;const close=f=>()=>{wake();p.hidden=true;paused=false;f()};$("#ok").onclick=close(ok);if(alt)$("#alt").onclick=close(alt[1]);$("#ok").focus({preventScroll:true})}
function clear(){gen++;tw.clear();act=null;choice=null;now=null;$("#menu").hidden=$("#defs").hidden=true;for(const u of units){sc.remove(u.r.root);u.el?.remove();u.ring?.remove()}units=[];party=[]}
function setup(n){
 clear();stage=n;items={potion:3,plume:1};$("#camp").hidden=$("#home").hidden=true;ui.classList.remove("camping");place(false);const F=FIGHTS[n];
 party=Object.keys(HEROES).map(k=>{const u=spawn("hero",k,HEROES[k].at);u.ring=document.createElement("div");u.ring.className="ring";u.ring.hidden=true;ui.append(u.ring);return u});
 const L=F.f.map(([k,x,z])=>{const u=spawn("foe",k,[x,z],F);u.el=document.createElement("button");u.el.className="plate";u.el.innerHTML=`<b>${u.n}</b><span class="hp"><i></i></span><small></small>`;u.el.onclick=()=>target(u);u.el.onpointerenter=()=>{if(choice?.id&&SKILLS[choice.id].t==="foe")aim(u)};ui.append(u.el);return u});
 units=[...party,...L];for(const u of units)u.next=100/u.spd*(.7+Math.random()*.3);cards();order()}
async function battle(n){
 setup(n);const g=gen;say(FIGHTS[n].n,"combo");focus(0,1);await sleep(1.1);if(g!==gen)return;
 for(;;){now=units.filter(u=>u.hp>0).sort((a,b)=>a.next-b.next)[0];const u=now;u.next+=100/u.spd;order();cards();
  await(u.team==="hero"?heroTurn(u,g):foeTurn(u,g));if(g!==gen)return;focus(0,1);await sleep(.25);if(g!==gen)return;
  if(!alive("hero").length){await sleep(.6);if(g===gen)lose();return}if(!alive("foe").length){if(g===gen)await win(g);return}}}
const recap=()=>`<ul><li><b>${stats.par}</b> parades, dont ${stats.perf} parfaites</li><li><b>${stats.dod}</b> esquives</li><li><b>${stats.combo}</b> combos</li></ul>`;
function addXp(x){const a=P.lvl;if(P.lvl<MAXLVL){P.xp+=x;while(P.lvl<MAXLVL&&P.xp>=xpFor(P.lvl)){P.xp-=xpFor(P.lvl);P.lvl++;for(const k in P.h)P.h[k].pts+=PTS}if(P.lvl===MAXLVL)P.xp=0}return P.lvl-a}
function lootFor(n,first){const miss=t=>Object.keys(ITEMS).filter(i=>!P.bag.includes(i)&&(!t||ITEMS[i].tier===t)),mix=a=>a.map(x=>[Math.random(),x]).sort((p,q)=>p[0]-q[0]).map(x=>x[1]),out=[];
 // La première victoire donne deux pièces par classe ; refaire un combat en donne une.
 if(first)for(const k in HEROES)out.push(...mix(miss(FIGHTS[n].tier)).filter(i=>ITEMS[i].c===k).slice(0,2));if(!out.length){const l=mix(miss(FIGHTS[n].tier).concat(n>1?miss(1):[]));if(l[0])out.push(l[0])}return out}
async function win(g){now=null;cards();SND.win();say("Victoire","combo");focus(-3.6,1.3);for(const u of alive("hero")){u.busy=true;pose(u,.35,WINPOSE[u.key])}await sleep(1.6);if(g!==gen)return;
 const first=stage>=P.done,x=Math.round(FIGHTS[stage].xp*(first?1:.6)),got=lootFor(stage,first);P.bag.push(...got);if(first)P.done=stage+1;const up=addXp(x);save();
 panel(`<h2>${stage===FIGHTS.length-1?"Le gardien est vaincu":"Victoire"}</h2>${recap()}<p><b>+${x} XP.</b>${up?` Ton équipe passe au niveau ${P.lvl} : ${PTS*up} points de sort pour chaque héros.`:""}</p>${got.length?`<p>Équipement trouvé :</p><div class="got">${got.map(i=>`<span style="--c:${HEROES[ITEMS[i].c].c}">${ITEMS[i].n}</span>`).join("")}</div>`:""}`,"Retour à la taverne",()=>{P.sel=Math.min(P.done,FIGHTS.length-1);camp()})}
const lose=()=>{const up=addXp(Math.round(FIGHTS[stage].xp*.25));save();panel(`<h2>Ton équipe est à terre</h2>${recap()}<p>${up?`Tu passes quand même au niveau ${P.lvl}. `:""}Astuce : équipe tes héros, apprends des sorts à la taverne, et commence par l'esquive, plus facile que la parade.</p>`,"Retour à la taverne",()=>camp(),["Réessayer",()=>begin(stage)])};
function begin(n){for(const k in stats)stats[k]=0;battle(n)}

/* ---------- Progression sauvegardée dans ce navigateur ---------- */
const KEY="trio-partie-1",fresh=()=>({v:1,lvl:1,xp:0,done:0,sel:0,bag:["epee","baton","arc"],h:Object.fromEntries(Object.entries(HEROES).map(([k,h])=>[k,{eq:{},known:{[h.sk[0]]:1},bar:[h.sk[0]],pts:PTS}]))});
function clean(o){const g=fresh(),int=(v,a,b)=>Math.min(b,Math.max(a,Math.floor(+v)||0));if(o?.v!==1)return g;g.lvl=int(o.lvl,1,MAXLVL);g.xp=int(o.xp,0,xpFor(g.lvl)-1);g.done=int(o.done,0,FIGHTS.length);g.sel=int(o.sel,0,Math.min(g.done,FIGHTS.length-1));
 if(Array.isArray(o.bag))g.bag=[...new Set([...g.bag,...o.bag])].filter(i=>Object.hasOwn(ITEMS,i));
 for(const k in g.h){const a=o.h?.[k],b=g.h[k];if(!a)continue;b.pts=int(a.pts,0,99);for(const s in SLOTS){const i=a.eq?.[s];if(g.bag.includes(i)&&ITEMS[i].c===k&&ITEMS[i].s===s)b.eq[s]=i}for(const s of HEROES[k].sk){const n=int(a.known?.[s],0,MAXRANK);if(n)b.known[s]=n}if(Array.isArray(a.bar)){const l=[...new Set(a.bar)].filter(s=>b.known[s]).slice(0,BAR);if(l.length)b.bar=l}}return g}
let P=fresh();const save=()=>keepOpt(KEY,JSON.stringify(P));

/* ---------- La taverne : accueil, quêtes, équipement, sorts ---------- */
let who1="guerrier",tab="home";const ADVICE=[1,2,3,4,6],GAP=2.9;
const BON={atk:v=>`+${v} % dégâts`,pv:v=>`+${v} PV`,vit:v=>`+${String(v).replace(".",",")} vitesse`,def:v=>`-${v} % dégâts reçus`},bonus=i=>Object.keys(BON).filter(k=>i[k]).map(k=>BON[k](i[k])).join(", ");
function frame(){const wide=W>900,vis=2*Math.tan(38*Math.PI/360)*12.6*Math.max(1,1.62/cam.aspect);if(tab==="home")return focus(0,wide?1.22:1.4,wide?1.75:.4);
 if(tab==="quest"){const k=wide?1.7:1.3;return focus(wide?vis*cam.aspect/k*.22:0,k,wide?2.3:-.6)}
 const u=units.find(x=>x.key===who1);if(!u)return;const k=wide?2.05:1.5;focus(u.home.x+(wide?vis*cam.aspect/k*.23:0),k,wide?1.5:-1.9)}
function camp(t="home"){
 clear();tab=t;place(true);ui.classList.add("camping");party=Object.keys(HEROES).map((k,i)=>spawn("hero",k,[(i-1)*GAP,i===1?-.3:.4]));units=[...party];for(const u of units)u.r.root.rotation.y=.35;open1(t)}
function open1(t){tab=t;const h=t==="home";$("#home").hidden=!h;$("#camp").hidden=h;frame();if(h)home();else if(t==="quest")quests();else draw()}
function home(){
 const pts=Object.values(P.h).reduce((s,h)=>s+h.pts,0),need=xpFor(P.lvl),n=Math.min(P.done,FIGHTS.length-1),fresh1=P.bag.filter(i=>{const h=P.h[ITEMS[i].c];return!h.eq[ITEMS[i].s]}).length;
 $("#home").innerHTML=`<div class="sign"><h1>Project Trio</h1><p>La taverne du Croissant</p></div>
 <nav><button class="end big" id="n-quest"><b>Lancer un combat</b><span>${P.done>=FIGHTS.length?"Toutes les quêtes sont ouvertes":`Prochaine quête : ${FIGHTS[n].n}`}</span></button>
 <button class="big" id="n-eq"><b>Équipement</b><span>${fresh1?`${fresh1} pièce${fresh1>1?"s":""} à essayer`:"Changer les pièces et l'apparence"}</span></button>
 <button class="big" id="n-so"><b>Sorts</b><span>${pts?`${pts} point${pts>1?"s":""} à dépenser`:"Choisir les sorts du combat"}</span></button></nav>
 <div class="lvl"><b>Niveau ${P.lvl}</b><span class="hp"><i style="width:${P.lvl===MAXLVL?100:P.xp/need*100}%"></i></span><span>${P.lvl===MAXLVL?"maximum":`${P.xp} / ${need} XP`}</span></div>
 <div class="mini"><button id="all">Mode essai : tout débloquer</button><button id="zero">Recommencer à zéro</button></div>`;
 for(const t of["quest","eq","so"])$("#n-"+t).onclick=()=>{wake();SND.ui();open1(t);$("#leave").focus({preventScroll:true})};
 const twice=(id,t,f)=>{let k=0;$(id).onclick=e=>{if(!k){k=1;e.target.textContent=t;return}f();save();camp()}};
 twice("#all","Confirmer : niveau 10 et tout l'équipement",()=>{const d=MAXLVL-P.lvl;P.lvl=MAXLVL;P.xp=0;P.done=FIGHTS.length;P.bag=Object.keys(ITEMS);for(const k in P.h)P.h[k].pts+=d*PTS});twice("#zero","Confirmer : tout effacer",()=>{P=fresh()})}
const goHome=()=>{SND.ui();open1("home");$("#n-quest").focus({preventScroll:true})};
function quests(){
 $("#camp").innerHTML=`<div class="bar1"><button id="leave">Retour</button><h2>Tableau des quêtes</h2></div><div class="page" id="page">${FIGHTS.map((f,i)=>{const o=i<=P.done,m=[...new Set(f.f.map(x=>x[0]))].map(k=>{const c=f.f.filter(x=>x[0]===k).length;return(c>1?c+" × ":"")+FOES[k].n}).join(", ");return`<section class="quest ${o?"":"shut"}"><div><h3>${f.n}</h3><p>${o?m:"Termine la quête précédente pour l'ouvrir."}</p>${o?`<p class="rank">Niveau conseillé : ${ADVICE[i]}. ${i<P.done?`Déjà réussie, +${Math.round(f.xp*.6)} XP`:`+${f.xp} XP et 6 pièces d'équipement`}</p>`:""}</div>${o?`<button class="${i===Math.min(P.done,FIGHTS.length-1)?"end":""}" data-q="${i}" id="q-${i}">${i<P.done?"Refaire":"Partir"}</button>`:""}</section>`}).join("")}</div><p class="tip">Pense à équiper tes héros et à dépenser tes points de sort avant de partir.</p>`;
 $("#leave").onclick=goHome;$("#camp").querySelectorAll("[data-q]").forEach(b=>b.onclick=()=>{wake();P.sel=+b.dataset.q;save();begin(P.sel)})}
function dress(){const o=units.find(x=>x.key===who1);sc.remove(o.r.root);o.r.root.traverse(m=>{if(m.geometry&&!Object.values(G).includes(m.geometry))m.geometry.dispose()});const u=spawn("hero",who1,[o.home.x,o.home.z]);u.r.root.rotation.y=.35;units[units.indexOf(o)]=u;party=[...units];burst(mid(u),"#fff3c0",22,4,.07);wave(mid(u),HEROES[who1].c,1.6);u.busy=true;const y=.35;run(.5,k=>{u.r.root.rotation.y=y+(1-k)*-3},"out").then(()=>{u.busy=false})}
function draw(){
 const h=P.h[who1],s=statsOf(who1),b=HEROES[who1],C=$("#camp"),need=xpFor(P.lvl);
 C.innerHTML=`<div class="bar1"><button id="leave">Retour</button><h2>${tab==="eq"?"Équipement":"Sorts"}</h2><button id="swap">${tab==="eq"?`Voir les sorts${h.pts?` (${h.pts})`:""}`:"Voir l'équipement"}</button></div><div class="tabs heroes">${Object.keys(HEROES).map(k=>`<button data-h="${k}" id="h-${k}" aria-pressed="${k===who1}" style="--c:${HEROES[k].c}">${HEROES[k].n}${P.h[k].pts?`<i title="points à dépenser">${P.h[k].pts}</i>`:""}</button>`).join("")}</div>
 <div class="lvl"><b>Niveau ${P.lvl}</b><span class="hp"><i style="width:${P.lvl===MAXLVL?100:P.xp/need*100}%"></i></span><span>${P.lvl===MAXLVL?"maximum":`${P.xp} / ${need} XP`}</span></div>
 <dl><div><dt>PV</dt><dd>${s.hp}</dd></div><div><dt>Dégâts</dt><dd>× ${s.atk.toFixed(2).replace(".",",")}</dd></div><div><dt>Vitesse</dt><dd>${String(s.spd).replace(".",",")}</dd></div><div><dt>Protection</dt><dd>${Math.round(s.def*100)} %</dd></div></dl>
 <div class="page" id="page">${tab==="eq"?Object.keys(SLOTS).map(q=>`<section><h3>${SLOTS[q]}</h3><div class="opts2">${Object.values(ITEMS).filter(i=>i.c===who1&&i.s===q).map(i=>P.bag.includes(i.id)?`<button data-i="${i.id}" id="i-${i.id}" aria-pressed="${h.eq[q]===i.id}"><b>${i.n}</b><span>${bonus(i)}</span></button>`:`<div class="lock"><b>${i.n}</b><span>À trouver en combat</span></div>`).join("")}</div></section>`).join("")
 :`<p class="tip">Quatre sorts au maximum partent au combat. Améliorer un sort le rend 20 % plus fort.</p>${b.sk.map(q=>{const k=SKILLS[q],n=h.known[q]||0,on=h.bar.includes(q),up=k.guard?1:k.d||k.heal?MAXRANK:1;return`<section class="skill"><div><h3>${k.n} <small>${k.pa} PA</small></h3><p>${k.txt}</p><p class="rank">${n?up>1?`Rang ${n} sur ${up}`:"Appris":"Pas encore appris"}</p></div><div class="do">${n?`<button data-on="${q}" id="o-${q}" aria-pressed="${on}" ${!on&&h.bar.length>=BAR||on&&h.bar.length===1?"disabled":""}>${on?"Choisi":"Choisir"}</button>`:""}${n<up?`<button data-up="${q}" id="u-${q}" class="buy" ${h.pts?"":"disabled"}>${n?"Améliorer":"Apprendre"} (1 pt)</button>`:""}</div></section>`}).join("")}`}</div>`;
 const again=id=>{const y=$("#page").scrollTop;save();draw();$("#page").scrollTop=y;document.getElementById(id)?.focus({preventScroll:true})},on=(q,f)=>C.querySelectorAll(q).forEach(e=>e.onclick=()=>{wake();SND.ui();f(e)});
 on("[data-h]",e=>{who1=e.dataset.h;frame();again(e.id)});$("#leave").onclick=goHome;$("#swap").onclick=()=>{open1(tab==="eq"?"so":"eq");$("#swap").focus({preventScroll:true})};
 on("[data-i]",e=>{const i=ITEMS[e.dataset.i];if(h.eq[i.s]===i.id)delete h.eq[i.s];else h.eq[i.s]=i.id;SND.parry();dress();again(e.id)});
 on("[data-on]",e=>{const q=e.dataset.on;if(h.bar.includes(q)){if(h.bar.length>1)h.bar=h.bar.filter(x=>x!==q)}else if(h.bar.length<BAR)h.bar.push(q);again(e.id)});
 on("[data-up]",e=>{const q=e.dataset.up;if(!h.pts)return;h.pts--;h.known[q]=(h.known[q]||0)+1;if(h.known[q]===1&&h.bar.length<BAR)h.bar.push(q);SND.heal();again(e.id)});
}

/* ---------- Commandes ---------- */
addEventListener("keydown",e=>{if(e.ctrlKey||e.metaKey||e.altKey)return;const k=e.key.toLowerCase();if(!$("#panel").hidden)return;if(inn.visible){if(k==="escape"&&tab!=="home")goHome();return}
 if(act||!$("#defs").hidden){if(k==="e"||k===" "){e.preventDefault();if(!e.repeat)press(k==="e"?"parade":"esquive")}return}
 if(!choice)return;const s=choice.id&&SKILLS[choice.id];
 if(k==="escape")back();else if(k==="f"&&!s)answer(null);else if(/^[1-9]$/.test(k)){if(s){const t=pool(s)[k-1];if(t)target(t)}else{const L=[...now.bar,"potion","plume"];if(L[k-1])pick(L[k-1])}}
 else if(s&&k.startsWith("arrow")){e.preventDefault();const p=pool(s),i=p.indexOf(choice.t);aim(p[(i+(k==="arrowright"||k==="arrowdown"?1:p.length-1))%p.length])}
 else if(s&&k==="enter"&&!(document.activeElement?.closest("#menu"))){e.preventDefault();target(choice.t)}});
for(const[id,k]of[["#bpar","parade"],["#besq","esquive"]])$(id).onpointerdown=e=>{e.preventDefault();press(k)};
canvas.onpointerdown=e=>{if(inn.visible&&tab!=="quest"){for(const u of units){const p=u.r.root.position,[x,y]=project(p.x,1.3,p.z),[,t]=project(p.x,2.6,p.z);if(Math.abs(x-e.clientX)<(y-t)*.55&&Math.abs(y-e.clientY)<(y-t)*1.1){wake();who1=u.key;open1(tab==="home"?"eq":tab);return}}return}if(!choice?.id)return;let b=null;for(const t of pool(SKILLS[choice.id])){const p=t.r.root.position,[x,y]=project(p.x,t.h*.5,p.z),d=Math.hypot(x-e.clientX,y-e.clientY);if(d<120&&(!b||d<b.d))b={d,t}}if(b)target(b.t)};
const label=()=>{$("#snd").textContent=mute?"Son : non":"Son : oui";$("#aid").textContent=aid?"Cercle : oui":"Cercle : non"},keepOpt=(k,v)=>{try{localStorage.setItem(k,v)}catch{}};
$("#snd").onclick=e=>{mute=!mute;keepOpt("trio-muet",mute?"1":"0");label();e.target.blur()};$("#aid").onclick=e=>{aid=!aid;keepOpt("trio-aide",aid?"1":"0");label();e.target.blur()};label();
document.addEventListener("visibilitychange",()=>{if(document.hidden)ac?.suspend();else if(ac)ac.resume()});
addEventListener("resize",()=>{if(inn.visible)frame()});
let ready=false;function boot(d){if(ready)return;ready=true;let o=d&&d.P;if(!o)try{o=JSON.parse(localStorage.getItem(KEY))}catch{}P=clean(o);
 $("#panel").hidden=true;camp();Object.assign(camAt,camTo);last=performance.now();requestAnimationFrame(tick)}
const hot=window.claude?.hot;hot?.snapshot?.(()=>({P}));if(hot?.ready)hot.ready(boot);else boot(hot?.data);
window.trio={get act(){return act},get T(){return T},get choice(){return choice},get now(){return now},get units(){return units},get tab(){return tab},get P(){return P},set P(v){P=clean(v)},stats,press,begin,camp,perform,setup,step,view,focus,ITEMS,HEROES,manual(){auto=false}};
