// Run with node tools/web/download_test.cjs against the actual page script.
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const script = fs.readFileSync(__dirname + '/page.html', 'utf8').split('<script>')[1].split('</script>')[0];
const elements = {canvas: {getContext: () => null}, play: {}, start: {}, note: {}, bar: {}};
let attempts = 0, reloads = 0;
const page = {
  MANIFEST: {}, document: {createElement: () => elements.canvas, getElementById: id => elements[id]},
  window: {fetch: () => { attempts++; return page.next(); }},
  location: {reload: () => reloads++}, setTimeout: callback => callback(),
  console: {error: () => {}}
};
vm.runInNewContext(script.replace('const downloadPart =', 'this.downloadPart =').replace('const fail =', 'const fail = this.fail ='), page);
(async () => {
  page.next = () => {
    if (attempts === 1) throw new Error('offline');
    return attempts === 2 ? {status: 503} : {ok: true};
  };
  assert.equal((await page.downloadPart('a')).ok, true);
  assert.equal(attempts, 3);
  page.next = () => ({status: 404});
  await assert.rejects(page.downloadPart('b'), /404/);
  assert.equal(attempts, 4);
  page.next = () => ({status: 502});
  await assert.rejects(page.downloadPart('c'), /502/);
  assert.equal(attempts, 7);
  elements.play.hidden = true;
  page.fail(new Error('connection lost'));
  assert.equal(elements.play.hidden, false);
  elements.play.onclick();
  assert.equal(reloads, 1);
  console.log('PASS transient retry, permanent error, retry limit and restart');
})().catch(error => { console.error(error); process.exitCode = 1; });

// Optionally stream both actual exports through the shipped browser loader.
if (process.argv.length === 4) {
  const [, , raw, site] = process.argv;
  const {createHash} = require('node:crypto');
  const html = fs.readFileSync(site + '/index.html', 'utf8');
  const loader = html.split('<script>')[1].split('</script>')[0];
  const runtime = {
    document: {...page.document, getElementById: () => ({})},
    window: {fetch: async (path, options) => {
      assert.equal(options.cache, 'force-cache');
      return new Response(fs.readFileSync(site + '/' + path));
    }},
    Response, TransformStream, ReadableStream, DecompressionStream, console, setTimeout
  };
  vm.runInNewContext(loader, runtime);
  (async () => {
    for (const name of ['index.wasm', 'desktop.pck', 'phone.pck']) {
      const response = await runtime.window.fetch('/badjuju/' + name + '?test');
      const hash = createHash('sha256');
      for await (const bytes of response.body) hash.update(bytes);
      const expected = createHash('sha256');
      for await (const bytes of fs.createReadStream(raw + '/' + name)) expected.update(bytes);
      assert.equal(hash.digest('hex'), expected.digest('hex'));
      console.log('PASS browser stream', name);
    }
  })().catch(error => { console.error(error); process.exitCode = 1; });
}
