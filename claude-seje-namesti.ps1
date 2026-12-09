# KodaTim - namestitev samodejnega zagona Claude Remote Control sej.
#
# Pozenes ENKRAT:
#   powershell -ExecutionPolicy Bypass -File .\claude-seje-namesti.ps1
#
# Registrira Nacrtovano opravilo "Claude Remote Control seje", ki ob vsaki
# prijavi pozene claude-seje.ps1 in s tem postavi vse mape na voljo.
# Nato opravilo takoj pozene, da so mape na voljo ze zdaj.
#
# Zakaj ob prijavi in ne ob zagonu sistema: Remote Control tece v imenu
# uporabnika in uporablja njegovo prijavo v Claude. Opravilo ob zagonu
# sistema bi teklo brez tega in se ne bi moglo povezati.
#
# Izklop:  Unregister-ScheduledTask -TaskName "Claude Remote Control seje" -Confirm:$false
# Dnevnik: .claude-seje\dnevnik.log
#
# OPOMBA O ZNAKIH: ASCII brez sumnikov, shranjeno z BOM - glej opombo v
# worker-avtonet\setup.ps1.

$ErrorActionPreference = "Stop"
Set-Location -Path $PSScriptRoot

Write-Host "KodaTim - namestitev samodejnega zagona Claude sej" -ForegroundColor Cyan
Write-Host ""

$skripta = Join-Path $PSScriptRoot "claude-seje.ps1"
if (-not (Test-Path $skripta)) {
    Write-Host "claude-seje.ps1 ni v tej mapi." -ForegroundColor Red
    exit 1
}

$ime = "Claude Remote Control seje"

$akcija = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$skripta`""
$sprozilec = New-ScheduledTaskTrigger -AtLogOn
# Brez teh nastavitev Windows opravilo ustavi po treh dneh oziroma ga sploh
# ne pozene, kadar racunalnik tece na bateriji.
$nastavitve = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) `
    -StartWhenAvailable

Unregister-ScheduledTask -TaskName $ime -Confirm:$false -ErrorAction SilentlyContinue

Register-ScheduledTask -TaskName $ime -Action $akcija -Trigger $sprozilec `
    -Settings $nastavitve -Description "Ob prijavi postavi Claude Remote Control mape na voljo." | Out-Null

Write-Host "Opravilo '$ime' je registrirano (sprozi se ob vsaki prijavi)." -ForegroundColor Green
Write-Host ""
Write-Host "Zaganjam prvic ..." -ForegroundColor Cyan
Start-ScheduledTask -TaskName $ime
Start-Sleep -Seconds 3
Write-Host ""
Write-Host "Preveri dnevnik: .claude-seje\dnevnik.log" -ForegroundColor Yellow
Write-Host "Ce je katera mapa preskocena, popravi poti na vrhu claude-seje.ps1." -ForegroundColor Yellow
