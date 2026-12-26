#!/usr/bin/env node
/**
 * Zero-secret runtime E2E test for the bundled Cloudflare Site Guard Worker
 * compiled from modules/site-guard-worker/templates/worker-entry.ts.
 *
 * Usage:
 *   WORKER_BUNDLE_PATH=/tmp/.../worker.mjs node tests/e2e/worker-runtime.mjs
 */
import assert from 'node:assert/strict';
import http from 'node:http';
import { pathToFileURL } from 'node:url';

const bundlePath = process.env.WORKER_BUNDLE_PATH || process.argv[2];
assert.ok(bundlePath, 'WORKER_BUNDLE_PATH env var or CLI argument is required');

const SITE_KEY = 'pk_test_e2e_cloudflare';
const SECRET_KEY = 'sk_test_e2e_cloudflare_secret_0123456789';
const ORIGIN_SHARED_SECRET = 'origin_shared_secret_e2e_9876543210';
const APP_HOSTNAME = 'app.example.com.au';

const upstreamRequests = [];
let policyFetchCount = 0;

function startServer(handler) {
  return new Promise((resolve, reject) => {
    const server = http.createServer(handler);
    server.on('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const addr = server.address();
      resolve({ server, port: addr.port });
    });
  });
}

function closeServer(server) {
  return new Promise((resolve) => server.close(() => resolve()));
}

// 1. Mock upstream origin server
const { server: upstreamServer, port: upstreamPort } = await startServer((req, res) => {
  upstreamRequests.push({
    method: req.method,
    url: req.url,
    headers: { ...req.headers },
  });
  res.writeHead(200, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify({ ok: true, upstreamPath: req.url }));
});

// 2. Mock 23Pass policy control-plane server
const { server: policyServer, port: policyPort } = await startServer((req, res) => {
  if (req.method === 'GET' && req.url === '/api/v1/policy') {
    if (req.headers.authorization !== `Bearer ${SECRET_KEY}`) {
      res.writeHead(401, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'unauthorized' }));
      return;
    }
    policyFetchCount += 1;
    const snapshot = {
      version: 1,
      site_key: SITE_KEY,
      hostname: APP_HOSTNAME,
      display_name: 'Cloudflare Worker E2E Test',
      status: 'active',
      mode: 'enforce',
      route_strategy: 'protect_listed',
      protected_routes: [
        {
          pattern: '/admin/*',
          gate_policy: 'all_traffic',
          min_identity_strength: 'strong',
        },
      ],
      gate_policy: 'foreign_only',
      min_identity_strength: 'lite',
      session_ttl_days: 30,
      block_au_vpns: true,
      allow_verified_bots: true,
      fail_open: false,
      allowed_bot_categories: ['Search Engine Crawler'],
      bypass_paths: ['/__edge-health'],
      ip_allowlist: [],
      auth_origin: 'https://auth.23pass.com',
      jwks: { keys: [] },
      au_vpn_asns: [],
      updated_at: new Date().toISOString(),
    };
    res.writeHead(200, {
      'Content-Type': 'application/json',
      ETag: '"e2e-policy-v1"',
    });
    res.end(JSON.stringify(snapshot));
    return;
  }

  if (req.method === 'POST' && req.url === '/api/v1/metrics') {
    res.writeHead(204);
    res.end();
    return;
  }

  res.writeHead(404, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify({ error: 'not_found' }));
});

const pendingWaitUntil = [];
const ctx = {
  waitUntil(promise) {
    pendingWaitUntil.push(Promise.resolve(promise).catch(() => {}));
  },
  passThroughOnException() {},
};

const env = {
  PASS23_SITE_KEY: SITE_KEY,
  PASS23_SECRET_KEY: SECRET_KEY,
  PASS23_AUTH_ORIGIN: `http://127.0.0.1:${policyPort}`,
  UPSTREAM_ORIGIN: `http://127.0.0.1:${upstreamPort}`,
  ORIGIN_SHARED_SECRET,
};

function makeCfRequest(path, init = {}) {
  const req = new Request(`https://${APP_HOSTNAME}${path}`, init);
  Object.defineProperty(req, 'cf', {
    value: { country: 'US', asn: 15169 },
    enumerable: true,
  });
  return req;
}

