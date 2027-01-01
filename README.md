# Carnet de ruches (PWA)

Version installable du carnet de ruches, hébergée sur GitHub Pages.

- `index.html` : le carnet. Les données sont enregistrées sur chaque appareil, avec sauvegarde JSON dans l'onglet Registre.
- `manifest.webmanifest`, `icons/` : nom et icônes de l'app.
- `sw.js` : fonctionnement hors-ligne. Changer `VERSION` à chaque mise à jour.
- `supabase/schema.sql` : table de synchronisation entre appareils (à exécuter une fois dans le SQL Editor de Supabase).

## Synchronisation entre appareils (Supabase)

Renseigner `SUPA.url` et `SUPA.key` dans `index.html` (URL du projet et clé **publishable** ou `anon`, jamais la clé secrète ni `service_role`). Tant qu'ils sont vides, le carnet reste 100 % local, comme avant.

- Connexion par e-mail et mot de passe : sur iPhone, un lien magique s'ouvre dans Safari et pas dans l'app installée, et les modèles d'e-mail Supabase ne sont modifiables qu'avec un SMTP personnalisé. Le compte est créé dans Supabase (Authentication > Users > Add user, « Auto Confirm User »), puis les inscriptions sont désactivées.
- Hors ligne, les modifications sont mises en file d'attente puis envoyées au retour du réseau.
- Au premier lancement, tout le carnet local est envoyé et fusionné ; une copie est gardée dans `localStorage` (`carnet-avant-synchro`).
- Fusion : pour chaque fiche, la version la plus récente (`maj`) gagne, côté app comme côté base (déclencheur SQL).
- Rien n'est jamais effacé en ligne : une suppression est une fiche marquée `supprime` qui garde son contenu, chaque version remplacée est copiée dans `fiches_historique`, et l'app n'a pas le droit `delete`.
- Sécurité au niveau des lignes : chaque compte ne lit et n'écrit que ses propres fiches.

## Limiter le risque de mise en pause (Supabase gratuit)

`.github/workflows/activite-supabase.yml` lit la table `fiches` six fois par jour avec la clé publique, sans compte. Le refus de PostgreSQL (code 42501) est la réponse attendue ; aucune donnée n'est lue ni modifiée. Ce n'est pas une garantie : Supabase ne publie pas de seuil précis. GitHub arrête les tâches planifiées d'un dépôt public après 60 jours sans activité : onglet Actions > Activité Supabase > Enable workflow.
