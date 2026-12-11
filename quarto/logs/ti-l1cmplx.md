```{.log}
l1_cmplx.c:11016: // Compute NTDMA & TOA taking into account the 23 bit guard for next SB receive window.
l1_cmplx.c:11018: modif_toa = toa - (SB_MARGIN/4); // Rem: unit is "BIT".
l1_cmplx.c:11171: // Compute NTDMA & TOA taking into account the 23 bit guard for next SB receive window.
l1_cmplx.c:11172: modif_toa = (toa - (SB_MARGIN/4)) * 4; // Rem: unit is "QBIT".
l1_cmplx.c:11379: // we also need to take into account the 23 bit guard for SB receive window.
l1_cmplx.c:11381: toa_qbit = (l1a_l1s_com.nsync_fbsb.fb_toa + toa) * 4 + TPU_CLOCK_RANGE - SB_MARGIN;
```
