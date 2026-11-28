# File: tb_golden_linearmapping.py
# Created Date: 2026-10-22 16:09:03
# Author: Masaki Morita
# Email: masaki-m545@g.ecc.u-tokyo.ac.jp
# -----
# Last Modified: Wed Nov 25 2026
# Modified By: Masaki Morita

import numpy as np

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


def matmul_byte(matrix, x):
    # Matrix/vector order:
    # [bit7 bit6 bit5 bit4 bit3 bit2 bit1 bit0]^T
    v = np.array(
        [(x >> i) & 1 for i in range(7, -1, -1)],
        dtype=np.uint8,
    )

    y = (matrix @ v) % 2

    value = 0
    for bit in y:
        value = (value << 1) | int(bit)

    return value


# Canright X matrix
X = np.array(
    [
        [0, 0, 0, 1, 0, 0, 1, 0],
        [1, 1, 1, 0, 1, 0, 1, 1],
        [1, 1, 1, 0, 1, 1, 0, 1],
        [0, 1, 0, 0, 0, 0, 1, 0],
        [0, 1, 1, 1, 1, 1, 1, 0],
        [1, 0, 1, 1, 0, 0, 1, 0],
        [0, 0, 1, 0, 0, 0, 1, 0],
        [0, 0, 0, 0, 0, 1, 0, 0],
    ],
    dtype=np.uint8,
)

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
        
assert matmul_byte(M, 0x00) == 0x00
assert (matmul_byte(M, 0x00) ^ 0x63) == 0x63

# LinearMap implements X^-1
inv_x = gf2_inverse(X)


# Generate Verilog golden table
print("// GF24LinearMap golden: X^-1")

for x in range(256):
    y = matmul_byte(inv_x, x)

    print(
        f"8'h{x:02X}: expected = 8'h{y:02X};"
    )
    
print("// GF24InvLinearMap golden: MX")
MX = (M @ X) % 2

for x in range(256):
    y = matmul_byte(MX, x)
    print(f"8'h{x:02X}: expected = 8'h{y:02X};")