# File: GF24_multiplier.py
# Created Date: 2026-10-22 16:08:52
# Author: Masaki Morita
# Email: masaki-m545@g.ecc.u-tokyo.ac.jp
# -----
# Last Modified: Thu Oct 22 2026
# Modified By: Masaki Morita

def gf24_mul(a, b):
    """
    Bilgin Appendix B.2.1
    Input:
        a, b : 4-bit integer (0~15)

    Output:
        4-bit integer
    """

    # X is MSB, W is LSB
    X = (a >> 3) & 1
    Y = (a >> 2) & 1
    Z = (a >> 1) & 1
    W = (a >> 0) & 1

    K = (b >> 3) & 1
    L = (b >> 2) & 1
    M = (b >> 1) & 1
    N = (b >> 0) & 1

    A = (
        (X & K) ^
        (Z & K) ^
        (W & K) ^
        (Y & L) ^
        (Z & L) ^
        (X & M) ^
        (Y & M) ^
        (Z & M) ^
        (W & M) ^
        (X & N) ^
        (Z & N)
    )

    B = (
        (Y & K) ^
        (Z & K) ^
        (X & L) ^
        (Y & L) ^
        (W & L) ^
        (X & M) ^
        (Z & M) ^
        (Y & N) ^
        (W & N)
    )

    C = (
        (X & K) ^
        (Y & K) ^
        (Z & K) ^
        (W & K) ^
        (X & L) ^
        (Z & L) ^
        (X & M) ^
        (Y & M) ^
        (Z & M) ^
        (X & N) ^
        (W & N)
    )

    D = (
        (X & K) ^
        (Z & K) ^
        (Y & L) ^
        (W & L) ^
        (X & M) ^
        (W & M) ^
        (Y & N) ^
        (Z & N) ^
        (W & N)
    )

    return (A << 3) | (B << 2) | (C << 1) | D

for a in range(16):
    print(f"{a:X} :", end=" ")
    for b in range(16):
        print(f"{gf24_mul(a,b):X}", end=" ")
    print()
    
for e in range(16):
    ok = True
    for x in range(16):
        if gf24_mul(e, x) != x or gf24_mul(x, e) != x:
            ok = False
            break
    if ok:
        print("Identity =", hex(e))
        
for x in range(16):
    print(hex(x), "->", hex(gf24_mul(x, x)))