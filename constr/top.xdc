# HBE-Combo II-DLD / xc7s75fgga484-1 (핀 번호: 0_Xilinx S7 Pin Map.xlsx)

# 클럭 1MHz (top의 CLK_HZ와 보드 클럭 스위치를 맞출 것)
set_property PACKAGE_PIN B6 [get_ports clk]
create_clock -period 1000.000 -name clk [get_ports clk]

# DIP1 = 리셋, DIP2 = 시작
set_property PACKAGE_PIN Y1 [get_ports dip_rst]
set_property PACKAGE_PIN W3 [get_ports dip_start]
# DIP3 = 룰렛 영점 맞추기 모드
set_property PACKAGE_PIN U2 [get_ports dip_setup]

# 키패드 KEY01~KEY12
set_property PACKAGE_PIN K4 [get_ports {key[0]}]
set_property PACKAGE_PIN N8 [get_ports {key[1]}]
set_property PACKAGE_PIN N4 [get_ports {key[2]}]
set_property PACKAGE_PIN N1 [get_ports {key[3]}]
set_property PACKAGE_PIN P6 [get_ports {key[4]}]
set_property PACKAGE_PIN N6 [get_ports {key[5]}]
set_property PACKAGE_PIN L5 [get_ports {key[6]}]
set_property PACKAGE_PIN J2 [get_ports {key[7]}]
set_property PACKAGE_PIN K2 [get_ports {key[8]}]
set_property PACKAGE_PIN L7 [get_ports {key[9]}]
set_property PACKAGE_PIN L1 [get_ports {key[10]}]
set_property PACKAGE_PIN K6 [get_ports {key[11]}]

# 8자리 7-segment (a~g, dp / S0~S7)
set_property PACKAGE_PIN F1 [get_ports {seg_data[0]}]
set_property PACKAGE_PIN F5 [get_ports {seg_data[1]}]
set_property PACKAGE_PIN E2 [get_ports {seg_data[2]}]
set_property PACKAGE_PIN E4 [get_ports {seg_data[3]}]
set_property PACKAGE_PIN J1 [get_ports {seg_data[4]}]
set_property PACKAGE_PIN J3 [get_ports {seg_data[5]}]
set_property PACKAGE_PIN J7 [get_ports {seg_data[6]}]
set_property PACKAGE_PIN H2 [get_ports {seg_data[7]}]
set_property PACKAGE_PIN H4 [get_ports {seg_com[0]}]
set_property PACKAGE_PIN H6 [get_ports {seg_com[1]}]
set_property PACKAGE_PIN G1 [get_ports {seg_com[2]}]
set_property PACKAGE_PIN G3 [get_ports {seg_com[3]}]
set_property PACKAGE_PIN L6 [get_ports {seg_com[4]}]
set_property PACKAGE_PIN K1 [get_ports {seg_com[5]}]
set_property PACKAGE_PIN K3 [get_ports {seg_com[6]}]
set_property PACKAGE_PIN K5 [get_ports {seg_com[7]}]

# 문자 LCD
set_property PACKAGE_PIN A6 [get_ports lcd_e]
set_property PACKAGE_PIN G6 [get_ports lcd_rs]
set_property PACKAGE_PIN D6 [get_ports lcd_rw]
set_property PACKAGE_PIN A4 [get_ports {lcd_data[0]}]
set_property PACKAGE_PIN B2 [get_ports {lcd_data[1]}]
set_property PACKAGE_PIN C3 [get_ports {lcd_data[2]}]
set_property PACKAGE_PIN D4 [get_ports {lcd_data[3]}]
set_property PACKAGE_PIN A2 [get_ports {lcd_data[4]}]
set_property PACKAGE_PIN C5 [get_ports {lcd_data[5]}]
set_property PACKAGE_PIN C1 [get_ports {lcd_data[6]}]
set_property PACKAGE_PIN D1 [get_ports {lcd_data[7]}]

# 스텝모터 A, B, /A, /B
set_property PACKAGE_PIN Y20  [get_ports {stepmotor[0]}]
set_property PACKAGE_PIN Y22  [get_ports {stepmotor[1]}]
set_property PACKAGE_PIN AA20 [get_ports {stepmotor[2]}]
set_property PACKAGE_PIN AA21 [get_ports {stepmotor[3]}]

# 서보모터, 피에조
set_property PACKAGE_PIN AA22 [get_ports servo]
set_property PACKAGE_PIN Y21  [get_ports piezo]

# Full color LED 1~4
set_property PACKAGE_PIN T2 [get_ports {fled_r[0]}]
set_property PACKAGE_PIN U1 [get_ports {fled_r[1]}]
set_property PACKAGE_PIN P2 [get_ports {fled_r[2]}]
set_property PACKAGE_PIN R3 [get_ports {fled_r[3]}]
set_property PACKAGE_PIN U5 [get_ports {fled_g[0]}]
set_property PACKAGE_PIN V1 [get_ports {fled_g[1]}]
set_property PACKAGE_PIN R7 [get_ports {fled_g[2]}]
set_property PACKAGE_PIN T6 [get_ports {fled_g[3]}]
set_property PACKAGE_PIN U3 [get_ports {fled_b[0]}]
set_property PACKAGE_PIN W2 [get_ports {fled_b[1]}]
set_property PACKAGE_PIN R5 [get_ports {fled_b[2]}]
set_property PACKAGE_PIN T3 [get_ports {fled_b[3]}]

# LED D1~D8
set_property PACKAGE_PIN L4 [get_ports {led[0]}]
set_property PACKAGE_PIN M4 [get_ports {led[1]}]
set_property PACKAGE_PIN M2 [get_ports {led[2]}]
set_property PACKAGE_PIN N7 [get_ports {led[3]}]
set_property PACKAGE_PIN M7 [get_ports {led[4]}]
set_property PACKAGE_PIN M3 [get_ports {led[5]}]
set_property PACKAGE_PIN M1 [get_ports {led[6]}]
set_property PACKAGE_PIN N5 [get_ports {led[7]}]

set_property IOSTANDARD LVCMOS33 [get_ports *]

# 사람이 조작하는 입력과 눈·귀로 보는 출력은 타이밍 분석에서 제외
set_false_path -from [get_ports {dip_rst dip_start key[*]}]
set_false_path -to   [all_outputs]

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
