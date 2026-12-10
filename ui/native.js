module.exports = (function () {
  'use strict';
  function token() {
    var m = document.cookie.match(/(?:^|;\s*)Admin-Token=([^;]*)/);
    return m ? decodeURIComponent(m[1]) : '';
  }
  return {
    name: 'glinfra',
    data: function () { return {config: null, status: null, error: '', busy: false, notice: ''}; },
    created: function () { this.load(); },
    methods: {
      request: function (action, config) {
        return fetch('/cgi-bin/glinfra', {method: 'POST', credentials: 'same-origin', cache: 'no-store',
          headers: {'Content-Type': 'application/json', 'X-GL-Admin-Token': token()},
          body: JSON.stringify({action: action, config: config})
        }).then(function (r) { return r.json().then(function (v) {
          if (!r.ok || v.error) throw new Error(v.error || 'Request failed'); return v;
        }); });
      },
      load: function () {
        var self=this; self.error='';
        return self.request('status').then(function(v){self.status=v;self.config=v.config;})
          .catch(function(e){self.error=e.message;});
      },
      action: function (a) {
        var self=this; self.busy=true; self.error=''; self.notice='';
        return self.request(a, a==='apply' ? self.config : undefined).then(function(){self.notice='Completed';return self.load();})
          .catch(function(e){self.error=e.message;}).then(function(){self.busy=false;});
      }
    },
    render: function (h) {
      var self=this;
      function field(key,label,type) {
        return h('label',{style:{display:'block',margin:'16px 0'}},[
          h('span',{style:{display:'inline-block',minWidth:'240px'}},label),
          h('input',{attrs:{type:type||'text',disabled:self.busy},
            domProps:type==='checkbox'?{checked:self.config[key]==='1'}:{value:self.config[key]},
            on:{change:function(e){self.config[key]=type==='checkbox'?(e.target.checked?'1':'0'):e.target.value;}}})]);
      }
      var children=[h('h2','Infrastructure'),h('p','LAN management, cellular metrics and SSH MCP. Settings are shared with LuCI and UCI.')];
      if(self.error) children.push(h('p',{attrs:{role:'alert'},style:{color:'#b00020'}},self.error));
      if(self.notice) children.push(h('p',{attrs:{role:'status'}},self.notice));
      if(self.config) {
        children.push(h('p','Version '+self.status.version+' · Modem '+(self.status.modem_available?'available':'unavailable')+' · Passthrough '+(self.status.passthrough?'detected':'off')));
        children.push(field('enabled','Enable services','checkbox'),field('device','Management LAN device'),field('management_ip','Logical management IPv4 (optional)'),
          field('metrics_enabled','Enable Prometheus','checkbox'),field('metrics_port','Metrics TCP port','number'),field('radio_enabled','Enable modem signal collector','checkbox'),
          field('mcp_enabled','Enable SSH MCP','checkbox'),field('mcp_port','MCP TCP port','number'),field('ssh_port','Local SSH TCP port','number'),
          h('p','SSH MCP grants root command execution on this router. HTTP origin traffic is unencrypted; use a trusted management LAN and an authenticated HTTPS gateway. The upstream SSH client uses in-memory TOFU.'),
          field('mcp_ack_root','I accept root command execution','checkbox'),
          h('p','Credentials: '+(self.status.credentials_ready?'provisioned':'not provisioned')+'. Provisioning adds one dedicated restricted SSH key. Read the MCP token locally from /etc/glinfra/token; the panel does not display it.'));
        ['apply','provision','rollback-config'].forEach(function(a){children.push(h('button',{attrs:{disabled:self.busy},style:{margin:'12px 12px 0 0'},on:{click:function(){self.action(a);}}},{apply:'Apply',provision:'Provision MCP credentials','rollback-config':'Restore previous configuration'}[a]));});
      }
      children.push(h('p',[h('a',{attrs:{href:'/cgi-bin/luci/admin/services/glinfra'}},'Open LuCI fallback')]));
      return h('div',{style:{padding:'24px',maxWidth:'850px'}},children);
    }
  };
}())
