// Minimal placeholder bundle for terraform validate.
// Replace this file with a real esbuild bundle built from:
// ../../modules/site-guard-worker/templates/worker-entry.ts
export default {
  async fetch() {
    return new Response("Replace worker.mjs with your bundled @23pass/node Site Guard Worker.", {
      status: 503,
      headers: { "content-type": "text/plain; charset=utf-8" },
    });
  },
};
