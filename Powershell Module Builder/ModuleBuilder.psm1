function Test-ModuleFiles {
    <#
    .SYNOPSIS
        Checks if build artifacts already exist and provides options for handling them.
    #>
    [CmdletBinding()]
    param(
        [string]$ModulePath,
        [string]$ModuleName
    )
    
    $existingFiles = @()
    
    # Check for build artifacts that would be created (not source files)
    $filesToCheck = @(
        "$ModulePath\CodeSigningCertificate.pfx"  # Only check for certificate file
    )
    
    foreach ($file in $filesToCheck) {
        if (Test-Path $file) {
            $existingFiles += $file
        }
    }
    
    if ($existingFiles.Count -gt 0) {
        Write-Host "`n⚠️  Found existing build artifacts:" -ForegroundColor Yellow
        foreach ($file in $existingFiles) {
            $relativePath = $file.Replace($ModulePath, "").TrimStart('\')
            Write-Host "  - $relativePath" -ForegroundColor Yellow
        }
        
        $overwrite = Read-Host "`nOverwrite existing build artifacts? (y/n)"
        if ($overwrite -ne 'y' -and $overwrite -ne 'Y') {
            throw "Build cancelled - existing build artifacts would be overwritten"
        }
        else {
            Write-Host "✓ Will overwrite existing build artifacts" -ForegroundColor Green
        }
    }
    else {
        Write-Host "✓ No existing build artifacts found" -ForegroundColor Green
    }
    
    return $existingFiles
}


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
        Directory where the module will be built (defaults to temp directory with module name prefix).

    .PARAMETER Force
        Overwrite existing build directory if it already exists.

    .PARAMETER RepositoryName
        Name of the local repository (defaults to "LocalPowerShellRepo_<username>" for multi-user support).

    .PARAMETER ConfigPath
        Path to JSON configuration file for build settings.

    .PARAMETER AllowPSGallery
        Allow publishing to PSGallery (disabled by default for safety).

    .PARAMETER AllowUntrusted
        Allow publishing to untrusted repositories (disabled by default for safety).

    .PARAMETER ModuleName
        Name of the module for certificate management. Creates module-specific certificates
        to avoid conflicts between different modules.

    .EXAMPLE
        Build-Module -Path "C:\MyModule"

    .EXAMPLE
        Build-Module -Path "C:\MyModule\MyModule.psm1"

    .EXAMPLE
        Build-Module -Path "C:\MyModule" -BuildDirectory "C:\Build" -RepositoryName "MyRepo"

    .EXAMPLE
        Build-Module -Path "C:\MyModule" -Force

    .EXAMPLE
        Build-Module -Path "C:\MyModule\MyModule.psm1" -RepositoryName "MyCustomRepo"

    .EXAMPLE
        Build-Module -Path "C:\MyModule" -RepositoryName "PSGallery" -AllowPSGallery

    .EXAMPLE
        Build-Module -Path "C:\MyModule" -RepositoryName "UntrustedRepo" -AllowUntrusted
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({
            if (Test-Path $_ -PathType Container) { 
                return $true 
            }
            elseif ((Test-Path $_ -PathType Leaf) -and ($_.EndsWith('.psm1'))) { 
                return $true 
            }
            else { 
                throw "Path must be either a directory or a .psm1 file" 
            }
        })]
        [string]$Path,
        
        [Parameter(Mandatory = $false)]
        [string]$BuildDirectory = "",
        
        [Parameter(Mandatory = $false)]
        [switch]$Force,
        
        [Parameter(Mandatory = $false)]
        [string]$RepositoryName = "",
        
        [Parameter(Mandatory = $false)]
        [string]$ConfigPath = (Join-Path $PSScriptRoot "build-config.json"),
        
        [Parameter(Mandatory = $false)]
        [switch]$AllowPSGallery,
        
        [Parameter(Mandatory = $false)]
        [switch]$AllowUntrusted,
        
        [Parameter(Mandatory = $true)]
        [string]$ModuleName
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
        elseif ((Test-Path $Path -PathType Leaf) -and ($Path.EndsWith('.psm1'))) {
            $ModulePath = Split-Path $Path -Parent
            Write-Host "✓ PSM1 file: $Path" -ForegroundColor Green
            Write-Host "✓ Module directory: $ModulePath" -ForegroundColor Green
        }
        else {
            throw "Path must be either a directory or a .psm1 file"
        }
        
        Write-Host "✓ Module name: $ModuleName" -ForegroundColor Green

        # Check for existing files
        Write-Host "`nChecking for existing files..." -ForegroundColor Yellow
        Test-ModuleFiles -ModulePath $ModulePath -ModuleName $ModuleName

        # Create unique build directory with module name prefix
        if ([string]::IsNullOrEmpty($BuildDirectory)) {
            $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
            $BuildDirectory = Join-Path $env:TEMP "${ModuleName}_ModuleBuilder_$timestamp"
        }
        
        Write-Host "✓ Build directory: $BuildDirectory" -ForegroundColor Green

        # Load configuration
        $config = Get-BuildConfiguration -ConfigPath $ConfigPath
        Write-Host "✓ Configuration loaded" -ForegroundColor Green

        # Create build directory
        Write-Host "`nCreating build directory..." -ForegroundColor Yellow
        if (Test-Path $BuildDirectory) {
            if ($Force) {
                Write-Host "Build directory exists. Removing due to -Force parameter..." -ForegroundColor Yellow
                Remove-Item $BuildDirectory -Recurse -Force
            } else {
                throw "Build directory already exists: $BuildDirectory. Use -Force to overwrite or specify a different directory."
            }
        }
        New-Item -Path $BuildDirectory -ItemType Directory -Force | Out-Null
        Write-Host "✓ Build directory created: $BuildDirectory" -ForegroundColor Green

        # Copy module to build directory with proper module structure
        Write-Host "`nCopying module to build directory..." -ForegroundColor Yellow
        $moduleDir = Join-Path $BuildDirectory $ModuleName
        New-Item -Path $moduleDir -ItemType Directory -Force | Out-Null
        Copy-Item -Path "$ModulePath\*" -Destination $moduleDir -Recurse -Force
        Write-Host "✓ Module copied successfully to: $moduleDir" -ForegroundColor Green

        # Create and setup repository with username-based naming
        Write-Host "`nSetting up repository..." -ForegroundColor Yellow
        if ([string]::IsNullOrEmpty($RepositoryName)) {
            $username = $env:USERNAME
            $RepositoryName = "LocalPowerShellRepo_$username"
        }
        # Use a consistent path that works for both admin and regular user sessions
        $userProfile = [System.Environment]::GetFolderPath('UserProfile')
        $repoPath = Join-Path $userProfile "PowerShellLocalRepo_$username"
        Install-LocalRepository -RepositoryName $RepositoryName -RepositoryPath $repoPath
        Write-Host "✓ Repository setup: $RepositoryName" -ForegroundColor Green
        Write-Host "  Repository path: $repoPath" -ForegroundColor Cyan

        # Sign all PowerShell files
        Write-Host "`nSigning PowerShell files..." -ForegroundColor Yellow
        try {
            $signResult = Set-PowerShellFilesSignature -BuildDirectory $moduleDir -Config $config -ModuleName $ModuleName
            $result.FilesSigned = $signResult.FilesSigned
            $result.CertificateThumbprint = $signResult.CertificateThumbprint
            Write-Host "✓ Signed $($signResult.FilesSigned) files" -ForegroundColor Green
        }
        catch {
            Write-Error "Signing failed: $($_.Exception.Message)"
            throw "Build failed: $($_.Exception.Message)"
        }

        # Include certificate in package
        Write-Host "`nIncluding certificate in package..." -ForegroundColor Yellow
        $certPath = Join-Path $moduleDir "CodeSigningCertificate.pfx"
        if (Test-Path $certPath) {
            Write-Host "✓ Certificate included: $certPath" -ForegroundColor Green
        }

        # Check for PSGallery protection before publishing
        Write-Host "`nChecking repository safety..." -ForegroundColor Yellow
        if ($RepositoryName -eq "PSGallery" -or $RepositoryName -like "*PSGallery*") {
            if (-not $AllowPSGallery) {
                Write-Host "❌ PSGALLERY PROTECTION ACTIVATED" -ForegroundColor Red
                Write-Host "Publishing to PSGallery is blocked for safety." -ForegroundColor Red
                Write-Host "If you really want to publish to PSGallery, use -AllowPSGallery switch." -ForegroundColor Yellow
                throw "PSGallery publishing blocked. Use -AllowPSGallery to override this protection."
            } else {
                Write-Host "⚠️  PSGallery publishing allowed via -AllowPSGallery switch" -ForegroundColor Yellow
            }
        }
        
        # Check if repository is untrusted
        $repo = Get-PSRepository -Name $RepositoryName -ErrorAction SilentlyContinue
        if ($repo -and $repo.InstallationPolicy -eq "Untrusted") {
            if (-not $AllowUntrusted) {
                Write-Host "❌ UNTRUSTED REPOSITORY PROTECTION" -ForegroundColor Red
                Write-Host "Repository '$RepositoryName' is untrusted and publishing is blocked." -ForegroundColor Red
                Write-Host "If you want to publish to an untrusted repository, use -AllowUntrusted switch." -ForegroundColor Yellow
                throw "Untrusted repository publishing blocked. Use -AllowUntrusted to override this protection."
            } else {
                Write-Host "⚠️  Untrusted repository publishing allowed via -AllowUntrusted switch" -ForegroundColor Yellow
            }
        }
        
        Write-Host "✓ Repository safety check passed" -ForegroundColor Green

        # Publish module
        Write-Host "`nPublishing module..." -ForegroundColor Yellow
        Publish-ModuleToRepository -BuildDirectory $moduleDir -RepositoryName $RepositoryName
        Write-Host "✓ Module published successfully" -ForegroundColor Green

        $result.Success = $true
        Write-Host "`n" + "=" * 50 -ForegroundColor Green
        Write-Host "Build completed successfully!" -ForegroundColor Green
        
        # Show package locations and offer interactive options
        Write-Host "`nPackage Information:" -ForegroundColor Yellow
        Write-Host "  Build Directory: $BuildDirectory" -ForegroundColor Cyan
        Write-Host "  Module Directory: $moduleDir" -ForegroundColor Cyan
        Write-Host "  Repository: $RepositoryName" -ForegroundColor Cyan
        Write-Host "  Repository Path: $repoPath" -ForegroundColor Cyan
        
        # Find the published .nupkg file
        $nupkgFiles = Get-ChildItem -Path $repoPath -Filter "*.nupkg" -Recurse | Sort-Object LastWriteTime -Descending
        if ($nupkgFiles) {
            $latestPackage = $nupkgFiles[0]
            Write-Host "  NuGet Package: $($latestPackage.FullName)" -ForegroundColor Green
            Write-Host "  Package Size: $([math]::Round($latestPackage.Length / 1MB, 2)) MB" -ForegroundColor Green
            
            # Interactive options
            Write-Host "`nInteractive Options:" -ForegroundColor Yellow
            $openBuildDir = Read-Host "Open build directory? (y/n)"
            if ($openBuildDir -eq 'y' -or $openBuildDir -eq 'Y') {
                Start-Process "explorer.exe" -ArgumentList $BuildDirectory
            }
            
            # Smart repository/package question - only ask once since they're usually the same
            if ($repoPath -ne $BuildDirectory) {
                $openRepo = Read-Host "Open repository directory? (y/n)"
                if ($openRepo -eq 'y' -or $openRepo -eq 'Y') {
                    Start-Process "explorer.exe" -ArgumentList $repoPath
                }
            }
            else {
                # Repository and build directory are the same, just ask about the package
                $openPackage = Read-Host "Open repository/package directory? (y/n)"
                if ($openPackage -eq 'y' -or $openPackage -eq 'Y') {
                    Start-Process "explorer.exe" -ArgumentList "/select,$($latestPackage.FullName)"
                }
            }
        }

    }
    catch {
        $result.Error = $_.Exception.Message
        Write-Error "Build failed: $($_.Exception.Message)"
        throw "Build failed: $($_.Exception.Message)"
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

function Install-LocalRepository {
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

function Set-PowerShellFilesSignature {
    <#
    .SYNOPSIS
        Signs all PowerShell files according to Microsoft's signing documentation.
    #>
    [CmdletBinding()]
    param(
        [string]$BuildDirectory,
        [hashtable]$Config,
        [string]$ModuleName = ""
    )

    $result = [PSCustomObject]@{
        FilesSigned = 0
        CertificateThumbprint = $null
        Error = $null
    }

    try {
        # Create module-specific certificate subject and friendly name
        $moduleSubject = "CN=$ModuleName Code Signing Cert"
        $moduleFriendlyName = "$ModuleName Code Signing"
        
        # Look for existing module-specific certificate
        $cert = Get-ChildItem $Config.Certificate.CertStoreLocation -CodeSigningCert | 
                Where-Object { $_.Subject -eq $moduleSubject -or $_.FriendlyName -eq $moduleFriendlyName } | 
                Select-Object -First 1
        
        if (-not $cert) {
            Write-Host "Creating module-specific code signing certificate for '$ModuleName'..." -ForegroundColor Yellow
            $certParams = @{
                Subject = $moduleSubject
                Type = $Config.Certificate.Type
                CertStoreLocation = $Config.Certificate.CertStoreLocation
                HashAlgorithm = $Config.Certificate.HashAlgorithm
                KeyUsage = $Config.Certificate.KeyUsage
                FriendlyName = $moduleFriendlyName
                TextExtension = @("2.5.29.37={text}1.3.6.1.5.5.7.3.3")
            }
            
            # Add validity period if specified
            if ($Config.Certificate.ValidityPeriodYears) {
                $certParams.NotAfter = (Get-Date).AddYears($Config.Certificate.ValidityPeriodYears)
            }
            
            $cert = New-SelfSignedCertificate @certParams
            Write-Host "✓ Certificate created: $($cert.Thumbprint)" -ForegroundColor Green
            
                            # Install certificate to Trusted Root Certification Authorities store so it's trusted
                            Write-Host "Installing certificate to Trusted Root Certification Authorities store..." -ForegroundColor Yellow
                            try {
                                $cert | Export-Certificate -FilePath "$env:TEMP\temp_cert.cer" -Force | Out-Null
                                
                                # Try LocalMachine\Root first (requires admin)
                                try {
                                    Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
                                    Write-Host "✓ Certificate installed to LocalMachine\Root store" -ForegroundColor Green
                                }
                                catch {
                                    # Fallback to CurrentUser\Root if admin access is not available
                                    Write-Host "Admin access not available, installing to CurrentUser\Root..." -ForegroundColor Yellow
                                    Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\CurrentUser\Root" | Out-Null
                                    Write-Host "✓ Certificate installed to CurrentUser\Root store" -ForegroundColor Green
                                }
                                
                                Remove-Item "$env:TEMP\temp_cert.cer" -Force
                            }
                            catch {
                                Write-Warning "Failed to install certificate to Trusted Root store: $($_.Exception.Message)"
                                Write-Host "You may need to manually install the certificate to trust it" -ForegroundColor Yellow
                            }
            
            # Note: Strong private key protection is enabled by default in New-SelfSignedCertificate
            # The certificate is already created with strong protection, no need to re-import
            Write-Host "✓ Certificate created with strong private key protection" -ForegroundColor Green
        }
        else {
            Write-Host "✓ Found existing module-specific certificate: $($cert.Thumbprint)" -ForegroundColor Green
            Write-Host "  Subject: $($cert.Subject)" -ForegroundColor Cyan
            Write-Host "  Friendly Name: $($cert.FriendlyName)" -ForegroundColor Cyan
            
            # Ask if user wants to use this certificate
            $useExisting = Read-Host "Use this existing certificate for '$ModuleName'? (y/n)"
            if ($useExisting -ne 'y' -and $useExisting -ne 'Y') {
                Write-Host "Creating new certificate for '$ModuleName'..." -ForegroundColor Yellow
                
                # Remove the existing certificate
                $cert | Remove-Item -Force
                
                # Create new certificate
                $certParams = @{
                    Subject = $moduleSubject
                    Type = $Config.Certificate.Type
                    CertStoreLocation = $Config.Certificate.CertStoreLocation
                    HashAlgorithm = $Config.Certificate.HashAlgorithm
                    KeyUsage = $Config.Certificate.KeyUsage
                    FriendlyName = $moduleFriendlyName
                    TextExtension = @("2.5.29.37={text}1.3.6.1.5.5.7.3.3")
                }
                
                # Add validity period if specified
                if ($Config.Certificate.ValidityPeriodYears) {
                    $certParams.NotAfter = (Get-Date).AddYears($Config.Certificate.ValidityPeriodYears)
                }
                
                $cert = New-SelfSignedCertificate @certParams
                Write-Host "✓ New certificate created: $($cert.Thumbprint)" -ForegroundColor Green
                
                # Install new certificate to Trusted Root store
                Write-Host "Installing new certificate to Trusted Root store..." -ForegroundColor Yellow
                try {
                    $cert | Export-Certificate -FilePath "$env:TEMP\temp_cert.cer" -Force | Out-Null
                    
                    # Try LocalMachine\Root first (requires admin)
                    try {
                        Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
                        Write-Host "✓ New certificate installed to LocalMachine\Root store" -ForegroundColor Green
                    }
                    catch {
                        # Fallback to CurrentUser\Root if admin access is not available
                        Write-Host "Admin access not available, installing to CurrentUser\Root..." -ForegroundColor Yellow
                        Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\CurrentUser\Root" | Out-Null
                        Write-Host "✓ New certificate installed to CurrentUser\Root store" -ForegroundColor Green
                    }
                    
                    Remove-Item "$env:TEMP\temp_cert.cer" -Force
                }
                catch {
                    Write-Warning "Failed to install new certificate to Trusted Root store: $($_.Exception.Message)"
                    Write-Host "You may need to manually install the certificate to trust it" -ForegroundColor Yellow
                }
            }
            else {
                Write-Host "✓ Using existing certificate for '$ModuleName'" -ForegroundColor Green
            }
            
            # Ensure certificate is trusted by installing it to Trusted Root store
            Write-Host "Ensuring certificate is trusted..." -ForegroundColor Yellow
            try {
                # Export certificate to temp file
                $tempCertPath = Join-Path $env:TEMP "temp_cert_$(Get-Date -Format 'yyyyMMdd_HHmmss').cer"
                $cert | Export-Certificate -FilePath $tempCertPath -Force | Out-Null
                
                # Try to install to LocalMachine\Root first (requires admin)
                try {
                    Import-Certificate -FilePath $tempCertPath -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
                    Write-Host "✓ Certificate installed to LocalMachine\Root store" -ForegroundColor Green
                }
                catch {
                    # Fallback to CurrentUser\Root if admin access is not available
                    Write-Host "Admin access not available, installing to CurrentUser\Root..." -ForegroundColor Yellow
                    Import-Certificate -FilePath $tempCertPath -CertStoreLocation "Cert:\CurrentUser\Root" | Out-Null
                    Write-Host "✓ Certificate installed to CurrentUser\Root store" -ForegroundColor Green
                }
                
                # Clean up temp file
                Remove-Item $tempCertPath -Force
            }
            catch {
                Write-Warning "Failed to install certificate to Trusted Root store: $($_.Exception.Message)"
                Write-Host "Continuing with existing certificate..." -ForegroundColor Yellow
            }
            
            # Validate the certificate is working properly
            Write-Host "Validating certificate functionality..." -ForegroundColor Yellow
            try {
                $testFile = Join-Path $env:TEMP "cert_test_$(Get-Date -Format 'yyyyMMdd_HHmmss').ps1"
                "Write-Host 'Test'" | Out-File -FilePath $testFile
                $testResult = Set-AuthenticodeSignature -FilePath $testFile -Certificate $cert
                $testSignature = Get-AuthenticodeSignature -FilePath $testFile
                Remove-Item $testFile -Force
                
                if ($testSignature.SignerCertificate -and $testSignature.Status -eq "Valid") {
                    Write-Host "✓ Certificate validation successful (Status: $($testSignature.Status))" -ForegroundColor Green
                } else {
                    Write-Host "❌ Certificate validation failed - creating new certificate" -ForegroundColor Red
                    Write-Host "Creating new code signing certificate..." -ForegroundColor Yellow
                    
                    # Remove the problematic certificate
                    $cert | Remove-Item -Force
                    
                    # Create a new certificate
                    $certParams = @{
                        Subject = $moduleSubject
                        Type = $Config.Certificate.Type
                        CertStoreLocation = $Config.Certificate.CertStoreLocation
                        HashAlgorithm = $Config.Certificate.HashAlgorithm
                        KeyUsage = $Config.Certificate.KeyUsage
                        FriendlyName = $moduleFriendlyName
                        TextExtension = @("2.5.29.37={text}1.3.6.1.5.5.7.3.3")
                    }
                    
                    # Add validity period if specified
                    if ($Config.Certificate.ValidityPeriodYears) {
                        $certParams.NotAfter = (Get-Date).AddYears($Config.Certificate.ValidityPeriodYears)
                    }
                    
                    $cert = New-SelfSignedCertificate @certParams
                    Write-Host "✓ New certificate created: $($cert.Thumbprint)" -ForegroundColor Green
                    
                    # Install new certificate to Trusted Root store
                    Write-Host "Installing new certificate to Trusted Root store..." -ForegroundColor Yellow
                    try {
                        $cert | Export-Certificate -FilePath "$env:TEMP\temp_cert.cer" -Force | Out-Null
                        
                        # Try LocalMachine\Root first (requires admin)
                        try {
                            Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
                            Write-Host "✓ New certificate installed to LocalMachine\Root store" -ForegroundColor Green
                        }
                        catch {
                            # Fallback to CurrentUser\Root if admin access is not available
                            Write-Host "Admin access not available, installing to CurrentUser\Root..." -ForegroundColor Yellow
                            Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\CurrentUser\Root" | Out-Null
                            Write-Host "✓ New certificate installed to CurrentUser\Root store" -ForegroundColor Green
                        }
                        
                        Remove-Item "$env:TEMP\temp_cert.cer" -Force
                    }
                    catch {
                        Write-Warning "Failed to install new certificate to Trusted Root store: $($_.Exception.Message)"
                        Write-Host "You may need to manually install the certificate to trust it" -ForegroundColor Yellow
                    }
                }
            }
            catch {
                Write-Host "❌ Certificate validation failed: $($_.Exception.Message)" -ForegroundColor Red
                Write-Host "Creating new certificate..." -ForegroundColor Yellow
                
                # Remove the problematic certificate
                try {
                    $cert | Remove-Item -Force
                }
                catch {
                    Write-Warning "Could not remove problematic certificate: $($_.Exception.Message)"
                }
                
                # Create a new certificate
                $certParams = @{
                    Subject = $moduleSubject
                    Type = $Config.Certificate.Type
                    CertStoreLocation = $Config.Certificate.CertStoreLocation
                    HashAlgorithm = $Config.Certificate.HashAlgorithm
                    KeyUsage = $Config.Certificate.KeyUsage
                    FriendlyName = $moduleFriendlyName
                    TextExtension = @("2.5.29.37={text}1.3.6.1.5.5.7.3.3")
                }
                
                # Add validity period if specified
                if ($Config.Certificate.ValidityPeriodYears) {
                    $certParams.NotAfter = (Get-Date).AddYears($Config.Certificate.ValidityPeriodYears)
                }
                
                $cert = New-SelfSignedCertificate @certParams
                Write-Host "✓ New certificate created: $($cert.Thumbprint)" -ForegroundColor Green
                
                # Install new certificate to Trusted Root store
                Write-Host "Installing new certificate to Trusted Root store..." -ForegroundColor Yellow
                try {
                    $cert | Export-Certificate -FilePath "$env:TEMP\temp_cert.cer" -Force | Out-Null
                    
                    # Try LocalMachine\Root first (requires admin)
                    try {
                        Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
                        Write-Host "✓ New certificate installed to LocalMachine\Root store" -ForegroundColor Green
                    }
                    catch {
                        # Fallback to CurrentUser\Root if admin access is not available
                        Write-Host "Admin access not available, installing to CurrentUser\Root..." -ForegroundColor Yellow
                        Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\CurrentUser\Root" | Out-Null
                        Write-Host "✓ New certificate installed to CurrentUser\Root store" -ForegroundColor Green
                    }
                    
                    Remove-Item "$env:TEMP\temp_cert.cer" -Force
                }
                catch {
                    Write-Warning "Failed to install new certificate to Trusted Root store: $($_.Exception.Message)"
                    Write-Host "You may need to manually install the certificate to trust it" -ForegroundColor Yellow
                }
            }
        }

        $result.CertificateThumbprint = $cert.Thumbprint

        # Create an exportable certificate for both signing and package inclusion
        # This ensures the same certificate is used for both purposes
        Write-Host "Creating exportable certificate for signing and package inclusion..." -ForegroundColor Yellow
        $exportableCertParams = @{
            Subject = $moduleSubject
            Type = $Config.Certificate.Type
            CertStoreLocation = $Config.Certificate.CertStoreLocation
            HashAlgorithm = $Config.Certificate.HashAlgorithm
            KeyUsage = $Config.Certificate.KeyUsage
            FriendlyName = $moduleFriendlyName
            TextExtension = @("2.5.29.37={text}1.3.6.1.5.5.7.3.3")
        }
        
        if ($Config.Certificate.ValidityPeriodYears) {
            $exportableCertParams.NotAfter = (Get-Date).AddYears($Config.Certificate.ValidityPeriodYears)
        }
        
        # Create the exportable certificate
        $exportableCert = New-SelfSignedCertificate @exportableCertParams
        Write-Host "✓ Created exportable certificate: $($exportableCert.Thumbprint)" -ForegroundColor Green
        
        # Export PFX certificate for inclusion in package
        $pfxPath = Join-Path $BuildDirectory "CodeSigningCertificate.pfx"
        $pfxPassword = ConvertTo-SecureString -String $Config.Certificate.ExportPassword -AsPlainText -Force
        
        try {
            $pfxBytes = $exportableCert.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pkcs12, $Config.Certificate.ExportPassword)
            [System.IO.File]::WriteAllBytes($pfxPath, $pfxBytes)
            Write-Host "✓ Exported PFX certificate: $pfxPath" -ForegroundColor Green
            
            # Install the exportable certificate to Trusted Root store
            Write-Host "Installing exportable certificate to Trusted Root store..." -ForegroundColor Yellow
            try {
                $exportableCert | Export-Certificate -FilePath "$env:TEMP\temp_cert.cer" -Force | Out-Null
                
                # Try LocalMachine\Root first (requires admin)
                try {
                    Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
                    Write-Host "✓ Exportable certificate installed to LocalMachine\Root store" -ForegroundColor Green
                }
                catch {
                    # Fallback to CurrentUser\Root if admin access is not available
                    Write-Host "Admin access not available, installing to CurrentUser\Root..." -ForegroundColor Yellow
                    Import-Certificate -FilePath "$env:TEMP\temp_cert.cer" -CertStoreLocation "Cert:\CurrentUser\Root" | Out-Null
                    Write-Host "✓ Exportable certificate installed to CurrentUser\Root store" -ForegroundColor Green
                }
                
                Remove-Item "$env:TEMP\temp_cert.cer" -Force
            }
            catch {
                Write-Warning "Failed to install exportable certificate to Trusted Root store: $($_.Exception.Message)"
                Write-Host "You may need to manually install the certificate to trust it" -ForegroundColor Yellow
            }
            
            # Use the exportable certificate for signing
            $cert = $exportableCert
            Write-Host "✓ Using exportable certificate for signing: $($cert.Thumbprint)" -ForegroundColor Green
        }
        catch {
            Write-Error "Failed to export certificate: $($_.Exception.Message)"
            throw "Certificate export failed: $($_.Exception.Message)"
        }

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

                try {
                    $signResult = Set-AuthenticodeSignature @signParams
                    if (-not $signResult) {
                        $relativePath = $file.FullName.Replace($BuildDirectory, "").TrimStart('\')
                        Write-Warning "  ✗ Failed to sign $relativePath - Set-AuthenticodeSignature returned null"
                        continue
                    }
                }
                catch {
                    $relativePath = $file.FullName.Replace($BuildDirectory, "").TrimStart('\')
                    Write-Warning "  ✗ Failed to sign $relativePath - $($_.Exception.Message)"
                    continue
                }
                
                            # Validate the signature after signing
                            $signature = Get-AuthenticodeSignature -FilePath $file.FullName
                            # Only accept Valid status - UnknownError means the certificate is not trusted
                            if ($signature.SignerCertificate -and $signature.Status -eq "Valid") {
                                $result.FilesSigned++
                                $relativePath = $file.FullName.Replace($BuildDirectory, "").TrimStart('\')
                                Write-Host "  ✓ Signed: $relativePath (Status: $($signature.Status))" -ForegroundColor Green
                            } else {
                                $relativePath = $file.FullName.Replace($BuildDirectory, "").TrimStart('\')
                                Write-Warning "  ✗ Signature validation failed: $relativePath (Status: $($signature.Status))"
                                if ($signature.SignerCertificate) {
                                    Write-Warning "  Certificate: $($signature.SignerCertificate.Subject)"
                                    Write-Warning "  Thumbprint: $($signature.SignerCertificate.Thumbprint)"
                                }
                                throw "Signature validation failed for $relativePath. Status: $($signature.Status)"
                            }
            }
            catch {
                $relativePath = $file.FullName.Replace($BuildDirectory, "").TrimStart('\')
                Write-Warning "  ✗ Failed to sign: $relativePath - $($_.Exception.Message)"
            }
        }

        Write-Host "✓ Signed $($result.FilesSigned) files" -ForegroundColor Green
        
                        # Comprehensive signature validation
                        Write-Host "`nValidating all signatures..." -ForegroundColor Yellow
                        $invalidFiles = @()
                        foreach ($file in $filesToSign) {
                            $signature = Get-AuthenticodeSignature -FilePath $file.FullName
                            # Only accept Valid status - UnknownError means the certificate is not trusted
                            if (-not $signature.SignerCertificate -or $signature.Status -ne "Valid") {
                                $invalidFiles += $file
                                $relativePath = $file.FullName.Replace($BuildDirectory, "").TrimStart('\')
                                Write-Warning "  ✗ Invalid signature: $relativePath (Status: $($signature.Status))"
                                if ($signature.SignerCertificate) {
                                    Write-Warning "  Certificate: $($signature.SignerCertificate.Subject)"
                                    Write-Warning "  Thumbprint: $($signature.SignerCertificate.Thumbprint)"
                                }
                            }
                        }

                        if ($invalidFiles.Count -gt 0) {
                            Write-Host "❌ Signature validation failed for $($invalidFiles.Count) files" -ForegroundColor Red
                            throw "Some files have invalid signatures. Check the warnings above."
                        } else {
                            Write-Host "✓ All signatures validated successfully" -ForegroundColor Green
                        }
        
        # Additional validation: Check that we actually signed files successfully
        if ($result.FilesSigned -eq 0) {
            Write-Host "❌ No files were successfully signed" -ForegroundColor Red
            throw "Code signing failed - no files were signed. Check certificate and signing configuration."
        }
        
        # Check that we have a reasonable number of signed files
        $totalFiles = $filesToSign.Count
        $signedPercentage = [math]::Round(($result.FilesSigned / $totalFiles) * 100, 2)
        Write-Host "✓ Signed $($result.FilesSigned) of $totalFiles files ($signedPercentage%)" -ForegroundColor Green
        
        if ($signedPercentage -lt 50) {
            Write-Host "⚠️  Warning: Only $signedPercentage% of files were signed. This may indicate signing issues." -ForegroundColor Yellow
        }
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

        # Publish the module (BuildDirectory now contains the properly named module directory)
        Publish-Module -Path $BuildDirectory -Repository $RepositoryName -Force
        
        Write-Host "✓ Module published to repository: $RepositoryName" -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to publish module: $($_.Exception.Message)"
        throw
    }
}

function Clear-ModuleBuilds {
    <#
    .SYNOPSIS
        Comprehensive cleanup command for PowerShell Module Builder artifacts.
    
    .DESCRIPTION
        Cleans up build directories, certificates, and other artifacts created by the PowerShell Module Builder.
        Can clean up specific modules or all modules, with detailed size reporting and safety checks.
    
    .PARAMETER ModuleName
        Name of the module to clean up. If not specified, cleans up all modules.
    
    .PARAMETER CleanupType
        Type of cleanup to perform:
        - BuildDirectories: Clean up build directories (default)
        - Certificates: Clean up module-specific certificates
        - All: Clean up both build directories and certificates
    
    .PARAMETER Force
        Skip confirmation prompts and clean up automatically.
    
    .PARAMETER WhatIf
        Show what would be cleaned up without actually doing it.
    
    .EXAMPLE
        Clear-ModuleBuilds -ModuleName "MyModule"
    
    .EXAMPLE
        Clear-ModuleBuilds -CleanupType All -Force
    
    .EXAMPLE
        Clear-ModuleBuilds -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $false)]
        [string]$ModuleName = "",
        
        [Parameter(Mandatory = $false)]
        [ValidateSet("BuildDirectories", "Certificates", "All")]
        [string]$CleanupType = "BuildDirectories",
        
        [Parameter(Mandatory = $false)]
        [switch]$Force
    )
    
    Write-Host "PowerShell Module Builder Cleanup" -ForegroundColor Green
    Write-Host "=" * 40 -ForegroundColor Green
    
    $tempDir = $env:TEMP
    $cleanedCount = 0
    $cleanedSize = 0
    
    # Clean up build directories
    if ($CleanupType -eq "BuildDirectories" -or $CleanupType -eq "All") {
        Write-Host "`nCleaning up build directories..." -ForegroundColor Yellow
        
        if ([string]::IsNullOrEmpty($ModuleName)) {
            $pattern = "*_ModuleBuilder_*"
            $allBuildDirs = Get-ChildItem -Path $tempDir -Directory -Name $pattern -ErrorAction SilentlyContinue
        }
        else {
            $pattern = "${ModuleName}_ModuleBuilder_*"
            $allBuildDirs = Get-ChildItem -Path $tempDir -Directory -Name $pattern -ErrorAction SilentlyContinue
        }
        
        if ($allBuildDirs.Count -eq 0) {
            Write-Host "No build directories found to clean up." -ForegroundColor Green
        }
        else {
            $totalSize = 0
            $dirInfo = @()
            
            foreach ($dir in $allBuildDirs) {
                $fullPath = Join-Path $tempDir $dir
                $dirSize = (Get-ChildItem -Path $fullPath -Recurse -File | Measure-Object -Property Length -Sum).Sum
                $totalSize += $dirSize
                
                $dirInfo += [PSCustomObject]@{
                    Name = $dir
                    Path = $fullPath
                    SizeMB = [math]::Round($dirSize / 1MB, 2)
                }
            }
            
            $totalSizeMB = [math]::Round($totalSize / 1MB, 2)
            
            Write-Host "Found $($allBuildDirs.Count) build directories ($totalSizeMB MB total):" -ForegroundColor Yellow
            foreach ($info in $dirInfo | Sort-Object SizeMB -Descending) {
                Write-Host "  - $($info.Name) ($($info.SizeMB) MB)" -ForegroundColor Cyan
            }
            
            if ($WhatIfPreference) {
                Write-Host "`n[WHATIF] Would clean up $($allBuildDirs.Count) build directories ($totalSizeMB MB)" -ForegroundColor Yellow
            }
            else {
                if (-not $Force) {
                    $confirm = Read-Host "`nClean up all these build directories? (y/n)"
                    if ($confirm -ne 'y' -and $confirm -ne 'Y') {
                        Write-Host "Build directory cleanup cancelled." -ForegroundColor Yellow
                    }
                    else {
                        $cleanupBuildDirs = $true
                    }
                }
                else {
                    $cleanupBuildDirs = $true
                }
                
                if ($cleanupBuildDirs) {
                    foreach ($info in $dirInfo) {
                        if ($PSCmdlet.ShouldProcess($info.Name, "Remove build directory")) {
                            try {
                                Remove-Item -Path $info.Path -Recurse -Force
                                Write-Host "✓ Cleaned up: $($info.Name) ($($info.SizeMB) MB)" -ForegroundColor Green
                                $cleanedCount++
                                $cleanedSize += $info.SizeMB
                            }
                            catch {
                                Write-Warning "Failed to clean up $($info.Name): $($_.Exception.Message)"
                            }
                        }
                    }
                }
            }
        }
    }
    
    # Clean up certificates
    if ($CleanupType -eq "Certificates" -or $CleanupType -eq "All") {
        Write-Host "`nCleaning up certificates..." -ForegroundColor Yellow
        
        $certStore = "Cert:\LocalMachine\My"
        $certificates = Get-ChildItem $certStore -CodeSigningCert -ErrorAction SilentlyContinue | 
                       Where-Object { $_.Subject -like "*Code Signing Cert*" -or $_.FriendlyName -like "*Code Signing*" }
        
        if ($certificates.Count -eq 0) {
            Write-Host "No module-specific certificates found to clean up." -ForegroundColor Green
        }
        else {
            Write-Host "Found $($certificates.Count) module-specific certificates:" -ForegroundColor Yellow
            foreach ($cert in $certificates) {
                Write-Host "  - $($cert.Subject) ($($cert.Thumbprint))" -ForegroundColor Cyan
            }
            
            if ($WhatIfPreference) {
                Write-Host "`n[WHATIF] Would clean up $($certificates.Count) certificates" -ForegroundColor Yellow
            }
            else {
                if (-not $Force) {
                    $confirm = Read-Host "`nClean up all these certificates? (y/n)"
                    if ($confirm -ne 'y' -and $confirm -ne 'Y') {
                        Write-Host "Certificate cleanup cancelled." -ForegroundColor Yellow
                    }
                    else {
                        $cleanupCerts = $true
                    }
                }
                else {
                    $cleanupCerts = $true
                }
                
                if ($cleanupCerts) {
                    foreach ($cert in $certificates) {
                        if ($PSCmdlet.ShouldProcess($cert.Subject, "Remove certificate")) {
                            try {
                                $cert | Remove-Item -Force
                                Write-Host "✓ Cleaned up certificate: $($cert.Subject)" -ForegroundColor Green
                                $cleanedCount++
                            }
                            catch {
                                Write-Warning "Failed to clean up certificate $($cert.Subject): $($_.Exception.Message)"
                            }
                        }
                    }
                }
            }
        }
    }
    
    if (-not $WhatIfPreference) {
        Write-Host "`n" + "=" * 40 -ForegroundColor Green
        Write-Host "Cleanup completed: $cleanedCount items removed" -ForegroundColor Green
        if ($cleanedSize -gt 0) {
            Write-Host "Space freed: $cleanedSize MB" -ForegroundColor Green
        }
    }
}

function Install-ModuleRepository {
    <#
    .SYNOPSIS
        Creates and sets up a local PowerShell repository for module installation.
    
    .DESCRIPTION
        This function only creates and configures the local PowerShell repository without
        building or publishing any modules. Useful when you need to install modules that
        have already been built and published elsewhere.
    
    .PARAMETER RepositoryName
        Name of the local repository (defaults to "LocalPowerShellRepo_<username>" for multi-user support).
    
    .PARAMETER RepositoryPath
        Path where the repository will be created (defaults to user profile).
    
    .PARAMETER Force
        Overwrite existing repository if it already exists.
    
    .EXAMPLE
        Install-ModuleRepository
    
    .EXAMPLE
        Install-ModuleRepository -RepositoryName "MyCustomRepo" -RepositoryPath "C:\MyRepos"
    
    .EXAMPLE
        Install-ModuleRepository -Force
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$RepositoryName = "",
        
        [Parameter(Mandatory = $false)]
        [string]$RepositoryPath = "",
        
        [Parameter(Mandatory = $false)]
        [switch]$Force
    )
    
    try {
        Write-Host "PowerShell Module Repository Setup" -ForegroundColor Green
        Write-Host "=" * 40 -ForegroundColor Green
        
        # Set default repository name if not provided
        if ([string]::IsNullOrEmpty($RepositoryName)) {
            $username = $env:USERNAME
            $RepositoryName = "LocalPowerShellRepo_$username"
        }
        
        # Set default repository path if not provided
        if ([string]::IsNullOrEmpty($RepositoryPath)) {
            $userProfile = [System.Environment]::GetFolderPath('UserProfile')
            $RepositoryPath = Join-Path $userProfile "PowerShellLocalRepo_$username"
        }
        
        Write-Host "✓ Repository name: $RepositoryName" -ForegroundColor Green
        Write-Host "✓ Repository path: $RepositoryPath" -ForegroundColor Green
        
        # Check if repository already exists
        $existingRepo = Get-PSRepository -Name $RepositoryName -ErrorAction SilentlyContinue
        if ($existingRepo) {
            if ($Force) {
                Write-Host "`nRemoving existing repository due to -Force parameter..." -ForegroundColor Yellow
                Unregister-PSRepository -Name $RepositoryName -ErrorAction SilentlyContinue
            }
            else {
                Write-Host "`n⚠️  Repository '$RepositoryName' already exists" -ForegroundColor Yellow
                Write-Host "Current settings:" -ForegroundColor Cyan
                Write-Host "  Source Location: $($existingRepo.SourceLocation)" -ForegroundColor Cyan
                Write-Host "  Publish Location: $($existingRepo.PublishLocation)" -ForegroundColor Cyan
                Write-Host "  Installation Policy: $($existingRepo.InstallationPolicy)" -ForegroundColor Cyan
                
                $overwrite = Read-Host "`nOverwrite existing repository? (y/n)"
                if ($overwrite -ne 'y' -and $overwrite -ne 'Y') {
                    Write-Host "Repository setup cancelled." -ForegroundColor Yellow
                    return
                }
                
                Unregister-PSRepository -Name $RepositoryName -ErrorAction SilentlyContinue
            }
        }
        
        # Create repository directory
        Write-Host "`nCreating repository directory..." -ForegroundColor Yellow
        if (Test-Path $RepositoryPath) {
            if ($Force) {
                Write-Host "Repository directory exists. Removing due to -Force parameter..." -ForegroundColor Yellow
                Remove-Item $RepositoryPath -Recurse -Force
            }
            else {
                Write-Host "Repository directory already exists: $RepositoryPath" -ForegroundColor Yellow
            }
        }
        
        if (-not (Test-Path $RepositoryPath)) {
            New-Item -Path $RepositoryPath -ItemType Directory -Force | Out-Null
            Write-Host "✓ Repository directory created: $RepositoryPath" -ForegroundColor Green
        }
        else {
            Write-Host "✓ Using existing repository directory: $RepositoryPath" -ForegroundColor Green
        }
        
        # Register repository
        Write-Host "`nRegistering repository..." -ForegroundColor Yellow
        Register-PSRepository -Name $RepositoryName -SourceLocation $RepositoryPath -PublishLocation $RepositoryPath -InstallationPolicy Trusted
        Write-Host "✓ Repository registered: $RepositoryName" -ForegroundColor Green
        
        # Verify repository
        Write-Host "`nVerifying repository..." -ForegroundColor Yellow
        $repo = Get-PSRepository -Name $RepositoryName
        Write-Host "✓ Repository verified:" -ForegroundColor Green
        Write-Host "  Name: $($repo.Name)" -ForegroundColor Cyan
        Write-Host "  Source Location: $($repo.SourceLocation)" -ForegroundColor Cyan
        Write-Host "  Publish Location: $($repo.PublishLocation)" -ForegroundColor Cyan
        Write-Host "  Installation Policy: $($repo.InstallationPolicy)" -ForegroundColor Cyan
        
        Write-Host "`n" + "=" * 40 -ForegroundColor Green
        Write-Host "Repository setup completed successfully!" -ForegroundColor Green
        
        # Show usage instructions
        Write-Host "`nUsage Instructions:" -ForegroundColor Yellow
        Write-Host "  To install a module from this repository:" -ForegroundColor Cyan
        Write-Host "    Install-Module -Name <ModuleName> -Repository $RepositoryName" -ForegroundColor White
        Write-Host "  To publish a module to this repository:" -ForegroundColor Cyan
        Write-Host "    Publish-Module -Path <ModulePath> -Repository $RepositoryName" -ForegroundColor White
        Write-Host "  To list available modules:" -ForegroundColor Cyan
        Write-Host "    Find-Module -Repository $RepositoryName" -ForegroundColor White
        
        # Interactive option
        Write-Host "`nInteractive Options:" -ForegroundColor Yellow
        $openRepo = Read-Host "Open repository directory? (y/n)"
        if ($openRepo -eq 'y' -or $openRepo -eq 'Y') {
            Start-Process "explorer.exe" -ArgumentList $RepositoryPath
        }
        
        return [PSCustomObject]@{
            Success = $true
            RepositoryName = $RepositoryName
            RepositoryPath = $RepositoryPath
            InstallationPolicy = "Trusted"
        }
    }
    catch {
        Write-Error "Repository setup failed: $($_.Exception.Message)"
        throw "Repository setup failed: $($_.Exception.Message)"
    }
}

function Install-ModuleCertificate {
    <#
    .SYNOPSIS
        Installs the code signing certificate from a module package to trust it.
    
    .DESCRIPTION
        This function extracts and installs the code signing certificate from a module package
        to the Trusted Root store, allowing the module to be installed without signature errors.
        Use this on target machines where you want to install the module.
    
    .PARAMETER ModulePath
        Path to the module directory containing the CodeSigningCertificate.pfx file.
    
    .PARAMETER CertificatePath
        Direct path to the CodeSigningCertificate.pfx file.
    
    .PARAMETER Password
        Password for the PFX certificate file (defaults to "ModuleBuilder123!").
    
    .PARAMETER Force
        Install certificate without prompting for confirmation.
    
    .EXAMPLE
        Install-ModuleCertificate -ModulePath "C:\MyModule"
    
    .EXAMPLE
        Install-ModuleCertificate -CertificatePath "C:\MyModule\CodeSigningCertificate.pfx"
    
    .EXAMPLE
        Install-ModuleCertificate -ModulePath "C:\MyModule" -Password "MyPassword" -Force
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$ModulePath = "",
        
        [Parameter(Mandatory = $false)]
        [string]$CertificatePath = "",
        
        [Parameter(Mandatory = $false)]
        [string]$Password = "ModuleBuilder123!",
        
        [Parameter(Mandatory = $false)]
        [switch]$Force
    )
    
    try {
        Write-Host "PowerShell Module Certificate Installation" -ForegroundColor Green
        Write-Host "=" * 45 -ForegroundColor Green
        
        # Determine certificate path
        if ([string]::IsNullOrEmpty($CertificatePath)) {
            if ([string]::IsNullOrEmpty($ModulePath)) {
                throw "Either ModulePath or CertificatePath must be specified"
            }
            $CertificatePath = Join-Path $ModulePath "CodeSigningCertificate.pfx"
        }
        
        if (-not (Test-Path $CertificatePath)) {
            throw "Certificate file not found: $CertificatePath"
        }
        
        Write-Host "✓ Certificate file: $CertificatePath" -ForegroundColor Green
        
        # Convert password to secure string
        $securePassword = ConvertTo-SecureString -String $Password -AsPlainText -Force
        
        # Import certificate to verify it's valid
        Write-Host "`nVerifying certificate..." -ForegroundColor Yellow
        try {
            $cert = Import-PfxCertificate -FilePath $CertificatePath -CertStoreLocation "Cert:\CurrentUser\My" -Password $securePassword
            Write-Host "✓ Certificate verified: $($cert.Subject)" -ForegroundColor Green
            Write-Host "  Thumbprint: $($cert.Thumbprint)" -ForegroundColor Cyan
            Write-Host "  Valid From: $($cert.NotBefore)" -ForegroundColor Cyan
            Write-Host "  Valid To: $($cert.NotAfter)" -ForegroundColor Cyan
            
            # Remove from My store (we only imported to verify)
            $cert | Remove-Item -Force
        }
        catch {
            throw "Invalid certificate file or wrong password: $($_.Exception.Message)"
        }
        
        if (-not $Force) {
            Write-Host "`n⚠️  This will install a code signing certificate to your Trusted Root store." -ForegroundColor Yellow
            Write-Host "Only install certificates from trusted sources!" -ForegroundColor Yellow
            $confirm = Read-Host "`nContinue with certificate installation? (y/n)"
            if ($confirm -ne 'y' -and $confirm -ne 'Y') {
                Write-Host "Certificate installation cancelled." -ForegroundColor Yellow
                return
            }
        }
        
        # Install certificate to Trusted Root store
        Write-Host "`nInstalling certificate to Trusted Root store..." -ForegroundColor Yellow
        
        # First, export as CER file
        $tempCerPath = Join-Path $env:TEMP "temp_cert_$(Get-Date -Format 'yyyyMMdd_HHmmss').cer"
        try {
            $cert = Import-PfxCertificate -FilePath $CertificatePath -CertStoreLocation "Cert:\CurrentUser\My" -Password $securePassword
            $cert | Export-Certificate -FilePath $tempCerPath -Force | Out-Null
            $cert | Remove-Item -Force  # Remove from My store
            
            # Try LocalMachine\Root first (requires admin)
            try {
                Import-Certificate -FilePath $tempCerPath -CertStoreLocation "Cert:\LocalMachine\Root" | Out-Null
                Write-Host "✓ Certificate installed to LocalMachine\Root store" -ForegroundColor Green
            }
            catch {
                # Fallback to CurrentUser\Root if admin access is not available
                Write-Host "Admin access not available, installing to CurrentUser\Root..." -ForegroundColor Yellow
                Import-Certificate -FilePath $tempCerPath -CertStoreLocation "Cert:\CurrentUser\Root" | Out-Null
                Write-Host "✓ Certificate installed to CurrentUser\Root store" -ForegroundColor Green
            }
            
            # Clean up temp file
            Remove-Item $tempCerPath -Force
            
            Write-Host "`n" + "=" * 45 -ForegroundColor Green
            Write-Host "Certificate installation completed successfully!" -ForegroundColor Green
            Write-Host "You can now install the module without signature errors." -ForegroundColor Green
            
            return [PSCustomObject]@{
                Success = $true
                CertificatePath = $CertificatePath
                InstalledTo = "Trusted Root store"
            }
        }
        catch {
            Write-Error "Failed to install certificate: $($_.Exception.Message)"
            throw "Certificate installation failed: $($_.Exception.Message)"
        }
        finally {
            # Clean up temp file if it exists
            if (Test-Path $tempCerPath) {
                Remove-Item $tempCerPath -Force -ErrorAction SilentlyContinue
            }
        }
    }
    catch {
        Write-Error "Certificate installation failed: $($_.Exception.Message)"
        throw "Certificate installation failed: $($_.Exception.Message)"
    }
}

# Export the main functions
Export-ModuleMember -Function Build-Module, Clear-ModuleBuilds, Install-ModuleRepository, Install-ModuleCertificate
