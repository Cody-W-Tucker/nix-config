import json
import os
import re
import urllib.request
from pathlib import Path


def compare(label, repo, revision):
    print(f"- [{label}](https://github.com/{repo}/compare/{revision}...HEAD)")


def fetch_json(url):
    request = urllib.request.Request(url, headers={"User-Agent": "codyos-review-pins"})
    if url.startswith("https://api.github.com/") and os.environ.get("GH_TOKEN"):
        request.add_unredirected_header("Authorization", "Bearer " + os.environ["GH_TOKEN"])
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def latest_langfuse_release(fetch=fetch_json):
    tag = fetch("https://api.github.com/repos/langfuse/langfuse/releases/latest")[
        "tag_name"
    ]
    if not re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+", tag):
        raise ValueError(f"Unexpected Langfuse release: {tag!r}")
    return tag[1:]


def major_upgrade_notice(pinned, latest):
    if pinned.split(".", 1)[0] == latest.split(".", 1)[0]:
        return None
    return (
        f"- **Langfuse major upgrade pending:** pinned {pinned}, latest {latest} "
        "needs a separate major upgrade review; the container digests in this "
        "pull request still pin the old major."
    )


def langfuse_major_notice(fetch=fetch_json):
    try:
        pinned = re.search(
            r'langfuseVersion = "([0-9]+\.[0-9]+\.[0-9]+)";',
            Path("modules/ai/langfuse/langfuse.nix").read_text(),
        )[1]
        notice = major_upgrade_notice(pinned, latest_langfuse_release(fetch))
    except Exception as error:
        return f"- Could not check for a pending Langfuse major upgrade: {error}"
    return notice or ""


def main():
    print("### Manual compatibility review")
    print("Compare pinned code before changing agent instructions or patched plugins.\n")
    skills = Path("modules/ai/harness/skills.nix").read_text()
    for owner, repo, revision in re.findall(
        r'fetch "([\w.-]+)" "([\w.-]+)" "([a-f0-9]{40})"', skills
    ):
        compare(f"{owner}/{repo}", f"{owner}/{repo}", revision)

    plugin = Path("modules/editor/_plugins/99/package.nix").read_text()
    compare("Neovim 99", "ThePrimeagen/99", re.search(r'rev = "([a-f0-9]{40})"', plugin)[1])

    hermes = Path("modules/ai/hermes-agent/plugins.nix").read_text()
    for block in hermes.split(" = buildPlugin {")[1:]:
        block = block.split("rev = ", 1)
        name = re.search(r'name = "([\w-]+)"', block[0])[1]
        revision = re.match(r'"([a-f0-9]{40})"', block[1])[1]
        repo = (
            "zzzubair/hermes-agenda"
            if name == "agenda"
            else "NousResearch/hermes-official-plugins"
        )
        compare(f"Hermes {name}", repo, revision)

    notice = langfuse_major_notice()
    if notice:
        print(notice)
    sdk = Path("modules/ai/langfuse/_sdk.nix").read_text()
    version = re.search(r'version = "([0-9.]+)"', sdk)[1]
    print(
        f"- [Langfuse SDK {version}](https://pypi.org/project/langfuse/#history) (check both Python environments)"
    )
    context = Path("modules/ai/hermes-agent/context.nix").read_text()
    version = re.search(r"@baruchiro/paperless-mcp@([0-9.]+)", context)[1]
    print(
        f"- [Paperless MCP {version}](https://www.npmjs.com/package/@baruchiro/paperless-mcp?activeTab=versions)"
    )


if __name__ == "__main__":
    main()
