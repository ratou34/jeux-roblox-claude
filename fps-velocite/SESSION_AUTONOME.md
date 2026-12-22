# Session autonome — VÉLOCITÉ

- **Début** : 22 décembre 2026, 22 h 16 (UTC)
- **Heure limite** : 23 décembre 2026, 8 h 16 (UTC)
- **Branche** : `claude/nice-newton-6qtfsr` (dédiée ; rien n'est publié sur Roblox)

## État initial

- Dernier commit : ID Roblox des fichiers VelociteSkins6 et 7, dépôt propre.
- 23 000 lignes de Luau, 5 cartes, 4 armes, 27 skins, bots, économie sauvegardée.
- Tests au départ : en cours (voir plus bas).

## Ce que je ne peux pas vérifier ici

- Roblox Studio n'est pas accessible : je teste avec un simulateur (Lune) et des rendus Blender.

## Ce que l'audit a trouvé

1. **Mobile** : aucun bouton pour viser, changer d'arme, ouvrir le menu ou voir les scores.
2. **Sauvegarde** : pas de nouvel essai quand un joueur part, et 3 s d'attente fixes à la fermeture du serveur.
3. **Aucun tutoriel ni entraînement** : un débutant est jeté dans l'arène.
4. **Le mouvement ne rapporte rien** : un seul défi sur la maîtrise du mouvement.
5. **Un seul mode de jeu.**
6. **Confort** : pas de réglage pour l'inclinaison de la caméra, le champ de vision qui s'élargit ou les traits de vitesse.
7. **Performances** : pas de qualité automatique ; tout dépend d'un réglage que le joueur doit trouver.

## Plan (du plus utile au moins utile)

| # | Tâche | Plaisir | Stabilité | Coût | Risque |
|---|-------|---------|-----------|------|--------|
| 1 | Commandes tactiles complètes | fort (mobile) | moyen | moyen | faible |
| 2 | Sauvegarde plus solide | – | fort | faible | moyen |
| 3 | Style : enchaîner les mouvements rapporte, défis de mouvement | fort | – | moyen | faible |
| 4 | Confort et qualité automatique | moyen | moyen | faible | faible |
| 5 | Entraînement : tutoriel et parcours chronométrés | fort | – | fort | faible |
| 6 | Bots : meilleure navigation | moyen | moyen | moyen | moyen |
| 7 | Nouveau mode de jeu lié à la vitesse | fort | – | fort | moyen |
| 8 | Nouvelle carte et ses décors Blender | fort | – | très fort | moyen |
| 9 | Nouveaux effets d'élimination, traînées, cordes | moyen | – | moyen | faible |
| 10 | Tests complets, README, bilan | – | fort | moyen | – |

## Journal

