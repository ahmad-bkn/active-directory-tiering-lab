# Tests et validation

Les tests ont été faits en juin 2026 sur le lab d'origine.

## Tests d'administration

| Test | Action | Résultat noté |
|---|---|---|
| T0 | Connexion avec admin.t0 sur SRV-DC1, création de l'utilisateur `test.t0` | Réussi |
| T1 | Connexion avec admin.t1 sur SRV-MBR, installation d'une fonctionnalité (client Telnet) | Réussi |
| T2 | Connexion avec admin.t2 sur CLIENT1, modification d'un paramètre système (fond d'écran) | Réussi |

## Connexions Bureau à distance

| Compte | Cible | Résultat |
|---|---|---|
| admin.t0 | SRV-DC1 (172.20.10.2) | Accepté |
| admin.t0 | SRV-DC2 (172.20.10.3) | Accepté |
| admin.t1 | SRV-MBR (172.20.10.6) | Accepté |
| admin.t1 | SRV-DC1 | Refusé par GPO |
| admin.t1 | SRV-DC2 | Refusé par GPO |
| admin.t2 | CLIENT1 (172.20.10.8) | Accepté |
| admin.t2 | CLIENT2 (172.20.10.9) | Accepté |
| admin.t2 | SRV-DC1 | Refusé par GPO |
| admin.t2 | SRV-MBR | Refusé par GPO |

## Réplication

- Un utilisateur de test créé sur SRV-DC1 est visible sur SRV-DC2 quelques secondes plus tard.
- La réplication forcée depuis « Sites et services Active Directory » se termine sans erreur.
- `netdom query fsmo` place les cinq rôles (schéma, noms de domaine, PDC, RID, infrastructure) sur SRV-DC1.

## Ce que montrent les captures

| Preuve | Fichier |
|---|---|
| GPO de restriction appliquée au contrôleur (`gpresult /r`) | [`04-gpo/12-gpresult-srv-dc1.jpg`](../screenshots/04-gpo/12-gpresult-srv-dc1.jpg) |
| Mise à jour des stratégies | [`04-gpo/11-gpupdate-force.jpg`](../screenshots/04-gpo/11-gpupdate-force.jpg) |
| Utilisateur de test sur les deux contrôleurs | [`07-replication/`](../screenshots/07-replication) |
| Rôles FSMO | [`07-replication/04-roles-fsmo.jpg`](../screenshots/07-replication/04-roles-fsmo.jpg) |
| Ouverture de session des trois comptes | [`08-tests/`](../screenshots/08-tests) |

## Ce qui manque

Les captures de la série `08-tests` montrent l'écran de connexion, pas le résultat. Les refus (« Refusé par GPO ») figurent dans le tableau du rapport mais n'ont pas de capture. Une preuve complète serait le message affiché lors d'un refus, par exemple celui d'admin.t1 qui tente d'ouvrir une session sur SRV-DC1, ou la sortie de `gpresult /r` sur SRV-MBR.
