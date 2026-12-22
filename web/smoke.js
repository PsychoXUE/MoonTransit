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
