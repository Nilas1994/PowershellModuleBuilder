# Unsign-ModuleFiles.ps1
# Unsigns all PowerShell files in a module

function Unsign-ModuleFiles {
    <#
    .SYNOPSIS
        Unsigns all PowerShell files in a module and restores them to original state.

    .DESCRIPTION
        This function removes digital signatures from all PowerShell files (.ps1, .psm1, .psd1)
        in a module directory and restores them to their original state. It removes both
        signature blocks and checksum headers that were added during signing.

    .PARAMETER ModulePath
        Path to the module directory to unsign.

    .PARAMETER BackupPath
        Optional path to store backup files. If not specified, uses a temporary directory.

    .PARAMETER RemoveChecksumHeaders
        Remove checksum headers that were added during signing. Defaults to true.

    .PARAMETER VerifyChecksums
        Verify that original checksums match before unsigning. Defaults to true.

    .PARAMETER Recurse
        Unsign files in subdirectories recursively. Defaults to true.

    .PARAMETER Force
        Force unsigning even if checksum verification fails.

    .PARAMETER CleanupBackups
        Clean up backup files after successful unsigning. Defaults to false.

    .EXAMPLE
        Unsign-ModuleFiles -ModulePath "C:\MyModule"
        
        Unsigns all PowerShell files in MyModule and restores them to original state.

    .EXAMPLE
        Unsign-ModuleFiles -ModulePath "C:\MyModule" -BackupPath "C:\Backups" -CleanupBackups
        
        Unsigns all PowerShell files in MyModule and cleans up backup files after successful unsigning.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing the unsigning results and statistics.

    .NOTES
        This function is designed to be integrated with the module builder workflow.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Container})]
        [string]$ModulePath,

        [Parameter(Mandatory = $false)]
        [string]$BackupPath,

        [Parameter(Mandatory = $false)]
        [bool]$RemoveChecksumHeaders = $true,

        [Parameter(Mandatory = $false)]
        [bool]$VerifyChecksums = $true,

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
        FilesUnsigned = 0
        FilesSkipped = 0
        FilesFailed = 0
        BackupPath = $null
        Errors = @()
        Warnings = @()
        ProcessedFiles = @()
        StartTime = Get-Date
        EndTime = $null
    }

    try {
        Write-Host "Unsigning module files in: $ModulePath" -ForegroundColor Green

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

                # Check if file is signed
                $content = Get-Content $file.FullName -Raw -ErrorAction SilentlyContinue
                if (-not $content -or $content -notmatch '# SIG # Begin signature block' -or $content -notmatch '# SIG # End signature block') {
                    Write-Host "      ⚠ Not signed, skipping" -ForegroundColor Yellow
                    $fileResult.Skipped = $true
                    $result.FilesSkipped++
                    $result.Warnings += "File not signed: $($fileResult.RelativePath)"
                    $result.ProcessedFiles += $fileResult
                    continue
                }

                # Unsign the file
                $unsignParams = @{
                    FilePath = $file.FullName
                    BackupPath = $BackupPath
                    RemoveChecksumHeader = $RemoveChecksumHeaders
                    VerifyChecksum = $VerifyChecksums
                    Force = $Force
                }

                $unsignResult = Unsign-PowerShellFile @unsignParams

                if ($unsignResult.Success) {
                    $fileResult.Success = $true
                    $fileResult.BackupPath = $unsignResult.BackupPath
                    $result.FilesUnsigned++
                    Write-Host "      ✓ Unsigned successfully" -ForegroundColor Green
                } else {
                    $fileResult.Error = $unsignResult.Error
                    $result.FilesFailed++
                    $result.Errors += "Failed to unsign $($fileResult.RelativePath): $($unsignResult.Error)"
                    Write-Host "      ✗ Unsigning failed: $($unsignResult.Error)" -ForegroundColor Red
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
            Write-Host "✓ Module unsigning completed successfully!" -ForegroundColor Green
        } else {
            Write-Host "✗ Module unsigning completed with errors" -ForegroundColor Red
        }
        Write-Host "Files processed: $($result.FilesProcessed)" -ForegroundColor Cyan
        Write-Host "Files unsigned: $($result.FilesUnsigned)" -ForegroundColor Green
        Write-Host "Files skipped: $($result.FilesSkipped)" -ForegroundColor Yellow
        Write-Host "Files failed: $($result.FilesFailed)" -ForegroundColor Red
        Write-Host "Duration: $($(Get-Date) - $result.StartTime).TotalSeconds seconds" -ForegroundColor Cyan
        Write-Host "="*60 -ForegroundColor Green

        return $result
    }
    catch {
        Write-Error "Critical error in module unsigning: $($_.Exception.Message)"
        $result.Success = $false
        $result.Errors += "Critical error: $($_.Exception.Message)"
        $result.EndTime = Get-Date
        return $result
    }
}
