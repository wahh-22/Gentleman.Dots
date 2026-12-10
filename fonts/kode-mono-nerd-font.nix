# Kode Mono with Nerd Font glyphs ("KodeMono Nerd Font Mono").
# Kode Mono is not part of the upstream Nerd Fonts release, so the static
# weights are cut from the variable font with fonttools and patched with the
# official nerd-font-patcher (--complete --mono: every icon set, single width).
# Terminals without their own symbol fallback (e.g. Gentle Shell Desktop) then
# render Neovim/Nerd icons with Kode Mono.
{ pkgs, src }:

pkgs.runCommand "kode-mono-nerd-font" {
  nativeBuildInputs = [
    (pkgs.python3.withPackages (p: [ p.fonttools ]))
    pkgs.nerd-font-patcher
  ];
} ''
  mkdir -p work "$out/share/fonts/truetype"
  for spec in 400:Regular 500:Medium 600:SemiBold 700:Bold; do
    wght="''${spec%%:*}"
    name="''${spec##*:}"
    fonttools varLib.instancer "${src}" "wght=$wght" --update-name-table -o "work/KodeMono-$name.ttf"
    nerd-font-patcher --complete --mono --quiet --outputdir "$out/share/fonts/truetype" "work/KodeMono-$name.ttf"
  done
''
