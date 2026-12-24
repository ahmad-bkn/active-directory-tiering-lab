<#
  Étape 6 : vérification
  Contrôle ce que les scripts 01 à 05 doivent avoir produit, puis affiche l'état de la réplication
  et la position des rôles FSMO. Le script ne modifie rien.
#>
. "$PSScriptRoot\00-config.ps1"

$resultats = @()

function Test-Point {
    param([string]$Libelle, [scriptblock]$Test)
    try   { $ok = [bool](& $Test) }
    catch { $ok = $false }
    $script:resultats += [pscustomobject]@{
        Verification = $Libelle
        Resultat     = $(if ($ok) { "OK" } else { "ECHEC" })
    }
}

# Structure d'OU
foreach ($site in $Sites) {
    Test-Point "OU $site : 4 sous-OU et 3 départements" {
        $base = "OU=$site,OU=Sites,$DomaineDN"
        ($SousOU | Where-Object { Get-ADOrganizationalUnit -Filter "DistinguishedName -eq 'OU=$_,$base'" }).Count -eq 4 -and
        ($Departements | Where-Object { Get-ADOrganizationalUnit -Filter "DistinguishedName -eq 'OU=$_,OU=Departements,$base'" }).Count -eq 3
    }
}

# Groupes et comptes
foreach ($g in $GroupesAdmin) {
    Test-Point "Groupe $g existe (portée globale, sécurité)" {
        $grp = Get-ADGroup -Filter "Name -eq '$g'"
        $grp.GroupScope -eq "Global" -and $grp.GroupCategory -eq "Security"
    }
}
foreach ($n in 0..2) {
    Test-Point "admin.t$n est membre de Admins_T$n" {
        (Get-ADGroupMember -Identity "Admins_T$n").SamAccountName -contains "admin.t$n"
    }
}
Test-Point "Admins_T0 est membre de Domain Admins" {
    (Get-ADGroupMember -Identity "Domain Admins").Name -contains "Admins_T0"
}

# GPO : existence, droits refusés, liens
$gpoAttendues = @("Restriction_T1_T2_CD", "Restriction_T2_Serveurs", "Restriction_T1_Clients")
foreach ($nom in $gpoAttendues) {
    Test-Point "GPO $nom existe et refuse la connexion RDP" {
        (Get-GPOReport -Name $nom -ReportType Xml) -match "SeDenyRemoteInteractiveLogonRight"
    }
}
Test-Point "Restriction_T1_T2_CD liée à Domain Controllers" {
    (Get-GPInheritance -Target "OU=Domain Controllers,$DomaineDN").GpoLinks.DisplayName -contains "Restriction_T1_T2_CD"
}
foreach ($site in $Sites) {
    Test-Point "Liens GPO du site $site (Serveurs et Ordinateurs)" {
        (Get-GPInheritance -Target "OU=Serveurs,OU=$site,OU=Sites,$DomaineDN").GpoLinks.DisplayName -contains "Restriction_T2_Serveurs" -and
        (Get-GPInheritance -Target "OU=Ordinateurs,OU=$site,OU=Sites,$DomaineDN").GpoLinks.DisplayName -contains "Restriction_T1_Clients"
    }
}

# Durcissement
Test-Point "Mot de passe du domaine : 12 caractères minimum" { (Get-ADDefaultDomainPasswordPolicy).MinPasswordLength -ge 12 }
Test-Point "PSO-Admins appliquée aux trois groupes" {
    (Get-ADFineGrainedPasswordPolicySubject -Identity "PSO-Admins").Count -eq 3
}
Test-Point "GPO Durcissement_Postes_Serveurs existe" { Get-GPO -Name "Durcissement_Postes_Serveurs" }

# Réplication
Test-Point "Au moins deux contrôleurs de domaine" { (Get-ADDomainController -Filter *).Count -ge 2 }
Test-Point "Aucune erreur de réplication" { (Get-ADReplicationFailure -Target $Dns -Scope Domain).Count -eq 0 }

Write-Etape "Résultats"
$resultats | Format-Table -AutoSize

Write-Etape "Réplication (repadmin)"
repadmin /replsummary

Write-Etape "Rôles FSMO"
netdom query fsmo

if ($resultats | Where-Object { $_.Resultat -eq "ECHEC" }) { exit 1 }
