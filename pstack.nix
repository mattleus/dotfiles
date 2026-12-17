# pstack (github.com/cursor/plugins/tree/main/pstack, Lauren Tan, MIT): an Agent Skills
# pack plus subagents. The `pstack` flake input pins it to one commit of cursor/plugins,
# so nothing changes until a deliberate bump.
#
# Where it lands:
#   ~/.agents/skills/<name>        North Code, opencode, Cursor, Codex
#   ~/.claude/skills/<name>        Claude Code (North Code and Cursor read it too)
#   ~/.claude/agents/<agent>.md    comment-sicko and poteto-agent for Claude Code, North
#                                  Code and Cursor, without poteto-agent's Cursor model line
#   opencode.jsonc `agent.<agent>` the same subagents for opencode, whose prompts are
#                                  ~/.local/share/pstack/opencode/<agent>.md
#   ~/.local/share/pstack          the whole pinned pack, so skills' `<pstack>` paths
#                                  (docs/harness/claude-code.md and the like) resolve
#
# pstack's skills call deslop, control-ui and control-cli from cursor-team-kit, in the
# same cursor/plugins commit. Nothing in them is Cursor-specific, so they're linked too.
#
# Upstream ships a harness adapter only for Claude Code. pstack/<harness>.md in this repo
# adds North Code, opencode and pi, copied to docs/harness/; each maps Cursor tool, agent
# and path names and holds the per-role model choices that setup-pstack (excluded) would
# write for Cursor. home/AGENTS.md points each harness at its file. opencode's roles are
# agents in opencode.jsonc (poteto-agent, pstack-opus, pstack-gpt, pstack-kimi), because
# its task tool can't pick a model per spawn. pstack/proof.md, copied alongside, is how
# any harness here records proof videos and attaches them to a PR (scripts/pr-media).
#
# Bump the pin: change the rev in flake.nix's `pstack.url`, run `nix flake update pstack`,
# then `rebuild`. The asserts below fail the build if an excluded or renamed skill
# disappeared upstream. A new upstream skill whose name a personal skill already has fails
# activation at pstackCheckClashes, before anything is linked; exclude or rename it here.
#
# Change what's installed: edit `excluded` or `renamed` below, then `rebuild`.
# home-manager removes links that are no longer declared. A new pstack skill reaches a
# North Code thread from its next message, and the $ menu after North Code restarts.
{ config, pkgs, lib, pstack, ... }:

let
  # Not linked anywhere.
  #   tdd           the mattpocock pack's tdd is the one agents get
  #   setup-pstack  pstack's own model setup; it writes Cursor rule files
  excluded = [ "tdd" "setup-pstack" ];

  # Linked under another name because a personal skill already has the upstream one.
  #   teach  the mattpocock pack's teach keeps the name
  renamed = { teach = "pstack-teach"; };

  # The cursor-team-kit skills pstack's own skills call by name.
  teamKit = [ "deslop" "control-ui" "control-cli" ];

  agents = [ "comment-sicko" "poteto-agent" ];

  upstream = "${pstack}/pstack";
  teamKitDir = "${pstack}/cursor-team-kit/skills";
  upstreamSkills = builtins.attrNames
    (lib.filterAttrs (_: type: type == "directory") (builtins.readDir "${upstream}/skills"));
  linkName = name: renamed.${name} or name;
  linked = map linkName (lib.subtractLists excluded upstreamSkills) ++ teamKit;

  # The upstream folder, plus the team-kit skills beside pstack's so `../<name>` paths
  # resolve, a copy of each renamed skill whose frontmatter name matches its new folder,
  # the North Code adapter, the agents without Cursor's `model:` slug (it would reach the
  # API as-is), and each agent's prompt without frontmatter for opencode.
  tree = pkgs.runCommand "pstack-${pstack.shortRev}" { } ''
    cp -R ${upstream} $out
    chmod -R u+w $out
    ${lib.concatMapStrings (name: ''
      cp -R ${teamKitDir}/${name} $out/skills/${name}
    '') teamKit}
    chmod -R u+w $out/skills
    ${lib.concatStrings (lib.mapAttrsToList (from: to: ''
      cp -R $out/skills/${from} $out/skills/${to}
      sed -i '0,/^name: ${from}$/s//name: ${to}/' $out/skills/${to}/SKILL.md
      grep -q '^name: ${to}$' $out/skills/${to}/SKILL.md
    '') renamed)}
    cp ${./pstack}/*.md $out/docs/harness/
    mkdir $out/opencode
    ${lib.concatMapStrings (agent: ''
      awk 'NR == 1 && /^---$/ { fm = 1; print; next } fm && /^---$/ { fm = 0 } fm && /^(model|is_background):/ { next } { print }' \
        $out/agents/${agent}.md > agent.md
      mv agent.md $out/agents/${agent}.md
      if grep -q '^model:' $out/agents/${agent}.md; then exit 1; fi
      awk 'NR == 1 && /^---$/ { fm = 1; next } fm && /^---$/ { fm = 0; next } !fm' \
        $out/agents/${agent}.md > $out/opencode/${agent}.md
    '') agents}
  '';

  skillFiles = lib.concatMap (name: [
    { name = ".agents/skills/${name}"; value.source = "${tree}/skills/${name}"; }
    { name = ".claude/skills/${name}"; value.source = "${tree}/skills/${name}"; }
  ]) linked;
  agentFiles = map (agent: {
    name = ".claude/agents/${agent}.md";
    value.source = "${tree}/agents/${agent}.md";
  }) agents;
in

assert lib.assertMsg (lib.all (name: lib.elem name upstreamSkills) (excluded ++ lib.attrNames renamed))
  "pstack.nix: an excluded or renamed skill no longer exists upstream";
assert lib.assertMsg (lib.all (name: !(lib.elem name upstreamSkills)) (lib.attrValues renamed ++ teamKit))
  "pstack.nix: a renamed or team-kit skill's name clashes with an upstream pstack skill";
assert lib.assertMsg (lib.all (name: builtins.pathExists "${teamKitDir}/${name}/SKILL.md") teamKit)
  "pstack.nix: a team-kit skill no longer exists in cursor-team-kit";

{
  home.file = lib.listToAttrs (skillFiles ++ agentFiles) // {
    ".local/share/pstack".source = tree;
  };

  # home-manager would move an existing file aside (backupFileExtension) and link over it,
  # silently shadowing a personal skill that shares a pstack name. Stop instead.
  home.activation.pstackCheckClashes = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    for target in ${lib.escapeShellArgs (map (f: f.name) (skillFiles ++ agentFiles))}; do
      path="$HOME/$target"
      if [ -e "$path" ] || [ -L "$path" ]; then
        case "$(readlink "$path" 2>/dev/null)" in
          /nix/store/*) ;;
          *)
            echo "pstack: $path already exists and isn't from pstack; add it to renamed or excluded in pstack.nix" >&2
            exit 1
            ;;
        esac
      fi
    done
  '';
}
