```{.log}
$ git blame -L333,334 -L469,470 168b8c5f -- layer1/prim_fbsb.c
cb71b972b (Harald Welte 2010-05-20 333)  /* FIXME: where did this magic 23 come from? */
cb71b972b (Harald Welte 2010-05-20 334)  last_fb->toa -= 23;
8978ec571 (Harald Welte 2010-05-19 469)  /* FIXME: where did this magic 23 come from? */
8978ec571 (Harald Welte 2010-05-19 470)  last_fb->toa -= 23;
```
