// ARTEX bridge relay — OpenAI-compatible queue endpoint (zero deps, Node stdlib only).
// Runs INSIDE the user's codespace next to ARTEX. My sandbox agent polls /work,
// answers with its built-in LLM, posts to /result. ARTEX just sees an OpenAI API.
// Endpoints:
//   GET  /healthz                     -> {ok, waiting, inflight, done}
//   POST /v1/chat/completions         -> enqueue job, long-poll result (OpenAI format)
//   GET  /work?wait=N   (X-Bridge-Key) -> next job or {none:true}
//   POST /result      (X-Bridge-Key)  -> {id, content}
const http = require('http');
const crypto = require('crypto');

const PORT = parseInt(process.env.BRIDGE_PORT || '8899', 10);
const KEY = process.env.BRIDGE_KEY || '';
if (!KEY) { console.error('BRIDGE_KEY required'); process.exit(1); }

const jobs = new Map();
const done = new Map();
let queue = [];

function json(res, code, obj) {
  const b = JSON.stringify(obj);
  res.writeHead(code, { 'Content-Type': 'application/json', 'Content-Length': Buffer.byteLength(b) });
  res.end(b);
}

function readBody(req) {
  return new Promise((resolve) => {
    let b = '';
    req.on('data', (c) => { b += c; if (b.length > 8e6) req.destroy(); });
    req.on('end', () => resolve(b));
    req.on('error', () => resolve(''));
  });
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://local');
  try {
    if (url.pathname === '/healthz') {
      return json(res, 200, { ok: true, waiting: queue.length, inflight: [...jobs.values()].filter(j => j.picked).length, done: done.size, ts: Date.now() });
    }
    const bearer = String(req.headers['authorization'] || '').replace(/^Bearer\s+/i, '');
    const auth = req.headers['x-bridge-key'] || bearer;
    if (auth !== KEY) return json(res, 403, { error: 'bad bridge key' });

    if (req.method === 'POST' && url.pathname === '/v1/chat/completions') {
      const body = await readBody(req);
      let parsed; try { parsed = JSON.parse(body); } catch { return json(res, 400, { error: { message: 'bad json' } }); }
      const id = crypto.randomUUID();
      const job = { id, messages: Array.isArray(parsed.messages) ? parsed.messages : [], model: parsed.model || 'zai-bridge', ts: Date.now(), picked: false };
      jobs.set(id, job); queue.push(id);
      const t0 = Date.now();
      while (Date.now() - t0 < 240000) {
        if (done.has(id)) {
          const r = done.get(id);
          if (parsed.stream === true) {
            // OpenAI SSE streaming: one content chunk + stop chunk + [DONE].
            res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-cache', Connection: 'keep-alive' });
            const chunk = (delta, finish) => JSON.stringify({ id: 'chatcmpl-' + id, object: 'chat.completion.chunk', created: Math.floor(Date.now() / 1000), model: job.model, choices: [{ index: 0, delta, finish_reason: finish }] });
            res.write('data: ' + chunk({ role: 'assistant', content: r.content }, null) + '\n\n');
            res.write('data: ' + chunk({}, 'stop') + '\n\n');
            res.write('data: [DONE]\n\n');
            return res.end();
          }
          return json(res, 200, {
            id: 'chatcmpl-' + id, object: 'chat.completion', created: Math.floor(Date.now() / 1000), model: job.model,
            choices: [{ index: 0, message: { role: 'assistant', content: r.content }, finish_reason: 'stop' }],
            usage: { prompt_tokens: 0, completion_tokens: 0, total_tokens: 0 }
          });
        }
        await new Promise(r => setTimeout(r, 500));
      }
      jobs.delete(id); queue = queue.filter(x => x !== id);
      return json(res, 504, { error: { message: 'bridge timeout - poller not answering' } });
    }

    if (req.method === 'GET' && url.pathname === '/work') {
      const waitMs = Math.min(parseInt(url.searchParams.get('wait') || '0', 10), 55) * 1000;
      const t0 = Date.now();
      while (true) {
        const id = queue.shift();
        if (id) {
          const j = jobs.get(id);
          if (!j) continue;
          j.picked = true;
          return json(res, 200, { id: j.id, model: j.model, messages: j.messages });
        }
        if (Date.now() - t0 >= waitMs) return json(res, 200, { none: true });
        await new Promise(r => setTimeout(r, 800));
      }
    }

    if (req.method === 'POST' && url.pathname === '/result') {
      const body = await readBody(req);
      try {
        const p = JSON.parse(body);
        if (p.id && typeof p.content === 'string') { done.set(p.id, { content: p.content, ts: Date.now() }); return json(res, 200, { ok: true }); }
      } catch {}
      return json(res, 400, { error: 'bad result' });
    }

    json(res, 404, { error: 'not found' });
  } catch (e) {
    try { json(res, 500, { error: { message: String(e && e.message || e) } }); } catch {}
  }
});

setInterval(() => {
  const now = Date.now();
  for (const [id, j] of jobs) if (now - j.ts > 3600000) { jobs.delete(id); queue = queue.filter(x => x !== id); }
  for (const [id, r] of done) if (now - r.ts > 3600000) done.delete(id);
}, 60000).unref();

server.listen(PORT, '0.0.0.0', () => console.log(`bridge relay on :${PORT}`));
