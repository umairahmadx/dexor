#Requires -Version 7.0
<#
.SYNOPSIS
    Creates (or reuses) the Android upload keystore and publishes it to GitHub Actions secrets.

.DESCRIPTION
    Generates android/app/upload-keystore.jks and android/key.properties when they do not
    exist, then optionally uploads the keystore and credentials to the repository's
    GitHub Actions secrets so CI can sign release builds.

    The keystore is irreplaceable: back up both files after running this script. Losing the
    upload key means you must request a key reset from Google Play.

.PARAMETER Repo
    GitHub repository in owner/name form. Defaults to umairahmadx/dexor.

.PARAMETER KeyAlias
    Alias for the signing key. Defaults to upload.

.PARAMETER Force
    Rotate the keystore even if one already exists. The old keystore is backed up first.

.PARAMETER PushSecrets
    Upload the keystore (base64) and credentials to GitHub Actions secrets.

.EXAMPLE
    pwsh ./tool/setup_android_signing.ps1 -PushSecrets
#>
[CmdletBinding()]
param(
    [string]$Repo = "umairahmadx/dexor",
    [string]$KeyAlias = "upload",
    [switch]$Force,
    [switch]$PushSecrets
)

$ErrorActionPreference = "Stop"

$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Push-Location $root
try {
    $keystoreRel = "android/app/upload-keystore.jks"
    $keyPropertiesRel = "android/key.properties"
    $keystore = Join-Path $root $keystoreRel
    $keyProperties = Join-Path $root $keyPropertiesRel

    function New-StrongPassword {
        param([int]$Length = 32)
        $chars = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
        $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
        try {
            $bytes = New-Object byte[] $Length
            $rng.GetBytes($bytes)
            return -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
        } finally {
            $rng.Dispose()
        }
    }

    function Get-KeyProperties {
        param([string]$Path)
        $result = @{}
        foreach ($line in Get-Content -LiteralPath $Path) {
            $trimmed = $line.Trim()
            if (-not $trimmed -or $trimmed.StartsWith("#")) { continue }
            $separator = $trimmed.IndexOf("=")
            if ($separator -lt 1) { continue }
            $result[$trimmed.Substring(0, $separator).Trim()] = $trimmed.Substring($separator + 1).Trim()
        }
        return $result
    }

    if ((Test-Path -LiteralPath $keystore) -and -not $Force) {
        if (-not (Test-Path -LiteralPath $keyProperties)) {
            throw "Keystore exists but $keyPropertiesRel is missing. Restore it from your backup, or rerun with -Force to rotate the key."
        }
        Write-Host "Using existing keystore: $keystoreRel"
    } else {
        if ((Test-Path -LiteralPath $keystore) -and $Force) {
            $backup = "$keystore.bak-$(Get-Date -Format 'yyyyMMddHHmmss')"
            Copy-Item -LiteralPath $keystore -Destination $backup
            Write-Host "Backed up the existing keystore to $backup"
        }

        $password = New-StrongPassword
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $keystore) | Out-Null

        & keytool -genkeypair -v `
            -keystore $keystore `
            -alias $KeyAlias `
            -keyalg RSA `
            -keysize 2048 `
            -validity 10000 `
            -storetype PKCS12 `
            -storepass $password `
            -keypass $password `
            -dname "CN=Dexor, OU=Mobile, O=Dexor, L=City, ST=State, C=US"
        if ($LASTEXITCODE -ne 0) {
            throw "keytool failed with exit code $LASTEXITCODE"
        }

        $content = @(
            "storePassword=$password",
            "keyPassword=$password",
            "keyAlias=$KeyAlias",
            "storeFile=upload-keystore.jks"
        ) -join "`n"
        [System.IO.File]::WriteAllText($keyProperties, $content + "`n")

        Write-Host "Created keystore: $keystoreRel"
        Write-Host "Created credentials: $keyPropertiesRel (git-ignored - back this up!)"
    }

    $props = Get-KeyProperties -Path $keyProperties
    foreach ($required in @("storePassword", "keyPassword", "keyAlias", "storeFile")) {
        if (-not $props.ContainsKey($required) -or [string]::IsNullOrWhiteSpace($props[$required])) {
            throw "Missing '$required' in $keyPropertiesRel"
        }
    }

    if ($PushSecrets) {
        $base64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($keystore))
        $secretValues = [ordered]@{
            ANDROID_KEYSTORE_BASE64   = $base64
            ANDROID_KEYSTORE_PASSWORD = $props["storePassword"]
            ANDROID_KEY_PASSWORD      = $props["keyPassword"]
            ANDROID_KEY_ALIAS         = $props["keyAlias"]
        }

        foreach ($name in $secretValues.Keys) {
            & gh secret set $name --repo $Repo --body $secretValues[$name]
            if ($LASTEXITCODE -ne 0) {
                throw "gh secret set $name failed"
            }
        }
        Write-Host "Published Android signing secrets to GitHub repository $Repo."
    }

    Write-Host ""
    Write-Host "Next steps:"
    Write-Host "  1. Back up android/app/upload-keystore.jks and android/key.properties somewhere safe."
    Write-Host "  2. Verify a signed build with: flutter build appbundle --release"
    Write-Host "  3. Publish a release by pushing a version tag: git tag v1.0.0; git push origin v1.0.0"
} finally {
    Pop-Location
}
