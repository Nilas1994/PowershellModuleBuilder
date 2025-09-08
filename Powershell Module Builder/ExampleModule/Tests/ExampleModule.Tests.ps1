# ExampleModule.Tests.ps1
# Pester tests for ExampleModule

Describe "ExampleModule Tests" {
    BeforeAll {
        Import-Module $PSScriptRoot\..\ExampleModule.psm1 -Force
    }

    AfterAll {
        Remove-Module ExampleModule -Force -ErrorAction SilentlyContinue
    }

    Context "Get-Greeting Function" {
        It "Should return a greeting message" {
            $result = Get-Greeting -Name "TestUser"
            $result | Should -BeLike "*TestUser*"
        }

        It "Should handle different time of day" {
            $result = Get-Greeting -Name "TestUser" -TimeOfDay "Morning"
            $result | Should -BeLike "*Good morning*"
        }
    }

    Context "Set-UserPreference Function" {
        It "Should set user preferences" {
            $result = Set-UserPreference -DefaultGreeting "Formal" -Language "Spanish" -PassThru
            $result.DefaultGreeting | Should -Be "Formal"
            $result.Language | Should -Be "Spanish"
        }
    }
}

