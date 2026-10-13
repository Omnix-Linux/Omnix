{
  description = "Omnix: NixOS with the standard Linux library layout";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      # OBS with Omnix's fixes from the omnix-apps/obs-studio fork: pkgs/obs-studio.nix.
      obs-studio = pkgs.callPackage ./pkgs/obs-studio.nix { };
      appTests = import ./tests/apps-gui.nix {
        inherit pkgs obs-studio;
        module = self.nixosModules.default;
      };
      desktopTests = import ./tests/apps-desktop.nix {
        inherit pkgs;
        module = self.nixosModules.default;
      };
      catalogTests = import ./tests/apps-catalog.nix { inherit pkgs; module = self.nixosModules.default; };
      artcraftTests = import ./tests/apps-artcraft.nix { inherit pkgs; inherit (appTests) guiTest; };
    in
    {
      nixosModules.default = import ./modules/fhs.nix;
      nixosModules.fhs = self.nixosModules.default;

      checks.${system} = {
        fhs = import ./tests/fhs.nix {
          inherit pkgs;
          module = self.nixosModules.default;
        };
        # GUI apps in an X11 session: tests/apps-gui.nix.
        app-filmcraft = appTests.filmcraft;
        app-obs = appTests.obs;
        # Desktop apps: tests/apps-desktop.nix.
        apps-terminals = catalogTests.terminals;
        apps-browsers = catalogTests.browsers;
        apps-communication = catalogTests.communication;
        app-brave = desktopTests.brave;
        app-telegram = desktopTests.telegram;
        app-kitty = desktopTests.kitty;
        app-signal = desktopTests.signal;
        app-slack = desktopTests.slack;
        # OpenCut's web app served in the VM, opened in Brave: tests/apps-opencut.nix.
        app-opencut = import ./tests/apps-opencut.nix {
          inherit pkgs;
          module = self.nixosModules.default;
        };
        # More ArtCraft upstream binaries: tests/apps-artcraft.nix.
        app-photocraft = artcraftTests.photocraft;
        app-vectorcraft = artcraftTests.vectorcraft;
        app-lightcraft = artcraftTests.lightcraft;
        app-printcraft = artcraftTests.printcraft;
        app-effectcraft = artcraftTests.effectcraft;
        app-designcraft = artcraftTests.designcraft;
        # RAWmakase upstream binary: tests/apps-rawmakase.nix.
        app-rawmakase = import ./tests/apps-rawmakase.nix { inherit pkgs; inherit (appTests) guiTest; };
      };

      nixosConfigurations.installer = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs.nixpkgsRev = nixpkgs.rev;
        # The installer runs only NixOS tools, so it is the stock installer
        # without the FHS layer; the installed system gets it from its flake.
        # (envfs on the live ISO also breaks NetworkManager's DNS: Omnix#1.)
        modules = [ ./installer/iso.nix ];
      };
      packages.${system} = {
        iso = self.nixosConfigurations.installer.config.system.build.isoImage;
        inherit obs-studio;
      };
      # Use Omnix's patched apps on any system: nixpkgs.overlays = [ omnix.overlays.default ];
      overlays.default = final: prev: {
        obs-studio = final.callPackage ./pkgs/obs-studio.nix { inherit (prev) obs-studio; };
      };
    };
}
