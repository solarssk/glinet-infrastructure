module.exports = (function () {
  'use strict';
  function token() {
    const m = /(?:^|;\s*)Admin-Token=([^;]*)/.exec(document.cookie);
    return m ? decodeURIComponent(m[1]) : '';
  }
  return {
    name: 'glinfra',
    data: function () { return {config: null, status: null, error: '', busy: false, notice: ''}; },
    created: function () { this.load(); },
    methods: {
      async request(action, config) {
        const response = await fetch('/cgi-bin/glinfra', {method: 'POST', credentials: 'same-origin', cache: 'no-store',
          headers: {'Content-Type': 'application/json', 'X-GL-Admin-Token': token()},
          body: JSON.stringify({action, config})
        });
        const result = await response.json();
        if (!response.ok || result.error) {
          throw new Error(result.error || 'Request failed');
        }
        return result;
      },
      async load() {
        this.error = '';
        try {
          this.status = await this.request('status');
          this.config = {...this.status.config};
        } catch (error) {
          this.error = error.message;
        }
      },
      async action(action) {
        this.busy = true;
        this.error = '';
        this.notice = '';
        try {
          await this.request(action, action === 'apply' ? this.config : undefined);
          this.notice = 'Completed';
          await this.load();
        } catch (error) {
          this.error = error.message;
        } finally {
          this.busy = false;
        }
      }
    },
    render(h) {
      const field = (key, label, type = 'text') => {
        const checkbox = type === 'checkbox';
        const change = (event) => {
          let value = event.target.value;
          if (checkbox) {
            value = event.target.checked ? '1' : '0';
          }
          this.config[key] = value;
        };
        return h('label', {class: checkbox ? 'gi-switch' : ['gi-field', {'gi-port': type === 'number'}]}, [
          h('span', label),
          h('input', {
            attrs: {type, disabled: this.busy, max: type === 'number' ? 65535 : undefined},
            domProps: checkbox ? {checked: this.config[key] === '1'} : {value: this.config[key]},
            on: checkbox ? {change} : {input: change}
          })
        ]);
      };
      const card = (title, description, control, content = []) => h('section', {class: 'gi-card'}, [
        h('div', {class: 'gi-card-head'}, [
          h('h3', title),
          control
        ]),
        h('div', {class: 'gi-card-body'}, [h('p', {class: 'gi-muted'}, description), ...content])
      ]);
      const button = (action, label, primary = false) => h('gl-button', {
        class: 'gi-button',
        attrs: {type: primary ? 'primary' : 'default', disabled: this.busy},
        on: {click: () => this.action(action)}
      }, label);
      const children = [
        h('link', {attrs: {rel: 'stylesheet', href: '/views/glinfra.css'}}),
        h('gl-title', {attrs: {title: 'Infrastructure'}})
      ];
      if (this.error) children.push(h('p', {class: 'gi-note gi-error', attrs: {role: 'alert'}}, this.error));
      if (this.config && this.status) {
        const enabled = this.status.config.enabled === '1';
        children.push(
          h('section', {class: 'gi-card'}, [
            h('div', {class: 'gi-card-head'}, [h('h3', 'Status')]),
            h('dl', {class: 'gi-card-body gi-status'}, [
              ['Infrastructure services', enabled ? 'Enabled' : 'Disabled'],
              ['Modem', this.status.modem_available ? 'Available' : 'Not detected'],
              ['IP passthrough', this.status.passthrough ? 'Enabled' : 'Disabled']
            ].map(([label, value]) => h('div', [h('dt', label), h('dd', value)])))
          ]),
          card('Management LAN', 'Select the interface and management address.', field('enabled', 'Enable services', 'checkbox'), [
            h('div', {class: 'gi-grid'}, [
              field('device', 'LAN device'), field('management_ip', 'Logical IPv4 (optional)')
            ])
          ]),
          card('Prometheus', 'Expose router metrics on the management LAN.', field('metrics_enabled', 'Enable Prometheus', 'checkbox'), [
            h('div', {class: 'gi-grid'}, [
              field('metrics_port', 'Metrics port', 'number'), field('radio_enabled', 'Collect modem signals', 'checkbox')
            ])
          ]),
          card('SSH MCP', 'Manage the router over an authenticated MCP connection.', field('mcp_enabled', 'Enable SSH MCP', 'checkbox'), [
            h('div', {class: 'gi-grid'}, [
              field('mcp_host', 'MCP host name'),
              field('mcp_port', 'MCP port', 'number'), field('ssh_port', 'Local SSH port', 'number')
            ]),
            h('div', {class: 'gi-note gi-warning'}, [
              h('p', 'MCP can run commands as root. The router uses HTTP and trusts the SSH host key on first use for each process. Use a trusted management LAN and an authenticated HTTPS gateway.'),
              field('mcp_ack_root', 'Allow root command execution', 'checkbox')
            ]),
            h('div', {class: 'gi-credentials'}, [
              h('div', {class: 'gi-credentials-copy'}, [
                h('p', this.status.credentials_ready ? 'MCP token exists' : 'MCP token has not been created'),
                h('p', {class: 'gi-muted gi-credentials-help'}, [
                  'This creates any missing credentials. MCP clients use the token in ',
                  h('code', '/etc/glinfra/token'),
                  ' to authenticate. SSH MCP uses a dedicated key to connect to the router as root. This action does not enable SSH MCP.'
                ])
              ]),
              button('provision', 'Set up credentials')
            ])
          ]),
          h('footer', {class: 'gi-actions gi-footer'}, [
            h('a', {attrs: {href: '/cgi-bin/luci/admin/services/glinfra'}}, 'Open LuCI'),
            h('div', {class: 'gi-actions'}, [
              h('span', {attrs: {role: 'status'}}, this.notice),
              button('rollback-config', 'Restore previous'),
              button('apply', this.busy ? 'Working…' : 'Apply settings', true)
            ])
          ])
        );
      } else if (!this.error) {
        children.push(h('p', {class: 'gi-muted', attrs: {role: 'status'}}, 'Loading settings…'));
      }
      return h('div', {class: 'glinfra'}, children);
    }
  };
}());
