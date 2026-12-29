{
  description = "Jamie's nix system configurations";

  inputs = {
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    };
    nixpkgs-unfree = {
      url = "github:numtide/nixpkgs-unfree";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Environment/system management
    darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Private modules (patched packages, host overrides) kept out of this public repo
    unpublishedModules = {
      # Absolute: relative inputs resolve inside the copied flake source
      url = "path:/home/jamie/Git/unpublished-modules";
    };

    # Packages
    beets-file-info = {
      url = "github:Sciencentistguy/beets-file-info";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    bonkbot = {
      url = "github:Sciencentistguy/bonkbot";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    bulkrename = {
      url = "github:Sciencentistguy/bulkrename";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dr-rs = {
      url = "github:Sciencentistguy/dr-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    darktable = {
      url = "git+https://github.com/darktable-org/darktable?submodules=1";
      flake = false;
    };
    helium-nix = {
      url = "github:AlvaroParker/helium-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    prism-launcher = {
      url = "github:PrismLauncher/PrismLauncher";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    qobuz-identifier = {
      url = "github:Sciencentistguy/qobuz_identifier";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    reel = {
      url = "github:Sciencentistguy/reel";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rmdirall = {
      url = "github:Sciencentistguy/rmdirall";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rust-nix-shell = {
      url = "github:Sciencentistguy/rust-nix-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    susbot = {
      url = "github:Sciencentistguy/susbot";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tidemark = {
      url = "github:Sciencentistguy/tidemark";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    timbre = {
      url = "github:Sciencentistguy/timbre";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    videoconverter = {
      url = "github:Sciencentistguy/videoconverter";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    vkdt = {
      url = "github:hanatos/vkdt";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zsh-nvim = {
      url = "github:Sciencentistguy/zsh-nvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nil = {
      url = "github:oxalica/nil";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents = {
      # Not following our nixpkgs: cache.numtide.com only has builds made
      # against the nixpkgs that llm-agents pins, so following ours would miss
      url = "github:numtide/llm-agents.nix";
    };
    nix-minecraft = {
      url = "github:Infinidoge/nix-minecraft";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Libraries
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    fenix = {
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-compat = {
      url = "github:edolstra/flake-compat";
      flake = false;
    };
    flake-utils = {
      url = "github:numtide/flake-utils";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      darwin,
      home-manager,
      flake-utils,
      ...
    }:
    let
      nixpkgsConfig = {
        config = {
          allowUnfree = true;
        };
        overlays = [
          # ...
        ];
      };
      homeManagerStateVersion = "22.05";
      flakePkgs' =
        system:
        let
          # unpublishedModules only exists on Linux hosts and provides no packages;
          # llm-agents is namespaced, so its many packages can't shadow others
          packageInputs = builtins.filter (v: v ? packages && v.packages ? ${system}) (
            nixpkgs.lib.attrValues (
              removeAttrs inputs [
                "unpublishedModules"
                "llm-agents"
              ]
            )
            ++ [ self ]
          );
        in
        nixpkgs.lib.foldl' (acc: v: acc // v.packages.${system}) { } packageInputs
        // {
          llm-agents = inputs.llm-agents.packages.${system};
        };
    in
    {
      # Atlas - Server
      nixosConfigurations.atlas = nixpkgs.lib.nixosSystem rec {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs nixpkgsConfig homeManagerStateVersion;
          flakePkgs = flakePkgs' system;
          isDarwin = false;
          isNixOS = true;
          systemName = "atlas";
        };
        modules = [
          ./atlas
          ./nixos/llm-agents-cache.nix
          ./nixos/tailscale-switch-inhibitor.nix
          home-manager.nixosModules.home-manager
          inputs.agenix.nixosModules.age
          inputs.bonkbot.nixosModules.${system}.bonkbot
          inputs.susbot.nixosModules.${system}.susbot
          inputs.nix-minecraft.nixosModules.minecraft-servers
          (
            {
              pkgs,
              home-manager,
              ...
            }:
            {
              home-manager.extraSpecialArgs = specialArgs;
              home-manager.backupFileExtension = ".hm-bak";
              home-manager.users.jamie = {
                home.stateVersion = homeManagerStateVersion;
                nixpkgs = nixpkgsConfig;
                imports = [
                  ./home/core
                  ./home/cli-tools
                  ./home/dev

                  ./home/beets.nix
                ];
              };
            }
          )
        ];
      };

      # Hercules - LXC
      nixosConfigurations.hercules = nixpkgs.lib.nixosSystem rec {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs nixpkgsConfig;
          flakePkgs = flakePkgs' system;
          isDarwin = false;
          isNixOS = true;
          systemName = "hercules";
        };
        modules = [
          ./hercules
          ./nixos/llm-agents-cache.nix
          ./nixos/tailscale-switch-inhibitor.nix
          home-manager.nixosModules.home-manager
          inputs.reel.nixosModules.default
          (
            {
              pkgs,
              home-manager,
              ...
            }:
            {
              home-manager.extraSpecialArgs = specialArgs;
              home-manager.backupFileExtension = ".hm-bak";
              home-manager.users.jamie = {
                home.stateVersion = homeManagerStateVersion;
                nixpkgs = nixpkgsConfig;
                imports = [
                  ./home/core
                  ./home/cli-tools
                  ./home/dev

                  ./home/beets.nix
                ];
              };
            }
          )
        ];
      };

      # Chronos - Primary desktop
      nixosConfigurations.chronos = nixpkgs.lib.nixosSystem rec {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs nixpkgsConfig;
          flakePkgs = flakePkgs' system;
          isDarwin = false;
          isNixOS = true;
          systemName = "chronos";
        };
        modules = [
          ./chronos
          ./nixos/llm-agents-cache.nix
          ./nixos/tailscale-switch-inhibitor.nix
          home-manager.nixosModules.home-manager
          inputs.agenix.nixosModules.age
          (
            {
              pkgs,
              home-manager,
              ...
            }:
            {
              home-manager.extraSpecialArgs = specialArgs;
              home-manager.backupFileExtension = ".hm-bak";
              home-manager.users.jamie = {
                home.stateVersion = homeManagerStateVersion;
                home.uid = 1000;
                nixpkgs = nixpkgsConfig;
                imports = [
                  ./home/core
                  ./home/cli-tools
                  ./home/dev

                  # gui
                  ./home/gui/alacritty.nix
                  ./home/gui/kitty.nix
                  ./home/gui/discord
                  ./home/gui/dolby-reference-player.nix
                  ./home/gui/dolhin-emu.nix
                  ./home/gui/makemkv
                  ./home/gui/obs.nix
                  ./home/gui/picard
                  ./home/gui/prism-launcher.nix
                  ./home/gui/photo-editing.nix
                  ./home/gui/spotify.nix
                  ./home/gui/vscode
                  ./home/gui/web-browser.nix

                  # other
                  ./home/mpd.nix
                  ./home/weechat.nix
                ];
              };
            }
          )
        ];
      };

      # Discordia - Macbook Pro 2021
      darwinConfigurations.discordia = darwin.lib.darwinSystem rec {
        system = "aarch64-darwin";
        specialArgs = {
          inherit inputs nixpkgsConfig;
          flakePkgs = flakePkgs' system;
          isDarwin = true;
          isNixOS = false;
          systemName = "discordia";
        };
        modules = [
          ./discordia
          ./nixos/llm-agents-cache.nix

          home-manager.darwinModules.home-manager

          (
            {
              pkgs,
              home-manager,
              flakePkgs,
              ...
            }:
            {
              # `home-manager` config
              home-manager.extraSpecialArgs = specialArgs;
              home-manager.useGlobalPkgs = true;
              home-manager.backupFileExtension = ".hm-bak";

              home-manager.users.jamie = {
                home.stateVersion = homeManagerStateVersion;
                imports = [
                  ./home/core
                  ./home/cli-tools
                  ./home/dev

                  ./home/gui/alacritty.nix
                  ./home/gui/kitty.nix
                ];
              };

              home-manager.users.root = {
                home.stateVersion = homeManagerStateVersion;
                imports = [
                  ./discordia/root
                ];
              };
            }
          )
        ];
      };
    }
    // (flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        pkgsUnfree = inputs.nixpkgs-unfree.legacyPackages.${system};
        pkgsAllowUnfree = import nixpkgs ({ inherit system; } // nixpkgsConfig);
      in
      {
        # `nix run activeconfig#<package>` works for unfree packages
        legacyPackages = pkgsAllowUnfree // {
          flakePkgs = flakePkgs' system;
        };

        packages = rec {
          extract = pkgsUnfree.callPackage ./packages/extract { };
          sherlock = pkgs.callPackage ./packages/sherlock { };
          otf-apple = pkgsUnfree.callPackage ./packages/otf-apple { };
          ttf-ms-win11 = pkgsUnfree.callPackage ./packages/ttf-ms-win11 { };
          search-edit = pkgs.callPackage ./packages/search-edit { };
          apple-cursor-theme = pkgs.callPackage ./packages/apple-cursor-theme { };
          update-music-library = pkgs.callPackage ./packages/update-music-library { };
          asp = pkgs.callPackage ./packages/asp { };
          minecraft-prometheus-exporter = pkgs.callPackage ./packages/minecraft-prometheus-exporter { };
          adobe-dcp-camera-profiles = pkgs.callPackage ./packages/adobe-dcp-camera-profiles { };
          helium-bin = pkgs.callPackage ./packages/helium-bin { };
          linuxPackagesForArch = pkgsAllowUnfree.callPackage ./packages/linux-opt { };
        };
      }
    ));
}
