const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const filename = path.resolve('ui/native.js');
const source = fs.readFileSync(filename, 'utf8');
const calls = [];
let rejectApply = false;
const component = vm.runInNewContext(source, {
  document: { cookie: 'Admin-Token=abc123' },
  async fetch(url, request) {
    const body = JSON.parse(request.body);
    calls.push({url, request, body});
    if (rejectApply && body.action === 'apply') {
      return {ok: false, json: async () => ({error: 'Invalid device'})};
    }
    return {ok: true, json: async () => ({config: {enabled: '0'}, version: 'test'})};
  }
}, {filename});

async function run() {
  assert.equal(component.name, 'glinfra');
  const context = component.data();
  for (const [name, method] of Object.entries(component.methods)) {
    context[name] = method.bind(context);
  }
  await context.load();
  assert.equal(context.config.enabled, '0');
  assert.equal(calls[0].url, '/cgi-bin/glinfra');
  assert.equal(calls[0].request.headers['X-GL-Admin-Token'], 'abc123');
  assert.equal(calls[0].request.method, 'POST');
  assert.equal(calls[0].body.action, 'status');
  assert.equal(component.render.call(context, (tag, props, children) => ({tag, props, children})).tag, 'div');

  context.config.enabled = '1';
  await context.action('apply');
  assert.deepEqual(calls[1].body, {action: 'apply', config: {enabled: '1'}});
  assert.equal(calls[2].body.action, 'status');
  assert.equal(context.error, '');

  rejectApply = true;
  await context.action('apply');
  assert.equal(context.error, 'Invalid device');
  assert.equal(context.busy, false);
  assert.equal(calls.length, 4);
}

run().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
