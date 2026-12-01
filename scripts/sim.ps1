# 테스트벤치 실행. 사용: powershell -ExecutionPolicy Bypass -File scripts\sim.ps1 [tb_fsm tb_top ...]
# Vivado 도구는 한글 경로에서 실패할 수 있어 %TEMP% 아래로 복사해서 실행한다.
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Tests)

$root = Split-Path -Parent $PSScriptRoot
$bin = if ($env:VIVADO_BIN) { $env:VIVADO_BIN } else { 'C:\Xilinx\Vivado\2020.1\bin' }
$work = Join-Path $env:TEMP 'mini_casino_sim'
if (Test-Path $work) { Remove-Item -Recurse -Force $work }
New-Item -ItemType Directory -Force "$work\rtl", "$work\tb" | Out-Null
Copy-Item "$root\rtl\*" "$work\rtl" -ErrorAction SilentlyContinue
Copy-Item "$root\tb\*" "$work\tb"
if (-not $Tests) { $Tests = Get-ChildItem "$work\tb\tb_*.v" | ForEach-Object { $_.BaseName } }

$failed = @()
Push-Location $work
foreach ($t in $Tests) {
    $src = @(Get-ChildItem rtl\*.v -ErrorAction SilentlyContinue | ForEach-Object { "rtl/$($_.Name)" }) + "tb/$t.v"
    $out = & "$bin\xvlog.bat" -i rtl -i tb --work "lib_$t" $src
    if ($LASTEXITCODE -eq 0) { $out = & "$bin\xelab.bat" "lib_$t.$t" -L "lib_$t" -s $t -timescale 1ns/1ps }
    if ($LASTEXITCODE -eq 0) { $out = & "$bin\xsim.bat" $t -R }
    $text = $out -join "`n"
    if ($LASTEXITCODE -eq 0 -and $text -match "(?m)^PASS $t" -and $text -notmatch '(?m)^FAIL') {
        "PASS $t"
    } else {
        $failed += $t
        "FAIL $t"
        $out | Where-Object { $_ -match '^(FAIL|ERROR|WARNING)' } | Select-Object -First 25
    }
}
Pop-Location
if ($failed) { "`n$($failed.Count) failed: $($failed -join ', ')"; exit 1 }
"`nALL $($Tests.Count) TESTBENCHES PASSED"
