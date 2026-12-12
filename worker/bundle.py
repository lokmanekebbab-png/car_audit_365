# Régénère dist/caraudit365-worker.js (fichier unique pour l'éditeur Cloudflare).
import re
lib = open('src/lib.js').read()
idx = open('src/index.js').read()
lib = re.sub(r'^export (const|function|async function)', r'\1', lib, flags=re.M)
idx = re.sub(r"^import \{[^}]*\} from './lib.js';\n", '', idx, flags=re.M | re.S)
open('dist/caraudit365-worker.js', 'w').write(
    "// CarAudit365 – serveur des crédits (fichier unique à coller dans Cloudflare).\n"
    "// Généré depuis worker/src : ne pas modifier à la main.\n\n" + lib + "\n" + idx)
