import json
import sys
from pathlib import Path

from hermes_cli.config_defaults import DEFAULT_CONFIG
from tools.toolsets import CLIENT_SURFACE_TOOLSETS, _get_platform_tools, resolve_toolset

settings = json.loads(Path(sys.argv[1]).read_text())
allowed = set(json.loads(sys.argv[2]))
disabled = {tool for name in settings["agent"]["disabled_toolsets"] for tool in resolve_toolset(name)}

for platform in settings["platform_toolsets"]:
    toolsets = set(_get_platform_tools(settings, platform))
    if platform == "cli":
        toolsets |= CLIENT_SURFACE_TOOLSETS
    tools = {tool for name in toolsets for tool in resolve_toolset(name)} - disabled
    expected = allowed if platform == "cli" else set()
    if tools != expected:
        sys.exit(f"{platform}: unexpected tools {sorted(tools - expected)}, missing tools {sorted(expected - tools)}")

settings["_config_version"] = DEFAULT_CONFIG["_config_version"]
json.dump(settings, sys.stdout)
