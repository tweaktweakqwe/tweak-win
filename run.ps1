& {
    $oldProg = $ProgressPreference
    $ProgressPreference = 'SilentlyContinue'
    $base = "https://tweaktweakqwe.github.io/tweak-win"
    $cb = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $url = "$base/Tweak.exe?t=$cb"
    $verUrl = "$base/version.json?t=$cb"
    $tmpDir = Join-Path $env:TEMP ("tweak_run_" + [Guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null
    $exe = Join-Path $tmpDir "Tweak.exe"
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    try {
        $expectedSha = $null
        $verLabel = ""
        try {
            $meta = Invoke-RestMethod -Uri $verUrl -UseBasicParsing -TimeoutSec 10
            if ($meta.version) { $verLabel = " v$($meta.version)" }
            if ($meta.sha256) { $expectedSha = ([string]$meta.sha256).ToLower() }
        } catch {}

        Write-Host "Downloading Tweak$verLabel..." -ForegroundColor Cyan
        Invoke-WebRequest -Uri $url -OutFile $exe -UseBasicParsing

        if ($expectedSha) {
            $actualSha = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLower()
            if ($actualSha -ne $expectedSha) {
                Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
                throw "SHA-256 mismatch! Expected $expectedSha, got $actualSha"
            }
            Write-Host "SHA-256 verified." -ForegroundColor DarkGray
        }

        Write-Host "Launching Tweak$verLabel..." -ForegroundColor Green
        Start-Process -FilePath $exe -Verb RunAs -Wait
    } finally {
        $ProgressPreference = $oldProg
        Start-Sleep -Milliseconds 500
        $stillRunning = Get-Process -Name "Tweak" -ErrorAction SilentlyContinue | Where-Object {
            try { $_.MainModule.FileName -eq $exe } catch { $false }
        }
        if (-not $stillRunning -and -not (Test-Path (Join-Path $env:TEMP "tweak_update_*"))) {
            Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
