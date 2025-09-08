# Clear-SigningBackups.ps1
# Cleans up old signing backup files

function Clear-SigningBackups {
    <#
    .SYNOPSIS
        Cleans up old signing backup files.

    .DESCRIPTION
        This function removes old backup files created during signing operations.
        It can clean up files older than a specified age or all backup files.

    .PARAMETER BackupDirectory
        Directory containing backup files. If not specified, uses the default temporary directory.

    .PARAMETER OlderThanDays
        Remove backup files older than this many days. If not specified, removes all backup files.

    .PARAMETER WhatIf
        Shows what would be deleted without actually deleting files.

    .EXAMPLE
        Clear-SigningBackups
        
        Removes all backup files from the default backup directory.

    .EXAMPLE
        Clear-SigningBackups -BackupDirectory "C:\Backups" -OlderThanDays 7
        
        Removes backup files older than 7 days from C:\Backups.

    .EXAMPLE
        Clear-SigningBackups -WhatIf
        
        Shows what files would be deleted without actually deleting them.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing cleanup results and statistics.

    .NOTES
        This function helps keep the system clean by removing old backup files.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $false)]
        [string]$BackupDirectory,

        [Parameter(Mandatory = $false)]
        [int]$OlderThanDays,

        [Parameter(Mandatory = $false)]
        [switch]$WhatIf
    )

    $result = [PSCustomObject]@{
        BackupDirectory = $null
        FilesFound = 0
        FilesDeleted = 0
        TotalSizeFreed = 0
        Errors = @()
        DeletedFiles = @()
    }

    try {
        # Set default backup directory
        if (-not $BackupDirectory) {
            $BackupDirectory = Join-Path $env:TEMP "PowerShellSigningBackups"
        }

        $result.BackupDirectory = $BackupDirectory

        # Check if backup directory exists
        if (-not (Test-Path $BackupDirectory)) {
            Write-Host "Backup directory does not exist: $BackupDirectory" -ForegroundColor Yellow
            return $result
        }

        # Get backup files
        $backupFiles = Get-ChildItem -Path $BackupDirectory -Filter "*_backup_*" -File

        if ($OlderThanDays) {
            $cutoffDate = (Get-Date).AddDays(-$OlderThanDays)
            $backupFiles = $backupFiles | Where-Object { $_.LastWriteTime -lt $cutoffDate }
        }

        $result.FilesFound = $backupFiles.Count

        if ($backupFiles.Count -eq 0) {
            Write-Host "No backup files found to clean up." -ForegroundColor Green
            return $result
        }

        Write-Host "Found $($backupFiles.Count) backup files to clean up" -ForegroundColor Yellow

        # Calculate total size
        $totalSize = ($backupFiles | Measure-Object -Property Length -Sum).Sum
        $result.TotalSizeFreed = $totalSize

        Write-Host "Total size to be freed: $([math]::Round($totalSize / 1MB, 2)) MB" -ForegroundColor Cyan

        # Delete files
        foreach ($file in $backupFiles) {
            try {
                if ($PSCmdlet.ShouldProcess($file.FullName, "Delete backup file")) {
                    Remove-Item $file.FullName -Force
                    $result.FilesDeleted++
                    $result.DeletedFiles += $file.FullName
                    Write-Verbose "Deleted: $($file.FullName)"
                }
            }
            catch {
                $errorMsg = "Failed to delete $($file.FullName): $($_.Exception.Message)"
                $result.Errors += $errorMsg
                Write-Warning $errorMsg
            }
        }

        # Summary
        if ($result.FilesDeleted -gt 0) {
            Write-Host "✓ Cleanup completed successfully" -ForegroundColor Green
            Write-Host "  Files deleted: $($result.FilesDeleted)" -ForegroundColor White
            Write-Host "  Size freed: $([math]::Round($result.TotalSizeFreed / 1MB, 2)) MB" -ForegroundColor White
        } else {
            Write-Host "No files were deleted" -ForegroundColor Yellow
        }

        if ($result.Errors.Count -gt 0) {
            Write-Host "Errors encountered: $($result.Errors.Count)" -ForegroundColor Red
        }

        return $result
    }
    catch {
        Write-Error "Failed to clean up backup files: $($_.Exception.Message)"
        $result.Errors += $_.Exception.Message
        return $result
    }
}
