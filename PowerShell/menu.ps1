<#
.SYNOPSIS
    Menu interactif pour exécuter les scripts Infra-AutoSys-TSSR.
.DESCRIPTION
    Permet de choisir et lancer facilement les scripts PowerShell.
.AUTEUR
    Hervé D – Projet Infra-AutoSys-TSSR
#>

function Show-Menu {
    Clear-Host
    Write-Host "=========================================" -ForegroundColor Cyan
    Write-Host "      Infra-AutoSys-TSSR - MENU" -ForegroundColor Cyan
    Write-Host "=========================================" -ForegroundColor Cyan
    Write-Host "1. Initialiser l’infrastructure (infra-init.ps1)"
    Write-Host "2. Configurer les partages (share-setup.ps1)"
    Write-Host "3. Générer rapport système (report.ps1)"
    Write-Host "4. Quitter"
    Write-Host ""
}

function Launch-Script($scriptName) {
    $scriptPath = Join-Path -Path $PSScriptRoot -ChildPath "..\powershell\$scriptName"
    
    if (Test-Path $scriptPath) {
        Write-Host "Lancement de $scriptName..." -ForegroundColor Green
        & $scriptPath
    } else {
        Write-Host "❌ Le fichier $scriptName est introuvable à l’emplacement : $scriptPath" -ForegroundColor Red
    }
    Pause
}

do {
    Show-Menu
    $choice = Read-Host "Sélectionnez une option (1-4)"

    switch ($choice) {
        "1" { Launch-Script "infra-init.ps1" }
        "2" { Launch-Script "share-setup.ps1" }
        "3" { Launch-Script "report.ps1" }
        "4" {
            Write-Host "Au revoir !" -ForegroundColor Yellow
            break
        }
        default {
            Write-Host "Option invalide. Réessayez." -ForegroundColor Red
            Pause
        }
    }
} while ($true)
