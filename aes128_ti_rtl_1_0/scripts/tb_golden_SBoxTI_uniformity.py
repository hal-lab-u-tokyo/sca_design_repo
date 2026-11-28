# File: tb_golden_SBoxTI_uniformity.py
# Created Date: 2026-10-22 16:09:09
# Author: Masaki Morita
# Email: masaki-m545@g.ecc.u-tokyo.ac.jp
# -----
# Last Modified: Thu Oct 22 2026
# Modified By: Masaki Morita

#!/usr/bin/env python3

# ============================================================
# Find representative AES input sharings for Uniformity Test 1
#
# For a fixed unshared AES input x:
#
#   in1 ^ in2 ^ in3 ^ in4 = x
#
# Find one representative input sharing for every possible
# (M2, M3), where M2/M3 are share2/share3 outputs of the
# Phase-1 GF(2^4) multiplier.
#
# Output:
#   target(M2M3) in1 in2 in3 in4
#
# 256 representatives should be found.
# ============================================================


# ------------------------------------------------------------
# GF24LinearMap
#
# AES byte -> (upper, lower)
#
# upper = gamma1
# lower = gamma0
# ------------------------------------------------------------

def linear_map(aes_i):
    b = [(aes_i >> i) & 1 for i in range(8)]

    # gamma1[3:0]
    g1_3 = b[7] ^ b[6] ^ b[5] ^ b[2] ^ b[1] ^ b[0]
    g1_2 = b[6] ^ b[5] ^ b[4] ^ b[0]
    g1_1 = b[6] ^ b[5] ^ b[1] ^ b[0]
    g1_0 = b[7] ^ b[6] ^ b[5] ^ b[0]

    # gamma0[3:0]
    g0_3 = b[7] ^ b[4] ^ b[3] ^ b[1] ^ b[0]
    g0_2 = b[0]
    g0_1 = b[6] ^ b[5] ^ b[0]
    g0_0 = b[6] ^ b[3] ^ b[2] ^ b[1] ^ b[0]

    upper = (
        (g1_3 << 3)
        | (g1_2 << 2)
        | (g1_1 << 1)
        | g1_0
    )

    lower = (
        (g0_3 << 3)
        | (g0_2 << 2)
        | (g0_1 << 1)
        | g0_0
    )

    return upper, lower

def square_scale(gamma):
    x = (gamma >> 3) & 1
    y = (gamma >> 2) & 1
    z = (gamma >> 1) & 1
    w = gamma & 1

    return (
        ((y ^ w) << 3)
        | ((x ^ z) << 2)
        | ((z ^ w) << 1)
        | w
    )

# ------------------------------------------------------------
# Product4to3
#
# Exact Python translation of:
#
# assign a_o[0] =
#   (x_i[1]^x_i[2]^x_i[3]) &
#   (y_i[1]^y_i[2]) ^ y_i[3];
#
# etc.
# ------------------------------------------------------------

def product4to3(x, y):
    xb = [(x >> i) & 1 for i in range(4)]
    yb = [(y >> i) & 1 for i in range(4)]

    a0 = (
        ((xb[1] ^ xb[2] ^ xb[3])
         & (yb[1] ^ yb[2]))
        ^ yb[3]
    )

    a1 = (
        ((xb[0] ^ xb[2])
         & (yb[0] ^ yb[3]))
        ^ (xb[0] & yb[2])
        ^ xb[3]
    )

    a2 = (
        ((xb[1] ^ xb[3])
         & (yb[0] ^ yb[3]))
        ^ (xb[0] & yb[1])
        ^ xb[3]
        ^ yb[3]
    )

    return a0 | (a1 << 1) | (a2 << 2)


# ------------------------------------------------------------
# GF24MultiplierTI
#
# Inputs are four 4-bit shares:
#
#   upper1..upper4
#   lower1..lower4
#
# The RTL transposes them into coordinate-major representation:
#
#   X = {upper4[3], upper3[3], upper2[3], upper1[3]}
#   Y = {upper4[2], upper3[2], upper2[2], upper1[2]}
#   ...
#
# Product4to3 output bit:
#   [0] = share1
#   [1] = share2
#   [2] = share3
# ------------------------------------------------------------

