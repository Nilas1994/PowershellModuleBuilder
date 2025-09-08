# Publish-ModuleWithSigning.ps1
# Publishes a module with integrated code signing

function Publish-ModuleWithSigning {
    <#
    .SYNOPSIS
        Publishes a PowerShell module with integrated code signing.

    .DESCRIPTION
        This function extends the standard module publishing workflow to include code signing.
        It can sign files before publishing, unsign them after publishing, or maintain signed
        files throughout the process. It includes comprehensive backup and error handling.

    .PARAMETER ModulePath
        The path to the module directory to publish.

    .PARAMETER ModuleName
        The name of the module. If not specified, uses the directory name.

    .PARAMETER Author
        The author of the module.

    .PARAMETER Description
        Description of the module.

    .PARAMETER Version
        Version of the module. Defaults to "1.0.0".

    .PARAMETER CompanyName
        Company name for the module.

    .PARAMETER Copyright
        Copyright information.

    .PARAMETER Tags
        Tags for the module.

    .PARAMETER ProjectUri
        Project URI for the module.

    .PARAMETER LicenseUri
        License URI for the module.

    .PARAMETER IconUri
        Icon URI for the module.

    .PARAMETER ReleaseNotes
        Release notes for the module.

    .PARAMETER RepositoryName
        The name of the local repository. If not specified, uses "LocalRepo".

    .PARAMETER RepositoryPath
        The path to the local repository. If not specified, creates a default local repository.

    .PARAMETER Force
        Force operations even if files already exist.

    .PARAMETER CreateManifest
        Create or update the module manifest before publishing.

    .PARAMETER SignFiles
        Sign the module files before publishing.

    .PARAMETER UnsignAfterPublish
        Unsign the module files after publishing to restore original state.

    .PARAMETER Certificate
        The code signing certificate to use for signing.

    .PARAMETER Thumbprint
        The thumbprint of the certificate to use for signing.

    .PARAMETER SubjectName
        The subject name of the certificate to use for signing.

    .PARAMETER StoreLocation
        The certificate store location to search for the certificate. Defaults to CurrentUser.

    .PARAMETER StoreName
        The certificate store name to search for the certificate. Defaults to My.

    .PARAMETER BackupPath
        Optional path to store backup files. If not specified, uses a temporary directory.

    .PARAMETER CleanupBackups
        Clean up backup files after successful operations. Defaults to false.

    .EXAMPLE
        Publish-ModuleWithSigning -ModulePath "C:\MyModule" -Author "John Doe" -Description "My module" -SignFiles -Thumbprint "1234567890ABCDEF"
        
        Publishes MyModule with code signing using the specified certificate.

    .EXAMPLE
        Publish-ModuleWithSigning -ModulePath "C:\MyModule" -Author "John Doe" -SignFiles -UnsignAfterPublish -SubjectName "PowerShell Code Signing" -CleanupBackups
        
        Publishes MyModule, signs files before publishing, unsigns them after, and cleans up backups.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing the complete publishing and signing results.

    .NOTES
        This function integrates code signing seamlessly into the module publishing workflow.
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'ByThumbprint')]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Container})]
        [string]$ModulePath,

        [Parameter(Mandatory = $false)]
        [string]$ModuleName,

        [Parameter(Mandatory = $false)]
        [string]$Author = "Unknown",

        [Parameter(Mandatory = $false)]
        [string]$Description = "PowerShell Module",

        [Parameter(Mandatory = $false)]
        [string]$Version = "1.0.0",

        [Parameter(Mandatory = $false)]
        [string]$CompanyName = "Unknown",

        [Parameter(Mandatory = $false)]
        [string]$Copyright,

        [Parameter(Mandatory = $false)]
        [string[]]$Tags = @(),

        [Parameter(Mandatory = $false)]
        [string]$ProjectUri,

        [Parameter(Mandatory = $false)]
        [string]$LicenseUri,

        [Parameter(Mandatory = $false)]
        [string]$IconUri,

        [Parameter(Mandatory = $false)]
        [string]$ReleaseNotes,

        [Parameter(Mandatory = $false)]
        [string]$RepositoryName = "LocalRepo",

        [Parameter(Mandatory = $false)]
        [string]$RepositoryPath,

        [Parameter(Mandatory = $false)]
        [switch]$Force,

        [Parameter(Mandatory = $false)]
        [switch]$CreateManifest,

        [Parameter(Mandatory = $false)]
        [switch]$SignFiles,

        [Parameter(Mandatory = $false)]
        [switch]$UnsignAfterPublish,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByCertificate')]
        [System.Security.Cryptography.X509Certificates.X509Certificate2]$Certificate,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByThumbprint')]
        [string]$Thumbprint,

        [Parameter(Mandatory = $true, ParameterSetName = 'BySubject')]
        [string]$SubjectName,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByThumbprint')]
        [Parameter(Mandatory = $false, ParameterSetName = 'BySubject')]
        [System.Security.Cryptography.X509Certificates.StoreLocation]$StoreLocation = [System.Security.Cryptography.X509Certificates.StoreLocation]::CurrentUser,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByThumbprint')]
        [Parameter(Mandatory = $false, ParameterSetName = 'BySubject')]
        [string]$StoreName = "My",

        [Parameter(Mandatory = $false)]
        [string]$BackupPath,

        [Parameter(Mandatory = $false)]
        [switch]$CleanupBackups
    )

    $result = [PSCustomObject]@{
        ModulePath = $ModulePath
        ModuleName = $ModuleName
        Success = $false
        PublishingResult = $null
        SigningResult = $null
        UnsigningResult = $null
        CertificateThumbprint = $null
        CertificateSubject = $null
        BackupPath = $null
        Errors = @()
        Warnings = @()
        StartTime = Get-Date
        EndTime = $null
    }

    try {
        Write-Host "Starting module publishing with signing workflow..." -ForegroundColor Green
        Write-Host "Module Path: $ModulePath" -ForegroundColor Cyan

        # Determine module name
        if (-not $ModuleName) {
            $ModuleName = Split-Path $ModulePath -Leaf
        }
        $result.ModuleName = $ModuleName

        # Set up backup path
        if (-not $BackupPath) {
            $BackupPath = Join-Path $env:TEMP "PowerShellSigningBackups"
        }
        $result.BackupPath = $BackupPath

        # Get certificate if signing is requested
        if ($SignFiles) {
            if ($PSCmdlet.ParameterSetName -ne 'ByCertificate') {
                $store = [System.Security.Cryptography.X509Certificates.X509Store]::new($StoreName, $StoreLocation)
                $store.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::ReadOnly)

                if ($PSCmdlet.ParameterSetName -eq 'ByThumbprint') {
                    $Certificate = $store.Certificates | Where-Object { $_.Thumbprint -eq $Thumbprint } | Select-Object -First 1
                } else {
                    $Certificate = $store.Certificates | Where-Object { $_.Subject -eq $SubjectName } | Select-Object -First 1
                }

                $store.Close()

                if (-not $Certificate) {
                    $searchTerm = if ($PSCmdlet.ParameterSetName -eq 'ByThumbprint') { $Thumbprint } else { $SubjectName }
                    throw "Certificate not found in $StoreLocation\$StoreName store: $searchTerm"
                }
            }

            $result.CertificateThumbprint = $Certificate.Thumbprint
            $result.CertificateSubject = $Certificate.Subject

            Write-Host "  Using certificate: $($Certificate.Subject)" -ForegroundColor Cyan
        }

        # Step 1: Sign files if requested
        if ($SignFiles) {
            Write-Host "`nStep 1: Signing module files..." -ForegroundColor Yellow
            try {
                $signParams = @{
                    ModulePath = $ModulePath
                    Certificate = $Certificate
                    BackupPath = $BackupPath
                    AddChecksumHeaders = $true
                    Recurse = $true
                    Force = $Force
                }

                $result.SigningResult = Sign-ModuleFiles @signParams

                if (-not $result.SigningResult.Success) {
                    throw "File signing failed. See signing results for details."
                }

                Write-Host "  ✓ Module files signed successfully" -ForegroundColor Green
            }
            catch {
                $errorMsg = "Failed to sign module files: $($_.Exception.Message)"
                Write-Host "  ✗ $errorMsg" -ForegroundColor Red
                $result.Errors += $errorMsg
                return $result
            }
        }

        # Step 2: Publish module
        Write-Host "`nStep 2: Publishing module..." -ForegroundColor Yellow
        try {
            $publishParams = @{
                ModulePath = $ModulePath
                ModuleName = $ModuleName
                Author = $Author
                Description = $Description
                Version = $Version
                CompanyName = $CompanyName
                Copyright = $Copyright
                Tags = $Tags
                ProjectUri = $ProjectUri
                LicenseUri = $LicenseUri
                IconUri = $IconUri
                ReleaseNotes = $ReleaseNotes
                RepositoryName = $RepositoryName
                RepositoryPath = $RepositoryPath
                Force = $Force
                CreateManifest = $CreateManifest
            }

            $result.PublishingResult = Publish-ModuleToLocalRepo @publishParams

            if (-not $result.PublishingResult.Success) {
                throw "Module publishing failed. See publishing results for details."
            }

            Write-Host "  ✓ Module published successfully" -ForegroundColor Green
        }
        catch {
            $errorMsg = "Failed to publish module: $($_.Exception.Message)"
            Write-Host "  ✗ $errorMsg" -ForegroundColor Red
            $result.Errors += $errorMsg

            # If we signed files and publishing failed, we might want to unsign them
            if ($SignFiles -and -not $UnsignAfterPublish) {
                Write-Host "  ⚠ Publishing failed. Consider unsigning files to restore original state." -ForegroundColor Yellow
            }

            return $result
        }

        # Step 3: Unsign files if requested
        if ($UnsignAfterPublish) {
            Write-Host "`nStep 3: Unsigning module files..." -ForegroundColor Yellow
            try {
                $unsignParams = @{
                    ModulePath = $ModulePath
                    BackupPath = $BackupPath
                    RemoveChecksumHeaders = $true
                    VerifyChecksums = $true
                    Recurse = $true
                    Force = $Force
                }

                $result.UnsigningResult = Unsign-ModuleFiles @unsignParams

                if (-not $result.UnsigningResult.Success) {
                    $result.Warnings += "File unsigning completed with errors. See unsigning results for details."
                    Write-Host "  ⚠ Module files unsigning completed with errors" -ForegroundColor Yellow
                } else {
                    Write-Host "  ✓ Module files unsigned successfully" -ForegroundColor Green
                }
            }
            catch {
                $errorMsg = "Failed to unsign module files: $($_.Exception.Message)"
                Write-Host "  ✗ $errorMsg" -ForegroundColor Red
                $result.Warnings += $errorMsg
            }
        }

        # Step 4: Clean up backups if requested
        if ($CleanupBackups) {
            Write-Host "`nStep 4: Cleaning up backup files..." -ForegroundColor Yellow
            try {
                $cleanupResult = Clear-SigningBackups -BackupDirectory $BackupPath
                if ($cleanupResult.FilesDeleted -gt 0) {
                    Write-Host "  ✓ Cleaned up $($cleanupResult.FilesDeleted) backup files" -ForegroundColor Green
                } else {
                    Write-Host "  ✓ No backup files to clean up" -ForegroundColor Green
                }
            }
            catch {
                $errorMsg = "Failed to clean up backup files: $($_.Exception.Message)"
                Write-Host "  ⚠ $errorMsg" -ForegroundColor Yellow
                $result.Warnings += $errorMsg
            }
        }

        # Final result
        $result.Success = ($result.Errors.Count -eq 0)
        $result.EndTime = Get-Date

        # Summary
        Write-Host "`n" + "="*60 -ForegroundColor Green
        if ($result.Success) {
            Write-Host "✓ Module publishing with signing completed successfully!" -ForegroundColor Green
        } else {
            Write-Host "✗ Module publishing with signing completed with errors" -ForegroundColor Red
        }
        Write-Host "Module: $($result.ModuleName)" -ForegroundColor Cyan
        Write-Host "Duration: $($(Get-Date) - $result.StartTime).TotalSeconds seconds" -ForegroundColor Cyan
        if ($result.SigningResult) {
            Write-Host "Files signed: $($result.SigningResult.FilesSigned)" -ForegroundColor Green
        }
        if ($result.UnsigningResult) {
            Write-Host "Files unsigned: $($result.UnsigningResult.FilesUnsigned)" -ForegroundColor Green
        }
        if ($result.Errors.Count -gt 0) {
            Write-Host "Errors: $($result.Errors.Count)" -ForegroundColor Red
        }
        if ($result.Warnings.Count -gt 0) {
            Write-Host "Warnings: $($result.Warnings.Count)" -ForegroundColor Yellow
        }
        Write-Host "="*60 -ForegroundColor Green

        return $result
    }
    catch {
        Write-Error "Critical error in module publishing with signing: $($_.Exception.Message)"
        $result.Success = $false
        $result.Errors += "Critical error: $($_.Exception.Message)"
        $result.EndTime = Get-Date
        return $result
    }
}
