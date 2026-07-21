# hospitals.json を日付き付きでバックアップするツール
# （_tools フォルダ内に置き、親フォルダの hospitals.json を対象にする）
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$appDir = Split-Path -Parent $scriptDir
$src = Join-Path $appDir 'hospitals.json'
$histDir = Join-Path $appDir '_backup\data_history'

if (-not (Test-Path $src)) {
    Write-Host "hospitals.json が見つかりません。" -ForegroundColor Red
    exit 1
}
if (-not (Test-Path $histDir)) { New-Item -ItemType Directory -Path $histDir -Force | Out-Null }

$ts = Get-Date -Format 'yyyy-MM-dd_HHmmss'
$dst = Join-Path $histDir "hospitals_$ts.json"
Copy-Item $src $dst -Force

Write-Host ""
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host " データのバックアップを作成しました" -ForegroundColor Cyan
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host " 保存先: _backup\data_history\hospitals_$ts.json"
Write-Host ""
