$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
if (-not (Get-Command java -ErrorAction SilentlyContinue)) {
  $studio = Join-Path (Split-Path (Get-Command emulator).Source -Parent) '..\..\Android Studio\jbr'
  $env:JAVA_HOME = (Resolve-Path $studio).Path
  $env:Path = "$env:JAVA_HOME\bin;$env:Path"
}
if (-not (Test-Path 'functions/node_modules/firebase-admin')) {
  npm.cmd ci --prefix functions --no-fund --no-audit
  if ($LASTEXITCODE) { throw 'Gagal memasang dependensi Functions.' }
}
$tools = Join-Path $env:TEMP 'rgfirebase'
$cli = Join-Path $tools 'node_modules/.bin/firebase.cmd'
if (-not (Test-Path $cli) -or -not (Test-Path "$tools/node_modules/firebase")) {
  npm.cmd install --prefix $tools firebase-tools@16.0.1 firebase@13.5.1 --no-audit --no-fund
  if ($LASTEXITCODE) { throw 'Gagal memasang Firebase CLI.' }
}
function Test-RongawiHub {
  try {
    $e = Invoke-RestMethod 'http://127.0.0.1:4400/emulators' -TimeoutSec 2
    return ($e.auth.port -eq 9099 -and $e.firestore.port -eq 8080 -and $e.storage.port -eq 9199 -and $e.functions.port -eq 5001)
  } catch { return $false }
}
if (Test-RongawiHub) {
  Write-Host 'Emulator sudah berjalan. Tidak mengubah data sesi aktif.'
  return
}
$init = Start-Job -ArgumentList $PWD.Path -ScriptBlock {
  param($root)
  Set-Location $root
  for ($i = 0; $i -lt 120; $i++) {
    Start-Sleep -Seconds 2
    try {
      $config = Invoke-RestMethod 'http://127.0.0.1:4400/emulators' -TimeoutSec 2
      if ($config.auth.port -eq 9099 -and $config.firestore.port -eq 8080) {
        node tool/seed.cjs
        if ($LASTEXITCODE -eq 0) { return }
      }
    } catch { continue }
  }
  throw 'Jalankan node tool/seed.cjs setelah Firebase siap.'
}
$flags = @('emulators:start','--project','demo-rongawi','--only','auth,firestore,storage,functions','--export-on-exit=.firebase-data')
if (Test-Path '.firebase-data/firebase-export-metadata.json') { $flags += '--import=.firebase-data' }
try { & $cli @flags } finally {
  Receive-Job $init
  Stop-Job $init
  Remove-Job $init
}
