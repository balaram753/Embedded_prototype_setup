<#
.SYNOPSIS
    Automated Windows setup script for TI Tiva C TM4C123G LaunchPad (Keil uVision + Stellaris ICDI).
.DESCRIPTION
    1. Ensures Administrator privileges (self-elevates if needed).
    2. Checks for Keil uVision installation; if missing, runs keil5.EXE (if present) to install it.
    3. Extracts spmc016a.zip and installs TI Stellaris ICDI USB drivers via pnputil.
    4. Runs MDK_Stellaris_ICDI_AddOn.exe to restore Stellaris ICDI support in Keil MDK v5.29+.
    5. Extracts TivaWare_C_Series-2.2.0.295.zip to C:\ti (and sets TIVAWARE_PATH).
    6. Verifies connected Stellaris ICDI USB devices.
.EXAMPLE
    .\setup.ps1
    .\setup.ps1 -DriversOnly
    .\setup.ps1 -KeilPath "D:\Keil_v5"
    .\setup.ps1 -TivaWareRoot "D:\ti"
    .\setup.ps1 -ForceKeilInstall
#>

[CmdletBinding()]
param(
    [string]$KeilPath = "C:\Keil_v5",
    [string]$TivaWareRoot = "C:\ti",
    [switch]$DriversOnly,
    [switch]$SkipKeilCheck,
    [switch]$ForceKeilInstall
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Write-Ok {
    param([string]$Message)
    Write-Host "    [OK] $Message" -ForegroundColor Green
}

function Write-Warn {
    param([string]$Message)
    Write-Host "    [WARN] $Message" -ForegroundColor Yellow
}

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# 1. Self-elevate to Administrator if required
if (-not (Test-IsAdmin)) {
    Write-Warn "Administrator privileges are required to install USB drivers and Keil add-ons. Relaunching elevated..."
    $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$PSCommandPath`"")
    if ($KeilPath -ne "C:\Keil_v5") { $argList += @("-KeilPath", "`"$KeilPath`"") }
    if ($TivaWareRoot -ne "C:\ti") { $argList += @("-TivaWareRoot", "`"$TivaWareRoot`"") }
    if ($DriversOnly) { $argList += "-DriversOnly" }
    if ($SkipKeilCheck) { $argList += "-SkipKeilCheck" }
    if ($ForceKeilInstall) { $argList += "-ForceKeilInstall" }
    Start-Process -FilePath "powershell.exe" -ArgumentList $argList -Verb RunAs -Wait
    exit $LASTEXITCODE
}

Write-Host "============================================================" -ForegroundColor White
Write-Host " TI TM4C123G LaunchPad - Automated Windows Setup" -ForegroundColor White
Write-Host "============================================================" -ForegroundColor White

# 2. Check / Install Keil uVision
if (-not $DriversOnly -and -not $SkipKeilCheck) {
    Write-Step "Checking Keil uVision installation..."
    $uv4Exe = Join-Path $KeilPath "UV4\UV4.exe"
    if ((Test-Path $uv4Exe) -and -not $ForceKeilInstall) {
        Write-Ok "Found Keil uVision at $uv4Exe"
    } else {
        $keilInstaller = Get-ChildItem -Path $ScriptDir -File | Where-Object {
            $_.Name -match '^(keil5.*\.exe|MDK.*\.exe)$' -and $_.Name -ne 'MDK_Stellaris_ICDI_AddOn.exe'
        } | Select-Object -First 1

        if ($keilInstaller) {
            Write-Host "    Found installer: $($keilInstaller.Name)"
            Write-Host "    Launching Keil uVision 5 installer... (install to $KeilPath)"
            $keilProc = Start-Process -FilePath $keilInstaller.FullName -Wait -PassThru
            if ($keilProc.ExitCode -eq 0 -and (Test-Path $uv4Exe)) {
                Write-Ok "Keil uVision installed at $uv4Exe"
            } elseif (Test-Path $uv4Exe) {
                Write-Ok "Keil uVision detected at $uv4Exe (installer exit code: $($keilProc.ExitCode))"
            } else {
                Write-Warn "Keil uVision was not detected at $uv4Exe after running $($keilInstaller.Name) (exit code: $($keilProc.ExitCode))."
                $choice = Read-Host "    Continue with driver and add-on installation anyway? (Y/n)"
                if ($choice -match '^[Nn]') {
                    exit 1
                }
            }
        } else {
            Write-Warn "Keil uVision was not found at $uv4Exe, and no keil5.EXE / MDK*.exe installer was found in $ScriptDir."
            Write-Host "    Download & install Keil MDK-ARM from: https://www.keil.com/demo/eval/armv4.htm"
            Write-Host "    (Enter TM4C123G as the device during free registration.)"
            $choice = Read-Host "    Continue with driver installation anyway? (Y/n)"
            if ($choice -match '^[Nn]') {
                Write-Host "Setup cancelled. Install Keil MDK first or re-run with -KeilPath <path> or -DriversOnly."
                exit 1
            }
        }
    }
}

# 3. Extract and install TI Stellaris ICDI USB Drivers (spmc016a.zip)
Write-Step "Setting up TI Stellaris ICDI USB drivers..."
$zipPath = Join-Path $ScriptDir "spmc016a.zip"
$driverExtractRoot = Join-Path $ScriptDir "stellaris_icdi_drivers"

if (-not (Test-Path $zipPath)) {
    throw "Driver archive not found at $zipPath"
}

if (-not (Test-Path $driverExtractRoot)) {
    Write-Host "    Extracting spmc016a.zip..."
    Expand-Archive -Path $zipPath -DestinationPath $ScriptDir -Force
    Write-Ok "Extracted drivers to $driverExtractRoot"
} else {
    Write-Ok "Driver folder already exists at $driverExtractRoot"
}

$infFiles = Get-ChildItem -Path $driverExtractRoot -Filter "*.inf" -Recurse
if ($infFiles.Count -eq 0) {
    throw "No .inf driver files found inside $driverExtractRoot"
}

foreach ($inf in $infFiles) {
    Write-Host "    Installing driver: $($inf.Name)..."
    $pnpOutput = & pnputil.exe /add-driver "$($inf.FullName)" /install 2>&1
    $exitCode = $LASTEXITCODE
    if ($exitCode -eq 0 -or $exitCode -eq 3010 -or $exitCode -eq 259) {
        Write-Ok "$($inf.Name) processed (exit code: $exitCode)"
    } else {
        Write-Warn "$($inf.Name) returned exit code $exitCode"
        $pnpOutput | ForEach-Object { Write-Host "      $_" }
    }
}

# 4. Install MDK Stellaris ICDI Add-On
if (-not $DriversOnly) {
    Write-Step "Installing MDK Stellaris ICDI Debug Adapter Add-On..."
    $addonExe = Join-Path $ScriptDir "MDK_Stellaris_ICDI_AddOn.exe"
    if (-not (Test-Path $addonExe)) {
        throw "Add-on installer not found at $addonExe"
    }

    Write-Host "    Launching MDK_Stellaris_ICDI_AddOn.exe..."
    Write-Host "    (Follow the wizard and point it to your Keil installation directory: $KeilPath)"
    $proc = Start-Process -FilePath $addonExe -Wait -PassThru
    if ($proc.ExitCode -eq 0) {
        Write-Ok "MDK_Stellaris_ICDI_AddOn.exe completed."
    } else {
        Write-Warn "MDK_Stellaris_ICDI_AddOn.exe exited with code $($proc.ExitCode)."
    }
}

# 5. Extract TivaWare C Series SDK
if (-not $DriversOnly) {
    Write-Step "Setting up TivaWare C Series SDK..."
    $tivaZip = Get-ChildItem -Path $ScriptDir -Filter "TivaWare_C_Series-*.zip" -File | Select-Object -First 1
    if ($tivaZip) {
        $tivaFolderName = [System.IO.Path]::GetFileNameWithoutExtension($tivaZip.Name)
        $tivaDest = Join-Path $TivaWareRoot $tivaFolderName
        if (-not (Test-Path $tivaDest)) {
            if (-not (Test-Path $TivaWareRoot)) {
                New-Item -ItemType Directory -Path $TivaWareRoot -Force | Out-Null
            }
            Write-Host "    Extracting $($tivaZip.Name) to $TivaWareRoot (this may take a moment)..."
            Expand-Archive -Path $tivaZip.FullName -DestinationPath $TivaWareRoot -Force
            Write-Ok "Extracted TivaWare to $tivaDest"
        } else {
            Write-Ok "TivaWare already exists at $tivaDest"
        }
        [Environment]::SetEnvironmentVariable("TIVAWARE_PATH", $tivaDest, "Machine")
        Write-Ok "Set machine environment variable TIVAWARE_PATH=$tivaDest"
    } else {
        Write-Warn "No TivaWare_C_Series-*.zip archive found in $ScriptDir. Skipping TivaWare setup."
    }
}

# 6. Verify connected LaunchPad devices
Write-Step "Checking for connected TI Stellaris ICDI hardware..."
try {
    $devices = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object {
        $_.InstanceId -match "VID_1CBE" -or $_.FriendlyName -match "Stellaris"
    }
    if ($devices) {
        foreach ($dev in $devices) {
            Write-Ok "$($dev.FriendlyName) [$($dev.Status)]"
        }
    } else {
        Write-Warn "No Stellaris ICDI device currently detected."
        Write-Host "    Plug the LaunchPad into USB (DEBUG port) with PWR SELECT set to DEBUG."
    }
} catch {
    Write-Warn "Could not query PnP devices: $_"
}

Write-Host "`nSetup complete!" -ForegroundColor Green
