$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$lib=Get-ChildItem "$env:windir\Microsoft.NET\assembly\GAC_MSIL\System.Management.Automation" -Recurse -Filter System.Management.Automation.dll|Select-Object -First 1
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /win32icon:panel.ico /resource:Panel.ps1,Panel.ps1 /reference:$($lib.FullName) /out:ClawPanel.exe /reference:System.Security.dll /reference:System.Net.Http.dll /reference:System.Web.Extensions.dll App.cs Routes.cs Providers.cs LocalCipher.cs ProviderCli.cs
if($LASTEXITCODE){throw 'Build failed'}
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:exe /define:CLI /platform:x64 /optimize+ /win32icon:panel.ico /resource:Panel.ps1,Panel.ps1 /reference:$($lib.FullName) /out:claw.exe /reference:System.Security.dll /reference:System.Net.Http.dll /reference:System.Web.Extensions.dll App.cs Routes.cs Providers.cs LocalCipher.cs ProviderCli.cs
if($LASTEXITCODE){throw 'Build failed'}




