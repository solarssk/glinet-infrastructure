local cfg=require('glinfra.config')
local json=require('luci.jsonc')
local fs=require('nixio.fs')
-- SimpleForm delegates every mutation to the same validated, transactional backend.
local f=SimpleForm('glinfra','Infrastructure','MCP grants root command execution. LAN HTTP origin only. Use a trusted management network and HTTPS gateway. MCP uses in-memory SSH TOFU.')
f.reset=false
local c,e=cfg.load()
if not c then f.description=e;return f end
local section=f:section(SimpleSection)
for _,k in ipairs({'enabled','device','management_ip','metrics_enabled','metrics_port','radio_enabled','mcp_enabled','mcp_host','mcp_port','mcp_ack_root','ssh_port'}) do
 local boolean=k=='enabled' or k:match('_enabled$') or k=='mcp_ack_root'
 local o=section:option(boolean and Flag or Value,k,k:gsub('_',' '))
 o.default=c[k];o.rmempty=false
end
local p=section:option(Button,'provision','Provision MCP credentials')
p.inputtitle='Provision dedicated local SSH key and MCP token'
function p.write()
 local rc=os.execute('/usr/sbin/glinfra provision >/dev/null 2>&1')
 f.message=rc==0 and 'Provisioned. Read token locally from /etc/glinfra/token.' or 'Provision failed.'
end
local b=section:option(Button,'rollback','Restore previous configuration')
function b.write() os.execute('/usr/sbin/glinfra rollback-config >/dev/null 2>&1') end
function f.handle(self,state,data)
 if state==FORM_VALID then
  local input={};for k in pairs(cfg.defaults) do input[k]=data[k] or '0' end
  local valid,err=cfg.validate(input);if not valid then self.errmessage=err;return FORM_INVALID end
  local pipe=io.popen('mktemp -d /var/run/glinfra-luci.XXXXXX');local tmp=pipe:read('*l');pipe:close()
  if tmp and not tmp:match('^/var/run/glinfra%-luci%.[%w]+$') then tmp=nil end
  if not tmp then self.errmessage='Temporary directory failed';return FORM_INVALID end
  fs.chmod(tmp,448);fs.writefile(tmp..'/input',json.stringify(input));fs.chmod(tmp..'/input',384)
  local rc=os.execute('/usr/sbin/glinfra apply < '..tmp..'/input > /dev/null 2> '..tmp..'/error')
  self.message=rc==0 and 'Applied' or nil;self.errmessage=rc~=0 and fs.readfile(tmp..'/error') or nil
  fs.remove(tmp..'/input');fs.remove(tmp..'/error');fs.rmdir(tmp)
  return rc==0 and FORM_VALID or FORM_INVALID
 end
 return state
end
return f
