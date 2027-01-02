{ inputs, ... }:
{
  den.aspects.workarounds.provides.to-users.homeManager.imports = [
    inputs.kintsugi.homeManagerModules.needs
  ];

  den.aspects.workarounds.nixos =
    { host, ... }:
    let
      nodes = builtins.filter (n: n.isNamed or false) (host.aspects or [ ]);
      byId = builtins.listToAttrs (
        map (n: {
          name = n.identity;
          value = n;
        }) nodes
      );
      needName =
        id:
        let
          declared = byId.${id}.meta.need;
        in
        if builtins.isAttrs declared then declared.name or id else id;
      isNeed = id: byId ? ${id} && (byId.${id}.meta or { }) ? need;
      needNodes = builtins.filter (n: isNeed n.identity) nodes;
      pathParent =
        id:
        let
          m = builtins.match "(.*)/[^/]+" id;
        in
        if m == null then [ ] else [ (builtins.head m) ];
      children =
        p:
        let
          found = p.includes or [ ];
        in
        if builtins.isList found then builtins.filter builtins.isAttrs found else [ ];
      includedBy =
        id:
        map (p: p.identity) (
          builtins.filter (
            p: builtins.any (c: (c.path or c.identity or c.name or null) == id) (children p)
          ) needNodes
        );
      parents = id: pathParent id ++ includedBy id;
      nearest =
        depth: ids:
        if ids == [ ] || depth > 16 then
          null
        else
          let
            found = builtins.filter isNeed ids;
          in
          if found != [ ] then builtins.head found else nearest (depth + 1) (builtins.concatMap parents ids);
      partOf =
        id:
        let
          found = nearest 0 (parents id);
          up = pathParent id;
        in
        if found != null then
          needName found
        else if up != [ ] then
          builtins.head up
        else
          null;
      need =
        n:
        let
          declared = n.meta.need;
        in
        {
          at = [
            "nixos@${n.identity}"
            "homeManager@${n.identity}"
          ];
          partOf = partOf n.identity;
        }
        // (
          if builtins.isString declared then { experience = declared; } else removeAttrs declared [ "name" ]
        );
    in
    {
      imports = [ inputs.kintsugi.nixosModules.needs ];

      kintsugi.needs = builtins.listToAttrs (
        map (n: {
          name = needName n.identity;
          value = need n;
        }) needNodes
      );
    };
}
