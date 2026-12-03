# Fixes

## Points relevés

| Point | Couvert par les priorités ? |
|---|---|
| **Bugs** | |
| 1. `ask_confirmation` laisse tout passer sous dash | ✅ (priorité 1) — **corrigé** |
| 2. `install.sh` : le lien `latest` n'est jamais créé sous dash | ✅ (priorité 1, le `==`) — **corrigé** |
| 3. Injection de code via `eval` | ✅ (priorité 2) |
| 4. Dernière ligne perdue si le fichier ne finit pas par un retour à la ligne | ❌ |
| 5. Fonctions JSON (clés imbriquées, nombres, guillemets) | ❌ |
| 6. `calculate_next_version` ne valide pas son entrée | ❌ |
| 7. Le build modifie le code par simple remplacement de texte | ❌ |
| **Tests** | |
| Tests lancés sur un `dist/` périmé, impossibles sur un clone neuf | ✅ (priorité 3) |
| Aucun test en CI | ✅ (priorités 3 et 4) |
| Fonctions sans tests | ❌ (seulement évoqué) |
| **Design** | |
| `exit` dans une lib, erreurs sur stdout | ✅ (priorité 5) |
| Variables `__` partagées entre fonctions | ❌ |
| `menu.sh` (variables globales, traps écrasés) | ❌ |
| Commentaires d'en-tête incomplets ou inutiles | ❌ |
| **Hygiène** | |
| `release/misc.sh` dangereux | ❌ |
| Liens ajoutés au README | ❌ |
| `install.sh` (tri des tags, pas de checksum) | ❌ |

## Priorités

1. ~~**Portabilité POSIX** : remplacer `[[`, `local` et `==` (`terminal.sh`, `install.sh`).~~ **Fait** :
   - `terminal.sh` : `[[ ]]` → `[ ]` dans `ask_confirmation` (une mauvaise réponse ne bloquait rien sous dash), `read` → `read -r`, `local` retiré de `print_in_color`, `\e[m` → `\033[m` (le `printf %b` de dash n'interprète pas `\e`, donc la couleur n'était jamais réinitialisée).
   - `install.sh` : `==` → `=` (lignes 58 et 77), le lien `latest` est maintenant créé sous dash.
   - Vérifié sous dash et bash, `shellcheck -s sh -S warning` sans avertissement sur ces deux fichiers, plus aucun `[[`, `local` ou `==` dans `src/` et `install.sh`.
   - Reste à faire : tester `ask_confirmation` et `print_in_*` (à traiter avec la priorité 3).
2. **Sécurité** : supprimer les `eval` dans `read_file`, `check_mandatory_variables` et les callbacks.
3. **Tests** : les faire tourner sur `src/` (ou reconstruire avant), les lancer en CI sur chaque PR avec `shellcheck -s sh`, et tester les fonctions qui n'en ont pas.
4. **Convention d'erreur** : uniquement `return` + stderr, plus aucun `exit`.
5. **Bugs ciblés** : la dernière ligne sans retour à la ligne, `calculate_next_version` qui doit utiliser `is_valid`, et réduire le JSON à ce qu'il gère vraiment (ou passer à `jq`).
6. **Build** : arrêter le renommage par remplacement de texte, par exemple en écrivant directement les noms préfixés dans `src/`. Renommer `display`.
7. **`menu.sh`** : préfixer les variables avec `__` et ne pas toucher aux traps de l'appelant.
8. **Nettoyage** : supprimer `release/misc.sh`, nettoyer le README, mettre les en-têtes au format d'AGENTS.md.
