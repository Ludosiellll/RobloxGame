// Картинки товаров лавки: маленькие сцены из простых тел и предметов игры, 5×4 клетки по 204. node tools/art.mjs <куда .png>; нужны THREE и GLB.
import { createServer } from 'node:http'
import { existsSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const { THREE, GLB } = process.env
const CELL = Number(process.env.CELL ?? 204) // 204 — атлас лавки, 600 — картинки для Roblox
const html = `<!DOCTYPE html><meta charset=utf-8><canvas id=out width=${CELL*5+4} height=${CELL*5+4}></canvas>
<script type=importmap>{"imports":{"three":"/three/three.module.js","three/addons/":"/jsm/"}}</script>
<script type=module>
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js'
const load=new GLTFLoader(),PI=Math.PI
const glb=async(n,k=1)=>{const g=(await load.loadAsync('/glb/'+n+'.glb')).scene;g.scale.setScalar(k);g.traverse(o=>{if(o.isMesh)o.castShadow=o.receiveShadow=true});return g}
const mat=(c,o={})=>new T.MeshStandardMaterial({color:c,roughness:.5,...o})
const put=(g,m,x=0,y=0,z=0,rx=0,ry=0,rz=0)=>{const o=new T.Mesh(g,m);o.position.set(x,y,z);o.rotation.set(rx,ry,rz);o.castShadow=o.receiveShadow=true;return o}
const box=(w,h,d,c,x,y,z,ry=0,r=.04)=>put(new RoundedBoxGeometry(w,h,d,3,Math.min(r,w/3,h/3,d/3)),c.isMaterial?c:mat(c),x,y,z,0,ry,0)
// токен: монета с курсором ввода
const face=document.createElement('canvas');face.width=face.height=128;{const x=face.getContext('2d');x.fillStyle='#f28a45';x.fillRect(0,0,128,128);x.strokeStyle='#7a3413';x.lineWidth=9;x.beginPath();x.arc(64,64,48,0,7);x.stroke();x.lineWidth=11;x.beginPath();x.moveTo(48,38);x.lineTo(80,38);x.moveTo(64,38);x.lineTo(64,90);x.moveTo(48,90);x.lineTo(80,90);x.stroke()}
const FT=new T.CanvasTexture(face);FT.colorSpace=T.SRGBColorSpace
const rim=mat('#d96a28',{metalness:.25,roughness:.35}),top=mat('#fff',{map:FT,roughness:.4})
const coin=(x,y,z,rx=0,ry=0,rz=0,r=.42)=>{const o=new T.Mesh(new T.CylinderGeometry(r,r,r*.3,36),[rim,top,top]);o.position.set(x,y,z);o.rotation.set(rx,ry,rz);o.castShadow=o.receiveShadow=true;return o}
const stack=(x,z,n)=>[...Array(n)].map((_,i)=>coin(x+Math.sin(i*2.1+x)*.03,.063+i*.128,z+Math.cos(i*1.7)*.03,0,i*1.3+x))
const heap=(n,r,y0)=>[...Array(n)].map((_,i)=>{const a=i*2.4,q=r*Math.sqrt(i/n);return coin(Math.cos(a)*q,y0+(1-q/r)*.34+(i%3)*.05,Math.sin(a)*q,Math.sin(i*3)*.5,i,Math.cos(i*5)*.5,.3)})
const extrude=(s,d,c,x=0,y=0,z=0,b=.05)=>{const g=new T.ExtrudeGeometry(s,{depth:d,bevelSize:b,bevelThickness:b,bevelSegments:3,curveSegments:24});g.center();return put(g,c.isMaterial?c:mat(c),x,y,z)}
const poly=p=>{const s=new T.Shape();p.forEach(([x,y],i)=>i?s.lineTo(x,y):s.moveTo(x,y));s.closePath();return s}
const group=(l,x=0,y=0,z=0,ry=0,k=1,rx=0,rz=0)=>{const g=new T.Group();g.add(...l.flat(9));g.position.set(x,y,z);g.rotation.set(rx,ry,rz);g.scale.setScalar(k);return g}
const word=(t,w,h,bg,fg,size=70)=>{const c=document.createElement('canvas');c.width=256;c.height=256*h/w;const x=c.getContext('2d');x.fillStyle=bg;x.fillRect(0,0,256,c.height);x.fillStyle=fg;x.font='bold '+size+'px Roboto Mono, monospace';x.textAlign='center';x.textBaseline='middle';x.fillText(t,128,c.height/2+4);const q=new T.CanvasTexture(c);q.colorSpace=T.SRGBColorSpace;return new T.Mesh(new T.PlaneGeometry(w,h),new T.MeshStandardMaterial({map:q,roughness:.7}))}
const tinted=async(c,m)=>{const g=await glb('core_claw',1.05/0.828000);g.traverse(o=>{if(o.isMesh)o.material=mat(c,m)});return g}
const lamp=c=>new T.MeshBasicMaterial({color:c})
const star=(r,q=.45)=>poly([...Array(10)].map((_,i)=>{const a=PI/2+i*PI/5,k=i%2?r*q:r;return[Math.cos(a)*k,Math.sin(a)*k]}))
const BOX=3.186000
const flap=async()=>{const b=await glb('box_new',2.3/BOX);const a=[[1,-2.2],[1,2.1],[0,2.2],[0,-2]];for(let i=1;i<5;i++)b.traverse(o=>{if(o.name==='flap'+i)o.visible=false});return b}
const pallet=()=>[-.8,-.4,0,.4,.8].map(z=>box(2.5,.09,.32,'#b98a54',0,.3,z)).concat([-1,0,1].map(x=>box(.18,.24,1.9,'#8f653a',x,.13,0)))
const S={
 double:async()=>[stack(-.62,0,5),stack(.36,.1,10),stack(.05,.85,5)],
 night:async()=>{const m=new T.Shape();m.absarc(0,0,.62,0,PI*2,false);const c=new T.Shape();c.absarc(0,0,.62,PI*.32,PI*1.92,false);c.absarc(.3,.2,.5,PI*1.78,PI*.46,true);const r=await glb('c_rack',.42);r.rotation.y=.25;r.position.set(-.35,0,0);return[r,extrude(c,.14,mat('#ffd76a',{emissive:'#a8691a',emissiveIntensity:.6}),.85,1.55,.4),extrude(star(.17),.06,'#ffe9b0',1.25,.75,.5,.02)]},
 gold:async()=>{const g=mat('#f0b429',{metalness:.75,roughness:.28}),d=mat('#c98a12',{metalness:.75,roughness:.3});return[box(2.5,1.25,1.25,g,0,.68,0,0,.03),[...Array(9)].map((_,i)=>box(.09,1.05,1.32,d,-1.08+i*.27,.68,0,0,.02)),[-1,1].map(s=>box(.12,1.35,1.4,d,s*1.24,.68,0,0,.02)),extrude(poly([[-.45,0],[.45,0],[.52,.55],[.22,.28],[0,.62],[-.22,.28],[-.52,.55]]),.3,g,0,1.72,0)]},
 album:async()=>{const l=[];const cs=['#e8604a','#4f8dff','#3fd39b'];cs.forEach((c,i)=>{const a=(i-1)*-.2;l.push(group([box(.86,1.2,.05,'#f4f1e8',0,.6,0,0,.02),box(.74,.72,.06,c,0,.74,.006,0,.02),box(.6,.07,.06,'#2a2f31',0,.2,.006,0,.01)],(i-1)*.62,.62+(i==1?.1:0),-.1+i*.05,0,1,0,a))});return[box(2.3,.95,.12,'#7a3413',0,.48,.42,0,.05),box(2.3,.95,.12,'#5c2510',0,.48,-.35,0,.05),box(2.3,.1,.8,'#7a3413',0,.05,.03,0,.03),box(1.1,.34,.04,'#f4f1e8',0,.5,.5,0,.02),l]},
 skins:async()=>{const l=[['#f2b632',{metalness:.8,roughness:.25}],['#3b3f73',{roughness:.35}],['#ff8fc0',{roughness:.45}],['#dfe7ea',{metalness:.9,roughness:.12}]];return Promise.all(l.map(async([c,m],i)=>{const g=await tinted(c,m);g.position.set((i%2)*1.25-.62,0,i<2?-.75:.45);if(i<2)g.position.y=.55;g.rotation.y=.1;return g})).then(a=>[...a,box(2.7,.55,.95,'#59636a',0,.27,-.85)])},
 scenes:async()=>{const l=[],cs=['#f2b632','#4f8dff','#ff5d6c','#3fd39b','#ff8fc0'];for(let i=0;i<26;i++){const a=i*2.4,r=.5+.045*i;l.push(put(new T.BoxGeometry(.15,.1,.03),mat(cs[i%5]),Math.cos(a)*r,1.35+Math.sin(a)*r*.8+.25,Math.sin(i)*.3,i,i*2,i))}return[put(new T.ConeGeometry(.42,.9,28,1,true),mat('#e8604a',{side:2}),0,.45,0,PI),put(new T.TorusGeometry(.42,.05,10,30),mat('#f4f1e8'),0,.9,0,PI/2),extrude(star(.42),.12,'#ffd23c',0,1.55,.3),l]},
 starter:async()=>{const b=await flap();return[b,heap(16,.75,1.0),group([box(1.5,.62,.1,'#1b2023',0,0,0),put(new T.TorusGeometry(.17,.035,8,24),lamp('#ff8a45'),-.45,0,.08),box(.62,.07,.05,lamp('#7dffce'),.22,.1,.08),box(.4,.07,.05,lamp('#7dffce'),.11,-.1,.08)],.1,2.15,-.2,.05,1.15)]},
 pile1:async()=>[stack(-.32,0,3),coin(.55,.4,.1,PI/2-.2,0,-.35),coin(.25,.063,.75,0,1)],
 pile2:async()=>{const b=await flap();return[b,heap(26,.88,1.0),coin(1.35,.4,.7,PI/2-.25,0,-.2,.38)]},
 pile3:async()=>[pallet(),[[-.75,-.45,8],[.1,-.45,11],[.9,-.4,7],[-.75,.45,5],[.1,.45,8],[.9,.45,4]].map(([x,z,n])=>group(stack(0,0,n),x,.35,z))],
 hurry:async()=>{const c=mat('#f4f1e8'),r=mat('#e8604a',{roughness:.35});return[group([put(new T.CylinderGeometry(.95,.95,.3,48),r,0,0,0,PI/2),put(new T.CylinderGeometry(.8,.8,.33,48),c,0,0,0,PI/2),[...Array(12)].map((_,i)=>{const a=i*PI/6;return box(.05,i%3?.1:.18,.03,'#2a2f31',Math.sin(a)*.66,Math.cos(a)*.66,.17).rotateZ(-a)}),box(.09,.55,.04,'#2a2f31',.0,.24,.2),box(.4,.08,.04,'#e8604a',.17,0,.21),put(new T.CylinderGeometry(.09,.09,.05,20),mat('#2a2f31'),0,0,.23,PI/2),box(.2,.24,.2,'#2a2f31',0,1.05,0),box(.42,.16,.24,r,0,1.2,0),box(.16,.22,.18,'#2a2f31',.68,.8,0).rotateZ(-.7)],0,1.15,0,-.25)]},
 cloth:async()=>{const a=await glb('cloth',1.3/5.816000),b=await glb('cloth',1.3/5.816000);a.position.set(-.55,0,-.25);b.position.set(.6,0,.35);a.rotation.y=.2;b.rotation.y=-.1;return[a,b]},
 retry:async()=>{const r=mat('#3fd39b',{roughness:.35});return[put(new T.TorusGeometry(.92,.15,16,60,PI*1.62),r,0,1.2,0,0,0,PI*.5),put(new T.ConeGeometry(.36,.55,4),r,.1,2.12,0,0,0,-PI/2),box(.8,.8,.3,'#f4f1e8',0,1.2,0,0,.09),extrude(poly([[-.24,.02],[-.14,.12],[-.05,.02],[.2,.27],[.29,.17],[-.05,-.17]]),.08,'#2f8f6a',0,1.2,.2,.02)]},
 boss:async()=>{const s=new T.Shape();s.moveTo(-.9,-.42);s.lineTo(-.45,-.42);s.lineTo(-.6,-.85);s.lineTo(-.1,-.42);s.lineTo(.9,-.42);s.lineTo(.9,.5);s.lineTo(-.9,.5);const w=word('LOL',1.6,.72,'#f4f1e8','#1b2023',74);w.position.set(.25,1.98,.72);return[box(1.35,.95,.8,'#4a555c',-.1,.52,0,.12,.1),box(1.05,.6,.06,'#0e1214',-.05,.56,.4,.12,.03),box(.2,.2,.04,lamp('#ff5d6c'),-.28,.6,.46,.12,.03),box(.2,.2,.04,lamp('#ff5d6c'),.2,.6,.41,.12,.03),box(.5,.05,.04,lamp('#ff5d6c'),-.03,.37,.45,.12,.01),extrude(s,.16,'#f4f1e8',.25,1.82,.55),w]},
 rain:async()=>{const c=mat('#dfe7ea',{roughness:.8});const key=(t,x,y,z,r)=>{const w=word(t,.36,.36,'#f4f1e8','#1b2023',150);w.position.set(0,0,.13);return group([box(.46,.46,.22,'#c9c4b6',0,0,0,0,.05),w],x,y,z,-.2,1,0,r)};return[[[-.6,1.85,.45],[0,2.05,.6],[.62,1.88,.45],[-.2,1.75,.5],[.3,1.72,.48]].map(([x,y,r])=>put(new T.SphereGeometry(r,28,20),c,x,y,0)),key('D',-.75,.95,.3,.25),key('U',-.15,.55,.4,-.18),key('C',.42,1.0,.3,.12),key('K',.9,.45,.2,-.3)]},
 gift:async()=>{const r=mat('#e8604a'),y=mat('#ffd76a',{roughness:.35});const bow=s=>put(new T.TorusGeometry(.26,.08,12,30),y,s*.3,1.72,0,0,.3*s,s*.5);return[box(1.6,1.1,1.6,r,0,.55,0,0,.05),box(1.72,.3,1.72,r,0,1.22,0,0,.05),box(.3,1.12,1.64,y,0,.56,0,0,.02),box(1.64,1.12,.3,y,0,.56,0,0,.02),box(.32,.32,1.76,y,0,1.23,0,0,.02),box(1.76,.32,.32,y,0,1.23,0,0,.02),bow(1),bow(-1)]},
 plus:async()=>[group([extrude(poly([[-.26,-.8],[.26,-.8],[.26,-.26],[.8,-.26],[.8,.26],[.26,.26],[.26,.8],[-.26,.8],[-.26,.26],[-.8,.26],[-.8,-.26],[-.26,-.26]]),.34,mat('#3fd39b',{roughness:.35}))],-.1,1.1,0,-.25),coin(.85,.42,.6,PI/2-.2,0,-.3),coin(-.95,.063,.6,0,1)],
}
window.names=Object.keys(S)
const R=new T.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});R.setSize(${CELL}*2,${CELL}*2);R.shadowMap.enabled=true;R.shadowMap.type=T.PCFSoftShadowMap;R.toneMapping=T.ACESFilmicToneMapping;R.toneMappingExposure=1.25
const out=document.getElementById('out').getContext('2d');out.imageSmoothingQuality='high'
const {RoomEnvironment}=await import('three/addons/environments/RoomEnvironment.js');const env=new T.PMREMGenerator(R).fromScene(new RoomEnvironment(),.04).texture
let i=0;for(const n of window.names){const s=new T.Scene();s.environment=env;s.environmentIntensity=.55;const g=new T.Group();g.add(...(await S[n]()).flat(9));s.add(g);g.updateMatrixWorld(true)
 const b=new T.Box3().setFromObject(g),m=b.getCenter(new T.Vector3()),z=b.getSize(new T.Vector3()),k=Math.max(z.y+z.z*.3,z.x*.95+z.z*.25)
 const sun=new T.DirectionalLight('#fff1dc',2.6);sun.position.set(m.x-2.5,m.y+4,m.z+3.2);sun.target.position.copy(m);sun.castShadow=true;sun.shadow.mapSize.set(1024,1024);sun.shadow.normalBias=.03;Object.assign(sun.shadow.camera,{left:-2.4,right:2.4,top:2.4,bottom:-2.4});s.add(sun,sun.target);const back=new T.DirectionalLight('#ff9a5c',1.2);back.position.set(m.x+3,m.y+1,m.z-3);back.target.position.copy(m);s.add(back,back.target)
 const c=new T.PerspectiveCamera(22,1,.1,100);c.position.copy(m).add(new T.Vector3(.55,.42,1).normalize().multiplyScalar(k*2.75));c.lookAt(m);R.render(s,c)
 out.drawImage(R.domElement,(i%5)*${CELL}+4,Math.floor(i/5)*${CELL}+4,${CELL}-8,${CELL}-8);i++}
window.ready=true
</script>`
const roots = { three: THREE, jsm: join(THREE, '../examples/jsm'), glb: GLB }
const server = createServer((q, a) => {
  const [, root, ...rest] = q.url.split('/')
  if (root === 'page') return a.writeHead(200, { 'content-type': 'text/html' }).end(html)
  const file = join(roots[root] ?? '/nope', rest.join('/'))
  existsSync(file) ? a.writeHead(200, { 'content-type': file.endsWith('.js') ? 'text/javascript' : 'application/octet-stream' }).end(readFileSync(file)) : a.writeHead(404).end()
}).listen(0)
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--no-proxy-server'] })
const p = await b.newPage({ viewport: { width: 1024, height: 1024 } })
p.on('pageerror', (e) => console.log(e.message))
await p.goto(`http://127.0.0.1:${server.address().port}/page`)
await p.waitForFunction(() => window.ready, null, { timeout: 50000 })
writeFileSync(process.argv[2], Buffer.from((await p.evaluate(() => document.getElementById('out').toDataURL())).split(',')[1], 'base64'))
console.log((await p.evaluate(() => window.names)).join(' '))
await b.close()
server.close()
