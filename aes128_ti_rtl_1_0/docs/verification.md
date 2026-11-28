# Verification

This document describes the tests in `tb/` and `scripts/` for the implementation in `hdl/`.

## Threshold Implementation Verification

Shared GF(2⁴) multiplication and inversion implement the nonlinear operations inside `SBox_TI`. Their correctness, non-completeness, and uniformity are checked separately. For the TI conditions and constructions, refer to Chapter 7 and Appendix B.2 of Bilgin's dissertation, *Threshold Implementations as Countermeasure Against Higher-Order Differential Power Analysis* (2015).

### Correctness

Output shares are XORed and compared with the unshared function.

- `Linear5to5`, `Product4to3`, `Product5to5`, and `Cubic5to5` are tested exhaustively over 32, 256, 1,024, and 32,768 shared-input combinations, respectively.
- `GF24MultiplierTI` covers all 256 unshared operand pairs with 100 random sharings each. `GF24InverterTI` covers all 16 inputs with 100 random sharings each. References are the unshared modules in `tb/reference/`.
- `SBox_TI` covers all 256 input bytes with 100 random sharing/mask trials each, comparing the recombined output with an embedded AES S-box table.
- `AES128_TI_Core` uses three known-answer vectors under four mask modes: zero, two fixed patterns, and changing pseudorandom masks.

The GF and S-box tests sample sharings; AES known-answer tests check functional behavior, not TI security.

### Non-completeness

The two `*_noncompleteness.v` tests use 1,000 random input contexts for `GF24MultiplierTI` and `GF24InverterTI`. Each input bit is toggled to observe output-bit dependencies. PASS requires each output bit to omit at least one observed share dependency per input coordinate.

These sampled checks do not prove independence or establish a commonly omitted input share across an entire output share. There is no dedicated S-box or full-AES non-completeness test.

### Uniformity

| Testbench | Input domain | PASS condition |
|---|---|---|
| `tb_GF24MultiplierTI_uniformity.v` | All 2²⁴ sharings for operands `0x5`, `0xA` | Each of 256 output-share pairs occurs 65,536 times; recombination is constant |
| `tb_GF24InverterTI_uniformity.v` | All 2¹⁶ sharings for input `0x5` | Each four-share output tuple occurs once; recombination matches the reference |
| `tb_SBoxTI_uniformity_phase2.v` | 256 representatives for AES input `0x53` × all `r1`/`r2` values | 65,536 distinct inverter-input sharings, without duplicates |
| `tb_SBoxTI_uniformity_phase3.v` | Per upper/lower operand: 4,096 representatives for `0x53` × all `r3`/`r4`/`r5` values; `r1 = r2 = 0` | 2²⁴ cases yield 2²⁰ recorded states, each 16 times; 256 new states per representative, without histogram/overflow errors |

GF tests exhaust sharings only for fixed unshared inputs. S-box tests cover selected interfaces and representatives. Phase 3 records the first three shares of each operand and the re-masked inverse separately for upper/inverse and lower/inverse pairs; it checks re-masking coverage, not full joint uniformity.

There is no complete S-box output or pipeline joint-uniformity test, or dedicated uniformity test for the individual product, cubic, and linear components. RTL tests do not guarantee post-synthesis TI properties or hardware side-channel resistance.

## Testbenches

