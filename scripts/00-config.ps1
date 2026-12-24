<#
  Variables communes aux scripts de ce dossier.
  Chaque script commence par : . "$PSScriptRoot\00-config.ps1"

  À lancer sur un contrôleur de domaine, dans une console PowerShell ouverte en administrateur.
#>

Import-Module ActiveDirectory
Import-Module GroupPolicy

$Domaine   = Get-ADDomain
$DomaineDN = $Domaine.DistinguishedName
$Netbios   = $Domaine.NetBIOSName
$Dns       = $Domaine.DNSRoot

$Sites        = @("Abidjan", "Bingerville", "Bouake")
$SousOU       = @("Departements", "Utilisateurs", "Ordinateurs", "Serveurs")
$Departements = @("Langues", "Histoire", "Informatique")

$GroupesAdmin = @("Admins_T0", "Admins_T1", "Admins_T2")

$ServeursMembres = @("SRV-MBR")
$Postes          = @("CLIENT1", "CLIENT2", "CLIENT3")

function Write-Etape {
    param([string]$Texte)
    Write-Host ""
    Write-Host "== $Texte" -ForegroundColor Cyan
}
