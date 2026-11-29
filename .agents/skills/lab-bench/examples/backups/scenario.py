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
note("booted")

machine.succeed("mkdir -p /run/secrets /var/lib/acme")
machine.succeed("echo lab-password > /run/secrets/restic-nas-password")
machine.succeed("echo hello > /mnt/projects/a.txt")

status, out = machine.execute(
    "systemctl start restic-backups-nas-files.service; "
    "systemctl show restic-backups-nas-files -p Result,ConditionResult"
)
note(f"backup with /mnt/knowledge unmounted: {out.strip()}")

machine.screenshot("01-after-backup")
hold_for_cody()
