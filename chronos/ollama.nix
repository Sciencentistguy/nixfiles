{
  flakePkgs,
  lib,
  pkgs,
  ...
}: let
  # Only build kernels for the RTX 3090
  ollama-cuda = pkgs.ollama-cuda.override {cudaArches = ["sm_86"];};
  ollama = ollama-cuda.overrideAttrs (finalAttrs: prevAttrs: {
    version = "0.40.26";
    src = pkgs.fetchFromGitHub {
      owner = "ollama";
      repo = "ollama";
      tag = "v${finalAttrs.version}";
      hash = "sha256-U00MvCO7sHbWi5V2oaHwRmPgMTBoW35XYhaLeMNduog=";
    };
    vendorHash = "sha256-Le4a+EH3Uf7eUMUeeogfnrx/QxBFbMNTmVb7wcY0xWQ=";
    passthru =
      prevAttrs.passthru
      // {
        # Must match LLAMA_CPP_VERSION in the ollama source
        llamaCppVersion = "b13665";
        llamaCppSrc = pkgs.fetchFromGitHub {
          owner = "ggml-org";
          repo = "llama.cpp";
          tag = finalAttrs.passthru.llamaCppVersion;
          hash = "sha256-Sk2P6lTXqy+fKyFFCrHHA1FAWRqqLQ6npXsgsohopm4=";
        };
      };
  });
in {
  assertions = [
    {
      assertion = lib.versionOlder pkgs.ollama-cuda.version "0.40.25";
      message = "nixpkgs now ships ollama ${pkgs.ollama-cuda.version}; drop the override in chronos/ollama.nix";
    }
  ];

  services.ollama = {
    enable = true;
    package = ollama;
    host = "0.0.0.0";
    environmentVariables = {
      OLLAMA_CONTEXT_LENGTH = "64000";
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
    };
  };

  environment.systemPackages = [flakePkgs.llm-agents.codex];
}
