const { chromium } = require('playwright');
(async()=>{ const b=await chromium.launch(); const c=await b.newContext({viewport:{width:390,height:844}}); const p=await c.newPage(); const err=[]; p.on('pageerror',e=>err.push(e.message));
 const u='file:///home/user/coordinatore/guida/pagina/index.html'; await p.goto(u); await p.waitForTimeout(500);
 for(const i of ['corridoi-1','corridoi-2','corridoi-3','sala-1']) await p.check('#'+i); await p.check('#foto-1'); await p.check('#foto-9');
 console.log(await p.textContent('#conto'), await p.evaluate(()=>[...document.querySelectorAll('.album .presa')].map(a=>a.textContent)));
 await p.reload(); await p.waitForTimeout(500); console.log('dopo il ricarico', await p.evaluate(()=>[...document.querySelectorAll('input:checked')].map(x=>x.id)));
 await p.click('#riprendi'); await p.waitForTimeout(900); console.log('ripreso a', await p.evaluate(()=>document.activeElement.id), 'zona', await p.inputValue('#vai'));
 await p.selectOption('#vai','torre'); await p.waitForTimeout(1200); console.log('torre in cima a', await p.evaluate(()=>Math.round(document.getElementById('torre').getBoundingClientRect().top)));
 await p.click('#tunnel .lei summary'); console.log('aperto', await p.evaluate(()=>document.querySelector('#tunnel .lei').open), err); await b.close(); })();
