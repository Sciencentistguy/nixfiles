{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.services.llama-cpp) settings;

  # Only build kernels for the RTX 3090
  cudaPackages = pkgs.cudaPackages.overrideScope (
    _: prev: {
      flags = prev.flags // {
        cmakeCudaArchitecturesString = "86";
      };
    }
  );
  # nixpkgs' 1.1.1 predates Muse Glimmer 1.5 support (b13489)
  llama-cpp =
    (pkgs.llama-cpp.override {
      cudaSupport = true;
      inherit cudaPackages;
    }).overrideAttrs
      {
        version = "1.2.0-b13723";
        src = pkgs.fetchFromGitHub {
          owner = "ggml-org";
          repo = "llama.cpp";
          tag = "b13723";
          hash = "sha256-PjM1b098xAUUytLai1esZr/CNAMSfXfZEHOZk3+cN1M=";
        };
        npmDepsHash = "sha256-DTRhawes52okfj8z8F5fhrU7KeAOUoxyAcb1xaaRyiw=";
      };

  fetchHuggingFace =
    repo: rev: name: hash:
    pkgs.fetchurl {
      url = "https://huggingface.co/${repo}/resolve/${rev}/${name}";
      inherit name hash;
    };
  fetchMuseGlimmer = fetchHuggingFace "meta-models/Muse-Glimmer-1.5-30B-GGUF" "916bf4e6737f6e99751310a7d4c569f21da516aa";
  fetchMuseGlimmerUncensored = fetchHuggingFace "aimlapi/Muse-Glimmer-1.5-30B-Uncensored-Abliterated" "32cf733540d37ad32d046345303b7131437783b9";

  models = {
    "muse-glimmer-1.5" = {
      name = "Muse Glimmer 1.5 (local)";
      model = fetchMuseGlimmer "Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf" "sha256:ded20b3bb3e98b9872a53e6e4c59b4b2e4c77d793c9559ac5c534d415addeb91";
    };
    "muse-glimmer-1.5-uncensored" = {
      name = "Muse Glimmer 1.5 Uncensored (local)";
      # The largest quant that is no bigger than the stock model, which barely fits
      model = fetchMuseGlimmerUncensored "Muse-Glimmer-1.5-30B-Uncensored-IQ4_XS.gguf" "sha256:858bb9a45458b1e81eb45352596f79bca67a1d6d27cd64717c951260ee70365d";
    };
  };

  commonPreset = {
    # Only the language model is abliterated, so the stock vision encoder and
    # drafter work for both
    mmproj = fetchMuseGlimmer "mmproj-Muse-Glimmer-1.5-30B-INT4.gguf" "sha256:7b7ccaf0d05732d42c6c41add16616086cffdf426c7c55b9460db82429da2827";
    spec-draft-model = fetchMuseGlimmer "dflash-Muse-Glimmer-1.5-30B-INT4-Q4_K.gguf" "sha256:f60ab6dee1087d830cea161e8b9aa0190fe4e1dd857a78caa892aa2664f461d2";

    # Fail rather than silently spilling layers to the CPU
    fit = "off";
    gpu-layers = "all";
    spec-draft-ngl = "all";
    flash-attn = "on";

    # The desktop needs ~3 GiB of VRAM. A q8_0 cache and running the vision
    # encoder on the CPU are what make 256k fit alongside it
    ctx-size = 262144;
    parallel = 1;
    cache-type-k = "q8_0";
    cache-type-v = "q8_0";
    no-mmproj-offload = true;

    # Over 2x the speed of no drafting. 6 beat 4 on reverse engineering prompts;
    # 8 and 15 are faster at explaining code, but slower at writing it
    spec-type = "draft-dflash2";
    spec-draft-n-max = 6;

    temp = 1.0;
    top-p = 0.95;
    top-k = 64;

    # Release VRAM for games
    sleep-idle-seconds = 300;
  };

  modelsPreset = (pkgs.formats.ini { }).generate "llama-cpp-models.ini" (
    { "*" = commonPreset; } // lib.mapAttrs (_: { model, ... }: { inherit model; }) models
  );

  baseUrl = "http://${settings.host}:${toString settings.port}/v1";
  # The model always reasons, and rejects any other level
  reasoningLevels = [
    "low"
    "medium"
    "high"
    "xhigh"
  ];

  codexCatalog = (pkgs.formats.json { }).generate "codex-models.json" {
    models = lib.imap0 (priority: slug: {
      inherit slug priority;
      display_name = models.${slug}.name;
      base_instructions = "You are a coding agent running in the Codex CLI. Work in the user's workspace with the provided tools until their request is complete, verify your changes, and report the outcome concisely.";
      context_window = commonPreset.ctx-size;
      input_modalities = [
        "text"
        "image"
      ];
      default_reasoning_level = "medium";
      supported_reasoning_levels = map (effort: {
        inherit effort;
        description = "${effort} reasoning effort";
      }) reasoningLevels;
      # Without this, Codex doesn't send the reasoning effort at all
      supports_reasoning_summaries = true;
      supports_parallel_tool_calls = false;
      support_verbosity = false;
      shell_type = "default";
      truncation_policy = {
        mode = "bytes";
        limit = 10000;
      };
      experimental_supported_tools = [ ];
      supported_in_api = true;
      visibility = "list";
    }) (lib.attrNames models);
  };
in
{
  services.llama-cpp = {
    enable = true;
    package = llama-cpp;
    settings = {
      models-preset = modelsPreset;
      # Only one fits in VRAM; requesting another swaps it in
      models-max = 1;
    };
  };

  home-manager.users.jamie.programs.pi-coding-agent.models.providers.llama-cpp = {
    inherit baseUrl;
    api = "openai-completions";
    apiKey = "unused"; # pi hides models without one
    compat = {
      supportsReasoningEffort = true;
      thinkingFormat = "openai";
    };
    models = lib.mapAttrsToList (id: { name, ... }: {
      inherit id name;
      input = [
        "text"
        "image"
      ];
      contextWindow = commonPreset.ctx-size;
      maxTokens = 32768;
      reasoning = true;
      thinkingLevelMap = {
        off = null;
        minimal = null;
      }
      // lib.genAttrs reasoningLevels lib.id;
    }) models;
  };

  home-manager.users.jamie.programs.codex = {
    enable = true;
    settings = {
      model = "muse-glimmer-1.5";
      model_provider = "llama-cpp";
      model_catalog_json = "${codexCatalog}";
      model_reasoning_effort = "xhigh";
      model_reasoning_summary = "detailed";
      show_raw_agent_reasoning = true;
      model_providers.llama-cpp = {
        name = "llama.cpp";
        base_url = baseUrl;
        wire_api = "responses";
      };
    };
  };
}
