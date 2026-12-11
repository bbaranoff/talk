```{.log}
8183:  stm    #16275,ar2   ; 0x3f93
8185:  calld  0x856b
8187:  stm    #10752,ar3   ; 0x2a00
856c:  stm    #24,t
8575:  ld     *ar2+,ts,b
8577:  neg    a
8578:  saccd  a,*ar3+,blt
85cb:  stm    #16266,ar3   ; 0x3f8a
85cd:  stm    #7,brc
85d1:  stm    #16283,ar4   ; 0x3f9b
85d3:  ld     *ar3,a
85d4:  xor    *ar4+,a
85d5:  stl    a,*ar3+
```
