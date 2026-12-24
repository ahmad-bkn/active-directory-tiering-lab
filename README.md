# Active Directory sécurisé : tiering T0 / T1 / T2 sous Windows Server 2022

![Windows Server](https://img.shields.io/badge/Windows%20Server-2022-0078D4?logo=windows&logoColor=white)
![Active Directory](https://img.shields.io/badge/Active%20Directory-AD%20DS-blue)
![PowerShell](https://img.shields.io/badge/PowerShell-scripts-5391FE?logo=powershell&logoColor=white)
![Licence](https://img.shields.io/badge/Licence-MIT-lightgrey)

Un domaine Active Directory pour une université de trois sites (Abidjan, Bingerville, Bouaké), monté dans un lab VMware pendant le cours d'Administration Système 1 (Master 1 ICIA, Université Polytechnique de Bingerville, 2025-2026).

Le dépôt réunit le rapport, les captures du lab, des scripts PowerShell pour refaire le montage et une couche de durcissement écrite après coup.

> L'idée : un administrateur de postes n'a rien à faire sur un contrôleur de domaine. On lui interdit d'y ouvrir une session, même avec son propre compte.

## Le lab

![Architecture du lab](assets/architecture-lab.png)

| Machine | Adresse IP | Rôle | Système |
|---|---|---|---|
| SRV-DC1 | 172.20.10.2 | Contrôleur de domaine principal, DNS, rôles FSMO | Windows Server 2022 |
| SRV-DC2 | 172.20.10.3 | Contrôleur de domaine secondaire | Windows Server 2022 |
| SRV-MBR | 172.20.10.6 | Serveur membre | Windows Server 2016 |
| CLIENT1 à CLIENT3 | 172.20.10.8 à .10 | Postes utilisateurs | Windows 10 |

Les six machines virtuelles tournaient sur deux PC (un pour les serveurs, un pour les postes) et partageaient le réseau d'un téléphone en point d'accès Wi-Fi, d'où le mode Bridged et le masque en /28.

## Ce qui a été fait dans le lab

- Domaine `universite.local`, deux contrôleurs de domaine, réplication vérifiée
- Une OU par site, avec départements (Langues, Histoire, Informatique), utilisateurs, ordinateurs et serveurs
- Trois groupes d'administration (`Admins_T0`, `Admins_T1`, `Admins_T2`) et un compte par niveau
- Trois GPO qui refusent la connexion selon le niveau
- Un serveur membre et trois postes joints au domaine, Bureau à distance activé

## Le modèle de tiering

![Modèle de tiering](assets/modele-tiering.png)

| Niveau | Groupe | Administre | GPO qui lui interdit le reste |
|---|---|---|---|
| T0 | Admins_T0 | Active Directory et contrôleurs de domaine | aucune (dans le lab) |
| T1 | Admins_T1 | Serveurs membres | `Restriction_T1_T2_CD` (contrôleurs), `Restriction_T1_Clients` (postes) |
| T2 | Admins_T2 | Postes utilisateurs | `Restriction_T1_T2_CD` (contrôleurs), `Restriction_T2_Serveurs` (serveurs) |

Chaque GPO refuse trois choses : l'accès réseau, la session locale et la session Bureau à distance. Le détail est dans [docs/03-modele-tiering-gpo.md](docs/03-modele-tiering-gpo.md).

## Ajouté après le lab

Le lab a été démonté après les tests. Les scripts ci-dessous prolongent le travail, ils ne font pas partie de ce qui a été testé :

- GPO supplémentaire qui interdit aux comptes T0 d'ouvrir une session sur les serveurs et les postes
- Liaison des GPO de restriction aux trois sites (dans le lab, seul Abidjan était couvert)
- Politique de mots de passe du domaine, politique renforcée pour les comptes d'administration
- Blocage des supports USB, pare-feu, Bureau à distance avec NLA, journalisation PowerShell
- Corbeille Active Directory

L'authentification multifacteur n'est pas dans la liste : Active Directory seul ne sait pas la faire. [docs/04-durcissement.md](docs/04-durcissement.md) explique pourquoi et ce qu'il faudrait ajouter.

## Résultats des tests (lab)

| Compte | Cible | Résultat |
|---|---|---|
| admin.t0 | SRV-DC1, SRV-DC2 | Connexion acceptée |
| admin.t1 | SRV-MBR | Connexion acceptée |
| admin.t1 | SRV-DC1, SRV-DC2 | Refusée par GPO |
| admin.t2 | CLIENT1, CLIENT2 | Connexion acceptée |
| admin.t2 | SRV-DC1, SRV-MBR | Refusée par GPO |

Un utilisateur créé sur SRV-DC1 est apparu sur SRV-DC2, et `netdom query fsmo` place les cinq rôles FSMO sur SRV-DC1. Les captures sont dans [`screenshots/`](screenshots). Les refus ont été notés dans le rapport mais pas tous capturés : voir [docs/05-tests-validation.md](docs/05-tests-validation.md).

## Refaire le montage

Prérequis : un contrôleur de domaine promu (domaine `universite.local`) et les machines jointes au domaine. Sur le contrôleur, dans une console PowerShell ouverte en administrateur :

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
cd .\scripts
.\01-create-ou.ps1                    # structure d'OU
.\02-create-groups-users.ps1          # groupes et comptes d'administration (mot de passe demandé)
.\03-create-gpo-tiering.ps1           # GPO de restriction et liens
.\04-membres-et-admins-locaux.ps1     # OU des machines, administrateurs locaux
.\05-hardening.ps1                    # durcissement
.\06-verify.ps1                       # contrôle de l'ensemble
```

Puis, sur chaque machine : `gpupdate /force`.

**État des scripts.** Leur syntaxe a été vérifiée avec l'analyseur PowerShell. Ils n'ont pas été rejoués sur le lab d'origine, qui n'existe plus : à essayer sur un lab neuf avant tout usage sérieux.

## Contenu du dépôt

```
active-directory-tiering-lab/
├── README.md
├── LICENSE
├── assets/                 schémas du lab et du modèle de tiering
├── docs/
│   ├── rapport-technique.docx
│   ├── 01-architecture.md
│   ├── 02-deploiement.md
│   ├── 03-modele-tiering-gpo.md
│   ├── 04-durcissement.md
│   ├── 05-tests-validation.md
│   └── 06-limites-ameliorations.md
├── screenshots/            captures du lab, classées par étape
└── scripts/                scripts PowerShell 00 à 06
```

## Mots de passe

Aucun mot de passe n'apparaît dans ce dépôt. Les comptes du lab utilisaient des mots de passe d'essai, jamais à reproduire en production. Le script 02 demande le mot de passe initial à l'écran, et chaque compte doit le changer à sa première connexion.

## Auteur

Ahmadou BAKOUAN, étudiant en Master 2 Ingénierie de la cybersécurité et de l'IA.
[LinkedIn](https://www.linkedin.com/in/ahmadou-bakouan/)

Encadrement du cours : M. Kragbe.

## Licence

MIT, voir [LICENSE](LICENSE).
