```{.log}
a_kc: ARM 0xffd00476 = DSP data 0xa3b..0xa3e
b145:  portw  *(0xa3b),pa10243   ; 0x2803
b14e:  portw  *(0xa3e),pa10246   ; 0x2806
b151:  portw  *(0x3fc6),pa10247   ; 0x2807
b154:  portw  *(0x3fc7),pa10248   ; 0x2808
b167:  portw  *(0x4356),pa10240   ; 0x2800
b16c:  portr  pa10242,*(0x4356)   ; 0x2802
b1a7:  stm    #16275,ar1   ; 0x3f93
b1ab:  portr  pa10249,*ar1+   ; 0x2809
b1c9:  portr  pa10264,*ar1+   ; 0x2818
PROM0: 29 accesses to these ports, all in b142..b1d1
```
