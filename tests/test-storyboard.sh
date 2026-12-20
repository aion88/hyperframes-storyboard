#!/bin/zsh
# Storyboard canevas : retouches posées/enlevées, refus des injections, retouche perdue, voix retrouvée.
set -u
ICI="${0:A:h}"; SB="$ICI/.."
T=$(mktemp -d); trap 'rm -rf "${T:?}"' EXIT
ok=0; ko=0
cas() { if eval "$2"; then ok=$((ok+1)); else ko=$((ko+1)); echo "ÉCHEC : $1"; fi; }

mkdir -p "$T/v/compo/assets" "$T/v/compo/storyboard"
cat > "$T/v/compo/index.html" <<'EOF'
<!doctype html><html><body><div id="root" data-composition-id="main" data-duration="2.00">
<div class="sec" id="p0"><div class="t">Titre</div></div>
<video id="face" src="assets/face.mp4" muted data-start="0"></video></div></body></html>
EOF
P() { python3 -c "import sys; sys.path.insert(0,'$SB'); import serveur as S; from pathlib import Path; c=Path('$T/v/compo'); $1"; }

# 1. une retouche est posée entre les marqueurs, et deux passes donnent le même fichier
echo '{"#p0 > div:nth-child(1)": {"x": 12, "y": -4, "couleur": "#e3b23c", "texte": "Neuf"}}' > "$T/v/compo/retouches.json"
P "S.appliquer(c)"; cp "$T/v/compo/index.html" "$T/a.html"; P "S.appliquer(c)"
cas "retouche posée" 'grep -q "translate:12.0px -4.0px !important" "$T/v/compo/index.html" && grep -q "Neuf" "$T/v/compo/index.html"'
cas "appliquer idempotent" 'cmp -s "$T/a.html" "$T/v/compo/index.html"'

# 2. plus de retouches : le bloc disparaît, la composition revient à l'identique
echo '{}' > "$T/v/compo/retouches.json"; P "S.appliquer(c)"
cas "bloc retiré" '! grep -q "retouches:debut" "$T/v/compo/index.html"'

# 3. injections refusées (accolade dans un sélecteur, couleur qui n'est pas un #hex, propriété inconnue)
cas "sélecteur avec accolade refusé" '! P "S.valider({\"#a}body{x\": {\"x\": 1}})" 2>/dev/null'
cas "couleur non hex refusée" '! P "S.valider({\"#a\": {\"couleur\": \"red;background:url(x)\"}})" 2>/dev/null'
cas "propriété inconnue refusée" '! P "S.valider({\"#a\": {\"onclick\": 1}})" 2>/dev/null'

# 4. une retouche dont l'élément a disparu après reconstruction est signalée
echo '{"#disparu > span:nth-child(1)": {"x": 3}}' > "$T/v/compo/retouches.json"
cas "retouche perdue signalée" '! python3 "$SB/serveur.py" controle "$T/v/compo" >/dev/null'
echo '{"#p0": {"x": 3}}' > "$T/v/compo/retouches.json"; P "S.appliquer(c)"
cas "retouche valide acceptée" 'python3 "$SB/serveur.py" controle "$T/v/compo" >/dev/null'

# 4b. relecture du 2026-11-25 : texte qui ferme le script, fichier corrompu, sélecteur sans id, faux id
echo '{"#p0": {"texte": "</script><img src=x onerror=alert(1)>"}}' > "$T/v/compo/retouches.json"; P "S.appliquer(c)"
cas "texte : </script> échappé" '! grep -q "</script><img" "$T/v/compo/index.html"'
echo '{"#p0": {"x": 1' > "$T/v/compo/retouches.json"
cas "retouches.json corrompu : refus, rien d'\''écrasé" '! P "S.appliquer(c)" 2>/dev/null && grep -q "\"x\": 1" "$T/v/compo/retouches.json"'
echo '{"body > p:nth-child(9)": {"x": 3}}' > "$T/v/compo/retouches.json"; P "S.appliquer(c)"
cas "sélecteur sans id : perte vue" '! python3 "$SB/serveur.py" controle "$T/v/compo" >/dev/null'
echo '{"#t": {"x": 3}}' > "$T/v/compo/retouches.json"; P "S.appliquer(c)"
sed -i "" 's/class="t"/class="t" data-id="t"/' "$T/v/compo/index.html"
cas "data-id ne passe pas pour un id" '! python3 "$SB/serveur.py" controle "$T/v/compo" >/dev/null'
echo '{"#p0 > div:nth-child(1)": {"x": 3}}' > "$T/v/compo/retouches.json"
cas "bloc non reposé : signalé" '! python3 "$SB/serveur.py" controle "$T/v/compo" >/dev/null'
P "S.appliquer(c)"
cas "chemin depuis un id, bloc posé : accepté" 'python3 "$SB/serveur.py" controle "$T/v/compo" >/dev/null'
cas "sélecteur hors grammaire refusé" '! P "S.valider({\"div.t\": {\"x\": 1}})" 2>/dev/null'

# 5. la voix : la composition coupe tout son, on prend le fichier du dossier dont la durée colle
ffmpeg -v error -f lavfi -i color=c=black:s=64x64:d=2 -c:v libx264 -pix_fmt yuv420p "$T/v/compo/assets/face.mp4"
ffmpeg -v error -f lavfi -i color=c=black:s=64x64:d=2 -f lavfi -i sine=f=440:d=2 -shortest -c:v libx264 -pix_fmt yuv420p -c:a aac "$T/v/x.reel.mp4"
ffmpeg -v error -f lavfi -i sine=f=440:d=5 "$T/v/autre.wav"
cas "voix = le montage de même durée" '[[ "$(P "print(S.bande_son(c)[0].name)")" == "x.reel.mp4" ]]'

