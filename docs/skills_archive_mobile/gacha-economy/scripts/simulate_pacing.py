import random, statistics as st
RATES=[("C",.58),("R",.30),("E",.09),("L",.03)]   # effective, pity folded in
POOL={"C":8,"R":6,"E":5,"L":2}
DUPE={"C":5,"R":10,"E":20,"L":40}
STAR=[0,10,30,60,100]          # shards for ★2..★5 (cumulative steps)
PULLS=6; WILD_WEEK=20; WILD_MAX_STAR=4   # Wild Shards: 20/week, only up to ★4
SUN_WEEK=8; SUN=[0,10,30]      # Sunseeds per week; cost of form 2, 3
def run(rar, seed):
    r=random.Random(seed); own=0; wild=0; sun=0; star=1; form=1; d=0; t={}
    while d<400:
        d+=1
        for _ in range(PULLS):
            x=r.random(); a=0
            for k,p in RATES:
                a+=p
                if x<a: break
            if k==rar and r.random()<1/POOL[k]: own+=DUPE[k]
        if d%7==0: wild+=WILD_WEEK; sun+=SUN_WEEK
        while star<5:
            need=STAR[star]
            if own>=need: own-=need; star+=1; continue
            if star<WILD_MAX_STAR and own+wild>=need: wild-=need-own; own=0; star+=1; continue
            break
        if form==1 and star>=2 and sun>=SUN[1]: sun-=SUN[1]; form=2; t.setdefault("form2",d)
        if form==2 and star>=4 and sun>=SUN[2]: sun-=SUN[2]; form=3; t.setdefault("form3",d)
        if star==5: t.setdefault("star5",d)
        if len(t)==3: break
    return t
for rar in "CREL":
    res=[run(rar,s) for s in range(2000)]
    out=[]
    for k in ("form2","form3","star5"):
        v=sorted(x.get(k,400) for x in res); out.append(f"{k} med {v[1000]}d p90 {v[1800]}d")
    print(rar, " | ".join(out))
