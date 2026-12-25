const { chromium } = require('playwright');
(async()=>{ const b=await chromium.launch(); const err=[];
 for (const [n,w,h] of [['tel',390,844],['pc',1180,800]]) { const p=await b.newPage({viewport:{width:w,height:h}}); p.on('pageerror',e=>err.push(n+' '+e.message)); p.on('console',m=>{if(m.type()==='error')err.push(n+' '+m.text())});
  await p.goto('file:///home/user/coordinatore/guida/pagina/index.html',{waitUntil:'load',timeout:30000}).catch(e=>err.push(e.message)); await p.waitForTimeout(1200);
  const larg=await p.evaluate(()=>[document.documentElement.scrollWidth,innerWidth,document.body.scrollHeight,document.fonts.check('700 40px "Sansita Swashed"')]); console.log(n,larg);
  await p.evaluate(()=>document.querySelectorAll('img').forEach(i=>i.loading='eager')); await p.waitForTimeout(600);
  await p.screenshot({path:`/home/user/coordinatore/guida/vista_${n}.png`,fullPage:true}); await p.close(); }
 console.log(err.slice(0,6)); await b.close(); })();
