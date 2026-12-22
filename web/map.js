// Original schematic grid. Anchor interchanges and termini; intermediate
// stations follow the audited order, with no inferred street coordinates.
const anchors={
  罗湖:[844,563],老街:[827,483],大剧院:[784,510],科学馆:[715,510],岗厦:[570,510],会展中心:[528,510],购物公园:[488,510],车公庙:[405,510],世界之窗:[319,510],深大:[228,510],桃园:[180,510],前海湾:[106,466],宝安中心:[106,400],机场东:[106,260],
  赤湾:[110,633],海上世界:[180,633],后海:[262,586],科苑:[274,551],安托山:[405,430],景田:[452,404],福田:[488,457],市民中心:[528,457],岗厦北:[570,457],华强北:[655,457],湖贝:[850,510],黄贝岭:[900,510],溪涌:[1165,510],
  福保:[488,610],石厦:[488,558],少年宫:[528,410],莲花村:[570,410],华新:[655,410],通新岭:[715,410],红岭:[779,410],田贝:[851,370],布吉:[904,290],大运:[1005,185],双龙:[1005,91],坪地六联:[1005,28],
  福田口岸:[567,635],福民:[528,558],上梅林:[528,350],深圳北:[528,270],红山:[528,222],牛湖:[528,30],
  前湾:[110,565],灵芝:[180,366],留仙洞:[266,328],西丽:[338,328],五和:[690,245],太安:[900,370],
  八卦岭:[715,348],银湖:[657,302],上屋:[311,198],凤凰城:[277,122],光明:[218,122],公明广场:[158,122],松岗:[83,122],
  深理工:[218,32],光明城:[334,122],深大丽湖:[338,246],华强南:[655,541],黄木岗:[655,367],红岭北:[779,348],
  南油:[199,566],粤海门:[251,527],红树湾南:[349,566],孖岭:[600,325],红岭南:[779,549],文锦:[927,597],
  双拥街:[754,50],南山:[178,543],机场北:[49,238],福永:[78,200],碧头:[44,60],左炮台东:[43,633],国展:[42,161],国展北:[42,122],
  深圳湾口岸:[321,628],李松蓢:[141,42],沙田:[1166,153],坪山围:[1090,153],田心:[1166,80],园山西坑:[1112,316],会展城:[42,95]
};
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
let box,initial,active,drag,moved=false,lastWidth=0;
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
// Offset parallel services so that both remain visible between common hubs.
const bends={
  "5号线":{前海湾:[135,427],黄贝岭:[870,529],湖贝:[821,530]},
  "6号线":{深圳北:[550,246]},
  "10号线":{福民:[567,576]},
  "11号线":{岗厦北:[539,437],红岭南:[728,578]},
  "12号线":{国展:[23,142]},
  "13号线":{后海:[237,564],凤凰城:[222,92]},
  "14号线":{大运:[934,211]},
  "16号线":{双龙:[1044,138]}
};
function project(line){
  const points=[];
  let prev=0;
  line.stops.forEach((s,i)=>{
    if(!anchors[s])return;
    const [x,y]=anchors[s];
    points[i]=[x,y];
    if(i>0){
      const [a,b]=points[prev];
      const mid=bends[line.name]?.[line.stops[prev]];
      for(let k=prev+1;k<i;k++){
        const t=(k-prev)/(i-prev);
        points[k]=mid?[a,b].map((v,d)=>v*(1-t)**2+2*mid[d]*t*(1-t)+[x,y][d]*t*t):[a+(x-a)*t,b+(y-b)*t];
      }
    }
    prev=i;
  });
  return points;
}
function drawPath(l,pts){
  const pathPts=[];
  pts.forEach((p,i)=>{
    pathPts.push(p);
    const mid=bends[l.name]?.[l.stops[i]];
    if(!active && mid && anchors[l.stops[i+1]])pathPts.push(mid);
  });
  const path=node("polyline",{points:pathPts.map(p=>p.join(",")).join(" "),stroke:color(l),"stroke-width":active?5:4,fill:"none","stroke-linejoin":"round","stroke-linecap":"round","data-line":l.name});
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
  if(active||box[2]===lastWidth)return;
  lastWidth=box[2];
  const scale=Math.min(svg.clientWidth/box[2],svg.clientHeight/box[3]);
  const size=Math.min(16,Math.max(4,12/scale)),taken=[];
  const groups=[...svg.querySelectorAll("g")].sort((a,b)=>Number(!!anchors[b.dataset.stop])-Number(!!anchors[a.dataset.stop]));
  for(const g of groups){
    const s=g.dataset.stop,t=g.querySelector("text");
    const {e:x,f:y}=g.transform.baseVal.getItem(0).matrix;
    t.style.display="none";
    if(!anchors[s]&&scale<1.45)continue;
    const half=size*s.length/2+2;
    for(const dy of [-8-size/2,8+size/2]){
      if(taken.some(([a,b,w])=>Math.abs(a-x)<w+half&&Math.abs(b-y-dy)<size+3))continue;
      t.style.display="";t.setAttribute("font-size",size);t.setAttribute("y",dy+size*.35);
      taken.push([x,y+dy,half]);break;
    }
  }
}
function showMap(line){
  switchView(true);active=line;lastWidth=0;
  svg.replaceChildren();$("legend").replaceChildren();
  const dir=$("direction");dir.replaceChildren();dir.hidden=!line?.dir;
  $("lineQuery").value=line?.name||"";
  if(!line){
    initial=[-10,-5,1220,682];
    const plotted=new Map();
    for(const l of rail){
      const b=action(l.name,()=>showMap(l));b.style.background=color(l);$("legend").append(b);
      const pts=project(l);drawPath(l,pts);
      l.stops.forEach((s,i)=>plotted.set(s,[...pts[i],l]));
    }
    for(const [s,[x,y,l]] of plotted)marker(s,x,y,l,true);
    info.replaceChildren(el("b","","深圳地铁全网"),el("span","","351 个站名 · 2/8 号线贯通 · 放大查看中间站"));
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
  if(!active&&svg.clientWidth<650)box=[396,179,392,520];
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
  else if(e.target.dataset.line)showMap(byLine.get(e.target.dataset.line)[0]);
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
