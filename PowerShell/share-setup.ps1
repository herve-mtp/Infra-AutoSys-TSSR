<#
.SYNOPSIS
    Script pro de création de partages réseau avec droits NTFS + journalisation.
.DESCRIPTION
    Crée plusieurs partages SMB avec permissions précises.
    Permet aussi d'afficher l'état, tester sans exécuter, ou supprimer un partage.
.AUTEUR
    Hervé D – Projet Infra-AutoSys-TSSR
#>

# =====================[ PARAMÈTRES ]=======================

# Mets à jour ici les groupes exacts créés dans AD (avec ton nom Netbios)
$NetbiosName = "TT"

$shares = @(
    @{ Name = "Admins"; Path = "C:\Partages\Admins"; Group = "$NetbiosName\G_IT_Admin"; Access = "FullControl" },
    @{ Name = "IT";     Path = "C:\Partages\IT";     Group = "$NetbiosName\G_IT_Admin"; Access = "Modify" },
    @{ Name = "Users";  Path = "C:\Partages\Users";  Group = "$NetbiosName\G_Production_RW"; Access = "ReadAndExecute" }
)

$logFile = "C:\Scripts\logs\share-setup.log"
New-Item -ItemType Directory -Force -Path (Split-Path $logFile) | Out-Null

$DryRun = $false

# =====================[ FONCTIONS UTILES ]=======================

function Log($msg) {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $logFile -Value "$timestamp - $msg"
    Write-Host $msg
}

function Confirm-Action {
    param ($Message)
    $choice = Read-Host "$Message (O/N)"
    if ($choice -ne "O" -and $choice -ne "o") {
        Log "[ANNULÉ] Opération annulée par l'utilisateur."
        exit
    }
}

function Check-GroupExists($group) {
    # Extraction du nom simple du groupe sans préfixe NetBIOS
    $groupName = $group.Split('\')[-1]
    try {
        $null = Get-ADGroup -Identity $groupName -ErrorAction Stop
        return $true
    } catch {
        return $false
    }
}

# =====================[ MENU PRINCIPAL ]=======================

Write-Host "======== Script de gestion des partages TT ========" -ForegroundColor Cyan
Write-Host "1 - Créer les partages"
Write-Host "2 - Supprimer un partage"
Write-Host "3 - Afficher les partages existants"
Write-Host "4 - Simulation (dry-run)"
Write-Host "5 - Quitter"
$opt = Read-Host "Choix"

switch ($opt) {
    "1" {
        Confirm-Action "Confirmer la création des partages ?"
        foreach ($share in $shares) {
            $name = $share.Name
            $path = $share.Path
            $group = $share.Group
            $access = $share.Access

            Log "[INFO] Traitement : $name - Dossier : $path - Groupe : $group"

            if (-not (Check-GroupExists $group)) {
                Log "[ERREUR] Groupe inexistant : $group — partage ignoré."
                continue
            }

            if (-not (Test-Path $path)) {
                if (-not $DryRun) {
                    New-Item -ItemType Directory -Path $path | Out-Null
                }
                Log "[OK] Dossier créé : $path"
            }

            try {
                $acl = Get-Acl $path
                $rule = New-Object System.Security.AccessControl.FileSystemAccessRule($group, $access, "ContainerInherit,ObjectInherit", "None", "Allow")
                $acl.SetAccessRule($rule)
                if (-not $DryRun) {
                    Set-Acl -Path $path -AclObject $acl
                }
                Log "[OK] Droits NTFS appliqués : $group → $access"
            } catch {
                Log "[ERREUR] Impossible d'appliquer les ACL : $_"
            }

            if (-not (Get-SmbShare -Name $name -ErrorAction SilentlyContinue)) {
                if (-not $DryRun) {
                    try {
                        New-SmbShare -Name $name -Path $path -FullAccess $group -ErrorAction Stop
                        Log "[OK] Partage SMB créé : \\$(hostname)\$name"
                    } catch {
                        Log "[ERREUR] Échec création partage SMB : $_"
                    }
                } else {
                    Log "[SIMULATION] Partage SMB prêt à être créé : $name"
                }
            } else {
                Log "[WARN] Partage $name déjà existant."
            }
        }
        Log "✅ Tous les partages traités."
    }

    "2" {
        $toDelete = Read-Host "Nom du partage à supprimer"
        if (Get-SmbShare -Name $toDelete -ErrorAction SilentlyContinue) {
            Confirm-Action "Confirmer suppression du partage $toDelete ?"
            Remove-SmbShare -Name $toDelete -Force
            Log "[OK] Partage supprimé : $toDelete"
        } else {
            Log "[ERREUR] Ce partage n'existe pas."
        }
    }

    "3" {
        Get-SmbShare | Where-Object { $_.Name -notin @("ADMIN$", "IPC$") } | Format-Table Name, Path, Description
    }

 "4" {
    $DryRun = $true
    Log "[MODE SIMULATION] Aucune action ne sera réellement exécutée."

    foreach ($share in $shares) {
        $name = $share.Name
        $path = $share.Path
        $group = $share.Group
        $access = $share.Access

        Log "[SIMULATION] Traitement : $name - Dossier : $path - Groupe : $group"

        if (-not (Check-GroupExists $group)) {
            Log "[SIMULATION][ERREUR] Groupe inexistant : $group — partage ignoré."
            continue
        }

        if (-not (Test-Path $path)) {
            Log "[SIMULATION][OK] Dossier à créer : $path"
        } else {
            Log "[SIMULATION][INFO] Dossier existe déjà : $path"
        }

        Log "[SIMULATION][OK] Droits NTFS à appliquer : $group → $access"

        if (-not (Get-SmbShare -Name $name -ErrorAction SilentlyContinue)) {
            Log "[SIMULATION] Partage SMB prêt à être créé : $name"
        } else {
            Log "[SIMULATION][WARN] Partage $name déjà existant."
        }
    }
    Log "✅ Tous les partages simulés."
}


    "5" {
        Log "[INFO] Sortie du script."
        exit
    }

    default {
        Write-Host "Choix invalide." -ForegroundColor Red
    }
}
