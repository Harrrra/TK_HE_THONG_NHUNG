set_property -dict {PACKAGE_PIN D9 IOSTANDARD LVCMOS33} [get_ports btn_in_0]
set_property -dict {PACKAGE_PIN C9 IOSTANDARD LVCMOS33} [get_ports btn_out_0]

set_property -dict {PACKAGE_PIN H5  IOSTANDARD LVCMOS33} [get_ports {count_0[0]}]
set_property -dict {PACKAGE_PIN J5  IOSTANDARD LVCMOS33} [get_ports {count_0[1]}]
set_property -dict {PACKAGE_PIN T9  IOSTANDARD LVCMOS33} [get_ports {count_0[2]}]
set_property -dict {PACKAGE_PIN T10 IOSTANDARD LVCMOS33} [get_ports {count_0[3]}]

set_property -dict {PACKAGE_PIN G6 IOSTANDARD LVCMOS33} [get_ports full_0]
set_property -dict {PACKAGE_PIN F6 IOSTANDARD LVCMOS33} [get_ports empty_0]