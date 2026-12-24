# Déploiement pas à pas

Ordre suivi pendant le lab (19 et 20 juin 2026). Chaque étape renvoie vers ses captures. Les équivalents PowerShell sont dans [`scripts/`](../scripts).

## 1. Machines et réseau

On crée les machines virtuelles dans VMware Workstation (4 Go, 2 cœurs, 30 Go pour les serveurs), puis on met VMnet0 en mode Bridged sur la carte Wi-Fi de chaque PC.

Captures : [`screenshots/01-infrastructure`](../screenshots/01-infrastructure)

## 2. SRV-DC1, le premier contrôleur

1. Adresse fixe 172.20.10.2, passerelle 172.20.10.1, DNS 127.0.0.1.
2. Renommage en SRV-DC1, redémarrage.
3. Ajout des rôles Services de domaine Active Directory et Serveur DNS.
4. Promotion : nouvelle forêt `universite.local`, mot de passe DSRM, le reste par défaut.
5. Redémarrage automatique, connexion avec `UNIVERSITE\Administrateur`.

Captures : [`screenshots/02-controleurs-domaine`](../screenshots/02-controleurs-domaine) (fichiers 01 à 03)

## 3. Les OU, les groupes et les comptes

On crée l'OU Sites avec ses trois sites, chacun avec Departements, Utilisateurs, Ordinateurs et Serveurs, puis les trois départements. Ensuite les groupes Admins_T0, Admins_T1 et Admins_T2, les trois comptes et l'ajout de chaque compte à son groupe.

Captures : [`screenshots/03-ou-groupes`](../screenshots/03-ou-groupes)
Script : `01-create-ou.ps1` puis `02-create-groups-users.ps1`

## 4. Les GPO de restriction

Trois GPO, créées dans la console de gestion des stratégies de groupe, puis liées. Détail et justification dans [03-modele-tiering-gpo.md](03-modele-tiering-gpo.md).

Captures : [`screenshots/04-gpo`](../screenshots/04-gpo)
Script : `03-create-gpo-tiering.ps1`

## 5. SRV-DC2, le second contrôleur

1. Adresse fixe 172.20.10.3, DNS 172.20.10.2 (SRV-DC1). Ping vers SRV-DC1 pour vérifier.
2. Renommage en SRV-DC2.
3. Jonction au domaine `universite.local`, puis redémarrage. On l'a faite avant d'installer le rôle.
4. Ajout des rôles AD DS et DNS.
5. Promotion : « Ajouter un contrôleur de domaine à un domaine existant », réplication depuis SRV-DC1.

L'assistant affiche un avertissement sur la délégation DNS. Il est sans conséquence dans un lab.

Captures : [`screenshots/02-controleurs-domaine`](../screenshots/02-controleurs-domaine) (fichiers 04 à 09)

## 6. Le serveur membre et les postes

Pour SRV-MBR puis CLIENT1 à CLIENT3 : adresse fixe (DNS 172.20.10.2 et .3), renommage, jonction au domaine. Les comptes ordinateur sont ensuite rangés dans Abidjan > Serveurs et Abidjan > Ordinateurs. Admins_T1 devient administrateur local du serveur membre, Admins_T2 des postes.

Captures : [`screenshots/05-serveur-membre-et-clients`](../screenshots/05-serveur-membre-et-clients)
Script : `04-membres-et-admins-locaux.ps1`

## 7. Bureau à distance

Activé sur les deux contrôleurs, le serveur membre et les postes, avec l'authentification au niveau du réseau (NLA) cochée.

Captures : [`screenshots/06-bureau-a-distance`](../screenshots/06-bureau-a-distance)

## 8. Application des GPO et réplication

`gpupdate /force` sur chaque machine, puis `gpresult /r` pour voir quelles GPO s'appliquent. Création d'un utilisateur de test sur SRV-DC1, vérification sur SRV-DC2, réplication forcée depuis « Sites et services Active Directory », puis `netdom query fsmo`.

Captures : [`screenshots/07-replication`](../screenshots/07-replication)
