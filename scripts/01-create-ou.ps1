<#
  Étape 1 : structure d'OU
  Crée Sites > (Abidjan, Bingerville, Bouake) > (Departements, Utilisateurs, Ordinateurs, Serveurs)
  et, dans Departements, les trois départements. Crée aussi l'OU Groupes.
  Le script peut être relancé : une OU qui existe déjà est simplement signalée.
#>
. "$PSScriptRoot\00-config.ps1"

function New-OuSiAbsente {
    param([string]$Nom, [string]$Chemin)
    $dn = "OU=$Nom,$Chemin"
    $existe = Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -ErrorAction SilentlyContinue
    if ($existe) {
        Write-Host "  déjà présente : $dn"
        return
    }
    New-ADOrganizationalUnit -Name $Nom -Path $Chemin -ProtectedFromAccidentalDeletion $true
    Write-Host "  créée         : $dn"
}

Write-Etape "Structure d'OU"
New-OuSiAbsente "Sites"   $DomaineDN
New-OuSiAbsente "Groupes" $DomaineDN

$cheminSites = "OU=Sites,$DomaineDN"
foreach ($site in $Sites) {
    New-OuSiAbsente $site $cheminSites
    foreach ($ou in $SousOU) {
        New-OuSiAbsente $ou "OU=$site,$cheminSites"
    }
    foreach ($dep in $Departements) {
        New-OuSiAbsente $dep "OU=Departements,OU=$site,$cheminSites"
    }
}

Write-Host ""
Write-Host "Terminé."
