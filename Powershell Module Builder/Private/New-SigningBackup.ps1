# New-SigningBackup.ps1
# Creates and manages backups for file signing operations

function New-SigningBackup {
    <#
    .SYNOPSIS
        Creates a backup of a file before signing operations.

    .DESCRIPTION
        This function creates a timestamped backup of a file before performing signing operations.
        It ensures that the original file can be restored if signing fails.

    .PARAMETER FilePath
        Path to the file to backup.

    .PARAMETER BackupDirectory
        Directory to store the backup. If not specified, uses a temporary directory.

    .PARAMETER Prefix
        Prefix for the backup filename. Defaults to the original filename without extension.

    .PARAMETER IncludeTimestamp
        Include timestamp in the backup filename. Defaults to true.

    .EXAMPLE
        New-SigningBackup -FilePath "C:\Scripts\MyScript.ps1"
        
        Creates a backup of MyScript.ps1 in the temporary directory.

    .EXAMPLE
        New-SigningBackup -FilePath "C:\Scripts\MyScript.ps1" -BackupDirectory "C:\Backups" -Prefix "MyScript"
        
        Creates a backup of MyScript.ps1 in C:\Backups with the prefix "MyScript".

    .OUTPUTS
        System.String
        The path to the created backup file.

    .NOTES
        This function is used internally by the signing system to ensure file safety.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$FilePath,

        [Parameter(Mandatory = $false)]
        [string]$BackupDirectory,

        [Parameter(Mandatory = $false)]
        [string]$Prefix,

        [Parameter(Mandatory = $false)]
        [bool]$IncludeTimestamp = $true
    )

    try {
        # Set default backup directory
        if (-not $BackupDirectory) {
            $BackupDirectory = Join-Path $env:TEMP "PowerShellSigningBackups"
        }

        # Create backup directory if it doesn't exist
        if (-not (Test-Path $BackupDirectory)) {
            New-Item -Path $BackupDirectory -ItemType Directory -Force | Out-Null
            Write-Verbose "Created backup directory: $BackupDirectory"
        }

        # Set default prefix
        if (-not $Prefix) {
            $Prefix = [System.IO.Path]::GetFileNameWithoutExtension($FilePath)
        }

        # Generate backup filename
        $fileExtension = [System.IO.Path]::GetExtension($FilePath)
        $timestamp = if ($IncludeTimestamp) { "_$(Get-Date -Format 'yyyyMMdd_HHmmss')" } else { "" }
        $backupFileName = "${Prefix}_backup${timestamp}${fileExtension}"
        $backupFilePath = Join-Path $BackupDirectory $backupFileName

        # Create backup
        Copy-Item $FilePath $backupFilePath -Force

        Write-Verbose "Created backup: $backupFilePath"
        return $backupFilePath
    }
    catch {
        Write-Error "Failed to create backup for file '$FilePath': $($_.Exception.Message)"
        throw
    }
}
