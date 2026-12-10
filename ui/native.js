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
          this.config = this.status.config;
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
        return h('label', {style: {display: 'block', margin: '16px 0'}}, [
          h('span', {style: {display: 'inline-block', minWidth: '240px'}}, label),
          h('input', {
            attrs: {type, disabled: this.busy},
            domProps: checkbox ? {checked: this.config[key] === '1'} : {value: this.config[key]},
            on: {change}
          })
        ]);
      };
      const children=[h('h2','Infrastructure'),h('p','LAN management, cellular metrics and SSH MCP. Settings are shared with LuCI and UCI.')];
      if(this.error) children.push(h('p',{attrs:{role:'alert'},style:{color:'#b00020'}},this.error));
      if(this.notice) children.push(h('p',{attrs:{role:'status'}},this.notice));
      if(this.config) {
        children.push(h('p','Version '+this.status.version+' · Modem '+(this.status.modem_available?'available':'unavailable')+' · Passthrough '+(this.status.passthrough?'detected':'off')),
          field('enabled','Enable services','checkbox'),field('device','Management LAN device'),field('management_ip','Logical management IPv4 (optional)'),
          field('metrics_enabled','Enable Prometheus','checkbox'),field('metrics_port','Metrics TCP port','number'),field('radio_enabled','Enable modem signal collector','checkbox'),
          field('mcp_enabled','Enable SSH MCP','checkbox'),field('mcp_port','MCP TCP port','number'),field('ssh_port','Local SSH TCP port','number'),
          h('p','SSH MCP grants root command execution on this router. HTTP origin traffic is unencrypted; use a trusted management LAN and an authenticated HTTPS gateway. The upstream SSH client uses in-memory TOFU.'),
          field('mcp_ack_root','I accept root command execution','checkbox'),
          h('p','Credentials: '+(this.status.credentials_ready?'provisioned':'not provisioned')+'. Provisioning adds one dedicated restricted SSH key. Read the MCP token locally from /etc/glinfra/token; the panel does not display it.'));
        ['apply','provision','rollback-config'].forEach((a) => {children.push(h('button',{attrs:{disabled:this.busy},style:{margin:'12px 12px 0 0'},on:{click:() => this.action(a)}},{apply:'Apply',provision:'Provision MCP credentials','rollback-config':'Restore previous configuration'}[a]));});
      }
      children.push(h('p',[h('a',{attrs:{href:'/cgi-bin/luci/admin/services/glinfra'}},'Open LuCI fallback')]));
      return h('div',{style:{padding:'24px',maxWidth:'850px'}},children);
    }
  };
}())
