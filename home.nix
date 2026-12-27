{
  home = {
    username = "clay";
    stateVersion = "22.11";
  };
  programs.home-manager.enable = true;
  imports = [
    ./packages.nix
    ./claude.nix
    ./fish.nix
    ./ghostty.nix
    ./git.nix
    ./herdr.nix
    ./jujutsu.nix
    ./nvim.nix
    ./starship.nix
    ./tmux.nix
    ./rest.nix
  ];
}
