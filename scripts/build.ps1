# Vivado 프로젝트 생성. -Bit를 주면 비트스트림까지 만든다.
#   powershell -ExecutionPolicy Bypass -File scripts\build.ps1 -Bit
# Vivado는 한글 경로에서 실패할 수 있어 영문 경로(-Out)에 복사해서 만든다.
# 코드는 항상 원본 폴더에서 고치고 다시 실행할 것 (복사본은 덮어쓴다).
param(
    [string]$Out = (Join-Path $env:USERPROFILE 'vivado_work\mini_casino'),
    [switch]$Bit
)

$root = Split-Path -Parent $PSScriptRoot
$bin = if ($env:VIVADO_BIN) { $env:VIVADO_BIN } else { 'C:\Xilinx\Vivado\2020.1\bin' }

if (Test-Path "$Out\src") { Remove-Item -Recurse -Force "$Out\src" }
New-Item -ItemType Directory -Force "$Out\src" | Out-Null
Copy-Item -Recurse "$root\rtl", "$root\tb", "$root\constr" "$Out\src"
Copy-Item "$PSScriptRoot\build.tcl" "$Out\src"

$mode = if ($Bit) { 'bit' } else { 'project' }
Push-Location $Out
& "$bin\vivado.bat" -mode batch -nojournal -source src/build.tcl -tclargs ($Out -replace '\\', '/') $mode
$code = $LASTEXITCODE
Pop-Location
if ($code -eq 0) {
    "`n프로젝트: $Out\vivado\mini_casino.xpr"
    if ($Bit) { "비트스트림: $Out\vivado\mini_casino.runs\impl_1\top.bit" }
}
exit $code
