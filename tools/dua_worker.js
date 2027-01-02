// Nusuk dua inbox. The long code in the family link is a capability:
// anyone holding the link can add a dua, and the owner's app uses the
// same code to fetch and then delete delivered duas. No phone number,
// account, or owner identity is stored. Rows expire after 90 days.
const CODE_RE = /^[A-Za-z0-9_-]{32,80}$/;
const MAX_PER_CODE_HOUR = 30;
const MAX_PER_IP_HOUR = 30;

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' },
  });
}

async function ensure(db) {
  await db.batch([
    db.prepare(`CREATE TABLE IF NOT EXISTS duas (
      id TEXT PRIMARY KEY, code TEXT NOT NULL, name TEXT NOT NULL,
      text TEXT NOT NULL, created_at INTEGER NOT NULL)`),
    db.prepare('CREATE INDEX IF NOT EXISTS duas_code_created ON duas(code, created_at)'),
    db.prepare(`CREATE TABLE IF NOT EXISTS dua_hits (
      bucket TEXT PRIMARY KEY, count INTEGER NOT NULL, window_start INTEGER NOT NULL)`),
  ]);
}

async function hit(db, bucket, limit, now) {
  const windowStart = now - (now % 3600000);
  const row = await db.prepare('SELECT count, window_start FROM dua_hits WHERE bucket=?').bind(bucket).first();
  if (!row || row.window_start !== windowStart) {
    await db.prepare('INSERT OR REPLACE INTO dua_hits(bucket,count,window_start) VALUES(?,?,?)')
      .bind(bucket, 1, windowStart).run();
    return true;
  }
  if (row.count >= limit) return false;
  await db.prepare('UPDATE dua_hits SET count=count+1 WHERE bucket=?').bind(bucket).run();
  return true;
}

function form(url) {
  const to = (url.searchParams.get('to') || 'صاحب الرحلة').slice(0, 60);
  const journey = url.searchParams.get('journey') === 'hajj' ? 'الحج' : 'العمرة';
  const esc = (s) => s.replace(/[&<>"']/g, (c) => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  return new Response(`<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>اطلب الدعاء في الحرم</title>
<style>body{font-family:system-ui,sans-serif;background:#f4f7f5;margin:0;padding:20px;color:#16352a}
.card{max-width:560px;margin:24px auto;background:#fff;border-radius:24px;padding:26px;box-shadow:0 10px 35px #0002}
h1{font-size:30px;line-height:1.5;margin:0 0 10px}p{font-size:19px;line-height:1.8}
label{display:block;font-size:19px;font-weight:700;margin:20px 0 8px}
input,textarea{width:100%;box-sizing:border-box;font-size:20px;padding:16px;border:2px solid #b8cdc3;border-radius:16px}
button{width:100%;border:0;border-radius:16px;padding:17px;margin-top:18px;font-size:20px;font-weight:800;background:#087a4b;color:#fff}
.small{font-size:15px;color:#5b6f66}.ok{display:none;background:#e8f6ee;border-radius:16px;padding:18px;font-size:20px;line-height:1.8}</style></head>
<body><main class="card"><h1>اكتب دعاءك لـ ${esc(to)}</h1>
<p>${esc(to)} ذاهب إلى ${journey} إن شاء الله، وسيصل دعاؤك إلى تطبيق نسك عنده ليقرأه في الحرم بإذن الله.</p>
<div id="box"><label for="name">اسمك</label><input id="name" maxlength="60" placeholder="مثال: أم أحمد">
<label for="dua">ماذا تريد أن يدعو لك به؟</label><textarea id="dua" rows="5" maxlength="500" placeholder="مثال: ادع لي بالشفاء والعافية"></textarea>
<button id="send">أرسل الدعاء</button></div>
<div class="ok" id="ok">وصل دعاؤك إلى سجل الدعاء في تطبيق نسك. تقبل الله منك ومنه.</div>
<p class="small">لا نطلب حسابا ولا كلمة مرور ولا رقم هاتف. يحذف الدعاء من الخادم بعد وصوله إلى هاتف صاحب الرحلة، أو بعد 90 يوما على الأكثر.</p></main>
<script>
const q=new URLSearchParams(location.search);
document.getElementById('send').onclick=async()=>{
 const name=document.getElementById('name').value.trim();
 const text=document.getElementById('dua').value.trim();
 if(!name||!text){alert('اكتب اسمك ودعاءك أولا');return;}
 const b=document.getElementById('send');b.disabled=true;b.textContent='جار الإرسال...';
 try{
  const r=await fetch('/dua',{method:'POST',headers:{'content-type':'application/json'},
   body:JSON.stringify({code:q.get('code')||'',name:name,text:text})});
  if(!r.ok)throw new Error('bad');
  document.getElementById('box').style.display='none';
  document.getElementById('ok').style.display='block';
 }catch(e){b.disabled=false;b.textContent='أرسل الدعاء';alert('لم يصل الدعاء. تحقق من الإنترنت وحاول مرة أخرى');}
};
</script></body></html>`, { headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' } });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const db = env.DUA_DB;
    if (request.method === 'GET' && url.pathname === '/') return form(url);
    if (url.pathname !== '/dua') return json({ error: 'not_found' }, 404);
    await ensure(db);
    const now = Date.now();
    await db.prepare('DELETE FROM duas WHERE created_at < ?').bind(now - 90 * 86400000).run();

    if (request.method === 'POST') {
      let body;
      try { body = await request.json(); } catch { return json({ error: 'bad_json' }, 400); }
      const code = String(body.code || '');
      const name = String(body.name || '').trim().slice(0, 60);
      const text = String(body.text || '').trim().slice(0, 500);
      if (!CODE_RE.test(code) || !name || !text) return json({ error: 'bad_input' }, 400);
      const ip = request.headers.get('cf-connecting-ip') || 'unknown';
      if (!(await hit(db, 'code:' + code, MAX_PER_CODE_HOUR, now)) ||
          !(await hit(db, 'ip:' + ip, MAX_PER_IP_HOUR, now))) {
        return json({ error: 'rate_limited' }, 429);
      }
      const id = crypto.randomUUID();
      await db.prepare('INSERT INTO duas(id,code,name,text,created_at) VALUES(?,?,?,?,?)')
        .bind(id, code, name, text, now).run();
      return json({ ok: true, id });
    }

    if (request.method === 'GET') {
      const code = url.searchParams.get('code') || '';
      if (!CODE_RE.test(code)) return json({ error: 'bad_code' }, 400);
      const rows = await db.prepare(
        'SELECT id,name,text,created_at FROM duas WHERE code=? ORDER BY created_at ASC LIMIT 200'
      ).bind(code).all();
      return json({ ok: true, duas: rows.results || [] });
    }

    if (request.method === 'DELETE') {
      let body;
      try { body = await request.json(); } catch { return json({ error: 'bad_json' }, 400); }
      const code = String(body.code || '');
      const ids = Array.isArray(body.ids) ? body.ids.slice(0, 200).map(String) : [];
      if (!CODE_RE.test(code) || !ids.length) return json({ error: 'bad_input' }, 400);
      const marks = ids.map(() => '?').join(',');
      await db.prepare(`DELETE FROM duas WHERE code=? AND id IN (${marks})`).bind(code, ...ids).run();
      return json({ ok: true });
    }

    return json({ error: 'method' }, 405);
  },
};
