import re, sys
p = sys.argv[1] if len(sys.argv) > 1 else "talk.qmd"
s = open(p, encoding="utf-8").read()

diy = '''# Do it yourself {.flat .smaller}

```bash
# the bench, from the PPA (Ubuntu 24.04): Osmocom network, bridge, the DSP, QEMU, the phone
sudo apt install -y curl && sudo add-apt-repository -y ppa:pl4ystore/ppa
sudo apt update && sudo apt install -y osmo-banc-repo
sudo apt update && sudo apt install -y osmo-all   # osmo-dsp: without gr-gsm; osmo-grgsm: gr-gsm mode
sudo dspcon --dl-rom-web                          # once, TI mode: the DSP ROM from FreeCalypso, in no package
sudo qosmocon --dl-l1-web                         # once: the layer 1 firmware
sudo osmo-all pbx tmux                            # everything, one tmux session (pbx: the 600)
telnet 127.0.0.1 4247                             # the phone: enable, call 1 600
sudo osmo-all stop; sudo osmo-all --rom-free pbx
```

Everything is public. Rebuild it. Break it. Tell me.

::: {.notes}
(nothing to say: on screen during the Q&A, so people have time to read and copy the commands)
:::


'''
more = '''# Go further {.flat .smaller}

- [**c54x.org**](https://c54x.org)
- [**c54x.org/about**](https://c54x.org/about/)
- [**c54x.org/git**](https://c54x.org/git/)

::: {.notes}
(the last screen: the site, the about page, the sources)
:::
'''
a = s.index("# Do it yourself {")
b = s.index("# Want to create my talk? {")
c = s.index("# Go further {")
assert a < b < c and s.count("# Do it yourself {") == 1 and s.count("# Go further {") == 1
s = s[:a] + diy + s[b:c] + more
open(p, "w", encoding="utf-8").write(s)
print("ok: Do it yourself and Go further rewritten in", p)
