# One command to build, publish and VERIFY the live site.
$ErrorActionPreference = "Continue"
Set-Location $PSScriptRoot
$marker = " users in total"   # text that only the newest code contains

Write-Host "1/6 Checking lib\main.dart has the newest code..."
if (-not (Select-String -Path "lib\main.dart" -Pattern "users in total" -Quiet)) {
  Write-Host "STOP: lib\main.dart is the OLD code. Paste the newest now_patched.txt into lib\main.dart, save, run again." -ForegroundColor Red
  exit 1
}

Write-Host "2/6 Saving to GitHub..."
git add .
git commit -m "update"
git push

Write-Host "3/6 Building (a few minutes)..."
flutter build web --release --pwa-strategy=none
if ($LASTEXITCODE -ne 0) { Write-Host "STOP: the build failed. Send me the red errors above." -ForegroundColor Red; exit 1 }

Write-Host "4/6 Checking the build contains the newest code..."
if (-not (Select-String -Path "build\web\main.dart.js" -Pattern "users in total" -Quiet)) {
  Write-Host "STOP: build\web is old. Run: flutter clean  then run this script again." -ForegroundColor Red
  exit 1
}

Write-Host "5/6 Publishing to Vercel..."
Copy-Item vercel.json build\web\ -Force
Push-Location build\web
vercel link --yes --project ma-arif
vercel deploy --prod --yes
Pop-Location

Write-Host "6/6 Checking the LIVE site (exact comparison)..."
Start-Sleep -Seconds 8
Invoke-WebRequest "https://ma-arif.vercel.app/main.dart.js?cb=$(Get-Random)" -UseBasicParsing -OutFile "live.js"
$a = (Get-FileHash "live.js").Hash
$b = (Get-FileHash "build\web\main.dart.js").Hash
Remove-Item "live.js" -ErrorAction SilentlyContinue
if ($a -eq $b) {
  Write-Host "DONE: the live site is identical to your new build. Open it in Incognito (Ctrl+Shift+N)." -ForegroundColor Green
} else {
  Write-Host "PROBLEM: the live site differs from your build. Send me everything printed above." -ForegroundColor Red
}