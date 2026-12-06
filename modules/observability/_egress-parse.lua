local internal_suffixes = EGRESS_INTERNAL_SUFFIXES or {}

local function nz(v)
  if v == nil or v == "" or v == "<nil>" then
    return nil
  end
  return v
end

local function strip_dot(name)
  return (name:gsub("%.$", ""))
end

local function is_internal_address(ip)
  if ip:find(":", 1, true) then
    local l = ip:lower()
    return l == "::1" or l:match("^f[cd]") ~= nil or l:match("^fe[89ab]") ~= nil or l:match("^ff") ~= nil
  end
  local a, b = ip:match("^(%d+)%.(%d+)%.")
  a, b = tonumber(a), tonumber(b)
  if not a then
    return false
  end
  return a == 0 or a == 10 or a == 127 or a >= 224
    or (a == 100 and b >= 64 and b <= 127)
    or (a == 169 and b == 254)
    or (a == 172 and b >= 16 and b <= 31)
    or (a == 192 and b == 168)
end

local function is_internal_name(name)
  if not name:find(".", 1, true) then
    return true
  end
  for _, sfx in ipairs(internal_suffixes) do
    if name == sfx or name:sub(-(#sfx + 1)) == "." .. sfx then
      return true
    end
  end
  return false
end

local function longest_zero_run(groups)
  local best_start, best_len, start, len = 0, 0, 0, 0
  for i = 1, 8 do
    if groups[i] == "0" then
      if len == 0 then
        start = i
      end
      len = len + 1
      if len > best_len then
        best_start, best_len = start, len
      end
    else
      len = 0
    end
  end
  return best_start, best_len
end

local function compress_ipv6(ip)
  if ip == nil or not ip:find(":", 1, true) or ip:find("::", 1, true) then
    return ip
  end
  local g = {}
  for part in ip:gmatch("[^:]+") do
    g[#g + 1] = (part:lower():gsub("^0+(%x)", "%1"))
  end
  if #g ~= 8 then
    return ip
  end
  local best_start, best_len = longest_zero_run(g)
  if best_len < 2 then
    return table.concat(g, ":")
  end
  return table.concat(g, ":", 1, best_start - 1) .. "::" .. table.concat(g, ":", best_start + best_len, 8)
end

local DROP = false
local NOT_MINE = nil

local function parse_nft(msg)
  local chain = msg:match("egress%-(%a+): ")
  if not chain then
    return NOT_MINE
  end
  local f = {}
  for k, v in msg:gmatch("(%u+)=(%S*)") do
    f[k] = v
  end
  return {
    egress = "nft",
    chain = chain,
    iif = nz(f.IN),
    oif = nz(f.OUT),
    src = compress_ipv6(nz(f.SRC)),
    dst = compress_ipv6(nz(f.DST)),
    proto = nz(f.PROTO),
    sport = nz(f.SPT),
    dport = nz(f.DPT),
    uid = nz(f.UID),
  }
end

local function is_resolver_self_recursion(f)
  return (f.DPT == "53" or f.DPT == "853") and (f.PATH or ""):match("/bin/unbound$") ~= nil
end

local function parse_opensnitch(msg)
  if not msg:find(" CONNECTION ", 1, true) then
    return NOT_MINE
  end
  local f = {}
  for k, v in msg:gmatch('(%u+)="([^"]*)"') do
    f[k] = v
  end
  if f.DST == nil or is_internal_address(f.DST) then
    return DROP
  end
  if is_resolver_self_recursion(f) then
    return DROP
  end
  return {
    egress = "opensnitch",
    src = nz(f.SRC),
    dst = nz(f.DST),
    remote_host = nz(f.DSTHOST),
    proto = nz(f.PROTO),
    dport = nz(f.DPT),
    pid = nz(f.PID),
    uid = nz(f.UID),
    path = nz(f.PATH),
    cmdline = nz(f.CMDLINE),
  }
end

local function parse_unbound_log_local_actions(msg)
  local zone, action, client, qname, qtype =
    msg:match("info: (%S+) ([%l_]+) (%S+)@%d+ (%S+) (%S+) IN$")
  if not zone then
    return nil
  end
  return { client = client, qname = qname, qtype = qtype, action = action, zone = strip_dot(zone) }
end

local function parse_unbound_log_queries(msg)
  local client, qname, qtype = msg:match("info: (%S+) (%S+) (%S+) IN$")
  if not client or not client:find("[%.:]") or qname:sub(-1) ~= "." then
    return nil
  end
  return { client = client, qname = qname, qtype = qtype }
end

local function parse_unbound(msg)
  local q = parse_unbound_log_local_actions(msg) or parse_unbound_log_queries(msg)
  if not q then
    return NOT_MINE
  end
  local qname = strip_dot(q.qname)
  if is_internal_name(qname) then
    return DROP
  end
  return {
    egress = "dns",
    client = q.client,
    qname = qname,
    qtype = q.qtype,
    action = q.action,
    zone = q.zone,
  }
end

local parsers = {
  kernel = parse_nft,
  opensnitch = parse_opensnitch,
  unbound = parse_unbound,
}

function egress_parse(tag, timestamp, record)
  local parse = parsers[record["syslog_identifier"]]
  local msg = record["message"]
  if parse == nil or type(msg) ~= "string" then
    return 0, timestamp, record
  end
  local out = parse(msg)
  if out == NOT_MINE then
    return 0, timestamp, record
  elseif out == DROP then
    return -1, timestamp, record
  end
  out.hostname = record["hostname"]
  return 2, timestamp, out
end

function egress_geo_clean(tag, timestamp, record)
  return 2, timestamp, record
end
