const check=(ok,label)=>{if(!ok)throw Error(label)};
function verifyScreen(){
  const text=()=>$("results").textContent;
  check(text().includes("11 个区间"),"default");
  $("reroute").click();
  check(text().includes("14 个区间")&&text().includes("区间 +3"),"reroute");
  $("isolate").click();
  check(text().includes("不可达"),"unreachable");
  $("bus").click();
  check(text().includes("B828下行")&&text().includes("4 个区间"),"bus");
  $("swap").click();
  check(text().includes("B828上行")&&text().includes("3 个区间"),"swap");
  $("start").value="无此站";
  $("search").requestSubmit();
  check(text().includes("未找到"),"unknown");
  demo("深圳北站","深圳北","");
  check(text().includes("已在目的地"),"alias");
  $("reroute").click();
  check(document.documentElement.scrollWidth<=innerWidth,"overflow");
}
try{verifyScreen();document.querySelector("h1").textContent="PASS · 8 项界面检查通过"}
catch(err){document.querySelector("h1").textContent="FAIL "+err}
function mapChecks(){
  $("atlas").click();
  check($("official").hostname==="www.szmc.net","official network");
  check($("legend").children.length===rail.length,"rail patterns");
  check(!svg.innerHTML.includes("NaN"),"coordinates");
  $("lineQuery").value="B828";$("showLine").click();
  check(svg.querySelectorAll("g").length===3,"outbound");
  $("direction").value="下行";$("direction").dispatchEvent(new Event("change"));
  check(svg.querySelectorAll("g").length===4,"inbound");
  svg.querySelector("circle").dispatchEvent(new MouseEvent("click",{bubbles:true}));
  $("stationInfo").querySelector("button").click();
  check($("start").value==="联创科技园二期","station");
  $("atlas").click();$("legend").firstChild.click();$("plus").click();
  check(box[2]<initial[2],"zoom");$("reset").click();
  check(document.documentElement.scrollWidth<=innerWidth,"map overflow");
  $("whole").click();
}
try{mapChecks();document.querySelector("h1").textContent+=" · 地图通过"}
catch(err){document.querySelector("h1").textContent="FAIL "+err}
