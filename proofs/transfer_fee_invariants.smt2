; NeuroSpark SpA — Unbounded Formal Verification Suite (Z3 SMT-LIB2)
; Target: solana-program/token-2022
; Commit: 23050008d15d60009e59f751df398b20ee801fa8
; File:   interface/src/extension/transfer_fee/mod.rs
; SHA256: 2f51ac04733271b7578f0fb8c05805aac237f1521ffa1505b4055c03b6cbda5c
(set-logic QF_NIA)

(define-const MAX_U64 Int 18446744073709551615)
(define-const ONE_IN_BPS Int 10000)

(define-fun ceil_div ((n Int) (d Int)) Int
  (div (+ n (- d 1)) d))

(define-fun calc_fee ((bps Int) (max_fee Int) (pre Int)) Int
  (ite (or (= bps 0) (= pre 0))
       0
       (let ((raw (ceil_div (* pre bps) ONE_IN_BPS)))
         (ite (<= raw max_fee) raw max_fee))))

(define-fun calc_post ((bps Int) (max_fee Int) (pre Int)) Int
  (- pre (calc_fee bps max_fee pre)))

(define-fun calc_pre ((bps Int) (max_fee Int) (post Int)) Int
  (ite (= bps 0) post
  (ite (= post 0) 0
  (ite (= bps ONE_IN_BPS)
       (ite (<= (+ max_fee post) MAX_U64) (+ max_fee post) (- 1))
       (let ((raw (ceil_div (* post ONE_IN_BPS) (- ONE_IN_BPS bps))))
         (ite (>= (- raw post) max_fee)
              (ite (<= (+ post max_fee) MAX_U64) (+ post max_fee) (- 1))
              (ite (<= raw MAX_U64) raw (- 1))))))))

; INV-01: Fee bounds (0 <= fee <= pre and fee <= max_fee)
(push)
(declare-const bps Int) (declare-const max_fee Int) (declare-const pre Int)
(assert (and (<= 0 bps) (<= bps ONE_IN_BPS)))
(assert (and (<= 0 max_fee) (<= max_fee MAX_U64)))
(assert (and (<= 0 pre) (<= pre MAX_U64)))
(assert (let ((f (calc_fee bps max_fee pre)))
          (not (and (<= 0 f) (<= f pre) (<= f max_fee)))))
(echo "INV-01_fee_bounds:")
(check-sat)
(pop)

; INV-02: Conservation of tokens (post + fee == pre)
(push)
(declare-const bps Int) (declare-const max_fee Int) (declare-const pre Int)
(assert (and (<= 0 bps) (<= bps ONE_IN_BPS)))
(assert (and (<= 0 max_fee) (<= max_fee MAX_U64)))
(assert (and (<= 0 pre) (<= pre MAX_U64)))
(assert (not (= (+ (calc_post bps max_fee pre) (calc_fee bps max_fee pre)) pre)))
(echo "INV-02_conservation_of_tokens:")
(check-sat)
(pop)

; INV-03: Monotonicity (a <= b => fee(a) <= fee(b) and post(a) <= post(b))
(push)
(declare-const bps Int) (declare-const max_fee Int) (declare-const a Int) (declare-const b Int)
(assert (and (<= 0 bps) (<= bps ONE_IN_BPS)))
(assert (and (<= 0 max_fee) (<= max_fee MAX_U64)))
(assert (and (<= 0 a) (<= a b) (<= b MAX_U64)))
(assert (not (and (<= (calc_fee bps max_fee a) (calc_fee bps max_fee b))
                  (<= (calc_post bps max_fee a) (calc_post bps max_fee b)))))
(echo "INV-03_monotonicity:")
(check-sat)
(pop)

; INV-04: Exact round-trip delivery (pre = calc_pre(post) >= 0 => calc_post(pre) == post)
(push)
(declare-const bps Int) (declare-const max_fee Int) (declare-const post Int)
(assert (and (<= 0 bps) (<= bps ONE_IN_BPS)))
(assert (and (<= 0 max_fee) (<= max_fee MAX_U64)))
(assert (and (<= 0 post) (<= post MAX_U64)))
(assert (let ((pre (calc_pre bps max_fee post)))
          (and (>= pre 0) (not (= (calc_post bps max_fee pre) post)))))
(echo "INV-04_pre_fee_exact_roundtrip:")
(check-sat)
(pop)

; INV-05: Minimality of pre-fee amount (pre > 0 => calc_post(pre - 1) < post)
(push)
(declare-const bps Int) (declare-const max_fee Int) (declare-const post Int)
(assert (and (<= 0 bps) (<= bps ONE_IN_BPS)))
(assert (and (<= 0 max_fee) (<= max_fee MAX_U64)))
(assert (and (<= 0 post) (<= post MAX_U64)))
(assert (let ((pre (calc_pre bps max_fee post)))
          (and (> pre 0) (not (< (calc_post bps max_fee (- pre 1)) post)))))
(echo "INV-05_pre_fee_minimality:")
(check-sat)
(pop)

; INV-06: Documented inverse-fee inequality (fee(x) >= inv_fee(post(x)))
(push)
(declare-const bps Int) (declare-const max_fee Int) (declare-const x Int)
(assert (and (<= 0 bps) (<= bps ONE_IN_BPS)))
(assert (and (<= 0 max_fee) (<= max_fee MAX_U64)))
(assert (and (<= 0 x) (<= x MAX_U64)))
(assert (let ((post (calc_post bps max_fee x)))
          (let ((pre2 (calc_pre bps max_fee post)))
            (or (< pre2 0)
                (not (>= (calc_fee bps max_fee x) (calc_fee bps max_fee pre2)))))))
(echo "INV-06_inverse_fee_inequality:")
(check-sat)
(pop)
