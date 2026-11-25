# Architecture

## Overall Architecture

The design follows the **Raw Implementation** described in Chapter 7 of Bilgin's dissertation. It adopts a byte-serial architecture in which a single TI S-box is shared between the round transformations and the key schedule.

Linear operations outside the S-box are performed using two Boolean shares, while nonlinear operations inside the S-box use a larger number of shares.

### AES Core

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

AddRoundKey, ShiftRows, and MixColumns are performed on two shares. Before the S-box operation, the number of shares is increased from two to four. The three output shares of the S-box are subsequently reduced to two shares before being stored in the State Array.

The auxiliary registers `P0` and `P3` are used for share expansion and reduction, respectively, and are shared with the Key Array.

For the register organization and data movement, refer to **Figure 7.2 and Section 7.2.1 (pp. 107–108)** of the dissertation.

#### Key Array

The Key Array has the same storage size as the State Array, consisting of sixteen 16-bit registers that hold two shares of the round key.

The round key is supplied to the State Array byte by byte. The key schedule is performed using the same TI S-box as the round transformations, eliminating the need for a dedicated S-box for key expansion.

Share expansion and reduction are performed using the shared auxiliary registers `P0` and `P3`. The round constant (Rcon) is XORed into one of the shares.

For the register organization and key scheduling mechanism, refer to **Figure 7.3 and Section 7.2.1 (pp. 108–109)** of the dissertation.

#### Round Scheduling

Each round is executed in 23 clock cycles. The round transformations and key schedule are overlapped to efficiently utilize the shared S-box.

| Operation | Clock cycles |
|---|---|
| AddRoundKey | 1–16 |
| State S-box input | 1–16 |
| State S-box output | 3–18 |
| ShiftRows | 19 |
| MixColumns | 20–23 |
| Key schedule S-box input | 18–21 |
| Key schedule S-box output | 20–23 |

The MixColumns operation is omitted in the final round. Including the additional 16 clock cycles for the final AddRoundKey and ciphertext output, the AES core requires 246 clock cycles per encryption:

23 × 10 + 16 = 246 clock cycles.

This does not include the overhead of random number generation or the external interface.

The following timing diagram illustrates the data flow, S-box scheduling, share transitions, and control signals within one round.

![Round Timing Diagram](timing_chart.png)

For further details on the round scheduling and control signals, refer to **Section 7.2.1 (pp. 106–109)** of the dissertation.

### TI S-box

The TI S-box follows the tower-field architecture illustrated in Figure 7.4 of the dissertation.

Unlike the conventional tower-field approach that further decomposes nonlinear operations into GF(2²), this architecture performs shared multiplication and inversion directly over GF(2⁴), reducing the S-box computation to three clock cycles.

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

The affine constant `0x63` is applied separately. The transformation matrices and corresponding RTL expressions are generated using `linear_mapping_canright.py`.

The shared multiplication and inversion over GF(2⁴) follow Section 7.2.2 and Appendix B.2 of Bilgin's dissertation.

### Randomness and Sharing

#### Randomness Requirements

The AES core requires 512 bits for initial sharing and 44 bits per clock cycle during encryption.

| Purpose | Random bits |
|---|---:|
| Initial plaintext sharing (4 shares) | 384 |
| Initial key sharing (2 shares) | 128 |
| **Total initialization** | **512** |
| Re-sharing | 24 |
| S-box Phase 1 re-masking | 8 |
| S-box Phase 2 re-masking | 12 |
| **Total per execution cycle** | **44** |

The re-sharing and re-masking schemes follow Sections 7.2.1 and 7.2.2 of Bilgin's dissertation.

#### Random Number Generation

The current implementation uses a 64-bit Linear Feedback Shift Register (LFSR) with a 44-bit output. The 64-bit seed can be configured externally while the design is idle. Unless explicitly reseeded, the LFSR retains its state between encryption operations.

**Security Note:** The LFSR is intended for experimental use and does not provide independent, cryptographically secure random values. For security-critical applications, replace the LFSR with a suitable random number generator that satisfies the randomness requirements of the TI scheme.

#### Randomness Precomputation

All random values are precomputed before AES execution.

| Purpose | Generated bits | Clock cycles |
|---|---:|---:|
| Initialization | 528 (512 used) | 12 |
| Runtime randomness | 44 × 246 = 10,824 | 246 |
| **Total** | **11,352** | **258** |

The initialization masks are stored in registers, while the runtime random values are buffered in block RAM (BRAM).

During AES execution, the LFSR is disabled, and the precomputed random values are supplied to the AES core sequentially. This separates LFSR switching activity from AES execution.