# gh-stack (github.com/github/gh-stack, MIT): GitHub's `gh stack` extension for stacked
# PRs, plus its gh-stack agent skill. Both come from the same release tag, `version` below.
#
# Where it lands:
#   ~/.local/share/gh/extensions/gh-stack   the extension, installed with `gh extension
#                                           install --pin`, so `gh extension upgrade` skips it
#   ~/.agents/skills/gh-stack               North Code, opencode, Cursor, Codex
#   ~/.claude/skills/gh-stack               Claude Code
#
# Bump: set `version` to the new tag, set `hash` to `nix flake prefetch
# github:github/gh-stack/<tag> --json | jq -r .hash`, then `rebuild`. Activation replaces an
# extension pinned to any other version.
{ config, pkgs, lib, ... }:

let
  version = "v0.3.0";
  src = pkgs.fetchFromGitHub {
    owner = "github";
    repo = "gh-stack";
    rev = version;
    hash = "sha256-dENuxVuz68Y7P8WW5C7pzVbfJRxGMGIKQ2AnWrTacOs=";
  };
  skillTargets = [ ".agents/skills/gh-stack" ".claude/skills/gh-stack" ];
  gh = "${pkgs.gh}/bin/gh";
in
{
  home.file = lib.genAttrs skillTargets (_: { source = "${src}/skills/gh-stack"; });

  # Same reason as pstackCheckClashes in pstack.nix: don't let home-manager back up and
  # replace a personal skill with this name.
  home.activation.ghStackCheckClashes = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    for target in ${lib.escapeShellArgs skillTargets}; do
      path="$HOME/$target"
      if [ -e "$path" ] || [ -L "$path" ]; then
        case "$(readlink "$path" 2>/dev/null)" in
          /nix/store/*) ;;
          *)
            echo "gh-stack: $path already exists and isn't from gh-stack.nix" >&2
            exit 1
            ;;
        esac
      fi
    done
  '';

  home.activation.installGhStack = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    installed="$(${gh} extension list 2>/dev/null | ${pkgs.gawk}/bin/awk -F'\t' '$1 == "gh stack" { print $3 }')"
    if [ "$installed" != "${version}" ]; then
      if [ -e "$HOME/.local/share/gh/extensions/gh-stack" ]; then
        run ${gh} extension remove stack
      fi
      # gh codesigns the downloaded binary with /usr/bin/codesign, which isn't on
      # activation's PATH. Not exported: /usr/bin's BSD readlink would shadow the
      # coreutils one that later home-manager steps need.
      run env PATH="/usr/bin:$PATH" GH_PROMPT_DISABLED=1 ${gh} extension install github/gh-stack --pin ${version}
    fi
  '';
}
