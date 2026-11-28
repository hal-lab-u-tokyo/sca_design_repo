# File: tb_golden_sbox.py
# Created Date: 2026-10-05 15:44:57
# Author: Masaki Morita
# Email: masaki-m545@g.ecc.u-tokyo.ac.jp
# -----
# Last Modified: Tue Oct 06 2026
# Modified By: Masaki Morita

# GF(2^8) arithmetic for AES
# Irreducible polynomial:
#   x^8 + x^4 + x^3 + x + 1 = 0x11B

def gf_mul(a, b):
    result = 0

    for _ in range(8):
        if b & 1:
            result ^= a

        carry = a & 0x80
        a = (a << 1) & 0xFF

        if carry:
            a ^= 0x1B

        b >>= 1

    return result


def gf_pow(a, n):
    result = 1

    while n:
        if n & 1:
            result = gf_mul(result, a)

        a = gf_mul(a, a)
        n >>= 1

    return result


def gf_inv(a):
    # AES defines inverse of 0 as 0 for the S-box construction
    if a == 0:
        return 0

    # In GF(2^8):
    # a^-1 = a^(2^8 - 2) = a^254
    return gf_pow(a, 254)

def affine(x):
    y = 0

    for i in range(8):
        bit = (
            ((x >> i) & 1)
            ^ ((x >> ((i + 4) % 8)) & 1)
            ^ ((x >> ((i + 5) % 8)) & 1)
            ^ ((x >> ((i + 6) % 8)) & 1)
            ^ ((x >> ((i + 7) % 8)) & 1)
            ^ ((0x63 >> i) & 1)
        )

        y |= bit << i

    return y


# ============================================================
# AES S-box
# ============================================================

def aes_sbox(x):
    return affine(gf_inv(x))

assert aes_sbox(0x00) == 0x63
assert aes_sbox(0x01) == 0x7C
assert aes_sbox(0x53) == 0xED
assert aes_sbox(0xFF) == 0x16

print("// AES S-box golden values")
print("// Generated from GF(2^8) inversion + AES affine transformation")
print()

for x in range(256):
    y = aes_sbox(x)

    print(
        f"8'h{x:02X}: aes_sbox = 8'h{y:02X};"
    )