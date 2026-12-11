local config=require('glinfra.config')
local count=0
local function valid(c) count=count+1;local v,e=config.validate(c);assert(v,e);return v end
local function bad(c) count=count+1;local v=config.validate(c);assert(not v,'Expected rejection') end
assert(valid({}).mcp_enabled=='0')
assert(valid({}).mcp_host=='router')
assert(valid({mcp_host='edge-router_01'}).mcp_host=='edge-router_01')
for _,v in ipairs({'','-router','router.lan','router:22','two hosts','router\n    user: root',string.rep('a',64)}) do bad({mcp_host=v}) end
valid({management_ip='192.0.2.1',device='br-management',metrics_port='09100'})
valid({mcp_enabled='1',mcp_ack_root='1',enabled='1'})
for _,v in ipairs({'0','65536','80','-1','1.2','9100;id','$(id)',''}) do bad({metrics_port=v}) end
for _,v in ipairs({'999.0.0.1','127.0.0.1','224.1.1.1','01.1.1.1','0.0.0.0','192.0.2.1/24','192.0.2.1;id'}) do bad({management_ip=v}) end
for _,v in ipairs({'wan;id','$(id)','lo','aaaaaaaaaaaaaaaa','*','br lan'}) do bad({device=v}) end
bad({enabled=true});bad({mcp_enabled='1'});bad({metrics_port='8000'});bad({ssh_port='9100'});bad({unknown='1'});bad({radio_enabled='1'})
print('Configuration cases passed: '..count)
