# --- CONFIGURATION AREA ---
$AppConfig = @{
    AppName       = "TortoiseGit"
    Vendor        = "TortoiseGit"
    Version       = "2.18.0.1"
    AppArch       = "x64" 
    AppLicence    = "0"             # Free, Commercial, etc.
    AppLang       = "EN"            # e.g. en-US, fr-FR
    AppRevision   = "01"            # Revision Number
    AppScriptDate = (Get-Date -Format "yyyyMMdd")
    AppScriptAuthor = "Aasim"
    Installer     = "TortoiseGit-2.18.0.1-64bit.msi"
    SourcePath    = "D:\Downloads"
    SilentArgs    = "/qn"           # Actual arguments needed here
}
# -----------------------------------------------------------

# Define Paths
$TemplatePath = "D:\Packaging_automation\Template"
$OutputPath   = "D:\Packaging_automation\Output"
$NewPkgName   = "$($AppConfig.Vendor)_$($AppConfig.AppName)_$($AppConfig.Version)_$($AppConfig.AppArch)_$($AppConfig.AppLicence)_$($AppConfig.AppLang)_$($AppConfig.AppRevision)"
$TargetDir    = "$OutputPath\$NewPkgName"

# 1. Create Directory & Copy Template
Write-Host "Creating Package: $NewPkgName..." -ForegroundColor Cyan

# Create target dir first to ensure clean copy
if (-not (Test-Path $TargetDir)) { New-Item -Path $TargetDir -ItemType Directory | Out-Null }

# Copy CONTENTS of template (Adding \* prevents creating a 'Template' folder inside target)
Copy-Item -Path "$TemplatePath\*" -Destination $TargetDir -Recurse -Force

# 2. Copy Installer File
$InstallerSource = "$($AppConfig.SourcePath)\$($AppConfig.Installer)"
if (Test-Path $InstallerSource) {
    Copy-Item -Path $InstallerSource -Destination "$TargetDir\Files\"
} else {
    Write-Warning "Installer not found at $InstallerSource"
}

# 3. Generate Logic (FIXED)
$Ext = [System.IO.Path]::GetExtension($AppConfig.Installer)

if ($Ext -eq ".msi") {
    # Using Start-ADTMsiProcess for MSI
    # We inject $($AppConfig.SilentArgs) so the real value (e.g. /qn) is written to the file
    $InstallCode = "Start-ADTMsiProcess -Action 'Install' -FilePath `"`$dirFiles\$($AppConfig.Installer)`" -ArgumentList `"$($AppConfig.SilentArgs)`" -ErrorAction SilentlyContinue"
} 
elseif ($Ext -eq ".exe") {
    # FIXED: Using Start-ADTProcess for EXE (Not MsiProcess)
    $InstallCode = "Start-ADTProcess -FilePath `"`$dirFiles\$($AppConfig.Installer)`" -ArgumentList `"$($AppConfig.SilentArgs)`" -ErrorAction SilentlyContinue"
}

# 4. Inject Data into PSADT
$ScriptPath = "$TargetDir\Invoke-AppDeployToolkit.ps1"

if (Test-Path $ScriptPath) {
    $Content = Get-Content $ScriptPath -Raw

    $Content = $Content.Replace("{{VENDOR}}", $AppConfig.Vendor)
    $Content = $Content.Replace("{{APPNAME}}", $AppConfig.AppName)
    $Content = $Content.Replace("{{VERSION}}", $AppConfig.Version)
    $Content = $Content.Replace("{{ARCH}}", $AppConfig.AppArch)
    $Content = $Content.Replace("{{LANG}}", $AppConfig.AppLang)
    $Content = $Content.Replace("{{REVISION}}", $AppConfig.AppRevision)
    
    # Inject the install logic
    $Content = $Content.Replace("{{Installation_Logic}}", $InstallCode)

    Set-Content -Path $ScriptPath -Value $Content
    
    Write-Host "DONE! Package ready at: $TargetDir" -ForegroundColor Green
    Invoke-Item $TargetDir
} else {
    Write-Error "Could not find 'Invoke-AppDeployToolkit.ps1' in $TargetDir. Check Template structure."
}