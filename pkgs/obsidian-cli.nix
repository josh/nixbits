{ lib, writeShellApplication }:
writeShellApplication {
  name = "obsidian";
  text = ''
    exec /Applications/Obsidian.app/Contents/MacOS/obsidian-cli "$@"
  '';
  meta.platforms = lib.platforms.darwin;
}
