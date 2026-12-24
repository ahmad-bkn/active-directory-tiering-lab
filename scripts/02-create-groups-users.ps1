<#
  Étape 2 : groupes et comptes d'administration
  - groupes globaux de sécurité Admins_T0, Admins_T1, Admins_T2 (OU Groupes)
  - comptes admin.t0, admin.t1, admin.t2 (OU Abidjan > Utilisateurs)
  - Admins_T0 devient membre de Domain Admins : c'est ce qui donne aux comptes T0
    le droit d'administrer l'annuaire et les contrôleurs de domaine

  Le mot de passe initial est demandé à l'écran. Il n'est écrit nulle part.
  Chaque compte doit le changer à sa première connexion.
#>
. "$PSScriptRoot\00-config.ps1"

$cheminGroupes = "OU=Groupes,$DomaineDN"
$cheminAdmins  = "OU=Utilisateurs,OU=Abidjan,OU=Sites,$DomaineDN"

Write-Etape "Groupes d'administration"
foreach ($g in $GroupesAdmin) {
    if (Get-ADGroup -Filter "Name -eq '$g'") {
        Write-Host "  déjà présent : $g"
        continue
    }
    $niveau = $g.Split("_")[1]
    New-ADGroup -Name $g -SamAccountName $g -GroupScope Global -GroupCategory Security `
                -Path $cheminGroupes -Description "Administrateurs du niveau $niveau"
    Write-Host "  créé         : $g"
}

Write-Etape "Comptes d'administration"
$mdp = Read-Host "Mot de passe initial des comptes (12 caractères minimum)" -AsSecureString

$comptes = @(
    @{ Sam = "admin.t0"; Nom = "T0"; Groupe = "Admins_T0" },
    @{ Sam = "admin.t1"; Nom = "T1"; Groupe = "Admins_T1" },
    @{ Sam = "admin.t2"; Nom = "T2"; Groupe = "Admins_T2" }
)

foreach ($c in $comptes) {
    if (Get-ADUser -Filter "SamAccountName -eq '$($c.Sam)'") {
        Write-Host "  déjà présent : $($c.Sam)"
    }
    else {
        New-ADUser -Name "Admin $($c.Nom)" -GivenName "Admin" -Surname $c.Nom `
                   -SamAccountName $c.Sam -UserPrincipalName "$($c.Sam)@$Dns" `
                   -Path $cheminAdmins -AccountPassword $mdp -Enabled $true `
                   -ChangePasswordAtLogon $true -PasswordNeverExpires $false
        Write-Host "  créé         : $($c.Sam)"
    }
    Add-ADGroupMember -Identity $c.Groupe -Members $c.Sam -ErrorAction SilentlyContinue
}

Write-Etape "Admins_T0 dans Domain Admins"
Add-ADGroupMember -Identity "Domain Admins" -Members "Admins_T0" -ErrorAction SilentlyContinue
Write-Host "  fait"

Write-Host ""
Write-Host "Terminé."
