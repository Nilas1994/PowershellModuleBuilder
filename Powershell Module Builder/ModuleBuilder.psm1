function Build-Module {
    <#
    .SYNOPSIS
        Builds a PowerShell module by copying, signing, and publishing to a local repository.

    .DESCRIPTION
        This function can accept either a module directory or a PSM1 file. It copies the module
        to a build location, signs all PowerShell files according to Microsoft's signing 
        documentation, and publishes to a local NuGet repository. Includes an installable 
        certificate in the published package.

    .PARAMETER Path
        Path to the module directory or PSM1 file to build.

    .PARAMETER BuildDirectory
        Directory where the module will be built (defaults to temp directory).

    .PARAMETER RepositoryName
        Name of the local repository (defaults to "LocalPowerShellRepo").

    .PARAMETER ConfigPath
        Path to JSON configuration file for build settings.

    .EXAMPLE
        Build-Module -Path "C:\MyModule"

    .EXAMPLE
        Build-Module -Path "C:\MyModule\MyModule.psm1"

    .EXAMPLE
        Build-Module -Path "C:\MyModule" -BuildDirectory "C:\Build" -RepositoryName "MyRepo"
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({
            if (Test-Path $_ -PathType Container) { $true }
            elseif (Test-Path $_ -PathType Leaf -and $_.EndsWith('.psm1')) { $true }
            else { throw "Path must be either a directory or a .psm1 file" }
        })]
        [string]$Path,
        
        [Parameter(Mandatory = $false)]
        [string]$BuildDirectory = (Join-Path $env:TEMP "ModuleBuilder_$(Get-Date -Format 'yyyyMMdd_HHmmss')"),
        
        [Parameter(Mandatory = $false)]
        [string]$RepositoryName = "LocalPowerShellRepo",
        
        [Parameter(Mandatory = $false)]
        [string]$ConfigPath = ""
    )

    # Initialize result object
    $result = [PSCustomObject]@{
        Success = $false
        ModulePath = $Path
        BuildDirectory = $BuildDirectory
        RepositoryName = $RepositoryName
        FilesSigned = 0
        CertificateThumbprint = $null
        Error = $null
        Timestamp = Get-Date
    }

    try {
        Write-Host "PowerShell Module Builder" -ForegroundColor Green
        Write-Host "=" * 50 -ForegroundColor Green

        # Determine module path (directory or PSM1 file)
        if (Test-Path $Path -PathType Container) {
            $ModulePath = $Path
            Write-Host "✓ Module directory: $ModulePath" -ForegroundColor Green
        }
        elseif (Test-Path $Path -PathType Leaf -and $Path.EndsWith('.psm1')) {
            $ModulePath = Split-Path $Path -Parent
            Write-Host "✓ PSM1 file: $Path" -ForegroundColor Green
            Write-Host "✓ Module directory: $ModulePath" -ForegroundColor Green
        }
        else {
            throw "Path must be either a directory or a .psm1 file"
        }

        # Load configuration
        $config = Get-BuildConfiguration -ConfigPath $ConfigPath
        Write-Host "✓ Configuration loaded" -ForegroundColor Green

        # Create build directory
        Write-Host "`nCreating build directory..." -ForegroundColor Yellow
        if (Test-Path $BuildDirectory) {
            Remove-Item $BuildDirectory -Recurse -Force
        }
        New-Item -Path $BuildDirectory -ItemType Directory -Force | Out-Null
        Write-Host "✓ Build directory created: $BuildDirectory" -ForegroundColor Green

        # Copy module to build directory
        Write-Host "`nCopying module to build directory..." -ForegroundColor Yellow
        Copy-Item -Path "$ModulePath\*" -Destination $BuildDirectory -Recurse -Force
        Write-Host "✓ Module copied successfully" -ForegroundColor Green

        # Create and setup repository
        Write-Host "`nSetting up repository..." -ForegroundColor Yellow
        $repoPath = Join-Path $env:TEMP "PowerShellLocalRepo"
        Setup-LocalRepository -RepositoryName $RepositoryName -RepositoryPath $repoPath
        Write-Host "✓ Repository setup: $RepositoryName" -ForegroundColor Green

        # Sign all PowerShell files
        Write-Host "`nSigning PowerShell files..." -ForegroundColor Yellow
        $signResult = Sign-PowerShellFiles -BuildDirectory $BuildDirectory -Config $config
        $result.FilesSigned = $signResult.FilesSigned
        $result.CertificateThumbprint = $signResult.CertificateThumbprint
        Write-Host "✓ Signed $($signResult.FilesSigned) files" -ForegroundColor Green

        # Include certificate in package
        Write-Host "`nIncluding certificate in package..." -ForegroundColor Yellow
        $certPath = Join-Path $BuildDirectory "CodeSigningCertificate.pfx"
        if (Test-Path $certPath) {
            Write-Host "✓ Certificate included: $certPath" -ForegroundColor Green
        }

        # Publish module
        Write-Host "`nPublishing module..." -ForegroundColor Yellow
        Publish-ModuleToRepository -BuildDirectory $BuildDirectory -RepositoryName $RepositoryName
        Write-Host "✓ Module published successfully" -ForegroundColor Green

        $result.Success = $true
        Write-Host "`n" + "=" * 50 -ForegroundColor Green
        Write-Host "Build completed successfully!" -ForegroundColor Green
        Write-Host "Build Directory: $BuildDirectory" -ForegroundColor Cyan
        Write-Host "Repository: $RepositoryName" -ForegroundColor Cyan
        Write-Host "Files Signed: $($result.FilesSigned)" -ForegroundColor Cyan
        Write-Host "Certificate: $($result.CertificateThumbprint)" -ForegroundColor Cyan

    }
    catch {
        $result.Error = $_.Exception.Message
        Write-Error "Build failed: $($_.Exception.Message)"
    }

    return $result
}

