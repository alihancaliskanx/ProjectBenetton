;; Staircase Climber: strictly alternates horizontal (E/W) and vertical (N/S) steps
(use-modules (ice-9 rdelim))

(define rng-state (random-state-from-platform))

(define (to-int s fallback)
  (let ((n (string->number s)))
    (if n (inexact->exact (truncate n)) fallback)))

(define (run-loop horiz vert axis steps-left)
  ;; horiz: 1=E or 3=W, vert: 0=N or 2=S, axis: 0=horizontal turn, 1=vertical turn
  (let ((line (read-line)))
    (unless (eof-object? line)
      (let* ((parts (filter (lambda (s) (> (string-length s) 0))
                            (string-split line #\space)))
             (plen (length parts)))
        (if (< plen 11)
            (begin
              (display "STAY\n")
              (force-output)
              (run-loop horiz vert axis steps-left))
            (let* ((nb (vector
                        (to-int (list-ref parts 6) 3)
                        (to-int (list-ref parts 7) 3)
                        (to-int (list-ref parts 8) 3)
                        (to-int (list-ref parts 9) 3)))
                   (h2 (if (or (= (vector-ref nb horiz) 3)
                               (and (<= steps-left 0) (= (random 2 rng-state) 0)))
                           (if (= horiz 1) 3 1)
                           horiz))
                   (v2 (if (or (= (vector-ref nb vert) 3)
                               (and (<= steps-left 0) (= (random 2 rng-state) 0)))
                           (if (= vert 0) 2 0)
                           vert))
                   (next-steps (if (<= steps-left 0) (+ 8 (random 12 rng-state)) (- steps-left 1)))
                   (chosen (if (= axis 0) h2 v2))
                   (tok (cond ((= chosen 0) "N")
                              ((= chosen 1) "E")
                              ((= chosen 2) "S")
                              (else "W"))))
              (display tok)
              (newline)
              (force-output)
              (run-loop h2 v2 (- 1 axis) next-steps)))))))

(run-loop (if (= (random 2 rng-state) 0) 1 3)
          (if (= (random 2 rng-state) 0) 0 2)
          0
          (+ 8 (random 10 rng-state)))