# 5b. pas de validation avant d'avoir vu les images
cas "sans storyboard fabriqué : pas ok" '[[ "$(P "print(S.verification(c)[\"ok\"])")" == False ]]'
echo '[{"i":0,"t0":0,"t1":2}]' > "$T/v/compo/storyboard/plans.json"; mkdir -p "$T/v/compo/storyboard/img"
for k in debut change fin; do touch "$T/v/compo/storyboard/img/p00-$k.jpg"; done

# 6. vérification : un commentaire ouvert bloque, vérifié ou résolu le ferme, toute modif après validation se voit
echo '{}' > "$T/v/compo/retouches.json"; P "S.appliquer(c)"
J="$T/v/compo/storyboard/journal.jsonl"
echo '{"type":"commentaire","plan":0,"moment":"debut","selecteur":"#p0","texte":"plus gros","envoye":true,"id":"a1"}' > "$J"
echo '{"type":"reponse","plan":0,"id":"a1","texte":"FAIT","code":0}' >> "$J"
cas "Claude a fini mais pas contrôlé : ouvert" '[[ "$(P "print(S.verification(c)[\"ouverts\"])")" == 1 ]]'
echo '{"type":"verif","plan":0,"id":"a1","verdict":"pas fait","raison":"x"}' >> "$J"
cas "contrôleur : pas fait = ouvert" '[[ "$(P "print(S.verification(c)[\"ok\"])")" == False ]]'
echo '{"type":"verif","plan":0,"id":"a1","verdict":"fait","raison":"x"}' >> "$J"
echo '{"type":"commentaire","plan":0,"moment":"fin","selecteur":"#p0","texte":"note","envoye":false,"id":"b2"}' >> "$J"
cas "note non résolue : ouvert" '[[ "$(P "print(S.verification(c)[\"ouverts\"])")" == 1 ]]'
echo '{"type":"resolu","id":"b2"}' >> "$J"
cas "tout vérifié ou résolu : ok" '[[ "$(P "print(S.verification(c)[\"ok\"])")" == True ]]'
P "S.ecrire_json(c / \"storyboard/valide.json\", {\"index\": S.empreinte(c)})"
cas "verifier : validé" 'python3 "$SB/serveur.py" verifier "$T/v/compo" >/dev/null'
echo "<!-- retouche à la main -->" >> "$T/v/compo/index.html"
cas "modifié après validation : refusé" '! python3 "$SB/serveur.py" verifier "$T/v/compo" >/dev/null'

# 5. images périmées (index.html reconstruit après les images) : refaites seules, pas de boucle, pas de refonte à tort
mkdir -p "$T/v/compo/storyboard/img"; echo '[{"i":0,"instants":[0.1,0.5,1.0]}]' > "$T/v/compo/storyboard/plans.json"
for k in debut change fin; do : > "$T/v/compo/storyboard/img/p00-$k.jpg"; done
touch -t 202001010000 "$T/v/compo/storyboard/img/"*.jpg
cas "images plus vieilles que index.html : périmées" '[[ "$(P "print(S.images_perimees(c))")" == True ]]'
touch "$T/v/compo/storyboard/img/"*.jpg
cas "images plus récentes : pas périmées" '[[ "$(P "print(S.images_perimees(c))")" == False ]]'
touch -t 202001010000 "$T/v/compo/storyboard/img/"*.jpg
P "
import time
n=[]
S.images=lambda c,P,q=None: (n.append(1), [f.touch() for f in (c/'storyboard/img').glob('*.jpg')])
E=S.Etat(c); E.refondre_si_perimees(); time.sleep(0.5)
E.essai=0; E.refondre_si_perimees(); time.sleep(0.5)
print(len(n), S.images_perimees(c), E.travaux)" > "$T/refonte.txt"
cas "refonte seule : une fois, puis plus périmées, travaux vidés" '[[ "$(cat "$T/refonte.txt")" == "1 False {}" ]]'

# 6. /compo/index.html reçoit window.__timelines à la volée ; le fichier sur disque reste intact
mkdir -p "$T/w/compo"
echo '<!doctype html><html><head><title>t</title></head><body><script>window.__timelines["main"]={};</script></body></html>' > "$T/w/compo/index.html"
echo 'body{}' > "$T/w/compo/a.css"; cp "$T/w/compo/index.html" "$T/w/avant.html"
PORT=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
python3 "$SB/serveur.py" "$T/w/compo" --port "$PORT" >/dev/null 2>&1 & SRV=$!
for _ in {1..30}; do curl -s -o /dev/null "http://127.0.0.1:$PORT/compo/a.css" && break; sleep 0.2; done
curl -s "http://127.0.0.1:$PORT/compo/index.html" > "$T/w/servi.html"
curl -s "http://127.0.0.1:$PORT/compo/a.css" > "$T/w/servi.css"
kill $SRV 2>/dev/null; wait $SRV 2>/dev/null
cas "serveur : window.__timelines amorcé avant le script de la composition" 'grep -q "<head><script>window.__timelines=window.__timelines||{};</script>" "$T/w/servi.html"'
cas "serveur : index.html sur disque inchangé" 'cmp -s "$T/w/avant.html" "$T/w/compo/index.html"'
cas "serveur : autre fichier servi sans amorce" '[[ "$(cat "$T/w/servi.css")" == "body{}" ]]'

echo "TEST STORYBOARD : $([ $ko = 0 ] && echo OK || echo ÉCHEC) ($ok cas, $ko échec(s))"
[ $ko = 0 ]
