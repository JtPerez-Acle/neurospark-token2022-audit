//! NeuroSpark SpA — Formal Verification Harness & Executable PoCs
//! Target: solana-program/token-2022 @ 23050008d15d60009e59f751df398b20ee801fa8

#[cfg(any(kani, test))]
use spl_token_2022_interface::extension::transfer_fee::TransferFee;

#[cfg(kani)]
mod kani_proofs {
    use super::*;

    /// INV-07: Unbounded panic-freedom and memory safety directly on unmodified Rust MIR,
    /// across ALL 2^64 amounts, ALL 2^64 max_fees, and ALL 2^16 basis points (including bps > 10_000).
    #[kani::proof]
    fn inv_07_panic_freedom_untrusted_inputs() {
        let tf = TransferFee {
            epoch: kani::any::<u64>().into(),
            maximum_fee: kani::any::<u64>().into(),
            transfer_fee_basis_points: kani::any::<u16>().into(),
        };
        let amount: u64 = kani::any();
        let _ = tf.calculate_fee(amount);
        let _ = tf.calculate_post_fee_amount(amount);
        let _ = tf.calculate_pre_fee_amount(amount);
        let _ = tf.calculate_inverse_fee(amount);
    }
}

#[cfg(test)]
mod counterexample_pocs {
    use super::*;

    /// Demonstrates NeuroSpark's falsification capability:
    /// A naive integrator assuming `calculate_fee(x) == calculate_inverse_fee(post(x))`
    /// is falsified on concrete inputs (10% fee, x = 11 -> post = 9, fee = 2, inv_fee(9) = 1).
    #[test]
    fn poc_naive_exact_inverse_assumption_fails() {
        let tf = TransferFee {
            epoch: 0u64.into(),
            maximum_fee: u64::MAX.into(),
            transfer_fee_basis_points: 1000u16.into(), // 10%
        };
        let x = 11u64;
        let fee = tf.calculate_fee(x).unwrap();
        let post = tf.calculate_post_fee_amount(x).unwrap();
        let inv_fee = tf.calculate_inverse_fee(post).unwrap();
        assert_eq!(fee, 2);
        assert_eq!(post, 9);
        assert_eq!(inv_fee, 1);
        assert_ne!(fee, inv_fee, "Exact inverse assumption is false; only fee >= inv_fee holds");
    }
}
