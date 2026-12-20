import json
import os
import time

t0 = time.time()


def note(message):
    print(f"LAB [{time.time() - t0:6.1f}s] {message}", flush=True)


def hold_for_cody():
    release = os.environ.get("LAB_HOLD")
    if not release:
        return
    note(f"READY for Cody; touch {release} on this machine to stop")
    while not os.path.exists(release):
        time.sleep(5)


machine.wait_for_unit("multi-user.target")
machine.wait_until_succeeds("ls /run/user/1000/hypr/*/hyprland.lock", timeout=180)
signature = machine.succeed("ls /run/user/1000/hypr | head -1").strip()


def hyprctl(args):
    return json.loads(
        machine.succeed(
            "su - codyt -c 'XDG_RUNTIME_DIR=/run/user/1000 "
            f"HYPRLAND_INSTANCE_SIGNATURE={signature} hyprctl -j {args}'"
        )
    )


machine.succeed("test -e /home/codyt/.config/hypr/hyprland.lua")
machine.sleep(10)
note("Hyprland is running Cody's config")
machine.screenshot("00-desktop")


def press(name, key, wait=4):
    machine.send_key(key)
    machine.sleep(wait)
    windows = [
        (c["class"], c["workspace"]["id"], c["fullscreen"]) for c in hyprctl("clients")
    ]
    active = hyprctl("activewindow")
    focused = active.get("class") if isinstance(active, dict) else None
    note(
        f"{name}: windows={windows} workspace={hyprctl('activeworkspace')['id']} focused={focused}"
    )
    machine.screenshot(name)


press("01-super-q-terminal", "meta_l-q", 8)
press("02-super-f-fullscreen", "meta_l-f")
press("03-super-f-restore", "meta_l-f")
press("04-super-tab-launcher", "meta_l-tab", 6)
machine.send_key("esc")
press("05-super-w-close", "meta_l-w")

hold_for_cody()
