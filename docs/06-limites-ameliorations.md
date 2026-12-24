# Limites et améliorations

## Limites du lab

- **Les deux plus gros trous.** Aucun compte T0 n'était empêché d'ouvrir une session sur un serveur ou un poste. Et les GPO de restriction ne couvraient que les OU d'Abidjan.
- **Un seul site Active Directory.** Les trois sites de l'université n'existent que comme OU. Aucun sous-réseau ni lien de site n'a été défini dans « Sites et services Active Directory ».
- **Comptes de lab.** Mots de passe simples qui n'expiraient pas, sans second facteur.
- **DNS de SRV-DC1** : il ne se pointait que sur lui-même. Après la promotion de SRV-DC2, il aurait fallu ajouter SRV-DC2 en DNS auxiliaire.
- **Équipements réseau.** Le niveau T2 devait aussi couvrir les équipements réseau, il n'y en avait pas dans le lab.
- **Preuves de refus.** Voir [05-tests-validation.md](05-tests-validation.md).
- **Environnement.** Machines d'évaluation, réseau partagé avec un téléphone, tout sur deux PC.

## Déjà traité par les scripts

Protection du T0, liaison aux trois sites, mots de passe et verrouillage, blocage USB, pare-feu, NLA, journalisation PowerShell, corbeille AD. Voir [04-durcissement.md](04-durcissement.md).

## À faire ensuite

1. **Sites et sous-réseaux AD** : un site par ville, avec ses sous-réseaux, pour que la réplication suive la géographie.
2. **LAPS** : un mot de passe administrateur local différent sur chaque machine.
3. **Postes d'administration dédiés** : les comptes T0 ne servent que depuis une machine réservée.
4. **Second facteur** pour les administrateurs, avec une PKI et des cartes à puce ou une solution d'identité hybride.
5. **Audit avancé** des ouvertures de session et des modifications de groupes sensibles, envoyé vers un SIEM.
6. **DHCP et DFS** : attribution automatique des adresses, partage de fichiers entre sites.
7. **Sauvegarde** de l'état du système des contrôleurs de domaine, avec un test de restauration.
8. **Délégation de contrôle** par OU plutôt que des droits larges : par exemple, laisser les responsables de département gérer les comptes de leur OU.
