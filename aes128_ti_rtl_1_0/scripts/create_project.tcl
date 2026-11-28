# File: create_project.tcl
# Created Date: 2026-10-22 16:55:59
# Author: Masaki Morita
# Email: masaki-m545@g.ecc.u-tokyo.ac.jp
# -----
# Last Modified: Wed Nov 25 2026
# Modified By: Masaki Morita

set repo_root [file normalize [file join [file dirname [info script]] ..]]
set project_dir [file join $repo_root build vivado]

# Change this to your target FPGA part.
# set target_part "YOUR_FPGA_PART"
set target_part "xc7k410tffg900-2"

create_project ti_aes128_rtl $project_dir -part $target_part

# Register RTL files
add_files -fileset sources_1 [glob -nocomplain \
    [file join $repo_root hdl *.v]]

set_property top aes128_ti_top [get_filesets sources_1]

# Register testbenches
add_files -fileset sim_1 [glob -nocomplain \
    [file join $repo_root tb *.v]]

# Register memory initialization files
add_files -fileset sim_1 [glob -nocomplain \
    [file join $repo_root tb data *.mem]]

# Reference file for test benches
add_files -fileset sim_1 [glob -nocomplain \
    [file join $repo_root tb reference *.v]]

set_property top tb_top [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Vivado project created successfully."