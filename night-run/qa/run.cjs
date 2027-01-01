process.chdir(__dirname+'/..');
const vm=require('vm'),fs=require('fs'),sharp=require('sharp');
const Tlib=require('../r9/three.min.js');
let byId={};
const cpu=process.argv[2]?.endsWith('projection.js');
function context(k){
 if(k==='webgl2')return cpu?null:{};
 let gr={addColorStop(){}};
 return new Proxy({createImageData:(width,height)=>{env.width=width;env.height=height;return {data:new Uint8ClampedArray(width*height*4)}},getImageData:()=>({data:new Uint8Array(1)}),createRadialGradient:()=>gr,createLinearGradient:()=>gr},{get:(o,k)=>o[k]||(()=>{})});
}
function cell(){
 let o={firstElementChild:{style:{}},style:{setProperty(){}},classList:{toggle(){},add(){},remove(){}},appendChild(){},replaceChildren(){},addEventListener(){},getContext:context};return o
}
let env={projected:new WeakMap(),THREE:Tlib,document:{getElementById:id=>byId[id]??=cell(),querySelectorAll:()=>[],createElement:cell,body:cell(),addEventListener(){}},navigator:{maxTouchPoints:1},innerWidth:852,innerHeight:393,devicePixelRatio:2,Audio:class{pause(){} play(){return Promise.resolve()}src=''},requestAnimationFrame(){},addEventListener(){},console,TextDecoder,URL,Blob,Response,DecompressionStream,localStorage:{getItem:k=>null,setItem(){}},fetch:async path=>new Response(fs.readFileSync('./r9/'+path))};env.window=env;
Tlib.WebGLRenderer=class {render(scene,cam){scene.updateMatrixWorld();cam.updateMatrixWorld()}setPixelRatio(){}setSize(){}};
Tlib.TextureLoader.prototype.loadAsync=async url=>{let raw=await (await fetch(url)).arrayBuffer(),{data,info}=await sharp(Buffer.from(raw)).removeAlpha().raw().toBuffer({resolveWithObject:true});return new Tlib.Texture({data,...info})};
vm.createContext(env);
let src=['rig','software','city','jobs','play'].map(p=>fs.readFileSync('r9/'+p+'.js','utf8')).join('\n').replace('loadGame().catch','var ready=loadGame().catch');
if(cpu)src=src.replace('const light=a.rigged','projected.set(mesh,verts.slice());const light=a.rigged');
vm.runInContext(src,env);
env.ready.then(()=>{env.fs=fs;vm.runInContext(fs.readFileSync(process.argv[2]||'qa/bot.js','utf8'),env)}).catch(e=>{console.error(e);process.exitCode=1})