function Get-BuildConfiguration {
    <#
    .SYNOPSIS
        Loads build configuration from JSON file or creates default configuration.
    #>
    [CmdletBinding()]
    param(
        [string]$ConfigPath
    )

    $defaultConfig = @{
        Certificate = @{
            Subject = "CN=PowerShell Code Signing Cert"
            Type = "CodeSigning"
            CertStoreLocation = "Cert:\CurrentUser\My"
            HashAlgorithm = "sha256"
            KeyUsage = "DigitalSignature"
            FriendlyName = "PowerShell Code Signing"
            ValidityPeriod = "Years"
            ValidityPeriodUnits = 1
            ExportPassword = "ModuleBuilder123!"
            TimestampServer = "http://timestamp.digicert.com"
        }
        Signing = @{
            FileTypes = @(".ps1", ".psm1", ".psd1", ".ps1xml", ".cdxml", ".xaml")
            IncludeTimestamp = $true
            StrongPrivateKeyProtection = $true
        }
        Repository = @{
            SourceLocation = (Join-Path $env:TEMP "PowerShellLocalRepo")
            PublishLocation = (Join-Path $env:TEMP "PowerShellLocalRepo")
            InstallationPolicy = "Trusted"
        }
    }

    if ($ConfigPath -and (Test-Path $ConfigPath)) {
        try {
            $configContent = Get-Content $ConfigPath -Raw
            $customConfig = $configContent | ConvertFrom-Json
            # Merge with defaults
            $defaultConfig = Merge-Configurations -Default $defaultConfig -Custom $customConfig
            Write-Host "✓ Loaded configuration from: $ConfigPath" -ForegroundColor Green
        }
        catch {
            Write-Warning "Failed to load configuration from $ConfigPath, using defaults: $($_.Exception.Message)"
        }
    }
    else {
        Write-Host "✓ Using default configuration" -ForegroundColor Green
    }

    return $defaultConfig
}

function Merge-Configurations {
    <#
    .SYNOPSIS
        Merges custom configuration with default configuration.
    #>
    [CmdletBinding()]
    param(
        [hashtable]$Default,
        [PSCustomObject]$Custom
    )

    $merged = $Default.Clone()
    
    if ($Custom.Certificate) {
        foreach ($key in $Custom.Certificate.PSObject.Properties.Name) {
            $merged.Certificate[$key] = $Custom.Certificate.$key
        }
    }
    
    if ($Custom.Signing) {
        foreach ($key in $Custom.Signing.PSObject.Properties.Name) {
            $merged.Signing[$key] = $Custom.Signing.$key
        }
    }
    
    if ($Custom.Repository) {
        foreach ($key in $Custom.Repository.PSObject.Properties.Name) {
            $merged.Repository[$key] = $Custom.Repository.$key
        }
    }

    return $merged
}

function Setup-LocalRepository {
    <#
    .SYNOPSIS
        Sets up a local PowerShell repository.
    #>
    [CmdletBinding()]
    param(
        [string]$RepositoryName,
        [string]$RepositoryPath
    )

    # Create repository directory
    if (-not (Test-Path $RepositoryPath)) {
        New-Item -Path $RepositoryPath -ItemType Directory -Force | Out-Null
    }

    # Register repository if it doesn't exist
    $existingRepo = Get-PSRepository -Name $RepositoryName -ErrorAction SilentlyContinue
    if (-not $existingRepo) {
        Register-PSRepository -Name $RepositoryName -SourceLocation $RepositoryPath -PublishLocation $RepositoryPath -InstallationPolicy Trusted
        Write-Host "✓ Repository registered: $RepositoryName" -ForegroundColor Green
    }
    else {
        Write-Host "✓ Repository already exists: $RepositoryName" -ForegroundColor Green
    }
}

