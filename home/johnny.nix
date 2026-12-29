{ pkgs, ... }:

{
  home.packages = with pkgs; [
    ripgrep
    fd
    jq
    btop
    nil
    nixfmt
  ];

  programs.bash.enable = true;

  programs.git = {
    enable = true;
    settings.user = {
      name = "spaceyinvader";
      email = "spaceyinvader@gmail.com";
    };
  };

  programs.helix = {
    enable = true;
    defaultEditor = true;
  };

  programs.neovim.enable = true;
  programs.tmux.enable = true;
  programs.fzf.enable = true;
  programs.eza.enable = true;
  programs.bat.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  home.stateVersion = "26.11";
}
