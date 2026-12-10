module('luci.controller.glinfra',package.seeall)
function index()
 entry({'admin','services','glinfra'},cbi('glinfra'),'Infrastructure',85).dependent=false
end
