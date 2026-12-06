const http = require('http');
const { WebSocketServer } = require('ws');

const PORT = process.env.PORT || 8080;

const envelopes = new Map(); // id -> envelope
const blobs = new Map();     // hash -> Buffer
const vaults = new Map();    // username -> encryptedVaultString
const clients = new Map();   // ws -> userId

const server = http.createServer((req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  if (req.method === 'OPTIONS') {
    res.writeHead(204);
    return res.end();
  }

  const url = new URL(req.url, `http://${req.headers.host}`);

  if (req.method === 'GET' && url.pathname === '/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    return res.end(JSON.stringify({ ok: true, envelopes: envelopes.size, blobs: blobs.size }));
  }

  if (req.method === 'POST' && url.pathname === '/push') {
    return readJson(req, (body) => {
      const list = Array.isArray(body?.envelopes) ? body.envelopes : [];
      for (const env of list) {
        if (env && env.id && !envelopes.has(env.id)) {
          envelopes.set(env.id, env);
          broadcastWs({ type: 'envelope', data: env });
        }
      }
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ stored: list.length }));
    });
  }

  if (req.method === 'POST' && url.pathname === '/pull') {
    return readJson(req, (body) => {
      const since = body?.sinceHeads || {};
      const out = [];
      for (const env of envelopes.values()) {
        const knownSeq = since[env.author] || 0;
        if ((env.seq || 0) > knownSeq) {
          out.push(env);
        }
      }
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ envelopes: out }));
    });
  }

  if (url.pathname.startsWith('/blob/')) {
    const hash = url.pathname.slice(6);
    if (req.method === 'PUT') {
      const chunks = [];
      req.on('data', (c) => chunks.push(c));
      req.on('end', () => {
        blobs.set(hash, Buffer.concat(chunks));
        res.writeHead(201);
        res.end();
      });
      return;
    }
    if (req.method === 'GET') {
      const buf = blobs.get(hash);
      if (!buf) {
        res.writeHead(404);
        return res.end();
      }
      res.writeHead(200, { 'Content-Type': 'application/octet-stream' });
      return res.end(buf);
    }
  }

  if (url.pathname.startsWith('/vault/')) {
    const user = decodeURIComponent(url.pathname.slice(7)).toLowerCase();
    if (req.method === 'PUT') {
      return readJson(req, (body) => {
        if (typeof body?.vault === 'string') {
          vaults.set(user, body.vault);
        }
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ ok: true }));
      });
    }
    if (req.method === 'GET') {
      const vault = vaults.get(user);
      if (!vault) {
        res.writeHead(404);
        return res.end();
      }
      res.writeHead(200, { 'Content-Type': 'application/json' });
      return res.end(JSON.stringify({ vault }));
    }
  }

  res.writeHead(404);
  res.end();
});

const wss = new WebSocketServer({ server, path: '/ws' });

wss.on('connection', (ws) => {
  ws.on('message', (raw) => {
    try {
      const msg = JSON.parse(raw.toString());
      if (msg.type === 'hello' && msg.userId) {
        clients.set(ws, msg.userId);
        broadcastWs({ type: 'presence', userId: msg.userId, online: true }, ws);
      } else if (msg.type === 'envelope' && msg.data?.id) {
        if (!envelopes.has(msg.data.id)) {
          envelopes.set(msg.data.id, msg.data);
          broadcastWs({ type: 'envelope', data: msg.data }, ws);
        }
      } else if (msg.type === 'typing' && msg.userId) {
        broadcastWs({ type: 'typing', userId: msg.userId, to: msg.to }, ws);
      }
    } catch (_) {}
  });

  ws.on('close', () => {
    const uid = clients.get(ws);
    clients.delete(ws);
    if (uid) {
      broadcastWs({ type: 'presence', userId: uid, online: false });
    }
  });
});

function broadcastWs(payload, excludeWs = null) {
  const str = JSON.stringify(payload);
  for (const ws of wss.clients) {
    if (ws !== excludeWs && ws.readyState === 1) {
      ws.send(str);
    }
  }
}

function readJson(req, cb) {
  let raw = '';
  req.on('data', (chunk) => (raw += chunk));
  req.on('end', () => {
    try {
      cb(JSON.parse(raw || '{}'));
    } catch (_) {
      cb({});
    }
  });
}

server.listen(PORT, () => {
  console.log(`Mesh Relay listening on :${PORT}`);
});
