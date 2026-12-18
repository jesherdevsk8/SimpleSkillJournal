# Roadmap

Planned work that is not released yet. Each item goes in its own branch and release (see the workflow in [AGENTS.md](AGENTS.md)). When an item ships, move it to [CHANGELOG.md](CHANGELOG.md).

## Next

- **Verification script** (`scripts/check.sh`, dev tooling only, not uploaded to the Workshop). One command that any agent or the maintainer can run before handing a change over:
  - parse every `.lua` file with a Lua 5.1 parser (the game runs Kahlua, which implements Lua 5.1);
  - validate every `.json` file under `Translate/`;
  - check that `EN` and `PTBR` have the same keys in each translation file;
  - check that `version` and `modversion` match in both `mod.info` files.

  Then update the "Testing" section of `AGENTS.md` to use it. Note: this machine has no `luac`, so the script must either work with a commonly installed Lua or say clearly what to install.
