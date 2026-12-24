# Architecture du lab

## Le réseau

Le lab n'avait pas de réseau dédié. Les six machines virtuelles vivaient sur deux PC reliés au même point d'accès Wi-Fi, celui d'un téléphone en partage de connexion. Dans VMware Workstation, la carte virtuelle (VMnet0) est en mode Bridged sur la carte Wi-Fi de chaque PC. Les machines virtuelles se retrouvent ainsi sur le même réseau que leurs hôtes et se voient d'un PC à l'autre.

Le partage de connexion impose son adressage : 172.20.10.0/28, passerelle 172.20.10.1. Un /28 offre 14 adresses utilisables. Huit machines étaient en service, ce qui suffisait.

![Architecture du lab](../assets/architecture-lab.png)

## Les machines

| Machine | PC hôte | Adresse IP | Rôle | Système |
|---|---|---|---|---|
| SRV-DC1 | 1 | 172.20.10.2 | Contrôleur principal, DNS, FSMO | Windows Server 2022 Standard (évaluation) |
| SRV-DC2 | 1 | 172.20.10.3 | Contrôleur secondaire, DNS | Windows Server 2022 Standard (évaluation) |
| SRV-MBR | 1 | 172.20.10.6 | Serveur membre | Windows Server 2016 Standard (évaluation) |
| CLIENT1 | 2 | 172.20.10.8 | Poste utilisateur | Windows 10 Professionnel 22H2 |
| CLIENT2 | 2 | 172.20.10.9 | Poste utilisateur | Windows 10 Professionnel |
| CLIENT3 | 2 | 172.20.10.10 | Poste utilisateur | Windows 10 Professionnel |

Les trois serveurs avaient 4 Go de mémoire, 2 cœurs et 30 Go de disque. Masque 255.255.255.240 partout.

DNS : SRV-DC1 se pointe sur lui-même (127.0.0.1). SRV-DC2 pointe sur SRV-DC1. Le serveur membre et les postes ont SRV-DC1 en DNS préféré et SRV-DC2 en auxiliaire.

Le serveur membre tourne sous Windows Server 2016 et non 2022. Cela n'a pas gêné la jonction au domaine.

## La structure Active Directory

```
universite.local
├── Sites
│   ├── Abidjan
│   │   ├── Departements   (Langues, Histoire, Informatique)
│   │   ├── Utilisateurs
│   │   ├── Ordinateurs
│   │   └── Serveurs
│   ├── Bingerville        (même structure)
│   └── Bouake             (même structure)
└── Groupes                (Admins_T0, Admins_T1, Admins_T2)
```

Attention au mot « Sites » : ici c'est une OU ordinaire, un simple classement. Ce n'est pas la même chose que « Sites et services Active Directory », l'outil qui décrit la topologie réseau et la réplication. Dans cet outil, le lab n'avait qu'un seul site, `Default-First-Site-Name`. Les trois sites de l'université n'existent donc qu'au niveau des OU.

## Groupes et comptes

| Groupe (global, sécurité) | Compte | Rôle |
|---|---|---|
| Admins_T0 | admin.t0 | Administre l'annuaire et les contrôleurs de domaine (membre de Domain Admins) |
| Admins_T1 | admin.t1 | Administre les serveurs membres |
| Admins_T2 | admin.t2 | Administre les postes utilisateurs |

Les comptes sont dans l'OU Abidjan > Utilisateurs. Admins_T1 est ajouté aux administrateurs locaux du serveur membre, Admins_T2 à ceux des postes.
