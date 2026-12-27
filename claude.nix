{ lib, pkgs, ... }:
{
  # Claude Code status line. ~/.claude/settings.json itself is left unmanaged
  # because Claude Code writes to it; it needs:
  #   "statusLine": { "type": "command", "command": "~/.claude/statusline.sh" }
  home.file.".claude/statusline.sh".source = lib.getExe (
    pkgs.writeShellApplication {
      name = "claude-statusline";
      # git and jj come from the user's PATH.
      runtimeInputs = [
        pkgs.gawk
        pkgs.jq
      ];
      # The script relies on commands failing quietly outside repos.
      bashOptions = [ ];
      text = builtins.readFile ./claude-statusline.sh;
    }
  );
}
