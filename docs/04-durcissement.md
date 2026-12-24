# Durcissement

Cette page décrit ce qui a été ajouté après le lab, avec `scripts/05-hardening.ps1`. Le lab d'origine ne contenait rien de tout cela. Les réglages sont connus et courants, mais ils n'ont pas été rejoués sur un lab : voir la fin de la page pour la façon de les valider.

## Ce que fait le script

| Mesure | Réglage | Pourquoi |
|---|---|---|
| Mots de passe du domaine | 12 caractères, complexité, historique de 24, âge maximal 90 jours | Le lab avait des mots de passe simples qui n'expiraient jamais |
| Verrouillage | 5 essais, verrouillage 30 minutes | Freine les attaques par essais répétés |
| Comptes d'administration | `PSO-Admins` : 16 caractères, 60 jours, verrouillage après 3 essais | Un compte d'admin est une cible : on lui demande plus |
| Supports amovibles | `Deny_All = 1` (GPO) | Pas de clé USB sur les postes, les serveurs et les contrôleurs |
| Exécution automatique | `NoDriveTypeAutoRun = 255` | Évite le lancement automatique d'un programme depuis un support |
| Pare-feu Windows | Activé sur les profils domaine, privé et public | Un poste ne doit pas rester ouvert parce qu'un profil a été oublié |
| Bureau à distance | NLA obligatoire, couche TLS, chiffrement élevé | L'authentification se fait avant l'ouverture de la session |
| Journalisation PowerShell | Blocs de script enregistrés | Laisse une trace de ce qui a été exécuté |
| Corbeille AD | Activée | Permet de récupérer un objet supprimé par erreur |

La GPO `Durcissement_Postes_Serveurs` est liée à l'OU Sites et à Domain Controllers, ce qui couvre toutes les machines des trois sites.

## Précautions à connaître

- **USB.** Le blocage vaut aussi pour les administrateurs et touche toutes les classes de supports amovibles (clés, disques externes, CD/DVD, appareils portables). À tester avant de le généraliser, notamment pour une installation depuis un disque monté.
- **Mots de passe.** Les comptes créés par le script doivent changer leur mot de passe à la première connexion, et le nouveau mot de passe doit respecter la politique de leur groupe.
- **Bureau à distance.** Avec NLA, une machine qui n'est pas dans le domaine ne peut pas se connecter simplement.
- **Corbeille AD.** L'activation ne peut pas être annulée sur une forêt.

## Ce qui n'est pas fait

**L'authentification multifacteur.** Active Directory sur site ne l'offre pas seul. Les voies habituelles :

- cartes à puce ou clés FIDO2 pour les administrateurs, ce qui demande une infrastructure à clé publique ;
- Windows Hello Entreprise, qui demande aussi une PKI ou une confiance cloud ;
- un fournisseur d'identité hybride comme Microsoft Entra ID, avec accès conditionnel.

Faute de PKI ni de service d'identité dans le lab, le script ne simule pas le MFA.

**Le groupe Protected Users.** Il bloquerait NTLM pour ses membres, et nous nous connections au Bureau à distance par adresse IP, donc en NTLM. Il faudrait passer aux noms de machines et à Kerberos avant de l'utiliser.

**Les autres pistes** (LAPS, postes d'administration dédiés, audit avancé envoyé vers un SIEM) sont dans [06-limites-ameliorations.md](06-limites-ameliorations.md).

## Valider ces scripts

Pour les essayer sans risque, deux machines virtuelles suffisent : un contrôleur Windows Server et un poste Windows 10 joint au domaine.

1. Promouvoir le contrôleur dans un nouveau domaine `universite.local`.
2. Exécuter les scripts 01 à 05, puis 06.
3. Joindre le poste, lancer `gpupdate /force`, puis brancher une clé USB : l'accès doit être refusé.
4. Ouvrir une session avec `admin.t2` sur le contrôleur : elle doit être refusée.
5. Sur le poste, `gpresult /r` doit lister `Durcissement_Postes_Serveurs` et `Restriction_T1_Clients`.
