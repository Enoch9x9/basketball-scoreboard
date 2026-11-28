param(
    [string]$Python = 'python',
    [string]$Html = ''
)

$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$Jdk  = Join-Path $Root 'jdk'
$Bt   = Join-Path $Root 'sdk\build-tools\34.0.0'
$Plat = Join-Path $Root 'sdk\platforms\android-34'
$Jar  = Join-Path $Plat 'android.jar'
$App  = Join-Path $Root 'app'
$Out  = Join-Path $Root 'out'
$Tools = Join-Path $Root 'tools'

$env:JAVA_HOME = $Jdk
$env:PATH = (Join-Path $Jdk 'bin') + ';' + $Bt + ';' + $env:PATH

function Fail([string]$msg) { throw "BUILD FAILED: $msg" }
function Step([string]$msg) { Write-Host "==> $msg" }

if (-not (Test-Path $Jar)) { Fail "android.jar not found at $Jar" }
if (-not (Test-Path (Join-Path $Bt 'aapt2.exe'))) { Fail "aapt2 not found in $Bt" }

if (Test-Path $Out) { Remove-Item $Out -Recurse -Force }
foreach ($d in 'gen', 'classes', 'dex', 'assets') {
    New-Item -ItemType Directory -Path (Join-Path $Out $d) -Force | Out-Null
}

Step 'assets'
if (-not $Html) { $Html = Join-Path (Split-Path $Root -Parent) 'index.html' }
if (-not (Test-Path $Html)) { Fail "index.html not found at $Html" }
Copy-Item $Html (Join-Path $Out 'assets\index.html') -Force

Step 'icons'
& $Python (Join-Path $Tools 'make_icons.py') (Join-Path $App 'res')
if ($LASTEXITCODE -ne 0) { Fail 'icon generation' }

Step 'aapt2 compile'
& (Join-Path $Bt 'aapt2.exe') compile --dir (Join-Path $App 'res') -o (Join-Path $Out 'res.zip')
if ($LASTEXITCODE -ne 0) { Fail 'aapt2 compile' }

Step 'aapt2 link'
& (Join-Path $Bt 'aapt2.exe') link -o (Join-Path $Out 'base.apk') `
    -I $Jar `
    --manifest (Join-Path $App 'AndroidManifest.xml') `
    -R (Join-Path $Out 'res.zip') `
    --java (Join-Path $Out 'gen') `
    --min-sdk-version 24 --target-sdk-version 34 `
    -A (Join-Path $Out 'assets') --auto-add-overlay
if ($LASTEXITCODE -ne 0) { Fail 'aapt2 link' }

Step 'javac'
$sources = @(
    Get-ChildItem -Path (Join-Path $App 'java'), (Join-Path $Out 'gen') -Recurse -Filter *.java |
        ForEach-Object { $_.FullName }
)
if (-not $sources) { Fail 'no java sources' }
$javacArgs = @('-encoding', 'UTF-8', '-source', '8', '-target', '8', '-nowarn',
               '-classpath', $Jar, '-d', (Join-Path $Out 'classes')) + $sources
& (Join-Path $Jdk 'bin\javac.exe') $javacArgs
if ($LASTEXITCODE -ne 0) { Fail 'javac' }

Step 'jar'
& (Join-Path $Jdk 'bin\jar.exe') cf (Join-Path $Out 'classes.jar') -C (Join-Path $Out 'classes') .
if ($LASTEXITCODE -ne 0) { Fail 'jar' }

Step 'd8'
& (Join-Path $Bt 'd8.bat') --release --min-api 24 --lib $Jar `
    --output (Join-Path $Out 'dex') (Join-Path $Out 'classes.jar')
if ($LASTEXITCODE -ne 0) { Fail 'd8' }
if (-not (Test-Path (Join-Path $Out 'dex\classes.dex'))) { Fail 'classes.dex missing' }

Step 'repack (add dex, keep resources.arsc stored)'
& $Python (Join-Path $Tools 'repack.py') (Join-Path $Out 'base.apk') `
    (Join-Path $Out 'dex\classes.dex') (Join-Path $Out 'packed.apk')
if ($LASTEXITCODE -ne 0) { Fail 'repack' }

Step 'zipalign'
& (Join-Path $Bt 'zipalign.exe') -f 4 (Join-Path $Out 'packed.apk') (Join-Path $Out 'aligned.apk')
if ($LASTEXITCODE -ne 0) { Fail 'zipalign' }

Step 'keystore'
$ks = Join-Path $Root 'debug.keystore'
if (-not (Test-Path $ks)) {
    & (Join-Path $Jdk 'bin\keytool.exe') -genkeypair -keystore $ks -alias bball `
        -keyalg RSA -keysize 2048 -validity 10000 `
        -storepass android -keypass android `
        -dname 'CN=Bball,OU=Aman,O=Aman,L=Hangzhou,ST=Zhejiang,C=CN'
    if ($LASTEXITCODE -ne 0) { Fail 'keytool' }
}

Step 'apksigner'
$final = Join-Path $Out 'basketball-scoreboard.apk'
& (Join-Path $Bt 'apksigner.bat') sign --ks $ks --ks-key-alias bball `
    --ks-pass pass:android --key-pass pass:android `
    --out $final (Join-Path $Out 'aligned.apk')
if ($LASTEXITCODE -ne 0) { Fail 'apksigner' }

Step 'verify'
& (Join-Path $Bt 'apksigner.bat') verify --print-certs $final
if ($LASTEXITCODE -ne 0) { Fail 'apksigner verify' }
& (Join-Path $Bt 'aapt2.exe') dump badging $final
if ($LASTEXITCODE -ne 0) { Fail 'badging' }

$size = [math]::Round((Get-Item $final).Length / 1KB, 1)
Write-Host ""
Write-Host "OK -> $final ($size KB)"
