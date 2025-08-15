<#
    Script : infra-init.ps1
    Objectif : Déploiement automatisé d’une infrastructure Active Directory pour PME (30 utilisateurs)
    Environnement : Windows Server 2025
    Auteur : [Herve D]
#>

# Vérification des droits admin
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Warning "❌ Ce script doit être exécuté en tant qu'administrateur."
    exit 1
}

#=======================
# 🔧 Paramètres
#=======================
$StatusFile    = "C:\Infra-AutoSys-TSSR\setup-status.txt"
$CsvPath       = "C:\Infra-AutoSys-TSSR\data\users.csv"
$PartageRoot   = "C:\Partage"
$DomainName    = "tt.local"
$NetbiosName   = "TT"
$SafeModePwd   = ConvertTo-SecureString "Admin@2025" -AsPlainText -Force
$InterfaceAlias = "Ethernet0"
$Hostname       = "SRV-DC01"

#=======================
# 🛠 Fonctions
#=======================
function IsStepDone($step) {
    return ((Test-Path $StatusFile) -and (Select-String -Path $StatusFile -Pattern "^$step$" -Quiet))
}
function MarkStepDone($step) {
    Add-Content -Path $StatusFile -Value $step
}
if (!(Test-Path $StatusFile)) {
    New-Item -ItemType File -Path $StatusFile -Force | Out-Null
}

#=======================
# 💻 Étape 1 : Nom machine
#=======================
if (-not (IsStepDone "HOSTNAME")) {
    if ((Get-ComputerInfo).CsName -ne $Hostname) {
        Rename-Computer -NewName $Hostname -Force -Restart
        exit
    } else {
        MarkStepDone "HOSTNAME"
    }
}

#=======================
# 📦 Étape 2 : Rôles AD/DNS
#=======================
if (-not (IsStepDone "ROLES_AD_DNS")) {
    Install-WindowsFeature -Name AD-Domain-Services, DNS -IncludeManagementTools
    MarkStepDone "ROLES_AD_DNS"
}

#=======================
# 🏢 Étape 3 : Promotion DC
#=======================
if (-not (IsStepDone "PROMO_DC")) {
    Install-ADDSForest -DomainName $DomainName -DomainNetbiosName $NetbiosName -SafeModeAdministratorPassword $SafeModePwd -InstallDNS -Force:$true -NoRebootOnCompletion:$true
    MarkStepDone "PROMO_DC"
    Restart-Computer -Force
    exit
}

#=======================
# 🏗️ Étape 4 : Création OUs
#=======================
if (-not (IsStepDone "OU_CREATION")) {
    # Crée l'OU "Utilisateurs"
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq 'Utilisateurs'" -ErrorAction SilentlyContinue)) {
        New-ADOrganizationalUnit -Name "Utilisateurs" -Path "DC=tt,DC=local"
    }

    # Sous-OUs
    $sousOUs = "Direction", "RH", "Compta", "IT", "Production", "Stagiaires"
    foreach ($ou in $sousOUs) {
        $ouPath = "OU=Utilisateurs,DC=tt,DC=local"
        if (-not (Get-ADOrganizationalUnit -LDAPFilter "(distinguishedName=OU=$ou,$ouPath)" -ErrorAction SilentlyContinue)) {
            New-ADOrganizationalUnit -Name $ou -Path $ouPath
        }
    }

    # OUs à la racine
    $racineOUs = "Groupes", "Ordinateurs"
    foreach ($ou in $racineOUs) {
        if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$ou'" -ErrorAction SilentlyContinue)) {
            New-ADOrganizationalUnit -Name $ou -Path "DC=tt,DC=local"
        }
    }

    MarkStepDone "OU_CREATION"
}

#=======================
# 👥 Étape 5 : Groupes
#=======================
$groupes = @(
    "G_Direction_RW",
    "G_RH_RW",
    "G_Compta_RW",
    "G_IT_Admin",
    "G_Production_RW",
    "G_Stagiaires_RW",  # ✅ Correction ici : était 'G_Stagiaires_R'
    "G_IT_RW"
)
if (-not (IsStepDone "GROUPES_CREATION")) {
    foreach ($groupe in $groupes) {
        if (-not (Get-ADGroup -Filter "Name -eq '$groupe'" -ErrorAction SilentlyContinue)) {
            New-ADGroup -Name $groupe -GroupScope Global -GroupCategory Security -Path "OU=Groupes,DC=tt,DC=local"
        }
    }
    MarkStepDone "GROUPES_CREATION"
}

#=======================
# 👤 Étape 6 : Utilisateurs CSV
#=======================
if (-not (Test-Path $CsvPath)) {
    Write-Host "❌ Le fichier $CsvPath est introuvable." -ForegroundColor Red
    exit 1
}

