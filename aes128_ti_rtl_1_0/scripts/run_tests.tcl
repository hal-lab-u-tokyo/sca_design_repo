# File: run_tests.tcl
# Created Date: 2026-10-01 17:23:48
# Author: Masaki Morita
# Email: masaki-m545@g.ecc.u-tokyo.ac.jp
# -----
# Last Modified: Tue Nov 24 2026
# Modified By: Masaki Morita

# ------------------------------------------------------------
# Open project if necessary
# ------------------------------------------------------------

set repo_root [file normalize [file join [file dirname [info script]] ..]]
set project_file [file join $repo_root build vivado ti_aes128_rtl.xpr]

if {[current_project -quiet] eq ""} {
    if {![file exists $project_file]} {
        error "Project not found. Run scripts/create_project.tcl first."
    }

    open_project $project_file
}
set simset sim_1

# ============================================================
# Run selected TI testbenches
# ============================================================

set passed {}
set failed {}
set errors {}

# ------------------------------------------------------------
# Testbenches to run
# ------------------------------------------------------------

set testbenches {
    tb_Cubic5to5
    tb_Product4to3
    tb_Product5to5
    tb_Linear5to5
    tb_LinearMap
    tb_InvLinearMap
    tb_GF24SquareScale
    tb_GF24MultiplierTI_correctness
    tb_GF24MultiplierTI_noncompleteness
    tb_GF24MultiplierTI_uniformity
    tb_GF24InverterTI_correctness
    tb_GF24InverterTI_noncompleteness
    tb_GF24InverterTI_uniformity
    tb_SBoxTI_correctness
    tb_SBoxTI_uniformity_phase2
    tb_SBoxTI_uniformity_phase3
    tb_AES_KnownAnswerTest
    tb_top
    tb_aes128_ti_axi
}


# ------------------------------------------------------------
# Project information
# ------------------------------------------------------------

set project_dir  [get_property DIRECTORY [current_project]]
set project_name [get_property NAME [current_project]]

set sim_dir [file join \
    $project_dir \
    "${project_name}.sim" \
    $simset \
    "behav" \
    "xsim"]

puts ""
puts "Simulation directory:"
puts "  $sim_dir"

puts ""
puts "========================================"
puts "Selected [llength $testbenches] testbenches"
puts "========================================"

foreach tb $testbenches {
    puts "  $tb"
}

# ------------------------------------------------------------
# Run each testbench
# ------------------------------------------------------------

foreach tb $testbenches {

    puts ""
    puts "========================================"
    puts "RUNNING: $tb"
    puts "========================================"

    # Close previous simulation if one is still open.
    catch {close_sim}

    # --------------------------------------------------------
    # Check that the testbench exists
    # --------------------------------------------------------

    set tb_file [get_files -quiet "${tb}.v"]

    if {[llength $tb_file] == 0} {

        puts "RESULT: ERROR"
        puts "  Testbench file not found: ${tb}.v"

        lappend errors $tb
        continue
    }

    # --------------------------------------------------------
    # Set simulation top
    # --------------------------------------------------------

    set_property top $tb [get_filesets $simset]

    reset_simulation $simset

    # --------------------------------------------------------
    # Result file
    #
    # Each testbench must write either:
    #
    #   PASS
    #
    # or:
    #
    #   FAIL
    #
    # to test_result.txt.
    # --------------------------------------------------------

    set result_file [file join $sim_dir "test_result.txt"]

    # Remove the result of the previous test.
    if {[file exists $result_file]} {
        file delete -force $result_file
    }

    # --------------------------------------------------------
    # Launch XSim
    # --------------------------------------------------------

    if {[catch {
        launch_simulation -simset $simset -mode behavioral
    } err]} {

        puts "RESULT: ERROR"
        puts "  Simulation launch failed:"
        puts "  $err"

        lappend errors $tb

        catch {close_sim}
        continue
    }

    # --------------------------------------------------------
    # Run simulation until the testbench calls $finish
    # --------------------------------------------------------

    if {[catch {
        run all
    } err]} {

        puts "RESULT: ERROR"
        puts "  Simulation run failed:"
        puts "  $err"

        lappend errors $tb

        catch {close_sim}
        continue
    }

    # --------------------------------------------------------
    # Read test result
    # --------------------------------------------------------

    if {![file exists $result_file]} {

        puts "RESULT: ERROR"
        puts "  Test result file was not created:"
        puts "  $result_file"
        puts "  Check that the testbench writes test_result.txt."

        lappend errors $tb

    } else {

        set fp [open $result_file r]
        set result [string trim [read $fp]]
        close $fp

        # ----------------------------------------------------
        # PASS / FAIL
        # ----------------------------------------------------

        if {$result eq "PASS"} {

            puts "RESULT: PASS"
            lappend passed $tb

        } elseif {$result eq "FAIL"} {

            puts "RESULT: FAIL"
            lappend failed $tb

        } else {

            puts "RESULT: ERROR"
            puts "  Invalid contents in test_result.txt:"
            puts "  \"$result\""

            lappend errors $tb
        }
    }

    # --------------------------------------------------------
    # Close current simulation before next testbench
    # --------------------------------------------------------

    catch {close_sim}
}

# ------------------------------------------------------------
# Summary
# ------------------------------------------------------------

proc print_summary {passed failed errors testbenches} {

    set summary "\n"
    append summary "============================================================\n"
    append summary " TEST SUMMARY\n"
    append summary "============================================================\n"

    foreach tb $passed {
        append summary [format "  %-45s PASS\n" $tb]
    }

    foreach tb $failed {
        append summary [format "  %-45s FAIL\n" $tb]
    }

    foreach tb $errors {
        append summary [format "  %-45s ERROR\n" $tb]
    }

    append summary "------------------------------------------------------------\n"
    append summary [format \
        "  %d passed, %d failed, %d errors / %d tests\n" \
        [llength $passed] \
        [llength $failed] \
        [llength $errors] \
        [llength $testbenches]]
    append summary "============================================================"

    puts $summary
}

print_summary $passed $failed $errors $testbenches

if {[llength $failed] > 0 || [llength $errors] > 0} {
    error "One or more testbenches failed."
}