try {
  const mod = await import(pathToFileURL(bundlePath).href);
  const worker = mod.default;
  assert.equal(typeof worker?.fetch, 'function', 'Bundled Worker must export default.fetch()');

  // Test 1: /__edge-health responds locally without touching upstream
  {
    const res = await worker.fetch(makeCfRequest('/__edge-health'), env, ctx);
    assert.equal(res.status, 200, '/__edge-health must return 200');
    const body = await res.json();
    assert.deepEqual(body, {
      ok: true,
      configured: true,
      upstreamConfigured: true,
    });
    assert.equal(upstreamRequests.length, 0, '/__edge-health must never reach upstream');
    console.log('PASS [1/6] /__edge-health returns 200 locally');
  }

  // Test 2: Public route /public proxies to upstream, injects X-23Pass-Origin-Secret,
  // strips spoofed client X-23Pass-* headers, alternate CDN headers, and 23Pass session cookies
  {
    const res = await worker.fetch(
      makeCfRequest('/public?hello=world', {
        method: 'GET',
        headers: {
          'X-23Pass-Verified': 'true',
          'X-23Pass-User-Id': 'spoofed-admin',
          'X-23Pass-Custom-Header': 'forged',
          'X-Vercel-IP-Country': 'AU',
          Cookie: '__Host-23pass_session=forged_token; app_pref=dark',
        },
      }),
      env,
      ctx,
    );
    assert.equal(res.status, 200, 'Public route /public must proxy cleanly with 200');
    const body = await res.json();
    assert.equal(body.upstreamPath, '/public?hello=world');
    assert.equal(upstreamRequests.length, 1, 'Upstream must receive exactly 1 request');
    assert.ok(policyFetchCount >= 1, 'Worker must fetch policy from mock 23Pass control plane');

    const forwarded = upstreamRequests[0].headers;
    assert.equal(
      forwarded['x-23pass-origin-secret'],
      ORIGIN_SHARED_SECRET,
      'Upstream must receive X-23Pass-Origin-Secret',
    );
    assert.equal(
      forwarded['x-23pass-verified'],
      '0',
      'Spoofed X-23Pass-Verified: true must be stripped and overwritten with 0',
    );
    assert.equal(
      forwarded['x-23pass-user-id'],
      undefined,
      'Spoofed X-23Pass-User-Id header must be stripped',
    );
    assert.equal(
      forwarded['x-23pass-custom-header'],
      undefined,
      'Arbitrary spoofed X-23Pass-* header must be stripped',
    );
    assert.equal(
      forwarded['x-vercel-ip-country'],
      undefined,
      'Alternate CDN geo header must be stripped',
    );
    assert.equal(
      forwarded.cookie,
      'app_pref=dark',
      '23Pass session cookie must be stripped while preserving application cookies',
    );
    console.log('PASS [2/6] /public proxies with origin secret and strips spoofed headers/cookies');
  }

  // Test 3: Protected browser route /admin/dashboard without cookie redirects to auth.23pass.com
  {
    const res = await worker.fetch(
      makeCfRequest('/admin/dashboard', {
        method: 'GET',
        headers: {
          Accept: 'text/html,application/xhtml+xml',
        },
      }),
      env,
      ctx,
    );
    assert.equal(res.status, 302, 'Unauthenticated browser request to /admin/dashboard must return 302');
    const location = res.headers.get('Location') || '';
    const expectedPrefix = `http://127.0.0.1:${policyPort}/verify?`;
    assert.ok(
      location.startsWith(expectedPrefix) && location.includes(`site_key=${SITE_KEY}`),
      `Redirect Location must target ${expectedPrefix} with site_key=${SITE_KEY}, got: ${location}`,
    );
    assert.equal(upstreamRequests.length, 1, 'Upstream must NEVER receive blocked /admin/dashboard request');
    console.log('PASS [3/6] /admin/dashboard (HTML) redirects to 23Pass /verify without hitting upstream');
  }

  // Test 4: Protected API route /admin/api/keys without cookie returns 401 JSON
  {
    const res = await worker.fetch(
      makeCfRequest('/admin/api/keys', {
        method: 'GET',
        headers: {
          Accept: 'application/json',
        },
      }),
      env,
      ctx,
    );
    assert.equal(res.status, 401, 'Unauthenticated API request to /admin/api/keys must return 401');
    assert.equal(upstreamRequests.length, 1, 'Upstream must NEVER receive blocked /admin/api/keys request');
    console.log('PASS [4/6] /admin/api/keys (JSON) returns 401 without hitting upstream');
  }

  // Test 5: /__23pass/callback is intercepted by Worker and never leaks to upstream
  {
    const getRes = await worker.fetch(makeCfRequest('/__23pass/callback'), env, ctx);
    assert.ok(
      getRes.status >= 400 && getRes.status < 500,
      `GET /__23pass/callback without token must be rejected by Worker (4xx), got ${getRes.status}`,
    );
    const postRes = await worker.fetch(
      makeCfRequest('/__23pass/callback', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({}),
      }),
      env,
      ctx,
    );
    assert.ok(
      postRes.status >= 400 && postRes.status < 500,
      `POST /__23pass/callback without token must be rejected by Worker (4xx), got ${postRes.status}`,
    );
    assert.equal(upstreamRequests.length, 1, '/__23pass/callback must NEVER leak to upstream');
    console.log('PASS [5/6] /__23pass/callback handled directly by Worker and never leaks to upstream');
  }

  // Test 6: Fail-closed when PASS23_SECRET_KEY is missing
  {
    const res = await worker.fetch(
      makeCfRequest('/public'),
      { ...env, PASS23_SECRET_KEY: '' },
      ctx,
    );
    assert.equal(res.status, 503, 'Unconfigured Worker must fail closed with 503');
    assert.equal(upstreamRequests.length, 1, 'Unconfigured Worker must never proxy to upstream');
    console.log('PASS [6/6] Missing PASS23_SECRET_KEY fails closed with 503');
  }

  await Promise.allSettled(pendingWaitUntil);
  console.log('ALL 6 CLOUDFLARE WORKER RUNTIME E2E ASSERTIONS PASSED');
} finally {
  await Promise.all([closeServer(upstreamServer), closeServer(policyServer)]);
}
