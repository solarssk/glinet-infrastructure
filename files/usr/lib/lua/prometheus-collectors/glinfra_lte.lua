local ubus = require "ubus"
local function scrape()
    local u = require("uci").cursor()
    if u:get("glinfra", "main", "enabled") ~= "1" or u:get("glinfra", "main", "metrics_enabled") ~= "1" or u:get("glinfra", "main", "radio_enabled") ~= "1" then return end
    local conn = ubus.connect()
    local ok, data = false, nil
    if conn then
        ok, data = pcall(conn.call, conn, "modem.signal", "get_signals", {time=1})
        conn:close()
    end
    local samples = ok and type(data) == "table" and data.signals or nil
    metric("glinet_modem_signal_query_success", "gauge", nil, type(samples) == "table" and 1 or 0)
    if type(samples) ~= "table" then return end
    local fields = {
        rsrp = "glinet_modem_rsrp_dbm",
        rssi = "glinet_modem_rssi_dbm",
        rsrq = "glinet_modem_rsrq_db",
        sinr = "glinet_modem_sinr_db",
        strength = "glinet_modem_signal_strength",
        timestamp = "glinet_modem_signal_timestamp_seconds"
    }
    for field, name in pairs(fields) do
        local emit = metric(name, "gauge")
        for _, s in ipairs(samples) do
            local n = tonumber(s[field])
            local slot = tostring(s.slot or "unknown")
            if n and slot:match("^%w+$") then emit({slot=slot}, n) end
        end
    end
    local info = metric("glinet_modem_network_info", "gauge")
    for _, s in ipairs(samples) do
        local slot = tostring(s.slot or "unknown")
        local tech = tostring(s.network_type or "unknown")
        if slot:match("^%w+$") and tech:match("^[%w_+%-]+$") then
            info({slot=slot,network_type=tech}, 1)
        end
    end
end
return {scrape=scrape}
