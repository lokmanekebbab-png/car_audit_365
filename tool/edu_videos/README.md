# Vidéos éducatives (Explorer › Vidéos)

Générées par Claude :
- `scripts.json` : textes (voix off, étapes, descriptions).
- Voix off d'homme : Google Cloud Text-to-Speech, voix `fr-FR-Chirp3-HD-Charon` (24 kHz).
  `GOOGLE_TTS_KEY=... python3 voice_google.py` crée les voix par scène et `timeline.json`
  (la clé n'est jamais enregistrée dans le dépôt). Ancienne voix : Piper `fr-gilles-low`.
- `animation.html` : animations canvas 720×1280 (une fonction par sujet), rendues image par image
  avec Playwright (`render.js`, 24 i/s), puis `mix.py` (voix + nappe) et ffmpeg (H.264 + AAC, faststart).
- Sortie : `site/edu/{id}.mp4` + affiche `{id}.jpg`, servies par www.caraudit365.com/edu/.
  Liste dans l'app : `lib/ui/home/edu_videos.dart` (kEduVideos).
