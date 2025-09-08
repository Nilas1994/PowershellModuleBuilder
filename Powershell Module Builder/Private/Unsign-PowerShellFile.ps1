# Unsign-PowerShellFile.ps1
# Removes digital signatures from PowerShell files and restores original content

function Unsign-PowerShellFile {
    <#
    .SYNOPSIS
        Removes digital signatures from PowerShell files and restores original content.

    .DESCRIPTION
        This function removes digital signatures from PowerShell files and restores them
        to their original state. It removes both the signature blocks and any checksum
        headers that were added during the signing process.

    .PARAMETER FilePath
        Path to the PowerShell file to unsign.

    .PARAMETER BackupPath
        Optional path to store backup files. If not specified, uses a temporary directory.

    .PARAMETER RemoveChecksumHeader
        Remove checksum headers that were added during signing. Defaults to true.

    .PARAMETER VerifyChecksum
        Verify that the original checksum matches before unsigning. Defaults to true.

    .PARAMETER Force
        Force unsigning even if checksum verification fails.

    .EXAMPLE
        Unsign-PowerShellFile -FilePath "C:\Scripts\MyScript.ps1"
        
        Removes the signature from MyScript.ps1 and restores it to original state.

    .EXAMPLE
        Unsign-PowerShellFile -FilePath "C:\Scripts\MyScript.ps1" -BackupPath "C:\Backups" -Force
        
        Removes the signature from MyScript.ps1, stores backup in C:\Backups, and forces unsigning even if checksum verification fails.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing the unsigning results and file information.

    .NOTES
        This function automatically creates backups before unsigning and restores them if unsigning fails.
        The checksum verification ensures the file hasn't been modified since signing.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$FilePath,

        [Parameter(Mandatory = $false)]
        [string]$BackupPath,

        [Parameter(Mandatory = $false)]
        [bool]$RemoveChecksumHeader = $true,

        [Parameter(Mandatory = $false)]
        [bool]$VerifyChecksum = $true,

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    $result = [PSCustomObject]@{
        FilePath = $FilePath
        Success = $false
        OriginalChecksum = $null
        UnsignedChecksum = $null
        ChecksumVerified = $false
        BackupPath = $null
        Error = $null
        Timestamp = Get-Date
    }

    try {
        Write-Host "Unsigning PowerShell file: $FilePath" -ForegroundColor Yellow

        # Validate file extension
        $fileExtension = [System.IO.Path]::GetExtension($FilePath).ToLower()
        if ($fileExtension -notin @('.ps1', '.psm1', '.psd1')) {
            throw "Unsupported file type: $fileExtension. Only .ps1, .psm1, and .psd1 files are supported."
        }

        # Read current content
        $currentContent = Get-Content $FilePath -Raw -Encoding UTF8

        # Check if file is signed
        if ($currentContent -notmatch '# SIG # Begin signature block' -or $currentContent -notmatch '# SIG # End signature block') {
            Write-Warning "File does not appear to be signed."
            $result.Success = $true
            $result.Error = "File is not signed"
            return $result
        }

        # Extract checksum header if present
        $originalChecksum = $null
        if ($RemoveChecksumHeader -and $currentContent -match '# ORIGINAL_CHECKSUM: ([A-F0-9]+)') {
            $originalChecksum = $matches[1]
            $result.OriginalChecksum = $originalChecksum
        }

        # Set up backup path
        if (-not $BackupPath) {
            $BackupPath = Join-Path $env:TEMP "PowerShellSigningBackups"
            if (-not (Test-Path $BackupPath)) {
                New-Item -Path $BackupPath -ItemType Directory -Force | Out-Null
            }
        }

        # Create backup
        $backupFileName = "$([System.IO.Path]::GetFileNameWithoutExtension($FilePath))_unsigned_backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')$fileExtension"
        $backupFilePath = Join-Path $BackupPath $backupFileName
        Copy-Item $FilePath $backupFilePath -Force
        $result.BackupPath = $backupFilePath

        Write-Host "  ✓ Backup created: $backupFilePath" -ForegroundColor Green

        # Remove signature blocks
        $unsignedContent = $currentContent
        $unsignedContent = $unsignedContent -replace '(?s)# SIG # Begin signature block.*?# SIG # End signature block', ''

        # Remove checksum header if present and requested
        if ($RemoveChecksumHeader) {
            $unsignedContent = $unsignedContent -replace '(?s)# ORIGINAL_CHECKSUM: [A-F0-9]+\r?\n# ORIGINAL_TIMESTAMP: [^\r\n]+\r?\n\r?\n', ''
        }

        # Clean up any extra whitespace
        $unsignedContent = $unsignedContent.TrimEnd()

        # Verify checksum if requested and available
        if ($VerifyChecksum -and $originalChecksum) {
            $currentChecksum = Get-FileChecksum -FilePath $FilePath
            if ($currentChecksum -ne $originalChecksum) {
                if (-not $Force) {
                    throw "Checksum verification failed. Current: $currentChecksum, Expected: $originalChecksum. Use -Force to override."
                } else {
                    Write-Warning "Checksum verification failed but continuing due to -Force: Current: $currentChecksum, Expected: $originalChecksum"
                }
            } else {
                $result.ChecksumVerified = $true
                Write-Host "  ✓ Checksum verification passed" -ForegroundColor Green
            }
        }

        # Write unsigned content
        if ($PSCmdlet.ShouldProcess($FilePath, "Remove digital signature and restore original content")) {
            Set-Content -Path $FilePath -Value $unsignedContent -Encoding UTF8 -NoNewline

            # Calculate unsigned checksum
            $unsignedChecksum = Get-FileChecksum -FilePath $FilePath
            $result.UnsignedChecksum = $unsignedChecksum
            $result.Success = $true

            Write-Host "  ✓ File unsigned successfully" -ForegroundColor Green
            Write-Host "    Original checksum: $originalChecksum" -ForegroundColor White
            Write-Host "    Unsigned checksum: $unsignedChecksum" -ForegroundColor White
            Write-Host "    Checksum verified: $($result.ChecksumVerified)" -ForegroundColor White
        }

        return $result
    }
    catch {
        Write-Host "  ✗ Unsigning failed: $($_.Exception.Message)" -ForegroundColor Red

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
