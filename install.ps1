# Installs ZBBS (and Bun, if missing) for the current user, on Windows.
#   irm https://raw.githubusercontent.com/xejarque/zephbbs-cli/main/install.ps1 | iex
& {
  $ErrorActionPreference = 'Stop'
  $zip = 'https://github.com/xejarque/zephbbs-cli/archive/refs/heads/main.zip'
  $root = Join-Path $env:LOCALAPPDATA 'zbbs'
  $binDir = Join-Path $root 'bin'
  $localBun = Join-Path $env:USERPROFILE '.bun\bin\bun.exe'

  function Find-Bun {
    $found = Get-Command bun -ErrorAction SilentlyContinue
    if ($found) { return $found.Source }
    if (Test-Path $localBun) { return $localBun }
  }

  $bun = Find-Bun
  if (-not $bun) {
    Write-Host 'Instalando Bun (el motor que ejecuta ZBBS)...'
    powershell -NoProfile -ExecutionPolicy Bypass -Command 'irm https://bun.sh/install.ps1 | iex'
    $bun = Find-Bun
    if (-not $bun) { throw 'No se pudo instalar Bun.' }
  }

  # Build in a temporary directory, so a failed update leaves the previous version working.
  $work = Join-Path ([IO.Path]::GetTempPath()) ([IO.Path]::GetRandomFileName())
  New-Item -ItemType Directory -Path $work | Out-Null
  try {
    Write-Host 'Descargando ZBBS...'
    Invoke-WebRequest -Uri $zip -OutFile "$work\zbbs.zip" -UseBasicParsing
    Expand-Archive -Path "$work\zbbs.zip" -DestinationPath $work
    $source = Join-Path $work 'zephbbs-cli-main'
    Write-Host 'Instalando dependencias...'
    Push-Location (Join-Path $source 'apps\tui')
    try {
      & $bun install --frozen-lockfile --production
      if ($LASTEXITCODE -ne 0) { throw 'No se pudieron instalar las dependencias.' }
    } finally { Pop-Location }

    New-Item -ItemType Directory -Force -Path $binDir | Out-Null
    $app = Join-Path $root 'app'
    if (Test-Path $app) { Remove-Item $app -Recurse -Force }
    Move-Item $source $app
    Set-Content -Path "$binDir\zbbs.cmd" -Encoding Default -Value "@echo off`r`n`"$bun`" `"$app\apps\tui\src\main.ts`" %*"
  } finally {
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
  }

  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  if (($userPath -split ';') -notcontains $binDir) {
    [Environment]::SetEnvironmentVariable('Path', "$userPath;$binDir", 'User')
  }
  Write-Host ''
  Write-Host 'Listo. Abre una terminal nueva y ejecuta:  zbbs --mock  (sin radio)  o  zbbs'
}
