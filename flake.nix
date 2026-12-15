{
  nixConfig = {
    extra-substituters = [
      "https://nix-cache.fossi-foundation.org"
    ];
    extra-trusted-public-keys = [
      "nix-cache.fossi-foundation.org:3+K59iFwXqKsL7BNu6Guy0v+uTlwsxYQxjspXzqLYQs="
    ];
  };

  inputs = {
    librelane.url = "github:librelane/librelane/3.1.0rc1";
  };

  outputs =
    {
      self,
      librelane,
      ...
    }:
    let
      nix-eda = librelane.inputs.nix-eda;
      devshell = librelane.inputs.devshell;
      nixpkgs = nix-eda.inputs.nixpkgs;
      lib = nixpkgs.lib;
    in
    {
      # Outputs
      legacyPackages = nix-eda.forAllSystems (
        system:
        import nixpkgs {
          inherit system;
          overlays = [
            nix-eda.overlays.default
            devshell.overlays.default
            librelane.overlays.default
          ];
        }
      );

      packages = nix-eda.forAllSystems (system: {
        inherit (self.legacyPackages.${system}.python3.pkgs) ;
      });

      devShells = nix-eda.forAllSystems (
        system:
        let
          pkgs = (self.legacyPackages.${system});
          callPackage = lib.callPackageWith pkgs;

        cocotbext-uart = pkgs.python3Packages.buildPythonPackage rec {
          pname = "cocotbext-uart";
          version = "0.1.4";
          format = "pyproject";
          build-system = with pkgs.python3Packages; [
            setuptools
          ];
          dontCheckRuntimeDeps = true;
        
          src = pkgs.fetchFromGitHub {
            owner = "alexforencich";
            repo = "cocotbext-uart";
            rev = "3f8c2602367940110bdb8204d4d36d33a4e383a6";
            sha256 = "13dw8s6xgf92w79hx2i0c6yawyjx9flwgwgiswfcrvyraw3f5rd9";
          };
        };

        cocotb-bus = pkgs.python3Packages.buildPythonPackage rec {
          pname = "cocotb-bus";
          version = "0.2.1-unstable";
          format = "pyproject";
          build-system = with pkgs.python3Packages; [
            setuptools
            setuptools-scm
          ];
          dontCheckRuntimeDeps = true;
          doCheck = false;

          # setuptools-scm needs a version when building outside a git checkout
          SETUPTOOLS_SCM_PRETEND_VERSION = "0.2.1";

          src = pkgs.fetchFromGitHub {
            owner = "cocotb";
            repo = "cocotb-bus";
            rev = "master";
            sha256 = "sha256-/k6ZL1crAjXl4ezIA9eeo/i9MoUUBsahP1N65Z//LTY=";
          };
        };

        cocotbext-jtag = pkgs.python3Packages.buildPythonPackage rec {
          pname = "cocotbext-jtag";
          version = "0.4.0";
          format = "pyproject";
          build-system = with pkgs.python3Packages; [
            setuptools
          ];
          dependencies = [
            cocotb-bus
          ];
          dontCheckRuntimeDeps = true;

          src = pkgs.fetchFromGitHub {
            owner = "daxzio";
            repo = "cocotbext-jtag";
            rev = "v0.4.0";
            sha256 = "sha256-AAABUimOZIgA5sUyDVCwnV9SsvvwUbE8GeE/oC0QNkU=";
          };
        };
        
        in
        {
          default = pkgs.librelane-shell.override ({
            extra-packages = with pkgs; [
              # Utilities
              gnumake
              gnugrep
              gawk

              # Simulation
              iverilog
              verilator

              # Waveform viewing
              gtkwave
              surfer
            ];

            extra-python-packages =
              ps: with ps; [
                # For logo generation
                pillow
              ] ++ lib.optionals (ps ? cocotb) [
                # Verification
                # (cocotb is only supported on some platforms due to ghdl-bin:
                # https://github.com/fossi-foundation/nix-eda/blob/main/nix/ghdl-bin.toml)
                cocotb
                cocotb-bus
                cocotbext-uart 
                cocotbext-jtag
                pytest
                pytest-xdist
              ];
          });
        }
      );
    };
}
