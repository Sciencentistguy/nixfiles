{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  plugins = with pkgs; {
    command-not-found = {
      file = "${nix-index-unwrapped}/etc/profile.d/command-not-found.sh";
    };
    zsh-autosuggestions = {
      file = "${zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh";
    };
    zsh-nvim = {
      file = "${
        inputs.zsh-nvim.packages.${stdenv.hostPlatform.system}.default
      }/share/zsh-nvim/zsh-nvim.plugin.zsh";
      before =
        let
          init = writeText "zsh-nvim-init.lua" ''
            vim.cmd.source("${vimPlugins.vim-surround}/plugin/surround.vim")
          '';
        in
        ''
          ZSH_NVIM_INIT=${init}
          ZSH_NVIM_NORMAL_KEYS=('^R')
        '';
    };

    globalias = {
      file = "${./globalias.zsh}";
      after =
        let
          globalias-filter-values = [
            "cp"
            "df"
            "du"
            "e"
            "feh"
            "ffmpeg"
            "ffplay"
            "ffprobe"
            "less"
            "ls"
            "lsa"
            "lsat"
            "lst"
            "lstg"
            "mkdir"
            "mv"
            "rg"
            "rm"
            "rsync"
            "sudo"
            "vim"
          ];
        in
        ''
          GLOBALIAS_FILTER_VALUES=( ${lib.concatStringsSep " " globalias-filter-values} )
        '';
    };

    zsh-syntax-highlighting = {
      file = "${zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh";
      before =
        let
          zsh_highlight_styles = {
            unknown-token = "fg=#E06C75,bold";
            reserved-word = "fg=#EFC07B";
            suffix-alias = "fg=#98C379,underline";
            global-alias = "fg=#56B6C2";
            precommand = "fg=#98C379,underline";
            autodirectory = "fg=#98C379,underline";
            globbing = "fg=#61AFEF";
            history-expansion = "fg=#61AFEF";
            command-substitution-delimiter = "fg=#C678DD";
            process-substitution-delimiter = "fg=#C678DD";
            back-quoted-argument-delimiter = "fg=#C678DD";
            single-quoted-argument = "fg=#EFC07B";
            double-quoted-argument = "fg=#EFC07B";
            dollar-quoted-argument = "fg=#EFC07B";
            rc-quote = "fg=#56B6C2";
            dollar-double-quoted-argument = "fg=#56B6C2";
            back-double-quoted-argument = "fg=#56B6C2";
            back-dollar-quoted-argument = "fg=#56B6C2";
            redirection = "fg=#EFC07B";
            comment = "fg=#5C6370";
            arg0 = "fg=#98C379";
          };
        in
        ''
          typeset -A ZSH_HIGHLIGHT_STYLES
          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (
              k: v: "ZSH_HIGHLIGHT_STYLES[${lib.escapeShellArg k}]=${lib.escapeShellArg v}"
            ) zsh_highlight_styles
          )}
        '';
    };
  };

  # zsh-syntax-highlighting must be sourced last
  loadOrder = [
    "command-not-found"
    "globalias"
    "zsh-nvim"
    "zsh-autosuggestions"
    "zsh-syntax-highlighting"
  ];

  sourcePlugin =
    name:
    let
      value = plugins.${name};
    in
    ''
      ${value.before or ""}
      source ${value.file}
      ${value.after or ""}
    '';
in
{
  config.home.file.".zsh/plugins.zsh".text = lib.concatStringsSep "\n" (map sourcePlugin loadOrder);
}
