{
  config,
  flakePkgs,
  lib,
  pkgs,
  ...
}:
let
  gitSigningEnv = {
    "GIT_CONFIG_COUNT" = "1";
    "GIT_CONFIG_KEY_0" = "user.signingkey";
    "GIT_CONFIG_VALUE_0" = "688D322814AF66F4707E7D3A61DED248F873842E";
  };

  codexHooksFile = "${config.home.homeDirectory}/.codex/hooks.json";

  wrapWithGitSigning =
    pkg: bin:
    pkgs.symlinkJoin {
      inherit (pkg) name version meta;
      paths = [ pkg ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/${bin} \
          ${lib.concatStringsSep " " (
            lib.mapAttrsToList (name: value: "--set ${name} ${lib.escapeShellArg value}") gitSigningEnv
          )}
      '';
    };
in
{
  home.file."${config.programs.claude-code.configDir}/keybindings.json".text = builtins.toJSON {
    "$schema" = "https://www.schemastore.org/claude-code-keybindings.json";
    "$docs" = "https://code.claude.com/docs/en/keybindings";
    bindings = [
      {
        context = "Chat";
        bindings.escape = null;
      }
    ];
  };

  programs.claude-code = {
    enable = true;
    package = pkgs.callPackage ./claude-wrapper.nix { inherit (flakePkgs.llm-agents) claude-code; };
    context = ./CLAUDE.md;
    mutableSettings = true;
    settings = {
      remoteControlAtStartup = true;
      showThinkingSummaries = true;
      theme = "auto";
      env = gitSigningEnv;
    };
  };

  programs.pi-coding-agent = {
    enable = true;
    package = wrapWithGitSigning flakePkgs.llm-agents.pi "pi";
    extraPackages = import ./runtime-tools.nix pkgs;
    context = ./CLAUDE.md;
  };

  # Enabled per host, alongside a model provider
  programs.codex = {
    package = flakePkgs.llm-agents.codex;
    context = ./CLAUDE.md;
    mutableSettings = true; # Codex saves folder trust in config.toml
    settings = {
      shell_environment_policy.set = gitSigningEnv;
      mcp_servers.atuin = {
        command = "atuin";
        args = [ "mcp" ];
      };
      # Pre-trusts the hooks below. If they change, get the new hashes from
      # `hooks/list` in `codex app-server`
      hooks.state = {
        "${codexHooksFile}:pre_tool_use:0:0".trusted_hash =
          "sha256:fc87dbee1cb8a9be4f78ba094c4fa8d5e2fd38cb800854e3717f9b6a52fe2a47";
        "${codexHooksFile}:post_tool_use:0:0".trusted_hash =
          "sha256:ac371f260e4b23ba1d1b7a4ad68a44a323a8470b61f38471a47aceac1b7a5a7c";
      };
    };
    hooks = lib.genAttrs [ "PreToolUse" "PostToolUse" ] (_: [
      {
        matcher = "^Bash$";
        hooks = [
          {
            type = "command";
            command = "atuin hook codex";
          }
        ];
      }
    ]);
  };

  programs.antigravity-cli = {
    enable = true;
    package = wrapWithGitSigning flakePkgs.llm-agents.antigravity-cli "agy";
  };
}
