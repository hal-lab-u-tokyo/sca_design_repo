# File: linear_mapping_canright.py
# Created Date: 2026-10-22 16:08:56
# Author: Masaki Morita
# Email: masaki-m545@g.ecc.u-tokyo.ac.jp
# -----
# Last Modified: Wed Nov 25 2026
# Modified By: Masaki Morita

import numpy as np

# Calculate the linear mapping for a very compact S-Box for AES
# Based on the mapping provided in the paper "A Compact S-Box for AES" by Canright.

def gf2_inverse(matrix: np.ndarray) -> np.ndarray:
    matrix = np.asarray(matrix, dtype=np.uint8) % 2

    if matrix.ndim != 2 or matrix.shape[0] != matrix.shape[1]:
        raise ValueError("matrix must be square")

    n = matrix.shape[0]

    augmented = np.concatenate(
        [matrix.copy(), np.eye(n, dtype=np.uint8)],
        axis=1,
    )

    # Gauss-Jordan elimination over GF(2)
    for col in range(n):
        pivot = None

        for row in range(col, n):
            if augmented[row, col] == 1:
                pivot = row
                break

        if pivot is None:
            raise ValueError("matrix is singular over GF(2)")

        if pivot != col:
            augmented[[col, pivot]] = augmented[[pivot, col]]

        for row in range(n):
            if row != col and augmented[row, col] == 1:
                augmented[row] ^= augmented[col]

    return augmented[:, n:]


X =np.array(
    [
    [0, 0, 0, 1, 0, 0, 1, 0],
    [1, 1, 1, 0, 1, 0, 1, 1],
    [1, 1, 1, 0, 1, 1, 0, 1],
    [0, 1, 0, 0, 0, 0, 1, 0],
    [0, 1, 1, 1, 1, 1, 1, 0],
    [1, 0, 1, 1, 0, 0, 1, 0],
    [0, 0, 1, 0, 0, 0, 1, 0],
    [0, 0, 0, 0, 0, 1, 0, 0]
    ],dtype=np.uint8
)

# ------------------------------------------------------------
# AES affine transformation
#
# y_i = x_i ^ x_(i+4) ^ x_(i+5) ^ x_(i+6) ^ x_(i+7)
#
# Matrix vector order:
# [x7 x6 x5 x4 x3 x2 x1 x0]^T
# ------------------------------------------------------------

M = np.zeros((8, 8), dtype=np.uint8)

for i in range(8):
    # AES bit indices
    input_bits = [
        i,
        (i + 4) % 8,
        (i + 5) % 8,
        (i + 6) % 8,
        (i + 7) % 8,
    ]

    # Matrix row/column order is MSB -> LSB
    row = 7 - i

    for bit in input_bits:
        col = 7 - bit
        M[row, col] = 1


INVX = gf2_inverse(X)
MX = (M @ X) % 2

print("X =")
print(X)

print("\nINVX =")
print(INVX)

print("\nM =")
print(M)

print("\nMX =")
print(MX)

print("\nX * INVX =")
print((X @ INVX) % 2)

# ------------------------------------------------------------
# GF24LinearMap
# AES -> composite field
# Uses INVX
# ------------------------------------------------------------

aes_input_names = [
    "aes_i[7]",
    "aes_i[6]",
    "aes_i[5]",
    "aes_i[4]",
    "aes_i[3]",
    "aes_i[2]",
    "aes_i[1]",
    "aes_i[0]",
]

print("// GF24LinearMap: AES -> composite field")

for row in range(8):
    terms = [
        aes_input_names[col]
        for col in range(8)
        if INVX[row, col]
    ]

    if row < 4:
        out_name = f"gamma1_o[{3 - row}]"
    else:
        out_name = f"gamma0_o[{7 - row}]"

    print(
        f"assign {out_name} = "
        + " ^ ".join(terms)
        + ";"
    )


# ------------------------------------------------------------
# GF24InvLinearMap
# composite field -> AES affine-linear output
# Uses MX = M * X
# AES affine constant 0x63 is NOT included
# ------------------------------------------------------------

gamma_input_names = [
    "gamma1_i[3]",
    "gamma1_i[2]",
    "gamma1_i[1]",
    "gamma1_i[0]",
    "gamma0_i[3]",
    "gamma0_i[2]",
    "gamma0_i[1]",
    "gamma0_i[0]",
]

print("\n// GF24InvLinearMap: composite field -> AES")

for row in range(8):
    terms = [
        gamma_input_names[col]
        for col in range(8)
        if MX[row, col]
    ]

    out_bit = 7 - row

    print(
        f"assign aes_o[{out_bit}] = "
        + " ^ ".join(terms)
        + ";"
    )


# ------------------------------------------------------------
# Generate golden values for Verilog testbenches
# ------------------------------------------------------------

def apply_matrix(matrix: np.ndarray, value: int) -> int:
    """Apply an 8x8 binary matrix to an 8-bit value."""
    bits = np.array(
        [(value >> i) & 1 for i in range(7, -1, -1)],
        dtype=np.uint8,
    )

    result = (matrix @ bits) % 2

    return sum(
        int(bit) << (7 - i)
        for i, bit in enumerate(result)
    )


def generate_golden(name: str, matrix: np.ndarray) -> None:
    print(f"\n// {name}")

    for value in range(256):
        expected = apply_matrix(matrix, value)

        print(
            f"8'h{value:02X}: expected = 8'h{expected:02X};"
        )


generate_golden("GF24LinearMap golden: INVX", INVX)
generate_golden("GF24InvLinearMap golden: MX", MX)