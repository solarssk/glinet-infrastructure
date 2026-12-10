-- No network: exercise CGI's authorization boundary before any backend action.
local original_exit,original_getenv,original_write=os.exit,os.getenv,io.write
local env,session,result,output
package.preload['ubus']=function() return {connect=function() return {call=function() return session end,close=function() end} end} end
package.preload['luci.jsonc']=function() return {stringify=function() return '{}' end,parse=function() return {action='not-allowed'} end} end
os.getenv=function(k)return env[k] end
os.exit=function()error('CGI_EXIT')end
io.write=function(s)output=output..s end
local read=io.read;io.read=function(n)return string.rep('x',n)end
local function check(overrides,returned,expected)
 env={REQUEST_METHOD='POST',HTTP_X_GL_ADMIN_TOKEN=string.rep('a',32),CONTENT_TYPE='application/json',CONTENT_LENGTH='2'}
 for k,v in pairs(overrides)do env[k]=v end
 session=returned;output='';local ok,e=pcall(dofile,'native/www/cgi-bin/glinfra')
 assert(not ok and tostring(e):match('CGI_EXIT'),e)
 assert(output:match('Status: '..expected),output)
end
check({HTTP_X_GL_ADMIN_TOKEN=''},nil,'401')
check({HTTP_X_GL_ADMIN_TOKEN=string.rep(';',32)},nil,'401')
check({},nil,'401')
check({},{username='guest',aclgroup='user'},'403')
check({REQUEST_METHOD='GET'},nil,'405')
check({CONTENT_TYPE='text/plain'},{username='root',aclgroup='root'},'415')
check({CONTENT_LENGTH='8193'},{username='root',aclgroup='root'},'413')
check({},{username='root',aclgroup='root'},'400')
check({HTTP_COOKIE='Admin-Token='..string.rep('a',32),HTTP_X_GL_ADMIN_TOKEN=''},nil,'401')
os.exit,os.getenv,io.write,io.read=original_exit,original_getenv,original_write,read
print('Native CGI authorization cases passed: 9')