def gf24_multiplier_ti(upper, lower):

    # upper/lower:
    # [share1, share2, share3, share4]

    def coordinate(shares, bit):
        return (
            ((shares[0] >> bit) & 1)
            | (((shares[1] >> bit) & 1) << 1)
            | (((shares[2] >> bit) & 1) << 2)
            | (((shares[3] >> bit) & 1) << 3)
        )

    X = coordinate(upper, 3)
    Y = coordinate(upper, 2)
    Z = coordinate(upper, 1)
    W = coordinate(upper, 0)

    K = coordinate(lower, 3)
    L = coordinate(lower, 2)
    M = coordinate(lower, 1)
    N = coordinate(lower, 0)

    XK = product4to3(X, K)
    YK = product4to3(Y, K)
    ZK = product4to3(Z, K)
    WK = product4to3(W, K)

    XL = product4to3(X, L)
    YL = product4to3(Y, L)
    ZL = product4to3(Z, L)
    WL = product4to3(W, L)

    XM = product4to3(X, M)
    YM = product4to3(Y, M)
    ZM = product4to3(Z, M)
    WM = product4to3(W, M)

    XN = product4to3(X, N)
    YN = product4to3(Y, N)
    ZN = product4to3(Z, N)
    WN = product4to3(W, N)

    # Exact equations from GF24MultiplierTI
    A = XK ^ ZK ^ WK ^ YL ^ ZL ^ XM ^ YM ^ ZM ^ WM ^ XN ^ ZN

    B = YK ^ ZK ^ XL ^ YL ^ WL ^ XM ^ ZM ^ YN ^ WN

    C = XK ^ YK ^ ZK ^ WK ^ XL ^ ZL ^ XM ^ YM ^ ZM ^ XN ^ WN

    D = XK ^ ZK ^ YL ^ WL ^ XM ^ WM ^ YN ^ ZN ^ WN

    # Repack coordinate-major outputs into three 4-bit shares.
    #
    # A[0],B[0],C[0],D[0] -> share1
    # A[1],B[1],C[1],D[1] -> share2
    # A[2],B[2],C[2],D[2] -> share3

    shares = []

    for s in range(3):
        value = (
            (((A >> s) & 1) << 3)
            | (((B >> s) & 1) << 2)
            | (((C >> s) & 1) << 1)
            | ((D >> s) & 1)
        )

        shares.append(value)

    return tuple(shares)


# ------------------------------------------------------------
# Phase-1 multiplier
# ------------------------------------------------------------

def phase1(in1, in2, in3, in4):
    inputs = [in1, in2, in3, in4]

    upper = []
    lower = []

    for value in inputs:
        u, l = linear_map(value)
        upper.append(u)
        lower.append(l)

    # SquareScale: 2 shares
    sqsc_in1 = upper[0] ^ upper[1] ^ lower[0] ^ lower[1]
    sqsc_in2 = upper[2] ^ upper[3] ^ lower[2] ^ lower[3]

    s1 = square_scale(sqsc_in1)
    s2 = square_scale(sqsc_in2)

    # Multiplier: 3 shares
    m1, m2, m3 = gf24_multiplier_ti(
        upper,
        lower,
    )

    return s1, s2, m1, m2, m3


# ------------------------------------------------------------
# Find representatives
# ------------------------------------------------------------

def find_representatives(x):

    representatives = {}
    checked = 0

    for in1 in range(256):
        for in2 in range(256):
            for in3 in range(256):

                # Fixed unshared AES input:
                #
                # in1 ^ in2 ^ in3 ^ in4 = x
                #
                in4 = x ^ in1 ^ in2 ^ in3

                # Complete Phase-1 model
                s1, s2, m1, m2, m3 = phase1(
                    in1, in2, in3, in4
                )

                # 8-bit identifier for (M2, M3)
                target = (m2 << 4) | m3

                checked += 1

                if target not in representatives:

                    representatives[target] = (
                        in1,
                        in2,
                        in3,
                        in4,
                        s1,
                        s2,
                        m1,
                        m2,
                        m3,
                    )

                    print(
                        f"[{len(representatives):3d}/256] "
                        f"M2M3={target:02X}  "
                        f"in=({in1:02X}, {in2:02X}, "
                        f"{in3:02X}, {in4:02X})  "
                        f"S=({s1:X},{s2:X})  "
                        f"M=({m1:X},{m2:X},{m3:X})"
                    )

                    if len(representatives) == 256:
                        print()
                        print(
                            f"All 256 states found after "
                            f"{checked} input sharings."
                        )
                        return representatives

    return representatives


# ------------------------------------------------------------
# Find Phase-3 operand representatives
# ------------------------------------------------------------

