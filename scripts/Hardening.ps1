#Requires -RunAsAdministrator
param([ValidateSet("Audit","Apply")][string]$Mode = "Audit")

$Domain   = "lab-soc.local"
$LogFile  = "C:\Projet\hardening_log.txt"
$LlmnrKey = "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient"

function Write-Log([string]$Message) {
    $line = "{0} [{1}] {2}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Mode, $Message
    Add-Content -Path $LogFile -Value $line
    Write-Host $line
}

function Get-State {
    $pol   = Get-ADDefaultDomainPasswordPolicy -Identity $Domain
    $llmnr = (Get-ItemProperty $LlmnrKey -Name EnableMulticast -ErrorAction SilentlyContinue).EnableMulticast
    [pscustomobject]@{
        SMBv1                    = (Get-SmbServerConfiguration).EnableSMB1Protocol
        LLMNR                    = if ($llmnr -eq 0) { "Desactive" } else { "Actif" }
        MinPasswordLength        = $pol.MinPasswordLength
        ComplexityEnabled        = $pol.ComplexityEnabled
        LockoutThreshold         = $pol.LockoutThreshold
        LockoutDuration          = $pol.LockoutDuration
        LockoutObservationWindow = $pol.LockoutObservationWindow
    }
}

function Set-Hardening {
    # 1. SMBv1
    if ((Get-SmbServerConfiguration).EnableSMB1Protocol) {
        Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
        Write-Log "SMBv1 desactive"
    } else {
        Write-Log "SMBv1 deja desactive : aucun changement"
    }

    # 2. LLMNR
    if (-not (Test-Path $LlmnrKey)) { New-Item -Path $LlmnrKey -Force | Out-Null }
    Set-ItemProperty -Path $LlmnrKey -Name EnableMulticast -Value 0 -Type DWord
    Write-Log "LLMNR desactive (EnableMulticast = 0)"

    # 3. Politique de mots de passe et de verrouillage
    Set-ADDefaultDomainPasswordPolicy -Identity $Domain `
        -MinPasswordLength 12 -ComplexityEnabled $true `
        -LockoutThreshold 5 -LockoutDuration "00:15:00" -LockoutObservationWindow "00:15:00"
    Write-Log "Politique appliquee : longueur 12, verrouillage apres 5 echecs pour 15 min"
}

# --- Programme principal ---
Write-Log "Debut du script"
$avant = Get-State
Write-Host "`n=== ETAT AVANT ===" -ForegroundColor Yellow
$avant | Format-List
Write-Log ("Etat avant : " + (($avant | Format-List | Out-String).Trim()))

if ($Mode -eq "Apply") {
    Set-Hardening
    $apres = Get-State
    Write-Log ("Etat apres : " + (($apres | Format-List | Out-String).Trim()))
    Write-Host "`n=== COMPARATIF AVANT / APRES ===" -ForegroundColor Green
    $avant.PSObject.Properties | ForEach-Object {
        [pscustomobject]@{ Parametre = $_.Name; Avant = $_.Value; Apres = $apres.($_.Name) }
    } | Format-Table -AutoSize
}
Write-Log "Fin du script"