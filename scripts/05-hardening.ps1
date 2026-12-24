<#
  Étape 5 : durcissement
  Ces mesures ne faisaient pas partie du lab d'origine. Elles complètent le modèle de tiering.

    1. Politique de mots de passe et de verrouillage du domaine
    2. Politique plus stricte pour les comptes d'administration (PSO)
    3. GPO "Durcissement_Postes_Serveurs" :
         - blocage des supports de stockage amovibles (USB)
         - désactivation de l'exécution automatique
         - pare-feu Windows activé sur les trois profils
         - Bureau à distance : authentification NLA obligatoire, chiffrement élevé
         - journalisation des blocs de script PowerShell
    4. Corbeille Active Directory

  Une GPO unique, liée à l'OU Sites (postes et serveurs des trois sites) et à Domain Controllers.

  Ce que ce script ne fait pas : l'authentification multifacteur. Active Directory seul ne sait pas la gérer.
  Il faut ajouter une brique : cartes à puce ou Windows Hello Entreprise (avec une PKI), ou un fournisseur
  d'identité hybride (Microsoft Entra ID, par exemple). Voir docs/04-durcissement.md.
#>
. "$PSScriptRoot\00-config.ps1"

# 1. Mots de passe et verrouillage du domaine -----------------------------------------------------------
Write-Etape "Politique de mots de passe du domaine"
Set-ADDefaultDomainPasswordPolicy -Identity $Dns `
    -MinPasswordLength 12 -ComplexityEnabled $true -PasswordHistoryCount 24 `
    -MaxPasswordAge (New-TimeSpan -Days 90) -MinPasswordAge (New-TimeSpan -Days 1) `
    -LockoutThreshold 5 -LockoutDuration (New-TimeSpan -Minutes 30) `
    -LockoutObservationWindow (New-TimeSpan -Minutes 30) -ReversibleEncryptionEnabled $false
Write-Host "  12 caractères minimum, complexité, historique de 24, verrouillage après 5 essais"

# 2. Politique renforcée pour les administrateurs ---------------------------------------------------------
Write-Etape "Politique des comptes d'administration (PSO-Admins)"
if (-not (Get-ADFineGrainedPasswordPolicy -Filter "Name -eq 'PSO-Admins'")) {
    New-ADFineGrainedPasswordPolicy -Name "PSO-Admins" -Precedence 10 `
        -MinPasswordLength 16 -ComplexityEnabled $true -PasswordHistoryCount 24 `
        -MaxPasswordAge (New-TimeSpan -Days 60) -MinPasswordAge (New-TimeSpan -Days 1) `
        -LockoutThreshold 3 -LockoutDuration (New-TimeSpan -Minutes 30) `
        -LockoutObservationWindow (New-TimeSpan -Minutes 30) -ReversibleEncryptionEnabled $false
    Write-Host "  PSO-Admins créée"
}
Add-ADFineGrainedPasswordPolicySubject -Identity "PSO-Admins" -Subjects $GroupesAdmin
Write-Host "  appliquée à : $($GroupesAdmin -join ', ') (16 caractères, 60 jours, verrouillage après 3 essais)"

# 3. GPO de durcissement ---------------------------------------------------------------------------------
Write-Etape "GPO Durcissement_Postes_Serveurs"
$nom = "Durcissement_Postes_Serveurs"
$gpo = Get-GPO -Name $nom -ErrorAction SilentlyContinue
if (-not $gpo) { $gpo = New-GPO -Name $nom -Comment "Durcissement de base : USB, pare-feu, RDP, journalisation" }

function Set-ValeurGpo {
    param([string]$Cle, [string]$Valeur, [int]$Donnee)
    Set-GPRegistryValue -Name $nom -Key $Cle -ValueName $Valeur -Type DWord -Value $Donnee | Out-Null
}

# Supports amovibles : refus de tout accès, exécution automatique coupée
Set-ValeurGpo "HKLM\SOFTWARE\Policies\Microsoft\Windows\RemovableStorageDevices" "Deny_All" 1
Set-ValeurGpo "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" "NoDriveTypeAutoRun" 255
Write-Host "  supports amovibles bloqués, exécution automatique désactivée"

# Pare-feu Windows activé sur les trois profils
foreach ($profil in "DomainProfile", "StandardProfile", "PublicProfile") {
    Set-ValeurGpo "HKLM\SOFTWARE\Policies\Microsoft\WindowsFirewall\$profil" "EnableFirewall" 1
}
Write-Host "  pare-feu activé (domaine, privé, public)"

# Bureau à distance : NLA obligatoire, couche TLS, chiffrement élevé
$cleRdp = "HKLM\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services"
Set-ValeurGpo $cleRdp "UserAuthentication" 1
Set-ValeurGpo $cleRdp "SecurityLayer" 2
Set-ValeurGpo $cleRdp "MinEncryptionLevel" 3
Write-Host "  Bureau à distance : NLA obligatoire"

# Journalisation des scripts PowerShell
Set-ValeurGpo "HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging" "EnableScriptBlockLogging" 1
Write-Host "  journalisation PowerShell activée"

# Liens : toutes les machines des trois sites, plus les contrôleurs de domaine
foreach ($cible in @("OU=Sites,$DomaineDN", "OU=Domain Controllers,$DomaineDN")) {
    $liens = (Get-GPInheritance -Target $cible).GpoLinks
    if (-not ($liens | Where-Object { $_.DisplayName -eq $nom })) {
        New-GPLink -Name $nom -Target $cible -LinkEnabled Yes | Out-Null
        Write-Host "  lié à : $cible"
    }
}

# 4. Corbeille Active Directory --------------------------------------------------------------------------
Write-Etape "Corbeille Active Directory"
$corbeille = Get-ADOptionalFeature -Filter "Name -eq 'Recycle Bin Feature'"
if ($corbeille.EnabledScopes.Count -eq 0) {
    Enable-ADOptionalFeature -Identity "Recycle Bin Feature" -Scope ForestOrConfigurationSet `
        -Target $Dns -Confirm:$false
    Write-Host "  activée (opération irréversible sur la forêt)"
}
else {
    Write-Host "  déjà activée"
}

Write-Host ""
Write-Host "Terminé. Sur chaque machine : gpupdate /force"
