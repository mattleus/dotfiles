{ config, pkgs, lib, user, whip, ... }:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
in

{
  imports = [ ./pstack.nix ./gh-stack.nix ];

  home.username = user;
  home.homeDirectory = "/Users/${user}";
  home.stateVersion = "24.11";
  home.packages = with pkgs; [
    # cli i use constantly
    ripgrep   # fast search
    fd        # fast find
    fzf       # fuzzy finder
    jq        # json on the command line
    gh        # github cli
    lazygit
    mc        # midnight commander
    neovim
    # LSP servers for nvim (configured in home/.config/nvim/lua/plugins/lsp.lua).
    # Installed via nix, not mason, so the machine stays reproducible.
    pyright                       # python
    typescript-language-server    # typescript / javascript / react
    vscode-langservers-extracted  # json
    yaml-language-server          # yaml
    lua-language-server           # lua (this very config)
    # gcloud CLI plus the GKE kubeconfig auth binary plugin (used by kubectl on
    # GKE clusters), attached via gcloud's withExtraComponents.
    (google-cloud-sdk.withExtraComponents [
      google-cloud-sdk.components.gke-gcloud-auth-plugin
    ])
    kubectl    # kubernetes CLI; authenticates to GKE through gke-gcloud-auth-plugin above
    # agents driving and recording CLIs as proof (pstack's control-cli, and
    # pstack/proof.md): tmux to drive a TUI, vhs to render a scripted terminal
    # session to mp4/gif, ffmpeg to convert and trim any recording
    tmux
    vhs
    ffmpeg
    nodejs    # general JS/TS dev use
    # copresent (cohere-ai/copresent) requires pnpm 10 workspaces. Kept on the
    # nixpkgs pnpm_10 track; per-repo packageManager pins are NOT honored
    # (corepack isn't enabled), this is the one pnpm on the machine.
    pnpm_10
    go        # Go
    # containers: docker is CLI-only here; colima runs the actual daemon in a
    # lightweight VM (macOS Virtualization.framework). After a first install,
    # the VM needs one manual kick: `colima start` (downloads a VM image).
    colima
    docker
    docker-compose
    # the font everything renders in
    nerd-fonts.hack
    pkgs.rectangle
  ] ++ [
    # whipair (github.com/kosumic/whip): QR pairing helper that authorizes the
    # Whip phone app's SSH key onto this Mac, so the phone can reach herdr.
    whip.packages.${pkgs.stdenv.hostPlatform.system}.whipair
  ];
  fonts.fontconfig.enable = true;
  home.sessionVariables.EDITOR = "nvim";
  # so tools installed by the activation scripts below (no-mistakes) resolve on PATH
  # opencode also lands here: the installOpenCode activation block installs it to
  # ~/.opencode/bin so opencode can update itself in-app (a Nix store install is read-only).
  home.sessionPath = [
    "${config.home.homeDirectory}/.local/bin"
    "${config.home.homeDirectory}/.opencode/bin"
  ];

  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;      # ghost text from history
    syntaxHighlighting.enable = true;  # commands turn green when valid
    initContent = ''
      bindkey '^f' autosuggest-accept
      # Automatically include hidden files in tab completion and wildcards (*)
      setopt globdots

      # Mirrors the directory-to-identity mapping in programs.git.includes below:
      # switch the active `gh` account to match whichever account's directory tree we're in.
      _gh_auth_autoswitch() {
        local user=""
        case "$PWD" in
          "$HOME"/repos/github/mattleus(|/*))    user="mattleus" ;;
          "$HOME"/repos/public(|/*))             user="mattleus" ;;
          "$HOME"/repos/github/reliant-ai(|/*))  user="matt-reliant" ;;
          "$HOME"/repos/github/cohere-ai(|/*))   user="mattleus-cohere" ;;
        esac
        [[ -n "$user" ]] && gh auth switch -u "$user" -h github.com &>/dev/null
      }
      chpwd_functions+=(_gh_auth_autoswitch)

      # Machine-local environment variables (API keys, tokens, etc) - never committed,
      # see home/env.local in .gitignore. Add new ones there as future needs come up.
      [ -f "${dotfiles}/home/env.local" ] && source "${dotfiles}/home/env.local"

      # Create a new branch and immediately publish it to origin with upstream set.
      branch() { git checkout -b "$1" && git push -u origin HEAD; }
    '';
    shellAliases = {
      ".." = "cd ..";
      add = "git add .";
      push = "git push";
      pull = "git pull";
      gs = "git status";
      m = "git switch main";
      gc = "git commit -m";
      cc = "claude --dangerously-skip-permissions";
      co = "codex --full-auto";
      ls = "ls -A";
      hss = "herdr session stop default";
      cdd = "cd ~/.dotfiles";
      docc = "docker-compose";
    };
  };

  # Multiple GitHub accounts, routed by which folder a repo lives in.
  # Each account gets its own SSH key + host alias (programs.ssh below);
  # these includes route the plain git@github.com: remote to the right key
  # (via insteadOf to the alias, or sshCommand for cohere-ai) and set the
  # matching commit identity, so remotes never need editing.
  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      user.name = "Matt Leus";
      user.email = "matthew.leus@cohere.com";
      pull.rebase = false;
      alias.pushup = "!f() { git checkout -b \"$1\" && git push -u origin HEAD; }; f";
    };
    includes = [
      {
        condition = "gitdir:~/repos/github/reliant-ai/";
        contents = {
          user.email = "matt@reliant.ai";
          url."git@github-reliant:".insteadOf = "git@github.com:";
        };
      }
      {
        condition = "gitdir:~/repos/github/cohere-ai/";
        contents = {
          user.email = "matthew.leus@cohere.com";
          # sshCommand instead of an insteadOf rewrite, so the resolved remote stays
          # github.com and North Code recognises cohere-ai repos as GitHub.
          core.sshCommand = "ssh -i ~/.ssh/cohere-github -o IdentitiesOnly=yes";
        };
      }
      {
        condition = "gitdir:~/repos/github/mattleus/";
        contents = {
          user.email = "matthew.leus@gmail.com";
          url."git@github-personal:".insteadOf = "git@github.com:";
        };
      }
      {
        condition = "gitdir:~/repos/public/";
        contents = {
          user.email = "matthew.leus@gmail.com";
          url."git@github-personal:".insteadOf = "git@github.com:";
        };
      }
    ];
  };

  programs.ssh = {
    enable = true;
    # home-manager's old default ssh_config values, restated explicitly so
    # disabling enableDefaultConfig (below) changes nothing about behavior.
    enableDefaultConfig = false;
    settings = {
      "*" = {
        ForwardAgent = false;
        AddKeysToAgent = "no";
        Compression = false;
        ServerAliveInterval = 0;
        ServerAliveCountMax = 3;
        HashKnownHosts = false;
        UserKnownHostsFile = "~/.ssh/known_hosts";
        ControlMaster = "no";
        ControlPath = "~/.ssh/master-%r@%n:%p";
        ControlPersist = "no";
      };
      "github-reliant" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/reliant-github";
        IdentitiesOnly = true;
      };
      "github-cohere" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/cohere-github";
        IdentitiesOnly = true;
      };
      "github-personal" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/personal-github";
        IdentitiesOnly = true;
      };
      "oracle2" = {
        HostName = "64.181.219.59";
        Port = 22;
        User = "matt";
        IdentityFile = "~/.ssh/matt-reliant-oracle";
      };
    };
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$cmd_duration$line_break$character";
      character = {
        success_symbol = "[❯](purple)";
        error_symbol = "[❯](red)";
      };
      cmd_duration.format = "[$duration]($style) ";
    };
  };

  # Expose compose as the modern `docker compose` subcommand (plugin lookup path),
  # not just the standalone `docker-compose` binary that `home.packages` puts on PATH.
  home.file.".docker/cli-plugins/docker-compose".source =
    "${pkgs.docker-compose}/bin/docker-compose";

  # Edit-in-place: the real file stays in my repo, ~/.config just points at it.
  home.file.".config/wezterm".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/wezterm";
  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/nvim";
  home.file.".config/herdr".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/herdr";
  home.file.".config/opencode".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/opencode";
  home.file.".claude/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.claude/settings.json";
  home.file.".claude/statusline-command.sh".source=
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.claude/statusline-command.sh";

  # Personal dev-station scripts live in scripts/ at the repo root and are linked
  # onto PATH via ~/.local/bin (already on home.sessionPath above). Out-of-store
  # symlinks mean editing a script in the repo is instantly live, no rebuild
  # needed - same edit-in-place pattern as the .config/* links above. Add a new
  # script by dropping it in scripts/ (chmod +x) and adding one line here.
  home.file.".local/bin/openalex".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/scripts/openalex";
  home.file.".local/bin/gh-preview".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/scripts/gh-preview";
  home.file.".local/bin/pr-media".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/scripts/pr-media";
  home.file.".local/bin/ontology_pltf_token".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/scripts/ontology_pltf_token.sh";
  # Run the darwin-rebuild wrapper from anywhere as `rebuild`. The script follows its
  # own symlink chain back to the repo before deriving the flake dir, so invoking it
  # through this symlink still points ~/.dotfiles at the repo correctly.
  home.file.".local/bin/rebuild".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/rebuild.sh";


  # Keep Pi's credential and runtime state local by linking only authored files and directories.
  home.file.".pi/agent/themes".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.pi/agent/themes";
  home.file.".pi/agent/extensions".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.pi/agent/extensions";
  home.file.".pi/agent/models.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.pi/agent/models.json";
  home.file.".pi/agent/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.pi/agent/settings.json";
  home.file.".pi/agent/mcp.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.pi/agent/mcp.json";

  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".codex/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".pi/agent/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";

  # no-mistakes review workers use the proven v1 OpenCode behavior. Keep this
  # separate from the host's interactive v2 binary and its v2 configuration:
  # v2.0.16 can leave an unattended review prompt unsubmitted, while v1.18.31
  # submits correctly. npm verifies the package and its platform dependency
  # integrity from the registry metadata; the exact version is still pinned.
  home.activation.installValidationOpenCode = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    validationOpenCodeRoot="$HOME/.local/share/no-mistakes/opencode-v1.18.31"
    validationOpenCode="$validationOpenCodeRoot/bin/opencode"
    if [ ! -x "$validationOpenCode" ] || ! "$validationOpenCode" --version 2>/dev/null | grep -q "1.18.31"; then
      run mkdir -p "$validationOpenCodeRoot"
      run env PATH="/opt/homebrew/bin:/usr/local/bin:$PATH" npm install -g --prefix "$validationOpenCodeRoot" --allow-scripts=opencode-ai opencode-ai@1.18.31
    fi
  '';

  # acp-cli (github.com/cohere-ai/acp-cli) points Pi, Codex, Zed and OpenCode at
  # the Agent Control Plane gateway without hand-pasted config blocks. Release
  # assets live on the private repo, so - like the Homebrew cask's
  # GitHubCliDownloadStrategy - the download goes through the gh CLI login,
  # pinned to an exact version and checksum-verified. The binary lands versioned
  # under ~/.local/share/acp-cli and a link at ~/.local/bin/acp-cli (on
  # home.sessionPath) tracks it. Bump the version here, rebuild, and the
  # activation installs the new one. The binary is not notarized, so clear the
  # quarantine xattr in case a downloader ever tags it. This block only installs
  # the CLI; `acp-cli setup` rewrites each tool's config, so it stays manual.
  home.activation.installAcpCli = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    acpCliVersion="0.1.5"
    acpCliRoot="$HOME/.local/share/acp-cli/$acpCliVersion"
    acpCliBin="$acpCliRoot/bin/acp-cli"
    if [ ! -x "$acpCliBin" ] || ! "$acpCliBin" version 2>&1 | grep -q "$acpCliVersion"; then
      acpCliGh="$HOME/.nix-profile/bin/gh"
      [ -x "$acpCliGh" ] || acpCliGh="$(command -v gh)"
      acpCliToken="$(env -u GH_TOKEN "$acpCliGh" auth token -h github.com -u mattleus-cohere)"
      acpCliArch="$(uname -m)"
      [ "$acpCliArch" = "x86_64" ] && acpCliArch="amd64"
      acpCliAsset="acp-cli_"$acpCliVersion"_darwin_"$acpCliArch".tar.gz"
      acpCliSums="acp-cli_"$acpCliVersion"_checksums.txt"
      acpCliTmp="$(mktemp -d)"
      trap 'rm -rf "$acpCliTmp"' EXIT
      run env GH_TOKEN="$acpCliToken" "$acpCliGh" release download v$acpCliVersion \
        --repo cohere-ai/acp-cli --pattern "$acpCliAsset" --pattern "$acpCliSums" \
        --dir "$acpCliTmp" --clobber
      grep _darwin_"$acpCliArch". "$acpCliTmp/$acpCliSums" > "$acpCliTmp/want.txt"
      (cd "$acpCliTmp" && run shasum -a 256 -c want.txt)
      run tar -xzf "$acpCliTmp/$acpCliAsset" -C "$acpCliTmp"
      run mkdir -p "$acpCliRoot/bin"
      run install -m 0755 "$acpCliTmp/acp-cli" "$acpCliBin"
      run /usr/bin/xattr -d com.apple.quarantine "$acpCliBin" 2>/dev/null || true
      rm -rf "$acpCliTmp"
      trap - EXIT
    fi
    run ln -sfn "$acpCliBin" "$HOME/.local/bin/acp-cli"
  '';

  # no-mistakes reads this machine-local config from ~/.no-mistakes. The
  # default/fix pipeline roles stay on Pi. Review and review-fix agents moved
  # to Pi because gate agents run in target checkouts, and a checkout carrying
  # fleet-captain project instructions (AGENTS.md/CLAUDE.md, e.g. firstmate
  # itself) needs a reviewer with a verified neutralization knob - opencode has
  # none, so no-mistakes refused it there. The pinned v1 opencode worker above
  # stays installed and referenced in agent_path_override in case a review role
  # needs it again. The agent_config.pi pin keeps every pi gate invocation off
  # this pi install's global default; the pipeline's step and fix agents now
  # default to cohere-acp/oss/glm-5-3-flash. The gateway flipped the kimi id
  # back: kimi-k3-1-pro-b200-pd-1p1d is no longer served, and the supported id
  # is again cohere-acp/oss/kimi-k3-b200-pd-1p1d (the pi launch cycle in
  # settings.json follows this).
  # cohere-acp/oss/kimi-k3-b200-pd-1p1d and cohere-acp/claude-opus-5-5
  # are the established hops when a glm-5-3-flash default stalls. Review stays
  # on the same pi harness on glm-5-3-flash: review_agents accepts model/effort
  # per role, and a nonempty role value overrides agent_config for that role
  # only, so the reviewer runs cohere-acp/oss/glm-5-3-flash (the newest GLM
  # revision in the same confirmed cohere-acp model list, preferred over the
  # oss-model-vault-v2 and gateway copies of glm-5-3-flash), effort high.
  home.file.".no-mistakes/config.yaml".text = ''
    agent: pi
    agent_path_override:
      opencode: ${config.home.homeDirectory}/.local/share/no-mistakes/opencode-v1.18.31/bin/opencode
    agent_config:
      pi:
        model: cohere-acp/oss/glm-5-3-flash
        effort: high
    review_agents:
      reviewer:
        agent: pi
        model: cohere-acp/oss/glm-5-3-flash
        effort: high
      fixer:
        agent: pi

    # Timeout increase (2026-10-28): 6+ tasks hit 30m test timeouts on active work.
    # Agents show pi-web-access peerDependencies warning, likely eating budget.
    # Raised 60m -> 3h (2026-11-11): a 9-scenario live validation round died at the
    # 1h cut twice in a row (test agent killed exit 143); a with-suite this size
    # honestly needs more wall-clock (duration string required).
    # NOTE: auto_fix.review and auto_fix.rebase are COUNT limits for auto-fixing
    # findings without human review, NOT timeouts. Default 0 (disabled) is correct.
    test_agent_timeout: 3h
    # Same provider slowness was killing other step agents at the generic default
    # (dom-216 document step died at 30m on 2026-10-28 while concluding no doc
    # changes were needed).
    agent_timeout: 60m
    # Review fix rounds have their own cap (dom-243 and dom-180 fix rounds died at
    # exactly 30m on 2026-10-28 even with agent_timeout at 60m): review_agent_timeout
    # is a separate key with a baked-in 30m default. Raised same day; ported from the
    # live ~/.no-mistakes/config.yaml where it had been set by hand and never landed.
    # Raised 60m -> 3h (2026-11-11): three validation runs each had the review agent
    # killed at exactly the 60m cut (exit 143) while still actively reviewing.
    review_agent_timeout: 3h

    # cohere-ai/infra is a terraform monorepo: validating a change means the
    # config formats and validates and the implied resource diff matches the
    # PR's intent. The repo does not use .tftest.hcl files, so the Test step
    # must never run mocked `terraform test` suites or edit test files there;
    # reviews of the real plan happen in the repo's own CI. Keyed by the gate's
    # registered remote (ssh-alias host `github-cohere`, so path case and the
    # trailing .git are significant per the repository_overrides docs).
    repository_overrides:
      git@github-cohere:cohere-ai/infra.git:
        document:
          instructions: |
            Keep this pass short for this repository: check only comments and
            READMEs that directly describe the changed resources; do not search
            the whole repo. Run `terraform fmt -check` on the changed .tf files.
            Do not run `terraform init` or `terraform validate` here (the Test
            step owns those). tflint is not installed on this machine: report
            it once as unavailable and move on.
        review:
          path_instructions:
            - path: "**/*.tftest.hcl"
              instructions: |
                This repository does not accept .tftest.hcl files. Flag any
                added or modified .tftest.hcl file as a finding.
        test:
          instructions: |
            Validation for this repository is exactly: run `terraform fmt
            -check` and `terraform init -backend=false && terraform validate`
            for each changed terraform project (in a scratch copy outside the
            worktree when init would write into it), then read the PR diff and
            check that its intended change matches the resource diff it implies
            - where the real CI terraform plan is already posted on the PR,
            compare against that - and report any mismatch. Do NOT run
            `terraform test`; do not create, edit, or delete any .tftest.hcl
            file anywhere; do not build mocked-provider harnesses or sandbox
            test rigs. Live-product scenarios are not applicable: real
            plan/apply runs only in the repository's own CI.
  '';

  # opencode: deliberately NOT a nixpkgs package or Homebrew formula (it has both) so that its
  # in-app self-update works - opencode prompts when a new version exists and re-runs its own
  # installer, which needs a user-writable binary. Deliberately pinned to the v1 track: the v1
  # installer (https://opencode.ai/install, no /v2 prefix) fetches the pinned release binary from
  # GitHub releases into ~/.opencode/bin with --no-modify-path (home.sessionPath above adds it
  # to PATH declaratively, so the installer never touches shell config files). Guarded on the
  # binary already existing AND already being v1 (v2 self-updates only within the v2 track,
  # hence the version check); from then on opencode owns its own updates (within the v1 track)
  # and rebuilds are no-ops apart from that check.
  home.activation.installOpenCode = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -x "$HOME/.opencode/bin/opencode" ] || ! "$HOME/.opencode/bin/opencode" --version 2>/dev/null | grep -Eq '(^| )v?1\.'; then
      run mkdir -p "$HOME/.opencode/bin"
      run bash -c "curl -fsSL https://opencode.ai/install | bash -s -- --version 1.18.34 --no-modify-path"
    fi
  '';

  # firstmate toolchain: none of these have a Homebrew formula or nixpkgs package, so they're
  # installed declaratively via home.activation instead of by hand. Each block guards on the
  # tool already being present, so re-running `darwin-rebuild switch` is a no-op once installed.
  #
  # `darwin-rebuild switch` runs these under sudo's locked-down PATH (macOS secure_path), which
  # has neither Homebrew's nor Nix's bin dirs on it. Every guard and command below therefore
  # uses an absolute path instead of relying on PATH lookup - a bare `npm` or `command -v gh-axi`
  # here silently can't find anything and either no-ops or errors out with "command not found".
  home.activation.installNoMistakes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # The installer always fetches the latest release, so a fresh install lands current;
    # but a host that installed back when the fleet ran v1.72.0 never moves on its own
    # (updates are a manual `no-mistakes update`), so also reinstall over that old binary.
    if [ ! -x "$HOME/.local/bin/no-mistakes" ] || "$HOME/.local/bin/no-mistakes" --version 2>/dev/null | grep -q "v1.72.0"; then
      run mkdir -p "$HOME/.local/bin"
      # Prefixing PATH= onto just the pipeline's first stage only sets it for that command;
      # `sh` on the far side of the pipe would still see the unmodified ambient PATH and pick
      # the sudo-only /usr/local/bin fallback (which would hang this non-interactive
      # activation). Exporting on the wrapping bash -c instead makes both curl and sh inherit
      # the same modified PATH, so the installer's own "am I on PATH" check sees
      # $HOME/.local/bin and symlinks there.
      run env PATH="$HOME/.local/bin:$PATH" bash -c "curl -fsSL https://raw.githubusercontent.com/kunchenguid/no-mistakes/main/docs/install.sh | sh"
    fi
  '';

  home.activation.cloneFirstmate = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    firstmateDir="${config.home.homeDirectory}/firstmate"
    if [ ! -d "$firstmateDir" ]; then
      run /usr/bin/git clone https://github.com/kunchenguid/firstmate "$firstmateDir"
    fi
  '';

  # gh-axi, chrome-devtools-axi, and lavish-axi each need one-time hook setup after their
  # first install. Installed via Homebrew's npm (its bundled npmrc points `prefix` at
  # /opt/homebrew, which is user-writable; Nix's own npm defaults `prefix` into the read-only
  # Nix store and can't do global installs at all).
  #
  # npm itself, and every CLI it installs here, keeps a generic `#!/usr/bin/env node` shebang
  # (Homebrew only rewrites shebangs for its own formulae, not for `npm install -g` output).
  # `env` resolves `node` via PATH, and sudo's secure_path has no /opt/homebrew/bin on it, so
  # PATH is fixed up once for this whole activation block rather than per call.
  home.activation.installAxiTools = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export PATH="/opt/homebrew/bin:$PATH"
    npm=/opt/homebrew/bin/npm
    if [ ! -x /opt/homebrew/bin/gh-axi ]; then
      run "$npm" install -g gh-axi
      run /opt/homebrew/bin/gh-axi setup hooks
    fi
    if [ ! -x /opt/homebrew/bin/chrome-devtools-axi ]; then
      run "$npm" install -g chrome-devtools-axi
      run /opt/homebrew/bin/chrome-devtools-axi setup hooks
    fi
    if [ ! -x /opt/homebrew/bin/lavish-axi ]; then
      run "$npm" install -g lavish-axi
      run /opt/homebrew/bin/lavish-axi setup hooks
    fi
    if [ ! -x /opt/homebrew/bin/tasks-axi ] || ! /opt/homebrew/bin/tasks-axi --version 2>/dev/null | grep -q "0.2.6"; then
      run "$npm" install -g tasks-axi@0.2.6
    fi
    if [ ! -x /opt/homebrew/bin/quota-axi ]; then
      run "$npm" install -g quota-axi
    fi
  '';

  # Playwright for agents that drive and record a browser or Electron app outside North
  # Code's preview tools (opencode, pi, CDP-attached apps): pinned like tasks-axi, with
  # its Chromium downloaded here so the first proof recording doesn't stall on it. Bump
  # the version in both places; `playwright install` fetches the build that version needs.
  home.activation.installPlaywright = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export PATH="/opt/homebrew/bin:$PATH"
    if [ ! -x /opt/homebrew/bin/playwright ] || ! /opt/homebrew/bin/playwright --version 2>/dev/null | grep -q "1.65.1"; then
      run /opt/homebrew/bin/npm install -g playwright@1.65.1
      run /opt/homebrew/bin/playwright install chromium
    fi
  '';

  # Pi coding agent CLI: it HAS a nixpkgs package and a Homebrew formula, but like opencode
  # it self-updates in place (`pi update self`), which can't replace a binary in the
  # read-only Nix store (and must not fight Homebrew over Cellar files) - so same pattern
  # as the axi tools above: Homebrew's npm with its user-writable /opt/homebrew prefix,
  # guarded on the binary already existing so rebuilds are no-ops.
  home.activation.installPi = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -x /opt/homebrew/bin/pi ]; then
      export PATH="/opt/homebrew/bin:$PATH"
      run /opt/homebrew/bin/npm install -g @earendil-works/pi-coding-agent
    fi
  '';

  # mattpocock/skills (grill-me, tdd, code-review, et al): no Homebrew formula or nixpkgs
  # package, so same home.activation pattern as the blocks above. The skills CLI puts a
  # canonical copy in ~/.agents/skills (codex's user scope and opencode's universal path
  # both read it) and symlinks into ~/.claude/skills and ~/.pi/agent/skills, covering all
  # four agents. Guarded on the canonical copy so rebuilds are no-ops once installed.
  home.activation.installMattPocockSkills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export PATH="/opt/homebrew/bin:$PATH"
    if [ ! -d "$HOME/.agents/skills/grill-me" ]; then
      # Whole pack via --skill '*': the orchestrator skills shim to primitive ones at
      # runtime ("call the skill tool with grilling", etc), and curating a subset leaves
      # those shims dead-ending - '*' keeps the dependency closure complete by construction.
      run env DISABLE_TELEMETRY=1 /opt/homebrew/bin/npx --yes skills@latest add mattpocock/skills \
        --skill '*' \
        --global --agent claude-code --agent codex --agent opencode --agent pi --yes
    fi
  '';

  # The interactive-explainer skill lives with its source repo rather than in the
  # mattpocock skill pack. Clone it into the standard repo layout when a machine
  # does not have it yet, then expose the skill through OpenCode's universal path.
  home.activation.installInteractiveExplainerSkill = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    explainersDir="$HOME/repos/github/cohere-ai/abusque-explainers"
    skillLink="$HOME/.agents/skills/interactive-explainer"

    if [ ! -e "$explainersDir" ]; then
      run mkdir -p "$(dirname "$explainersDir")"
      run /usr/bin/git clone git@github.com:cohere-ai/abusque-explainers.git "$explainersDir"
    elif [ ! -d "$explainersDir/skill" ]; then
      echo "Expected interactive-explainer skill at $explainersDir/skill" >&2
      exit 1
    fi

    if [ -e "$skillLink" ] && [ ! -L "$skillLink" ]; then
      echo "Refusing to replace non-symlink $skillLink" >&2
      exit 1
    fi
    run mkdir -p "$HOME/.agents/skills"
    run ln -sfn "$explainersDir/skill" "$skillLink"
  '';

  # Keep Markdown files associated with QuickMD through Launch Services. duti is a small
  # Homebrew utility because nix-darwin/home-manager do not expose a declarative file-association
  # option. The cask activation registers the app before this Home Manager activation runs.
  home.activation.setQuickMDDefault = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run /opt/homebrew/bin/duti -s pl.falami.studio.QuickMD md all
  '';
}
