# Sign-PowerShellFile.ps1
# Signs PowerShell files with code signing certificates

function Sign-PowerShellFile {
    <#
    .SYNOPSIS
        Signs a PowerShell file with a code signing certificate.

    .DESCRIPTION
        This function signs a PowerShell file (.ps1, .psm1, .psd1) with a code signing certificate.
        It creates a backup of the original file, adds a checksum header, and signs the file.
        If signing fails, it automatically restores the original file.

    .PARAMETER FilePath
        Path to the PowerShell file to sign.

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

    .PARAMETER AddChecksumHeader
        Add a checksum header to track the original file state. Defaults to true.

    .PARAMETER Force
        Force signing even if the file is already signed.

    .EXAMPLE
        Sign-PowerShellFile -FilePath "C:\Scripts\MyScript.ps1" -Thumbprint "1234567890ABCDEF"
        
        Signs MyScript.ps1 using the certificate with the specified thumbprint.

    .EXAMPLE
        Sign-PowerShellFile -FilePath "C:\Scripts\MyScript.ps1" -SubjectName "PowerShell Code Signing" -BackupPath "C:\Backups"
        
        Signs MyScript.ps1 using the certificate with the specified subject name and stores backup in C:\Backups.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing the signing results and file information.

    .NOTES
        This function automatically creates backups and restores them if signing fails.
        The checksum header allows verification of the original file state.
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'ByThumbprint')]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$FilePath,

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
        [bool]$AddChecksumHeader = $true,

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    $result = [PSCustomObject]@{
        FilePath = $FilePath
        Success = $false
        OriginalChecksum = $null
        SignedChecksum = $null
        CertificateThumbprint = $null
        CertificateSubject = $null
        BackupPath = $null
        Error = $null
        Timestamp = Get-Date
    }

    try {
        Write-Host "Signing PowerShell file: $FilePath" -ForegroundColor Yellow

        # Validate file extension
        $fileExtension = [System.IO.Path]::GetExtension($FilePath).ToLower()
        if ($fileExtension -notin @('.ps1', '.psm1', '.psd1')) {
            throw "Unsupported file type: $fileExtension. Only .ps1, .psm1, and .psd1 files are supported."
        }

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

        # Check if file is already signed
        if (-not $Force) {
            $content = Get-Content $FilePath -Raw
            if ($content -match '# SIG # Begin signature block' -and $content -match '# SIG # End signature block') {
                Write-Warning "File is already signed. Use -Force to re-sign."
                $result.Error = "File is already signed"
                return $result
            }
        }

        # Calculate original checksum
        $originalChecksum = Get-FileChecksum -FilePath $FilePath
        $result.OriginalChecksum = $originalChecksum

        # Set up backup path
        if (-not $BackupPath) {
            $BackupPath = Join-Path $env:TEMP "PowerShellSigningBackups"
            if (-not (Test-Path $BackupPath)) {
                New-Item -Path $BackupPath -ItemType Directory -Force | Out-Null
            }
        }

        # Create backup
        $backupFileName = "$([System.IO.Path]::GetFileNameWithoutExtension($FilePath))_backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')$fileExtension"
        $backupFilePath = Join-Path $BackupPath $backupFileName
        Copy-Item $FilePath $backupFilePath -Force
        $result.BackupPath = $backupFilePath

        Write-Host "  ✓ Backup created: $backupFilePath" -ForegroundColor Green

        # Read original content
        $originalContent = Get-Content $FilePath -Raw -Encoding UTF8

        # Add checksum header if requested
        if ($AddChecksumHeader) {
            $checksumHeader = @"
# ORIGINAL_CHECKSUM: $originalChecksum
# ORIGINAL_TIMESTAMP: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
"@
            $originalContent = $checksumHeader + "`n`n" + $originalContent
        }

        # Write the content with checksum header to the file
        if ($AddChecksumHeader) {
            Set-Content -Path $FilePath -Value $originalContent -Encoding UTF8
        }

        # Sign the content
        if ($PSCmdlet.ShouldProcess($FilePath, "Sign with certificate $($Certificate.Subject)")) {
            # Try with timestamp server first, then without if it fails
            try {
                $signedContent = Set-AuthenticodeSignature -FilePath $FilePath -Certificate $Certificate -TimestampServer "http://timestamp.digicert.com" -ErrorAction Stop
            }
            catch {
                Write-Warning "Timestamp server failed, signing without timestamp: $($_.Exception.Message)"
                $signedContent = Set-AuthenticodeSignature -FilePath $FilePath -Certificate $Certificate -ErrorAction Stop
            }

            # For self-signed certificates, UnknownError is acceptable
            if ($signedContent.Status -notin @('Valid', 'UnknownError')) {
                throw "Signing failed with status: $($signedContent.Status)"
            }

            # Update the file with checksum header if added
            if ($AddChecksumHeader) {
                Set-Content -Path $FilePath -Value $originalContent -Encoding UTF8 -NoNewline
                # Re-sign after adding header
                Set-AuthenticodeSignature -FilePath $FilePath -Certificate $Certificate -TimestampServer "http://timestamp.digicert.com" -ErrorAction Stop | Out-Null
            }

            # Calculate signed checksum
            $signedChecksum = Get-FileChecksum -FilePath $FilePath
            $result.SignedChecksum = $signedChecksum
            $result.CertificateThumbprint = $Certificate.Thumbprint
            $result.CertificateSubject = $Certificate.Subject
            $result.Success = $true

            Write-Host "  ✓ File signed successfully" -ForegroundColor Green
            Write-Host "    Certificate: $($Certificate.Subject)" -ForegroundColor White
            Write-Host "    Thumbprint: $($Certificate.Thumbprint)" -ForegroundColor White
            Write-Host "    Original checksum: $originalChecksum" -ForegroundColor White
            Write-Host "    Signed checksum: $signedChecksum" -ForegroundColor White
        }

        return $result
    }
    catch {
        Write-Host "  ✗ Signing failed: $($_.Exception.Message)" -ForegroundColor Red

        # Restore from backup if it exists
        if ($result.BackupPath -and (Test-Path $result.BackupPath)) {
            try {
                Copy-Item $result.BackupPath $FilePath -Force
                Write-Host "  ✓ Original file restored from backup" -ForegroundColor Green
            }
            catch {
                Write-Warning "Failed to restore from backup: $($_.Exception.Message)"
            }
        }

        $result.Error = $_.Exception.Message
        return $result
    }
}
