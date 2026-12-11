const assert = require('node:assert/strict');
const calls = [];
let rejectApply = false;
globalThis.document = {cookie: 'Admin-Token=abc123'};
globalThis.fetch = async (url, request) => {
  const body = JSON.parse(request.body);
  calls.push({url, request, body});
  if (rejectApply && body.action === 'apply') {
    return {ok: false, json: async () => ({error: 'Invalid device'})};
  }
  return {ok: true, json: async () => ({config: {enabled: '0'}, version: 'test'})};
};
const component = require('../ui/native.js');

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
  const render = (tag, props, children) => ({tag, props, children});
  const view = component.render.call(context, render);
  assert.equal(view.props.class, 'glinfra');
  assert.equal(view.children[0].props.attrs.href, '/views/glinfra.css');
  const cards = view.children.filter(child => child.tag === 'section');
  assert.deepEqual(cards.map(card => card.children[0].children[0].props),
    ['Status', 'Management LAN', 'Prometheus', 'SSH MCP']);
  const rows = cards[0].children[1].children;
  assert.deepEqual(rows.map(row => row.props.map(cell => cell.props)), [
    ['Infrastructure services', 'Disabled'], ['Modem', 'Not detected'], ['IP passthrough', 'Disabled']
  ]);
  const masterSwitch = cards[1].children[0].children[1].children[1];
  masterSwitch.props.on.change({target: {checked: true}});
  assert.equal(context.config.enabled, '1');
  assert.equal(context.status.config.enabled, '0');


  const mcpFields = cards[3].children[1].children[1].children;
  const hostField = mcpFields.find(field => field.children[0].props === 'MCP host name');
  assert.ok(hostField);
  hostField.children[1].props.on.input({target: {value: 'edge-router'}});
  await context.action('apply');
  assert.deepEqual(calls[1].body, {action: 'apply', config: {enabled: '1', mcp_host: 'edge-router'}});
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
