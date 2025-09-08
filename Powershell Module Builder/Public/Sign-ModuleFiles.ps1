# Sign-ModuleFiles.ps1
# Signs all PowerShell files in a module

function Sign-ModuleFiles {
    <#
    .SYNOPSIS
        Signs all PowerShell files in a module with code signing certificates.

    .DESCRIPTION
        This function signs all PowerShell files (.ps1, .psm1, .psd1) in a module directory
        with a code signing certificate. It creates backups, adds checksum headers, and
        handles errors gracefully with automatic restoration.

    .PARAMETER ModulePath
        Path to the module directory to sign.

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

    .PARAMETER AddChecksumHeaders
        Add checksum headers to track original file state. Defaults to true.

    .PARAMETER Recurse
        Sign files in subdirectories recursively. Defaults to true.

    .PARAMETER Force
        Force signing even if files are already signed.

    .PARAMETER CleanupBackups
        Clean up backup files after successful signing. Defaults to false.

    .EXAMPLE
        Sign-ModuleFiles -ModulePath "C:\MyModule" -Thumbprint "1234567890ABCDEF"
        
        Signs all PowerShell files in MyModule using the specified certificate.

    .EXAMPLE
        Sign-ModuleFiles -ModulePath "C:\MyModule" -SubjectName "PowerShell Code Signing" -BackupPath "C:\Backups" -CleanupBackups
        
        Signs all PowerShell files in MyModule and cleans up backup files after successful signing.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing the signing results and statistics.

    .NOTES
        This function is designed to be integrated with the module builder workflow.
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'ByThumbprint')]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Container})]
        [string]$ModulePath,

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
        [bool]$AddChecksumHeaders = $true,

        [Parameter(Mandatory = $false)]
        [bool]$Recurse = $true,

        [Parameter(Mandatory = $false)]
        [switch]$Force,

        [Parameter(Mandatory = $false)]
        [switch]$CleanupBackups
    )

    $result = [PSCustomObject]@{
        ModulePath = $ModulePath
        Success = $false
        FilesProcessed = 0
        FilesSigned = 0
        FilesSkipped = 0
        FilesFailed = 0
        CertificateThumbprint = $null
        CertificateSubject = $null
        BackupPath = $null
        Errors = @()
        Warnings = @()
        ProcessedFiles = @()
        StartTime = Get-Date
        EndTime = $null
    }

    try {
        Write-Host "Signing module files in: $ModulePath" -ForegroundColor Green

        # Get certificate if not provided directly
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
        Write-Host "  Thumbprint: $($Certificate.Thumbprint)" -ForegroundColor Cyan

        # Set up backup path
        if (-not $BackupPath) {
            $BackupPath = Join-Path $env:TEMP "PowerShellSigningBackups"
        }
        $result.BackupPath = $BackupPath

        # Find PowerShell files
        $fileFilter = "*.ps1", "*.psm1", "*.psd1"
        $files = Get-ChildItem -Path $ModulePath -Include $fileFilter -Recurse:$Recurse -File

        if ($files.Count -eq 0) {
            Write-Warning "No PowerShell files found in module directory."
            $result.Success = $true
            return $result
        }

        Write-Host "  Found $($files.Count) PowerShell files to process" -ForegroundColor Yellow

        # Process each file
        foreach ($file in $files) {
            $result.FilesProcessed++
            $fileResult = [PSCustomObject]@{
                FilePath = $file.FullName
                RelativePath = $file.FullName.Replace($ModulePath, '').TrimStart('\')
                Success = $false
                Skipped = $false
                Error = $null
                BackupPath = $null
            }

            try {
                Write-Host "    Processing: $($fileResult.RelativePath)" -ForegroundColor White

                # Check if file is already signed
                if (-not $Force) {
                    $content = Get-Content $file.FullName -Raw -ErrorAction SilentlyContinue
                    if ($content -and $content -match '# SIG # Begin signature block' -and $content -match '# SIG # End signature block') {
                        Write-Host "      ⚠ Already signed, skipping" -ForegroundColor Yellow
                        $fileResult.Skipped = $true
                        $result.FilesSkipped++
                        $result.Warnings += "File already signed: $($fileResult.RelativePath)"
                        $result.ProcessedFiles += $fileResult
                        continue
                    }
                }

                # Sign the file
                $signParams = @{
                    FilePath = $file.FullName
                    Certificate = $Certificate
                    BackupPath = $BackupPath
                    AddChecksumHeader = $AddChecksumHeaders
                    Force = $Force
                }

                $signResult = Sign-PowerShellFile @signParams

                if ($signResult.Success) {
                    $fileResult.Success = $true
                    $fileResult.BackupPath = $signResult.BackupPath
                    $result.FilesSigned++
                    Write-Host "      ✓ Signed successfully" -ForegroundColor Green
                } else {
                    $fileResult.Error = $signResult.Error
                    $result.FilesFailed++
                    $result.Errors += "Failed to sign $($fileResult.RelativePath): $($signResult.Error)"
                    Write-Host "      ✗ Signing failed: $($signResult.Error)" -ForegroundColor Red
                }

                $result.ProcessedFiles += $fileResult
            }
            catch {
                $fileResult.Error = $_.Exception.Message
                $result.FilesFailed++
                $result.Errors += "Error processing $($fileResult.RelativePath): $($_.Exception.Message)"
                Write-Host "      ✗ Error: $($_.Exception.Message)" -ForegroundColor Red
                $result.ProcessedFiles += $fileResult
            }
        }

        # Determine overall success
        $result.Success = ($result.FilesFailed -eq 0)
        $result.EndTime = Get-Date

        # Clean up backups if requested and successful
        if ($CleanupBackups -and $result.Success) {
            Write-Host "  Cleaning up backup files..." -ForegroundColor Yellow
            $cleanupResult = Clear-SigningBackups -BackupDirectory $BackupPath
            if ($cleanupResult.FilesDeleted -gt 0) {
                Write-Host "    ✓ Cleaned up $($cleanupResult.FilesDeleted) backup files" -ForegroundColor Green
            }
        }

        # Summary
        Write-Host "`n" + "="*60 -ForegroundColor Green
        if ($result.Success) {
            Write-Host "✓ Module signing completed successfully!" -ForegroundColor Green
        } else {
            Write-Host "✗ Module signing completed with errors" -ForegroundColor Red
        }
        Write-Host "Files processed: $($result.FilesProcessed)" -ForegroundColor Cyan
        Write-Host "Files signed: $($result.FilesSigned)" -ForegroundColor Green
        Write-Host "Files skipped: $($result.FilesSkipped)" -ForegroundColor Yellow
        Write-Host "Files failed: $($result.FilesFailed)" -ForegroundColor Red
        Write-Host "Duration: $($(Get-Date) - $result.StartTime).TotalSeconds seconds" -ForegroundColor Cyan
        Write-Host "="*60 -ForegroundColor Green

        return $result
    }
    catch {
        Write-Error "Critical error in module signing: $($_.Exception.Message)"
        $result.Success = $false
        $result.Errors += "Critical error: $($_.Exception.Message)"
        $result.EndTime = Get-Date
        return $result
    }
}
