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
          h('div', [h('h3', title), h('p', {class: 'gi-muted'}, description)]),
          control
        ]),
        ...content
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
        children.push(h('div', {class: 'gi-surface'}, [h('div', {class: 'gi-main'}, [
          h('div', {class: 'gi-status'}, [
            h('span', {class: ['gi-chip', {'gi-chip-active': enabled}]}, enabled ? 'Services enabled' : 'Services disabled'),
            h('span', {class: 'gi-chip'}, this.status.modem_available ? 'Modem available' : 'No modem detected'),
            h('span', {class: 'gi-chip'}, this.status.passthrough ? 'Passthrough detected' : 'Passthrough off'),
            h('span', {class: 'gi-chip'}, 'v' + this.status.version)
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
              field('mcp_port', 'MCP port', 'number'), field('ssh_port', 'Local SSH port', 'number')
            ]),
            h('div', {class: 'gi-note gi-warning'}, [
              h('p', 'MCP can run commands as root. The router uses HTTP and trusts the SSH host key on first use for each process. Use a trusted management LAN and an authenticated HTTPS gateway.'),
              field('mcp_ack_root', 'Allow root command execution', 'checkbox')
            ]),
            h('div', {class: 'gi-actions gi-footer'}, [
              h('div', [
                h('p', this.status.credentials_ready ? 'Credentials provisioned' : 'Credentials not provisioned'),
                h('p', {class: 'gi-muted'}, 'Token file: /etc/glinfra/token')
              ]),
              button('provision', 'Provision credentials')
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
        ])]));
      } else if (!this.error) {
        children.push(h('p', {class: 'gi-muted', attrs: {role: 'status'}}, 'Loading settings…'));
      }
      return h('div', {class: 'glinfra'}, children);
    }
  };
}());
