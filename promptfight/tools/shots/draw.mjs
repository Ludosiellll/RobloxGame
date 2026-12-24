// Рисует снимки, записанные record.luau: node draw.mjs <папка> <папка с three/build> <папка со шрифтами> [начало имени]
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const [dir, three, fonts, only = ''] = process.argv.slice(2)
const face = ['latin', 'cyrillic'].flatMap((s) => [500, 800].map((w) => {
  const data = readFileSync(join(fonts, `m-plus-rounded-1c-${s}-${w}-normal.woff2`)).toString('base64')
  const range = s === 'latin' ? 'U+0000-02FF,U+2000-20CF' : 'U+0400-04FF,U+2116'
  return `@font-face{font-family:hand;font-weight:${w};src:url(data:font/woff2;base64,${data});unicode-range:${range}}`
})).join('')

const page$ = `<!DOCTYPE html><meta charset=utf-8><style>${face}
html,body{margin:0;height:100%;overflow:hidden;background:#000;font-family:hand,sans-serif}
canvas,#gui{position:absolute;left:0;top:0}#gui{width:100%;height:100%}
#gui div,.surface div{position:absolute;box-sizing:border-box}</style><canvas id=c></canvas><div id=gui></div>
<script type=module>
import * as T from 'THREE_URL'
const LINE=1.395
const css=(c,a=1)=>'rgba('+c.map(v=>Math.round(v*255)).join(',')+','+a.toFixed(3)+')'
const arr=v=>Array.isArray(v)?v:[]
const lin=c=>new T.Color().setRGB(c[0],c[1],c[2],T.SRGBColorSpace)
// ---- геометрия
const wedge=()=>{const g=new T.BufferGeometry();const p=[[-.5,-.5,-.5],[.5,-.5,-.5],[-.5,-.5,.5],[.5,-.5,.5],[-.5,.5,.5],[.5,.5,.5]];
 const f=[[0,1,3],[0,3,2],[2,3,5],[2,5,4],[0,4,5],[0,5,1],[0,2,4],[1,5,3]];g.setAttribute('position',new T.Float32BufferAttribute(f.flat().flatMap(i=>p[i]),3));g.computeVertexNormals();return g}
const corner=()=>{const g=new T.BufferGeometry();const p=[[-.5,-.5,-.5],[.5,-.5,-.5],[-.5,-.5,.5],[.5,-.5,.5],[.5,.5,-.5]];
 const f=[[0,1,3],[0,3,2],[0,4,1],[1,4,3],[3,4,2],[2,4,0]];g.setAttribute('position',new T.Float32BufferAttribute(f.flat().flatMap(i=>p[i]),3));g.computeVertexNormals();return g}
const G={Block:new T.BoxGeometry(1,1,1),Ball:new T.SphereGeometry(.5,28,18),Cylinder:new T.CylinderGeometry(.5,.5,1,32).rotateZ(Math.PI/2),Tube:new T.CylinderGeometry(.5,.5,1,32),
 Cone:new T.ConeGeometry(.5,1,28),Ring:new T.TorusGeometry(.42,.08,10,32),Wedge:wedge(),WedgePart:wedge(),CornerWedgePart:corner()}
const mat4=c=>new T.Matrix4().set(c[3],c[4],c[5],c[0],c[6],c[7],c[8],c[1],c[9],c[10],c[11],c[2],0,0,0,1)
function fill(scene,parts,shadow){const groups=new Map
 for(const p of parts){const g=G[p.k]??G.Block;let s=p.s.slice();
  if(p.k==='Ball'&&!p.scaled){}
  if(p.k==='Ring')s=[p.s[0],p.s[1],p.s[2]*6.25/1]
  if(p.m==='ForceField')p.a*=.35;const see=p.a<.98,neon=p.m==='Neon',metal=p.m==='Metal'||p.m==='DiamondPlate',glass=p.m==='Glass'
  const key=[p.k,see?p.a:1,neon,metal,glass].join();if(!groups.has(key))groups.set(key,{g,see,a:p.a,neon,metal,glass,list:[]});groups.get(key).list.push([mat4(p.c).scale(new T.Vector3(...s)),lin(p.rgb)])}
 for(const b of groups.values()){const M=b.neon?new T.MeshBasicMaterial():new T.MeshStandardMaterial({roughness:b.metal?.35:b.glass?.1:.62,metalness:b.metal?.35:0,flatShading:false})
  if(b.see){M.transparent=true;M.opacity=b.a;M.depthWrite=b.a>.6}
  const m=new T.InstancedMesh(b.g,M,b.list.length);b.list.forEach(([x,c],i)=>{m.setMatrixAt(i,x);m.setColorAt(i,b.neon?c.clone().multiplyScalar(1.15):c)});m.castShadow=shadow&&!b.see&&!b.neon;m.receiveShadow=shadow;m.frustumCulled=false;scene.add(m)}}
function camera(c,fov,aspect){const k=new T.PerspectiveCamera(fov,aspect,.1,3000);k.matrixAutoUpdate=false;k.matrix.copy(mat4(c));k.matrixWorld.copy(k.matrix);k.matrixWorldInverse.copy(k.matrix).invert();return k}
function lights(scene,shadow){scene.add(new T.HemisphereLight(0xffffff,0xd9cbb8,1.75));const s=new T.DirectionalLight(0xfff1dd,2.1);s.position.set(-70,130,60);if(shadow){s.castShadow=true;s.shadow.mapSize.set(4096,4096);Object.assign(s.shadow.camera,{left:-190,right:190,top:190,bottom:-190,near:1,far:420});s.shadow.bias=-.0004;s.shadow.normalBias=.12}scene.add(s,s.target)}
// ---- экран
const esc=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;')
const across={Left:'flex-start',Right:'flex-end',Center:'center'},down={Top:'flex-start',Bottom:'flex-end',Center:'center'}
let views=[]
function draw(n,px,py){let s='left:'+(n.x-px)+'px;top:'+(n.y-py)+'px;width:'+n.w+'px;height:'+n.h+'px;z-index:'+(n.z??0)+';'
 if(n.clip)s+='overflow:hidden;';if(n.alpha>0)s+='background:'+css(n.back,n.alpha)+';';if(n.round)s+='border-radius:'+n.round+'px;'
 const k=n.stroke;if(k)s+=(k.border||n.text===undefined)?'box-shadow:0 0 0 '+k.thick+'px '+css(k.color,k.alpha)+';':'-webkit-text-stroke:'+k.thick*2+'px '+css(k.color,k.alpha)+';paint-order:stroke fill;'
 let inner='';if(n.text!==undefined){const pad=n.pad??[0,0];s+='padding:0 '+pad[1]+'px 0 '+pad[0]+'px;display:flex;justify-content:'+across[n.across]+';align-items:'+down[n.down]+';color:'+css(n.color,n.ink)+';text-align:'+n.across.toLowerCase()+';white-space:'+(n.wrap?'pre-wrap':'pre')+';font-weight:'+(n.bold?800:500)+';font-size:'+n.size/LINE+'px;line-height:'+n.size*n.line+'px;'
  inner='<span'+(n.cut?' style="overflow:hidden;text-overflow:ellipsis"':'')+'>'+esc(n.text)+'</span>'}
 if(n.view){const id='v'+views.length;views.push({id,...n.view,w:n.w,h:n.h});inner+='<canvas id='+id+' style="width:100%;height:100%"></canvas>'}
 return '<div style="'+s+'">'+inner+arr(n.children).map(c=>draw(c,n.x,n.y)).join('')+'</div>'}
// ---- надписи в мире: рисуем на холсте простым кодом
function paint(ctx,n,k){ctx.save();const x=n.x*k,y=n.y*k,w=n.w*k,h=n.h*k
 if(n.clip){ctx.beginPath();ctx.rect(x,y,w,h);ctx.clip()}
 if(n.alpha>0||n.stroke?.border){ctx.beginPath();ctx.roundRect(x,y,w,h,Math.min((n.round??0)*k,w/2,h/2));if(n.alpha>0){ctx.fillStyle=css(n.back,n.alpha);ctx.fill()}if(n.stroke?.border){ctx.lineWidth=n.stroke.thick*k*2;ctx.strokeStyle=css(n.stroke.color,n.stroke.alpha);ctx.stroke()}}
 if(n.text){const size=n.size*k;ctx.font=(n.bold?800:500)+' '+size/LINE+'px hand';ctx.textBaseline='middle';ctx.textAlign=n.across.toLowerCase();const lines=[]
  for(const row of n.text.split('\\n')){let cur='';for(const word of row.split(' ')){const t=cur?cur+' '+word:word;if(n.wrap&&cur&&ctx.measureText(t).width>w){lines.push(cur);cur=word}else cur=t}lines.push(cur)}
  const step=size*n.line,all=step*lines.length;let ty=n.down==='Top'?y:n.down==='Bottom'?y+h-all:y+(h-all)/2;const tx=n.across==='Left'?x+(n.pad?.[0]??0)*k:n.across==='Right'?x+w:x+w/2
  for(const l of lines){ty+=step/2;if(n.stroke&&!n.stroke.border){ctx.lineWidth=n.stroke.thick*2*k;ctx.lineJoin='round';ctx.strokeStyle=css(n.stroke.color,n.stroke.alpha*n.ink);ctx.strokeText(l,tx,ty)}ctx.fillStyle=css(n.color,n.ink);ctx.fillText(l,tx,ty);ty+=step/2}}
 for(const c of arr(n.children).slice().sort((a,b)=>(a.z??0)-(b.z??0)))paint(ctx,c,k);ctx.restore()}
function canvasOf(nodes,w,h,max){const k=Math.min(max/Math.max(w,h),3),c=document.createElement('canvas');c.width=Math.max(2,Math.ceil(w*k));c.height=Math.max(2,Math.ceil(h*k));const x=c.getContext('2d');for(const n of arr(nodes).slice().sort((a,b)=>(a.z??0)-(b.z??0)))paint(x,n,k);const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;t.anisotropy=8;return t}
window.show=async(d)=>{await Promise.all([500,800].map(w=>document.fonts.load(w+' 20px hand','aЖ')));const [w,h]=d.view
 const r=new T.WebGLRenderer({canvas:document.getElementById('c'),antialias:true,preserveDrawingBuffer:true});r.setPixelRatio(devicePixelRatio);r.setSize(w,h);r.shadowMap.enabled=true;r.shadowMap.type=T.PCFSoftShadowMap
 const s=new T.Scene();s.background=new T.Color('#cfe0ea');lights(s,true);for(const l of arr(d.lamps)){const q=new T.PointLight(lin(l.rgb),l.k*2.2,l.r,0);q.position.set(...l.p);s.add(q)}fill(s,d.parts,true);const cam=camera(d.cam,d.fov,w/h)
 const eye=new T.Vector3().setFromMatrixPosition(cam.matrixWorld)
 for(const f of arr(d.surfaces)){if(f.far&&eye.distanceTo(new T.Vector3(f.c[0],f.c[1],f.c[2]))>f.far)continue
  const [x,y,z]=f.s,side=f.face==='Left'||f.face==='Right',lid=f.face==='Top'||f.face==='Bottom';const g=new T.PlaneGeometry(side||lid?z:x,lid?x:y);const e=.03
  if(f.face==='Front')g.rotateY(Math.PI).translate(0,0,-z/2-e);else if(f.face==='Back')g.translate(0,0,z/2+e);else if(f.face==='Right')g.rotateY(Math.PI/2).translate(x/2+e,0,0);else if(f.face==='Left')g.rotateY(-Math.PI/2).translate(-x/2-e,0,0);else if(f.face==='Top')g.rotateX(-Math.PI/2).rotateY(Math.PI/2).translate(0,y/2+e,0);else g.rotateX(Math.PI/2).translate(0,-y/2-e,0)
  const m=new T.Mesh(g,new T.MeshBasicMaterial({map:canvasOf(f.nodes,f.w,f.h,1024),transparent:true,polygonOffset:true,polygonOffsetFactor:-1}));m.matrixAutoUpdate=false;m.matrix.copy(mat4(f.c));m.matrixWorld.copy(m.matrix);s.add(m)}
 r.render(s,cam);views=[]
 let html='';for(const b of arr(d.boards)){const p=new T.Vector3(...b.p);if(b.far&&eye.distanceTo(p)>b.far)continue;const v=p.clone().applyMatrix4(cam.matrixWorldInverse);if(v.z>0)continue;v.applyMatrix4(cam.projectionMatrix);const X=(v.x+1)/2*w-b.w/2+b.off[0]*b.w,Y=(1-v.y)/2*h-b.h/2-b.off[1]*b.h
  html+='<div style="left:'+X+'px;top:'+Y+'px;width:'+b.w+'px;height:'+b.h+'px">'+arr(b.nodes).map(n=>draw(n,0,0)).join('')+'</div>'}
 html='<div style="inset:0;z-index:0">'+html+'</div><div style="inset:0;z-index:1">'+arr(d.gui).map(n=>draw(n,0,0)).join('')+'</div>'
 document.getElementById('gui').innerHTML=html
 if(views.length){const R=new T.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});for(const v of views){const S=new T.Scene();lights(S,false);fill(S,arr(v.parts),false);R.setPixelRatio(2);R.setSize(v.w,v.h);R.render(S,camera(v.cam,v.fov,v.w/v.h));const c=document.getElementById(v.id);c.width=v.w*2;c.height=v.h*2;c.getContext('2d').drawImage(R.domElement,0,0)}}
}
window.ready=true
</script>`
mkdirSync(join(dir, 'png'), { recursive: true })
const html = join(dir, 'draw.html')
// file:// не отдаёт модули, поэтому three лежит прямо в странице
const three64 = 'data:text/javascript;base64,' + readFileSync(join(three, 'three.module.min.js')).toString('base64')
writeFileSync(html, page$.replace('THREE_URL', three64))
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] })
const names = readdirSync(dir).filter((f) => f.endsWith('.json') && f.startsWith(only))
const work = async () => {
  for (let f; (f = names.shift()); ) {
    const d = JSON.parse(readFileSync(join(dir, f), 'utf8'))
    const page = await browser.newPage({ viewport: { width: d.view[0], height: d.view[1] }, deviceScaleFactor: 1 })
    page.on('pageerror', (e) => console.log(f, e.message))
    page.on('console', (m) => m.type() === 'error' && console.log(f, m.text()))
    await page.goto('file://' + resolve(html))
    await page.waitForFunction(() => window.ready)
    await page.evaluate((x) => window.show(x), d)
    await page.screenshot({ path: join(dir, 'png', f.replace('.json', '.png')) })
    await page.close()
  }
}
await Promise.all([work(), work(), work()])
await browser.close()
