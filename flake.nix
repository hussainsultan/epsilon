{
  description = "Darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Claude Code: AI coding assistant
    claude-code = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Mac App Util: Proper .app integration with Spotlight and Launchpad
    mac-app-util.url = "github:hraban/mac-app-util";
    # Cortex CLI: CLI tool for cortex
    cortex-cli = {
      url = "github:xorq-labs/cortex-cli-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Rex: terminal multiplexer (prebuilt, stable channel)
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, nix-darwin, nixpkgs, home-manager, claude-code, mac-app-util, cortex-cli, rex }:
    let
      # Generic darwin configuration that can be used with any hostname
      darwinConfiguration = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        modules = [
          ./configuration.nix
          home-manager.darwinModules.home-manager
          mac-app-util.darwinModules.default
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # Enable backup for files managed by Home Manager (e.g., .aerospace.toml)
            home-manager.backupFileExtension = ".bak";
            home-manager.users.hussainsultan = import ./home.nix;
            # Enable mac-app-util for all users
            home-manager.sharedModules = [
              mac-app-util.homeManagerModules.default
              rex.homeManagerModules.default
            ];
            # Allow unfree packages (e.g., claude-code has an unfree license)
            nixpkgs.config.allowUnfree = true;
            # Allow insecure packages
            nixpkgs.config.permittedInsecurePackages = [
              "google-chrome-144.0.7559.97"
            ];
            # Enable Claude Code and Cortex CLI via overlays
            nixpkgs.overlays = [
              claude-code.overlays.default
              cortex-cli.overlays.default
            ];
          }
        ];
      };

      # Generic standalone home-manager configuration for non-NixOS Linux.
      # Reads the current user/system impurely (requires --impure) so any new
      # machine works without adding a per-host entry here.
      username = builtins.getEnv "USER";
      homeConfiguration = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = builtins.currentSystem;
          config.allowUnfree = true;
          overlays = [
            claude-code.overlays.default
            cortex-cli.overlays.default
          ];
        };
        modules = [
          rex.homeManagerModules.default
          ./home.nix
          {
            home.username = username;
            home.homeDirectory = "/home/${username}";
          }
        ];
      };
    in
    {
      nixosConfigurations."lets-pop" = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./configuration.nix
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = ".bak";
            home-manager.users.hussainsultan = import ./home.nix;
            home-manager.sharedModules = [
              rex.homeManagerModules.default
            ];
            nixpkgs.config.allowUnfree = true;
            nixpkgs.overlays = [
              claude-code.overlays.default
              cortex-cli.overlays.default
            ];
          }
        ];
      };

      # Default darwin configuration - works with any Mac hostname
      darwinConfigurations.default = darwinConfiguration;

      # Default home-manager configuration - works with any non-NixOS Linux host
      homeConfigurations.default = homeConfiguration;
    };
}
