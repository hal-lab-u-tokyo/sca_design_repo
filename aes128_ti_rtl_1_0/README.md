# TI-Masked AES-128

## Overview

This project provides an RTL implementation of AES-128 using first-order Threshold Implementation (TI) masking to mitigate side-channel leakage.

The design is based on the first-order TI AES architecture presented in Begül Bilgin’s Ph.D. dissertation, *Threshold Implementations as Countermeasure Against Higher-Order Differential Power Analysis* (2015).

## Overall Architecture

The RTL follows the **Raw Implementation** described in Chapter 7, “First-Order Threshold Implementations of AES.”

Figure 7.1 provides an overview of the architecture, while Figures 7.2 and 7.3 provide further architectural details. 
Figure 7.4 illustrates the TI S-box architecture, which uses a tower-field approach with a three-stage pipeline.

For details of the RTL architecture and its correspondence to the dissertation, see [Architecture](docs/architecture.md).

## Simulation and Verification
Details are provided [here](/docs/verification.md).

## Hardware Integration

The design provides an AXI4-Lite interface for integration with an FPGA shell. 
The following repositories provide shells for the CW305, CW310, and SAKURA-X boards:

- [cw305-shell](https://github.com/hal-lab-u-tokyo/cw305-shell)
- [cw310-shell](https://github.com/lila-tsukuba/cw310-shell)
- [sakura-x-shell](https://github.com/hal-lab-u-tokyo/sakura-x-shell)

See the README in each repository for shell setup instructions. For the interface requirements of this design.

## References

1. B. Bilgin, *Threshold Implementations as Countermeasure Against Higher-Order Differential Power Analysis*, Ph.D. dissertation, KU Leuven, 2015.
2. D. Canright, *A Very Compact S-Box for AES*, CHES, 2005.