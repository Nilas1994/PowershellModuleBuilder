# Restore-SigningBackup.ps1
# Restores files from signing backups

function Restore-SigningBackup {
    <#
    .SYNOPSIS
        Restores a file from a signing backup.

    .DESCRIPTION
        This function restores a file from a backup created during signing operations.
        It's used to recover the original file if signing fails.

    .PARAMETER FilePath
        Path to the file to restore.

    .PARAMETER BackupPath
        Path to the backup file to restore from.

    .PARAMETER Force
        Force restoration even if the target file is newer than the backup.

    .EXAMPLE
        Restore-SigningBackup -FilePath "C:\Scripts\MyScript.ps1" -BackupPath "C:\Backups\MyScript_backup_20231201_120000.ps1"
        
        Restores MyScript.ps1 from the specified backup file.

    .OUTPUTS
        System.Boolean
        True if restoration was successful, false otherwise.

    .NOTES
        This function is used internally by the signing system to recover from failures.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,

        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$BackupPath,

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    try {
        # Check if backup file exists
        if (-not (Test-Path $BackupPath)) {
            Write-Error "Backup file not found: $BackupPath"
            return $false
        }

        # Check if target file exists and is newer than backup (unless Force is specified)
        if (Test-Path $FilePath) {
            $targetFile = Get-Item $FilePath
            $backupFile = Get-Item $BackupPath
            
            if ($targetFile.LastWriteTime -gt $backupFile.LastWriteTime -and -not $Force) {
                Write-Warning "Target file '$FilePath' is newer than backup '$BackupPath'. Use -Force to override."
                return $false
            }
        }

        # Restore the file
        if ($PSCmdlet.ShouldProcess($FilePath, "Restore from backup $BackupPath")) {
            Copy-Item $BackupPath $FilePath -Force
            Write-Host "✓ File restored from backup: $BackupPath" -ForegroundColor Green
            return $true
        }

        return $false
    }
    catch {
        Write-Error "Failed to restore file from backup: $($_.Exception.Message)"
        return $false
    }
}
