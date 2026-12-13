{
  config,
  pkgs,
  home-manager,
  isDarwin,
  ...
}: {
  programs.git = {
    enable = true;
    ignores = [
      "tags"
      ".vim/"
      ".ccls*/"
      ".clangd"
      ".DS_Store"
      ".claude/"
    ];
    signing = {
      format = "openpgp";
      key = "30BBFF3FAB0BBB3E0435F83C8E8FF66E2AE8D970";
      signByDefault = true;
    };
    settings = {
      user = {
        email = "jamie@quigley.xyz";
        name = "Jamie Quigley";
      };
      init.defaultBranch = "master";
      pull.ff = "only";
      url."https://github.com/".insteadOf = "git://github.com/";
      push.autoSetupRemote = true;
      protocol.file.allow = "always";
      core.hooksPath = "${config.xdg.configHome}/git/hooks";
    };
  };

  xdg.configFile."git/hooks/pre-push" = {
    executable = true;
    text = ''
      #!/bin/sh
      # Block pushes containing agent co-signatures in commit messages.
      zero=0000000000000000000000000000000000000000
      agents='claude|anthropic|copilot|codex|openai|chatgpt|gemini|cursor|aider|devin|amp|opencode|pi-coding'
      pattern="^co-authored-by:.*($agents)|generated (with|by).*($agents)|noreply@anthropic\.com"
      status=0

      while read -r _ local_sha _ remote_sha; do
        [ "$local_sha" = "$zero" ] && continue
        if [ "$remote_sha" = "$zero" ]; then
          range="$local_sha --not --remotes=$1"
        else
          range="$remote_sha..$local_sha"
        fi
        # shellcheck disable=SC2086
        for commit in $(git rev-list $range); do
          if git log -1 --format=%B "$commit" | grep -Eiq "$pattern"; then
            echo "pre-push: agent co-signature in $(git log -1 --format='%h %s' "$commit")" >&2
            status=1
          fi
        done
      done

      [ "$status" -ne 0 ] && echo "pre-push: push blocked (reword the commits or use --no-verify)" >&2

      exit "$status"
    '';
  };

  programs.difftastic = {
    enable = true;
  };

  programs.gh = {
    enable = true;
    settings.git_protocol = "ssh";
  };
}
