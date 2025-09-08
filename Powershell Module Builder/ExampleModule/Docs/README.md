# ExampleModule

A comprehensive example PowerShell module demonstrating various features and capabilities.

## Features

- **Greeting Functions**: Get personalized greetings
- **User Preferences**: Set and manage user preferences
- **Input Validation**: Robust input validation
- **Multi-language Support**: Support for multiple languages

## Installation

```powershell
Install-Module -Name ExampleModule -Repository LocalRepo
```

## Usage

### Basic Greeting
```powershell
Get-Greeting -Name "John"
```

### Time-specific Greeting
```powershell
Get-Greeting -Name "Jane" -TimeOfDay "Evening"
```

### User Preferences
```powershell
Set-UserPreference -DefaultGreeting "Formal" -Language "Spanish"
```

## Author

Test Author

## Version

1.0.0

