import json
import sys
from pathlib import Path

from gateway.platform_registry import platform_registry
from hermes_cli.config import load_config
from hermes_cli.config_defaults import DEFAULT_CONFIG
from hermes_cli.plugin_identity import plugin_identity
from hermes_cli.plugins import discover_plugins, get_plugin_manager
from tools.toolsets import CLIENT_SURFACE_TOOLSETS, PLATFORMS, _get_platform_tools, resolve_toolset

discover_plugins()
registered_platforms = platform_registry.registered_names()

manager = get_plugin_manager()
loaded_names = set()
for key, loaded in manager._plugins.items():
    if loaded.enabled and not loaded.load_failed:
        loaded_names |= plugin_identity(key, loaded.manifest.name)
enabled_plugins = (load_config().get("plugins") or {}).get("enabled") or []
not_loaded = [name for name in enabled_plugins if name not in loaded_names]
if not_loaded:
    sys.exit(f"plugins not loaded: {sorted(not_loaded)}")

settings = json.loads(Path(sys.argv[1]).read_text())
allowed = set(json.loads(sys.argv[2]))
disabled = {tool for name in settings["agent"]["disabled_toolsets"] for tool in resolve_toolset(name)}

platforms = dict.fromkeys([*PLATFORMS, *registered_platforms, *settings["platform_toolsets"]])
for platform in platforms:
    if platform not in settings["platform_toolsets"]:
        sys.exit(f"{platform}: missing platform_toolsets entry")
    toolsets = set(_get_platform_tools(settings, platform))
    if platform == "cli":
        toolsets |= CLIENT_SURFACE_TOOLSETS
    tools = {tool for name in toolsets for tool in resolve_toolset(name)} - disabled
    expected = allowed if platform == "cli" else set()
    if tools != expected:
        sys.exit(f"{platform}: unexpected tools {sorted(tools - expected)}, missing tools {sorted(expected - tools)}")

settings["_config_version"] = DEFAULT_CONFIG["_config_version"]
json.dump(settings, sys.stdout)
