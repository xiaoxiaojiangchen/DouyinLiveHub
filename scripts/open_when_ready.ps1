# Poll the app health endpoint, then open the page in the default browser.
# Kept ASCII-only so it runs reliably under Windows PowerShell 5.1.
param(
    [int]$Port = 7654,
    [int]$TimeoutSeconds = 90
)

$healthUrl = "http://127.0.0.1:$Port/healthz"
$pageUrl = "http://127.0.0.1:$Port/"
$deadline = (Get-Date).AddSeconds($TimeoutSeconds)

while ((Get-Date) -lt $deadline) {
    try {
        $resp = Invoke-WebRequest -UseBasicParsing -Uri $healthUrl -TimeoutSec 3
        if ($resp.StatusCode -eq 200) {
            Start-Process $pageUrl
            Write-Output "READY $pageUrl"
            return
        }
    }
    catch {
        Start-Sleep -Milliseconds 800
    }
}

Write-Output "TIMEOUT $healthUrl"
