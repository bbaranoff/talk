```{.log}
tpu_window.c:38:#define L1_NB_MARGIN_Q (3 * 4)
tpu_window.c:39:#define L1_SB_MARGIN_Q (23 * 4)
tpu_window.c:40:#define L1_TAIL_DURATION_Q (3 * 4)
tpu_window.c:43:#define L1_NB_DURATION_Q (L1_BURST_LENGTH_Q + 2 * L1_NB_MARGIN_Q - L1_TAIL_DURATION_Q)
tpu_window.c:44:#define L1_SB_DURATION_Q (L1_BURST_LENGTH_Q + 2 * L1_SB_MARGIN_Q - L1_TAIL_DURATION_Q)
```
