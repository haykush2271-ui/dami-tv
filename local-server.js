// Dami TV: локальный сервер приложения и прокси. Запросы к потокам идут с вашего IP, как с ТВ.
// Запуск: start-local.bat (нужен Node.js). Приложение: http://localhost:8080
const http = require('http'), fs = require('fs'), path = require('path'), {Readable} = require('stream');
const PORT = +process.env.PORT || 8080, ROOT = __dirname;
const MIME = {'.html':'text/html; charset=utf-8','.js':'text/javascript','.svg':'image/svg+xml','.png':'image/png','.webmanifest':'application/manifest+json'};
const CORS = {'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'*','Access-Control-Expose-Headers':'*'};
const UAS = {vlc:'VLC/3.0.20 LibVLC/3.0.20', exo:'ExoPlayerLib/2.18.7', tv:'Mozilla/5.0 (Web0S; Linux/SmartTV) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/53.0.2785.34 Safari/537.36 WebAppManager'};
async function proxy(req, res, u) {
  if (req.method === 'OPTIONS') { res.writeHead(204, CORS); return res.end(); }
  if (u.searchParams.get('ping')) { res.writeHead(200, CORS); return res.end('dami-proxy'); }
  const t = u.searchParams.get('url'), ua = u.searchParams.get('ua') || '';
  if (!/^https?:\/\//i.test(t || '')) { res.writeHead(400, CORS); return res.end('bad url'); }
  const h = {'user-agent': UAS[ua] || req.headers['user-agent'] || ''}; if (req.headers.range) h.range = req.headers.range;
  let r;
  try { r = await fetch(t, {headers: h, redirect: 'follow'}); }
  catch (e) { res.writeHead(502, {...CORS, 'X-Upstream-Status': 'fetch-error'}); return res.end('fetch failed: ' + e.message); }
  const info = {...CORS, 'X-Upstream-Status': String(r.status), 'X-Upstream-Host': new URL(r.url).host}, ct = r.headers.get('content-type') || '';
  if (!r.ok) { res.writeHead(r.status, {...info, 'Content-Type': 'text/plain; charset=utf-8'}); return res.end((await r.text()).slice(0, 300) || 'upstream ' + r.status); }
  if (/mpegurl/i.test(ct) || /\.m3u8(\?|$)/i.test(t)) {
    const px = 'http://' + req.headers.host + '/proxy?' + (ua ? 'ua=' + encodeURIComponent(ua) + '&' : '') + 'url=', base = r.url;
    const txt = (await r.text()).split(/\r?\n/).map(l => { const s = l.trim(); if (!s) return s;
      if (s[0] === '#') return s.replace(/URI="([^"]+)"/g, (m, a) => 'URI="' + px + encodeURIComponent(new URL(a, base).href) + '"');
      return px + encodeURIComponent(new URL(s, base).href); }).join('\n');
    res.writeHead(200, {...info, 'Content-Type': 'application/vnd.apple.mpegurl', 'Cache-Control': 'no-store'}); return res.end(txt);
  }
  const rh = {...info}; for (const n of ['content-type','content-length','content-range','accept-ranges']) if (r.headers.get(n)) rh[n] = r.headers.get(n);
  res.writeHead(r.status, rh); const s = Readable.fromWeb(r.body); s.pipe(res); res.on('close', () => s.destroy());
}
http.createServer(async (req, res) => {
  try {
    const u = new URL(req.url, 'http://x');
    if (u.pathname === '/proxy') return await proxy(req, res, u);
    const f = path.join(ROOT, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
    if (!f.startsWith(ROOT) || !/\.(html|js|svg|png|webmanifest)$/.test(f) || f.endsWith('local-server.js') || f.endsWith('proxy-worker.js')) { res.writeHead(404); return res.end('not found'); }
    fs.readFile(f, (e, d) => { if (e) { res.writeHead(404); return res.end('not found'); } res.writeHead(200, {'Content-Type': MIME[path.extname(f)] || 'application/octet-stream', 'Cache-Control': 'no-cache'}); res.end(d); });
  } catch (e) { try { res.writeHead(500); res.end('error'); } catch (_) {} }
}).listen(PORT, '0.0.0.0', () => console.log('Dami TV: http://localhost:' + PORT));
