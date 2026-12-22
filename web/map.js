const rail=lines.filter(l=>!l.dir);
const palette=["#007b5e","#b85b16","#1674b7","#b93253","#754da3","#147c85","#4e7042","#385783","#89601a","#b83278","#563f86","#197188","#a14821","#887127","#275877","#3665a2"];
const color=l=>l.dir?"#17695a":palette[rail.indexOf(l)];
const byLine=new Map(),byStop=new Map();
for(const line of lines){
  if(!byLine.has(line.name))byLine.set(line.name,[]);
  byLine.get(line.name).push(line);
  for(const stop of line.stops){
    if(!byStop.has(stop))byStop.set(stop,new Set());
    byStop.get(stop).add(line);
  }
}
for(const name of byLine.keys())$("services").append(new Option(name,name));
const svg=$("diagram"),info=$("stationInfo");
let box,initial,active,drag,moved=false;
function node(type,attrs,parent=svg){
  const e=document.createElementNS("http://www.w3.org/2000/svg",type);
  for(const [k,v] of Object.entries(attrs))e.setAttribute(k,v);
  parent.append(e);return e;
}
function action(label,fn,cls=""){
  const b=el("button",cls,label);b.onclick=fn;return b;
}
function switchView(map){
  $("planPanel").hidden=map;$("mapPanel").hidden=!map;
  $("planner").setAttribute("aria-pressed",!map);
  $("atlas").setAttribute("aria-pressed",map);
}
function pick(s){
  svg.querySelectorAll("g").forEach(g=>g.classList.toggle("selected",g.dataset.stop===s));
  info.replaceChildren(el("b","",s));
  for(const [id,label] of [["start","设为起点"],["end","设为终点"]]){
    info.append(action(label,()=>{$(id).value=s;switchView(false);render()},"primary"));
  }
  if(["湖贝","福田口岸","红岭南"].includes(s))info.append(el("span","","跨线需出站重新计费"));
  for(const l of byStop.get(s))info.append(action(l.name+l.dir,()=>showMap(l)));
}
function drawPath(l,pts){
  const path=node("polyline",{points:pts.map(p=>p.join(",")).join(" "),stroke:color(l),"stroke-width":5,fill:"none","stroke-linejoin":"round","stroke-linecap":"round"});
  node("title",{},path).textContent=l.name+l.dir;
}
function marker(s,x,y,l,showLabel,idx){
  const hub=byStop.get(s).size>1;
  const g=node("g",{"data-stop":s,role:"button","aria-label":s,tabindex:active?0:-1,transform:"translate("+x+" "+y+")"});
  node("title",{},g).textContent=s+" · "+[...byStop.get(s)].map(t=>t.name+t.dir).join(" / ");
  node("circle",{r:active?8:hub?5:2.6,fill:"white",stroke:hub?"#173634":color(l),"stroke-width":active?3:1.8},g);
  if(showLabel){
    const t=node("text",active?{y:21,"writing-mode":"vertical-rl","font-size":14,"letter-spacing":1}:{y:-10,"text-anchor":"middle","font-size":12,"font-weight":650},g);
    t.textContent=s;
  }
  if(active)node("text",{y:-16,"text-anchor":"middle","font-size":11},g).textContent=idx+1;
}
function view(){
  svg.setAttribute("viewBox",box.join(" "));
}
let ownMap=null;
$("ownImage").onchange=async e=>{
  const file=e.target.files[0];
  if(!file)return;
  if(!["image/png","image/jpeg","image/webp"].includes(file.type)){info.textContent="请选择 PNG、JPEG 或 WebP 图片";return}
  const img=new Image();
  img.src=URL.createObjectURL(file);
  try{
    await img.decode();
    if(ownMap)URL.revokeObjectURL(ownMap.src);
    ownMap=img;showMap(null);
  }catch{URL.revokeObjectURL(img.src);info.textContent="图片无法读取，请重新选择"}
};
function showMap(line){
  switchView(true);active=line;document.querySelector(".chart").hidden=false;
  svg.replaceChildren();$("legend").replaceChildren();
  const dir=$("direction");dir.replaceChildren();dir.hidden=!line?.dir;
  $("lineQuery").value=line?.name||"";
  if(!line){
    for(const l of rail){
      const b=action(l.name,()=>showMap(l));b.style.background=color(l);$("legend").append(b);
    }
    info.replaceChildren(el("b","","深圳轨道交通"),el("span","sub","全网以深圳地铁官网为准。上方线路按钮可查看本地单线站序。"));
    if(!ownMap){document.querySelector(".chart").hidden=true;return}
    initial=[0,0,ownMap.naturalWidth,ownMap.naturalHeight];
    node("image",{href:ownMap.src,width:initial[2],height:initial[3]});
    info.textContent="本机图片 · 仅在当前页面显示，关闭后失效";
  }else{
    for(const l of byLine.get(line.name))dir.add(new Option(l.dir+" · 往"+l.stops.at(-1),l.dir));
    dir.value=line.dir;
    const cols=innerWidth<700?7:16;
    const rows=Math.ceil(line.stops.length/cols);
    const gap=Math.max(...line.stops.map(s=>s.length))*15+79;
    const pts=line.stops.map((_,i)=>{
      const row=Math.floor(i/cols),c=i%cols;
      return [48+(row%2?cols-1-c:c)*54,45+row*gap];
    });
    initial=[0,0,(Math.min(cols,pts.length)-1)*54+96,rows*gap+30];
    drawPath(line,pts);
    line.stops.forEach((s,i)=>marker(s,...pts[i],line,true,i));
    $("legend").append(el("b","",line.name+line.dir+"　"+line.stops[0]+" → "+line.stops.at(-1)),el("span","sub",line.stops.length+" 站次 · 按编号顺序阅读"));
    info.replaceChildren(el("span","","点击站名查看经过的线路或设置起终点"));
  }
  box=initial.slice();

  if(active&&initial[3]>svg.clientHeight*1.35)box=[0,0,Math.min(initial[2],svg.clientWidth*1.25),svg.clientHeight*1.25];
  view();
}
function zoom(factor,px=.5,py=.5){
  const w=box[2],h=box[3];
  const ratio=Math.min(initial[2]*1.5/w,Math.max(initial[2]/12/w,factor));
  box=[box[0]+w*(1-ratio)*px,box[1]+h*(1-ratio)*py,w*ratio,h*ratio];view();
}
function pos(e){return new DOMPoint(e.clientX,e.clientY).matrixTransform(svg.getScreenCTM().inverse())}
svg.onwheel=e=>{
  e.preventDefault();const p=pos(e);
  zoom(e.deltaY>0?1.22:1/1.22,(p.x-box[0])/box[2],(p.y-box[1])/box[3]);
};
svg.onpointerdown=e=>{drag=[pos(e),e.clientX,e.clientY];moved=false};
svg.onpointermove=e=>{
  if(!drag)return;
  if(!moved&&Math.hypot(e.clientX-drag[1],e.clientY-drag[2])<5)return;
  moved=true;svg.setPointerCapture(e.pointerId);
  const p=pos(e);box[0]+=drag[0].x-p.x;box[1]+=drag[0].y-p.y;view();
};
svg.onpointerup=svg.onpointercancel=()=>{drag=null};
svg.onclick=e=>{
  if(moved)return;
  const g=e.target.closest("[data-stop]");
  if(g)pick(g.dataset.stop);

};
svg.onkeydown=e=>{if(e.key==="Enter"&&e.target.dataset.stop)pick(e.target.dataset.stop)};
$("plus").onclick=()=>zoom(.68);$("minus").onclick=()=>zoom(1.45);
$("reset").onclick=()=>{box=initial.slice();view()};
$("planner").onclick=()=>switchView(false);
$("atlas").onclick=$("whole").onclick=()=>showMap(null);
$("direction").onchange=()=>showMap(byLine.get(active.name).find(l=>l.dir===$("direction").value));
$("showLine").onclick=()=>{
  const q=$("lineQuery").value.trim().toUpperCase();
  const group=byLine.get(q)||byLine.get(q+"号线")||(["2号线","8号线"].includes(q)&&byLine.get("2号线&8号线"));
  if(group)showMap(group[0]);else info.replaceChildren(el("b","","未找到线路，请从候选列表中选择"));
};
$("lineQuery").onkeydown=e=>{if(e.key==="Enter")$("showLine").click()};
