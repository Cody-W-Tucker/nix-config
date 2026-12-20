import re
from pathlib import Path


def compare(label, repo, revision):
    print(f"- [{label}](https://github.com/{repo}/compare/{revision}...HEAD)")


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
