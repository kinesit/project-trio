// Modèles 3D faits de formes simples, rendus en aplats (toon) avec un contour noir.
const V=(x,y,z)=>new THREE.Vector3(x,y,z);
const ramp=(()=>{const t=new THREE.DataTexture(new Uint8Array([120,190,255]),3,1,THREE.RedFormat);t.minFilter=t.magFilter=THREE.NearestFilter;t.needsUpdate=true;return t})();
const mats={},mat=(c,o={})=>mats[c+JSON.stringify(o)]??=new THREE.MeshToonMaterial({color:c,gradientMap:ramp,...o});
const glow=c=>mats["g"+c]??=new THREE.MeshBasicMaterial({color:c});
const ink=w=>mats["i"+w]??=new THREE.ShaderMaterial({side:THREE.BackSide,uniforms:{w:{value:w}},
 vertexShader:"uniform float w;void main(){vec4 p=modelViewMatrix*vec4(position,1.);p.xyz+=normalize(normalMatrix*normal)*w;gl_Position=projectionMatrix*p;}",fragmentShader:"void main(){gl_FragColor=vec4(.09,.04,.13,1.);}"});
const G={ball:new THREE.SphereGeometry(1,24,18),cyl:new THREE.CylinderGeometry(1,1,1,20),cone:new THREE.ConeGeometry(1,1,20),cap:new THREE.CapsuleGeometry(1,1,6,16),box:new THREE.BoxGeometry(1,1,1),ring:new THREE.TorusGeometry(1,.12,8,28),rock:new THREE.DodecahedronGeometry(1,0)};
// add(parent, forme, couleur, [position], [échelle], [rotation], épaisseur du contour)
function add(p,g,c,pos=[0,0,0],s=[1,1,1],r=[0,0,0],w=.022){
 const m=new THREE.Mesh(typeof g==="string"?G[g]:g,typeof c==="object"?c:mat(c));m.position.set(...pos);m.scale.set(...(Array.isArray(s)?s:[s,s,s]));m.rotation.set(...r);m.castShadow=true;m.receiveShadow=true;
 if(w)m.add(new THREE.Mesh(m.geometry,ink(w)));p.add(m);return m}
const grp=(p,x=0,y=0,z=0)=>{const g=new THREE.Group();g.position.set(x,y,z);p.add(g);return g};
const lathe=pts=>new THREE.LatheGeometry(pts.map(([x,y])=>new THREE.Vector2(x,y)),24);
function eyes(p,y,z,dx=.16,s=.09,c="#1a0f22"){for(const k of[-1,1]){add(p,"ball","#ffffff",[dx*k,y,z],[s,s*1.35,s*.5],[0,0,0],.012);add(p,"ball",c,[dx*k,y-.01,z+s*.34],[s*.55,s*.85,s*.3],[0,0,0],0);add(p,"ball",glow("#ffffff"),[dx*k+s*.2,y+s*.4,z+s*.6],s*.17,[0,0,0],0)}}
/* ---------- Héros : style manga d'après l'image du guerrier de Yacine ---------- */
const canvasTex=(w,h,draw)=>{const c=document.createElement("canvas");c.width=w;c.height=h;draw(c.getContext("2d"),w,h);const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.wrapS=THREE.RepeatWrapping;t.anisotropy=4;return t};
const cloth=(map,side=THREE.FrontSide)=>new THREE.MeshToonMaterial({map,gradientMap:ramp,side});
const MOTIF={
 fleur(x,s){for(let i=0;i<5;i++){x.save();x.rotate(i*Math.PI*.4);x.beginPath();x.moveTo(0,-s*.12);x.bezierCurveTo(s*.55,-s*.5,s*.35,-s*1.05,s*.1,-s);x.lineTo(0,-s*.82);x.lineTo(-s*.1,-s);x.bezierCurveTo(-s*.35,-s*1.05,-s*.55,-s*.5,0,-s*.12);x.fill();x.restore()}},
 lune(x,s){x.beginPath();x.arc(0,0,s*.9,.6,5.2);x.arc(s*.34,-s*.12,s*.62,4.9,.85,true);x.fill()},
 feuille(x,s){x.beginPath();x.moveTo(0,-s);x.quadraticCurveTo(s*.8,-s*.1,0,s);x.quadraticCurveTo(-s*.8,-s*.1,0,-s);x.fill()}};
// Tissu du manteau : couleur vive en haut, sombre en bas, vagues et motifs clairs.
const coatTex=(top,low,ink,motif,seed=3)=>canvasTex(1024,512,(x,w,h)=>{let s=seed;const R=()=>(s=(s*16807)%2147483647)/2147483647;for(let i=0;i<9;i++)R();
 x.fillStyle=top;x.fillRect(0,0,w,h);x.fillStyle=low;x.beginPath();x.moveTo(0,h);x.lineTo(0,h*.6);for(let i=0;i<8;i++)x.bezierCurveTo((i+.35)*w/8,h*(i%2?.5:.56),(i+.6)*w/8,h*(i%2?.72:.66),(i+1)*w/8,h*.6);x.lineTo(w,h);x.fill();
 x.strokeStyle=ink;x.lineCap=x.lineJoin="round";for(let k=0;k<12;k++){const a=(k%6)*w/6+(k>5?90:10),b=h*(k>5?.9:.71)+R()*14;x.lineWidth=k%2?15:11;x.beginPath();x.moveTo(a,b);x.bezierCurveTo(a+35,b-34,a+75,b-30,a+72,b-4);x.bezierCurveTo(a+68,b+22,a+28,b+8,a+36,b+30);x.bezierCurveTo(a+44,b+46,a+100,b+6,a+150,b+22);x.stroke()}
 x.fillStyle=ink;for(let k=0;k<26;k++){x.save();x.translate((k*.618%1)*w,h*(.08+R()*.86));x.rotate(R()*6);MOTIF[motif](x,k%3?15+R()*8:34);x.restore()}});
const wrapTex=canvasTex(64,128,(x,w,h)=>{x.fillStyle="#f3f1ec";x.fillRect(0,0,w,h);x.strokeStyle="#24222b";x.lineWidth=9;for(let i=-1;i<5;i++){x.beginPath();x.moveTo(0,i*32);x.lineTo(w,i*32+30);x.moveTo(w,i*32+10);x.lineTo(0,i*32+40);x.stroke()}});
// Coque de tissu ouverte devant. gap : demi-ouverture ; v : partie de la texture utilisée ; jag : ourlet en pointes.
const openLathe=(pts,gap,v=[0,1],jag=0)=>{const g=new THREE.LatheGeometry(pts.map(([x,y])=>new THREE.Vector2(x,y)),40,gap,Math.PI*2-gap*2),p=g.attributes.position,u=g.attributes.uv,a=pts[0][1],b=pts.at(-1)[1];for(let i=0;i<p.count;i++){const k=(p.getY(i)-a)/(b-a);u.setY(i,v[0]+k*(v[1]-v[0]));if(jag&&k<.45)p.setY(i,p.getY(i)-Math.abs(Math.sin(Math.atan2(p.getX(i),p.getZ(i))*2.5))*jag*(1-k/.45))}g.computeVertexNormals();return g};
function shell(p,pts,gap,tex,lining,v,jag){const g=openLathe(pts,gap,v,jag);add(p,g,typeof tex==="string"?tex:cloth(tex),[0,0,0],1,[0,0,0],.013);const m=add(p,g,mat(lining,{side:THREE.BackSide}),[0,0,0],[.965,1,.965],[0,0,0],0);m.castShadow=false}
G.lock=(()=>{const g=new THREE.ConeGeometry(1,1,12,7),p=g.attributes.position;for(let i=0;i<p.count;i++){const k=p.getY(i)+.5,f=1+.55*Math.sin(k*2.6);p.setXYZ(i,p.getX(i)*f+k*k*.9,p.getY(i),p.getZ(i)*f)}g.computeVertexNormals();return g})();
function spike(p,dir,len,wide,c,from=[0,0,0],bend=0){const d=V(...dir).normalize(),m=add(p,"lock",c,[from[0]+d.x*len*.5,from[1]+d.y*len*.5,from[2]+d.z*len*.5],[wide,len,wide*.62],[0,0,0],.011);m.quaternion.setFromUnitVectors(V(0,1,0),d);m.rotateY(bend);return m}
// Ruban (écharpe, cheveux) qui flotte ; sway() le déforme à chaque image.
function ribbon(p,c,edge,o){const g=new THREE.PlaneGeometry(1,1,16,2),t=canvasTex(128,32,(x,w,h)=>{x.fillStyle=c;x.fillRect(0,0,w,h);x.fillStyle=edge;x.fillRect(0,0,w,2.5);x.fillRect(0,h-2.5,w,2.5);x.fillRect(w-2,0,2,h);x.globalAlpha=.35;x.fillRect(0,h*.55,w,3)});
 const m=new THREE.Mesh(g,cloth(t,THREE.DoubleSide));m.castShadow=true;m.frustumCulled=false;p.add(m);return{m,...o}}
