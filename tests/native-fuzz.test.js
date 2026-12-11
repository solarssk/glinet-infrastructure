const assert = require('node:assert/strict');
const {test} = require('node:test');
const fc = require('fast-check');
const component = require('../ui/native.js');

test('native UI sends edited settings without mutating the saved configuration', async (t) => {
  const saved = {enabled: '0', mcp_host: 'router', mcp_port: '8000'};
  const render = (tag, props, children) => ({tag, props, children});
  const requests = [];
  t.mock.method(globalThis, 'fetch', async (_url, request) => {
    requests.push(JSON.parse(request.body));
    return {ok: true, json: async () => ({config: saved})};
  });
  const oldDocument = globalThis.document;
  globalThis.document = {cookie: ''};
  t.after(() => { globalThis.document = oldDocument; });

  await fc.assert(fc.asyncProperty(
    fc.string({unit: 'grapheme', maxLength: 63}),
    fc.integer({min: 1, max: 65535}),
    fc.boolean(),
    async (host, port, enabled) => {
      requests.length = 0;
      const context = component.data();
      for (const [name, method] of Object.entries(component.methods)) {
        context[name] = method.bind(context);
      }
      await context.load();
      const cards = component.render.call(context, render).children.filter(child => child.tag === 'section');
      const managementSwitch = cards[1].children[0].children[1].children[1];
      const mcpFields = cards[3].children[1].children[1].children;
      const input = label => mcpFields.find(field => field.children[0].props === label).children[1];
      input('MCP host name').props.on.input({target: {value: host}});
      input('MCP port').props.on.input({target: {value: String(port)}});
      managementSwitch.props.on.change({target: {checked: enabled}});
      assert.deepEqual(context.status.config, {enabled: '0', mcp_host: 'router', mcp_port: '8000'});
      await context.action('apply');
      assert.deepEqual(requests, [
        {action: 'status'},
        {action: 'apply', config: {enabled: enabled ? '1' : '0', mcp_host: host, mcp_port: String(port)}},
        {action: 'status'}
      ]);
      assert.deepEqual(context.config, saved);
      assert.equal(context.error, '');
    }
  ), {numRuns: 500});
});
