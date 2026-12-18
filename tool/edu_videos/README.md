# Vidéos éducatives (Explorer › Vidéos)

Générées sans service externe :
- `scripts.json` : textes (voix off, étapes, descriptions).
- Voix off d'homme : Piper TTS, voix `fr-gilles-low`
  (github.com/rhasspy/piper/releases/download/v0.0.2/voice-fr-gilles-low.tar.gz), `--length_scale 0.92`.
- `animation.html` : animations canvas 720×1280 (une fonction par sujet), rendues image par image
  avec Playwright (`render.js`, 24 i/s), puis `mix.py` (voix + nappe) et ffmpeg (H.264 + AAC, faststart).
- Sortie : `site/edu/{id}.mp4` + affiche `{id}.jpg`, servies par www.caraudit365.com/edu/.
  Liste dans l'app : `lib/ui/home/edu_videos.dart` (kEduVideos).