function sway(r,t){for(const b of r.tails||[]){const a=b.m.geometry.attributes.position,n=17;for(let j=0;j<3;j++)for(let i=0;i<n;i++){const k=i/16,w=b.w*(.55+.6*Math.sin(Math.min(1,k*1.5)*1.57))*(k>.9?1-(k-.9)*5*(j===1?.2:1):1),f=Math.sin(t*3.1+b.ph-k*5)*.13*k*b.l;
  a.setXYZ(j*n+i,b.x+b.sx*k*b.l+f*.5,b.y+(b.rise||0)*Math.sin(k*2.4)*b.l-b.drop*k*k*b.l+f+(1-j)*w*.5,b.z-k*b.l)}a.needsUpdate=true;b.m.geometry.computeVertexNormals()}
 if(r.flame){r.flame.parent.getWorldQuaternion(r.flame.quaternion);r.flame.quaternion.invert()}if(r.flame)r.flame.children.forEach((c,i)=>{c.scale.y=c.userData.h*(1+.3*Math.sin(t*9+i*2));c.position.x=c.userData.x+Math.sin(t*7+i)*.012});if(r.halo)r.halo.rotation.z=t*1.6}
const NOIR="#2b2933",BRONZE="#b8926a";
const EPIS=[[[-.35,1,.1],.34,.085,[-.05,.33,0]],[[.05,1,-.1],.36,.09,[0,.34,-.03]],[[.45,1,0],.33,.085,[.07,.32,0]],[[.95,.65,-.1],.34,.085,[.1,.28,-.02]],[[-.95,.6,-.1],.32,.085,[-.1,.28,-.02]],[[1,.1,-.15],.3,.08,[.11,.22,-.03]],[[-1,.05,-.15],.29,.08,[-.11,.22,-.03]],[[.2,.75,-1],.38,.09,[.03,.28,-.1]],[[-.45,.6,-1],.36,.09,[-.05,.27,-.1]],[[.6,.2,-1],.36,.09,[.06,.22,-.1]],[[-.2,.05,-1],.36,.09,[-.03,.2,-.1]],[[.5,-.35,-.8],.27,.08,[.08,.16,-.1]],[[-.5,-.35,-.8],.27,.08,[-.08,.16,-.1]],
 [[-.75,-.75,.4],.27,.062,[-.1,.34,.12]],[[-.3,-1,.42],.24,.06,[-.06,.37,.13]],[[.12,-1,.4],.21,.055,[.01,.38,.14]],[[.55,-1,.35],.25,.06,[.08,.36,.12]],[[.95,-.8,.15],.28,.062,[.13,.33,.07]],[[-.98,-.85,.05],.27,.062,[-.13,.3,.05]],[[-.25,.7,.75],.24,.075,[-.03,.33,.07]],[[.4,.65,.7],.24,.075,[.05,.33,.07]]];
const LOOK={
 tavernier:{skin:"#e3a27c",iris:"#5a3a20",hair:"#6b4128",brow:"#4a2a18",pants:"#4a3a32",shirt:"#d9c7a4"}, // le héros sans aucun équipement
 guerrier:{skin:"#f3cdb2",iris:"#a3202b",hair:"#f7f6fa",brow:"#a9a5b4",pants:"#35323e",shirt:"#a02634"},
 mage:{skin:"#f1cfb8",iris:"#6a4fc0",hair:"#e6e0f6",brow:"#9d92bd",pants:"#3a3352",shirt:"#5a4494"},
 rodeuse:{skin:"#f2c39b",iris:"#2fa866",hair:"#ee7430",brow:"#a8441a",pants:"#5a4636",shirt:"#3f8556"}};
const arcG=(R,t,a)=>new THREE.TorusGeometry(R,t,6,14,a);
// Corps nu d'équipement, avec coudes. Les pièces se greffent ensuite sur les groupes.
function body(key,eq){
 const o=LOOK[key],coat=eq.manteau?.tier===2,root=new THREE.Group(),b=grp(root,0,1.0,0),r={root,body:b,h:2.5,tails:[],o,foot:[],shin:[]};
 add(b,"ball",coat?NOIR:o.pants,[0,-.03,0],[.235,.14,.2],[0,0,0],.012);
 for(const k of[-1,1]){const l=grp(b,.13*k,0,0);r[k>0?"legL":"legR"]=l;l.rotation.z=.13*k;
  add(l,lathe([[.01,-.68],[.115,-.67],[.2,-.54],[.205,-.36],[.17,-.1],[.14,.08],[.01,.1]]),coat?NOIR:o.pants,[0,0,0],1,[0,0,0],.014);
  const s=grp(l,0,-.76,0),f=grp(l,0,-.93,.05);f.rotation.set(0,.25*k,-.13*k);r.shin.push(s);r.foot.push(f);if(0){add(s,"cyl",o.skin,[0,0,0],[.068,.26,.068],[0,0,0],.012);add(f,"ball",o.skin,[0,-.015,0],[.075,.055,.14],[0,0,0],.012)}}
 const t=r.torso=grp(b,0,0,0);add(t,lathe([[.01,-.06],[.2,-.05],[.185,.12],[.235,.42],[.22,.6],[.1,.72],[.01,.73]]),coat?NOIR:o.shirt,[0,0,0],[1,1,.8],[0,0,0],.014);
 for(const k of[-1,1]){const n=k>0?"L":"R",a=grp(t,.27*k,.6,0),e=grp(a,0,-.32,0);r["arm"+n]=a;r["fore"+n]=e;const c=coat?NOIR:o.skin;
  if(!coat)add(a,"ball",o.shirt,[0,-.03,0],[.1,.12,.1],[0,0,0],.012);add(a,"cap",c,[0,-.16,0],[.06,.12,.06],[0,0,0],.011);add(e,"cap",c,[0,-.16,0],[.055,.11,.055],[0,0,0],.011);add(e,"ball",coat?"#1f1d27":o.skin,[0,-.37,0],[.066,.085,.075],[0,0,0],.011)}
 const h=r.head=grp(t,0,.8,.01);h.scale.setScalar(1.18);add(h,"cyl",o.skin,[0,-.04,0],[.07,.2,.07],[0,0,0],0);add(h,"ball",o.skin,[0,.18,0],[.185,.215,.19],[0,0,0],.013);add(h,"ball",o.skin,[0,.13,.187],[.018,.02,.02],[0,0,0],.004);add(h,"box","#7a3a34",[0,.062,.172],[.06,.009,.02],[0,0,0],0);
 // Yeux : cils fins et sourcils courbes et légers, de la couleur des cheveux.
 for(const k of[-1,1]){const e=grp(h,.075*k,.185,.166);e.rotation.set(0,.36*k,.05*k);add(e,"ball","#ffffff",[0,0,0],[.054,.05,.018],[0,0,0],.003);add(e,"ball",o.iris,[-.004*k,-.002,.012],[.031,.043,.012],[0,0,0],0);add(e,"ball","#120d18",[-.004*k,-.002,.018],[.015,.023,.01],[0,0,0],0);add(e,"ball",glow("#ffffff"),[.008,.016,.026],.009,[0,0,0],0);
  add(e,arcG(.062,.0065,1.9),"#1a1420",[0,-.012,.012],[1,1,.8],[0,0,Math.PI/2-.95],0);add(e,arcG(.1,.0065,1.05),o.brow,[0,-.005,.016],[1,1,.7],[0,0,Math.PI/2-.525-.06*k],0)}
 const L=key==="rodeuse"?EPIS.filter(([d])=>d[2]>0):EPIS;add(h,"ball",o.hair,[0,.235,-.035],[.2,.2,.195],[0,0,0],.012);const hat=eq.tete?.id==="chapeau";
 L.forEach(([d,l,w,f],i)=>{if(hat&&d[1]>.45)return;const bang=d[1]<0&&d[2]>0;spike(h,d,l*(bang?.78:.86),w*(bang?.95:1.12),o.hair,f,i*2.1)});
 if(key==="rodeuse"){for(const k of[-1,1])spike(h,[.12*k,-1,.12],.42,.05,o.hair,[.17*k,.24,.07]);r.tails.push(ribbon(h,o.hair,"#8e3410",{l:.95,w:.26,x:0,y:.36,z:-.2,sx:.05,rise:.12,drop:.75,ph:.5}),ribbon(h,o.hair,"#8e3410",{l:.75,w:.2,x:.04,y:.36,z:-.2,sx:.2,rise:.16,drop:.6,ph:2}));add(h,"ring","#f6fbef",[0,.36,-.2],[.07,.07,.12],[.5,0,0],.01)}
 return r}
