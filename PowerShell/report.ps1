<#
.SYNOPSIS
    Génère un rapport complet de l'état du serveur.
.DESCRIPTION
    Utilisé pour des audits, diagnostics ou supervision manuelle.
    Peut exporter en .txt ou .html
.AUTEUR
    Hervé D – Infra-AutoSys-TSSR
#>

# =====================[ PARAMÈTRES ]=======================

# Dossier de sortie
$reportDir = "C:\Infra-AutoSys-TSSR\Reports"
$reportFileTxt = Join-Path $reportDir "rapport-systeme.txt"
$reportFileHtml = Join-Path $reportDir "rapport-systeme.html"

# Création du dossier s'il n'existe pas
if (-not (Test-Path $reportDir)) {
    New-Item -ItemType Directory -Path $reportDir -Force | Out-Null
}

# Date du rapport
$now = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

# =====================[ COLLECTE DES INFOS ]=======================

# Infos de base
$hostname = $env:COMPUTERNAME
$domain   = (Get-WmiObject Win32_ComputerSystem).Domain
$uptime   = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
$uptimeStr = ((Get-Date) - $uptime).ToString("dd\.hh\:mm\:ss")

# CPU / RAM
try {
    $cpuLoad = (Get-Counter '\Processor(_Total)\% Processor Time' -ErrorAction Stop).CounterSamples.CookedValue
    $cpuLoad = [math]::Round($cpuLoad, 2)
} catch {
    # Fallback WMI si Get-Counter échoue
    $cpuLoad = (Get-WmiObject -Class Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
    $cpuLoad = [math]::Round($cpuLoad, 2)
}

$ramTotal = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB
$ramUsed = ($ramTotal - ((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB))
$ramUsedPct = [math]::Round(($ramUsed / $ramTotal) * 100, 1)

# Disques
$drives = Get-PSDrive -PSProvider FileSystem | Select-Object Name, Used, Free, @{Name="UsedGB";Expression={"{0:N1}" -f ($_.Used / 1GB)}}, @{Name="FreeGB";Expression={"{0:N1}" -f ($_.Free / 1GB)}}

# Utilisateurs connectés
$users = (query user) -join "`n"

# Services critiques (exemple : DNS, AD, DHCP)
$services = Get-Service -DisplayName "DNS Server", "DHCP Server", "Active Directory Domain Services" -ErrorAction SilentlyContinue

# =====================[ FORMAT TEXTE ]=======================

$reportTxt = @"
===========================================
🖥️ Rapport système - $hostname
🕒 Généré le : $now
===========================================

📡 Domaine         : $domain
⏳ Uptime          : $uptimeStr
⚙️  CPU Utilisation: {0:N2} %
💾 RAM Utilisée    : {1:N1} GB / {2:N1} GB ({3}%)

--- Disques ---
{4}

--- Sessions Utilisateur ---
$users

--- Services Critiques ---
{5}

"@ -f $cpuLoad, $ramUsed, $ramTotal, $ramUsedPct, ($drives | Out-String), ($services | Format-Table Name, Status -AutoSize | Out-String)

# Sauvegarde en .txt
$reportTxt | Set-Content -Path $reportFileTxt -Encoding UTF8

# =====================[ FORMAT HTML ]=======================

$reportHtml = @"
<html>
<head><title>Rapport Système $hostname</title></head>
<body style="font-family: Arial; background-color: #f2f2f2; color: #333;">
<h2>Rapport Système – $hostname</h2>
<p><strong>Date :</strong> $now</p>
<ul>
  <li><strong>Domaine :</strong> $domain</li>
  <li><strong>Uptime :</strong> $uptimeStr</li>
  <li><strong>CPU :</strong> {0:N2}%</li>
  <li><strong>RAM :</strong> {1:N1} GB / {2:N1} GB ({3}%)</li>
</ul>

<h3>📁 Disques</h3>
<pre>{4}</pre>

<h3>👤 Sessions Utilisateur</h3>
<pre>$users</pre>

<h3>🛠️ Services Critiques</h3>
<pre>{5}</pre>

<p style="font-size: 0.8em; color: #888;">Infra-AutoSys-TSSR - Hervé D</p>
</body>
</html>
"@ -f $cpuLoad, $ramUsed, $ramTotal, $ramUsedPct, ($drives | Out-String), ($services | Format-Table Name, Status -AutoSize | Out-String)

# Sauvegarde en .html
$reportHtml | Set-Content -Path $reportFileHtml -Encoding UTF8

# =====================[ FIN ]=======================

Write-Host "✅ Rapport généré :"
Write-Host "- TXT : $reportFileTxt"
Write-Host "- HTML : $reportFileHtml"