def find_phase3_operand_representatives(x):
    """
    Fixed AES input x に対して、

      upper = (u1,u2,u3,u4)
      lower = (l1,l2,l3,l4)

    のそれぞれについて、全 valid 4-share sharing (16^3 = 4096)
    を1回ずつ代表する AES input sharing (in1,in2,in3,in4)
    を探す。

    戻り値:
        upper_reps[key] = (in1,in2,in3,in4)
        lower_reps[key] = (in1,in2,in3,in4)

    key は最初の3 sharesを12-bitにpackしたもの。
    4番目は XOR constraint により一意に決まる。
    """

    upper_reps = {}
    lower_reps = {}

    total_checked = 0

    for in1 in range(256):
        for in2 in range(256):
            for in3 in range(256):

                in4 = x ^ in1 ^ in2 ^ in3
                total_checked += 1

                u1, l1 = linear_map(in1)
                u2, l2 = linear_map(in2)
                u3, l3 = linear_map(in3)
                u4, l4 = linear_map(in4)

                # --------------------------------------------------
                # Sanity check
                # --------------------------------------------------
                ux = u1 ^ u2 ^ u3 ^ u4
                lx = l1 ^ l2 ^ l3 ^ l4

                ux_ref, lx_ref = linear_map(x)

                if ux != ux_ref:
                    raise RuntimeError(
                        f"Upper recombination mismatch: "
                        f"{ux:X} != {ux_ref:X}"
                    )

                if lx != lx_ref:
                    raise RuntimeError(
                        f"Lower recombination mismatch: "
                        f"{lx:X} != {lx_ref:X}"
                    )

                # --------------------------------------------------
                # Upper representative
                #
                # u4 = U ^ u1 ^ u2 ^ u3
                # なので u1,u2,u3 の12 bitだけでsharingを識別可能
                # --------------------------------------------------
                upper_key = (u1 << 8) | (u2 << 4) | u3

                if upper_key not in upper_reps:
                    upper_reps[upper_key] = (
                        in1, in2, in3, in4
                    )

                # --------------------------------------------------
                # Lower representative
                # --------------------------------------------------
                lower_key = (l1 << 8) | (l2 << 4) | l3

                if lower_key not in lower_reps:
                    lower_reps[lower_key] = (
                        in1, in2, in3, in4
                    )

                # upper / lower とも4096状態見つかったら終了
                if (
                    len(upper_reps) == 4096
                    and len(lower_reps) == 4096
                ):
                    print(
                        f"All Phase-3 operand states found "
                        f"after {total_checked} input sharings."
                    )
                    return upper_reps, lower_reps

    return upper_reps, lower_reps

# ------------------------------------------------------------
# Save file for Verilog TB
# ------------------------------------------------------------

def save_representatives(representatives, filename):

    with open(filename, "w") as f:

        for target in range(256):

            if target not in representatives:
                raise RuntimeError(
                    f"Missing M2M3 state {target:02X}"
                )

            (
                in1,
                in2,
                in3,
                in4,
                s1,
                s2,
                m1,
                m2,
                m3,
            ) = representatives[target]

            word = (
                (in1 << 24)
                | (in2 << 16)
                | (in3 << 8)
                | in4
            )

            f.write(f"{word:08X}\n")

# ------------------------------------------------------------
# Save Phase-3 operand representatives
# ------------------------------------------------------------

def save_phase3_representatives(
    reps,
    filename,
    x,
    operand,
):
    """
    repsを12-bit sharing key = 000..FFF の順番で保存。

    1行:
        in1 in2 in3 in4
    を32-bit hexとして出力する。
    """

    if len(reps) != 4096:
        raise RuntimeError(
            f"{operand}: expected 4096 representatives, "
            f"got {len(reps)}"
        )

    with open(filename, "w") as f:

        for key in range(4096):

            if key not in reps:
                raise RuntimeError(
                    f"{operand}: missing key {key:03X}"
                )

            in1, in2, in3, in4 = reps[key]

            # AES input sharing sanity check
            if (in1 ^ in2 ^ in3 ^ in4) != x:
                raise RuntimeError(
                    f"{operand}: input sharing mismatch "
                    f"at key {key:03X}"
                )

            # 32-bit:
            # [31:24] in1
            # [23:16] in2
            # [15: 8] in3
            # [ 7: 0] in4
            word = (
                (in1 << 24)
                | (in2 << 16)
                | (in3 << 8)
                | in4
            )

            f.write(f"{word:08x}\n")

    print(f"Saved: {filename}")


# ------------------------------------------------------------
# Main
# ------------------------------------------------------------