/* ---------- Pièces d'équipement ---------- */
const boots=(r,c,trim)=>{for(const s of r.shin){add(s,"cyl",c,[0,-.02,0],[.088,.28,.09],[0,0,0],.012);add(s,"cyl",trim,[0,.12,0],[.108,.05,.108],[0,0,0],.01)}for(const f of r.foot){add(f,"ball",c,[0,0,.01],[.088,.085,.16],[0,0,0],.012);add(f,"cyl",trim,[0,-.05,.01],[.092,.03,.165],[0,0,0],.008)}};
const neck=(r,c)=>{for(const[y,s,q]of[[-.075,.165,.1],[-.02,.15,-.12]])add(r.head,new THREE.TorusGeometry(s,.062,10,26),c,[0,y,.01],1,[Math.PI/2+q,q*.6,0],.013)};
const scarf=(r,c,edge)=>{neck(r,c);add(r.head,"ball",c,[.1,-.06,-.15],[.07,.06,.06],[0,0,0],.013);r.tails.push(ribbon(r.torso,c,edge,{l:1.25,w:.2,x:.12,y:.75,z:-.16,sx:.18,rise:.22,drop:.12,ph:0}),ribbon(r.torso,c,edge,{l:1.05,w:.17,x:.08,y:.7,z:-.16,sx:-.05,rise:.02,drop:.42,ph:1.7}))};
const mask=(r,c)=>add(r.head,new THREE.SphereGeometry(1,24,12,0,Math.PI*2,Math.PI*.54,Math.PI*.46),c,[0,.185,.006],[.197,.234,.212],[0,0,0],.008);
const band=(r,c)=>{add(r.head,"cyl",c,[0,.27,-.01],[.203,.045,.203],[-.08,0,0],.01)};
const belt=(r,c,buckle)=>{add(r.torso,"cyl",c,[0,.09,0],[.21,.085,.175],[0,0,0],.01);add(r.torso,"box",buckle,[0,.09,.17],[.12,.1,.03],[0,0,0],.012)};
const vest=(r,c,lin)=>{shell(r.torso,[[.27,-.14],[.225,.08],[.268,.4],[.25,.6],[.13,.73]],.42,c,lin);belt(r,"#5a3a26","#c9a15a")};
const COAT=[[.47,-.62],[.4,-.35],[.285,.06],[.285,.36],[.29,.56],[.2,.69],[.12,.73]];
function sleeves(r,tex,lin,w=.24,len=.3){for(const n of["L","R"]){shell(r["arm"+n],[[.135,-.33],[.12,-.12],[.09,.06],[.01,.1]],0,tex,lin,[.5,1]);shell(r["fore"+n],[[w,-len],[w*.8,-len*.6],[.13,.03]],0,tex,lin,[0,.5])}}
const cuffs=(r,c)=>{for(const n of["L","R"])add(r["fore"+n],"cyl",c,[0,-.285,0],[.07,.035,.07],[0,0,0],.01)};
const haori=(r,tex,lin,metal)=>{shell(r.torso,COAT,.5,tex,lin);sleeves(r,tex,lin);cuffs(r,"#f3f1ec");belt(r,"#f3f1ec","#ffffff");for(let i=0;i<4;i++)add(r.torso,"ball",metal,[0,.2+i*.11,.155+i*.01],.018,[0,0,0],.005)};
// Robe du mage : tissu nuit, broderies et ourlets de bronze.
const arcaneTex=(base,lin)=>canvasTex(1024,512,(x,w,h)=>{x.fillStyle=base;x.fillRect(0,0,w,h);x.fillStyle=lin;x.globalAlpha=.45;x.fillRect(0,h*.62,w,h*.4);x.globalAlpha=1;x.strokeStyle=x.fillStyle="#c39d74";x.lineCap="round";x.fillRect(0,h-26,w,26);x.fillRect(0,0,14,h);x.fillRect(w-14,0,14,h);x.fillRect(0,h*.46,w,7);
 for(let i=0;i<8;i++){const a=(i+.5)*w/8,b=h*.77;x.lineWidth=7;x.beginPath();x.arc(a,b,27,0,7);x.stroke();for(const k of[-1,1]){x.lineWidth=6;x.beginPath();x.moveTo(a+k*28,b+8);x.bezierCurveTo(a+k*70,b+30,a+k*72,b-44,a+k*40,b-40);x.bezierCurveTo(a+k*20,b-38,a+k*32,b-14,a+k*46,b-22);x.moveTo(a,b-30);x.bezierCurveTo(a+k*6,b-70,a+k*34,b-62,a+k*18,b-96);x.moveTo(a+k*30,b+40);x.quadraticCurveTo(a+k*50,b+20,a+k*64,b+46);x.stroke()}}
 for(let i=0;i<10;i++){const a=(i+.5)*w/10;x.lineWidth=5;x.beginPath();x.arc(a,h*.36,17,.7,5.4);x.moveTo(a,h*.28);x.lineTo(a,h*.2);x.stroke()}});
