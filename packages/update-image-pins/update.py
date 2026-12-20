import re
import subprocess
from pathlib import Path


def output(*args):
    return subprocess.check_output(args, text=True, timeout=90).strip()


def release():
    tag = output(
        "gh", "api", "repos/langfuse/langfuse/releases/latest", "--jq", ".tag_name"
    )
    if not re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+", tag):
        raise ValueError(f"Unexpected Langfuse release: {tag!r}")
    return tag[1:]


def refresh(path, count, version):
    source = path.read_text()
    if path.name == "langfuse.nix":
        (current,) = re.findall(
            r'langfuseVersion = "([0-9]+\.[0-9]+\.[0-9]+)";', source
        )
        old = tuple(map(int, current.split(".")))
        new = tuple(map(int, version.split(".")))
        if new[0] != old[0]:
            print(f"Langfuse {version} needs a separate major upgrade review")
        if new[0] != old[0] or new < old:
            version = current
        source = source.replace(
            f'langfuseVersion = "{current}"', f'langfuseVersion = "{version}"'
        )

    def pin(match):
        image = match[1]
        ref = image.replace("${langfuseVersion}", version)
        digest = output("crane", "digest", ref)
        if not re.fullmatch(r"sha256:[a-f0-9]{64}", digest):
            raise ValueError(f"Invalid registry digest for {ref}")
        print(f"{ref} -> {digest}")
        return f'image = "{image}@{digest}";'

    result, found = re.subn(
        r'image = "([^"@\s]+)(?:@sha256:[a-f0-9]{64})?";', pin, source
    )
    if found != count:
        raise ValueError(f"Expected {count} images in {path}, found {found}")
    return result


if __name__ == "__main__":
    version = release()
    files = {
        Path("modules/ai/langfuse/langfuse.nix"): 6,
        Path("modules/documents/paperless-gpt.nix"): 1,
        Path("modules/web/excalidraw.nix"): 1,
    }
    updates = {path: refresh(path, count, version) for path, count in files.items()}
    for path, content in updates.items():
        path.write_text(content)
