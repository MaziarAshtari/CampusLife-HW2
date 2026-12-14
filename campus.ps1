# Run from the project root. Prefer an existing Flutter installation.
$ErrorActionPreference = 'Stop'
$tools = Join-Path $HOME 'campus-sdk'
if (-not (Get-Command flutter -ErrorAction SilentlyContinue) -and (Test-Path "$tools/flutter/bin/flutter.bat")) {
    $env:JAVA_HOME = "$tools/jdk"
    $env:ANDROID_HOME = "$tools/android"
    $env:Path = "$tools/flutter/bin;$tools/jdk/bin;$tools/android/platform-tools;$env:Path"
}
if ($args.Count -eq 0) {
    flutter run
} else {
    flutter @args
}
exit $LASTEXITCODE