function robe(r){const tex=arcaneTex("#2a2145","#3d2470"),lin="#5b2c98";shell(r.torso,[[.56,-.66],[.44,-.36],[.29,.04],[.28,.36],[.285,.56],[.2,.69],[.12,.73]],.44,tex,lin,[0,1],.13);sleeves(r,tex,lin,.2,.32);cuffs(r,BRONZE);
 for(const k of[-1,1]){const p=grp(r.torso,.25*k,.66,0);p.rotation.z=-.42*k;for(const[a,s]of[[0,1.3],[-.75,1.1],[.75,1.1]]){const q=grp(p,0,0,0);q.rotation.y=a;add(q,"cone","#2a2145",[.1*k,-.12,0],[.13*s,.32*s,.05],[Math.PI,Math.PI/2,-.25*k],.012);add(q,"cone",BRONZE,[.094*k,-.128,0],[.152*s,.36*s,.035],[Math.PI,Math.PI/2,-.25*k],.008)}}
 const strip=canvasTex(64,256,(x,w,h)=>{x.fillStyle="#6a35ac";x.fillRect(0,0,w,h);x.strokeStyle="#c39d74";x.lineWidth=7;x.strokeRect(3,-9,w-6,h+4);x.lineWidth=4;x.beginPath();x.arc(w/2,h-50,14,0,7);x.moveTo(w/2,h-66);x.lineTo(w/2,h-110);x.stroke()});add(r.torso,"box",cloth(strip),[0,-.25,.215],[.15,.62,.02],[-.13,0,0],.01);
 belt(r,"#4a2f26",BRONZE);const bk=grp(r.torso,.24,-.08,.17);bk.rotation.set(-.12,.75,.06);add(bk,"box","#6b3f2b",[0,0,0],[.2,.25,.07],[0,0,0],.012);add(bk,"box","#f0e4c8",[.008,0,0],[.196,.225,.05],[0,0,0],0);add(bk,"ring",BRONZE,[0,0,.037],[.06,.06,.05],[0,0,0],0);add(bk,"box",BRONZE,[0,0,.037],[.018,.17,.01],[0,0,0],0);for(let i=0;i<2;i++){add(r.torso,"cyl","#cfd6f2",[.07+i*.055,-.02,.2],[.02,.11,.02],[-.1,0,0],.008);add(r.torso,"cyl",BRONZE,[.07+i*.055,.04,.206],[.022,.025,.022],[-.1,0,0],.006)}}
function sword(p,kind=2){const s=grp(p,0,-.38,.03);s.rotation.x=-.62;if(kind===1){add(s,"cyl","#6b3a24",[0,.07,0],[.024,.2,.024],[0,0,0],.008);add(s,"box","#a08a5a",[0,-.05,0],[.045,.04,.22],[0,0,0],.01);add(s,"box","#c4cbd6",[0,-.44,0],[.026,.74,.09],[0,0,0],.009);add(s,"cone","#c4cbd6",[0,-.87,0],[.018,.14,.045],[Math.PI,0,0],.008);return s}
 add(s,"cyl","#1c1a22",[0,.07,0],[.022,.22,.022],[0,0,0],.008);add(s,"ball","#8d8a99",[0,.19,0],.032,[0,0,0],.008);add(s,"box","#3a3744",[0,-.06,0],[.05,.05,.2],[0,0,0],.01);add(s,"rock","#8d8a99",[0,-.06,0],[.045,.055,.06],[0,0,0],.008);for(const k of[-1,1])add(s,"cone","#3a3744",[0,-.02,.1*k],[.025,.11,.03],[.7*k,0,0],.008);
 add(s,"box","#e8ebf2",[0,-.52,0],[.022,.88,.105],[0,0,0],.008);add(s,"box","#17151d",[0,-.5,0],[.034,.87,.08],[0,0,0],0);add(s,"cone","#e8ebf2",[0,-1.05,0],[.016,.19,.053],[Math.PI,0,0],.008);add(s,"cone","#17151d",[0,-1.0,0],[.024,.13,.03],[Math.PI,0,0],0);return s}