function Sign-PowerShellFiles {
    <#
    .SYNOPSIS
        Signs all PowerShell files according to Microsoft's signing documentation.
    #>
    [CmdletBinding()]
    param(
        [string]$BuildDirectory,
        [hashtable]$Config
    )

    $result = [PSCustomObject]@{
        FilesSigned = 0
        CertificateThumbprint = $null
        Error = $null
    }

    try {
        # Get or create certificate
        $cert = Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert | Select-Object -First 1
        
        if (-not $cert) {
            Write-Host "Creating code signing certificate..." -ForegroundColor Yellow
            $certParams = @{
                Subject = $Config.Certificate.Subject
                Type = $Config.Certificate.Type
                CertStoreLocation = $Config.Certificate.CertStoreLocation
                HashAlgorithm = $Config.Certificate.HashAlgorithm
                KeyUsage = $Config.Certificate.KeyUsage
                FriendlyName = $Config.Certificate.FriendlyName
                TextExtension = @("2.5.29.37={text}1.3.6.1.5.5.7.3.3")
            }
            
            # Add validity period if specified
            if ($Config.Certificate.ValidityPeriod -and $Config.Certificate.ValidityPeriodUnits) {
                $certParams.NotAfter = (Get-Date).AddYears($Config.Certificate.ValidityPeriodUnits)
            }
            
            $cert = New-SelfSignedCertificate @certParams
            Write-Host "✓ Certificate created: $($cert.Thumbprint)" -ForegroundColor Green
        }
        else {
            Write-Host "✓ Using existing certificate: $($cert.Thumbprint)" -ForegroundColor Green
        }

        $result.CertificateThumbprint = $cert.Thumbprint

        # Export PFX certificate for inclusion in package
        $pfxPath = Join-Path $BuildDirectory "CodeSigningCertificate.pfx"
        $pfxBytes = $cert.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pkcs12, $Config.Certificate.ExportPassword)
        [System.IO.File]::WriteAllBytes($pfxPath, $pfxBytes)
        Write-Host "✓ Exported PFX certificate: $pfxPath" -ForegroundColor Green

        # Sign all PowerShell files according to Microsoft documentation
        $fileTypes = $Config.Signing.FileTypes
        $filesToSign = @()
        
        foreach ($fileType in $fileTypes) {
            $files = Get-ChildItem -Path $BuildDirectory -Filter "*$fileType" -Recurse
            $filesToSign += $files
        }

        Write-Host "Found $($filesToSign.Count) files to sign" -ForegroundColor Cyan

        foreach ($file in $filesToSign) {
            try {
                $signParams = @{
                    FilePath = $file.FullName
                    Certificate = $cert
                }

                # Add timestamp server if configured
                if ($Config.Signing.IncludeTimestamp -and $Config.Certificate.TimestampServer) {
                    $signParams.TimestampServer = $Config.Certificate.TimestampServer
                }

                Set-AuthenticodeSignature @signParams | Out-Null
                $result.FilesSigned++
                $relativePath = $file.FullName.Replace($BuildDirectory, "").TrimStart('\')
                Write-Host "  ✓ Signed: $relativePath" -ForegroundColor Green
            }
            catch {
                $relativePath = $file.FullName.Replace($BuildDirectory, "").TrimStart('\')
                Write-Warning "  ✗ Failed to sign: $relativePath - $($_.Exception.Message)"
            }
        }

        Write-Host "✓ Signed $($result.FilesSigned) files" -ForegroundColor Green
    }
    catch {
        $result.Error = $_.Exception.Message
        Write-Error "Signing failed: $($_.Exception.Message)"
    }

    return $result
}

function Publish-ModuleToRepository {
    <#
    .SYNOPSIS
        Publishes the module to the local repository.
    #>
    [CmdletBinding()]
    param(
        [string]$BuildDirectory,
        [string]$RepositoryName
    )

    try {
        # Find the module manifest
        $manifestFile = Get-ChildItem -Path $BuildDirectory -Filter "*.psd1" | Select-Object -First 1
        
        if (-not $manifestFile) {
            throw "No module manifest (.psd1) found in build directory"
        }

        # Publish the module
        Publish-Module -Path $BuildDirectory -Repository $RepositoryName -Force -SkipPublisherCheck
        
        Write-Host "✓ Module published to repository: $RepositoryName" -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to publish module: $($_.Exception.Message)"
        throw
    }
}

# Export the main function
Export-ModuleMember -Function Build-Module
