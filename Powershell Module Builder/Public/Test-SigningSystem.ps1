# Test-SigningSystem.ps1
# Tests the code signing system functionality

function Test-SigningSystem {
    <#
    .SYNOPSIS
        Tests the code signing system functionality.

    .DESCRIPTION
        This function performs comprehensive tests of the code signing system,
        including certificate creation, file signing, unsigning, and integrity verification.

    .PARAMETER TestDirectory
        Directory to use for test files. If not specified, uses a temporary directory.

    .PARAMETER CleanupAfterTest
        Clean up test files and certificates after testing. Defaults to true.

    .EXAMPLE
        Test-SigningSystem
        
        Runs all signing system tests with default settings.

    .EXAMPLE
        Test-SigningSystem -TestDirectory "C:\SigningTests" -CleanupAfterTest $false
        
        Runs tests in a specific directory and keeps test files after completion.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing the test results and statistics.

    .NOTES
        This function is useful for validating the signing system before use in production.
        Use -Verbose for detailed test output.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$TestDirectory,

        [Parameter(Mandatory = $false)]
        [bool]$CleanupAfterTest = $true
    )

    $result = [PSCustomObject]@{
        Success = $false
        TestsRun = 0
        TestsPassed = 0
        TestsFailed = 0
        TestResults = @()
        Errors = @()
        Warnings = @()
        TestDirectory = $null
        CertificateThumbprint = $null
        StartTime = Get-Date
        EndTime = $null
    }

    try {
        Write-Host "Starting code signing system tests..." -ForegroundColor Green

        # Set up test directory
        if (-not $TestDirectory) {
            $TestDirectory = Join-Path $env:TEMP "SigningSystemTest_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
        }
        $result.TestDirectory = $TestDirectory

        if (-not (Test-Path $TestDirectory)) {
            New-Item -Path $TestDirectory -ItemType Directory -Force | Out-Null
            Write-Host "  ✓ Created test directory: $TestDirectory" -ForegroundColor Green
        }

        # Test 1: Certificate Creation
        Write-Host "`nTest 1: Certificate Creation" -ForegroundColor Yellow
        try {
            $result.TestsRun++
            $testResult = [PSCustomObject]@{
                TestName = "Certificate Creation"
                Success = $false
                Error = $null
                Details = $null
            }

            $cert = New-CodeSigningCertificate -SubjectName "Test Code Signing Certificate" -ValidityPeriod 30 -ExportPath (Join-Path $TestDirectory "TestCert.pfx")
            
            if ($cert) {
                $testResult.Success = $true
                $testResult.Details = "Certificate created with thumbprint: $($cert.Thumbprint)"
                $result.CertificateThumbprint = $cert.Thumbprint
                $result.TestsPassed++
                Write-Host "  ✓ Certificate created successfully" -ForegroundColor Green
            } else {
                $testResult.Error = "Certificate creation returned null"
                $result.TestsFailed++
                Write-Host "  ✗ Certificate creation failed" -ForegroundColor Red
            }

            $result.TestResults += $testResult
        }
        catch {
            $result.TestsRun++
            $result.TestsFailed++
            $testResult = [PSCustomObject]@{
                TestName = "Certificate Creation"
                Success = $false
                Error = $_.Exception.Message
                Details = $null
            }
            $result.TestResults += $testResult
            Write-Host "  ✗ Certificate creation failed: $($_.Exception.Message)" -ForegroundColor Red
        }

        # Test 2: File Creation and Checksum
        Write-Host "`nTest 2: File Creation and Checksum" -ForegroundColor Yellow
        try {
            $result.TestsRun++
            $testResult = [PSCustomObject]@{
                TestName = "File Creation and Checksum"
                Success = $false
                Error = $null
                Details = $null
            }

            $testFile = Join-Path $TestDirectory "TestScript.ps1"
            $testContent = @"
# Test PowerShell Script
function Get-TestMessage {
    param([string]`$Name = "World")
    return "Hello, `$Name!"
}

Get-TestMessage
"@
            Set-Content -Path $testFile -Value $testContent -Encoding UTF8

            $checksum = Get-FileChecksum -FilePath $testFile
            if ($checksum) {
                $testResult.Success = $true
                $testResult.Details = "File created with checksum: $checksum"
                $result.TestsPassed++
                Write-Host "  ✓ File created and checksum calculated" -ForegroundColor Green
            } else {
                $testResult.Error = "Checksum calculation failed"
                $result.TestsFailed++
                Write-Host "  ✗ Checksum calculation failed" -ForegroundColor Red
            }

            $result.TestResults += $testResult
        }
        catch {
            $result.TestsRun++
            $result.TestsFailed++
            $testResult = [PSCustomObject]@{
                TestName = "File Creation and Checksum"
                Success = $false
                Error = $_.Exception.Message
                Details = $null
            }
            $result.TestResults += $testResult
            Write-Host "  ✗ File creation failed: $($_.Exception.Message)" -ForegroundColor Red
        }

        # Test 3: File Signing
        Write-Host "`nTest 3: File Signing" -ForegroundColor Yellow
        try {
            $result.TestsRun++
            $testResult = [PSCustomObject]@{
                TestName = "File Signing"
                Success = $false
                Error = $null
                Details = $null
            }

            if ($result.CertificateThumbprint) {
                $signResult = Sign-PowerShellFile -FilePath $testFile -Thumbprint $result.CertificateThumbprint -BackupPath $TestDirectory
                
                if ($signResult.Success) {
                    $testResult.Success = $true
                    $testResult.Details = "File signed successfully with backup: $($signResult.BackupPath)"
                    $result.TestsPassed++
                    Write-Host "  ✓ File signed successfully" -ForegroundColor Green
                } else {
                    $testResult.Error = $signResult.Error
                    $result.TestsFailed++
                    Write-Host "  ✗ File signing failed: $($signResult.Error)" -ForegroundColor Red
                }
            } else {
                $testResult.Error = "No certificate available for signing"
                $result.TestsFailed++
                Write-Host "  ✗ No certificate available for signing" -ForegroundColor Red
            }

            $result.TestResults += $testResult
        }
        catch {
            $result.TestsRun++
            $result.TestsFailed++
            $testResult = [PSCustomObject]@{
                TestName = "File Signing"
                Success = $false
                Error = $_.Exception.Message
                Details = $null
            }
            $result.TestResults += $testResult
            Write-Host "  ✗ File signing failed: $($_.Exception.Message)" -ForegroundColor Red
        }

        # Test 4: File Integrity Verification
        Write-Host "`nTest 4: File Integrity Verification" -ForegroundColor Yellow
        try {
            $result.TestsRun++
            $testResult = [PSCustomObject]@{
                TestName = "File Integrity Verification"
                Success = $false
                Error = $null
                Details = $null
            }

            $integrityResult = Test-FileIntegrity -FilePath $testFile
            
            if ($integrityResult.IntegrityValid) {
                $testResult.Success = $true
                $testResult.Details = "File integrity verified successfully"
                $result.TestsPassed++
                Write-Host "  ✓ File integrity verified" -ForegroundColor Green
            } else {
                $testResult.Error = "File integrity verification failed"
                $result.TestsFailed++
                Write-Host "  ✗ File integrity verification failed" -ForegroundColor Red
            }

            $result.TestResults += $testResult
        }
        catch {
            $result.TestsRun++
            $result.TestsFailed++
            $testResult = [PSCustomObject]@{
                TestName = "File Integrity Verification"
                Success = $false
                Error = $_.Exception.Message
                Details = $null
            }
            $result.TestResults += $testResult
            Write-Host "  ✗ File integrity verification failed: $($_.Exception.Message)" -ForegroundColor Red
        }

        # Test 5: File Unsigning
        Write-Host "`nTest 5: File Unsigning" -ForegroundColor Yellow
        try {
            $result.TestsRun++
            $testResult = [PSCustomObject]@{
                TestName = "File Unsigning"
                Success = $false
                Error = $null
                Details = $null
            }

            $unsignResult = Unsign-PowerShellFile -FilePath $testFile -BackupPath $TestDirectory
            
            if ($unsignResult.Success) {
                $testResult.Success = $true
                $testResult.Details = "File unsigned successfully"
                $result.TestsPassed++
                Write-Host "  ✓ File unsigned successfully" -ForegroundColor Green
            } else {
                $testResult.Error = $unsignResult.Error
                $result.TestsFailed++
                Write-Host "  ✗ File unsigning failed: $($unsignResult.Error)" -ForegroundColor Red
            }

            $result.TestResults += $testResult
        }
        catch {
            $result.TestsRun++
            $result.TestsFailed++
            $testResult = [PSCustomObject]@{
                TestName = "File Unsigning"
                Success = $false
                Error = $_.Exception.Message
                Details = $null
            }
            $result.TestResults += $testResult
            Write-Host "  ✗ File unsigning failed: $($_.Exception.Message)" -ForegroundColor Red
        }

        # Test 6: Backup and Restore
        Write-Host "`nTest 6: Backup and Restore" -ForegroundColor Yellow
        try {
            $result.TestsRun++
            $testResult = [PSCustomObject]@{
                TestName = "Backup and Restore"
                Success = $false
                Error = $null
                Details = $null
            }

            # Create a test file
            $backupTestFile = Join-Path $TestDirectory "BackupTest.ps1"
            Set-Content -Path $backupTestFile -Value "Write-Host 'Backup Test'" -Encoding UTF8

            # Create backup
            $backupPath = New-SigningBackup -FilePath $backupTestFile -BackupDirectory $TestDirectory
            
            # Modify the file
            Set-Content -Path $backupTestFile -Value "Write-Host 'Modified Content'" -Encoding UTF8
            
            # Restore from backup
            $restoreResult = Restore-SigningBackup -FilePath $backupTestFile -BackupPath $backupPath
            
            if ($restoreResult) {
                $restoredContent = Get-Content $backupTestFile -Raw
                if ($restoredContent -eq "Write-Host 'Backup Test'") {
                    $testResult.Success = $true
                    $testResult.Details = "Backup and restore successful"
                    $result.TestsPassed++
                    Write-Host "  ✓ Backup and restore successful" -ForegroundColor Green
                } else {
                    $testResult.Error = "Restored content does not match original"
                    $result.TestsFailed++
                    Write-Host "  ✗ Restored content does not match original" -ForegroundColor Red
                }
            } else {
                $testResult.Error = "Restore operation failed"
                $result.TestsFailed++
                Write-Host "  ✗ Restore operation failed" -ForegroundColor Red
            }

            $result.TestResults += $testResult
        }
        catch {
            $result.TestsRun++
            $result.TestsFailed++
            $testResult = [PSCustomObject]@{
                TestName = "Backup and Restore"
                Success = $false
                Error = $_.Exception.Message
                Details = $null
            }
            $result.TestResults += $testResult
            Write-Host "  ✗ Backup and restore failed: $($_.Exception.Message)" -ForegroundColor Red
        }

        # Test 7: Cleanup
        Write-Host "`nTest 7: Cleanup" -ForegroundColor Yellow
        try {
            $result.TestsRun++
            $testResult = [PSCustomObject]@{
                TestName = "Cleanup"
                Success = $false
                Error = $null
                Details = $null
            }

            $cleanupResult = Clear-SigningBackups -BackupDirectory $TestDirectory
            
            if ($cleanupResult) {
                $testResult.Success = $true
                $testResult.Details = "Cleanup completed successfully"
                $result.TestsPassed++
                Write-Host "  ✓ Cleanup completed successfully" -ForegroundColor Green
            } else {
                $testResult.Error = "Cleanup operation failed"
                $result.TestsFailed++
                Write-Host "  ✗ Cleanup operation failed" -ForegroundColor Red
            }

            $result.TestResults += $testResult
        }
        catch {
            $result.TestsRun++
            $result.TestsFailed++
            $testResult = [PSCustomObject]@{
                TestName = "Cleanup"
                Success = $false
                Error = $_.Exception.Message
                Details = $null
            }
            $result.TestResults += $testResult
            Write-Host "  ✗ Cleanup failed: $($_.Exception.Message)" -ForegroundColor Red
        }

        # Final cleanup
        if ($CleanupAfterTest) {
            Write-Host "`nCleaning up test files..." -ForegroundColor Yellow
            try {
                if (Test-Path $TestDirectory) {
                    Remove-Item $TestDirectory -Recurse -Force
                    Write-Host "  ✓ Test directory cleaned up" -ForegroundColor Green
                }
            }
            catch {
                Write-Warning "Failed to clean up test directory: $($_.Exception.Message)"
                $result.Warnings += "Failed to clean up test directory: $($_.Exception.Message)"
            }
        }

        # Determine overall success
        $result.Success = ($result.TestsFailed -eq 0)
        $result.EndTime = Get-Date

        # Summary
        Write-Host "`n" + "="*60 -ForegroundColor Green
        if ($result.Success) {
            Write-Host "✓ All signing system tests passed!" -ForegroundColor Green
        } else {
            Write-Host "✗ Some signing system tests failed" -ForegroundColor Red
        }
        Write-Host "Tests run: $($result.TestsRun)" -ForegroundColor Cyan
        Write-Host "Tests passed: $($result.TestsPassed)" -ForegroundColor Green
        Write-Host "Tests failed: $($result.TestsFailed)" -ForegroundColor Red
        Write-Host "Duration: $($(Get-Date) - $result.StartTime).TotalSeconds seconds" -ForegroundColor Cyan
        Write-Host "="*60 -ForegroundColor Green

        return $result
    }
    catch {
        Write-Error "Critical error in signing system tests: $($_.Exception.Message)"
        $result.Success = $false
        $result.Errors += "Critical error: $($_.Exception.Message)"
        $result.EndTime = Get-Date
        return $result
    }
}
