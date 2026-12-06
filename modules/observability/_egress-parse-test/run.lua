local parser_path, cases_path = arg[1], arg[2]

EGRESS_INTERNAL_SUFFIXES = { "example.org", "in-addr.arpa", "ts.net", "local" }
dofile(parser_path)
local cases = dofile(cases_path)

local function show(v)
  if type(v) ~= "table" then
    return tostring(v)
  end
  local keys = {}
  for k in pairs(v) do
    keys[#keys + 1] = k
  end
  table.sort(keys)
  local parts = {}
  for _, k in ipairs(keys) do
    parts[#parts + 1] = k .. "=" .. show(v[k])
  end
  return "{" .. table.concat(parts, ", ") .. "}"
end

local failures = 0
for _, case in ipairs(cases) do
  local fn = _G[case.fn or "egress_parse"]
  local input = case.input
  local code, ts, out = fn("journal", 42, input)
  local ok = code == case.code and ts == 42
  if ok and case.unchanged then
    ok = out == input
  elseif ok and case.record then
    ok = show(out) == show(case.record)
  end
  if not ok then
    failures = failures + 1
    print("FAIL " .. case.name)
    print("  code     " .. tostring(code) .. " (want " .. case.code .. ")")
    print("  record   " .. show(out))
    print("  expected " .. show(case.unchanged and input or case.record))
  end
end

print(#cases .. " cases, " .. failures .. " failed")
os.exit(failures == 0 and 0 or 1)
