const { chromium } = require('playwright');
(async()=>{ const b=await chromium.launch(); const p=await b.newPage({viewport:{width:390,height:844}}); await p.goto('file:///home/user/coordinatore/guida/pagina/index.html'); await p.waitForTimeout(500);
 await p.selectOption('#vai','torre'); for(let i=0;i<8;i++){await p.waitForTimeout(500); console.log(await p.evaluate(()=>[Math.round(document.getElementById('torre').getBoundingClientRect().top),document.body.scrollHeight]));} await b.close(); })();
