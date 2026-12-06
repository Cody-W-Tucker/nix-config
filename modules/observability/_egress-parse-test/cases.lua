local function journal(identifier, message)
  return { syslog_identifier = identifier, message = message, hostname = "beast", _PID = "1", PRIORITY = "6" }
end

local function nft(chain, fields)
  return journal("kernel", "egress-" .. chain .. ": " .. fields)
end

local function opensnitch(fields)
  return journal("opensnitch", "<14>1 2026-01-01T00:00:00Z beast opensnitch - - - CONNECTION " .. fields)
end

local function unbound(rest)
  return journal("unbound", "[1700000000] unbound[1:0] info: " .. rest)
end

local function dns(fields)
  fields.egress = "dns"
  fields.hostname = "beast"
  return fields
end

return {
  {
    name = "nft host traffic becomes an nft record",
    input = nft("out", "IN= OUT=eth0 SRC=192.168.1.2 DST=8.8.8.8 LEN=60 PROTO=TCP SPT=40000 DPT=443 UID=1000"),
    code = 2,
    record = {
      egress = "nft", chain = "out", oif = "eth0", src = "192.168.1.2", dst = "8.8.8.8",
      proto = "TCP", sport = "40000", dport = "443", uid = "1000", hostname = "beast",
    },
  },
  {
    name = "nft forwarded traffic keeps the forward chain",
    input = nft("fwd", "IN=docker0 OUT=eth0 SRC=172.17.0.2 DST=1.1.1.1 PROTO=UDP SPT=5000 DPT=53"),
    code = 2,
    record = {
      egress = "nft", chain = "fwd", iif = "docker0", oif = "eth0", src = "172.17.0.2", dst = "1.1.1.1",
      proto = "UDP", sport = "5000", dport = "53", hostname = "beast",
    },
  },
  {
    name = "nft IPv6 addresses are RFC 5952 compressed",
    input = nft(
      "out",
      "IN= OUT=eth0 SRC=2001:0DB8:0000:0000:0000:0000:0000:0001 DST=2606:4700:0000:0000:0000:0000:6810:84e5 PROTO=TCP SPT=1 DPT=443"
    ),
    code = 2,
    record = {
      egress = "nft", chain = "out", oif = "eth0", src = "2001:db8::1", dst = "2606:4700::6810:84e5",
      proto = "TCP", sport = "1", dport = "443", hostname = "beast",
    },
  },
  {
    name = "nft IPv6 compression picks the longest zero run, first on ties",
    input = nft(
      "out",
      "IN= OUT=eth0 SRC=2001:0db8:0000:0001:0000:0000:0000:0001 DST=2001:0db8:0000:0000:0001:0000:0000:0001 PROTO=TCP SPT=1 DPT=443"
    ),
    code = 2,
    record = {
      egress = "nft", chain = "out", oif = "eth0", src = "2001:db8:0:1::1", dst = "2001:db8::1:0:0:1",
      proto = "TCP", sport = "1", dport = "443", hostname = "beast",
    },
  },
  {
    name = "nft IPv6 compression leaves a lone zero group alone",
    input = nft("out", "IN= OUT=eth0 SRC=2001:0db8:0001:0002:0003:0000:0005:0006 DST=::1 PROTO=TCP"),
    code = 2,
    record = {
      egress = "nft", chain = "out", oif = "eth0", src = "2001:db8:1:2:3:0:5:6", dst = "::1",
      proto = "TCP", hostname = "beast",
    },
  },
  {
    name = "opensnitch connection becomes an opensnitch record with remote_host",
    input = opensnitch(
      'SRC="192.168.1.2" DST="93.184.216.34" DSTHOST="example.com" PROTO="tcp" DPT="443" PID="77" UID="1000" PATH="/usr/bin/curl" CMDLINE="curl https://example.com"'
    ),
    code = 2,
    record = {
      egress = "opensnitch", src = "192.168.1.2", dst = "93.184.216.34", remote_host = "example.com",
      proto = "tcp", dport = "443", pid = "77", uid = "1000", path = "/usr/bin/curl",
      cmdline = "curl https://example.com", hostname = "beast",
    },
  },
  {
    name = "opensnitch empty and nil placeholders are omitted",
    input = opensnitch('SRC="192.168.1.2" DST="93.184.216.34" DSTHOST="" PROTO="tcp" DPT="443" PID="<nil>"'),
    code = 2,
    record = {
      egress = "opensnitch", src = "192.168.1.2", dst = "93.184.216.34", proto = "tcp", dport = "443",
      hostname = "beast",
    },
  },
  {
    name = "opensnitch drops private ipv4 ranges",
    input = opensnitch('SRC="192.168.1.2" DST="10.1.2.3" DPT="22"'),
    code = -1,
  },
  {
    name = "opensnitch drops 172.16/12 but keeps 172.32",
    input = opensnitch('DST="172.31.0.1" DPT="22"'),
    code = -1,
  },
  {
    name = "opensnitch keeps public 172.32",
    input = opensnitch('DST="172.32.0.1" DPT="22" PROTO="tcp"'),
    code = 2,
    record = { egress = "opensnitch", dst = "172.32.0.1", dport = "22", proto = "tcp", hostname = "beast" },
  },
  {
    name = "opensnitch drops tailscale CGNAT range",
    input = opensnitch('DST="100.100.1.1" DPT="22"'),
    code = -1,
  },
  {
    name = "opensnitch drops loopback and link-local",
    input = opensnitch('DST="127.0.0.53" DPT="53"'),
    code = -1,
  },
  {
    name = "opensnitch drops multicast ipv4",
    input = opensnitch('DST="224.0.0.251" DPT="5353"'),
    code = -1,
  },
  {
    name = "opensnitch drops private and tailscale ipv6",
    input = opensnitch('DST="fd7a:115c:a1e0::1" DPT="443"'),
    code = -1,
  },
  {
    name = "opensnitch drops ipv6 loopback and link-local",
    input = opensnitch('DST="fe80::1" DPT="443"'),
    code = -1,
  },
  {
    name = "opensnitch keeps public ipv6",
    input = opensnitch('DST="2606:4700::6810:84e5" DPT="443" PROTO="tcp"'),
    code = 2,
    record = { egress = "opensnitch", dst = "2606:4700::6810:84e5", dport = "443", proto = "tcp", hostname = "beast" },
  },
  {
    name = "opensnitch drops a connection without a destination",
    input = opensnitch('SRC="192.168.1.2" DPT="443"'),
    code = -1,
  },
  {
    name = "opensnitch drops unbound upstream lookups on port 53",
    input = opensnitch('DST="9.9.9.9" DPT="53" PATH="/nix/store/abc-unbound-1.0/bin/unbound"'),
    code = -1,
  },
  {
    name = "opensnitch drops unbound upstream lookups on port 853",
    input = opensnitch('DST="9.9.9.9" DPT="853" PATH="/nix/store/abc-unbound-1.0/bin/unbound"'),
    code = -1,
  },
  {
    name = "opensnitch keeps unbound connections to other ports",
    input = opensnitch('DST="9.9.9.9" DPT="443" PATH="/nix/store/abc-unbound-1.0/bin/unbound" PROTO="tcp"'),
    code = 2,
    record = {
      egress = "opensnitch", dst = "9.9.9.9", dport = "443", proto = "tcp",
      path = "/nix/store/abc-unbound-1.0/bin/unbound", hostname = "beast",
    },
  },
  {
    name = "opensnitch keeps port 53 from other programs",
    input = opensnitch('DST="9.9.9.9" DPT="53" PATH="/usr/bin/dig" PROTO="udp"'),
    code = 2,
    record = {
      egress = "opensnitch", dst = "9.9.9.9", dport = "53", proto = "udp", path = "/usr/bin/dig",
      hostname = "beast",
    },
  },
  {
    name = "opensnitch non-connection events pass through",
    input = journal("opensnitch", "<14>1 2026-01-01T00:00:00Z beast opensnitch - - - RULE something"),
    code = 0,
    unchanged = true,
  },
  {
    name = "unbound query becomes a dns record",
    input = unbound("192.168.1.5 www.example.com. A IN"),
    code = 2,
    record = dns({ client = "192.168.1.5", qname = "www.example.com", qtype = "A" }),
  },
  {
    name = "unbound query from an ipv6 client",
    input = unbound("fd00::5 www.example.com. AAAA IN"),
    code = 2,
    record = dns({ client = "fd00::5", qname = "www.example.com", qtype = "AAAA" }),
  },
  {
    name = "unbound local action becomes a dns record with zone and action",
    input = unbound("ads.example.com. always_nxdomain 192.168.1.5@53211 tracker.ads.example.com. A IN"),
    code = 2,
    record = dns({
      client = "192.168.1.5", qname = "tracker.ads.example.com", qtype = "A", action = "always_nxdomain",
      zone = "ads.example.com",
    }),
  },
  {
    name = "unbound drops names under internal suffixes",
    input = unbound("192.168.1.5 nas.example.org. A IN"),
    code = -1,
  },
  {
    name = "unbound drops a name equal to an internal suffix",
    input = unbound("192.168.1.5 example.org. SOA IN"),
    code = -1,
  },
  {
    name = "unbound drops tailscale names",
    input = unbound("192.168.1.5 beast.tail1234.ts.net. A IN"),
    code = -1,
  },
  {
    name = "unbound keeps a name that only ends in an internal suffix text",
    input = unbound("192.168.1.5 notexample.org. A IN"),
    code = 2,
    record = dns({ client = "192.168.1.5", qname = "notexample.org", qtype = "A" }),
  },
  {
    name = "unbound drops reverse lookups",
    input = unbound("192.168.1.5 5.1.168.192.in-addr.arpa. PTR IN"),
    code = -1,
  },
  {
    name = "unbound drops single-label names",
    input = unbound("192.168.1.5 printer. A IN"),
    code = -1,
  },
  {
    name = "unbound drops internal names in local actions",
    input = unbound("local. always_nxdomain 192.168.1.5@1234 host.local. A IN"),
    code = -1,
  },
  {
    name = "unbound lines that are not queries pass through",
    input = unbound("service stopped"),
    code = 0,
    unchanged = true,
  },
  {
    name = "unrelated journal lines pass through unchanged",
    input = journal("sshd", "Accepted publickey for cody"),
    code = 0,
    unchanged = true,
  },
  {
    name = "kernel lines that are not egress pass through unchanged",
    input = journal("kernel", "usb 1-1: new high-speed USB device"),
    code = 0,
    unchanged = true,
  },
  {
    name = "records without a message pass through unchanged",
    input = { syslog_identifier = "kernel", hostname = "beast" },
    code = 0,
    unchanged = true,
  },
  {
    name = "geo clean reports the record as modified so null keys are re-encoded away",
    fn = "egress_geo_clean",
    input = { egress = "nft", dst = "8.8.8.8", country = "US", hostname = "beast" },
    code = 2,
    record = { egress = "nft", dst = "8.8.8.8", country = "US", hostname = "beast" },
  },
}
