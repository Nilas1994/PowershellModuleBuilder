# Remove-ChecksumHeader.ps1
# Removes checksum headers from files

function Remove-ChecksumHeader {
    <#
    .SYNOPSIS
        Removes checksum headers from files.

    .DESCRIPTION
        This function removes checksum headers that were added to files for integrity tracking.
        It restores the file to its original state before the header was added.

    .PARAMETER FilePath
        Path to the file to remove the checksum header from.

    .PARAMETER VerifyChecksum
        Verify that the current file checksum matches the header before removing. Defaults to true.

    .PARAMETER BackupPath
        Optional path to store backup files. If not specified, uses a temporary directory.

    .PARAMETER Force
        Force header removal even if checksum verification fails.

    .EXAMPLE
        Remove-ChecksumHeader -FilePath "C:\Scripts\MyScript.ps1"
        
        Removes the checksum header from MyScript.ps1 after verifying integrity.

    .EXAMPLE
        Remove-ChecksumHeader -FilePath "C:\Scripts\MyScript.ps1" -Force
        
        Removes the checksum header from MyScript.ps1 without checksum verification.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing the header removal results and file information.

    .NOTES
        This function is used internally by the signing system to restore files to their original state.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$FilePath,

        [Parameter(Mandatory = $false)]
        [bool]$VerifyChecksum = $true,

        [Parameter(Mandatory = $false)]
        [string]$BackupPath,

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    $result = [PSCustomObject]@{
        FilePath = $FilePath
        Success = $false
        HeaderRemoved = $false
        ChecksumVerified = $false
        OriginalChecksum = $null
        CurrentChecksum = $null
        BackupPath = $null
        Error = $null
        Timestamp = Get-Date
    }

    try {
        Write-Host "Removing checksum header from: $FilePath" -ForegroundColor Yellow

        # Read current content
        $currentContent = Get-Content $FilePath -Raw -Encoding UTF8

        # Check if file has a checksum header
        if ($currentContent -notmatch '# ORIGINAL_CHECKSUM:') {
            Write-Warning "File does not have a checksum header. Nothing to remove."
            $result.Success = $true
            $result.HeaderRemoved = $false
            return $result
        }

        # Extract checksum and algorithm from header
        $originalChecksum = $null
        $algorithm = 'SHA256'
        
        if ($currentContent -match '# ORIGINAL_CHECKSUM: ([A-F0-9]+)') {
            $originalChecksum = $matches[1]
        }
        
        if ($currentContent -match '# ORIGINAL_ALGORITHM: ([A-Z0-9]+)') {
            $algorithm = $matches[1]
        }

        $result.OriginalChecksum = $originalChecksum

        # Verify checksum if requested
        if ($VerifyChecksum -and $originalChecksum) {
            $currentChecksum = Get-FileChecksum -FilePath $FilePath -Algorithm $algorithm
            $result.CurrentChecksum = $currentChecksum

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

        # Create backup if requested
        if ($BackupPath) {
            $backupFilePath = New-SigningBackup -FilePath $FilePath -BackupDirectory $BackupPath
            $result.BackupPath = $backupFilePath
            Write-Host "  ✓ Backup created: $backupFilePath" -ForegroundColor Green
        }

        # Remove checksum header
        $headerPattern = '(?s)# ORIGINAL_CHECKSUM: [A-F0-9]+\r?\n# ORIGINAL_TIMESTAMP: [^\r\n]+\r?\n# ORIGINAL_ALGORITHM: [A-Z0-9]+\r?\n\r?\n'
        $contentWithoutHeader = $currentContent -replace $headerPattern, ''

        # Clean up any extra whitespace
        $contentWithoutHeader = $contentWithoutHeader.TrimStart()

        # Write the modified content
        if ($PSCmdlet.ShouldProcess($FilePath, "Remove checksum header")) {
            Set-Content -Path $FilePath -Value $contentWithoutHeader -Encoding UTF8 -NoNewline
            $result.HeaderRemoved = $true
            $result.Success = $true

            Write-Host "  ✓ Checksum header removed successfully" -ForegroundColor Green
            Write-Host "    Original checksum: $originalChecksum" -ForegroundColor White
            Write-Host "    Current checksum: $($result.CurrentChecksum)" -ForegroundColor White
            Write-Host "    Checksum verified: $($result.ChecksumVerified)" -ForegroundColor White
        }

        return $result
    }
    catch {
        Write-Host "  ✗ Failed to remove checksum header: $($_.Exception.Message)" -ForegroundColor Red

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
