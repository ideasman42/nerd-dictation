# SPDX-License-Identifier: GPL-2.0-or-later

{
  description = "Simple, hackable offline speech to text - using the VOSK-API";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      # VOSK isn't in nixpkgs, so use the same pre-built wheels `pip3 install vosk` does.
      # All values are from: https://pypi.org/project/vosk/#files
      voskVersion = "0.3.45";
      voskWheels = {
        x86_64-linux = {
          platform = "manylinux_2_12_x86_64.manylinux2010_x86_64";
          sha256 = "25e025093c4399d7278f543568ed8cc5460ac3a4bf48c23673ace1e25d26619f";
        };
        aarch64-linux = {
          platform = "manylinux2014_aarch64";
          sha256 = "54efb47dd890e544e9e20f0316413acec7f8680d04ec095c6140ab4e70262704";
        };
      };
    in
    {
      packages = lib.mapAttrs (
        system: wheel:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          inherit (pkgs) python3Packages;

          vosk = python3Packages.buildPythonPackage {
            pname = "vosk";
            version = voskVersion;
            format = "wheel";

            src = pkgs.fetchPypi {
              pname = "vosk";
              version = voskVersion;
              format = "wheel";
              dist = "py3";
              python = "py3";
              inherit (wheel) platform sha256;
            };

            # Let the bundled `libvosk.so` find the C++ runtime libraries.
            nativeBuildInputs = [ pkgs.autoPatchelfHook ];
            buildInputs = [ (lib.getLib pkgs.stdenv.cc.cc) ];

            # These are all requirements of the wheel, nerd-dictation doesn't use them directly.
            dependencies = with python3Packages; [
              cffi
              requests
              srt
              tqdm
              websockets
            ];

            # Loads `libvosk.so`, so a broken library fails the build.
            pythonImportsCheck = [ "vosk" ];
          };
        in
        {
          default = python3Packages.buildPythonApplication {
            pname = "nerd-dictation";
            # There are no releases, use the date of the commit being packaged.
            version = "0-unstable-${lib.substring 0 8 self.lastModifiedDate}";
            pyproject = false;

            # As this is a single, self contained script, this is all that's needed.
            src = ../../nerd-dictation;
            dontUnpack = true;

            dependencies = [ vosk ];

            installPhase = ''
              runHook preInstall
              install -Dm755 $src $out/bin/nerd-dictation
              runHook postInstall
            '';

            # Include commands for recording & typing which don't need any setup.
            # As this is a suffix, commands installed on the system are used first,
            # this is also how `sox`, `pw-cat`, `dotool` & `ydotool` are found.
            makeWrapperArgs = [
              "--suffix"
              "PATH"
              ":"
              (lib.makeBinPath [
                pkgs.pulseaudio # For `parec`.
                pkgs.xdotool # For X11.
                pkgs.wtype # For Wayland.
              ])
            ];

            # Check the script starts with the version of Python being used.
            installCheckPhase = ''
              runHook preInstallCheck
              $out/bin/nerd-dictation --help > /dev/null
              runHook postInstallCheck
            '';

            meta = {
              description = "Offline speech to text for desktop Linux";
              homepage = "https://github.com/ideasman42/nerd-dictation";
              license = lib.licenses.gpl2Plus;
              mainProgram = "nerd-dictation";
            };
          };
        }
      ) voskWheels;
    };
}
