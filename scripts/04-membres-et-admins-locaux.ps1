<#
  Étape 4 : serveur membre et postes
  - range les comptes ordinateur dans les bonnes OU (Abidjan > Serveurs / Ordinateurs)
  - ajoute Admins_T1 aux administrateurs locaux du serveur membre
  - ajoute Admins_T2 aux administrateurs locaux des postes

  Prérequis : les machines sont déjà jointes au domaine.
  Le script passe par WinRM (Invoke-Command). Sur les postes Windows 10, WinRM n'est pas actif par défaut :
  lancer une fois "Enable-PSRemoting -Force" sur chaque poste, ou faire l'ajout à la main comme dans le lab.
#>
. "$PSScriptRoot\00-config.ps1"

$site       = "Abidjan"
$ouServeurs = "OU=Serveurs,OU=$site,OU=Sites,$DomaineDN"
$ouPostes   = "OU=Ordinateurs,OU=$site,OU=Sites,$DomaineDN"

function Move-OrdinateurDansOu {
    param([string]$Nom, [string]$Ou)
    $c = Get-ADComputer -Filter "Name -eq '$Nom'" -ErrorAction SilentlyContinue
    if (-not $c) {
        Write-Warning "$Nom n'est pas dans l'annuaire (machine pas encore jointe ?)"
        return $false
    }
    if ($c.DistinguishedName -notlike "*,$Ou") {
        Move-ADObject -Identity $c.DistinguishedName -TargetPath $Ou
        Write-Host "  $Nom déplacé vers $Ou"
    }
    else {
        Write-Host "  $Nom déjà dans la bonne OU"
    }
    return $true
}

function Add-AdminLocal {
    param([string]$Ordinateur, [string]$Groupe)
    try {
        Invoke-Command -ComputerName $Ordinateur -ErrorAction Stop -ArgumentList "$Netbios\$Groupe" -ScriptBlock {
            param($membre)
            # SID S-1-5-32-544 : le groupe Administrateurs, quelle que soit la langue du système
            $admins = Get-LocalGroup -SID "S-1-5-32-544"
            Add-LocalGroupMember -Group $admins -Member $membre -ErrorAction Stop
        }
        Write-Host "  $Groupe ajouté aux administrateurs locaux de $Ordinateur"
    }
    catch {
        if ($_.Exception.Message -match "already a member|déjà membre") {
            Write-Host "  $Groupe déjà administrateur local de $Ordinateur"
        }
        else {
            Write-Warning "$Ordinateur : $($_.Exception.Message)"
        }
    }
}

Write-Etape "Serveurs membres"
foreach ($s in $ServeursMembres) {
    if (Move-OrdinateurDansOu $s $ouServeurs) { Add-AdminLocal $s "Admins_T1" }
}

Write-Etape "Postes clients"
foreach ($p in $Postes) {
    if (Move-OrdinateurDansOu $p $ouPostes) { Add-AdminLocal $p "Admins_T2" }
}

Write-Host ""
Write-Host "Terminé. Sur chaque machine : gpupdate /force"