$users = Import-Csv -Path $CsvPath -Delimiter ','

foreach ($user in $users) {
    if ([string]::IsNullOrWhiteSpace($user.Prenom) -or
        [string]::IsNullOrWhiteSpace($user.Nom) -or
        [string]::IsNullOrWhiteSpace($user.Identifiant) -or
        [string]::IsNullOrWhiteSpace($user.MotDePasse) -or
        [string]::IsNullOrWhiteSpace($user.OU)) {
        
        Write-Warning "⛔ Ligne incomplète ou invalide, utilisateur ignoré : $($user | Out-String)"
        continue
    }

    $fullName = "$($user.Prenom) $($user.Nom)"
    $username = $user.Identifiant
    $ouPath = "OU=$($user.OU),OU=Utilisateurs,DC=tt,DC=local"
    $groupName = "G_$($user.OU)_RW"

    # Vérifie si l’OU existe
    if (-not (Get-ADOrganizationalUnit -LDAPFilter "(distinguishedName=$ouPath)" -ErrorAction SilentlyContinue)) {
        Write-Warning "❗ OU introuvable pour utilisateur : $ouPath"
        continue
    }

    if (Get-ADUser -Filter { SamAccountName -eq $username } -ErrorAction SilentlyContinue) {
        Write-Host "ℹ️ L'utilisateur '$username' existe déjà."
        continue
    }

    try {
        $securePass = ConvertTo-SecureString $user.MotDePasse -AsPlainText -Force

        New-ADUser -Name $fullName `
                   -GivenName $user.Prenom `
                   -Surname $user.Nom `
                   -SamAccountName $username `
                   -UserPrincipalName "$username@$DomainName" `
                   -AccountPassword $securePass `
                   -Enabled $true `
                   -Path $ouPath `
                   -ChangePasswordAtLogon $true

        Write-Host "✅ Utilisateur '$fullName' créé."

        # Ajout au groupe s'il existe
        if (Get-ADGroup -Filter "Name -eq '$groupName'") {
            Add-ADGroupMember -Identity $groupName -Members $username
            Write-Host "➕ Ajouté au groupe '$groupName'"
        } else {
            Write-Warning "❗ Groupe '$groupName' introuvable."
        }

    } catch {
        Write-Host "❌ Erreur création utilisateur '$fullName' : $_"
    }
}

#=======================
# 🗂️ Étape 7 : Dossiers partagés
#=======================
if (-not (IsStepDone "SHARES_CREATION")) {
    if (-not (Test-Path $PartageRoot)) {
        New-Item -Path $PartageRoot -ItemType Directory
    }
    $dirs = "Direction", "RH", "Compta", "IT", "Production", "Stagiaires"
    foreach ($dir in $dirs) {
        $path = Join-Path $PartageRoot $dir
        if (-not (Test-Path $path)) {
            New-Item -Path $path -ItemType Directory
        }
    }
    MarkStepDone "SHARES_CREATION"
}

#=======================
# 🔐 Étape 8 : Création des partages SMB et permissions
#=======================
if (-not (IsStepDone "SHARES_SMB_CREATION")) {
    $shares = @{
        "Direction"  = "G_Direction_RW"
        "RH"         = "G_RH_RW"
        "Compta"     = "G_Compta_RW"
        "IT"         = "G_IT_RW"
        "Production" = "G_Production_RW"
        "Stagiaires" = "G_Stagiaires_RW"
    }

    foreach ($shareName in $shares.Keys) {
        $path = Join-Path $PartageRoot $shareName
        $group = $shares[$shareName]

        # Vérifie si le partage existe déjà
        if (-not (Get-SmbShare -Name $shareName -ErrorAction SilentlyContinue)) {
            try {
                New-SmbShare -Name $shareName -Path $path -Description "Partage $shareName" -FullAccess $group
                Write-Host "✅ Partage SMB '$shareName' créé."
            } catch {
                Write-Warning "❌ Erreur création partage '$shareName' : $_"
            }
        } else {
            Write-Host "ℹ️ Le partage SMB '$shareName' existe déjà."
        }

        # Applique permissions NTFS (FullControl) au groupe
        try {
            $acl = Get-Acl -Path $path
            $accessRule = New-Object System.Security.AccessControl.FileSystemAccessRule($group, "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow")
            $acl.SetAccessRule($accessRule)
            Set-Acl -Path $path -AclObject $acl
            Write-Host "🔐 Permissions NTFS appliquées pour '$group' sur '$path'."
        } catch {
            Write-Warning "❌ Erreur application permissions NTFS sur '$path' : $_"
        }
    }

    MarkStepDone "SHARES_SMB_CREATION"
}




Write-Host "`n🎉 Toutes les étapes sont terminées !"
