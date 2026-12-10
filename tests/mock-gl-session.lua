-- Test-only authorization adapter: preserve all real UBUS calls except gl-session.
local original=require('ubus')
package.loaded.ubus={connect=function()
 local conn=original.connect()
 return {call=function(_,object,method,args)
  if object=='gl-session' and method=='session' then return {username='root',aclgroup='root'} end
  return conn:call(object,method,args)
 end,close=function()conn:close()end}
end}