const staff=(r)=>{const s=grp(r.foreR,0,-.38,.02);s.rotation.set(.95,0,.32);return s};
function bow(r,R,a,c,tip){const s=grp(r.foreL,0,-.38,0);s.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(V(0,-1,0),V(0,0,1),V(-1,0,0)));add(s,new THREE.TorusGeometry(R,.026,8,28,a*2),c,[-R,0,0],1,[0,0,-a],.01);add(s,"cyl","#f3f1ec",[-R+Math.cos(a)*R,0,0],[.006,Math.sin(a)*R*2,.006],[0,0,0],0);add(s,"cyl","#5a3a26",[0,0,0],[.036,.18,.036],[0,0,0],.008);if(tip)for(const k of[-1,1]){add(s,"cone",tip,[-R+Math.cos(a)*R,Math.sin(a)*R*k,0],[.035,.16,.035],[k>0?0:Math.PI,0,0],.008);add(s,"cone",tip,[-R+Math.cos(a*.5)*R*1.04,Math.sin(a*.5)*R*k*1.04,0],[.05,.2,.02],[0,0,k>0?-.9:-2.2],.008)}return s}
const quiver=(r,c)=>{const q=grp(r.torso,-.1,.42,-.36);q.rotation.z=-.5;add(q,"cyl",c,[0,0,0],[.085,.55,.085],[0,0,0],.012);for(let i=0;i<4;i++)add(q,"cone","#f6fbef",[(i-1.5)*.04,.36,(i%2)*.04],[.03,.16,.03],[0,0,0],.008)};
// Catalogue. Chaque pièce : classe, emplacement, bonus et la fonction qui l'ajoute au modèle.
const SLOTS={arme:"Arme",tete:"Tête",cou:"Cou",manteau:"Tenue",pieds:"Pieds"};
const ITEMS={
 epee:{c:"guerrier",s:"arme",tier:1,n:"Épée de fer",atk:20,on:r=>{r.weapon=sword(r.foreR,1)}},
 lames:{c:"guerrier",s:"arme",tier:2,n:"Lames jumelles noires",atk:50,on:r=>{r.weapon=sword(r.foreR);sword(r.foreL)}},
 bandeau:{c:"guerrier",s:"tete",tier:1,n:"Bandeau de toile",pv:8,on:r=>{band(r,"#a8322c");r.tails.push(ribbon(r.head,"#a8322c","#5c1814",{l:.42,w:.06,x:0,y:.27,z:-.2,sx:.2,rise:.05,drop:.5,ph:1}))}},
 masque:{c:"guerrier",s:"tete",tier:2,n:"Masque noir",pv:18,atk:6,on:r=>mask(r,"#24222b")},
 foulard:{c:"guerrier",s:"cou",tier:1,n:"Foulard usé",vit:.5,on:r=>neck(r,"#8a6a52")},
 echarpe:{c:"guerrier",s:"cou",tier:2,n:"Écharpe écarlate",vit:1.5,on:r=>scarf(r,"#d2203a","#7c0c20")},
 veste:{c:"guerrier",s:"manteau",tier:1,n:"Veste de cuir",pv:18,def:5,on:r=>vest(r,"#7a4a30","#4e2d1c")},
 haori:{c:"guerrier",s:"manteau",tier:2,n:"Manteau aux fleurs",pv:45,def:15,on:r=>haori(r,TEX.fleurs??=coatTex("#cf1f38","#26242d","#fbf6f4","fleur"),"#c41c34","#d8b04a")},
 bottes:{c:"guerrier",s:"pieds",tier:1,n:"Bottes de cuir",vit:.5,on:r=>boots(r,"#6b4128","#8d6a48")},
 sandales:{c:"guerrier",s:"pieds",tier:2,n:"Sandales bandées",vit:1,pv:10,on:r=>{for(const s of r.shin)add(s,"cyl",cloth(wrapTex),[0,0,0],[.082,.25,.082],[0,0,0],.012);for(const f of r.foot){add(f,"ball",NOIR,[0,.03,0],[.085,.07,.15],[0,0,0],.012);add(f,"cyl","#efece4",[0,-.045,.01],[.1,.03,.17],[0,0,0],.01);for(const k of[-1,1])add(f,"box","#d2203a",[.03*k,.075,.07],[.03,.03,.16],[.35,-.5*k,0],.006)}}},
 baton:{c:"mage",s:"arme",tier:1,n:"Bâton de bois",atk:20,on:r=>{const s=staff(r);add(s,"cyl","#7a5233",[0,.1,0],[.028,1.7,.028],[0,0,0],.01);add(s,"rock","#8f6440",[0,.98,0],[.08,.11,.08],[0,0,0],.012);r.weapon=s}},
 sceptre:{c:"mage",s:"arme",tier:2,n:"Sceptre du croissant",atk:50,on:r=>{const s=staff(r);add(s,"cyl","#2a2438",[0,-.05,0],[.026,1.75,.026],[0,0,0],.01);for(const y of[.46,.58,.7])add(s,"ring",BRONZE,[0,y,0],[.045,.045,.12],[Math.PI/2+.4,0,0],.008);const c=grp(s,0,1.1,0);add(c,arcG(.23,.032,Math.PI*1.3),BRONZE,[0,0,0],1,[0,0,Math.PI*.35],.01);spike(c,[.5,1,0],.36,.05,BRONZE,[-.12,.2,0]);spike(c,[.7,-.5,0],.2,.04,BRONZE,[.1,-.2,0]);spike(c,[-1,-.3,0],.2,.045,BRONZE,[-.2,-.1,0]);for(const k of[-1,1])spike(c,[.6*k,1,0],.2,.04,BRONZE,[.04*k,-.34,0]);
   r.orb=add(c,"ball",glow("#b14dff"),[0,0,0],.12,[0,0,0],.012);add(c,"ball",glow("#f6dcff"),[0,0,.075],.055,[0,0,0],0);r.halo=grp(c,0,0,0);add(r.halo,arcG(.18,.01,4.6),glow("#c77bff"),[0,0,0],1,[.4,0,0],0);r.weapon=s;
   r.flame=grp(r.foreL,0,-.38,.1);r.flame.rotation.x=1.5;for(const[x,h,w,g]of[[0,.42,.17,"#8d2be0"],[-.07,.27,.12,"#a93dff"],[.07,.3,.12,"#a93dff"],[0,.2,.09,"#f3cfff"]]){const f=add(r.flame,G.fire??=lathe([[.01,0],[.4,.08],[.5,.25],[.34,.52],[.12,.8],[.01,1]]),glow(g),[x,0,g==="#f3cfff"?.06:0],[w,h,w],[0,0,0],0);f.userData={h,x}}}},
 chapeau:{c:"mage",s:"tete",tier:1,n:"Chapeau pointu",pv:8,on:r=>{add(r.head,lathe([[.01,.0],[.4,-.03],[.41,.0],[.22,.05],[.19,.2],[.11,.42],[.01,.62]]),"#4d3f7a",[0,.32,-.03],1,[-.16,0,.08],.014);add(r.head,"cyl",BRONZE,[0,.4,-.045],[.235,.05,.235],[-.16,0,.08],.01)}},
 voile:{c:"mage",s:"tete",tier:2,n:"Masque d'ombre",pv:18,atk:6,on:r=>mask(r,"#1f1b2b")},
 foulardm:{c:"mage",s:"cou",tier:1,n:"Foulard gris",vit:.5,on:r=>neck(r,"#77708c")},
 echarpem:{c:"mage",s:"cou",tier:2,n:"Écharpe du crépuscule",vit:1.5,on:r=>{scarf(r,"#6b2fa8","#33115c");const b=grp(r.torso,.13,.7,.2);b.rotation.set(-.25,.45,0);add(b,"cyl",BRONZE,[0,0,0],[.06,.025,.06],[Math.PI/2,0,0],.01);add(b,"ring","#e6c79c",[0,0,.016],[.04,.04,.06],[0,0,0],0);add(b,"ball","#6b2fa8",[0,0,.02],.018,[0,0,0],0)}},
 toile:{c:"mage",s:"manteau",tier:1,n:"Robe de toile",pv:14,def:4,on:r=>{shell(r.torso,[[.38,-.6],[.3,-.25],[.225,.06],[.265,.4],[.25,.6],[.13,.73]],.3,"#6a5f8a","#4a4264");belt(r,"#8d6a48","#c9a15a")}},
 robe:{c:"mage",s:"manteau",tier:2,n:"Robe des arcanes",pv:36,def:12,atk:6,on:robe},
 chaussons:{c:"mage",s:"pieds",tier:1,n:"Bottines souples",vit:.5,on:r=>boots(r,"#574a6b","#7d7290")},
 bottesm:{c:"mage",s:"pieds",tier:2,n:"Bottes de bronze",vit:1,pv:10,on:r=>{boots(r,"#2a2438",BRONZE);for(const s of r.shin){add(s,"cyl",BRONZE,[0,-.08,0],[.1,.03,.1],[0,0,0],.008);add(s,"cone",BRONZE,[0,.06,.09],[.05,.12,.03],[Math.PI,0,0],.008)}}},
 arc:{c:"rodeuse",s:"arme",tier:1,n:"Arc court",atk:20,on:r=>{r.weapon=bow(r,.5,1,"#8a5a34")}},
 grandarc:{c:"rodeuse",s:"arme",tier:2,n:"Arc des feuilles d'or",atk:50,on:r=>{r.weapon=bow(r,.66,1.05,"#2a2433","#d8b04a");quiver(r,"#3a2a22")}},
 serretete:{c:"rodeuse",s:"tete",tier:1,n:"Serre-tête",pv:8,on:r=>band(r,"#e2d5b8")},
 diademe:{c:"rodeuse",s:"tete",tier:2,n:"Diadème de feuilles",pv:18,atk:6,on:r=>{band(r,"#d8b04a");for(const[x,a]of[[0,0],[-.09,.6],[.09,-.6]])add(r.head,"cone","#2fae6c",[x,.33,.25-Math.abs(x)*.4],[.04,.15,.02],[-.1,0,a],.008)}},
 foulardr:{c:"rodeuse",s:"cou",tier:1,n:"Foulard de lin",vit:.5,on:r=>neck(r,"#c4a878")},
 echarper:{c:"rodeuse",s:"cou",tier:2,n:"Écharpe des bois",vit:1.5,on:r=>scarf(r,"#1f9a5c","#0c4a2c")},
 gilet:{c:"rodeuse",s:"manteau",tier:1,n:"Gilet de chasse",pv:16,def:4,on:r=>vest(r,"#6d7a3e","#444d26")},
 feuillage:{c:"rodeuse",s:"manteau",tier:2,n:"Manteau aux feuilles",pv:40,def:13,on:r=>haori(r,TEX.feuilles??=coatTex("#1f8f58","#20292a","#f6fbef","feuille",29),"#1a7f4c","#d8b04a")},
 bottesr:{c:"rodeuse",s:"pieds",tier:1,n:"Bottes de marche",vit:.5,on:r=>boots(r,"#7a5638","#a5835a")},
 cuissardes:{c:"rodeuse",s:"pieds",tier:2,n:"Bottes du vent",vit:1.5,on:r=>{boots(r,"#1d5c3e","#d8b04a");for(const s of r.shin)add(s,"cone","#f6fbef",[0,.02,-.12],[.05,.2,.02],[-.5,0,0],.008)}}
};
// Tenue de base de chaque classe : visible tant que l'emplacement est vide, sans aucun bonus.
const tunic=(r,c,trim,lin)=>{shell(r.torso,[[.33,-.34],[.27,-.12],[.222,.06]],.22,c,lin);const g=openLathe([[.335,-.36],[.325,-.3]],.22);add(r.torso,g,mat(trim,{side:THREE.DoubleSide}),[0,0,0],1,[0,0,0],0)};
const collar=(r,c)=>add(r.torso,new THREE.TorusGeometry(.115,.035,8,22),c,[0,.7,0],[1,1,1],[Math.PI/2,0,0],.01);
const wraps=(r,t)=>{for(const n of["L","R"])add(r["fore"+n],"cyl",t,[0,-.2,0],[.066,.2,.066],[0,0,0],.01)};
const BASE={
 guerrier:{arme:r=>{const s=grp(r.foreR,0,-.38,.03);s.rotation.x=-.62;add(s,"cyl","#5a3a26",[0,.05,0],[.026,.24,.026],[0,0,0],.008);add(s,"box","#a8764a",[0,-.42,0],[.04,.8,.06],[0,0,0],.01);add(s,"cone","#a8764a",[0,-.88,0],[.03,.12,.042],[Math.PI,0,0],.008);r.weapon=s},
  manteau:r=>{tunic(r,"#a02634","#f3f1ec","#5c1420");collar(r,"#35323e");belt(r,"#f3f1ec","#c9a15a");wraps(r,cloth(wrapTex));add(r.torso,"box","#f3f1ec",[-.12,-.14,.225],[.07,.36,.02],[-.1,0,.08],.01)},pieds:r=>boots(r,"#35323e","#a02634")},
 mage:{arme:r=>{const s=staff(r);add(s,"cyl","#6b4a34",[0,-.1,0],[.024,1.5,.024],[0,0,0],.01);add(s,"ball","#8f7be0",[0,.7,0],.07,[0,0,0],.01);r.weapon=s},
  manteau:r=>{tunic(r,"#5a4494",BRONZE,"#33255c");collar(r,BRONZE);belt(r,"#4a2f26",BRONZE);cuffs(r,"#5a4494")},pieds:r=>boots(r,"#443a60",BRONZE)},
 rodeuse:{arme:r=>{r.weapon=bow(r,.44,.95,"#7a5a3a")},
  manteau:r=>{tunic(r,"#3f8556","#e2d5b8","#1f4a30");collar(r,"#e2d5b8");belt(r,"#6b4128","#c9a15a");wraps(r,"#8a5f3c")},pieds:r=>boots(r,"#6b4a32","#e2d5b8")}};
