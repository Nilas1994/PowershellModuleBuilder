# Add-ChecksumHeader.ps1
# Adds checksum headers to files for integrity tracking

function Add-ChecksumHeader {
    <#
    .SYNOPSIS
        Adds a checksum header to a file for integrity tracking.

    .DESCRIPTION
        This function adds a checksum header to the beginning of a file to track its
        original state. This is useful for verifying file integrity before and after
        operations like signing/unsigning.

    .PARAMETER FilePath
        Path to the file to add the checksum header to.

    .PARAMETER Algorithm
        The hash algorithm to use for the checksum. Defaults to SHA256.

    .PARAMETER IncludeTimestamp
        Include a timestamp in the header. Defaults to true.

    .PARAMETER BackupPath
        Optional path to store backup files. If not specified, uses a temporary directory.

    .EXAMPLE
        Add-ChecksumHeader -FilePath "C:\Scripts\MyScript.ps1"
        
        Adds a SHA256 checksum header to MyScript.ps1.

    .EXAMPLE
        Add-ChecksumHeader -FilePath "C:\Scripts\MyScript.ps1" -Algorithm SHA1 -IncludeTimestamp $false
        
        Adds a SHA1 checksum header without timestamp to MyScript.ps1.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing the header addition results and file information.

    .NOTES
        This function is used internally by the signing system to track file integrity.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$FilePath,

        [Parameter(Mandatory = $false)]
        [ValidateSet('MD5', 'SHA1', 'SHA256', 'SHA384', 'SHA512')]
        [string]$Algorithm = 'SHA256',

        [Parameter(Mandatory = $false)]
        [bool]$IncludeTimestamp = $true,

        [Parameter(Mandatory = $false)]
        [string]$BackupPath
    )

    $result = [PSCustomObject]@{
        FilePath = $FilePath
        Success = $false
        OriginalChecksum = $null
        HeaderAdded = $false
        BackupPath = $null
        Error = $null
        Timestamp = Get-Date
    }

    try {
        Write-Host "Adding checksum header to: $FilePath" -ForegroundColor Yellow

        # Check if file already has a checksum header
        $currentContent = Get-Content $FilePath -Raw -Encoding UTF8
        if ($currentContent -match '# ORIGINAL_CHECKSUM:') {
            Write-Warning "File already has a checksum header. Skipping."
            $result.Success = $true
            $result.HeaderAdded = $false
            return $result
        }

        # Calculate original checksum
        $originalChecksum = Get-FileChecksum -FilePath $FilePath -Algorithm $Algorithm
        $result.OriginalChecksum = $originalChecksum

        # Create backup if requested
        if ($BackupPath) {
            $backupFilePath = New-SigningBackup -FilePath $FilePath -BackupDirectory $BackupPath
            $result.BackupPath = $backupFilePath
            Write-Host "  ✓ Backup created: $backupFilePath" -ForegroundColor Green
        }

        # Create checksum header
        $headerLines = @("# ORIGINAL_CHECKSUM: $originalChecksum")
        if ($IncludeTimestamp) {
            $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
            $headerLines += "# ORIGINAL_TIMESTAMP: $timestamp"
        }
        $headerLines += "# ORIGINAL_ALGORITHM: $Algorithm"
        $headerLines += ""

        $header = $headerLines -join "`n"

        # Add header to content
        $newContent = $header + "`n" + $currentContent

        # Write the modified content
        if ($PSCmdlet.ShouldProcess($FilePath, "Add checksum header")) {
            Set-Content -Path $FilePath -Value $newContent -Encoding UTF8 -NoNewline
            $result.HeaderAdded = $true
            $result.Success = $true

            Write-Host "  ✓ Checksum header added successfully" -ForegroundColor Green
            Write-Host "    Algorithm: $Algorithm" -ForegroundColor White
            Write-Host "    Checksum: $originalChecksum" -ForegroundColor White
            Write-Host "    Timestamp included: $IncludeTimestamp" -ForegroundColor White
        }

        return $result
    }
    catch {
        Write-Host "  ✗ Failed to add checksum header: $($_.Exception.Message)" -ForegroundColor Red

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
