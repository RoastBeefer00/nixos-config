{ pkgs, rust-anything, ... }:
{
  # The skill drives this CLI, so both come from the same locked revision.
  # Don't run `rust-anything setup`: this replaces it for Claude Code.
  home.packages = [ rust-anything.packages.${pkgs.stdenv.hostPlatform.system}.default ];
  home.file.".claude/skills/rust-anything".source = "${rust-anything}/skills/rust-anything";
}