const TEX={};for(const k in ITEMS)ITEMS[k].id=k;
// eq : {emplacement: identifiant}
function hero(key,eq){const E={};for(const s in SLOTS)if(eq[s])E[s]=ITEMS[eq[s]];const r=body(key,E);for(const s in SLOTS)(E[s]?.on||BASE[key][s])?.(r);sway(r,0);return r}
const MODEL={
 // Monstres : silhouettes originales.
 champi(){const root=new THREE.Group(),b=grp(root,0,.1,0),r={root,body:b,torso:b};add(b,lathe([[.01,0],[.44,.03],[.5,.3],[.36,.72],[.01,.8]]),"#fff0d2");eyes(b,.42,.42,.17,.11);add(b,"box","#5a1a2a",[0,.2,.47],[.3,.06,.06],[0,0,.08],.01);for(const k of[-1,1])add(b,"box","#5a2a18",[.18*k,.6,.42],[.2,.05,.06],[0,0,-.35*k],0);
  r.head=grp(b,0,.66,0);add(r.head,lathe([[.01,.0],[.84,.0],[.92,.1],[.72,.44],[.34,.64],[.01,.68]]),"#e0433a");for(const[x,y,z,s]of[[.4,.38,.42,.15],[-.42,.32,.45,.12],[0,.58,.25,.13],[.62,.3,-.2,.13],[-.6,.36,-.15,.14],[0,.24,.78,.1]])add(r.head,"ball","#fff6df",[x,y,z],[s,s*.6,s],[0,0,0],.01);
  r.armL=grp(b,.46,.36,.1);r.armR=grp(b,-.46,.36,.1);for(const a of[r.armL,r.armR])add(a,"ball","#fff0d2",[0,-.08,.1],[.17,.2,.17]);for(const k of[-1,1])add(b,"ball","#c98a5a",[.2*k,-.02,.1],[.18,.11,.24]);r.h=1.6;return r},
 cloche(){const root=new THREE.Group(),b=grp(root,0,1.15,0),r={root,body:b,torso:b,fly:1};add(b,lathe([[.01,-.4],[.56,-.44],[.56,-.36],[.4,-.1],[.34,.28],[.2,.48],[.01,.5]]),"#e8b13a");add(b,"cyl","#b97f1c",[0,-.3,0],[.53,.06,.53]);add(b,"ball","#8a5a14",[0,-.5,0],.13);eyes(b,.08,.36,.15,.11,"#7a1030");
  add(b,"cone","#ffffff",[.09,-.13,.43],[.04,.12,.04],[Math.PI,0,0],.01);add(b,"cone","#ffffff",[-.09,-.13,.43],[.04,.12,.04],[Math.PI,0,0],.01);for(const k of[-1,1])add(b,"cone","#5a3a8c",[.22*k,.6,0],[.12,.34,.07],[0,0,-.35*k]);
  const w=new THREE.Shape();w.moveTo(0,.1);w.quadraticCurveTo(.5,.7,1.15,.5);w.quadraticCurveTo(.95,.15,1,-.2);w.quadraticCurveTo(.75,-.02,.62,-.32);w.quadraticCurveTo(.4,-.1,0,-.2);const wg=new THREE.ExtrudeGeometry(w,{depth:.04,bevelEnabled:false});
  r.armL=grp(b,.34,.1,-.05);add(r.armL,wg,"#7d55bd");r.armR=grp(b,-.34,.1,-.05);add(r.armR,wg,"#7d55bd").scale.x=-1;r.armR.children[0].material=mat("#7d55bd",{side:THREE.DoubleSide});r.h=2.05;return r},
 golem(){const root=new THREE.Group(),b=grp(root,0,.9,0),r={root,body:b,torso:b};add(b,"rock","#8d93a8",[0,.65,0],[1.15,1,.9],[.2,.4,0],.035);add(b,"rock","#777d93",[0,-.15,0],[.75,.55,.65],[0,.9,.2],.035);add(b,"ball","#5fae4a",[-.35,1.42,-.1],[.75,.22,.6],[0,0,.2],.03);add(b,"ball",glow("#ffb52e"),[0,.62,.88],[.2,.24,.12],[0,0,0],.03);
  r.head=grp(b,0,1.5,.35);add(r.head,"rock","#9ba1b5",[0,.12,0],[.52,.42,.46],[.3,.2,0],.03);for(const k of[-1,1])add(r.head,"ball",glow("#ffb52e"),[.19*k,.14,.42],[.1,.07,.05],[0,0,-.3*k],.02);add(r.head,"ball","#5fae4a",[0,.5,-.05],[.42,.14,.36],[0,0,0],.03);add(r.head,"cone","#ff7fb0",[.12,.72,0],[.12,.2,.12],[Math.PI,0,0]);
  const arm=k=>{const a=grp(b,1.12*k,1,.1);add(a,"rock","#777d93",[.05*k,-.1,0],[.4,.4,.4],[0,.5,0],.03);add(a,"rock","#8d93a8",[.12*k,-.75,.15],[.34,.5,.34],[.2,0,0],.03);add(a,"rock","#9ba1b5",[.12*k,-1.35,.3],[.5,.42,.5],[.4,.3,0],.03);return a};r.armL=arm(1);r.armR=arm(-1);for(const k of[-1,1])add(b,"rock","#777d93",[.42*k,-.65,.05],[.36,.34,.42],[0,k,0],.03);r.h=3.4;return r}
};
function scenery(sc){
 const sky=new THREE.Mesh(new THREE.SphereGeometry(90,24,16),new THREE.ShaderMaterial({side:THREE.BackSide,depthWrite:false,vertexShader:"varying float h;void main(){h=normalize(position).y;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}",fragmentShader:"varying float h;void main(){vec3 a=vec3(1.,.80,.55),b=vec3(.96,.47,.45),c=vec3(.33,.22,.55);gl_FragColor=vec4(mix(mix(a,b,smoothstep(0.,.16,h)),c,smoothstep(.12,.5,h)),1.);}"}));sc.add(sky);
 add(sc,"ball",glow("#fff0c0"),[-9,8.5,-60],5,[0,0,0],0);
 let s=7;const R=()=>(s=(s*16807)%2147483647)/2147483647;
 const ground=add(sc,new THREE.CircleGeometry(60,40),"#7fb24d",[0,0,0],1,[-Math.PI/2,0,0],0);ground.castShadow=false;
 const path=add(sc,new THREE.CircleGeometry(1,40),"#d9ad6c",[0,.012,.2],[8.2,3.7,1],[-Math.PI/2,0,0],0);path.castShadow=false;
 for(const[x,z,r,c]of[[-26,-42,17,"#9a5f8e"],[4,-48,20,"#8a528a"],[32,-40,18,"#a0648c"],[-14,-27,9,"#6c8a58"],[14,-26,10,"#5f8053"],[30,-22,9,"#6c8a58"]])add(sc,"ball",c,[x,-r*.42,z],[r*1.3,r*.8,r*.6],[0,0,0],0).castShadow=false;
 // Tour en ruine, au loin
 const t=grp(sc,7.5,0,-15);for(let i=0;i<5;i++)add(t,"cyl",i%2?"#b8a0a8":"#a68d9a",[0,.8+i*1.5,0],[1.7-i*.09,1.5,1.7-i*.09],[0,0,0],.05);for(let i=0;i<5;i++)add(t,"box","#b8a0a8",[Math.cos(i*1.26)*1.25,8.4-(i%2)*.3,Math.sin(i*1.26)*1.25],[.6,.9,.6],[0,-i*1.26,0],.04);add(t,"ball",glow("#ffcf6a"),[-.2,5.2,1.35],[.3,.5,.1],[0,0,0],.03);
 const tree=(x,z,k,c)=>{const g=grp(sc,x,0,z);g.scale.setScalar(k);add(g,"cyl","#7a4630",[0,1,0],[.24,2.2,.24],[0,0,.05],.03);add(g,"ball",c[0],[0,2.7,0],[1.25,1.05,1.15],[0,0,0],.04);add(g,"ball",c[1],[-.75,2.25,.25],[.75,.62,.7],[0,0,0],.04);add(g,"ball",c[1],[.72,2.35,.1],[.8,.7,.7],[0,0,0],.04)};
 const T=[["#e8793a","#d65f34"],["#4f9a4a","#3f8446"],["#f0a23c","#e08a30"]];
 [[-9.5,-4,1.3],[-7,-8,1.6],[-2.5,-9.5,1.5],[2.6,-10,1.35],[10,-6,1.6],[13,-2.500,1.4],[-13,-1,1.5],[-12,-9,2],[15,-9,1.9]].forEach(([x,z,k],i)=>tree(x,z,k,T[i%3]));
 for(let i=0;i<70;i++){const x=(R()-.5)*26,z=R()*13-8;if((x/8.4)**2+((z-.2)/3.9)**2<1||z>4.6)continue;const g=grp(sc,x,0,z);if(i%5===0){add(g,"cyl","#5a9a3c",[0,.14,0],[.02,.28,.02],[0,0,0],0);add(g,"ball",["#fff3c9","#ff8fb0","#ffd23f"][i%3],[0,.32,0],.09,[0,0,0],.012)}else for(const k of[-1,0,1])add(g,"cone","#5f9a3e",[k*.09,.13,0],[.05,.3+(k?0:.1),.03],[0,0,-k*.4],0)}
 for(const[x,z,k]of[[-6.8,-3.2,.6],[6.9,-3.4,.7],[8.4,2.4,.5],[-8.6,2.6,.55]])add(sc,"rock","#a99aa6",[x,k*.4,z],[k*1.2,k,k],[.3,x,0],.03)}

