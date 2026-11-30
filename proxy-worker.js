// Dami TV: свой https-прокси для потоков (Cloudflare Workers, бесплатный тариф).
// Проще всего: запустите setup-cloudflare.bat, он всё сделает сам. Вручную:
// 1) Workers & Pages -> Create -> Worker -> вставьте этот код -> Deploy.
// 2) Замените KEY на свой длинный случайный набор символов (без пробелов).
// 3) В приложении: Источники -> Настройки -> «Адрес CORS-прокси»:
//    https://ИМЯ.ВАШ-АККАУНТ.workers.dev/?k=ВАШ_КЛЮЧ&url=
// Необязательно: &ua=vlc, &ua=exo или &ua=tv перед &url= меняет User-Agent запросов к серверу потока.
// Ограничения: Workers обращаются только к адресам с доменом и стандартными портами 80/443.
const KEY = 'REPLACE_WITH_YOUR_KEY';
const UAS = {vlc: 'VLC/3.0.20 LibVLC/3.0.20', exo: 'ExoPlayerLib/2.18.7', tv: 'Mozilla/5.0 (Web0S; Linux/SmartTV) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/53.0.2785.34 Safari/537.36 WebAppManager'};
const CORS = {'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'*','Access-Control-Expose-Headers':'*'};
export default {
  async fetch(req) {
    if (req.method === 'OPTIONS') return new Response(null, {headers: CORS});
    const u = new URL(req.url), t = u.searchParams.get('url'), ua = u.searchParams.get('ua') || '';
    if (u.searchParams.get('k') !== KEY || !t || !/^https?:\/\//i.test(t))
      return new Response('forbidden', {status: 403, headers: CORS});
    const h = new Headers();
    if (req.headers.get('range')) h.set('range', req.headers.get('range'));
    h.set('user-agent', UAS[ua] || req.headers.get('user-agent') || '');
    let r;
    try { r = await fetch(t, {headers: h, redirect: 'follow'}); }
    catch (e) { return new Response('fetch failed: ' + e.message, {status: 502, headers: {...CORS, 'X-Upstream-Status': 'fetch-error'}}); }
    const info = {...CORS, 'X-Upstream-Status': String(r.status), 'X-Upstream-Host': new URL(r.url).host};
    const ct = r.headers.get('content-type') || '';
    if (!r.ok) return new Response((await r.text()).slice(0, 300) || ('upstream ' + r.status), {status: r.status, headers: {...info, 'Content-Type': 'text/plain; charset=utf-8'}});
    if (/mpegurl/i.test(ct) || /\.m3u8(\?|$)/i.test(t)) {
      const px = u.origin + '/?k=' + encodeURIComponent(KEY) + (ua ? '&ua=' + encodeURIComponent(ua) : '') + '&url=', base = r.url;
      const txt = (await r.text()).split(/\r?\n/).map(l => {
        const s = l.trim(); if (!s) return s;
        if (s[0] === '#') return s.replace(/URI="([^"]+)"/g, (m, a) => 'URI="' + px + encodeURIComponent(new URL(a, base).href) + '"');
        return px + encodeURIComponent(new URL(s, base).href);
      }).join('\n');
      return new Response(txt, {headers: {...info, 'Content-Type': 'application/vnd.apple.mpegurl', 'Cache-Control': 'no-store'}});
    }
    const rh = new Headers(info);
    for (const n of ['content-type', 'content-length', 'content-range', 'accept-ranges']) if (r.headers.get(n)) rh.set(n, r.headers.get(n));
    return new Response(r.body, {status: r.status, headers: rh});
  }
};
