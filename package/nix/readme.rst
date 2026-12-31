##################
Packaging with Nix
##################

This is a flake for ``x86_64`` & ``aarch64`` Linux,
it includes everything needed besides the language model, see: `Install <../../readme.rst#install>`__.

To run nerd-dictation without installing it:

.. code-block:: sh

   nix run 'github:ideasman42/nerd-dictation?dir=package/nix' -- begin

To install on NixOS, add this repository as an input to your ``flake.nix``:

.. code-block:: nix

   inputs.nerd-dictation = {
     url = "github:ideasman42/nerd-dictation?dir=package/nix";
     inputs.nixpkgs.follows = "nixpkgs";
   };

Then add the package to your configuration (this expects ``inputs`` to be passed in via ``specialArgs``):

.. code-block:: nix

   environment.systemPackages = [
     inputs.nerd-dictation.packages.${pkgs.stdenv.hostPlatform.system}.default
   ];

.. hint::

   On Wayland, use ``--simulate-input-tool=WTYPE`` which is included and needs no setup
   as long as your compositor supports the virtual keyboard protocol.

   Other commands for recording & typing are used when they're installed on your system.


Maintenance
===========

- Changes to nerd-dictation don't need any changes here, the script in this repository is what gets packaged.
- There is no need to keep ``flake.lock`` up to date.
  It's only used when running directly from this repository, NixOS uses its own packages with the example above.
- To update VOSK, change ``voskVersion`` and the ``sha256`` of each wheel in ``flake.nix``.
  These can be copied from `PyPI <https://pypi.org/project/vosk/#files>`__.