if __name__ == "__main__":

    # Any fixed AES input can be used.
    #
    # 0x53 is convenient because we already used it
    # while debugging the S-box.
    X = 0x53

    print("=" * 70)
    print("Uniformity Test 1 representative search")
    print(f"Fixed AES input = 0x{X:02X}")
    print("=" * 70)
    print()

    # ------------------------------------------------------------
    # Debug one specific sharing
    # ------------------------------------------------------------

    debug_inputs = [0x00, 0x00, 0x00, 0x53]

    upper = []
    lower = []

    for v in debug_inputs:
        u, l = linear_map(v)
        upper.append(u)
        lower.append(l)

    s1, s2, m1, m2, m3 = phase1(*debug_inputs)

    print("=== Python Phase-1 debug ===")
    print("input :", " ".join(f"{x:02X}" for x in debug_inputs))
    print("upper :", " ".join(f"{x:X}" for x in upper))
    print("lower :", " ".join(f"{x:X}" for x in lower))
    print(f"upper xor = {upper[0] ^ upper[1] ^ upper[2] ^ upper[3]:X}")
    print(f"lower xor = {lower[0] ^ lower[1] ^ lower[2] ^ lower[3]:X}")
    print(f"S = ({s1:X}, {s2:X}) -> {s1 ^ s2:X}")
    print(f"M = ({m1:X}, {m2:X}, {m3:X}) -> {m1 ^ m2 ^ m3:X}")
    print(f"theta = {s1 ^ s2 ^ m1 ^ m2 ^ m3:X}")
    print()
    
    reps = find_representatives(X)

    print()
    print("=" * 70)

    if len(reps) != 256:

        print(
            f"FAIL: only {len(reps)}/256 "
            f"(M2,M3) states found"
        )

        missing = [
            x for x in range(256)
            if x not in reps
        ]

        print(
            "Missing:",
            " ".join(f"{x:02X}" for x in missing)
        )

        raise SystemExit(1)

    print("PASS: all 256 (M2,M3) states found")

    # ------------------------------------------------------------
    # Sanity checks
    # ------------------------------------------------------------

    theta_ref = None

    for target, rep in reps.items():

        (
            in1,
            in2,
            in3,
            in4,
            s1,
            s2,
            m1,
            m2,
            m3,
        ) = rep

        # Original AES shares must recombine to X.
        assert (in1 ^ in2 ^ in3 ^ in4) == X

        # Representative key must match (M2,M3).
        assert ((m2 << 4) | m3) == target

        # Recombined Phase-1 result:
        #
        # theta = S1 ^ S2 ^ M1 ^ M2 ^ M3
        #
        theta = s1 ^ s2 ^ m1 ^ m2 ^ m3

        if theta_ref is None:
            theta_ref = theta

        assert theta == theta_ref, (
            f"theta mismatch: "
            f"target={target:02X}, "
            f"theta={theta:X}, "
            f"expected={theta_ref:X}"
        )

        # Important relation:
        #
        # M1 ^ S1 ^ S2 = theta ^ M2 ^ M3
        #
        c = m1 ^ s1 ^ s2
        expected_c = theta_ref ^ m2 ^ m3

        assert c == expected_c, (
            f"relation mismatch: "
            f"target={target:02X}, "
            f"C={c:X}, "
            f"expected={expected_c:X}"
        )

    print()
    print(f"Phase-1 theta = {theta_ref:X}")
    print("PASS: Phase-1 relation holds for all representatives")

    filename = "SBoxTI_uniformity_phase2_inputs.mem"

    save_representatives(reps, filename)

    print(f"Saved: {filename}")
    print("=" * 70)
    
    X = 0x53
    print("=" * 70)
    print("Phase-3 operand representative search")
    print(f"Fixed AES input = 0x{X:02X}")
    print("=" * 70)

    upper_ref, lower_ref = linear_map(X)

    print(f"True upper = {upper_ref:X}")
    print(f"True lower = {lower_ref:X}")
    print()

    upper_reps, lower_reps = \
        find_phase3_operand_representatives(X)

    print()
    print(f"Upper representatives : {len(upper_reps)} / 4096")
    print(f"Lower representatives : {len(lower_reps)} / 4096")

    if len(upper_reps) != 4096:
        raise RuntimeError(
            "FAIL: not all upper sharings were found"
        )

    if len(lower_reps) != 4096:
        raise RuntimeError(
            "FAIL: not all lower sharings were found"
        )

    print("PASS: all upper/lower operand sharings found")

    save_phase3_representatives(
        upper_reps,
        "SBoxTI_uniformity_phase3_upper_inputs.mem",
        X,
        "upper",
    )

    save_phase3_representatives(
        lower_reps,
        "SBoxTI_uniformity_phase3_lower_inputs.mem",
        X,
        "lower",
    )

    print("=" * 70)