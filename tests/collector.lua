local enabled,samples,called='0',nil,0
package.preload['uci']=function()return{cursor=function()return{get=function()return enabled end}end}end
package.preload['ubus']=function()return{connect=function()return{call=function()called=called+1;return{signals=samples}end,close=function()end}end}end
local values={}
function metric(name,kind,labels,value)
 if value~=nil then values[name]=value end
 return function(tags,n)values[name..':'..tags.slot]=n end
end
local c=dofile('files/usr/lib/lua/prometheus-collectors/glinfra_lte.lua')
c.scrape();assert(called==0)
enabled='1';c.scrape();assert(values.glinet_modem_signal_query_success==0)
samples={{slot='1',rsrp='-97',sinr='13',network_type='5G'},{slot='bad"slot',rsrp=-1},{slot='2',rsrp='unknown'}}
c.scrape();assert(values.glinet_modem_signal_query_success==1);assert(values['glinet_modem_rsrp_dbm:1']==-97);assert(values['glinet_modem_sinr_db:1']==13);assert(values['glinet_modem_rsrp_dbm:2']==nil);assert(values['glinet_modem_rsrp_dbm:bad"slot']==nil)
print('Collector disabled, absent modem and sanitized signal samples passed')
