local M = {}
M.defaults = {enabled='0',device='br-lan',management_ip='',metrics_enabled='0',metrics_port='9100',radio_enabled='0',mcp_enabled='0',mcp_port='8000',mcp_host='router',mcp_ack_root='0',ssh_port='22'}
function M.validate(c)
 for k in pairs(c) do if M.defaults[k] == nil then return nil, 'Unknown option: '..tostring(k) end end
 for k,v in pairs(M.defaults) do if c[k]==nil then c[k]=v end end
 for k,v in pairs(c) do if type(v)~='string' then return nil, 'Expected string: '..k end end
 for _,k in ipairs({'enabled','metrics_enabled','radio_enabled','mcp_enabled','mcp_ack_root'}) do
  if c[k]~='0' and c[k]~='1' then return nil,'Invalid boolean: '..k end
 end
 if #c.device>15 or not c.device:match('^[%w_][%w_.%-]*$') or c.device=='lo' then return nil,'Invalid LAN device' end
 if #c.mcp_host>63 or not c.mcp_host:match('^[A-Za-z0-9][A-Za-z0-9_%-]*$') then
  return nil,'Invalid MCP host name'
 end
 for _,k in ipairs({'metrics_port','mcp_port','ssh_port'}) do
  local p=tonumber(c[k]); if not c[k]:match('^%d+$') or not p or p<1 or p>65535 or p%1~=0 then return nil,'Invalid port: '..k end
  c[k]=tostring(p)
 end
 if c.metrics_port==c.mcp_port or c.metrics_port==c.ssh_port or c.mcp_port==c.ssh_port then return nil,'Ports must differ' end
 for _,k in ipairs({'metrics_port','mcp_port'}) do
  if tonumber(c[k])<1024 then return nil,'Service ports must be >=1024' end
 end
 if c.management_ip~='' then
  local a,b,d,e=c.management_ip:match('^(%d+)%.(%d+)%.(%d+)%.(%d+)$')
  if not a then return nil,'Invalid IPv4 address' end
  for _,v in ipairs({a,b,d,e}) do if tonumber(v)>255 or (#v>1 and v:sub(1,1)=='0') then return nil,'Invalid IPv4 address' end end
  a=tonumber(a); if a==0 or a==127 or a>=224 then return nil,'Invalid management unicast address' end
 end
 if c.radio_enabled=='1' and c.metrics_enabled~='1' then return nil,'Enable metrics before the radio collector' end
 if c.mcp_enabled=='1' and c.mcp_ack_root~='1' then return nil,'Acknowledge root command execution before enabling MCP' end
 return c
end
function M.load()
 local u=require('uci').cursor(); local c={}
 for k,v in pairs(M.defaults) do c[k]=u:get('glinfra','main',k) or v end
 return M.validate(c)
end
return M
