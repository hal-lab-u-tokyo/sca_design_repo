# Architecture

## Overall Architecture

The design follows the **Raw Implementation** described in Chapter 7 of Bilgin's dissertation. It adopts a byte-serial architecture in which a single TI S-box is shared between the round transformations and the key schedule.

Linear operations outside the S-box are performed using two Boolean shares, while nonlinear operations inside the S-box use a larger number of shares.

### AES Core

`AES128_TI_Core` contains `StateArray`, `KeyArray`, one `SBox_TI`, and one `Mixcolumns` instance. The `aes128_ti_top` wrapper precomputes and supplies randomness.

The overall AES architecture is illustrated in Figure 7.1 of the dissertation (Section 7.2.1, p. 106).

| Parameter | Specification |
|---|---|
| Algorithm | AES-128 encryption |
| Architecture | Byte-serial |
| Masking order | First-order TI |
| State shares | 2 |
| Key shares | 2 |
| S-box instances | 1 |
| MixColumns instances | 1 (column-wise, two shares in parallel) |
| Clock cycles per round | 23 |
| Clock cycles per encryption | 246 |

#### State Array

The State Array consists of sixteen 16-bit registers arranged in a 4 × 4 matrix. Each register holds two 8-bit shares of a state byte, resulting in a total storage size of 256 bits.

AddRoundKey, ShiftRows, and MixColumns are performed on two shares. The S-box has four input shares; the first-byte exception is noted under Round Scheduling. The first two S-box output shares are stored in the State Array; the third is delayed by `p3_reg` and XORed into the second stored share one cycle later, completing the reduction to two shares.

The auxiliary registers `P0` (`p0_reg`, 16 bits) and `P3` (`p3_reg`, 8 bits) are used for share expansion and reduction, respectively, and are shared with the Key Array.

For the register organization and data movement, refer to **Figure 7.2 and Section 7.2.1 (pp. 107–108)** of the dissertation.

#### Key Array

The Key Array has the same storage size as the State Array, consisting of sixteen 16-bit registers that hold two shares of the round key.

The round key is supplied to the State Array byte by byte. The key schedule is performed using the same TI S-box as the round transformations, eliminating the need for a dedicated S-box for key expansion.

Share expansion and reduction are performed using the shared auxiliary registers `P0` and `P3`. The round constant (Rcon) is XORed into one of the shares.

For the register organization and key scheduling mechanism, refer to **Figure 7.3 and Section 7.2.1 (pp. 108–109)** of the dissertation.

#### Round Scheduling

Each round is executed in 23 clock cycles (`cycle_counter` = 0–22; cycle numbers below are one-based). The round transformations and key schedule are overlapped to efficiently utilize the shared S-box.

| Operation | Clock cycles |
|---|---|
| AddRoundKey | 1–16 |
| State S-box input | 1–16 |
| State S-box output | 3–18 |
| State share reduction using `p3_reg` (`sig2`) | 4–19 |
| ShiftRows | 19 |
| MixColumns | 20–23 |
| Key schedule S-box input | 18–21 |
| Key schedule S-box output | 20–23 |

The MixColumns operation is disabled in the final round, but its four scheduled cycles are retained. Including the additional 16 clock cycles for the final AddRoundKey and ciphertext output, the AES core requires 246 clock cycles per encryption:

23 × 10 + 16 = 246 clock cycles.

This counts the 246 active core cycles after the start request is accepted, ending when `o_ciphertext_valid` is asserted. It does not include the overhead of random number generation or the external interface.

The following timing diagram illustrates the data flow, S-box scheduling, and share transitions within a steady-state round.

![Round Timing Diagram](timing_chart.png)

The diagram contains outdated control labels and intervals: in RTL, `sig1` is high in cycles 1–16, and `sendkeytosbox_en` is high in cycles 18–21, matching `sig5`. The diagram's `normal_shift_en` corresponds to `state_normalshift_en` (cycles 1–18), and `keytofourshare_en` corresponds to `k13_shift_en` (cycles 17–21). `key_normalshift_en` is high in cycles 1–16, and `reckeyfromsbox_en` is high in cycles 20–23. The diagram's cycle-23 re-sharing of `Next State0` is absent from the RTL: `p0_reg` is zero at the start of each subsequent round, so `sb_in3` and `sb_in4` are zero for its first state byte.

In the initial round, plaintext is supplied directly as four shares; the final round disables MixColumns, and the output round lasts only 16 cycles.

For further details on the round scheduling and control signals, refer to **Section 7.2.1 (pp. 106–109)** of the dissertation.

### TI S-box

The TI S-box follows the tower-field architecture illustrated in Figure 7.4 of the dissertation.

Unlike the conventional tower-field approach that further decomposes nonlinear operations into GF(2²), this architecture performs shared multiplication and inversion directly over GF(2⁴), using three combinational phases with two intervening pipeline registers. An input in cycle 1 produces the S-box output in cycle 3; `p3_reg` delays the third output share for reduction in cycle 4.

