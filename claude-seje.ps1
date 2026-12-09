# KodaTim - samodejni zagon Claude Remote Control sej.
#
# Ob vsaki prijavi v Windows pozene "claude remote-control" v vsaki mapi s
# seznama spodaj. Mapa, ki jo Remote Control strezse, se pokaze v Claude Code
# aplikaciji in se nanjo lahko priklopi seja iz oblaka.
#
# Da ne bo napacnih pricakovanj: skripta poskrbi, da so MAPE na voljo.
# Pogovora samega NE nadaljuje - vsako sejo je treba v njenem oknu se enkrat
# priklopiti. Tega noben skript na tem racunalniku ne more narediti namesto
# cloveka, ker odlocitev o priklopu pripada tisti seji, ne racunalniku.
#
# Rocni zagon:  powershell -ExecutionPolicy Bypass -File .\claude-seje.ps1
# Dnevnik:      .claude-seje\dnevnik.log
#
# OPOMBA O ZNAKIH: ASCII brez sumnikov, shranjeno z BOM - glej opombo v
# worker-avtonet\setup.ps1.

$ErrorActionPreference = "Stop"
Set-Location -Path $PSScriptRoot

# ---------------------------------------------------------------------------
# TU VPISI SVOJE MAPE - ena vrstica na sejo, polna pot.
# Poti spodaj so ugibanje po imenih sej; popravi jih, da se ujemajo z diskom.
# ---------------------------------------------------------------------------
$mape = @(
    "C:\Users\lukak\kodatim-si",
    "C:\Users\lukak\kodatim-nepremicnine",
    "C:\Users\lukak\kompletko-app",
    "C:\Users\lukak\kontex",
    "C:\Users\lukak\urvis",
    "C:\Users\lukak\uvozi"
)

$mapaDnevnika = Join-Path $PSScriptRoot ".claude-seje"
$dnevnik = Join-Path $mapaDnevnika "dnevnik.log"
if (-not (Test-Path $mapaDnevnika)) { New-Item -ItemType Directory -Path $mapaDnevnika | Out-Null }

function Zapisi([string]$sporocilo) {
    $vrstica = "{0}  {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $sporocilo
    Add-Content -Path $dnevnik -Value $vrstica
    Write-Host $vrstica
}

# claude ni vedno v PATH sveze zagnanega opravila - isti prijem kot avtodeploy.ps1.
$machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
$userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
$env:Path = "$machinePath;$userPath"

$claude = $null
try { $claude = (Get-Command claude -ErrorAction Stop).Source } catch { $claude = $null }
if (-not $claude) {
    Zapisi "NAPAKA: ukaza 'claude' ni v PATH. Remote Control se ne more zagnati."
    exit 1
}

Zapisi "zagon: $($mape.Count) map na seznamu"

foreach ($mapa in $mape) {
    if (-not (Test-Path $mapa)) {
        Zapisi "preskok (mape ni): $mapa"
        continue
    }

    # Ze tekoc remote-control za isto mapo se ne podvaja: dva procesa na isti
    # mapi se v Claude Code aplikaciji kazeta kot dva vnosa in zmedeta izbiro.
    $zeTece = Get-CimInstance Win32_Process -Filter "Name = 'node.exe'" |
        Where-Object { $_.CommandLine -and $_.CommandLine -like "*remote-control*" -and $_.CommandLine -like "*$mapa*" }
    if ($zeTece) {
        Zapisi "ze tece: $mapa"
        continue
    }

    $izhod = Join-Path $mapaDnevnika ((Split-Path $mapa -Leaf) + ".log")
    try {
        Start-Process -FilePath $claude -ArgumentList "remote-control" `
            -WorkingDirectory $mapa -WindowStyle Hidden `
            -RedirectStandardOutput $izhod -RedirectStandardError "$izhod.err"
        Zapisi "zagnano: $mapa"
    } catch {
        Zapisi "NAPAKA pri zagonu $mapa : $($_.Exception.Message)"
    }
}

Zapisi "konec"
