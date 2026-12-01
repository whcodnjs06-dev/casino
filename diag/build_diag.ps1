# 키 진단 비트스트림 생성. 사용: powershell -ExecutionPolicy Bypass -File diag\build_diag.ps1
# 핀 배치는 constr\top.xdc에서 필요한 포트만 가져오고, 키 핀에는 PULLDOWN을 더한다.
$root = Split-Path -Parent $PSScriptRoot
$bin = if ($env:VIVADO_BIN) { $env:VIVADO_BIN } else { 'C:\Xilinx\Vivado\2020.1\bin' }
$work = Join-Path $env:USERPROFILE 'vivado_work\mini_casino_keytest'

if (Test-Path $work) { Remove-Item -Recurse -Force $work }
New-Item -ItemType Directory -Force $work | Out-Null
Copy-Item "$PSScriptRoot\key_test.v", "$root\rtl\debounce.v", "$root\rtl\lcd_ctrl.v" $work

$xdc = Get-Content -Encoding UTF8 "$root\constr\top.xdc" |
    Where-Object { $_ -match 'get_ports (\{)?(clk\b|key\b|lcd_\w+|led\b)|create_clock|CFGBVS|CONFIG_VOLTAGE' }
$xdc += 'set_property IOSTANDARD LVCMOS33 [get_ports *]'
$xdc += 'set_property PULLDOWN true [get_ports {key[*]}]'
$xdc += 'set_false_path -from [get_ports {key[*]}]'
$xdc += 'set_false_path -to [all_outputs]'
$xdc | Set-Content -Encoding ascii "$work\key_test.xdc"

@'
create_project -in_memory -part xc7s75fgga484-1
read_verilog {key_test.v debounce.v lcd_ctrl.v}
read_xdc key_test.xdc
synth_design -top key_test -part xc7s75fgga484-1
opt_design
place_design
route_design
write_bitstream -force key_test.bit
'@ | Set-Content -Encoding ascii "$work\build.tcl"

Push-Location $work
& "$bin\vivado.bat" -mode batch -nojournal -source build.tcl
$code = $LASTEXITCODE
Pop-Location
if ($code -eq 0) {
    Copy-Item "$work\key_test.bit" "$root\key_test.bit" -Force
    "`n비트스트림: $root\key_test.bit"
}
exit $code