The S-box takes four 8-bit input shares and produces three 8-bit output shares. It is divided into three pipeline phases, separated by two 56-bit pipeline registers, `P1` and `P2`.

| Phase | Main operations |
|---|---|
| Phase 1 | Linear mapping, GF(2⁴) square scaling, and multiplication |
| Phase 2 | GF(2⁴) inversion |
| Phase 3 | GF(2⁴) multiplication and inverse linear mapping |

The GF(2⁴) multipliers use four input shares and three output shares, while the GF(2⁴) inverter uses five input and five output shares.

Additional randomness is introduced between the pipeline phases to maintain uniformity when combining shared functions and changing the number of shares.

For the detailed S-box architecture and design rationale, refer to **Figure 7.4 and Section 7.2.2 (pp. 110–112)** of the dissertation.

The underlying arithmetic, sharing schemes, and randomness requirements are described in the following Implementation section.


## Implementation

### Composite Field Arithmetic

The basis transformation follows Canright's *A Very Compact S-Box for AES* (2005).

Let \(X\) be Canright's basis transformation matrix and \(M\) be the linear part of the AES affine transformation.

| RTL Module | Transformation |
|---|---|
| `GF24LinearMap` | \(X^{-1}\) |
| `GF24InvLinearMap` | \(MX\) |

The affine constant `0x63` is XORed only into `out1` in `SBox_TI`; `GF24InvLinearMap` already includes the linear part of the affine transformation. The transformation matrices and corresponding RTL expressions are generated using `linear_mapping_canright.py`.

The shared multiplication and inversion over GF(2⁴) follow Section 7.2.2 and Appendix B.2 of Bilgin's dissertation.

### Randomness and Sharing

#### Randomness Requirements

The RTL uses 512 bits for initial sharing. Bilgin's raw implementation requires 44 fresh random bits per S-box operation, including input share expansion. The RTL supplies a fixed 44-bit word on every active core cycle, including cycles without a useful S-box input; this is a supply width, not a minimum fresh-randomness requirement for every cycle.

| Purpose | Random bits |
|---|---:|
| Initial plaintext sharing (4 shares) | 384 |
| Initial key sharing (2 shares) | 128 |
| **Total initialization** | **512** |
| Re-sharing (`mask1`, `mask2`, `mask3`) | 24 |
| S-box Phase 1 re-masking (`r1`, `r2`) | 8 |
| S-box Phase 2 re-masking (`r3`, `r4`, `r5`) | 12 |
| **Runtime supply width** | **44** |

`aes128_ti_top` connects `runtime_word[19:0]` to `i_random` (the five 4-bit S-box masks), and bits `[27:20]`, `[35:28]`, and `[43:36]` to `mask1`, `mask2`, and `mask3`, respectively. The masks serve different bytes in the pipeline in the same cycle.

The re-sharing and re-masking schemes follow Sections 7.2.1 and 7.2.2 of Bilgin's dissertation.

#### Random Number Generation

The `RNG` module uses a 64-bit Linear Feedback Shift Register (LFSR), with `random_word = state[43:0]`. On each enabled clock edge, it updates to `{state[62:0], state[63] ^ state[62] ^ state[60] ^ state[59]}`.

The `aes128_ti_top` wrapper accepts the 64-bit `seed` when `seed_valid` is high in `IDLE`; a simultaneous `start` is not accepted. Reset or an all-zero seed selects `64'hD3A5_9C71_6F20_B84E`. Seed loading takes priority over state advancement. Otherwise, the LFSR advances only during `FILL` and holds its state between encryption operations.

**Security Note:** The LFSR is intended for experimental use and does not provide independent, cryptographically secure random values. For security-critical applications, replace the LFSR with a suitable random number generator that satisfies the randomness requirements of the TI scheme.

#### Randomness Precomputation

The `aes128_ti_top` wrapper precomputes all supplied random words during `FILL` before AES execution. The counts below describe this RTL's fixed precomputation, not the dissertation's per-S-box randomness requirement.

| Purpose | Generated bits | Clock cycles |
|---|---:|---:|
| Initialization | 528 (512 used) | 12 |
| Runtime randomness | 44 × 246 = 10,824 | 246 |
| **Total** | **11,352** | **258** |

The initialization words are stored in the 528-bit `init_buffer`; only `[511:0]` is supplied to the core, leaving 16 bits unused. The 246 runtime words are stored in `runtime_mem`, a 246 × 44-bit array with a block-RAM inference attribute (`ram_style = "block"`).

The FSM proceeds through `IDLE`, `FILL`, `LAUNCH`, and `RUN`. The synchronous RAM read prefetches word 0 during `LAUNCH` and supplies words 0–245 through `runtime_word` during the 246 active core cycles. During `LAUNCH` and `RUN`, the LFSR update enable is low and seed loading is blocked, so its state is held. This separates LFSR switching activity from AES execution.
