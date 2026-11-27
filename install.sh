#!/bin/zsh
# Vérifie ce dont le storyboard a besoin. N'installe rien, ne touche à rien.
ok=0
for c in python3 ffmpeg ffprobe npx claude; do
  if command -v $c >/dev/null 2>&1; then echo "OK      $c"; else echo "MANQUE  $c"; ok=1; fi
done
python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' || { echo "MANQUE  python 3.9 ou plus"; ok=1; }
[ $ok = 0 ] && echo "Prêt. Lance : ./storyboard <dossier-de-ta-composition>" || echo "Installe ce qui manque, puis relance ./install.sh"
exit $ok
