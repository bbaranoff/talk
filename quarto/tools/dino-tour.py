#!/usr/bin/env python3
"""tools/dino-tour.py FILE - the big tower at the end of the track in the dino game (hosted/dino/index.html):
straight ahead on the horizon, the one the dino runs toward, sending out waves. Run once on a page without it."""
import sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
assert "the big tower" not in s, "already there"
a = "    // --- ground\n"
assert s.count(a) == 1
blk = r'''    // --- the big tower, straight ahead at the end of the track: the dino runs toward it, and it sends out waves
    {
      const b0=proj([0,5200,0]), b1=proj([0,5200,700]);
      if(b0 && b1){
        const bx=b0[0], by=Math.min(b0[1],hz+1), ty=b1[1], hh=by-ty, wb=hh*0.085, wt=hh*0.012;
        const ey=ty+hh*0.045;                                   // the emitter, just under the tip
        // waves: rings leaving the emitter, in the sky only
        ctx.save(); ctx.beginPath(); ctx.rect(0,0,W,Math.max(0,hz)); ctx.clip();
        const wc = mix([117,180,75],[235,246,238],dayF).map(v=>v|0).join(",");
        ctx.globalCompositeOperation = dayF<0.5 ? "lighter" : "source-over";
        for(let k=0;k<6;k++){
          const u=((S.t*0.22 + k/6)%1), r=hh*(0.06+1.6*u);
          ctx.strokeStyle=`rgba(${wc},${(0.85*(1-u)).toFixed(3)})`;
          ctx.lineWidth=Math.max(1.4, 4*(1-u));
          ctx.beginPath(); ctx.arc(bx,ey,r,0,7); ctx.stroke();
        }
        ctx.globalCompositeOperation="source-over"; ctx.restore();
        // the lattice: two legs, cross braces, platforms, antennas
        const tc = rgb(mix([14,22,18],[52,58,62],dayF));
        ctx.strokeStyle=tc; ctx.fillStyle=tc; ctx.lineCap="butt";
        const wAt=f=>lerp(wb,wt,f), yAt=f=>by-hh*f;
        ctx.lineWidth=Math.max(1.6,hh*0.011);
        ctx.beginPath(); ctx.moveTo(bx-wb,by); ctx.lineTo(bx-wt,ty); ctx.moveTo(bx+wb,by); ctx.lineTo(bx+wt,ty); ctx.stroke();
        ctx.lineWidth=Math.max(1,hh*0.005);
        ctx.beginPath();
        const NB=13;
        for(let i=0;i<NB;i++){
          const f0=i/NB, f1=(i+1)/NB;
          ctx.moveTo(bx-wAt(f0),yAt(f0)); ctx.lineTo(bx+wAt(f1),yAt(f1));
          ctx.moveTo(bx+wAt(f0),yAt(f0)); ctx.lineTo(bx-wAt(f1),yAt(f1));
          ctx.moveTo(bx-wAt(f1),yAt(f1)); ctx.lineTo(bx+wAt(f1),yAt(f1));
        }
        ctx.stroke();
        for(const f of [0.70,0.80,0.90]){                       // three rings of sector antennas
          const w=wAt(f)+hh*0.022, y=yAt(f);
          ctx.fillRect(bx-w,y-hh*0.004,2*w,hh*0.008);
          for(const sx of [-1,0,1]) ctx.fillRect(bx+sx*w-hh*0.006,y-hh*0.032,hh*0.012,hh*0.064);
        }
        ctx.fillRect(bx-hh*0.003,ty-hh*0.05,hh*0.006,hh*0.05);   // the tip
        // the beacon
        if(((S.t*0.7)%1)<0.6){
          const r=Math.max(1.8,hh*0.012), yy=ty-hh*0.05;
          ctx.fillStyle="rgba(255,58,46,.95)"; ctx.beginPath(); ctx.arc(bx,yy,r,0,7); ctx.fill();
          ctx.globalCompositeOperation="lighter";
          ctx.fillStyle=`rgba(255,58,46,${(0.12+0.28*(1-dayF)).toFixed(2)})`;
          ctx.beginPath(); ctx.arc(bx,yy,r*3.6,0,7); ctx.fill();
          ctx.globalCompositeOperation="source-over";
        }
      }
    }

'''
s = s.replace(a, blk + a)
open(p, "w", encoding="utf-8").write(s); print("ok")
