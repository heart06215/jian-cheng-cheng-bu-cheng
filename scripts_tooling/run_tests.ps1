# 本地一键回归：逻辑 / 场景 / 战斗规则 / 无尽模式。
# 用法：powershell -ExecutionPolicy Bypass -File scripts_tooling/run_tests.ps1
param(
    [string]$Godot = "$PSScriptRoot\..\_tools\art002-godot\Godot_v4.7.2-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path $Godot)) {
    throw "找不到 Godot：$Godot。请用 -Godot 指定 Godot 4.7.2 控制台版路径。"
}

$root = (Resolve-Path "$PSScriptRoot\..").Path
$suites = @(
    @{ Name = "逻辑测试"; Scene = "res://tests/test_runner.tscn"; Frames = 700 },
    @{ Name = "场景冒烟"; Scene = "res://tests/scene_smoke.tscn"; Frames = 2600 },
    @{ Name = "战斗规则"; Scene = "res://tests/combat_rules.tscn"; Frames = 4000 },
    @{ Name = "无尽模式"; Scene = "res://tests/endless_rules.tscn"; Frames = 2400 }
)

$failed = 0
foreach ($suite in $suites) {
    Write-Host "=== $($suite.Name) ===" -ForegroundColor Cyan
    & $Godot --headless --path $root --quit-after $suite.Frames $suite.Scene
    if ($LASTEXITCODE -ne 0) { $failed++ }
}
if ($failed -gt 0) {
    Write-Host "$failed 个测试套件失败" -ForegroundColor Red
    exit 1
}
Write-Host "全部测试套件通过" -ForegroundColor Green
