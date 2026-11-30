{ pkgs, inputs, ... }:

{
  programs.btop.enable = true;

  home.packages = with pkgs; [
    # flake-only package (not in nixpkgs); keep its own nixpkgs, see flake.nix
    inputs.nix-alien.packages.${pkgs.stdenv.hostPlatform.system}.nix-alien

    gnumake
    lazydocker

    python3
    unzip
    gnutar

    xxd
  ];
}
