$appDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = 8080

$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
    $_.IPAddress -notmatch '^(127|169)' -and $_.PrefixOrigin -ne 'WellKnown'
} | Select-Object -First 1).IPAddress

$mimeTypes = @{
    ".html" = "text/html; charset=utf-8"
    ".js"   = "application/javascript; charset=utf-8"
    ".css"  = "text/css; charset=utf-8"
    ".json" = "application/json; charset=utf-8"
    ".png"  = "image/png"
    ".ico"  = "image/x-icon"
    ".jpg"  = "image/jpeg"
    ".svg"  = "image/svg+xml"
}

$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $port)
$listener.Start()

Write-Host ""
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host " App Server Running" -ForegroundColor Cyan
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host " Smartphone URL:"
Write-Host "   http://${ip}:${port}/index.html" -ForegroundColor Yellow
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host " Press Ctrl+C to stop the server."
Write-Host ""

Start-Sleep 1
$appUrl = "http://${ip}:${port}/index.html"
Start-Process $appUrl

function Send-Response($client, $statusCode, $contentType, $bytes) {
    $stream = $client.GetStream()
    $statusText = switch ($statusCode) {
        200     { "OK" }
        403     { "Forbidden" }
        default { "Not Found" }
    }
    $header = "HTTP/1.1 $statusCode $statusText`r`nContent-Type: $contentType`r`nContent-Length: $($bytes.Length)`r`nConnection: close`r`n`r`n"
    $headerBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
    $stream.Write($headerBytes, 0, $headerBytes.Length)
    $stream.Write($bytes, 0, $bytes.Length)
    $stream.Flush()
    $stream.Close()
}

try {
    while ($true) {
        $client = $listener.AcceptTcpClient()
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII)
        $requestLine = $reader.ReadLine()
        while ($true) {
            $line = $reader.ReadLine()
            if ([string]::IsNullOrEmpty($line)) { break }
        }

        if ($requestLine -match '^GET ([^\s]+)') {
            $urlPath = $Matches[1].Split('?')[0]
            if ($urlPath -eq "/" -or $urlPath -eq "") { $urlPath = "/index.html" }
            $filePath = Join-Path $appDir ($urlPath.TrimStart("/").Replace("/", "\"))

            # パストラバーサル対策: 解決後のパスがアプリのフォルダ内に収まっているか検証
            $fullPath = [System.IO.Path]::GetFullPath($filePath)
            $rootPath = [System.IO.Path]::GetFullPath($appDir)
            if (-not $rootPath.EndsWith([System.IO.Path]::DirectorySeparatorChar)) {
                $rootPath += [System.IO.Path]::DirectorySeparatorChar
            }

            if (-not $fullPath.StartsWith($rootPath, [System.StringComparison]::OrdinalIgnoreCase)) {
                $bytes = [System.Text.Encoding]::UTF8.GetBytes("Forbidden")
                Send-Response $client 403 "text/plain" $bytes
                Write-Host "[403] $urlPath" -ForegroundColor Red
            } elseif (Test-Path $fullPath -PathType Leaf) {
                $ext = [System.IO.Path]::GetExtension($fullPath).ToLower()
                $mime = if ($mimeTypes[$ext]) { $mimeTypes[$ext] } else { "application/octet-stream" }
                $bytes = [System.IO.File]::ReadAllBytes($fullPath)
                Send-Response $client 200 $mime $bytes
                Write-Host "[200] $urlPath"
            } else {
                $bytes = [System.Text.Encoding]::UTF8.GetBytes("Not Found: $urlPath")
                Send-Response $client 404 "text/plain" $bytes
                Write-Host "[404] $urlPath" -ForegroundColor Red
            }
        }
        $client.Close()
    }
} finally {
    $listener.Stop()
    Write-Host "Server stopped."
}
