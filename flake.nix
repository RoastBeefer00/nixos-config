{
  description = "NixOS and macOS configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    niri.url = "github:sodiboo/niri-flake";
    home-manager.url = "github:nix-community/home-manager";
    waybar-weather.url = "github:RoastBeefer00/waybar-weather-rust";
    rmatrix.url = "github:RoastBeefer00/rmatrix";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    # j713 builds on Aurora's nixpkgs (27.05), so its Home Manager release has to match that one, not ours. Home Manager has no release-27.05 branch yet, so this tracks master (release 27.05); switch to the branch once it exists.
    home-manager-j713.url = "github:nix-community/home-manager";
    home-manager-j713.inputs.nixpkgs.follows = "aurora/nixpkgs";
    tree-sitter-rstml.url = "github:rayliwell/tree-sitter-rstml/flake";
    # The channel only moves once the signed binary cache has its packages, so updates build far less on the Air.
    aurora.url = "github:aurora-silicon/nixos-aurora/main";
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";
    # CLI plus its Claude Code skill; see hm_modules/rust-anything.nix.
    # Pinned: later revs fail to build (flake fileset omits docs/ and CONTRIBUTING.md, which src/explain.rs include_str!s).
    rust-anything.url = "github:erkamyaman/rust-anything/9dde0cbec5d146f7d902fc3a61b66f96f15b92a1";
    rust-anything.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs@{
      nixpkgs,
      nix-darwin,
      home-manager,
      home-manager-j713,
      niri,
      tree-sitter-rstml,
      waybar-weather,
      rmatrix,
      aurora,
      ...
    }:
    let
      vars = import ./vars.nix;
    in
    {
      # NixOS configuration
      nixosConfigurations = {
        nixos = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = {
            inherit tree-sitter-rstml;
            inherit waybar-weather;
            inherit niri;
          };
          modules = [
            ./configuration.nix
            ./hardware-configuration.nix
            {
              nixpkgs.overlays = [ niri.overlays.niri ];
            }
            niri.nixosModules.niri
            {
              programs.niri.package = nixpkgs.legacyPackages.x86_64-linux.niri;
            }
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.users.${vars.username} = import ./home.nix;
              home-manager.sharedModules = [ inputs.nix-index-database.homeModules.nix-index ];
              home-manager.extraSpecialArgs = {
                inherit niri;
                isNixOS = true;
                isDarwin = false;
                inherit (inputs) rust-anything;
              };
            }
          ];
        };

        # M4 MacBook Air. Kernel and boot chain live on the ESP (aura + U-Boot + aurora-silicon/linux), not here.
        j713 = aurora.inputs.nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = {
            inherit tree-sitter-rstml;
            inherit rmatrix;
            sharedNixpkgs = nixpkgs;   # see j713/fresh-packages.nix
          };
          modules = [
            aurora.inputs.apple-silicon.nixosModules.default
            aurora.nixosModules.default
            aurora.nixosModules.installed
            { nixpkgs.overlays = [ aurora.inputs.apple-silicon.overlays.default aurora.overlays.default ]; }
            ./j713/configuration.nix
            ./j713/ssh-key.nix
            home-manager-j713.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.users.${vars.username} = import ./j713/home.nix;
              home-manager.sharedModules = [ inputs.nix-index-database.homeModules.nix-index ];
              home-manager.extraSpecialArgs = {
                inherit tree-sitter-rstml;
                isNixOS = true;
                isDarwin = false;
                inherit (inputs) rust-anything;
              };
            }
          ];
        };
      };

      # macOS nix-darwin configuration
      darwinConfigurations = {
        "Jakes-MacBook-Air" = nix-darwin.lib.darwinSystem {
          system = "aarch64-darwin"; # or x86_64-darwin
          specialArgs = {
            inherit rmatrix;
          };
          modules = [
            ./darwin-configuration.nix

            # Integrate home-manager
            home-manager.darwinModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users.${vars.username} = import ./home-darwin.nix;
              home-manager.sharedModules = [ inputs.nix-index-database.homeModules.nix-index ];
              home-manager.extraSpecialArgs = {
                inherit tree-sitter-rstml;
                isNixOS = false;
                isDarwin = true;
                inherit (inputs) rust-anything;
              };
            }
          ];
        };
      };
    };
}