/* ---------- La taverne ---------- */
function tavern(sc){
 const planks=(a,b,rows,vert)=>canvasTex(512,512,(x,w,h)=>{let s=5;const R=()=>(s=(s*16807)%2147483647)/2147483647;if(vert){x.translate(w,0);x.rotate(Math.PI/2)}for(let i=0;i<rows;i++){const y=i*h/rows;x.fillStyle=i%2?a:b;x.fillRect(0,y,w,h/rows);x.fillStyle="#2a1420";x.fillRect(0,y,w,4);x.fillRect(R()*w,y,4,h/rows);x.globalAlpha=.18;for(let k=0;k<5;k++)x.fillRect(R()*w,y+8+R()*(h/rows-16),60+R()*150,2.5);x.globalAlpha=1}});
 const tex=(t,u,v)=>{t.wrapS=t.wrapT=THREE.RepeatWrapping;t.repeat.set(u,v);return cloth(t)};const box=(c,p,s,r,w=.03)=>add(sc,"box",c,p,s,r,w);
 const P1="#6b3f2a",D="#4a2a22",out={flames:[]};
 const fl=add(sc,new THREE.PlaneGeometry(30,40),tex(planks("#9a6038","#8a5430",8),5,6.75),[0,0,14],1,[-Math.PI/2,0,0],0);fl.castShadow=false;
 const wl=add(sc,new THREE.PlaneGeometry(30,24),tex(planks("#7d4a32","#72422c",8,1),5,3.84),[0,12,-5],1,[0,0,0],0);wl.castShadow=false;
 box("#b98d63",[0,.55,-4.92],[30,1.1,.12]);box(D,[0,1.14,-4.86],[30,.12,.2]);for(const x of[-12,-7.6,-2.9,2.9,7.6,12])box(D,[x,5,-4.8],[.42,10,.42]);box(D,[0,6.1,-4.7],[30,.45,.5]);
 const rug=add(sc,new THREE.CircleGeometry(1,40),"#8e2a34",[0,.015,.3],[5,2.2,1],[-Math.PI/2,0,0],0),r2=add(sc,new THREE.RingGeometry(.86,.92,40),"#e8b95a",[0,.02,.3],[5,2.2,1],[-Math.PI/2,0,0],0);rug.castShadow=r2.castShadow=false;
 // Cheminée
 const h=grp(sc,-5.3,0,-4.3);add(h,"box","#8a8292",[0,1.4,0],[3.1,2.8,1],[0,0,0],.035);add(h,"box","#241420",[0,.95,.3],[1.7,1.7,.6],[0,0,0],0);add(h,"box","#766e80",[0,4.6,-.1],[1.9,3.8,.7],[0,0,0],.035);add(h,"box",P1,[0,2.9,.15],[3.5,.24,1.3],[0,0,0],.03);for(const[x,y]of[[-1.2,.4],[1.2,.5],[-1.25,1.3],[1.18,1.5],[-1.15,2.2],[1.2,2.3],[0,2.3],[-.5,2.25]])add(h,"box","#9d95a6",[x,y,.5],[.46,.32,.08],[0,0,0],.015);
 for(const k of[-1,1])add(h,"cyl","#5a3222",[.1*k,.2,.62],[.11,1.1,.11],[0,.4*k,Math.PI/2],.02);const F=G.fire??=lathe([[.01,0],[.4,.08],[.5,.25],[.34,.52],[.12,.8],[.01,1]]);for(const[x,y,w,c,z]of[[0,1.25,.95,"#ff6a1e",.6],[-.38,.8,.6,"#ff8a2e",.66],[.4,.9,.6,"#ff8a2e",.66],[0,.75,.5,"#ffe27a",.8]]){const f=add(h,F,glow(c),[x,.2,z],[w,y,w*.4],[0,0,0],0);f.castShadow=false;f.userData={h:y,x};out.flames.push(f)}
 add(h,"cyl","#d8b04a",[-.9,3.25,.25],[.1,.44,.1]);add(h,"ball","#7fae5a",[1,3.2,.25],[.2,.2,.2]);add(h,"ring","#d8b04a",[0,4.3,.3],[.5,.5,.5],[0,0,0],.02);add(h,"box","#c4cbd6",[0,4.3,.32],[.09,1.7,.05],[0,0,.8],.015);add(h,"box","#c4cbd6",[0,4.3,.34],[.09,1.7,.05],[0,0,-.8],.015);
 // Comptoir, étagères et tavernier
 const b=grp(sc,5.4,0,-3.1);add(b,"box","#8a5230",[0,.62,0],[4.4,1.24,.8],[0,0,0],.035);add(b,"box","#b9794a",[0,1.3,0],[4.7,.14,1.05],[0,0,0],.03);for(let i=0;i<4;i++)add(b,"box","#6b3f2a",[-1.6+i*1.07,.62,.42],[.85,.85,.05],[0,0,0],.015);
 const mug=(p,x,y,z)=>{add(p,"cyl","#c98a4a",[x,y+.13,z],[.11,.26,.11],[0,0,0],.015);add(p,"ball","#fff6df",[x,y+.27,z],[.12,.07,.12],[0,0,0],.012);add(p,"ring","#c98a4a",[x+.14,y+.14,z],[.075,.075,.09],[0,0,0],.01)};mug(b,-1.5,1.37,.15);mug(b,-1.1,1.37,-.05);mug(b,1.6,1.37,.1);
 for(const y of[2.35,3.45]){add(b,"box",P1,[.1,y,-1.55],[4,.12,.45],[0,0,0],.02);for(let i=0;i<8;i++){const c=["#3f8556","#a02634","#5a4494","#d8932e"][(i+(y>3?1:0))%4],x=-1.6+i*.48;add(b,"cyl",c,[x,y+.28,-1.5],[.12,.42,.12],[0,0,0],.015);add(b,"cyl",c,[x,y+.56,-1.5],[.05,.2,.05],[0,0,0],.012)}}
 for(const[x,y,z]of[[3.2,.55,.2],[4.35,.55,.1],[3.8,1.55,.1]]){const q=grp(b,x,y,z);add(q,"cyl","#9a6038",[0,0,0],[.52,1,.52],[Math.PI/2,0,0],.03);for(const k of[-.32,.32])add(q,"cyl","#4d4a58",[0,0,k],[.55,.08,.55],[Math.PI/2,0,0],.015);add(q,"cyl","#d8b04a",[0,-.2,.55],[.05,.14,.05],[Math.PI/2,0,0],.01)}
 const t=body("tavernier",{pieds:{}});belt(t,"#f3ead6","#f3ead6");add(t.torso,"box","#f3ead6",[0,.35,.2],[.32,.46,.03],[-.1,0,0],.012);add(t.head,"ball","#6b4128",[0,.075,.17],[.15,.05,.06],[0,0,0],.01);t.root.position.set(5.2,0,-3.9);t.root.rotation.y=-.35;t.armR.rotation.set(-.7,0,-.3);t.foreR.rotation.x=-.9;t.armL.rotation.set(-.7,0,.3);t.foreL.rotation.x=-.9;t.root.scale.setScalar(1.05);sc.add(t.root);out.keeper=t;
 // Tableau des quêtes
 const q=grp(sc,0,2.9,-4.7);add(q,"box",D,[0,0,0],[3.4,2.3,.14],[0,0,0],.03);add(q,"box","#c9965a",[0,0,.05],[3.1,2,.1],[0,0,0],.012);for(const[x,y,a,c]of[[-1,.42,.08,"#fbeecb"],[-.05,.5,-.06,"#f6e2b4"],[.95,.4,.05,"#fbeecb"],[-.62,-.5,-.07,"#f6e2b4"],[.55,-.48,.09,"#fbeecb"]]){const n=grp(q,x,y,.12);n.rotation.z=a;add(n,"box",c,[0,0,0],[.72,.8,.02],[0,0,0],.012);add(n,"ball","#d2203a",[0,.33,.03],.045,[0,0,0],.008);for(let i=0;i<4;i++)add(n,"box","#7a5a3a",[i===3?-.1:0,.15-i*.13,.013],[i===3?.3:.5,.03,.01],[0,0,0],0)}
 // Fenêtres sur la nuit, lustres, bannières
 for(const x of[-9.8,9.9]){add(sc,"box",D,[x,3.4,-4.85],[2.3,2.5,.2],[0,0,0],.03);add(sc,"box",glow("#2c3f86"),[x,3.4,-4.8],[2,2.2,.2],[0,0,0],0);add(sc,"ball",glow("#fff3c4"),[x+.4,3.9,-4.7],[.3,.3,.03],[0,0,0],0);box(D,[x,3.4,-4.68],[.1,2.2,.06],[0,0,0],0);box(D,[x,3.4,-4.68],[2,.1,.06],[0,0,0],0)}
 for(const x of[-2.6,3]){const l=grp(sc,x,5.35,-1.6);add(l,"cyl",D,[0,1.4,0],[.03,2.8,.03],[0,0,0],.01);add(l,"ring","#6b3f2a",[0,0,0],[.95,.95,.8],[Math.PI/2,0,0],.02);for(let i=0;i<6;i++){const a=i*1.05,X=Math.cos(a)*.95,Z=Math.sin(a)*.95;add(l,"cyl","#fff3dc",[X,.2,Z],[.06,.26,.06],[0,0,0],.01);const f=add(l,F,glow("#ffd35c"),[X,.33,Z],[.13,.24,.13],[0,0,0],0);f.userData={h:.24,x:X};out.flames.push(f)}}
 for(const[x,c]of[[-2.9,"#a02634"],[2.9,"#5a4494"]]){box(c,[x,4.3,-4.5],[.8,1.7,.05],[0,0,0],.02);add(sc,"cone",c,[x,3.25,-4.5],[.4,.45,.03],[Math.PI,Math.PI/4,0],0);add(sc,"ball","#e8b95a",[x,4.4,-4.46],[.2,.2,.03],[0,0,0],.012)}
 // Tables et tabourets
 const table=(x,z)=>{const g=grp(sc,x,0,z);add(g,"cyl","#b9794a",[0,.85,0],[.95,.12,.95],[0,0,0],.03);add(g,"cyl",P1,[0,.42,0],[.14,.84,.14]);add(g,"cyl",P1,[0,.06,0],[.45,.1,.45]);mug(g,-.3,.91,.2);mug(g,.35,.91,-.1);add(g,"cyl","#fff3dc",[0,1.02,-.3],[.07,.24,.07]);const f=add(g,F,glow("#ffd35c"),[0,1.14,-.3],[.14,.26,.14],[0,0,0],0);f.userData={h:.26,x:0};out.flames.push(f);for(const[a,c]of[[-1.35,.35],[1.3,-.3]]){add(g,"cyl","#9a6038",[a,.5,c],[.3,.1,.3],[0,0,0],.02);for(const k of[0,2.1,4.2])add(g,"cyl",P1,[a+Math.cos(k)*.18,.24,c+Math.sin(k)*.18],[.04,.48,.04],[0,0,0],.012)}};table(-8.6,-1.2);table(8.9,-.2);table(-2.6,-3);
 const fire=new THREE.PointLight("#ff8a3c",26,13,1.6);fire.position.set(-5.3,1.5,-2.6);sc.add(fire);const lamp=new THREE.PointLight("#ffc36a",22,14,1.5);lamp.position.set(1.5,4.7,.6);sc.add(lamp);
 out.tick=T=>{out.flames.forEach((f,i)=>{f.scale.y=f.userData.h*(1+.22*Math.sin(T*9+i*1.9));f.position.x=f.userData.x+Math.sin(T*6+i)*.012});fire.intensity=26+Math.sin(T*11)*3+Math.sin(T*17)*2;t.head.rotation.y=Math.sin(T*.5)*.45;t.body.scale.y=1+Math.sin(T*2)*.012};return out}
