# Le modèle de tiering et les GPO

## Le principe

Un compte qui administre des machines d'un niveau y laisse des traces : mots de passe en mémoire, jetons de session. Si un attaquant prend la main sur un poste, il récupère ce que l'administrateur de postes y a laissé. Si cet administrateur s'était aussi connecté à un contrôleur de domaine, l'attaquant aurait de quoi viser tout le domaine.

Le tiering sépare donc les administrateurs par niveau et leur interdit de s'aventurer sur le niveau du dessus.

| Niveau | Machines | Groupe |
|---|---|---|
| T0 | Contrôleurs de domaine | Admins_T0 |
| T1 | Serveurs membres | Admins_T1 |
| T2 | Postes utilisateurs | Admins_T2 |

![Modèle de tiering](../assets/modele-tiering.png)

## Les trois GPO du lab

Elles posent des droits utilisateur (Configuration ordinateur > Paramètres Windows > Paramètres de sécurité > Stratégies locales > Attribution des droits utilisateur).

| GPO | Liée à | Groupes refusés | Droits refusés |
|---|---|---|---|
| Restriction_T1_T2_CD | Domain Controllers | Admins_T1, Admins_T2 | accès réseau, session locale, session Bureau à distance, ouverture en tant que service |
| Restriction_T2_Serveurs | OU Serveurs | Admins_T2 | accès réseau, session locale, session Bureau à distance |
| Restriction_T1_Clients | OU Ordinateurs | Admins_T1 | accès réseau, session locale, session Bureau à distance |

Dans le lab, les deux dernières n'étaient liées qu'à l'OU du site d'Abidjan. Les machines de Bingerville et de Bouaké n'étaient donc pas couvertes.

Un droit de refus l'emporte sur un droit d'autorisation. Même si Admins_T2 était administrateur local d'une machine, le refus de connexion s'applique quand même.

## Administrateurs locaux

Refuser des connexions ne suffit pas, il faut aussi donner des droits là où ils sont voulus :

- Admins_T1 est ajouté au groupe Administrateurs local de SRV-MBR
- Admins_T2 est ajouté au groupe Administrateurs local de CLIENT1, CLIENT2 et CLIENT3
- Admins_T0 est membre de Domain Admins

## Appliquer et vérifier

```powershell
gpupdate /force      # applique les GPO sans attendre le cycle normal
gpresult /r          # liste les GPO appliquées à la machine et à l'utilisateur
whoami /groups       # groupes du compte connecté
```

Sans `gpupdate /force`, une GPO nouvellement liée peut mettre jusqu'à 90 minutes à arriver sur une machine : le rapport du lab signale cette difficulté.

## Version script

`scripts/03-create-gpo-tiering.ps1` fait la même chose que la console, y compris pour les trois sites. Les droits utilisateur d'une GPO se trouvent dans un fichier `GptTmpl.inf` de SYSVOL : le script l'écrit, active l'extension de sécurité de la GPO et monte son numéro de version. Si une GPO créée ainsi ne s'applique pas, la rouvrir dans la console de gestion des stratégies de groupe est le premier réflexe.

## Une GPO en plus, hors lab

Dans le lab, rien n'empêchait un compte T0 de se connecter à un serveur ou à un poste. C'est le trou le plus gênant : les identifiants T0 pourraient alors rester sur une machine de niveau bas. Le script crée `Restriction_T0_Serveurs_Postes`, qui interdit à Admins_T0 les mêmes connexions sur les serveurs et les postes. L'option se coupe avec `.\03-create-gpo-tiering.ps1 -ProtegerT0 $false`.

Conséquence pratique : un administrateur qui doit intervenir sur un serveur utilise son compte T1, pas son compte T0.