| Testbench filename | Target module | Verification purpose |
|---|---|---|
| `tb_Cubic5to5.v` | `Cubic5to5` | Exhaustive cubic recombination |
| `tb_Product4to3.v` | `Product4to3` | Exhaustive product recombination |
| `tb_Product5to5.v` | `Product5to5` | Exhaustive product recombination |
| `tb_Linear5to5.v` | `Linear5to5` | Exhaustive parity preservation |
| `tb_LinearMap.v` | `GF24LinearMap` | All 256 inputs against the basis-map table |
| `tb_InvLinearMap.v` | `GF24InvLinearMap` | All 256 inputs against the inverse-map/affine-linear table |
| `tb_GF24SquareScale.v` | `GF24SquareScale` | All 16 inputs against the square-scale table |
| `tb_GF24Inverter.v` | Reference `GF24Inverter`, `GF24Multiplier` | All 16 inputs: zero inversion and nonzero inverse products (`0xF`) |
| `tb_GF24MultiplierTI_correctness.v` | `GF24MultiplierTI` | Recombined product against reference |
| `tb_GF24MultiplierTI_noncompleteness.v` | `GF24MultiplierTI` | Sampled dependency checks |
| `tb_GF24MultiplierTI_uniformity.v` | `GF24MultiplierTI` | Output-sharing histogram |
| `tb_GF24InverterTI_correctness.v` | `GF24InverterTI` | Recombined inverse against reference |
| `tb_GF24InverterTI_noncompleteness.v` | `GF24InverterTI` | Sampled dependency checks |
| `tb_GF24InverterTI_uniformity.v` | `GF24InverterTI` | Output-sharing histogram |
| `tb_SBoxTI_correctness.v` | `SBox_TI` | Masked operation against AES S-box table |
| `tb_SBoxTI_uniformity_phase2.v` | `SBox_TI` inverter inputs | Representative-based interface coverage |
| `tb_SBoxTI_uniformity_phase3.v` | `SBox_TI` multiplier inputs | Re-masking coverage |
| `tb_AES_KnownAnswerTest.v` | `AES128_TI_Core` | Three vectors × four mask modes; timeout checks |
| `tb_top.v` | `aes128_ti_top` | AES known answer, 258-cycle fill, buffer contents, LFSR hold during RUN, and 246-cycle sequential supply |
| `tb_aes128_ti_axi.v` | `aes128_ti_rtl_v1_0` and AXI4-Lite slave | Protocol ordering/backpressure, strobes, request rejection, status, seed, trigger, reset, AES known answer, and cycle counts |

`StateArray`, `KeyArray`, `Mixcolumns`, and `RNG` are exercised through integration tests, without standalone testbenches.

## Golden Reference Generation

Run `python3 scripts/<filename>` from `aes128_ti_rtl_1_0/` for the printing scripts below. Only the two matrix scripts require NumPy; the others use Python 3 without third-party libraries.

| Script | Generated data / role | Corresponding tests |
|---|---|---|
| `linear_mapping_canright.py` | Matrices, RTL XOR expressions, and 256-entry mapping tables | `tb_LinearMap.v`, `tb_InvLinearMap.v` |
| `tb_golden_linearmapping.py` | 256-entry mapping tables | `tb_LinearMap.v`, `tb_InvLinearMap.v` |
| `tb_golden_SBoxTI_correctness.py` | 256-entry AES S-box table from GF(2⁸) inversion and affine transformation | `tb_SBoxTI_correctness.v` |
| `tb_golden_SBoxTI_uniformity.py` | Three representative-input `.mem` files; checks coverage, recombination, and Phase-1 algebraic consistency | S-box Phase-2/Phase-3 coverage tests |
| `GF24_multiplier.py` | Multiplication table, identity search, and squares; diagnostic only | No direct file consumer |

Mapping and S-box expected tables are embedded in the testbenches; printed output is not loaded automatically. The uniformity generator checks its Python model, not the TI conditions of the complete RTL. To regenerate its files:

```sh
cd tb/data
python3 ../../scripts/tb_golden_SBoxTI_uniformity.py
cd ../..
```

The supplied files contain 256 Phase-2 representatives and 4,096 representatives for each Phase-3 operand. With these files present, Python generation is not required before simulation.

## Running Tests

Use AMD Vivado and XSim behavioral simulation. From the workspace root, run the following commands; skip `create_project.tcl` if the project already exists:


From the design directory (aes128_ti_rtl_1_0/), run:
```sh
vivado -mode batch -source scripts/create_project.tcl
vivado -mode batch -source scripts/run_tests.tcl
```

Project creation registers the RTL, testbenches, reference modules, and `.mem` files in `build/vivado/ti_aes128_rtl.xpr`, using part `xc7k410tffg900-2`. Generate any missing `.mem` files before creation, or register them in the existing project.

The batch script runs 19 of the 20 testbenches listed above, excluding tb_GF24Inverter.v, which does not write test_result.txt. It does not generate data or run parameter variants; the AXI test defaults to `ENABLE_EXTERNAL_TRIGGER = 1`.

Check the console's per-test `RESULT` and final `TEST SUMMARY`. The script reads `PASS`/`FAIL` from `build/vivado/ti_aes128_rtl.sim/sim_1/behav/xsim/test_result.txt`, deleting the previous result before each test. Missing/invalid results or caught simulation failures are errors; any failure/error raises a Tcl error after the summary.

Uniformity tests enumerate millions of cases and may take substantial time. The batch script has no overall timeout.
