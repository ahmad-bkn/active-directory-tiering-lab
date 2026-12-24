<#
  Étape 3 : GPO de restriction du modèle de tiering

  Trois GPO du lab :
    Restriction_T1_T2_CD     liée à Domain Controllers, refuse Admins_T1 et Admins_T2
    Restriction_T2_Serveurs  liée aux OU Serveurs,      refuse Admins_T2
    Restriction_T1_Clients   liée aux OU Ordinateurs,   refuse Admins_T1
  Dans le lab, les deux dernières n'étaient liées qu'au site d'Abidjan. Ici elles le sont aux trois sites.

  Une GPO supplémentaire, hors lab (paramètre -ProtegerT0, activé par défaut) :
    Restriction_T0_Serveurs_Postes  refuse Admins_T0 sur les serveurs membres et les postes,
                                    pour que les identifiants T0 ne restent jamais sur une machine de niveau inférieur.

  Droits refusés : accès réseau, session locale, session Bureau à distance
  (et ouverture en tant que service pour la GPO des contrôleurs de domaine).

  Comment ça marche : les droits utilisateur d'une GPO sont stockés dans un fichier GptTmpl.inf, dans SYSVOL.
  Le script écrit ce fichier, active l'extension "Paramètres de sécurité" sur la GPO, puis incrémente la version.
  L'équivalent manuel est décrit dans docs/03-modele-tiering-gpo.md.
#>
param([bool]$ProtegerT0 = $true)
. "$PSScriptRoot\00-config.ps1"

$sid = @{}
foreach ($g in $GroupesAdmin) { $sid[$g] = (Get-ADGroup $g).SID.Value }

function New-GpoRefusConnexion {
    param(
        [string]$Nom,
        [string[]]$Groupes,
        [switch]$RefuserService
    )

    $gpo = Get-GPO -Name $Nom -ErrorAction SilentlyContinue
    if (-not $gpo) {
        $gpo = New-GPO -Name $Nom -Comment "Tiering : refus de connexion pour $($Groupes -join ', ')"
    }

    $guid    = "{" + $gpo.Id.ToString().ToUpper() + "}"
    $racine  = "\\$Dns\SYSVOL\$Dns\Policies\$guid"
    $dossier = Join-Path $racine "Machine\Microsoft\Windows NT\SecEdit"
    New-Item -ItemType Directory -Path $dossier -Force | Out-Null

    $liste  = ($Groupes | ForEach-Object { "*" + $sid[$_] }) -join ","
    $lignes = @(
        "[Unicode]",
        "Unicode=yes",
        "[Version]",
        'signature="$CHICAGO$"',
        "Revision=1",
        "[Privilege Rights]",
        "SeDenyNetworkLogonRight = $liste",
        "SeDenyInteractiveLogonRight = $liste",
        "SeDenyRemoteInteractiveLogonRight = $liste"
    )
    if ($RefuserService) { $lignes += "SeDenyServiceLogonRight = $liste" }
    Set-Content -Path (Join-Path $dossier "GptTmpl.inf") -Value $lignes -Encoding Unicode

    # Active l'extension "Paramètres de sécurité" sur la GPO et monte la version
    $dnGpo    = "CN=$guid,CN=Policies,CN=System,$DomaineDN"
    $cseSecu  = "[{827D319E-6EAC-11D2-A4EA-00C04F79F83A}{803E14A0-B4FB-11D0-A0D0-00A0C90F574B}]"
    $objet    = Get-ADObject -Identity $dnGpo -Properties gPCMachineExtensionNames, versionNumber
    $extensions = [string]$objet.gPCMachineExtensionNames
    if ($extensions -notlike "*827D319E-6EAC-11D2-A4EA-00C04F79F83A*") {
        Set-ADObject -Identity $dnGpo -Replace @{ gPCMachineExtensionNames = ($extensions + $cseSecu) }
    }
    $version = [int]$objet.versionNumber + 1
    Set-ADObject -Identity $dnGpo -Replace @{ versionNumber = $version }
    Set-Content -Path (Join-Path $racine "GPT.INI") -Value @("[General]", "Version=$version") -Encoding Ascii

    Write-Host "  GPO prête : $Nom"
}

function Set-LienGpo {
    param([string]$Nom, [string]$Cible)
    $liens = (Get-GPInheritance -Target $Cible).GpoLinks
    if ($liens | Where-Object { $_.DisplayName -eq $Nom }) {
        Write-Host "  lien déjà présent : $Nom -> $Cible"
        return
    }
    New-GPLink -Name $Nom -Target $Cible -LinkEnabled Yes | Out-Null
    Write-Host "  lié : $Nom -> $Cible"
}

Write-Etape "Création des GPO"
New-GpoRefusConnexion -Nom "Restriction_T1_T2_CD"    -Groupes "Admins_T1", "Admins_T2" -RefuserService
New-GpoRefusConnexion -Nom "Restriction_T2_Serveurs" -Groupes "Admins_T2"
New-GpoRefusConnexion -Nom "Restriction_T1_Clients"  -Groupes "Admins_T1"
if ($ProtegerT0) {
    New-GpoRefusConnexion -Nom "Restriction_T0_Serveurs_Postes" -Groupes "Admins_T0"
}

Write-Etape "Liaison des GPO"
Set-LienGpo "Restriction_T1_T2_CD" "OU=Domain Controllers,$DomaineDN"
foreach ($site in $Sites) {
    $ouServeurs = "OU=Serveurs,OU=$site,OU=Sites,$DomaineDN"
    $ouPostes   = "OU=Ordinateurs,OU=$site,OU=Sites,$DomaineDN"
    Set-LienGpo "Restriction_T2_Serveurs" $ouServeurs
    Set-LienGpo "Restriction_T1_Clients"  $ouPostes
    if ($ProtegerT0) {
        Set-LienGpo "Restriction_T0_Serveurs_Postes" $ouServeurs
        Set-LienGpo "Restriction_T0_Serveurs_Postes" $ouPostes
    }
}

Write-Host ""
Write-Host "Terminé. Sur chaque machine : gpupdate /force"
