# Vidéos réseaux sociaux (TikTok / Reels)

Vidéos verticales 1080x1920, 30 i/s, voix off française Google (fr-FR-Chirp3-HD-Charon), texte à l'écran en darija.

Dossier de travail : copier ce dossier, ajouter `fonts/SpaceGrotesk.ttf`, `fonts/Cairo.ttf` (Google Fonts) et `img/emblem.png` (assets/images/logo_emblem.png).

1. `GOOGLE_TTS_KEY=... python3 voice.py` → voix + timeline.json (la clé n'est jamais dans le dépôt)
2. `python3 mix.py` → voix + musique rythmée, avec baisse de la musique sous la voix
3. `python3 -m http.server 8777` puis `node stills.js` (vérification) et `node render.js` (images)
4. `ffmpeg -framerate 30 -i frames/<id>/%05d.jpg -i out/<id>.wav -c:v libx264 -crf 20 -pix_fmt yuv420p -c:a aac -shortest out/<id>.mp4`

Une scène = `k` (dessin dans index.html, objet `S`), `dz` (lignes darija ; « 1. texte » affiche un rond numéroté), `say` (voix).
