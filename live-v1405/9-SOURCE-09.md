# v1405 source pack 09

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0142-part-1

Path: `ServerScriptService/BotAvatars.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e6de59a810e4ccf59f4f2304955ceaa680def6ad7984c2dde7a06fdd05a99748`.

````lua
-- BotAvatars (Tab, v63, Oct 10 2026): every bot gets a different, human-looking avatar, new each round.
-- Source: real players' avatars, read at runtime with Players:GetHumanoidDescriptionFromUserId from a pool of ~2,000
-- public, active accounts. Each bot MIXES three of them (outfit from one, hair/hats from another, skin tone from a
-- third), so no bot is an exact copy of anyone. Body-part bundles are dropped and sizes are kept normal, so they look
-- like ordinary players. R15 (layered clothing works). If Roblox's avatar service is slow, a curated fallback is used.
-- v961 (Tab, Nov 10 2026, CHEAP avatars for lag): the Nov 4 real-client lag pass named layered-clothing avatars as a top
-- lag lever, so bots now wear CLASSIC clothes only: a donor must have a classic Shirt + Pants, layered clothing
-- (3D jackets/shoes/hair layers) is never copied, at most 3 rigid hats/hair + 1 small rigid bit (glasses, backpack...),
-- and the classic block head (no dynamic/animated heads). Skin, sizes and mixing of 3 donors are unchanged.
-- Tune: MAX_HATS / MAX_BITS below; BotAvatars.CHEAP = false brings back the v63 look (layered + donor heads).
local Players = game:GetService("Players")
local BotAvatars = {}

local ID_POOL = "6jdu4,7esxo,17ccup,1i2w93,1rz34z,1z9rl0,2gyi0d,2kedr1,2kke0h,2me9rv,2o67ch,34yf12,49v6mf,4x72m6,599ahd,5nur2t,5whyik,7e8a4c,7kgarm,7x1mmc,80y94h,811fd9,8l3qek,8l5djk,8l85hv,8yyqcw,98rsbl,9gxlkn,9suqvp,a0uayn,aae77n,ao49n2,awuc19,ayqozm,b27891,barvde,beowz3,c19qxl,c1h3zz,c2nkr6,cs5cd4,domso0,dpi4fy,dsg2vc,dvkh3s,dwozwm,e5vvkw,ezuyxa,fg5t6g,fsvx2m,fxmq8q,gkgsrw,gyuax8,gzln7m,ii4f1c,iicy80,iv07ym,izhn1i,j9lpkg,jdt8zp,kea3vu,l8qguo,l9wm00,lg49ew,liizbl,lwj85h,mdtalf,mipzbn,mk47yr,mr6zt2,muwwqj,n56vou,naz55t,nwzrub,o4odse,o6tpsf,o7ovhc,od8p32,oiq52u,omw5uy,oon22c,opdn1g,ovnq33,p6qdve,p7ljxt,paydye,pht02l,pikq5a,pji027,pxnob8,q1iajm,q1ws3s,q5svwm,q9bhc6,qchqjy,qd3pyb,qlvguc,qzlso1,r5nzzj,r719pz,r9ner0,rdnmh5,rfmncn,rrtpr6,rtdd83,s06b48,sk6uzz,su133u,svby7l,t14g6g,t1ywm9,t4xwqe,tbebdc,thasc9,thz8ko,tl0iey,u3bdih,ua11yn,ud6u54,ud8pbk,uhyhvi,ujaoxn,umrajn,unqv53,up4n5b,ur4jon,uwerb0,v153qq,v6r3wu,v87gyt,v9quo2,vqvaly,vuqbzk,vwvtex,w0xcwb,w6tek2,w78kzo,w88uxn,wb3fc0,wce5gr,wdq95p,wi82kr,wxeddk,wz0ohx,xashdl,xcxu9w,xoqadv,xsycxt,y2r5fw,y30rkz,y48yhy,y4kg7x,y5vlyn,10fauji,10imv01,10iw13m,10m6rl7,10xrvl0,111m2qo,113dxp9,115u49z,1171pzb,117h511,117k4d1,11gago1,11nszkg,11qwk7a,11wir14,11x2sre,1297ba1,12a17nj,12cgrkk,12elzdb,12g8s7k,12kk9dk,12tozdb,12y46n1,12ya7wu,1327dun,132tvh8,137pypy,13868xz,138pbzu,13ebvpg,13j330k,13rh0mb,13veu1i,140n0rl,141qlhq,146tiwl,14eoknz,14et8zm,14ghtfr,14gyxgv,14naqdj,14ql1ae,14rgob4,14vm9xh,1586y6d,15q9dnm,15wl7kl,160vvub,16d6ut6,16i3b10,16n26fg,16p04cq,16px8n2,16rct4q,16zhz7v,179eyvz,17efid5,17gccke,17hfcp1,17ncxox,17zuxbs,181ieuf,182aehk,18e0934,18iwln7,18jq31z,18uizkn,19b7v4a,19cmx0g,19ombfe,19ydp6t,1a37tm2,1a6fmnf,1a84hth,1acdnxy,1adwrxf,1aovhgw,1ap5lhq,1bal4j8,1bj7f7x,1bou1jv,1buimf6,1c25gmv,1c80cj3,1cg1893,1clrul3,1cpaeup,1djxkhh,1dx98wo,1dxizxn,1dylaqv,1dzkvrf,1e7m8e8,1e894tq,1eak4ic,1ebawxr,1eh79nl,1ekdsu6,1ekfy4o,1et36zo,1eutesy,1ezdkta,1ezlyp1,1f68p8e,1f6xasr,1fazqqp,1fe0gzg,1fkfxlx,1fmor81,1fmx9f2,1fr415v,1fzki70,1g85or3,1g8sdiw,1g98oan,1ghtptw,1giay24,1gmq54g,1guy98k,1h6k28s,1h94jyr,1hibogg,1hn5xde,1hsuxuj,1hx1ze6,1hy3s60,1hyxbsg,1i22qps,1i98cnx,1iepsjl,1ierajs,1ijma17,1ipybi0,1itxgnn,1iw0eqs,1j0imws,1j2casc,1j6tsm2,1jagr2k,1je4q25,1jg4agu,1jy4jvm,1jze36l,1k4yoi1,1k8ft9a,1kg0rm2,1krq26n,1kxlv23,1kxy80c,1kyaklx,1l50106,1lcldo8,1lnb9ts,1lpu8ck,1lqn9hd,1ltfo53,1ltlogi,1m2bht0,1m2qn4y,1m9dxsp,1mea9fj,1mhj8ul,1mmyzyi,1mn6fib,1mp5r5s,1mq1efd,1mq2f9u,1mq4if9,1mr0v3q,1mugzk7,1mwdnro,1n02ti9,1n3bsyx,1n79z5q,1nczudg,1nfg73o,1o84qxa,1o9joj6,1odt4t5,1on511w,1onfjav,1ooqkjv,1ot15d3,1ovom87,1ozqeqs,1p2r2au,1plhemp,1pne2n7,1ppnn1e,1ptskt9,1pvsw2i,1q0vnvf,1q74n8u,1q82zl1,1qspda2,1qxolgh,1r0sc52,1r413ux,1r4rl0l,1r7s3p8,1rcfrxv,1rerlov,1rhmwwp,1rhwn2j,1rlxb3v,1rngffg,1rohr42,1rousxl,1rpj2jk,1rpxjmf,1rs348e,1ryiy4n,1s7jo2p,1sbsru6,1shrab6,1sjptjt,1sl5yex,1ssz247,1sxf5u1,1t3lmhe,1t792th,1tbmsdf,1td4p3a,1trhu49,1ts2npt,1tuaq8m,1tys5p3,1u900c1,1u9d16y,1ucoibc,1ugjkv9,1urnim8,1vmqs1l,1wco3g4,1wg60sv,1wgosvr,1wnhvul,1wz5uq9,1wz86w4,1x2wkyc,1xagdj0,1xletlu,1xp6nfu,1xqo23x,1xvuojb,1y1h8qg,1y5tisz,1y5w6yk,1y5xak6,1y92m5m,1ybf64h,1yd5197,1ydl6iy,1yxn26c,1z87vy1,1zbtqii,1zj38yw,1zk3pto,1zmo2g5,1zny5l6,1zoi637,1zqtbjh,1zzxubq,206fzjb,2092hqa,20amtgw,20g7i39,20jd79c,20ml57k,20q6zbw,210ip9o,21gabez,21iehd8,21kq3h6,21rcurc,21sp7vz,220e0vb,2229a0k,225tjnk,228c72t,22ebx71,22pj3zk,22pr6bq,22w6vsi,234jy25,236mkng,23g2l2n,23izy68,23wzlc8,23yz99p,23zou6j,246lhbt,24aq9v8,24bm6m3,24h830y,24qp33h,24r1vl6,24ubuff,24wmr0b,258r856,25etncf,25fddv5,25inl81,25ioz8b,25m8hzw,25o3cs5,25rq0ni,25vrpzj,25wssg0,2601fyn,26agegn,26e0hwx,26kv1zi,26ob0mm,26w9jsl,26x7438,26xavjb,26y811t,26z5i3w,276rxur,2780pnz,27ahypc,27dmor0,27lcksl,27n1uzo,27tjakm,27wmn8d,27xb7v2,287f6qc,28a7hoc,28c6ffg,28der8j,28ic8rk,28pzhqg,292px5f,29a9qxf,29al4hc,29axaug,29bh8xf,29ea5e7,29eh2dp,29gtzpf,29hjz4i,29keh1o,29qbg3w,29s6xor,29vvkip,29z9iz3,2a4f05e,2acbqmr,2adf853,2adx492,2agqnix,2ajmk59,2almixp,2anffn9,2aq43n1,2arlmvu,2au5lr7,2axw28r,2ayi32g,2az4l9c,2b2bepv,2b4gkx9,2b6zo70,2bczlbt,2bdkhct,2bglriv,2bhpvp4,2bi1vsr,2biaf0c,2bmjwzt,2bot0zj,2br97pj,2btzy68,2bvbjof,2by3x9i,2c0pwm3,2cct3bv,2cdokb7,2cgz6mf,2ciz8m4,2cmnq2v,2cmsn6x,2czn7do,2daxpb0,2deg6pp,2dhubtq,2dq4yjw,2dqrffo,2dxl84s,2e2toq9,2eaq0us,2ebej0x,2ebewp2,2ebqvwu,2eewl4f,2efxftw,2efyeji,2epbybo,2epsuv1,2eu5eov,2ewmo3f,2ezhx60,2f3mbz7,2f6iaii,2fa18m8,2fgxei9,2fnnn96,2fo1joq,2fv6xeg,2fyonkn,2g754w9,2g7jb55,2g8w4ig,2gavisx,2gegq2p,2ggecj6,2gk7jxz,2gmdadc,2gqs1xy,2gulc86,2gyybfq,2h4030p,2h4u8mv,2h5ng57,2ha4bzh,2hbw6im,2hc3w98,2hdie2g,2hi9zei,2hj4u2r,2hkhbkj,2hmg53b,2hn3xte,2hrz19d,2hw59yz,2hybch0,2hyc39x,2i0xp04,2idf7xm,2ieisx0,2iew4sz,2if06vc,2ifr3xq,2ii0ev2,2infowp,2ipt4zv,2iv3fqa,2iw998o,2j4ekch,2j98bg0,2j9cgph,2jk602s,2jnmaj5,2jo960k,2jswlko,2juknth,2k1k2i9,2k1lljy,2k365n5,2kbpp4n,2kc08it,2kn18ts,2kquc24,2kx50j9,2kzloyw,2l1w9oq,2l700o0,2l71xr1,2le7nbx,2lendzo,2lobt2u,2lrpd6r,2lu2gl4,2lxhrmc,2lxxq2j,2m81xsj,2m9k6q4,2mbc9bj,2mbnshu,2mbwpek,2mbztc4,2mnfjqx,2mqmxks,2mu3i29,2mufdjk,2mwd73o,2mxvawo,2mxy8yo,2n0roiq,2n5xqou,2n7fp7o,2n863x5,2ni0wwu,2nktx0w,2nmwg6q,2nmzpou,2nrpvyx,2nzdk4u,2o722jy,2odaxkn,2oq6w6t,2otsjtk,2rh57a9,2rqsnq4,2rvdgxf,2rywclu,2s4r6us,2s55zzs,2sipgxd,2so1gd2,2sud7ki,2szewgk,2t2f702,2t6thw8,2tclzl3,2thogwu,2tkecew,2tki14q,2tpiz6k,2tuayqz,2u5neeg,2u6emn4,2ufavtf,2uh9dj7,2uiwece,2uk4at6,2ukvztn,2uniob8,2uoqa4d,2uwfjg9,2uydh97,2uz5pqf,2uzqbpd,37s4zaw,37tfynn,384yqca,388ghwz,38cvz2c,38f0x0z,38p1v4r,38vyh30,391yym7,39749u5,398uvdb,39azcmt,39bugie,39g3nkx,39ryf9a,39wvti2,3a4iy35,3a4kpe0,3adcg52,3apjeao,3b1yblk,3b2s61d,3b7jv2t,3beb5y2,3bfsxhg,3bn7evu,3bnvh0l,3bolhuf,3btfqgt,3bwhogx,3bznmim,3c4bzzv,3c4ohbn,3cauhum,3ccf1vu,3cgoxf2,3ckw01h,3cpwb86,3cz2zp0,3d5mouo,3dbfw44,3dblh0u,3ddtiz6,3dnocvf,3dqdzrs,3dvz4iz,3dxds2r,3e0l5ox,3e90ns8,3ebyr8d,3ej7aeu,3ektt1g,3enns4l,3enrevy,3enrin0,3eofkvu,3eqxkvg,3f4zspx,3fc5yjn,3fcqfc6,3ffx6xc,3fkwz5t,3fmvplu,3foa5yd,3ft8bb4,3fy0czn,3fygj9r,3fyq1vd,3g4f6x1,3g9f9uv,3gbt2lm,3gohq6e,3gpeqwj,3gweu9l,3gzgc2q,3h14nko,3h8f0rx,3hag1g5,3hag9b0,3hgad6u,3hh31b7,3hj45rv,3hjg2tk,3hqdohi,3hqtqad,3hv72c1,3hy35vn,3i38aaz,3i4srys,3i51k4m,3i56ole,3i5ao6f,3i5otmr,3igfpjx,3itibk2,3ivdd67,3jaupz5,3jbiede,3jgr007,3jovzae,3jrpdc8,3js7da6,3juehpo,3jv0ume,3jwbzdy,3jwq6ef,3k4feln,3k4w8xj,3k5i3es,3k8knq3,3k979sx,3ka68i1,3kdsjhg,3ki70b7,3kid3ri,3kkcpwn,3kl6j1v,3kngjem,3kpqhb7,3kxnaim,3kyggut,3l1ysna,3l2l5zk,3l4qnom,3l5xe56,3l8pju6,3l9dpi6,3lb5h8n,3lbllpd,3ldggec,3lg1vpe,3lg6ggt,3lx6cuf,3m3xvoe,3m9w4l2,3maw8ny,3mbky26,3mgp6mi,3mluche,3mmfp34,3mnnygh,3msqeqe,3mu6uel,3mub9to,3mwd2e1,3mwo5hg,3myba1a,3myv11h,3n3e0tu,3n6rguz,3na9hpc,3nczh9s,3necj3f,3nk0uns,3nl5mw3,3noull9,3nqxy3w,3nrt56e,3nwo268,3o20k7k,3o2ek9c,3o3pvrw,3o4cwwn,3o6hjef,3ob0p9t,3ofi8rl,3oizh57,3ol9k70,3ol9kps,3om2r2o,3om9kel,3os8nm4,3ot05xw,3oycfe0,3p3f7et,3p3onl3,3p5xkdj,3p9ysqe,3paf6a8,3pf0put,3pj0yoe,3pnamud,3pnxf9w,3ppo4bj,3pr1l25,3ptpz7l,3ptvwp1,3pujymz,3pvkl5o,3q2yc3q,3q64szb,3q748mi,3qin69i,3qlo7u9,3qtw8xd,3qxkies,3r0puue,3r1mn4g,3r29mdn,3r5r02n,3r7sa5o,3r8m2ay,3rbgxuu,3rcxots,3rf36rm,3rghz47,3rrgnwm,3rtl4lj,3sb64vn,3sen6hz,3shfc6k,3sjko7w,3sk1cwb,3sm8z98,3smdi3n,3sp2kld,3sru3e3,3sxsbqk,3szg7wm,3t07mlx,3t73pkc,3ta1ybt,3tcfrab,3tkgppb,3tm8e1w,3tnyprc,3tqpsl0,3trgb6w,3trqmni,3tv5trt,3tvzjdw,3tz7cra,3u0hz9z,3u2wewr,3u81sx1,3uairtk,3ub9b8m,3uddu2d,3ughqgk,3uxsq8p,3v0efsd,3v694km,3v9fymh,3vdbh2l,3vds1w8,3vgmj6y,3vmwm4c,3vuizsw,3vwj1mf,3w05fxq,3w2z994,3w4esny,3w5n4su,3wajfw8,3wcckg2,3wec06u,3wjbfxb,3wl63ay,3wo0vst,3wt7gt3,3wyj2qd,3wyq3j9,3wz7rxi,3xb87vf,3xfupho,3xggtct,3xi8vgq,3xna4jj,3xsc3w8,3xzykkc,3y00hyz,3y0y9u3,3yfmedq,3yfud75,3yonrjh,3yputna,3yti45e,3z237mi,3zdi9dy,3zjotww,3zna0nu,3zpbvh9,3zso5uk,3zsyjk6,3zult5n,403xl1j,404yxib,4051vax,40991kk,409noi1,40et01k,40fqxu9,40j65on,40osme8,40qhlfr,4102wyw,410szfu,4116yff,4125s2s,416iv1s,41k277f,41kh8g8,41lrpw6,41qlpt5,41sxr45,41yrczy,41zom7k,4221lne,428f6fk,429kb7n,42d66n6,42frc71,42g5f34,42j557o,42os9az,42txddf,42vbhx8,434ir31,43e524u,43hl0fi,43mgaeg,43n4uta,43nmmxz,43oag1z,43ocudp,43p4qv1,43pbv01,43um3gd,43v0a96,442f4z4,446o4bf,4480e0l,448h427,44jinh9,44ms3cr,44nwmd4,44tla6p,44x3ktv,451cnpr,453p881,454gb3d,457gcbk,45a1srv,45fd5s8,45g2s10,45gz0h1,45i7bz3,45lh6in,45p4b5v,45ubt6g,45uu9ll,45wpji4,45x7ay6,45yqejh,465eh67,46b1v0r,46cgyd1,46g3776,46morr7,46neh4j,46ppqyn,46psvb0,46sdccn,46v2tw6,46vi44h,46zi8rw,4713547,47ah7wr,47bn7yv,47m3b9w,47ojnn3,47ol8y3,47tczsd,47vq522,47zqhps,484r10l,4861wu5,4884s6n,488st2a,48bktl5,48d1ywp,48f6jms,48hlwyn,48j03te,48k5rr3,48k7qqu,48nxt7z,48qyu7b,48tzvjh,48uo8bp,49bax88,49hs025,49lfc47,49ls50o,4a1mwro,4arwef5,4ativwr,4av1jgw,4b6v9dw,4b9kyk3,4b9mpu9,4bbmrc8,4brq3r1,4but0eq,4c042d6,4c0z878,4c3s4on,4c7c3be,4cesmv1,4cj79of,4cotlzd,4cpy45l,4cq6u9b,4cscxkq,4cxgq48,4d1ctiu,4d3r9bm,4d5t5tl,4dav7pt,4db9a2z,4dhht6p,4di8mln,4dmf081,4dt3sec,4dvrgy9,4dwmve9,4e4g2q6,4e5x6ra,4e8f0bh,4eaib6v,4ecz9f2,4ek9esq,4el08o4,4eq5j17,4es7r0n,4esgf0t,4etaimg,4ewfxsg,4f03u63,4f8esty,4fclxze,4fgx2qm,4fjmr5v,4fn36ot,4fyc17w,4g4xwfm,4g6tvkq,4gbwphe,4gl4jro,4gz075w,4h02vwi,4h3lecd,4h3qtnx,4hbfhf6,4hbs0xt,4hcisc0,4hmglhv,4hnozfz,4hrc6bg,4hzjcn5,4i19xan,4i2mz01,4i3pdkq,4i5uklu,4ic6jqk,4iitd7k,4ike9fb,4ios56p,4ip90q4,4isr17m,4iw0n6t,4j4m503,4j60s85,4je8ci1,4jebfts,4jil4n2,4jpjanx,4jrsw63,4jylswz,4k3yej5,4kh2zml,4ki8txb,4kl1r8o,4ktjlth,4kvqylm,4l3sstj,4ldw5bk,4lem4qn,4liqz8p,4lj0iyc,4lj0pf0,4lpsq6l,4lt5ugx,4lv7yfr,4lywndp,4lzb8zm,4m1z5nb,4m2f65l,4m51y5e,4m957p5,4mbad1v,4mcl6o7,4mtbev7,4mvpi6e,4myb1bo,4n0fbeq,4n4j1sd,4n7hunt,4nd2jwl,4nd5ez3,4nsc3pm,4nxr9sp,4nxwria,4o0u6sz,4o8t6rb,4o9aypc,4o9bld8,4ofjual,4okvmol,4omhmo9,4opq8ev,4orjuwn,4osufz3,4osz2ts,4ot9c1m,4p0pyt0,4p1ml8x,4p4afvm,4p56imw,4p6tmsm,4p9u3l5,4pfhdfg,4pgs5k6,4plqpg8,4pmgpcw,4pot3zi,4pqvx1d,4pqyxam,4pzjp5z,4q0dqqs,4q9velf,4qdqx51,4qpwelc,4qqcn7t,4qr1rd1,4qt809h,4r8zcgg,4r9d7zo,4rcj7te,4rd7lle,4redsgh,4rjfagk,4rmpa20,4rpzv50,4rqlifg,4rr8rps,4rwc35n,4s2c81d,4s51ysy,4s9yb8u,4sawxsh,4shrk8c,4sj3ezl,4sjtad3,4sm26ki,4spmbvk,4swwakw,4sx1azv,4sxocrv,4t0rmy7,4t835rp,4taqlbq,4taykpe,4tb1cs1,4tcir7z,4tffgtj,4tlax93,4tquela,4u054g6,4u65q55,4ufpmvv,4ujvhq4,4uqq003,4uvc27p,4uzi5in,4v3zly4,4v4ej77,4v7h6wj,4v85mfq,4v8qqg8,4v950lf,4ve0m2n,4vgsbhq,4vidmxk,4vmfumj,4vnuo6z,4vr1v50,4vvq002,4vywdy7,4vyyc5t,4w0denc,4w58r2c,4wb0nou,4wcl6e9,4wd1p3t,4we2uer,4wfvkk9,4wkpikc,4wlgojd,4wnok8e,4wpbd85,4wupvxr,4wv3f2x,4wwh6ye,4wxwd4b,4x109cx,4x3f9qx,4x3ob4b,4xfw8ow,4xh9uwu,4xiupp5,4xlfs8f,4xndlg0,4xnra11,4xo18p3,4xpor4z,4xqqfq7,4xrvl32,4xs97oy,4xu8u0x,4xvfner,4xvqy78,4xwnt7j,4xwzd2t,4xzek5b,4xzptp8,4y4grkz,4y6mv0e,4y9wynm,4yb93ny,4ygkkzj,4yi4s6z,4yl671v,4ynhfsx,4yp7gvw,4yz9hiw,4yzeyhr,4z10wx3,4z22n9q,4z8n9np,4z8s7lm,4zbh4cv,4zekqwx,4zgrqyf,4zgrswa,4zjl0ar,4znooyz,4znt3c1,4zsuk43,4zsww8n,4zy68og,4zyn05h,50079nn,502uvmd,505aax3,5069d7s,508pnbf,509o1gg,50a1twh,50b6mos,50dp1qd,50gcoag,50j6vdq,50jtoyg,50mbkkf,50nc4f9,50neu9i,50q7tby,50rnbji,50sm17r,50wavvu,50wmo1q,512175z,517ydmq,518v033,519t7vv,51cy2z9,51gyj97,51hy3s7,51iirsf,51krvq4,51kwucv,51luvkq,51lvccr,51n5lpk,51ofn1w,51ofr8f,51pv9z6,51qj012,51sjbbt,51wnfis,51xhdyo,522z4lc,5267x1s,526wsmc,5294521,52dk4vh,52io02r,52isrx0,52jc5jf,52k2yyc,52lgj7z,52mo82h,52nznzl,52ocypg,52odwhi,52oyezj,52p9lko,52svy0n,52w3or6,52xc8c2,52zb88m,530rc3p,531nw7b,532f6b1,5339hwn,536abnw,536ak5y,536ak7x,536elfw,536elgl,536f5wp,536f5zg,536hcbb,536hcc4,536hqp2,536hqtr,536i6r2,536i6rl,536iaxd,536ic7s,536icjy,536idqw,536if4z,536ifwz,536ig8f,536ig99,536iilz,536iiwe,536ikfx,536il66,53aeinu,53c6vbs,53f1d6b,53fx0ks,53ksbzp,53mxjf6,53q5mgk,53s337b,53t6mku,53tepil,53tzq33,53uw5wo,53xgiri,53ysebw,541ljyy,5429yzt,5438lei,543pn3c,547q25q,54f6phe,54f6vy3,54f71a2,54gqlx7,54h92vv,54i4w6x,54jjzly,54kppqs,54msmcw,54ny9wg,54r08xb,54rtjle,54snpi8,54tc2st,54u2lg7,54ucp0f,54v63zg,54w7ic3,54y4d04,54yypjl,5511vsq,553x29f,553x2lo,553x3qx,553x4ts,553x7gq,553xbnj,553xdj0,553xdj1,55904b3,55977df,55bcvqq,55c78c7,55dimk4,55dt7nl,55fei6u,55hbmb1,55hqiqn,55i1arl,55npu2p,55qhtgv,55s2989,55s63l1,55s65up,55s65uu,55s66zt,55s67r9,55s68h6,55s69mf,55s6a07,55s6a0a,55s6a0k,55s6ar8,55s6arb,55s6arc,55s6bwq,55s6d0i,55s6dsc,55s6dsg,55s6fbd,55s6fop,55s6h70,55s6hjw,55s6j30,55s6ju6,55s6jub,55s6juc,55s6jue,55s6k85,55s6km8,55s6lrz,55s6mjb,55s6ofh,55s7w7v,55t2ynm,55tipaj,55tmpyo,55v6pl0,55vgkii,55vkn9b,55wjlok,55x9cs9,55xajpz,55z9kke,55zzoxd,560newc,564etcy,56694z9,566eots,566k1fo,56c6lgo,56daxho,56e6kwj,56ekviu,56fud16,56fufnl,56fug0f,56fujgk,56fun8s,56fuqb5,56fuwcr,56h54z3,56hbgyy,56l1lg4,56lz46j,56mwa91,56nonbg,56nqdn1,56nqf3e,56os6b3,56vd8yl,56wavu5,571rjht,572v629,572zu3a,573u8r9,573u9ip,574bf9q,577tz5i,57840q7,578n3w8,579fym6,57a7z36,57alyid,57b68zu,57be3py,57bjdfs,57bkg35,57bkgv8,57bklrc,57bknnh,57bko12,57bp7w8,57c4d03,57cm1cc,57dgui9,57dqlmq,57gmp7d,57gwsjg,57iabfj,57iyi99,57kxssk,57n8ekr,57rxkxd,57soiuz,57t9n1v,57td6wc,57tdflc,57tdhui,57tdll6,57uabew,57vza5c,57wqedw,582jaea,582k9ii,582k9wn,582kaob,582kcit,582kdpb,582kes8,582kesg,582kh1v,582khfk,582khsu,582kilh,584dknl,5860k82,586g2yu,58ag6lx,58ba4r2,58destn,58e95rw,58gqr9j,58hiaow,58hxj9t,58itkms,58j6w4l,58kytmi,58kyvho,58kyx1x,58kyzb2,58kz467,58qhhwp,58r0qw8,58t4lht,58t4mzn,58t4oue,58t4syz,58t4v7n,58t4v7q,58wqca4,58x18cp,58x8bor,58xc5no,58xeusl,58xeusn,58xey57,58xf011,58xf2b8,58xf8qh,58xfmko,58xjt8p,58xy609,59134la,591n8ah,5940me9,596cehl,598r312,59atxiw,59eviw6,59f8the,59f8w2n,59f90ow,59f94sm,59f95yb,59f96op,59gatbo,59j2ned,59nekkg,59nkori,59op413,59ptq7b,59scyct,59sdho2,59sikzv,59silrn,59siqn0,59siv4j,59skdpx,59skfkf,59skfz0,59skgbt,59skh2q,59skh2s,59skh2y,59skht2,59skht5,59skhti,59skikl,59skkvz,59sklz0,59tzyci,5a1euog,5a1nnub,5a1tsib,5a5xdpo,5a6729a,5a6s7tp,5a79bop,5a7l3f6,5a7u989,5aauli5,5aavh72,5ahx5xl,5ak2bqd,5amxjav,5aptsnk,5apwv5y,5aq4643,5aq46vs,5aq48r9,5aq4c99,5ashd5k,5atyqkg,5aua8p6,5av7zwk,5aye8bt,5b1demw,5b29l40,5b5v64c,5b6a9nx,5b88apm,5b88d0x,5b8icai,5bav1l3,5bcuipz,5bdw2va,5bekp92,5beoinm,5beokyp,5beom34,5bepiih,5beplkq,5bf67x3,5bggv5n,5bgusfn,5bh1xsy,5bhb89t,5bib4pe,5binngf,5bj6do3,5bk40is,5blc4o5,5bnfwbf,5bp6dqx,5bqm70k,5bqwq7l,5bryjbf,5brz68g,5brzfpm,5brzls3,5bso45a,5bt51eu,5by66gy,5bycbmq,5byfmx1,5byg1ce,5byg4et,5byg4f0,5byg8in,5bygaui,5bygbmc,5bygdh5,5bygg4i,5bygis3,5bygis5,5byiolm,5byy0ek,5byzyda,5bz2lde,5c14743,5c1g1aw,5c3mqkh,5c3n6av,5c3v9ap,5c3ve4l,5c3xy8k,5c41ufj,5c5pqe1,5c5w3yf,5c5xx16,5c61zrb,5c83mqe,5c983wo,5c9b0oq,5cc6j56,5ccokdm,5ccu7le,5cdav6s,5cdnnps,5cehuuj,5cgaeyw,5cgnsnl,5ci7wl2,5ciq7nl,5ciqs3z,5ciqsib,5ciqtz4,5ciqurt,5ciqwmg,5ciqx09,5ciqxs6,5cir4ex,5cir54x,5cir5im,5cir5xu,5cir7dl,5cjvbrp,5cl5eip,5cl5fz8,5cn06kd,5cn4t9i,5cn5gco,5cnc0aq,5cngsut,5cpf7ay,5cq486w,5cq84hi,5cqmkni,5cr7p5k,5cruow4,5csl682,5ctjfm9,5cwf9g1,5cxoxoa,5cxxh46,5cyqflz,5cz2j96,5czoufe,5d1qkjl,5d2708q,5d2djnd,5d2djnj,5d2dojn,5d2dvq1,5d2e3rr,5d2e5oj,5d2e9ht,5d2e9si,5d2eftd,5d2f1n2,5d2t79v,5d3sp3k,5d4gd1y,5d65pd9,5d6hktt,5d6o439,5d90h50,5d9t71o,5dbmldf,5dbx0lp,5dbxbme,5dbzely,5ddq80b,5dgad4x,5diwwfv,5djau6h,5dlefiw,5dlehs1,5dlewmd,5dlexdm,5dleyis,5dlez9k,5dlez9n,5dlf14y,5dlf5an,5dlf6t9,5dlfalt,5dlfe0y,5dr8vv3,5dsj8pt,5dssein,5dsz70f,5dtavl1,5dutqnc,5dvish2,5dvm9wx,5dvvyxn,5dvx9zx,5dvy982,5dwmhyz,5dwtn43,5dx8cev,5dxdr71,5dxpzfn,5dyglma,5dyhmaw,5dzvl5e,5dzxly6,5e02w0k,5e0c0if,5e0dkls,5e1iegh,5e23ty5,5e29hvf,5e2skwk,5e30zr5,5e32yq7,5e38d18,5e38tsm,5e4d4ip,5e4xe7d,5e4xggq,5e4xicx,5e4xj4k,5e4xj4l,5e4xq8r,5e4xsjz,5e4xsxs,5e4xu34,5e4ypbx,5e5onkp,5e65s8f,5e6u1uu,5e75hwx,5e78kq0,5e79pu7,5e7ou2h,5e8pryh,5e8wjyq,5ea11nu,5ea3j9l,5ebdfip,5ebed94,5ebepdt,5ebeph7,5ebeqaa,5eber52,5ebewey,5ebgfy7,5ecjgx5,5ecl8ce,5ecnb6w,5edht2n,5eeca02,5eekf60,5eew00i,5efmgph,5efs2lr,5eftgo4,5egm7vx,5eh30r9,5ei6ye1,5ej4yr8,5ejys92,5ekll8g,5el28sa,5eldors,5emy3a3,5ennb28,5enndpz,5eonceu,5eonhne,5eono51,5eonplt,5eonpyf,5eonqfc,5eozi72,5ep09ga,5epoxvq,5eqm6uf,5eqo47x,5eqo7ko,5eqoayf,5eqrn6j,5er0rhz,5erfvjc,5eroix3,5eso767,5et78a6,5etffo9,5ethhfn,5ethqbq,5etoigt,5etqjn2,5etrp1c,5etzor0,5eu1vo6,5eu4v0g,5eu7gh9,5eu9y2f,5eudhui,5eunekh,5evddjk,5evzt0r,5ewc6im,5ewhocu,5ewmzqa,5ewory9,5ewr981,5ewuhde,5ex0cd7,5ex0re7,5ex5adq,5ex60it,5excpyb,5exd76a,5exed7x,5expiww,5exuqih,5exy4h9,5exyghe,5exynbm,5ey4vga,5ey5ltb,5ey8kie,5eyd4j5,5eyd60v,5eyh84m,5eykqy1,5eymnnw,5eynhxh,5eyo0ew,5eyolh8,5eyolm0,5eyp6dc,5eypyb3,5eyrwsb,5eyt11v,5eywbj4,5eyxqmg,5ez0qdn,5ez204e,5ez2rbx,5ez54aw,5ez5euj,5ez9336,5eza6h7,5ezb2nv,5ezbne8,5ezcc2h,5ezcm2g,5ezdmn9,5eziaq1,5eziiu9,5ezjrui,5ezmmy3,5ezmp9c,5ezmxxf,5ezopjh,5ezpl21,5ezq23t,5ezsdsl,5ezsjac,5ezt052,5ezu9cf,5ezuvlv,5ezw43i,5ezwa07,5ezx0xd,5ezxdo4,5ezxixl,5ezzjcc,5ezzvum,5f0039x,5f00tsn,5f00z91,5f01253,5f01ohv,5f01sr1,5f023ob,5f02kku,5f02w49,5f02w8b,5f043s5,5f048gu"

local ids = {}
for s in string.gmatch(ID_POOL, "[^,]+") do table.insert(ids, tonumber(s, 36)) end
BotAvatars.POOL_SIZE = #ids

local CACHE_MAX = 36
-- LagFixNov11 (Tab, Nov 11 2026, LAG_NOV11.md): every round used to fetch brand-new donors for every bot, so every round
-- every player's device downloaded and decoded ~60+ new clothes/hat/hair assets (memory climbing all session, a freeze when
-- the bots spawned). Now each server keeps ONE pool of DONOR_KEEP donors and keeps MIXING them (outfit from one, hair/hats
-- from another, skin from a third, exactly as before), so bots still look different every round but after the first rounds
-- nothing new has to load. ReplicatedStorage.LagFixNov11 = false -> the old behaviour (fresh donors, used once).
local DONOR_KEEP = 40
local function lagFixOn() local RSx = game:GetService("ReplicatedStorage") local v = RSx:FindFirstChild("LagFixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value end
local cache = {}            -- ready raw descriptions { desc = HumanoidDescription, id = userId }
local usedIds = {}          -- donors already used in this server (no repeats while the pool lasts)
local rng = Random.new()

local function nextId()
	for _ = 1, 50 do
		local id = ids[rng:NextInteger(1, #ids)]
		if not usedIds[id] then usedIds[id] = true return id end
	end
	table.clear(usedIds)
	return ids[rng:NextInteger(1, #ids)]
end

BotAvatars.CHEAP = true
local MAX_HATS, MAX_BITS = 3, 1
local RIGID = { Hat = true, Hair = true, Face = true, Neck = true, Shoulder = true, Front = true, Back = true, Waist = true }

-- an ordinary-looking donor: wears clothes (classic or layered) and isn't a giant / tiny / stretched avatar
function BotAvatars.isNormal(d)
	if not d then return false end
	local layered = 0
	local ok, acc = pcall(function() return d:GetAccessories(true) end)
	if ok then for _, a in ipairs(acc) do if a.IsLayered then layered += 1 end end end
	local clothed = (d.Shirt ~= 0 or d.GraphicTShirt ~= 0 or layered > 0) and (d.Pants ~= 0 or layered > 0)
	if BotAvatars.CHEAP then clothed = d.Shirt ~= 0 and d.Pants ~= 0 end -- v961: classic clothes only (layered ones not copied)
	return clothed
end

local function fetchOne()
	local id = nextId()
	local ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(id) end)
	if ok and d and BotAvatars.isNormal(d) then
		table.insert(cache, { desc = d, id = id })
		return true
	end
	return false
end

-- background top-up: a few fetches at a time, never a burst
local filling = false
function BotAvatars.startFiller()
	if filling then return end
	filling = true
	task.spawn(function()
		while true do
			local cap = lagFixOn() and DONOR_KEEP or CACHE_MAX
			if #cache < cap then pcall(fetchOne) task.wait(0.6) else task.wait(5) end -- v68: an error can't end the top-up for good
		end
	end)
end

local function take(avoid)
	if #cache == 0 then return nil end
	if lagFixOn() then -- keep the donor (its assets are already on every screen); pick one not already in this mix
		for _ = 1, 6 do local e = cache[rng:NextInteger(1, #cache)] if e.desc ~= avoid then return e.desc end end
		return cache[rng:NextInteger(1, #cache)].desc
	end
	return table.remove(cache, rng:NextInteger(1, #cache)).desc
end

local function clamp(v, a, b) return math.clamp(v, a, b) end

local SKIN = { Color3.fromRGB(255, 204, 153), Color3.fromRGB(234, 184, 146), Color3.fromRGB(204, 142, 105),
	Color3.fromRGB(160, 95, 53), Color3.fromRGB(124, 92, 70), Color3.fromRGB(86, 66, 54), Color3.fromRGB(253, 234, 141),
	Color3.fromRGB(242, 243, 243), Color3.fromRGB(163, 162, 165) }
function BotAvatars.naturalSkin(col)
	local h, s, v = col:ToHSV()
	if v < 0.2 then return false end                  -- pitch black
	if s < 0.15 then return v > 0.55 end              -- light greys / white (classic noob-ish), not dark grey
	return (h <= 0.16 or h >= 0.97) and v > 0.25       -- oranges / browns / peach / yellow
end

-- build one mixed description from up to three donors
function BotAvatars.mix(a, b, c)
	local d = Instance.new("HumanoidDescription")
	-- outfit (donor a): classic clothes, face, head
	d.Shirt, d.Pants, d.GraphicTShirt, d.Face = a.Shirt, a.Pants, a.GraphicTShirt, a.Face
	d.Head = BotAvatars.CHEAP and 0 or a.Head -- v961: classic head (dynamic heads are heavy meshes)
	-- accessories: layered clothing + small rigid bits from a; hair + hats from b (when there is one)
	local list = {}
	local okA, accA = pcall(function() return a:GetAccessories(true) end)
	local hb = b or a
	local okB, accB = pcall(function() return hb:GetAccessories(true) end)
	local function typeName(x) local t = x.AccessoryType return typeof(t) == "EnumItem" and t.Name or tostring(t) end
	local cheap = BotAvatars.CHEAP
	if okA then
		local nb = 0
		for _, x in ipairs(accA) do
			local tn = typeName(x)
			if cheap then
				if not x.IsLayered and RIGID[tn] and tn ~= "Hat" and tn ~= "Hair" and nb < MAX_BITS then table.insert(list, x) nb += 1 end
			elseif x.IsLayered or (RIGID[tn] and tn ~= "Hat" and tn ~= "Hair") then table.insert(list, x) end
		end
	end
	if okB then
		local n = 0
		for _, x in ipairs(accB) do
			local tn = typeName(x)
			if not x.IsLayered and (tn == "Hat" or tn == "Hair") and n < (cheap and MAX_HATS or 4) then table.insert(list, x) n += 1 end
		end
	end
	pcall(function() d:SetAccessories(list, true) end)
	-- skin (donor c), one tone for the whole body; odd colours (pitch black, neon green/blue...) become a natural tone
	local skin = (c or a).HeadColor
	if not BotAvatars.naturalSkin(skin) then skin = SKIN[rng:NextInteger(1, #SKIN)] end
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin, skin, skin
	-- body: no bundle parts (keeps everyone a normal shape); everyday sizes
	d.Torso, d.LeftArm, d.RightArm, d.LeftLeg, d.RightLeg = 0, 0, 0, 0, 0
	d.HeightScale = clamp(a.HeightScale, 0.92, 1.05)
	d.WidthScale = clamp(a.WidthScale, 0.8, 1)
	d.DepthScale = clamp(a.DepthScale, 0.85, 1)
	d.HeadScale = clamp(a.HeadScale, 0.95, 1)
	d.BodyTypeScale = clamp(a.BodyTypeScale, 0, 0.3)
	d.ProportionScale = clamp(a.ProportionScale, 0, 0.3)
	-- people walk like people: keep the default animations (emotes/anim packs not copied)
	return d
end

-- one avatar for a new bot; nil means "use the fallback"
function BotAvatars.next()
	local a = take()
	if not a then return nil end
	local b = (#cache > 6 and rng:NextNumber() < 0.6) and take(a) or nil
	local c = (#cache > 6 and rng:NextNumber() < 0.7) and take(a) or nil
	local ok, d = pcall(BotAvatars.mix, a, b, c)
	if ok then return d end
	return nil
end

function BotAvatars.cacheCount() return #cache end

return BotAvatars
````

## s0143-part-1

Path: `ServerScriptService/BotBackpack.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `4dc84bd3f184e94f19f45285c07c7d2453fead3ff1bff3df27b584c016800e34`.

````lua
-- BotBackpack (Tab, v61, Oct 10 2026): a bot's "Backpack". Players keep unequipped items in Player.Backpack (not in
-- the world); a bot has no Player, so its unequipped items live in ServerStorage.BotBackpacks.<id>, out of the world
-- (no loose handles falling about or getting picked up). The bot holds one item at a time in its character.
local SS = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local BotBackpack = {}

local function root()
	local f = SS:FindFirstChild("BotBackpacks")
	if not f then f = Instance.new("Folder") f.Name = "BotBackpacks" f.Parent = SS end
	return f
end

function BotBackpack.get(model, create)
	if not model then return nil end
	local id = model:GetAttribute("BotBackpackId")
	if not id then
		if not create then return nil end
		id = HttpService:GenerateGUID(false)
		model:SetAttribute("BotBackpackId", id)
	end
	local f = root():FindFirstChild(id)
	if not f and create then
		f = Instance.new("Folder")
		f.Name = id
		f.Parent = root()
		model.Destroying:Connect(function() if f.Parent then f:Destroy() end end)
	end
	return f
end

function BotBackpack.clearAll()
	local f = SS:FindFirstChild("BotBackpacks")
	if f then f:ClearAllChildren() end
end

return BotBackpack
````

## s0144-part-1

Path: `ServerScriptService/BotChat.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c0c1c68bad6adbfacdae14ec5fa7e813ca574b339b85ab3719223842e5eac6dd`.

````lua
-- BotChat (Tab, v64, Oct 10 2026): bots type like real kids — short, lowercase, sometimes typos — and their
-- messages look like players' (chat window line with a coloured name + a bubble over the head, via TextChatService on
-- each client, StarterPlayerScripts.BotChatClient). Only lines from the fixed lists below (nothing generated live).
-- v961 (Tab, Nov 10 2026, the owner: "make the bots chat more ... like a real human"): MORE chat, still rate-limited:
--   * bigger fixed lists + new moments: chatter while alive, while knocked out (spectating), in the lobby after a round,
--     blessing talk ("i got flash lets gooo", "i need chronos so bad"), "who has chronos" when a real player brings a
--     Mythical/Celestial blessing into the round, and short keyword replies to real players' chat ("ya", "lol", "hi").
--   * limits: at most ONE bot line every 6-10 s server-wide (random gap), each bot at most once every 25-45 s, keyword
--     replies at most once per 12 s and only sometimes (never to every message).
--   * safety: fixed family-friendly lists only, a player's message is only keyword-matched (never repeated or echoed);
--     nothing asks for personal info, nothing about Robux / trades / links; "are you a bot" gets silence or "lol" (never
--     "im not a bot"). Bots have no blessing, so blessing lines only ever talk about rolling / wanting one.
-- Tune: LINES / CHANCE / REPLY below; GAP_MIN/GAP_MAX (server-wide), BOT_MIN/BOT_MAX (per bot), CHATTER_MIN/MAX (how
-- often the chatter loop tries a line), REPLY_GAP. BotChat.ENABLED = false silences all bot chat.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local BotChat = {}
local rng = Random.new()
local function rand(a, b) return a + rng:NextNumber() * (b - a) end
local function chance(p) return rng:NextNumber() < p end
local function pickOne(list) return list[rng:NextInteger(1, #list)] end

local remote = RS:FindFirstChild("BotChatMessage")
if not remote then remote = Instance.new("RemoteEvent") remote.Name = "BotChatMessage" remote.Parent = RS end

BotChat.ENABLED = true
-- v(Nov 11 polish): stale item lines -> items that are in the game now (false = drop the line). Used only while RS.PolishNov11 is true.
BotChat.STALE = { ["i keep getting the freeze ray"] = "i keep getting the bonk hammer lol", ["black hole bomb is so op"] = "boom blaster is so op",
	["why do i keep getting banana peel"] = "why do i keep getting banana peel", ["frying pan is so funny"] = "the boxing glove is so funny",
	["jetpack pls"] = "rocket dash pls", ["i got a jetpack"] = "i got rocket dash",
	["how do u use the hover board"] = "how do u use the grapple hook" }

-- blessing names the way kids type them ({B} in a line). "got" lines use the commoner ones, "want" lines the rare ones.
BotChat.B_GOT = { "flash", "tank", "kangaroo", "swimmer", "hot potato", "sloth", "phantom", "web shooter", "builderman",
	"flash", "tank", "kangaroo", "swimmer", "sloth", "phoenix", "keyboard warrior" }
BotChat.B_WANT = { "chronos", "seraph", "infinity", "necromancer", "berserker", "phoenix", "keyboard warrior", "phantom",
	"chronos", "seraph" }
BotChat.RARE_KITS = { Berserker = true, Infinity = true, Necromancer = true, Seraph = true, Chronos = true }

BotChat.LINES = {
	start = { "gl", "gl everyone", "lets go", "lets gooo", "ok", "here we go", "gl hf", "hi", "yo", "this map again lol",
		"pls dont target me", "im winning this one", "ready", "ok lets go", "glgl", "ight", "hii", "who wants to team",
		"team?", "dont push me pls", "gl guys", "im so winning", "ok focus", "lets gooo", "gl all", "hiii",
		"this round is mine", "wait im not ready", "ok ok", "gl ppl" },
	hit = { "bruh", "WHY", "hey", "stop", "bro", "ow", "rude", "who did that", "again??", "noo", "pls", "bro stop",
		"bruhh", "wow ok", "hey!!", "why me", "ok who", "dude", "stoppp", "BRO", "nooo stop", "wow", "hey thats mean",
		"i almost fell", "that was close", "omg", "why is everyone on me" },
	knock = { "lol", "ez", "oops", "sorry lol", "byee", "lol bye", "gotcha", "hehe", "lol sorry", "oop", "got em",
		"bye bye", "yesss", "oops my bad", "hehe sorry", "lets go", "bye", "LOL" },
	fall = { "noooo", "lag", "LAG", "bruh", "nooo why", "i lagged", "rip", "rip me", "not fair", "how", "noo",
		"bruh moment", "i was lagging", "ugh", "nooooo", "whyy", "bruhhh", "my wifi", "that was lag", "NOOO",
		"i slipped", "lag lag lag", "how did i fall", "i didnt even move", "i hate water", "oof", "wow ok", "ugh lag" },
	win = { "gg", "ggs", "gg wp", "lets goo", "yesss", "gg everyone", "gg ez", "ez", "LETS GO", "yay", "ggg", "gg!!",
		"gg ez", "i won lol", "lets gooo", "ez win", "gg guys", "YESSS" },
	otherwin = { "gg", "ggs", "gg wp", "gg", "nice", "ggs that was close", "gg lol", "gg next round", "gg", "wp",
		"gg", "ggs", "gg i almost won", "next round im winning", "gg wp", "nice one", "ggg" },
	idle = { "this game is fun", "anyone else lagging", "my wifi is so bad", "lol", "what items do u guys have",
		"i keep getting the freeze ray", "black hole bomb is so op", "how do u use the hover board", "brb",
		"im bored", "who is winning", "water rising soon", "i need a shield", "this is fun", "lol this game", "hmm",
		"i almost fell lol", "ok im scared of the edge", "this game fire", "anyone wanna 1v1", "who wants to team",
		"i got nothing good", "why do i keep getting banana peel", "frying pan is so funny", "jetpack pls",
		"im on the middle pillar", "dont come here", "lol", "ya", "wait what", "lets team", "pls no", "im staying here",
		"bro", "the water is coming", "omg the water", "how do u get items", "any good items", "i got a jetpack",
		"i love this game", "this map is cool", "hello", "lol im so bad" },
	out = { "im out lol", "spectating", "gl to whoever is left", "who is still alive", "i got out so fast", "next round",
		"bruh i was doing so good", "this is so boring to watch", "who do u think wins", "go go go", "lol",
		"i need a better blessing", "rolling after this", "brb rolling", "ugh", "watching now", "omg so close" },
	lobby = { "gg", "that was fun", "again", "one more round", "anyone wanna 1v1", "this game fire", "rolling rn",
		"who wants to team next round", "my luck is so bad", "brb", "lol", "how many rolls do u have", "ok next round",
		"im getting better", "lets go again", "that round was crazy", "i need more coins", "afk 1 sec", "back" },
	roll = { "i got {B} lets gooo", "lets gooo i got {B}", "finally got {B}", "rolled {B} again bruh", "i got {B} lol",
		"just got {B}", "{B} is so good", "ok {B} isnt bad" },
	want = { "i need {B} so bad", "anyone got {B}", "how do i get {B}", "{B} is so rare", "i want {B}",
		"one day ill get {B}", "has anyone rolled {B}" },
	rare = { "who has {B}", "{B} no way", "omg someone has {B}", "bro has {B}", "{B}??", "wait who got {B}" },
}
BotChat.CHANCE = { start = 0.35, hit = 0.22, knock = 0.4, fall = 0.55, win = 0.9, otherwin = 0.45, idle = 1, out = 1,
	lobby = 1, roll = 1, want = 1, rare = 0.4 }

-- keyword replies to real players (checked in order; first match wins). p = chance a bot answers at all.
-- lines = nil means "say nothing".
BotChat.REPLY = {
	{ keys = { "are you a bot", "are u a bot", "r u a bot", "ur a bot", "you a bot", "u a bot", "bots", "bot", "npc", "robot" },
		p = 0.3, lines = { "lol", "lol", "lol?" }, exact = true },
	{ keys = { "robux", "trade", "free", "http", "www", ".com", "discord", "age", "how old", "where do you live", "where u live",
		"snap", "insta", "tiktok", "number", "address", "school", "real name", "passcode" }, p = 0, lines = nil }, -- never touched
	{ keys = { "hi", "hii", "hello", "hey", "yo", "sup", "hiii" }, p = 0.35, lines = { "hi", "hii", "yo", "hey", "hello", "hiii" }, start = true },
	{ keys = { "gg", "ggs" }, p = 0.4, lines = { "gg", "ggs", "gg wp" } },
	{ keys = { "lag", "laggy", "lagging" }, p = 0.35, lines = { "ya lag", "same", "fr", "ya", "so laggy" } },
	{ keys = { "1v1" }, p = 0.25, lines = { "no lol", "maybe", "later", "ok", "nah" } },
	{ keys = { "team", "teams", "teaming" }, p = 0.25, lines = { "ok", "sure", "no lol", "ya", "ok team" } },
	{ keys = { "ez" }, p = 0.25, lines = { "not ez", "lol", "ok", "bruh" } },
	{ keys = { "noob" }, p = 0.2, lines = { "no u", "lol", "ur the noob", "bruh" } },
	{ keys = { "lol", "lmao", "xd", "haha" }, p = 0.15, lines = { "lol", "lol", "lmao", "xd" } },
	{ keys = { "what blessing", "wat blessing", "which blessing", "best blessing" }, p = 0.3, lines = { "{G}", "i got {G}", "{W} is the best" } },
	{ keys = { "ya", "yes", "yea", "yeah", "true", "fr" }, p = 0.1, lines = { "ya", "fr", "true" } },
}
BotChat.REPLY_GAP = 12

local roster = {}      -- [model] = { user, display, nextOk }
BotChat.GAP_MIN, BotChat.GAP_MAX = 6, 10     -- server-wide: at most one bot line per 6-10 s
BotChat.BOT_MIN, BotChat.BOT_MAX = 25, 45    -- each bot: at most one line per 25-45 s
BotChat.CHATTER_MIN, BotChat.CHATTER_MAX = 8, 16 -- the chatter loop tries an unprompted line this often
BotChat.MIN_GAP, BotChat.MAX_GAP = BotChat.BOT_MIN, BotChat.BOT_MAX -- (old names, kept)
local globalNext = 0
local lastReply = -math.huge
local roundOverAt = nil      -- os.clock() of the last RoundOver (nil while a round is running)
local lastRegister = -math.huge
BotChat._sent = {}           -- recent sends (time, user, text) for tests / the live check; trimmed to 40

local function now() return os.clock() end

-- a new round's bots are registering
function BotChat.register(model)
	local t = now()
	local newRound = (roundOverAt ~= nil) or (t - lastRegister > 30)
	lastRegister = t
	-- v277: forget bots from an earlier round (destroyed by clearBots) so they can't "say gg" at the next win
	for m in pairs(roster) do
		if m ~= model and not m.Parent then roster[m] = nil end
	end
	roundOverAt = nil
	local old = roster[model]
	roster[model] = {
		user = model:GetAttribute("BotName") or model.Name,
		display = model:GetAttribute("BotDisplayName") or model:GetAttribute("BotName") or model.Name,
		nextOk = math.max(old and old.nextOk or 0, t + rand(2, 8)), -- a brain restart never resets the per-bot gap
	}
	if newRound then
		-- v961: a real player brought a Mythical/Celestial blessing into this round? one bot may notice
		task.delay(rand(5, 10), function() pcall(BotChat.noticeRareKits) end)
	end
end

-- small human mistakes now and then: a doubled or missing letter
function BotChat.typo(s)
	if #s < 4 or s:find("{") or rng:NextNumber() > 0.12 then return s end -- never inside a {B} name
	local i = rng:NextInteger(2, #s - 1)
	if s:sub(i, i) == " " or s:sub(i, i) == "{" or s:sub(i, i) == "}" then return s end
	if chance(0.5) then return s:sub(1, i) .. s:sub(i, i) .. s:sub(i + 1) end
	return s:sub(1, i - 1) .. s:sub(i + 1)
end

function BotChat.fill(s, b)
	s = s:gsub("{B}", b or pickOne(BotChat.B_GOT))
	s = s:gsub("{G}", pickOne(BotChat.B_GOT))
	s = s:gsub("{W}", pickOne(BotChat.B_WANT))
	return s
end

local function globalOk(t) return t >= globalNext end
BotChat._globalOk = function() return globalOk(now()) end

local function send(model, r, text)
	local t = now()
	r.nextOk = t + rand(BotChat.BOT_MIN, BotChat.BOT_MAX)
	globalNext = t + rand(BotChat.GAP_MIN, BotChat.GAP_MAX)
	do local pv = RS:FindFirstChild("PolishNov11") if pv and pv.Value == true then -- v(Nov 11 polish): calmer chat (real client: the chat box was never empty, ~7 bot lines a minute) -> about 3 a minute, each bot once per 45-80 s
		r.nextOk = t + rand(45, 80) globalNext = t + rand(13, 24) end end
	table.insert(BotChat._sent, { t = t, user = r.user, text = text, tmpl = BotChat._lastTmpl })
	BotChat._lastTmpl = nil
	if #BotChat._sent > 40 then table.remove(BotChat._sent, 1) end
	local delay = rand(0.6, 1.8) + #text * rand(0.05, 0.12) -- reading + typing time
	task.delay(delay, function()
		pcall(function() -- v68
			local head = model.Parent and model:FindFirstChild("Head") or nil
			remote:FireAllClients(head, r.user, r.display, text)
		end)
	end)
	return text
end

-- returns the line it will send (after a typing delay) or nil. `fillWith` = blessing name for {B}.
function BotChat.event(model, kind, force, fillWith)
	if not BotChat.ENABLED then return nil end
	local r = roster[model]
	if not r then return nil end
	local t = now()
	if t < r.nextOk then return nil end
	if not force and not chance(BotChat.CHANCE[kind] or 0) then return nil end
	if not globalOk(t) then return nil end
	local list = BotChat.LINES[kind]
	do -- v(Nov 11 polish): idle lines named items that are no longer in the game (freeze ray, black hole bomb, banana peel, frying pan, jetpack)
		local pv = RS:FindFirstChild("PolishNov11")
		if list and pv and pv.Value == true and BotChat.STALE then
			local ok = {} for _, l in ipairs(list) do local rep = BotChat.STALE[l] if rep ~= false then table.insert(ok, rep or l) end end list = ok
		end
	end
	if not list or #list == 0 then return nil end
	local pickT = pickOne(list)
	do -- v(Nov 11 polish, repeats): real client showed two bots typing the same line back to back ("who is winning" twice). Skip a
		-- line any bot used in the last 8 lines server-wide (tries 6 times, then stays quiet rather than repeat). PolishNov11 = false: as before.
		local pv = RS:FindFirstChild("PolishNov11")
		if pv and pv.Value == true then
			local recent = {}
			for i = math.max(1, #BotChat._sent - 7), #BotChat._sent do local e = BotChat._sent[i] if e and e.tmpl then recent[e.tmpl] = true end end
			local tries = 0
			while recent[pickT] and tries < 6 do pickT = pickOne(list) tries += 1 end
			if recent[pickT] then return nil end
			BotChat._lastTmpl = pickT
		end
	end
	local line = BotChat.typo(pickT) -- typo on the template, so a blessing name is never misspelt
	if kind == "want" then line = BotChat.fill(line, fillWith or pickOne(BotChat.B_WANT)) else line = BotChat.fill(line, fillWith) end
	return send(model, r, line)
end

local function readyBots(filter)
	local t, out = now(), {}
	for m, r in pairs(roster) do
		if t >= r.nextOk and (not filter or filter(m)) then table.insert(out, m) end
	end
	return out
end
local function alive(m)
	if not m.Parent then return false end
	local h = m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end
BotChat._alive = alive

-- v961: one unprompted line now and then: alive bots chatter, knocked-out ones talk like spectators, and after the round
-- (until the next one starts, max 45 s) they hang out in "the lobby"; sometimes about blessings.
function BotChat.chatter()
	if not BotChat.ENABLED or not globalOk(now()) then return nil end
	if #Players:GetPlayers() == 0 then return nil end -- nobody to read it
	local t = now()
	local inLobby = roundOverAt ~= nil
	if inLobby and t - roundOverAt > 45 then return nil end
	local ready = readyBots()
	if #ready == 0 then return nil end
	local m = pickOne(ready)
	local kind
	if inLobby then kind = chance(0.35) and (chance(0.6) and "roll" or "want") or "lobby"
	elseif alive(m) then kind = chance(0.12) and (chance(0.5) and "roll" or "want") or "idle"
	else kind = chance(0.25) and (chance(0.5) and "roll" or "want") or "out" end
	return BotChat.event(m, kind, true)
end

function BotChat.noticeRareKits()
	for _, p in ipairs(Players:GetPlayers()) do
		local k = p:GetAttribute("CurrentKit") or p:GetAttribute("ActiveKit")
		if type(k) == "string" and BotChat.RARE_KITS[k] then
			local ready = readyBots(alive)
			if #ready > 0 and chance(BotChat.CHANCE.rare) then
				return BotChat.event(pickOne(ready), "rare", true, string.lower(k))
			end
			return nil
		end
	end
	return nil
end

-- v961: keyword replies to a real player's message (only keyword-matched; their words are never repeated)
local function hasWord(msg, key)
	if key:find(" ") or key:find("%.") or key:find("%d") then return msg:find(key, 1, true) ~= nil end
	for w in msg:gmatch("[%w]+") do if w == key then return true end end
	return false
end
BotChat._hasWord = hasWord
function BotChat.replyTo(message)
	if not BotChat.ENABLED or type(message) ~= "string" then return nil end
	local msg = string.lower(message)
	if msg:sub(1, 1) == "/" or #msg > 200 then return nil end
	local t = now()
	for _, rule in ipairs(BotChat.REPLY) do
		for _, k in ipairs(rule.keys) do
			if hasWord(msg, k) then
				if not rule.lines or rule.p <= 0 then return nil end
				if t - lastReply < BotChat.REPLY_GAP or not globalOk(t) or not chance(rule.p) then return nil end
				local ready = readyBots(function(m) return roundOverAt ~= nil or alive(m) or chance(0.5) end)
				if #ready == 0 then return nil end
				local m = pickOne(ready)
				local r = roster[m]
				lastReply = t
				local line = pickOne(rule.lines)
				if not rule.exact then line = BotChat.typo(line) end
				return send(m, r, BotChat.fill(line))
			end
		end
	end
	return nil
end

local function hookPlayer(p)
	p.Chatted:Connect(function(message)
		task.delay(rand(0.8, 2.2), function() pcall(BotChat.replyTo, message) end) -- reading it first
	end)
end
for _, p in ipairs(Players:GetPlayers()) do pcall(hookPlayer, p) end
Players.PlayerAdded:Connect(function(p) pcall(hookPlayer, p) end)

task.spawn(function()
	while true do
		task.wait(rand(BotChat.CHATTER_MIN, BotChat.CHATTER_MAX))
		pcall(BotChat.chatter)
	end
end)

-- test hooks (Lune harness): reset state / fake clock offsets
function BotChat._reset()
	table.clear(roster) globalNext = 0 lastReply = -math.huge roundOverAt = nil lastRegister = -math.huge
	table.clear(BotChat._sent)
end
function BotChat._roster() return roster end
function BotChat._setRoundOver(t) roundOverAt = t end

-- round over: the winning bot may say gg; a couple of others may too (even ones already out, like real players)
local hook = SSS:FindFirstChild("BotChatEvent")
if not hook then hook = Instance.new("BindableEvent") hook.Name = "BotChatEvent" hook.Parent = SSS end
hook.Event:Connect(function(what, winnerModel)
	if what ~= "RoundOver" then return end
	roundOverAt = now()
	if winnerModel and roster[winnerModel] then BotChat.event(winnerModel, "win") end
	local others = {}
	for m in pairs(roster) do if m ~= winnerModel then table.insert(others, m) end end
	-- v961: up to 3 others, spaced past the server-wide 6-10 s gap so their "gg"s can actually land one after another
	local first = (winnerModel and roster[winnerModel]) and 10.5 or 1
	for i = 1, 3 do
		if #others == 0 then break end
		local m = table.remove(others, rng:NextInteger(1, #others))
		task.delay(first + (i - 1) * 10.5 + rand(0, 2), function() BotChat.event(m, "otherwin") end)
	end
end)

return BotChat
````

## s0145-part-1

Path: `ServerScriptService/BotManager.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `271dfb2728371f5ff0e6181201d35e49a99e575132da11a4bb396bc88ef0342f`.

````lua
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")

local BotManager = {}
local botAI = require(SSS:WaitForChild("BotAI", 10))

local PLATFORM_OFFSET = Vector3.new(0, 5, 0)
local BOTS_FOLDER_NAME = "Bots"
local ARENA_MAX_Y = 300
local usedNames = {}

local FIRST_NAMES = {
	"Noob", "Pro", "Epic", "Dark", "Shadow", "Frost", "Blaze", "Crimson", "Sniper", "Spartan",
	"Ninja", "Mega", "Ultra", "Hyper", "Zesty", "Lil", "Big", "Savage", "Toxic", "Volt",
	"Rocket", "Ace", "Blade", "Venom", "Pixel", "Lucky", "Swift", "Cosmic", "Storm", "Ghost",
	"Turbo", "Rapid", "Thunder", "Cyber", "Inferno", "Lunar", "Solar", "Astro", "Nova", "Neon",
	"Frosty", "Salty", "Cheeky", "Wobbly", "Grumpy", "Jolly", "Lazy", "Mighty", "Sleepy", "Snazzy",
	"Funky", "Gloomy", "Hasty", "Nifty", "Petty", "Rowdy", "Sassy", "Wacky", "Zippy", "Bouncy",
	"Quiet", "Rusty", "Shiny", "Spicy", "Sturdy", "Swiftly", "Tiny", "Witty", "Zany", "Brisk",
}

local SECOND_NAMES = {
	"Slayer", "Master", "Destroyer", "Warrior", "Wizard", "Hunter", "King", "Queen", "Boss", "Legend",
	"Beast", "Hero", "Player", "Dude", "Guy", "Sniper", "Blade", "Ninja", "Savage", "Gamer",
	"Wreck", "Storm", "Fury", "Dragon", "Wolf", "Panda", "Tiger", "Hawk", "X", "Z",
	"XX", "YT", "OP", "Pro", "God", "Wiz", "Killer", "Lord", "Ruler", "Reaper",
	"Pancake", "Waffle", "Noodle", "Muffin", "Pickle", "Nugget", "Taco", "Burrito", "Donut", "Potato",
	"Tomato", "Cactus", "Raptor", "Moose", "Goose", "Fox", "Otter", "Badger", "Llama", "Capybara",
	"Biscuit", "Cookie", "Fudge", "Nugget", "Wombat", "Ferret", "Meerkat", "Pigeon", "Narwhal", "Yeti",
}

local SUFFIXES = {
	"", "", "", "", "", "123", "456", "789", "999", "7", "22", "33", "55", "99", "XX", "YT", "OP", "Pro",
	"_i", "_v2", "_real", "_off", "_ttv", "_youtube", "_plays", "_live", "_gaming", "_clips",
	"_official", "_fn", "_gg", "_wp", "_ok", "_lol", "_xd", "_1", "_2", "_3", "_4", "_5",
}

-- v975 (Tab asset check, Nov 10 2026): bad catalog ids removed/replaced. Shirt 5906924178 is deleted/moderated, 2547139 is an image (bots got
-- the grey default shirt); pants 2547137 is a model (grey default pants); all 5 old faces were places/images (never applied, default face);
-- 6 of 10 hair ids were images / a place / a t-shirt / a mesh / deleted (no hair). Faces now = default + free Roblox faces (checked on a live server).
local SHIRT_IDS = { 607785314, 855766176, 3475840, 5859953144, 83326832, 144076358, 10325214, 1806287 }
local PANTS_IDS = { 301811432, 855781078, 1804823, 11658820459, 10045639, 144076760, 12753043, 1804739, 6114889177 }
local FACE_IDS = { 0, 0, 7074764, 20418658, 8560971, 7074786, 7074729, 209994875 } -- 0 = the default smile; Chill, Err..., Stare, Check It, Glee, Smiling Girl

local HEAD_IDS = { 10638267973, 122135645989195, 11308945948, 15093053680, 93075310246069 }
local TORSO_IDS = { 12995020128, 2506732473, 17754346388, 376532000 }
local HAT_IDS = { 607702162, 18482382, 5731050224, 397906657, 1039433, 1230405253, 1081300, 19027209, 1045408, 81688900, 74225426, 52554739, 709229469 }
local HAIR_IDS = { 293313637, 62234425, 451220849, 48474313, 48474294 }
local FACE_ACCESSORY_IDS = { 19644587, 14271474748, 13502328938, 376526673, 190247659 }
local NECK_IDS = { 18133478058, 11444808160, 5944293644, 28502997 }
local BACK_IDS = { 12335235049, 67996263 }
local SHOULDER_IDS = { 106709021 }

-- Curated real Roblox outfit snapshots for guaranteed visual variety.
local REAL_AVATARS = {
	{ head = 10638267973, torso = 12995020128, shirt = 607785314, pants = 301811432, hat = "607702162", skin = Color3.fromRGB(163, 162, 165) },
	{ head = 10638267973, torso = 48474356, shirt = 607785314, pants = 382537569, hair = "48474294", skin = Color3.fromRGB(242, 243, 243) },
	{ head = 10638267973, shirt = 855776103, pants = 855783877, skin = Color3.fromRGB(163, 162, 165) },
	{ head = 122135645989195, torso = 2506732473, shirt = 855766176, pants = 855781078, hat = "18482382,5731050224", faceAcc = "19644587", neck = "18133478058", skin = Color3.fromRGB(234, 184, 146) },
	{ head = 93075310246069, shirt = 83326832, pants = 10045639, hat = "1081300", back = "12335235049", skin = Color3.fromRGB(245, 205, 48) },
	{ head = 15093053680, torso = 17754346388, shirt = 5859953144, pants = 11658820459, hat = "1230405253,1039433,99550579072279", faceAcc = "13502328938,14271474748", neck = "11444808160", skin = Color3.fromRGB(248, 248, 248) },
	{ head = 10638267973, shirt = 10325214, pants = 12753043, hat = "19027209", skin = Color3.fromRGB(242, 243, 243) },
	{ torso = 376532000, shirt = 144076358, pants = 144076760, faceAcc = "376526673", neck = "5944293644", skin = Color3.fromRGB(179, 190, 68) },
	{ head = 10638267973, shirt = 1806287, pants = 1804739, hat = "1045408,81688900", shoulders = "106709021", skin = Color3.fromRGB(82, 124, 174) },
	{ hat = "52554739,709229469", back = "67996263", faceAcc = "190247659", neck = "28502997", skin = Color3.fromRGB(242, 243, 243) },
	{ head = 10638267973, shirt = 144076358, pants = 6114889177, hat = "74225426", skin = Color3.fromRGB(99, 95, 98) },
	{ head = 136157998320514, shirt = 855768342, pants = 855781508, hat = "5786026", faceAcc = "19380685", skin = Color3.fromRGB(248, 248, 248) },
	{ head = 85263717490387, shirt = 24828602, pants = 22060255, hat = "5728208977,6076612186", faceAcc = "20642008", skin = Color3.fromRGB(234, 184, 146) },
	{ shirt = 18997773962, pants = 18124806611, hat = "1081366", skin = Color3.fromRGB(253, 234, 141) },
	{ head = 121859443428594, shirt = 6248450055, pants = 6173597595, neck = "4820120408", skin = Color3.fromRGB(116, 134, 157) },
	{ head = 127244314064380, torso = 87877917269517, skin = Color3.fromRGB(253, 234, 141) },
	{ head = 10638267973, hat = "19345758", faceAcc = "19644587", skin = Color3.fromRGB(253, 234, 141) },
	{ head = 10638267973, shirt = 855766176, pants = 855781078, hat = "18482382,5731050224", skin = Color3.fromRGB(234, 184, 146) },
}

-- Used to avoid repeating the exact same avatar in one round.
local usedAvatarFingerprints = {}
local usedAvatarIndices = {}

local SKIN_COLORS = {
	Color3.fromRGB(255, 204, 153), Color3.fromRGB(255, 224, 178), Color3.fromRGB(198, 141, 88),
	Color3.fromRGB(141, 84, 53), Color3.fromRGB(255, 178, 102), Color3.fromRGB(224, 172, 105),
}
local SHIRT_COLORS = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(80, 140, 255), Color3.fromRGB(90, 220, 130),
	Color3.fromRGB(255, 190, 60), Color3.fromRGB(170, 90, 255), Color3.fromRGB(255, 120, 200),
}
local PANTS_COLORS = {
	Color3.fromRGB(50, 60, 90), Color3.fromRGB(70, 70, 70), Color3.fromRGB(90, 60, 40),
	Color3.fromRGB(30, 30, 30), Color3.fromRGB(40, 70, 100), Color3.fromRGB(100, 80, 50),
}

local function randomName()
	for _ = 1, 100 do
		local first = FIRST_NAMES[math.random(1, #FIRST_NAMES)]
		local second = SECOND_NAMES[math.random(1, #SECOND_NAMES)]
		local suffix = SUFFIXES[math.random(1, #SUFFIXES)]
		local separator = math.random(1, 2) == 1 and "_" or ""
		local name = first .. separator .. second .. suffix
		if not usedNames[name] then
			usedNames[name] = true
			return name
		end
	end
	return FIRST_NAMES[math.random(1, #FIRST_NAMES)] .. "_" .. SECOND_NAMES[math.random(1, #SECOND_NAMES)] .. math.random(1000, 9999)
end

local function pick(list)
	return list[math.random(1, #list)]
end

local function randomAccessory(ids, maxCount)
	if maxCount <= 0 then return "" end
	local count = math.random(0, maxCount)
	if count == 0 then return "" end
	local chosen = {}
	for _ = 1, count do
		table.insert(chosen, tostring(pick(ids)))
	end
	return table.concat(chosen, ",")
end

local randomDescription -- v63: forward-declared (was called before it existed once the 18 curated looks ran out)
local function buildAvatarDescription()
	-- Use a different real avatar for each bot until we run out, then fall back to randomized.
	local idx = nil
	for _ = 1, 100 do
		local candidate = math.random(1, #REAL_AVATARS)
		if not usedAvatarIndices[candidate] then
			usedAvatarIndices[candidate] = true
			idx = candidate
			break
		end
	end

	if not idx then
		return randomDescription()
	end

	local data = REAL_AVATARS[idx]
	local desc = Instance.new("HumanoidDescription")

	if data.head and data.head ~= 0 then
		desc.Head = data.head
	else
		desc.Head = pick(HEAD_IDS)
	end

	if data.torso and data.torso ~= 0 then
		desc.Torso = data.torso
	end

	desc.HeadColor = data.skin or pick(SKIN_COLORS)
	local shirtColor = pick(SHIRT_COLORS)
	local pantsColor = pick(PANTS_COLORS)
	desc.TorsoColor = shirtColor
	desc.LeftArmColor = shirtColor
	desc.RightArmColor = shirtColor
	desc.LeftLegColor = pantsColor
	desc.RightLegColor = pantsColor

	desc.Shirt = data.shirt or pick(SHIRT_IDS)
	desc.Pants = data.pants or pick(PANTS_IDS)
	desc.Face = pick(FACE_IDS)
	desc.HatAccessory = data.hat or randomAccessory(HAT_IDS, 2)
	desc.HairAccessory = data.hair or (math.random() < 0.5 and tostring(pick(HAIR_IDS)) or "")
	desc.FaceAccessory = data.faceAcc or randomAccessory(FACE_ACCESSORY_IDS, 1)
	desc.NeckAccessory = data.neck or ""
	desc.BackAccessory = data.back or ""
	desc.ShouldersAccessory = data.shoulders or ""

	desc.BodyTypeScale = pick({ 0, 0, 0, 0.02, 0.05, 0.08, 0.12, 0.2, 0.35, 0.5 })
	desc.WidthScale = 0.70 + math.random() * 0.55
	desc.DepthScale = 0.86 + math.random() * 0.28
	desc.HeadScale = 0.92 + math.random() * 0.16
	desc.ProportionScale = pick({ 0, 0, 0, 0.03, 0.06, 0.1 })

	return desc
end

randomDescription = function()
	local desc = Instance.new("HumanoidDescription")

	local headId = pick(HEAD_IDS)
	local headColor = pick(SKIN_COLORS)
	local shirtColor = pick(SHIRT_COLORS)
	local pantsColor = pick(PANTS_COLORS)

	desc.Head = headId
	desc.HeadColor = headColor
	desc.TorsoColor = shirtColor
	desc.LeftArmColor = shirtColor
	desc.RightArmColor = shirtColor
	desc.LeftLegColor = pantsColor
	desc.RightLegColor = pantsColor

	if math.random() < 0.65 then
		desc.Torso = pick(TORSO_IDS)
	end

	desc.Face = pick(FACE_IDS)
	desc.Shirt = pick(SHIRT_IDS)
	desc.Pants = pick(PANTS_IDS)

	desc.HatAccessory = randomAccessory(HAT_IDS, 2)
	if math.random() < 0.5 then
		desc.HairAccessory = tostring(pick(HAIR_IDS))
	end
	if math.random() < 0.45 then
		desc.FaceAccessory = randomAccessory(FACE_ACCESSORY_IDS, 1)
	end
	if math.random() < 0.35 then
		desc.NeckAccessory = randomAccessory(NECK_IDS, 1)
	end
	if math.random() < 0.35 then
		desc.BackAccessory = randomAccessory(BACK_IDS, 1)
	end
	if math.random() < 0.25 then
		desc.ShouldersAccessory = randomAccessory(SHOULDER_IDS, 1)
	end

	desc.BodyTypeScale = pick({ 0, 0, 0, 0.02, 0.05, 0.08, 0.12, 0.2, 0.35, 0.5 })
	desc.WidthScale = 0.70 + math.random() * 0.55
	desc.DepthScale = 0.86 + math.random() * 0.28
	desc.HeadScale = 0.92 + math.random() * 0.16
	desc.ProportionScale = pick({ 0, 0, 0, 0.03, 0.06, 0.1 })

	return desc
end

local function getPillarPlatforms()
	local platforms = {}
	local folder = Workspace:FindFirstChild("Arena")
	if not folder then return platforms end
	for _, model in ipairs(folder:GetChildren()) do
		if model:IsA("Model") and model.Name:match("^Outer%d+$") then
			table.insert(platforms, model)
		end
	end
	return platforms
end

local function getPlatformTop(platform)
	local boxCFrame, boxSize = platform:GetBoundingBox()
	local topY = boxCFrame.Position.Y + (boxSize.Y / 2)
	return CFrame.new(boxCFrame.Position.X, topY + PLATFORM_OFFSET.Y, boxCFrame.Position.Z)
end

local function getBotsFolder()
	local folder = Workspace:FindFirstChild(BOTS_FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = BOTS_FOLDER_NAME
		folder.Parent = Workspace
	end
	return folder
end

local function getBots()
	local list = {}
	local folder = Workspace:FindFirstChild(BOTS_FOLDER_NAME)
	if folder then
		for _, bot in ipairs(folder:GetChildren()) do
			if bot:IsA("Model") then
				table.insert(list, bot)
			end
		end
	end
	return list
end

local function equipRandomTool(model, hum)
	local items = SS:FindFirstChild("Items")
	if not items then return end
	local tools = {}
	for _, child in ipairs(items:GetChildren()) do
		if child:IsA("Tool") then
			table.insert(tools, child)
		end
	end
	if #tools == 0 then return end
	local template = tools[math.random(1, #tools)]
	local tool = template:Clone()
	tool.Parent = model
	if hum then
		task.defer(function()
			pcall(function() hum:EquipTool(tool) end)
		end)
	end
end

-- v63 (Tab, Oct 10 2026): human-looking names (BotNames) and real-player-mix avatars (BotAvatars), new every spawn.
local BotNames, BotAvatars = nil, nil
pcall(function() BotNames = require(SSS:WaitForChild("BotNames", 10)) end)
pcall(function() BotAvatars = require(SSS:WaitForChild("BotAvatars", 10)) end)
if BotAvatars then BotAvatars.startFiller() end

-- the old curated look, cleaned up: arms/legs/torso share the skin colour (it used to paint the arms in the shirt
-- colour, which looked robotic) and sizes stay normal
local function fallbackDescription()
	local desc = buildAvatarDescription()
	local skin = desc.HeadColor
	desc.TorsoColor, desc.LeftArmColor, desc.RightArmColor, desc.LeftLegColor, desc.RightLegColor = skin, skin, skin, skin, skin
	desc.WidthScale = math.clamp(desc.WidthScale, 0.8, 1)
	desc.BodyTypeScale = math.clamp(desc.BodyTypeScale, 0, 0.3)
	desc.Torso = 0
	desc.Head = 0 -- v961 (Nov 10 2026): classic head on the fallback look too (cheap avatars; see BotAvatars v961)
	return desc
end

local function createBot(platform, index)
	local botName, displayName = randomName(), nil
	if BotNames then botName, displayName = BotNames.next() end
	displayName = displayName or botName
	local desc = (BotAvatars and BotAvatars.next()) or fallbackDescription()

	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)

	if not ok then
		local templateFolder = SS:FindFirstChild("DummyTemplates")
		local templates = templateFolder and templateFolder:GetChildren() or {}
		if #templates == 0 then return nil end
		model = templates[math.random(1, #templates)]:Clone()
		local head = model:FindFirstChild("Head")
		local torso = model:FindFirstChild("Torso")
		if head then head.Color = desc.HeadColor end
		if torso then torso.Color = desc.TorsoColor end
		local arms = { model:FindFirstChild("Left Arm"), model:FindFirstChild("Right Arm") }
		for _, part in ipairs(arms) do if part then part.Color = desc.TorsoColor end end
		local legs = { model:FindFirstChild("Left Leg"), model:FindFirstChild("Right Leg") }
		for _, part in ipairs(legs) do if part then part.Color = desc.LeftLegColor end end
	end

	model.Name = "Bot_" .. index
	model:SetAttribute("IsBot", true)
	model:SetAttribute("BotName", botName)
	model:SetAttribute("BotDisplayName", displayName)
	model:SetAttribute("Frozen", false)
	model:SetAttribute("Difficulty", math.random(1, 5))

	local boundsCF, boundsSize = platform:GetBoundingBox()
	model:SetAttribute("CenterX", boundsCF.Position.X)
	model:SetAttribute("CenterZ", boundsCF.Position.Z)
	model:SetAttribute("HalfSizeX", math.max(8, boundsSize.X / 2 - 16))
	model:SetAttribute("HalfSizeZ", math.max(8, boundsSize.Z / 2 - 16))

	model.Parent = getBotsFolder()
	model:PivotTo(getPlatformTop(platform))

	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayName = displayName
		hum.WalkSpeed = 16
		hum.JumpPower = 50
		hum.MaxHealth = 100
		hum.Health = 100
		hum.BreakJointsOnDeath = false
	end

	-- v61: bots start empty-handed like players and get items from the round's 5 s drop (RoundSystem).
	-- The server owns the bot's physics so its walking is smooth for everyone (no hand-off to a nearby player's client).
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and not part.Anchored then pcall(function() part:SetNetworkOwner(nil) end) end
	end
	return model
end

function BotManager:getArenaFighters()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if not player:GetAttribute("AFKMode") then
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if char and hum and hum.Health > 0 and root and root.Position.Y < ARENA_MAX_Y and root.Position.Y > -10 then
				table.insert(list, {kind = "player", player = player, model = char})
			end
		end
	end
	for _, bot in ipairs(getBots()) do
		local hum = bot:FindFirstChildOfClass("Humanoid")
		local root = bot:FindFirstChild("HumanoidRootPart")
		if hum and hum.Health > 0 and root and root.Position.Y < ARENA_MAX_Y and root.Position.Y > -10 then
			table.insert(list, {kind = "bot", model = bot})
		end
	end
	return list
end

function BotManager:fillEmptyPillars(realPlayers)
	self:clearBots()
	usedNames = {}
	usedAvatarFingerprints = {}
	usedAvatarIndices = {}
	local platforms = getPillarPlatforms()
	if #platforms == 0 then return {} end

	local occupied = {}
	for _, player in ipairs(realPlayers or {}) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local bestPlat = nil
			local bestDist = math.huge
			for _, plat in ipairs(platforms) do
				local top = getPlatformTop(plat).Position
				local d = (root.Position - top).Magnitude
				if d < bestDist then
					bestDist = d
					bestPlat = plat
				end
			end
			if bestPlat and bestDist < 60 then occupied[bestPlat] = true end
		end
	end

	local created = {}
	local index = 1
	for _, plat in ipairs(platforms) do
		if not occupied[plat] then
			local bot = createBot(plat, index)
			if bot then
				table.insert(created, bot)
				index += 1
			end
		end
	end
	return created
end

function BotManager:startBots()
	for _, bot in ipairs(getBots()) do
		bot:SetAttribute("Frozen", false)
		local hum = bot:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 16
			hum.JumpPower = 50
		end
		local ok, err = pcall(botAI.start, bot) -- v68: one bot failing to start can't stop the rest
		if not ok then warn("[BotManager] v68: bot start failed: " .. tostring(err)) end
	end
end

function BotManager:freezeBots()
	for _, bot in ipairs(getBots()) do
		bot:SetAttribute("Frozen", true)
		local hum = bot:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 0
			hum.JumpPower = 0
		end
	end
end

function BotManager:clearBots()
	for _, bot in ipairs(getBots()) do bot:Destroy() end
	pcall(function() require(SSS:WaitForChild("BotBackpack", 5)).clearAll() end) -- v61: their stored items too
end

function BotManager:getBots()
	return getBots()
end

return BotManager
````

## s0146-part-1

Path: `ServerScriptService/BotNames.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `8334d8e46fe71302d471051831dbc04e42cc13a34149109514ec2a4ec53cc699`.

````lua
-- BotNames v961 (Tab, Nov 10 2026, the owner: "more like a real human esp their usernames"): a NEW pool of 519 readable,
-- family-friendly Roblox-style usernames (xXsk8rXx, Bacon_Hair2011, luvpizza4ever, CamelCase, lowercase, name+numbers),
-- built from kid-friendly words (animals, food, colours, nature, first names) — no real people, no brands, nothing rude,
-- no 69/88/420-style numbers. Every one was checked against Roblox on Nov 10 2026: none is an existing account.
-- About 45% have their own display name (a first name or nickname like a normal player's). The v65 pool (3,244
-- generated names that read like gibberish) is replaced. Format: "user" (display = user) or "user:display".
-- Tune: edit POOL (same format). No repeats in a server until the whole pool is used (unchanged logic below).
local Players = game:GetService("Players")
local rng = Random.new()
local BotNames = {}

local POOL = "neonbiscuit15,BouncyLlama_2011,swiftkidx:noodlez,moonpickle09:Emma12,FireRaptor_89,xXPir4t3Xx,TinyTiger871,SamSprinkle970:sam,DerpyEagle_14:mia29z,SaltyPeach_7426:Mango,ChillPudding_8395:Kai,imJaden243:jaden,LucyDragon2012:lucy,WolfEvan426:Evan,Smol_Gummy173,RetroBee2016:Raptor39,SillyJelly87:sophie,Orange_Buddy2011,MysticPickle_77,Magic_Otter304:surfer,kaiBoba17:Kai,JadenBagel9344,stormthunder899,xXsillyskaterXx10,eli_pickle231:eli_35,NotBoba1101:waffle90,Cosmic_Buddy994:kai,Speedy_Banana4022:goose,SunnyCherry806:finn99,StarryThunder_16:mia,JumperAva10,mysticskater9709,LuckyYeti_2010,Quick_Donut162:owen,xXG4l4xyXx738,BlueBoss_335,QuickBean_917:Penguin23,NotRuby956:Ruby,skyotterxd,SaltyLlama6,RainbowLemon_2016,retromelonxd,Im_Dolphin741:planet,luvsotters123:koala,luvsotters_4567:Kai,CloudyGnome_1041,swiftbanana53:cookie27,MysticBerry_13,DudeNate97:nate,Storm_Lion706:Brody27,LilPizza_530,mysticsushixd,MoonRunner_511,Pixel_Pizza13,Crazy_Toast71,wildbuilder2016:dylan,PandaEthan7176,xXPinkBuilderXx:Taco,spicypixel78,lovetacos773,shinynacho2011:Buddy70,WobblyGalaxy_10:Cherry,MagicMochi_2011:Waffle,RedYeti_17,theJay327,sneakydude15,dizzyhero7261,retrofrostx:Kayla,Neon_Marshmallow755:Dragon,RainbowStorm_2015,xXOrangeSharkXx8989,Retro_Turtle37,theMuffin4134,SunRobot_2014,proberryxd,Silly_Waffle141,oceangnomex:Skater,pinkmelon149:Gnome14,RedPixel_8039,Mega_Peach43,CoolToast_44:Jace,ChillJelly_2015:cupcakez,BossLily590,dizzymelon24:Dog,daisy_star179:daisy,MuffinAmy2016,StarryDolphin_10:cupcake,ToastyJumper12,Clumsy_Legend5856,TheChloe3131:runner,superraptorxd,derpypenguin468:heroz,Chunky_Popcorn2013,luvspizza4ever:cherry,CosmicTurtle_15,NoobBanana_340:Bunny28,ShadowPancake14,SmolWaffle_3349:Muffin,Smol_Ninja306,JollyRunner2017:aiden,ChillBoba_2017,BraveApple_14:brody20,luvsbunnies_947,SpicyBoba_52,SleepyDog_14,Sparkly_Dragon983,xXGold3nCh33s3Xx:yeti80,NightJumper_831:Storm,cosmicrocket5429,Pixel_Berry2009:Kai25,DerpyMochi2014:Emmaz,Sun_Fox76:muffin,GoofyBunny42,DerpyGoblin959,gavin_pancake2012:gavin,fluffyrocket4,WolfGrace4967,oofguy1135,NotJelly2015:Muffin,crazyranger6365,Noob_Hawk39,ItsChloe3825,Cosmic_Frog1424,SkyPancake467,Magic_Sprinkle2009:ivy86,luvspandas9905,DerpyBoba_13:Goblin18,jaceOtter,SuperApple_845:mia,Frosty_Legend1435:Shark56,MayaSurfer543,orangejelly653,CrispySushi5354,SweetDonut_329,iluvdogs5832,retrojumperxd,Sleepy_Galaxy2165,KaiLion263:Kai,nateLion91,OrangeChamp58,Dizzy_Hero13:Otterz,willowBoba91,its_Wolf485,Not_Nacho7506:Pickle,BigBiscuit413:Muffin,Crazy_Whale2014,Brave_Peach6846,EagleChloe714,PopcornDaisy11,Super_Gnome2010:biscuitz,xXDud3Xx5:toastz,NoobBagel_606:pancakez,MegaBiscuit7596,WildMochi830:ella,FoxLogan53,Swift_Penguin45,Jolly_Knight13,Wobbly_Burger2010,xXSh4dowCupc4k3Xx,itsEagle299,Silver_Nugget619,neonbuddyxd,OrangeFrost_658,Sun_Frost568:Mango,magicbuddyx,Night_Llama2016:Sloth3,Jolly_Rocket4263:sprinkle,OtterMax14,Retro_Gnome13:nora,luvsdonuts_74:Emma,SmolPuppy11,xXThund3rP34chXx,Hyper_Kitty15:gamer,TheRunner9424,TheCheese738,xXG4m3rXx964,goofyyeti29:Beez,StormyMango63:Jelly,SneakyGummy2016,goofywaffle2011,PlanetKai1549,NinjaAiden62,natePudding85,Magic_Cupcake512,Im_Fox8759,MagicYeti_1739:Eliz,braveunicornxd:Goosez,stormyburger11,RedGoblin366,stormwizard14,YellowBee_31,HaileyWizard673,ChunkyPickle_203,MysticCookie_94,i_lovemangos892,Orange_Frog2009,IceNoodle_09,EpicMarshmallow_23,DerpyBurger1009:Lucas,ProOtter5152:Willow,CrazyHawk_851:skater,xXSleepyPlanetXx,chillheroxd:Noah,ivy_robot2013:ivy,Cool_Biscuit79:Rosie,NotWhale72:Otter6z,SparklyKitty_2016,xXWhaleXx15,CozyRocket1678:Grace3,ToastyRaptor52:nate,Fuzzy_Llama5079,frostyrobotxd:Leo68z,StormyWizard4151:Turtle,MintMarshmallow9423,ImMia139:mia,Tiny_Dog1180,smollemon2016,Jolly_Frost80,TinyPudding_825:dino,lazypuppy728,Its_Biscuit214,Wobbly_Otter6482,Golden_Yeti8496:Beanz,MintBunny_810,SillyMango_14,SmolHero9431:melon,SkaterBella65,GreenDonut_2017,clumsyskaterx,OceanStorm_237,neonsurferx,aria_gummy11:aria,Jolly_Wolf65,Bouncy_Gamer16,TurboKoala_1:Panda12z,ToastyPudding_2015,xXDarkDragonXx349:thunder,GoofyBoss161,goofymochi217,Fire_Mochi3068,hypernacho628,Crazy_Pirate1318:emma1,Sneaky_Comet6676:lilyz,MysticBunny1022,YetiWillow,ChillPirate29:cat,The_Builder2012,Mega_Legend299:Cat,sleepynoodle4081,LilJumper_2465,xXPeachXx568,Goofy_Blaze31:Piper55,xXCosmicRaptorXx52:Cupcake85,hailey_kid19:Hailey,fluffypudding848,ChunkyMango_159,speedythunder434:shark,MegaMarshmallow_2012:Luna,luvkittens_3152,jollypizza179:ryanz,luvspuppies300:caleb71z,luvmangos4ever,SleepyGalaxy_5,ItsTiger4922,Silver_Taco12:Waffle,StormCaleb46,NeonJumper_155:rocket21z,noah_frost703,yellowpotato3958:Maya43,SpicyRunner495,HyperBiscuit2016,ShinyNugget15,iluvotters4ever,SweetTiger_2017,SmolSurfer_956,lucasPenguin17,CozySloth624,cloudygummy817:duck,smolcookie912,HyperCookie_9400,luckyburger848,oceandonut93,CloudyUnicorn875,luvboba_855,Toasty_Nugget6206:planet,chillnachox:Duck32,xXMintCupcakeXx2011:nora,thunderotterxd:goose55,JellyMason2012:mason,GreenChamp_6,Fire_Mochi4040:Lucas,clumsypuddingxd,BerryJaden,ImJumper752,SparklyApple10,cozyplanetxd:aiden6z,sneakyowlxd,sneakynugget52:owl,chloeLion565,saltykoala22,TinyLion_9087:knight39,NotToast742:Gummy,Shiny_Runner2012,QuickKitty_939,luvstacos4life:Burger,miaJelly8226:mia,dizzythunderx:Knight25,MintFrog_865:ruby30,StormPotato_49:Dolphin,Chunky_Dragon2011:Buddy,ShinyDuck734:Jay64,ToastyBear776,cloudyshark325:Penguin,jollythunderx:bean,cosmicsurferxd,NotBee2011,NightToast71,imBean96:Jaden51z,swiftpirate84,jake_pickle2977:Jake,cloudyrocket418,jayNoodle3644:knight,FrostyFrog744,Pixel_Comet682,SmolRocket99:ellie86,luvstacos44:Frostz,lily_surfer3943,not_Shark16,GraceGnome10,PandaAiden09:aiden,Sneaky_Jelly17,rubyHero60:nora91,NuggetEli2013,ItsBagel529:gummy,kaiKnight684,Sky_Knight1957:Llama,Epic_Wizard430,its_Gnome620,luvspuppies_310,crispypuppy15:Cookie9,dizzygummyxd,CrispyMelon10,zoeBlaze562:Zoe,SneakyThunder_10:Cherry97,xXotterXx31:waffle30z,Starry_Penguin14:dylan,piperBanana11,HyperLemon48,BouncySprinkle,WolfEvan26:Evan,SparklyWhale_332:surfer,EpicGummy617,ImBanana137,Frosty_Panda14:donut,SophieNugget93,gavin_tiger,Noob_Wolf105:jaden,Moon_Goblin2012:apple,frostycheese78,xXbeanXx985,FireGoblin_23,Thunder_Peach36:kai18,Fire_Sprinkle2009:Eagle,Moon_Bear430:comet,dizzychamp372,xXStarryLlamaXx41,Mystic_Goose3098,ClumsyNugget17,the_Emma298,iluvotters_2,luvsfrogs123,xXFrogXx428,luvtacos4life:marshmallow,DizzyLemon_471:Emma,Crispy_Taco2009,oceandonutx,SunnyKoala_622,The_Frost318,StormBean_2015:Penguin,xXWildRaptorXx,NotBee521,Happy_Popcorn5036,Goofy_Blaze60,CrispyYeti_14:Evan10,Shiny_Yeti5819:sophie,ivyChamp611:Ivy,NightTurtle_229,ChunkySloth2015,MintBiscuit_3860,xXsunpandaXx28,WobblyWaffle_3615,oceannachox:Fox,luvscookies15,im_Kai4213,PenguinAmy15:amy_64,MintPancake62,Crispy_Unicorn2015,Toasty_Goose09,wobblythunder325:Ruby21,TurboNugget_19,SillyGnome252:Knightz,TylerGalaxy1271:lucas,ImTaco2011:Gnome,Super_Ranger49,Crazy_Sprinkle266:eli,MuffinCole237:cole,MagicPirate75:storm71z,sparklyyeti09:mia80,Sweet_Pizza24:goblin37,MysticUnicorn625,thundermochixd,Shiny_Galaxy262,Dizzy_Llama76:Kitty,CloudyBuddy3925,daisy_jelly389:daisy,ProTurtle_63,xXspeedyjumperXx:legend,Sparkly_Bee13:Brody,HyperPudding11,megaplanet267,ChunkyOtter10,luvswaffles_70,StormyLlama_2009,SparklyNugget_1423,masonPickle276,UnicornAmy4365:hawk,ProBagel1759:Galaxy77,SpicyRunner_82:Ninja,Crazy_Jumper336,Rainbow_Koala929,Wobbly_Lemon5453,Quick_Turtle181,Lil_Otter2009,TurboTaco_48,SharkAmy657:amy,FrostyKitty_16:gavinz,toastybuddy44,daisy_ninja86,ChunkyUnicorn_13:Jayz,LilyLion423:lily,BigBagel7725,bouncypuppy259,sunnysloth81,MagicSurfer2015:frost9,lazysprinklexd:ninja63,TheCole8791:Lion45,pixeltiger9062,Neon_Hero452,speedyfrost2013:bella65,BeanKayla4453,Spicy_Kitty94:Nina,DizzyBoss52,FluffyKid_359,Sparkly_Goblin49,imBurger2687:Thunder,itsBurger7324:wizardz,Purple_Galaxy6293:lucy,jade_ranger94:jade,ShadowCupcake60:Boba,lazyplanetx:Dudez,xXClumsyChampXx21,cozycupcakexd:raptor,skywhalexd,Jolly_Pudding912:Rosie,Fluffy_Biscuit2012:otter38,cozyapplexd,SaltyRunner5359,OrangeHawk_18:thunder,ethanChamp33,lucyStorm912:Lucy,ImRuby343,MintYeti66,goofyowl4186,xXGoofyChampXx360,Silly_Potato2011:boss32,Fluffy_Mochi2014,NeonPanda_16,GoldenLemon_565,Chill_Champ09:Pickle,Golden_Melon43,ChunkyBear_6643:Sophie,Mega_Owl17:Nate,Epic_Planet799,crispypiratex:dragon4,MagicNinja_2015,BigDolphin75,not_Ranger75:bear,daisyBagel6213,BigPopcorn2016,chilltaco2016,StormEagle_3523:lucas,Crazy_Bunny2017,avaPlayer5616,Crispy_Melon8158,PinkOtter9400:hunterz,xXBuilderXx51:dylan84,OceanPudding208,tylerPickle655,LoganJumper10,oceanpuddingxd,yellowwhalexd,jollybean7285:Pancake,Sun_Potato10:maya,xXBigCookieXx762:Banana,max_sloth40,FrostyCupcake_6330:panda31,CrazyChamp_791,minttoast8982,xXfrostygoblinXx:gummy,ThunderRaptor_15,bravepeachxd:Leo,Bouncy_Robot12:lion,The_Hazel917:hazel,ImCookie644:goblin4z,WhaleNoah:noah,Chunky_Peach2012,Chill_Banana2013,SlothJaden901:jaden,zoe_pickle151:Dog"

local list = {}
for entry in POOL:gmatch("[^,]+") do
	local u, d = entry:match("^([^:]+):(.+)$")
	if u then table.insert(list, { u, d }) else table.insert(list, { entry, entry }) end
end
BotNames.size = #list

-- Roblox username rules: 3-20 chars, [A-Za-z0-9_], max one underscore, no underscore at either end
function BotNames.valid(n)
	if #n < 3 or #n > 20 then return false end
	if n:find("[^%w_]") then return false end
	local _, u = n:gsub("_", "")
	if u > 1 then return false end
	if n:sub(1, 1) == "_" or n:sub(-1) == "_" then return false end
	return true
end

local used, order, cursor = {}, {}, 0
local function shuffle()
	order = {}
	for i = 1, #list do order[i] = i end
	for i = #order, 2, -1 do local j = rng:NextInteger(1, i) order[i], order[j] = order[j], order[i] end
	cursor = 0
end
function BotNames.reset() table.clear(used) shuffle() end
shuffle()

local function takenByPlayer(n)
	local l = n:lower()
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Name:lower() == l or p.DisplayName:lower() == l then return true end
	end
	return Players:FindFirstChild(n) ~= nil
end

-- returns username, displayName (unique in this server, never the name of a player in it)
function BotNames.next()
	for _ = 1, 2 do
		while cursor < #order do
			cursor += 1
			local e = list[order[cursor]]
			local key = e[1]:lower()
			if not used[key] and not takenByPlayer(e[1]) then
				used[key] = true
				return e[1], e[2]
			end
		end
		-- whole pool used in this server: start a fresh shuffle (names from finished rounds are long gone)
		shuffle()
		table.clear(used)
		for _, d in ipairs(workspace:GetDescendants()) do -- keep names of bots that are still alive reserved
			local bn = d:IsA("Model") and d:GetAttribute("IsBot") and d:GetAttribute("BotName")
			if bn then used[tostring(bn):lower()] = true end
		end
	end
	local n = "player" .. tostring(rng:NextInteger(100000, 999999))
	return n, n
end

return BotNames
````

## s0147-part-1

Path: `ServerScriptService/BuildermanServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `4f6f204b976d1417639d509ed24ef4847acb7a2ca3feb2ddef9f297268aec403`.

````lua
-- BuildermanServer (Tab, SOP Test, Oct 23 2026, nextpass task ee7ad545): BUILDERMAN's blessing "Bridge Builder".
-- the owner 11:06 AM: "give abilities to blessings who don't got any yet and visuals to them too". Before: "Fortify", a 4 s shield.
-- Now (Q / Y / the BLESSING button, 16 s): he hammers twice at the ground and BUILDS A BRIDGE toward the pillar the camera is
-- looking at (within 30 degrees, up to 110 studs; the next pillar is ~88 away): a blue blueprint of the bridge flashes up, then
-- wooden planks pop into place one after another from his edge across the gap (about 1.2 s for a full span) with hammer taps
-- and sawdust, side rails snap on, and it slopes to match the far pillar's height. It stands for 7 s (anyone can use it -
-- including enemies coming at him); for its last 1.5 s it creaks, shakes and darkens, then the planks fall away from the far end.
-- No pillar in the cone: a 22-stud plank ledge out from his edge toward where he looks (5 s). In the air (fell off): a 
-- platform pops up under his feet (12x12, 5 s) - a lifesaver. Collapsing pillars are never bridge targets.
-- (task 1bcaddee finished and tested it; the draft was ee7ad545's.)
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "bridge" has no entry there). All bridges are removed at round end.
-- ROLLBACK: disable this script + BuildermanClient, restore KitAbilities from ServerStorage.SOPbuild_Removed (kind back to "shield").
local task = (function() local ok, Wc = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(Wc) == "table" and Wc.task or task end)() -- (task d4ad5080, sweep) Chronos's freeze holds the bridge's build steps + 7 s life (before, a bridge crumbled away while time was stopped)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Builderman"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local DEF = KitAbilities[KIT] or {}
local CFG = { COOLDOWN = DEF.cooldown or 16, RANGE = 110, CONE = 30, WIDE_CONE = 60, WIDTH = 6, PLANK = 2, GAP = 0.25, THICK = 0.6, BUILD_DT = 0.028,
	LIFE = 7, WARN = 1.5, SHORT_LIFE = 5, LEDGE = 22, PAD = 12, INSET = 4, AIM_FRESH = 1.5, WATER_Y = -1 }
local ANIM = { hammer = "rbxassetid://129401829786528" } -- v514 (Oct 27): the new Builderman avatar's three-strike hammer signature (was 86310936643288)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (Tab, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.hammer = "rbxassetid://136640469202382" end
local SND = { tap = "rbxassetid://9113480917", saw = "rbxassetid://9113840530", done = "rbxassetid://9117982785", creak = "rbxassetid://9113763590" }
local BLUE = Color3.fromRGB(70, 160, 255)
local TEX = { dust = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local WOOD = { Color3.fromRGB(176, 122, 68), Color3.fromRGB(160, 108, 58), Color3.fromRGB(190, 135, 78) }
local RAIL = Color3.fromRGB(120, 80, 42)
local GOLD = Color3.fromRGB(255, 205, 80)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local bEvent = RS:FindFirstChild("BuildermanEvent")
if not bEvent then bEvent = Instance.new("RemoteEvent") bEvent.Name = "BuildermanEvent" bEvent.Parent = RS end
local folder = Workspace:FindFirstChild("BuilderBridges")
if not folder then folder = Instance.new("Folder") folder.Name = "BuilderBridges" folder.Parent = Workspace end
local function now() return os.clock() end
local readyAt, aimOf, busy = {}, {}, {}
local B = { readyAt = readyAt, aimOf = aimOf, CFG = CFG, folder = folder }
_G.SOPBuilderman = B

local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function fail(player, msg) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom", true)
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end end
	return t
end
local function falling(m) return m and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
local function rayParams(char)
	local ex = { folder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "FlashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
-- the plan: the target pillar (aim cone), the bridge start (his own edge along the line) and end (INSET inside the far edge)
local function plan(char, pos, aim)
	local rp = rayParams(char)
	local g = Workspace:Raycast(pos, Vector3.new(0, -8, 0), rp)
	local own = g and pillarOf(g.Instance) or nil
	local feetY = g and g.Position.Y or (pos.Y - 3)
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return nil end
	local best, bestS
	-- the aimed pillar inside the cone; nothing there -> the pillar nearest his look inside a wider cone (so a bridge, not a
	-- ledge out to sea, whenever he faces roughly toward any pillar)
	for _, cone in ipairs({ CFG.CONE, CFG.WIDE_CONE }) do
		for _, m in ipairs(arena:GetChildren()) do
			if m:IsA("Model") and m.Name ~= "WaterController" and m ~= own and not falling(m) then
				local t = pillarTop(m)
				if t and t.Size.X > 20 then
					local d = flat(t.Position - pos)
					local ang = math.deg(math.acos(math.clamp(d.Unit:Dot(aim), -1, 1)))
					local topY = t.Position.Y + t.Size.Y / 2
					if ang <= cone and d.Magnitude <= CFG.RANGE + math.min(t.Size.X, t.Size.Z) / 2 and topY > CFG.WATER_Y + 4 then
						local s = ang + d.Magnitude * 0.1
						if not bestS or s < bestS then best, bestS = { m = m, t = t, topY = topY }, s end
					end
				end
			end
		end
		if best then break end
	end
	if not best then return nil, own, g end
	local dir = unitFlat(best.t.Position - pos, aim)
	-- walk from him toward the target: the last ground point on his side, the first ground point on the far side
	local startP, endP
	local lastOwn
	for d = 0, CFG.RANGE + 30, 1 do
		local p = pos + dir * d
		local hit = Workspace:Raycast(Vector3.new(p.X, math.max(feetY, best.topY) + 6, p.Z), Vector3.new(0, -30, 0), rp)
		local m = hit and pillarOf(hit.Instance)
		if not startP then
			if m ~= nil and m ~= best.m and math.abs(hit.Position.Y - feetY) < 3 then lastOwn = hit.Position
			elseif lastOwn then startP = lastOwn end
		elseif m == best.m and hit and hit.Position.Y > best.topY - 1.2 then
			-- on the flat top now (not the capital's flared lip): end INSET studs further in, at the top's real height there
			local e = hit.Position + dir * CFG.INSET
			local h2 = Workspace:Raycast(Vector3.new(e.X, best.topY + 8, e.Z), Vector3.new(0, -20, 0), rp)
			endP = (h2 and pillarOf(h2.Instance) == best.m) and h2.Position or e
			break
		end
	end
	if not startP then startP = Vector3.new(pos.X, feetY, pos.Z) end
	if not endP then return nil, own, g end
	local span = flat(endP - startP).Magnitude
	if span < 6 or span > CFG.RANGE + 10 then return nil, own, g end
	return { start = startP - dir * 1.5, finish = endP, dir = dir, target = best.m, span = span }
end
-- the fallbacks: in the air -> a pad under his feet; on a pillar with nothing in the cone -> a ledge out from his edge
local function fallbackPlan(char, pos, aim, own, g, vel)
	local rp = rayParams(char)
	if not g then
		-- he is falling and his own client moves him: put the pad where he will be when it reaches his screen (~0.3 s), not where he was
		local vy = math.min(0, vel and vel.Y or 0)
		local lead = vel and Vector3.new(vel.X, 0, vel.Z) * 0.2 or Vector3.new()
		local feet = pos + lead + Vector3.new(0, math.max(vy * 0.3, -30) - 3.4, 0)
		if feet.Y < CFG.WATER_Y + 2 then return nil end
		return { pad = true, center = feet, dir = aim, life = CFG.SHORT_LIFE }
	end
	local feetY = g.Position.Y
	local edge
	for d = 0, 60, 1 do
		local p = pos + aim * d
		local hit = Workspace:Raycast(Vector3.new(p.X, feetY + 5, p.Z), Vector3.new(0, -12, 0), rp)
		if hit and math.abs(hit.Position.Y - feetY) < 3 then edge = Vector3.new(p.X, hit.Position.Y, p.Z) elseif edge then break end
	end
	if not edge then return nil end
	return { start = edge - aim * 1.5, finish = edge + aim * CFG.LEDGE, dir = aim, span = CFG.LEDGE, ledge = true, life = CFG.SHORT_LIFE }
end
local function bridgePlan(char, pos, aim, vel)
	local p, own, g = plan(char, pos, aim)
	if p then p.life = CFG.LIFE return p end
	return fallbackPlan(char, pos, aim, own, g, vel)
end
B.plan, B.bridgePlan = plan, bridgePlan

local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 100 s.RollOffMinDistance = 8
	s.Parent = parent s:Play() Debris:AddItem(s, 3)
end
local function dust(pos, n)
	local a = Instance.new("Part") a.Anchored = true a.CanCollide = false a.CanQuery = false a.CanTouch = false a.Transparency = 1 a.Size = Vector3.new(1, 1, 1) a.CFrame = CFrame.new(pos) a.Parent = folder
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.dust e.Color = ColorSequence.new(Color3.fromRGB(215, 185, 140)) e.LightEmission = 0
	e.Size = NumberSequence.new(1.2, 2.4) e.Transparency = NumberSequence.new(0.3, 1) e.Lifetime = NumberRange.new(0.4, 0.7) e.Speed = NumberRange.new(2, 5)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 3 e.Parent = a e:Emit(n)
	local s = Instance.new("ParticleEmitter") s.Texture = TEX.spark s.Color = ColorSequence.new(GOLD) s.LightEmission = 1 s.Size = NumberSequence.new(0.3, 0)
	s.Lifetime = NumberRange.new(0.2, 0.35) s.Speed = NumberRange.new(6, 10) s.SpreadAngle = Vector2.new(70, 70) s.Rate = 0 s.Parent = a s:Emit(math.ceil(n / 2))
	Debris:AddItem(a, 1)
end
local function playAnim(hum, id)
	if not hum or not id or id == "rbxassetid://0" then return end
	local an = hum:FindFirstChildOfClass("Animator")
	if not an then return end
	pcall(function() local a = Instance.new("Animation") a.AnimationId = id local t = an:LoadAnimation(a) t.Priority = Enum.AnimationPriority.Action t:Play(0.05) end)
end
local bridges = {}
local function crumble(br)
	if br.gone then return end
	br.gone = true
	for i = #br.parts, 1, -1 do
		local p = br.parts[i]
		task.delay((#br.parts - i) * 0.02, function()
			if p.Parent then
				p.CanCollide = false
				TweenService:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = p.CFrame * CFrame.new(0, -14, 0) * CFrame.Angles(math.random() - 0.5, 0, math.random() - 0.5), Transparency = 1 }):Play()
				Debris:AddItem(p, 0.7)
			end
		end)
	end
	task.delay(#br.parts * 0.02 + 0.8, function() if br.model.Parent then br.model:Destroy() end end)
end
local function blueprint(cf, size)
	local bp = Instance.new("Part") bp.Name = "Blueprint" bp.Anchored = true bp.CanCollide = false bp.CanQuery = false bp.CanTouch = false bp.CastShadow = false
	bp.Material = Enum.Material.Neon bp.Color = BLUE bp.Transparency = 0.65 bp.Size = size bp.CFrame = cf bp.Parent = folder
	local sb = Instance.new("SelectionBox") sb.Adornee = bp sb.Color3 = BLUE sb.LineThickness = 0.08 sb.SurfaceTransparency = 1 sb.Parent = bp
	TweenService:Create(bp, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(bp, 1)
end
-- the last WARN seconds: creak, shake, darken
local function warnThenCrumble(br, life)
	task.delay(math.max(0.1, life - CFG.WARN), function()
		if br.gone then return end
		if br.parts[1] then soundAt(br.parts[math.ceil(#br.parts / 2)] or br.parts[1], SND.creak, 0.5, 0.7) end
		for _, p in ipairs(br.parts) do
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(CFG.WARN), { Color = p.Color:Lerp(Color3.fromRGB(70, 45, 25), 0.6) }):Play()
				local base = p.CFrame
				local tw = TweenService:Create(p, TweenInfo.new(0.07, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, math.floor(CFG.WARN / 0.14), true), { CFrame = base * CFrame.new((math.random() - 0.5) * 0.25, 0, 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.05) })
				tw:Play()
			end
		end
	end)
	task.delay(life, function() crumble(br) end)
end
local function buildPad(player, char, hum, p)
	local model = Instance.new("Model") model.Name = "Pad_" .. player.Name model.Parent = folder
	local br = { model = model, parts = {}, owner = player, born = now() }
	table.insert(bridges, br)
	local right = Vector3.new(-p.dir.Z, 0, p.dir.X)
	local up = Vector3.new(0, 1, 0)
	local n = math.floor(CFG.PAD / CFG.PLANK)
	playAnim(hum, ANIM.hammer)
	pcall(function() bEvent:FireAllClients("build", player, p.center, p.center) end)
	blueprint(CFrame.fromMatrix(p.center - up * (CFG.THICK / 2), right, up, -p.dir), Vector3.new(CFG.PAD, CFG.THICK, CFG.PAD))
	for i = 1, n do
		local c = p.center + p.dir * ((i - 0.5) * CFG.PAD / n - CFG.PAD / 2) - up * (CFG.THICK / 2)
		local plank = Instance.new("Part") plank.Name = "Plank" plank.Anchored = true plank.CanCollide = true plank.Material = Enum.Material.WoodPlanks
		plank.Color = WOOD[(i % #WOOD) + 1]
		local cf = CFrame.fromMatrix(c, right, up, -p.dir)
		plank.Size = Vector3.new(CFG.PAD, CFG.THICK, CFG.PAD / n - CFG.GAP)
		plank.CFrame = cf
		plank.Parent = model
		table.insert(br.parts, plank)
	end
	dust(p.center, 14)
	soundAt(br.parts[1], SND.tap, 0.6, 1.2)
	soundAt(br.parts[1], SND.done, 0.5, 1.7)
	warnThenCrumble(br, p.life or CFG.SHORT_LIFE)
	return br
end
B.buildPad = buildPad
local function build(player, char, hum, p)
	if p.pad then return buildPad(player, char, hum, p) end
	local model = Instance.new("Model") model.Name = (p.ledge and "Ledge_" or "Bridge_") .. player.Name model.Parent = folder
	local br = { model = model, parts = {}, owner = player, born = now() }
	table.insert(bridges, br)
	local s, f = p.start, p.finish
	local len = (f - s).Magnitude
	local n = math.max(1, math.ceil(len / (CFG.PLANK + CFG.GAP)))
	local along = (f - s).Unit
	local right = along:Cross(Vector3.new(0, 1, 0)).Unit
	local up = right:Cross(along).Unit
	playAnim(hum, ANIM.hammer)
	soundAt(char:FindFirstChild("HumanoidRootPart") or char, SND.saw, 0.6, 1.2)
	pcall(function() bEvent:FireAllClients("build", player, s, f) end)
	blueprint(CFrame.fromMatrix((s + f) / 2 - up * (CFG.THICK / 2), right, up, -along), Vector3.new(CFG.WIDTH, CFG.THICK, len))
	for i = 1, n do
		if br.gone then return br end
		local c = s + along * ((i - 0.5) * len / n) - up * (CFG.THICK / 2)
		local plank = Instance.new("Part") plank.Name = "Plank" plank.Anchored = true plank.CanCollide = true plank.Material = Enum.Material.WoodPlanks
		plank.Color = WOOD[(i % #WOOD) + 1] plank.TopSurface = Enum.SurfaceType.Smooth plank.BottomSurface = Enum.SurfaceType.Smooth
		local cf = CFrame.fromMatrix(c, right, up, -along)
		plank.Size = Vector3.new(CFG.WIDTH, CFG.THICK, len / n - CFG.GAP)
		plank.CFrame = cf * CFrame.new(0, -1.5, 0)
		plank.Transparency = 0.6
		plank.Parent = model
		TweenService:Create(plank, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf, Transparency = 0 }):Play()
		table.insert(br.parts, plank)
		if i % 3 == 1 then dust(c, 6) soundAt(plank, SND.tap, 0.45, 1.3 + math.random() * 0.3) end
		task.wait(CFG.BUILD_DT)
	end
	if br.gone then return br end
	-- side rails
	for _, side in ipairs({ -1, 1 }) do
		local rail = Instance.new("Part") rail.Name = "Rail" rail.Anchored = true rail.CanCollide = true rail.Material = Enum.Material.SmoothPlastic rail.Color = RAIL
		rail.Size = Vector3.new(0.35, 1.2, len)
		local c = (s + f) / 2 + right * side * (CFG.WIDTH / 2 - 0.2) + up * 0.5
		rail.CFrame = CFrame.fromMatrix(c, right, up, -along) * CFrame.new(0, 2, 0)
		rail.Transparency = 1
		rail.Parent = model
		TweenService:Create(rail, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = CFrame.fromMatrix(c, right, up, -along), Transparency = 0 }):Play()
		table.insert(br.parts, rail)
	end
	dust(f + up * 0.5, 14)
	soundAt(br.parts[#br.parts], SND.done, 0.6, 1.6)
	warnThenCrumble(br, p.life or CFG.LIFE)
	return br
end
B.build = build
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or frozen(char) or busy[player] then return end
	if (readyAt[player] or 0) > now() then return end
	local a = aimOf[player]
	local aim = (a and now() - a.t <= CFG.AIM_FRESH) and a.v or unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	local p = bridgePlan(char, root.Position, aim, root.AssemblyLinearVelocity)
	if not p then fail(player, "No room to build!") return end
	local effCd = KitManager.effAbilityCooldown(player, KIT, CFG.COOLDOWN)
	readyAt[player] = now() + effCd
	sendCooldown(player, effCd) -- v498 (the owner 9:57 AM Oct 25, bug 2): the button counts the seconds down (was "BUILD" for the whole cooldown)
	busy[player] = true
	local ok, err = pcall(build, player, char, hum, p)
	if not ok then warn("[BuildermanServer] " .. tostring(err)) end
	busy[player] = nil
	B.last = p
end
B.press = press
if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "BuildermanPress", 8, 1) then return end -- (Tab, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
bEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z and math.abs(v.X) <= 2 and math.abs(v.Z) <= 2 then -- (Tab, Oct 31 sweep) inf/huge aim rejected
		local f = flat(v) if f.Magnitude > 0.05 then aimOf[player] = { v = f.Unit, t = now() } end
	end
end)
-- round end: every bridge goes
local function clearAll() for _, br in ipairs(bridges) do crumble(br) end bridges = {} end
B.clearAll = clearAll
local RoundStateEvent = SSS:WaitForChild("RoundStateEvent", 30) -- v571 (Gritz): wait for it so bridges clear at round end
if RoundStateEvent then RoundStateEvent.Event:Connect(function(state) if state == "Intermission" or state == "RoundStart" then clearAll() end end) end
Players.PlayerRemoving:Connect(function(p) readyAt[p] = nil aimOf[p] = nil busy[p] = nil end)
local function hook(player) player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then readyAt[player] = nil end end) end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
print("[BuildermanServer] Ready")
````

## s0148-part-1

Path: `ServerScriptService/CenterLootSpawner.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `6cde633bbfb22c29e8dcd4ee14563b6665c97708f7bf4eec22a25f6463f3d88f`.

````lua
-- ===== CENTER LOOT SPAWNER =====
-- Every 25 seconds during a round, spawns a legendary item on the center pillar
-- Players must reach the center to claim it (touch to equip)

local Workspace = game:GetService("Workspace")
local ServerStorage = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RoundStateEvent = SSS:FindFirstChild("RoundStateEvent")
local ItemCap = nil -- v60: a full backpack (20 items) can't take the centre loot; the orb stays for someone else
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)

local CENTER_LOOT_INTERVAL = 25
local centerPlat = nil

-- Find the center pillar platform
local function findCenterPlatform()
	local arena = Workspace:FindFirstChild("Arena")
	if arena then
		local center = arena:FindFirstChild("Center")
		if center then
			local plat = center:FindFirstChild("Platform")
			if plat then return plat end
		end
		-- fallback: this arena's center structure is actually "MiddlePillar"
		local mid = arena:FindFirstChild("MiddlePillar")
		if mid then
			if mid:IsA("BasePart") then return mid end
			local p = mid:FindFirstChildWhichIsA("BasePart")
			if p then return p end
		end
	end
	return nil
end

-- Create a special glowing loot orb
local function createLootOrb()
	local orb = Instance.new("Part")
	orb.Name = "CenterLoot"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(4, 4, 4)
	orb.Material = Enum.Material.Neon
	-- v412 (Tab, Oct 22 2026, sweep bug 2): "Bright gold" is not a BrickColor name, so Roblox fell back to grey; same gold as its light
	orb.Color = Color3.fromRGB(255, 200, 0)
	orb.Anchored = true
	orb.CanCollide = false
	
	-- Glow effect
	local light = Instance.new("PointLight")
	light.Brightness = 3
	light.Range = 15
	light.Color = Color3.fromRGB(255, 200, 0)
	light.Parent = orb
	
	-- Particle effect
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = "rbxassetid://243098098"
	particles.Rate = 20
	particles.Lifetime = NumberRange.new(0.5, 1)
	particles.Speed = NumberRange.new(1, 3)
	particles.Size = NumberSequence.new(0.3, 0.8)
	particles.Transparency = NumberSequence.new(0, 1)
	particles.Color = ColorSequence.new(Color3.fromRGB(255, 200, 0))
	particles.Parent = orb
	
	-- v76 (Tab night shift): a soft gold light beam rises from the loot so players can spot it from any pillar
	local a0 = Instance.new("Attachment")
	a0.Name = "BeamBottom"
	a0.Parent = orb
	local a1 = Instance.new("Attachment")
	a1.Name = "BeamTop"
	a1.Position = Vector3.new(0, 70, 0)
	a1.Parent = orb
	local beam = Instance.new("Beam")
	beam.Name = "LootBeam"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.FaceCamera = true
	beam.Width0 = 2.2
	beam.Width1 = 0.8
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 214, 80), Color3.fromRGB(255, 245, 190))
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.6, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Parent = orb

	return orb
end

-- Create a legendary item (clone from ServerStorage)
local function getLegendaryItem()
	local itemsFolder = ServerStorage:FindFirstChild("Items")
	if not itemsFolder then return nil end
	
	-- Pick a random item to make "legendary"
	local items = {}
	for _, item in ipairs(itemsFolder:GetChildren()) do
		if item:IsA("Tool") then
			table.insert(items, item)
		end
	end
	if #items == 0 then return nil end
	
	local template = items[math.random(1, #items)]
	local clone = template:Clone()
	
	-- Make it legendary (change handle color to gold)
	local handle = clone:FindFirstChild("Handle")
	if handle then
		-- v412: was BrickColor.new("Bright gold") (not a real name: it painted the handle grey). Every item's Handle today is an
		-- invisible grip part (Transparency 1) whose colour WeaponTrails uses for the swing trail, so a hidden handle keeps its own
		-- colour; a visible handle gets the gold the original code meant.
		if handle:IsA("BasePart") and handle.Transparency < 1 then handle.Color = Color3.fromRGB(255, 200, 0) end
		local light = handle:FindFirstChildWhichIsA("PointLight")
		if light then
			light.Color = Color3.fromRGB(255, 200, 0)
			light.Brightness = 3
		end
	end
	
	return clone
end

-- v413 (Tab, Oct 22 2026): findCenterPlatform() returns MiddlePillar.PlatformCover, the pillar's BOTTOM block (Y -17, under
-- the water), so the orb spawned at Y -3.5 where nobody could see it. The orb now rests on the top surface players stand on,
-- read fresh at every spawn: a ray straight down onto the centre pillar model only (players, bots and water ignored), started
-- above the model's highest point; that highest point is the fallback, so the orb follows the top if the pillar ever moves.
local ORB_GAP = 0.5 -- studs between the pillar top and the bottom of the orb
local function centerTopPosition(plat)
	local model = plat.Parent
	if not (model and model:IsA("Model") and model ~= Workspace) then model = nil end
	local parts = {}
	if model then for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then table.insert(parts, d) end end end
	if #parts == 0 then parts = { plat } end
	local topY = -math.huge -- world-space top of the highest part (its axis-aligned box, so rotated parts count right)
	for _, p in ipairs(parts) do
		local cf, s = p.CFrame, p.Size
		local halfY = (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
		topY = math.max(topY, cf.Position.Y + halfY)
	end
	local x, z = plat.Position.X, plat.Position.Z
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model or plat }
	local drop = topY - plat.Position.Y + plat.Size.Magnitude + 20
	local hit = Workspace:Raycast(Vector3.new(x, topY + 10, z), Vector3.new(0, -(drop + 10), 0), params)
	if hit then topY = hit.Position.Y end
	return Vector3.new(x, topY, z)
end

-- Spawn loot on center pillar
local function spawnLoot()
	if not centerPlat then
		centerPlat = findCenterPlatform()
	end
	if not centerPlat then return end
	
	-- Remove any existing loot orb
	local oldOrb = Workspace:FindFirstChild("CenterLoot")
	if oldOrb then oldOrb:Destroy() end
	
	-- Create orb and position it above the center platform
	local orb = createLootOrb()
	-- v413: rest it on the centre pillar's TOP surface (centerPlat is the pillar's bottom block, under the water)
	local topPos = centerTopPosition(centerPlat)
	orb.Position = topPos + Vector3.new(0, orb.Size.Y/2 + ORB_GAP, 0)
	orb.Parent = Workspace

	-- v200 (Pixar P6, T2 complement): a flat teal ring under the drop — CELESTIAL teal #36D6E7
	-- against the gold orb on blue water, so the claim spot reads from any pillar. The centre
	-- pillar top is ~49 studs wide (Memory_240), so a 9-stud ring sits well inside it.
	-- Parented to the orb, so it is removed with it on claim, timeout, and round end.
	-- CanCollide off (players stand through it); WorldAimPlans excludes the CenterLoot
	-- subtree from raycasts, so it never blocks aim.
	local ring = Instance.new("Part")
	ring.Name = "CenterLootRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.2, 9, 9)
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(54, 214, 231)
	ring.Anchored = true
	ring.CanCollide = false
	ring.Transparency = 0.15
	ring.CFrame = CFrame.new(topPos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = orb
	
	-- Create item inside the orb
	local item = getLegendaryItem()
	local handle
	if item then
		item.Parent = orb
		-- v59: hold the item inside the orb (its Handle was unanchored, so it fell out onto the pillar)
		handle = item:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then handle.Anchored = true handle.CFrame = orb.CFrame end
	end
	
	-- When touched by a player, give them the item
	orb.Touched:Connect(function(hit)
		local character = hit.Parent
		if character and character:IsA("Model") then
			local humanoid = character:FindFirstChildWhichIsA("Humanoid")
			if humanoid and humanoid.Health > 0 then
				local player = game.Players:GetPlayerFromCharacter(character)
				if player and ItemCap and ItemCap.isFull(player) then ItemCap.toast(player) return end
				-- v61: a bot can claim the centre loot the same way (into its BotBackpack), unless it holds 20
				if not player and character:GetAttribute("IsBot") and character.Parent == Workspace:FindFirstChild("Bots") then
					if ItemCap and ItemCap.isModelFull(character) then return end
					if item and item.Parent == orb then
						if handle and handle:IsA("BasePart") then handle.Anchored = false end
						local ok, BB = pcall(function() return require(SSS:WaitForChild("BotBackpack", 5)) end)
						local bp = ok and BB and BB.get(character, true)
						if bp then item.Parent = bp else item:Destroy() end
					end
					orb:Destroy()
					return
				end
				if player then
					-- Give the legendary item to the player
					-- v251: the Backpack can be missing for an instant while the player respawns; leave the orb for a real claim
					local backpack = player:FindFirstChildOfClass("Backpack")
					if not backpack then return end
					if item and item.Parent == orb then
						if handle and handle:IsA("BasePart") then handle.Anchored = false end
						item.Parent = backpack
						print("[CenterLoot] " .. player.Name .. " claimed the center loot: " .. item.Name)
					end
					orb:Destroy()
				end
			end
		end
	end)
	
	-- Destroy after 15 seconds if not collected
	task.delay(15, function()
		if orb and orb.Parent then
			orb:Destroy()
		end
	end)
end

-- Listen for round start/stop
local lootRoundActive = false
if RoundStateEvent then
	RoundStateEvent.Event:Connect(function(state)
		if state == "RoundStart" then
			if lootRoundActive then return end
			lootRoundActive = true
			task.spawn(function()
				-- First loot appears after 10 seconds
				task.wait(10)
				while lootRoundActive do
					local cp = findCenterPlatform()
					if not cp then break end
					local okL, errL = pcall(spawnLoot) -- v68: one bad spawn can't end centre loot for the rest of the round
					if not okL then warn("[CenterLootSpawner] v68: spawn failed: " .. tostring(errL)) end
					-- wait the interval, but bail early if the round ends
					local waited = 0
					while waited < CENTER_LOOT_INTERVAL and lootRoundActive do
						task.wait(1)
						waited = waited + 1
					end
				end
				-- clean up any leftover orb when the round ends
				local oldOrb = Workspace:FindFirstChild("CenterLoot")
				if oldOrb then oldOrb:Destroy() end
			end)
		elseif state == "Intermission" then
			lootRoundActive = false
		end
	end)
end
````

## s0149-part-1

Path: `ServerScriptService/ClientErrorLog.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b9f33c11ea2de059d625d851590dc18fb0a2e13177efdb6fd3032eb974bca210`.

````lua
-- ClientErrorLog (Tab, v196): keeps the last 200 client script errors players' devices reported (ClientErrorReport).
-- Each player may send at most 20 per minute; every field is type-checked and cut short; nothing is ever run or
-- echoed back. Readable from the server: require(ServerScriptService.ClientErrorLog).recent() or _G.SOPClientErrors.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ev = RS:FindFirstChild("ClientErrorReport")
if not ev then ev = Instance.new("RemoteEvent") ev.Name = "ClientErrorReport" ev.Parent = RS end
local Log = { buffer = {}, max = 200, perMin = 20, dropped = 0 }
local rate = {}
local function clean(v, n)
	if type(v) ~= "string" then return "" end
	return (string.gsub(string.sub(v, 1, n), "[%c]", " "))
end
function Log.add(player, msg, trace, where, device)
	local uid = player and player.UserId or 0
	local now = os.clock()
	local r = rate[uid]
	if not r or now - r.t0 > 60 then r = { t0 = now, n = 0 } rate[uid] = r end
	r.n += 1
	if r.n > Log.perMin then Log.dropped += 1 return false end
	local e = {
		t = os.time(), user = uid, name = player and string.sub(player.Name, 1, 40) or "?",
		msg = clean(msg, 300), trace = clean(trace, 600), where = clean(where, 120),
		device = (device == "touch" or device == "gamepad" or device == "pc") and device or "?",
	}
	table.insert(Log.buffer, e)
	while #Log.buffer > Log.max do table.remove(Log.buffer, 1) end
	warn(string.format("[ClientError] %s (%s): %s | %s", e.name, e.device, e.msg, e.where))
	return true
end
function Log.recent(n)
	local out = {}
	local b = Log.buffer
	for i = math.max(1, #b - (n or 50) + 1), #b do table.insert(out, b[i]) end
	return out
end
ev.OnServerEvent:Connect(function(player, msg, trace, where, device)
	pcall(Log.add, player, msg, trace, where, device)
end)
Players.PlayerRemoving:Connect(function(p) rate[p.UserId] = nil end)
_G.SOPClientErrors = Log
return Log
````

## s0150-part-1

Path: `ServerScriptService/ClientErrorLogBoot.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `c4a27a2f753ecc0121ff899ee79eb380fea014cc7f2e34212df4013b1d00f689`.

````lua
-- Tab v196: starts the client error log (ClientErrorLog keeps the buffer)
require(script.Parent:WaitForChild("ClientErrorLog"))
````

## s0151-part-1

Path: `ServerScriptService/ClosingPillars.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `e8973f620de250f3a81e9ad34731e0da08a2b2d15e6108722a6152aa5669a042`.

````lua
-- ClosingPillars (Tab, Nov 4 2026) — ON BY DEFAULT (the owner, Nov 4 10:04 PM: it shouldn't need a toggle; items stay every 10 s).
-- the owner (10:56 PM Nov 3): the core loop is boring because players can't reach each other's pillars and sit waiting for
-- items. Idea he approved: the pillars close in during a round, plus an item every 5 s instead of 10 (try it out).
-- Toggle: ReplicatedStorage.ClosingPillars (BoolValue, default TRUE - every round starts with pillars closing).
-- Chat "/closing off" remains as an escape hatch (only the game's creator and the test alt SOP_Tester8 can flip it);
-- it takes effect at the next round start, and off mid-round stops the pillars where they are.
-- What happens when it is on, per round (v2, Nov 4 retune after the owner's 7:45/7:48 AM feedback: "way too fast", "too much",
-- "why didn't the red one close in", "every 15 seconds the pillars should move just a little ... smoother ... no player
-- should actually fall off"):
--   From CONFIG.FIRST_STEP_AT s, every CONFIG.STEP_INTERVAL s, EVERY outer pillar still standing takes one small step
--   (CONFIG.STEP_STUDS) toward the middle, eased (sine in-out over CONFIG.TWEEN_TIME s, top speed ~3.5 studs/s). All 12 move
--   the same distance at the same time, so the ring shrinks evenly (the v1 plus-grid held the 4 axis pillars back — the red
--   and blue ones — which is why the red one barely moved). Steps stop when the closest two pillars are CONFIG.MIN_GAP
--   studs apart (edge to edge); the last step is shortened to land exactly there. Every path is checked at start-up.
--   Pillars on the X/Z axes go straight in; the 8 others go in along a line blended CONFIG.DIAGONAL_BLEND of the way from
--   straight-in toward their quadrant's diagonal, which keeps every neighbour gap shrinking evenly instead of two corners
--   meeting early (with straight-in only, corner pairs hit the minimum after ~15 studs and the rest could not move).
--   Items: RoundSystem still gives its item every 10 s (untouched). The optional extra halfway give (same tools, same
--   uniform pick, same cap, same "You got an item!") exists below but is DISABLED while CONFIG.EXTRA_ITEMS is false.
--   Pillars go back to their original spots at intermission. Collapsed pillars (PillarCollapse) stay down until its reset.
-- How it stays compatible with the locked scripts (none edited):
--   * PillarCollapse moves pillars with PivotTo(home * offset). We move the parts but keep each model's WorldPivot at its
--     original home, so its shake/sink/reset are applied relative to where the pillar is now.
--   * PillarCrumbling (client) jitters PlatformCover around its OriginalPos attribute: we keep that attribute current.
--   * Players are carried by ClosingPillarsClient (client) which also renders the slide smoothly every frame; bots are
--     carried here (their move target is shifted too), and BotAI's cached pillar centres are kept current.
-- ROLLBACK: delete this script, StarterPlayer.StarterPlayerScripts.ClosingPillarsClient and ReplicatedStorage.ClosingPillars.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CREATOR_ID = <owner user id>
local ALLOW_NAMES = { SOP_Tester8 = true }
-- ===== CONFIG: every tuning number lives here =====
local CONFIG = {
	FIRST_STEP_AT = 12,     -- round seconds before the first step (Nov 8: 12/26/40/54, so the last step ends at 0:59, just before
	                        -- the water starts at 1:00 - the owner Nov 4 9:08 AM: close enough to jump by the end of the minute;
	                        -- it also keeps the last warning clear of the SUDDEN DEATH / WATER IS RISING pop-ups at 1:00)
	STEP_INTERVAL = 14,     -- seconds between steps (was 15)
	STEP_STUDS = 11,         -- how far each pillar moves per step
	TWEEN_TIME = 5,         -- seconds each step takes (sine in-out)
	MIN_GAP = 9,            -- stop when the closest two pillars are this far apart, edge to edge (a normal running jump
	                        -- clears ~8.7 studs flat plus a stud of foot overhang each side)
	DIAGONAL_BLEND = 0.6,   -- 0 = straight at the middle, 1 = along the quadrant diagonal (axis pillars always go straight)
	EXTRA_ITEM_EARLY = 5,   -- extra item this many seconds before RoundSystem's 10 s give (= an item every 5 s)
	EXTRA_ITEMS = false,    -- Nov 4 10:05 PM, the owner: keep items every 10 s for now - the extra 5 s give stays OFF. Nov 8: the 5 s give now lives in ServerScriptService.ItemPace5s (every round, closing on or off), so this copy stays off
}
local EXTRA_ITEM_EARLY = CONFIG.EXTRA_ITEM_EARLY

local flag = RS:FindFirstChild("ClosingPillars")
-- Nov 8 (job C): the saved BoolValue was still FALSE from the v668 off-by-default test, so the on-by-default rule above never took
-- effect and no round closed in (the extra 5 s give below is off with it). Every server now starts ON; "/closing off" still works.
if flag and flag:IsA("BoolValue") then flag.Value = true end
if not flag then
	flag = Instance.new("BoolValue")
	flag.Name = "ClosingPillars"
	flag.Value = true
	flag.Parent = RS
end
local cmd = RS:FindFirstChild("ClosingPillarsCmd")
if not cmd then
	cmd = Instance.new("RemoteEvent")
	cmd.Name = "ClosingPillarsCmd"
	cmd.Parent = RS
end

local function allowed(p)
	return p and (p.UserId == CREATOR_ID or ALLOW_NAMES[p.Name] == true)
end
local function setFlag(p, word)
	if not allowed(p) then return end
	word = string.lower(tostring(word or ""))
	if word == "on" then flag.Value = true elseif word == "off" then flag.Value = false else return end
	pcall(function() cmd:FireClient(p, "ack", flag.Value, tostring(Workspace:GetAttribute("SOPCPStatus")) .. " b2") end)
end
local function hookChat(p)
	pcall(function()
		p.Chatted:Connect(function(msg)
			local w = string.match(string.lower(tostring(msg)), "^/closing%s+(%a+)%s*$")
			if w then setFlag(p, w) end
			-- test only: park this player's own camera beside their pillar (for clips); creator / SOP_Tester8 only
			local cw = string.match(string.lower(tostring(msg)), "^/cpcam%s+(%a+)%s*$")
			if cw and allowed(p) then pcall(function() cmd:FireClient(p, "cam", cw == "on") end) end
		end)
	end)
end
Players.PlayerAdded:Connect(hookChat)
for _, p in ipairs(Players:GetPlayers()) do hookChat(p) end
cmd.OnServerEvent:Connect(function(p, action, word)
	if action == "set" then setFlag(p, word) end
end)

---------------------------------------------------------------------------------------------------------------------
-- arena snapshot (taken at server start, before anything moves)
---------------------------------------------------------------------------------------------------------------------
local arena = Workspace:WaitForChild("Arena", 30)
local mid = arena and arena:FindFirstChild("MiddlePillar")
local pillars = {}   -- { model, parts = {BasePart}, homeCF = {CFrame}, pivot, cx, cz, w, dir = Vector3 (unit, XZ), cover, coverHome }
local byModel = {}
local enabledGeom = false
local function bbox(m)
	local ok, cf, size = pcall(function() return m:GetBoundingBox() end)
	if ok then return cf, size end
	return nil
end
-- world-space XZ footprint (half-extents of every part, rotation included). A model's GetBoundingBox is in its pivot's
-- frame, and the MiddlePillar's pivot is tipped on its side (its box reads 189 studs wide), which disabled the feature (v674).
local function footprint(m, cx, cz)
	local ext = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			local cf, h = d.CFrame, d.Size / 2
			local rx = math.abs(cf.RightVector.X) * h.X + math.abs(cf.UpVector.X) * h.Y + math.abs(cf.LookVector.X) * h.Z
			local rz = math.abs(cf.RightVector.Z) * h.X + math.abs(cf.UpVector.Z) * h.Y + math.abs(cf.LookVector.Z) * h.Z
			ext = math.max(ext, math.abs(cf.Position.X - cx) + rx, math.abs(cf.Position.Z - cz) + rz)
		end
	end
	return ext * 2
end
local function sgn(x) if x > 0.5 then return 1 elseif x < -0.5 then return -1 else return 0 end end
local sMax = 0  -- how far (studs) every pillar travels in total before MIN_GAP is reached

local function initGeometry()
	if not (arena and mid) then Workspace:SetAttribute("SOPCPStatus", "no arena") return end
	local mcf, msize = bbox(mid)
	local cX, cZ = mcf.Position.X, mcf.Position.Z
	local maxW = 0
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
			local cf, size = bbox(m)
			if cf then
				local e = { model = m, parts = {}, homeCF = {}, pivot = m:GetPivot(), cx = cf.Position.X, cz = cf.Position.Z }
				e.w = footprint(m, e.cx, e.cz)
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("BasePart") then
						table.insert(e.parts, d)
						table.insert(e.homeCF, d.CFrame)
						if d.Name == "PlatformCover" and d.Parent == m then e.cover = d e.coverHome = d.Position end
					end
				end
				maxW = math.max(maxW, e.w)
				table.insert(pillars, e)
				byModel[m] = e
			end
		end
	end
	local ok = (#pillars == 12)
	-- direction of travel per pillar
	local bl = math.clamp(CONFIG.DIAGONAL_BLEND, 0, 1)
	for _, e in ipairs(pillars) do
		local dx, dz = cX - e.cx, cZ - e.cz
		local len = math.sqrt(dx * dx + dz * dz)
		if len < 1 then ok = false break end
		local rx, rz = dx / len, dz / len
		if math.abs(dx) > 5 and math.abs(dz) > 5 then
			local gx, gz = sgn(dx) / math.sqrt(2), sgn(dz) / math.sqrt(2)
			rx, rz = rx * (1 - bl) + gx * bl, rz * (1 - bl) + gz * bl
			local n = math.sqrt(rx * rx + rz * rz)
			rx, rz = rx / n, rz / n
		end
		e.dir = Vector3.new(rx, 0, rz)
	end
	-- closest edge-to-edge distance (axis-aligned square footprints, as the pillars are) when everyone has moved s studs
	local mw = footprint(mid, cX, cZ)
	local function sqGap(ax, az, aw, bx, bz, bw)
		local gx = math.max(0, math.abs(ax - bx) - (aw + bw) / 2)
		local gz = math.max(0, math.abs(az - bz) - (aw + bw) / 2)
		return math.sqrt(gx * gx + gz * gz)
	end
	local function minGapAt(sv)
		local worst = math.huge
		for i, e in ipairs(pillars) do
			local ax, az = e.cx + e.dir.X * sv, e.cz + e.dir.Z * sv
			worst = math.min(worst, sqGap(ax, az, e.w, cX, cZ, mw))
			for j = i + 1, #pillars do
				local f = pillars[j]
				worst = math.min(worst, sqGap(ax, az, e.w, f.cx + f.dir.X * sv, f.cz + f.dir.Z * sv, f.w))
			end
		end
		return worst
	end
	if ok then
		local g0 = minGapAt(0)
		if g0 < CONFIG.MIN_GAP then ok = false end
		-- walk the shared path in 0.1-stud steps until the next one would break MIN_GAP (checks every point on the way)
		local sv = 0
		while ok and sv < 200 and minGapAt(sv + 0.1) >= CONFIG.MIN_GAP do sv += 0.1 end
		sMax = math.floor(sv * 10 + 0.5) / 10
		if sMax < 1 then ok = false end
		print(string.format("[ClosingPillars] geometry: %d pillars, widest %.1f, middle %.1f, gap now %.1f, travel %.1f studs to a %.1f-stud gap (%d steps)",
			#pillars, maxW, mw, g0, sMax, CONFIG.MIN_GAP, math.ceil(sMax / CONFIG.STEP_STUDS - 0.001)))
		Workspace:SetAttribute("SOPCPTravel", sMax)
	end
	enabledGeom = ok
	if not ok then warn("[ClosingPillars] arena does not match the expected 12-pillar ring; feature disabled") end
	for _, e in ipairs(pillars) do
		if e.dir then e.model:SetAttribute("SOPCPDir", e.dir) end
		for i, p in ipairs(e.parts) do p:SetAttribute("SOPCPHomePos", e.homeCF[i].Position) end
	end
	Workspace:SetAttribute("SOPCPStatus", ok and "ready" or "arena mismatch, disabled")
end
local okInit, errInit = pcall(initGeometry)
if not okInit then
	enabledGeom = false
	Workspace:SetAttribute("SOPCPStatus", "init error: " .. string.sub(tostring(errInit), 1, 120))
	warn("[ClosingPillars] init error: " .. tostring(errInit))
end

-- BotAI keeps its own cached pillar centres; keep them current (same table, edited in place)
local botPillar = {}
task.spawn(pcall, function()
	local BotAI = require(SSS:WaitForChild("BotAI", 10))
	for _, pl in ipairs(BotAI.getPillars()) do
		if pl.model and byModel[pl.model] then botPillar[pl.model] = { pl = pl, cx = pl.cx, cz = pl.cz } end
	end
end)

---------------------------------------------------------------------------------------------------------------------
-- moving
---------------------------------------------------------------------------------------------------------------------
local active, clock, stage, sliding, slideStart, fFrom, fTo, fNow = false, 0, 0, false, 0, 0, 0, 0 -- f = studs travelled (s)
local shifted = false
local publishedT0 = nil
local function frozen()
	return (tonumber(Workspace:GetAttribute("SOPTimeStoppedUntil")) or 0) > Workspace:GetServerTimeNow()
end
local function smooth(u) return (1 - math.cos(math.pi * u)) / 2 end -- sine in-out
local function downed(m) return m:GetAttribute("SOPCollapsing") ~= nil or m:GetAttribute("SOPCollapsed") ~= nil end

local botRay = RaycastParams.new()
botRay.FilterType = Enum.RaycastFilterType.Include
local inc = {}
for _, e in ipairs(pillars) do table.insert(inc, e.model) end
botRay.FilterDescendantsInstances = inc

local function moveTo(e, off)
	local cfs = table.create(#e.parts)
	for i, cf in ipairs(e.homeCF) do cfs[i] = cf + off end
	Workspace:BulkMoveTo(e.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	pcall(function() e.model.WorldPivot = e.pivot end) -- PillarCollapse's PivotTo(home * x) stays relative to here
	if e.cover then e.cover:SetAttribute("OriginalPos", e.coverHome + off) end
	local bp = botPillar[e.model]
	if bp then bp.pl.cx, bp.pl.cz = bp.cx + off.X, bp.cz + off.Z end
	e.off = off
end

-- Nov 8 (job C): carry what lies on a sliding pillar (see applyF)
local carryErr = false
local POSKEYS = { "pos", "cpos", "rpos", "home" }
local looseParams = OverlapParams.new()
looseParams.FilterType = Enum.RaycastFilterType.Exclude
local function pillarTop(e)
	if not e.topY then
		local t = -math.huge
		for i, p in ipairs(e.parts) do t = math.max(t, e.homeCF[i].Position.Y + p.Size.Y / 2) end
		e.topY = t
	end
	return e.topY
end
local function pillarUnder(pos, prevOff)
	for e, po in pairs(prevOff) do
		local h = e.w / 2 + 0.5
		local top = pillarTop(e)
		if math.abs(pos.X - (e.cx + po.X)) <= h and math.abs(pos.Z - (e.cz + po.Z)) <= h and pos.Y >= top - 3 and pos.Y <= top + 12 then
			return e
		end
	end
	return nil
end
local function shiftRec(rec, delta, prevOff)
	if type(rec) ~= "table" or rec.dead or typeof(rec.pos) ~= "Vector3" then return end
	local e = pillarUnder(rec.pos, prevOff)
	local d = e and delta[e.model]
	if not (d and d.Magnitude > 0) then return end
	for _, k in ipairs(POSKEYS) do if typeof(rec[k]) == "Vector3" then rec[k] = rec[k] + d end end
	if type(rec.spots) == "table" then
		for i, v in ipairs(rec.spots) do if typeof(v) == "Vector3" then rec.spots[i] = v + d end end
	end
	local m = rec.model or rec.part
	if typeof(m) == "Instance" and m.Parent then
		if m:IsA("Model") then m:PivotTo(m:GetPivot() + d) elseif m:IsA("BasePart") then m.CFrame = m.CFrame + d end
	end
end
local function carryLoose(delta, prevOff)
	-- 1) placed items, caltrops, glue
	local IH = rawget(_G, "SOPItemHandler")
	if type(IH) == "table" then
		if type(IH.placed) == "table" then for _, rec in ipairs(IH.placed) do shiftRec(rec, delta, prevOff) end end
		if type(IH.glues) == "table" then for _, rec in ipairs(IH.glues) do shiftRec(rec, delta, prevOff) end end
		if type(IH.caltrops) == "table" then
			for _, g in ipairs(IH.caltrops) do
				if type(g) == "table" and type(g.spikes) == "table" then for _, rec in ipairs(g.spikes) do shiftRec(rec, delta, prevOff) end end
			end
		end
	end
	-- 2) loose dropped Tools lying on top
	local ex = { arena }
	local bots = Workspace:FindFirstChild("Bots")
	if bots then table.insert(ex, bots) end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	looseParams.FilterDescendantsInstances = ex
	local moved = {}
	for e, po in pairs(prevOff) do
		local d = delta[e.model]
		if d and d.Magnitude > 0 then
			local top = pillarTop(e)
			local hits = Workspace:GetPartBoundsInBox(CFrame.new(e.cx + po.X, top + 3, e.cz + po.Z), Vector3.new(e.w, 6, e.w), looseParams)
			for _, part in ipairs(hits) do
				if not part.Anchored and part:FindFirstAncestorOfClass("Tool") then
					local root = part.AssemblyRootPart or part
					if not moved[root] then moved[root] = true root.CFrame = root.CFrame + d end
				end
			end
		end
	end
end

local function applyF(f)
	-- which pillar is each bot standing on (before the move)
	local carry = {}
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, b in ipairs(bots:GetChildren()) do
			local root = b:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and not root.Anchored then
				local hit = Workspace:Raycast(root.Position, Vector3.new(0, -14, 0), botRay)
				if hit then
					local m = hit.Instance
					while m and not byModel[m] do m = m.Parent end
					if m then carry[b] = m end
				end
			end
		end
	end
	local delta, prevOff = {}, {}
	for _, e in ipairs(pillars) do
		if not downed(e.model) then
			local off = e.dir * f
			prevOff[e] = e.off or Vector3.zero
			delta[e.model] = off - prevOff[e]
			moveTo(e, off)
		end
	end
	-- Nov 8 (job C): things lying on a sliding pillar ride along with it (before this they stayed in mid-air while the pillar
	-- slid out from under them): placed items (Bear Trap, TNT, Banana Peel, Paint Bucket ... from ItemHandler's own lists, read
	-- through its _G handle: the model and its trigger spot both move), Caltrops, Glue, and loose dropped Tools.
	local okC, errC = pcall(carryLoose, delta, prevOff)
	if not okC and not carryErr then carryErr = true warn("[ClosingPillars] carry error: " .. tostring(errC)) end
	for b, m in pairs(carry) do
		local d = delta[m]
		if d and d.Magnitude > 0 then
			local root = b:FindFirstChild("HumanoidRootPart")
			if root then root.CFrame = root.CFrame + d end
			local hum = b:FindFirstChildOfClass("Humanoid")
			if hum and not hum.WalkToPart then pcall(function() hum.WalkToPoint = hum.WalkToPoint + d end) end
		end
	end
	fNow = f
end

local function publish(t0)
	if t0 ~= publishedT0 then
		publishedT0 = t0
		Workspace:SetAttribute("SOPCPT0", t0)
	end
end

local function restore()
	active, sliding = false, false
	publish(nil)
	Workspace:SetAttribute("SOPCPStage", nil)
	if not shifted then return end
	shifted = false
	for _, e in ipairs(pillars) do
		pcall(function()
			Workspace:BulkMoveTo(e.parts, e.homeCF, Enum.BulkMoveMode.FireCFrameChanged)
			e.model.WorldPivot = e.pivot
			if e.cover then e.cover:SetAttribute("OriginalPos", e.coverHome) end
		end)
		local bp = botPillar[e.model]
		if bp then bp.pl.cx, bp.pl.cz = bp.cx, bp.cz end
		e.off = nil
	end
	fNow = 0
	Workspace:SetAttribute("SOPPillarsShifted", nil)
end

-- Nov 8 (job C): Workspace.SOPCPNextAt = server time the next step starts (nil while frozen, sliding, done or off), so the client
-- can warn players a few seconds before every step (countdown + glowing rims on the pillars that are about to move).
local nextPub = nil
local function setNext(v)
	if v == nil then
		if nextPub ~= nil then nextPub = nil Workspace:SetAttribute("SOPCPNextAt", nil) end
		return
	end
	if nextPub == nil or math.abs(v - nextPub) > 0.25 then nextPub = v Workspace:SetAttribute("SOPCPNextAt", v) end
end
local hbErr = false
local function step(dt)
	if not active then setNext(nil) return end
	if frozen() then if sliding then publish(nil) end setNext(nil) return end
	clock += dt
	if not sliding and fNow < sMax - 0.01 then
		setNext(Workspace:GetServerTimeNow() + math.max(0, CONFIG.FIRST_STEP_AT + stage * CONFIG.STEP_INTERVAL - clock))
	else
		setNext(nil)
	end
	if not sliding and fNow < sMax - 0.01 and clock >= CONFIG.FIRST_STEP_AT + stage * CONFIG.STEP_INTERVAL then
		stage += 1
		sliding, slideStart, fFrom, fTo = true, clock, fNow, math.min(sMax, fNow + CONFIG.STEP_STUDS)
		shifted = true
		Workspace:SetAttribute("SOPPillarsShifted", true)
		Workspace:SetAttribute("SOPCPFrom", fFrom)
		Workspace:SetAttribute("SOPCPTo", fTo)
		Workspace:SetAttribute("SOPCPDur", CONFIG.TWEEN_TIME)
		Workspace:SetAttribute("SOPCPLast", fTo >= sMax - 0.01)
		Workspace:SetAttribute("SOPCPStage", stage)
	end
	if sliding then
		local u = math.min(1, (clock - slideStart) / CONFIG.TWEEN_TIME)
		if u >= 1 then publish(nil) elseif publishedT0 == nil then publish(Workspace:GetServerTimeNow() - (clock - slideStart)) end
		applyF(fFrom + (fTo - fFrom) * smooth(u))
		if u >= 1 then sliding = false end
	end
end
RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(step, dt)
	if not ok and not hbErr then
		hbErr = true
		Workspace:SetAttribute("SOPCPStatus", "step error: " .. string.sub(tostring(err), 1, 120))
		warn("[ClosingPillars] step error: " .. tostring(err))
	end
end)

---------------------------------------------------------------------------------------------------------------------
-- 5 s items (one extra give between RoundSystem's 10 s gives) — same give as RoundSystem's own
---------------------------------------------------------------------------------------------------------------------
local roundEvent = RS:FindFirstChild("RoundUIEvent")
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
local itemPool = {}
local ItemsFolder = SS:FindFirstChild("Items")
if ItemsFolder then
	for _, item in ipairs(ItemsFolder:GetChildren()) do
		if item:IsA("Tool") then itemPool[item.Name] = item end
	end
end
local function giveRandomItemToModel(model)
	if not model then return end
	local itemNames = {}
	for name in pairs(itemPool) do table.insert(itemNames, name) end
	if #itemNames == 0 then return end
	local picked = itemNames[math.random(1, #itemNames)]
	local itemTemplate = itemPool[picked]
	if not itemTemplate then return end
	local clone = itemTemplate:Clone()
	if model:GetAttribute("IsBot") then
		local ok, BB = pcall(function() return require(SSS:WaitForChild("BotBackpack", 5)) end)
		local bp = ok and BB and BB.get(model, true)
		if bp then clone.Parent = bp else clone:Destroy() end
		return
	end
	clone.Parent = model
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum:EquipTool(clone) end) end
end
local function giveRandomItem(player)
	if ItemCap and ItemCap.isFull(player) then ItemCap.toast(player) return end
	giveRandomItemToModel(player.Character)
	if roundEvent then roundEvent:FireClient(player, "ItemReceived", "You got an item!") end
end
local function aliveBody(model)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false end
	local kp = arena and arena:FindFirstChild("WaterController") and arena.WaterController:FindFirstChild("KillPlane")
	if kp and root.Position.Y < kp.Position.Y then return false end
	return true
end

local NEXT = "SOPNextItemAt"
local mine = setmetatable({}, { __mode = "k" })    -- [player] = the value we wrote ourselves
local pending = setmetatable({}, { __mode = "k" }) -- [player] = RoundSystem's deadline we scheduled an extra give for
local botCycles = {}
local function onNext(p)
	local v = p:GetAttribute(NEXT)
	if v ~= nil and mine[p] == v then return end
	mine[p] = nil
	pending[p] = nil
	if v == nil or not active or not CONFIG.EXTRA_ITEMS then return end
	local now = Workspace:GetServerTimeNow()
	local at = v - EXTRA_ITEM_EARLY
	if at - now < 1 then return end
	pending[p] = v
	mine[p] = at
	p:SetAttribute(NEXT, at)
	task.delay(at - now, function()
		if pending[p] ~= v or not active or not p.Parent then return end
		if p:GetAttribute("InRound") and not frozen() and aliveBody(p.Character) then pcall(giveRandomItem, p) end
		if pending[p] == v and p:GetAttribute(NEXT) == at then mine[p] = v p:SetAttribute(NEXT, v) end
	end)
	-- bots: once per RoundSystem cycle, the same extra give
	local key = math.floor(v * 2 + 0.5)
	if not botCycles[key] then
		botCycles[key] = true
		task.delay(at - now, function()
			botCycles[key] = nil
			if not active or frozen() then return end
			local bots = Workspace:FindFirstChild("Bots")
			if not bots then return end
			for _, b in ipairs(bots:GetChildren()) do
				if b:IsA("Model") and b:GetAttribute("IsBot") and aliveBody(b) and not (ItemCap and ItemCap.isModelFull and ItemCap.isModelFull(b)) then
					pcall(giveRandomItemToModel, b)
				end
			end
		end)
	end
end
local function hookPlayer(p)
	p:GetAttributeChangedSignal(NEXT):Connect(function() onNext(p) end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end

---------------------------------------------------------------------------------------------------------------------
-- round hooks
---------------------------------------------------------------------------------------------------------------------
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "RoundStart" then
			restore()
			if flag.Value and enabledGeom then
				active, clock, stage, sliding, fNow = true, 0, 0, false, 0
				Workspace:SetAttribute("SOPCPStage", 0)
				print("[ClosingPillars] round start: closing pillars ON (items stay every 10 s)")
			elseif flag.Value then
				warn("[ClosingPillars] toggle is on but the feature is disabled: " .. tostring(Workspace:GetAttribute("SOPCPStatus")))
			end
		elseif state == "Intermission" then
			restore()
		end
	end)
end
Workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()
	-- the round is over (RoundSystem clears it) -> stop; the pillars go home at intermission
	if Workspace:GetAttribute("SOPWaterPct") == nil and active and clock > 1 then active = false sliding = false publish(nil) end
end)
flag.Changed:Connect(function()
	if not flag.Value and active then active = false sliding = false publish(nil) end -- off mid-round: stop where they are
end)
````

## s0152-part-1

Path: `ServerScriptService/CodesServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `0f8016948601353b956261cd3ca7159c60fc370592f82eb91ed5e34a8ad0537d`.

````lua
-- CodesServer (Tab, Oct 2026): RemoteFunction ReplicatedStorage.RedeemCode(code) -> { ok = bool, msg = string }
-- Codes + rewards live in ServerStorage.ShopCodes. Each player can use each code once; the used list is saved with
-- the rest of their data (DataManager field redeemedCodes / attribute RedeemedCodes).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))
local Codes = require(ServerStorage:WaitForChild("ShopCodes", 5))

local rf = RS:FindFirstChild("RedeemCode")
if not rf then
	rf = Instance.new("RemoteFunction")
	rf.Name = "RedeemCode"
	rf.Parent = RS
end

local busy = {}
local function has(list, code)
	for c in string.gmatch(list, "[^,]+") do
		if c == code then return true end
	end
	return false
end

local function redeem(player, raw)
	if type(raw) ~= "string" then return { ok = false, msg = "Type a code first!" } end
	if not AntiCheat:rateLimit(player, "RedeemCode", 5, 10) then return { ok = false, msg = "Slow down a little!" } end
	if player:GetAttribute("DataLoaded") ~= true then return { ok = false, msg = "Still loading, try again in a sec!" } end
	local code = string.upper((raw:gsub("%s+", ""))):sub(1, 32)
	if code == "" then return { ok = false, msg = "Type a code first!" } end
	local def = Codes[code]
	if not def or def.active == false then return { ok = false, msg = "That code doesn't exist!" } end
	if busy[player] then return { ok = false, msg = "One sec..." } end
	busy[player] = true
	local list = player:GetAttribute("RedeemedCodes") or ""
	if has(list, code) then busy[player] = nil return { ok = false, msg = "You already used this code!" } end
	local parts = {}
	if def.cash and def.cash > 0 and not ServerUtil:getStat(player, "Coins") then busy[player] = nil return { ok = false, msg = "Try again in a sec!" } end
	-- v250: mark the code used FIRST (like every other reward here), then grant, so nothing can ever grant it twice
	player:SetAttribute("RedeemedCodes", list == "" and code or (list .. "," .. code))
	if def.cash and def.cash > 0 then
		ServerUtil:addCoins(player, def.cash)
		table.insert(parts, "+" .. def.cash .. " Cash")
	end
	if def.rolls and def.rolls > 0 then ServerUtil:addAttribute(player, "Rolls", def.rolls, 0) table.insert(parts, "+" .. def.rolls .. " Rolls") end
	if def.potions then
		local potionScript = SSS:FindFirstChild("PotionManager")
		local addPotion = potionScript and potionScript:FindFirstChild("AddPotion")
		for _, p in ipairs(def.potions) do
			if addPotion and addPotion:IsA("BindableFunction") then addPotion:Invoke(player, p.id, p.amount or 1) end
			table.insert(parts, "+" .. (p.amount or 1) .. " " .. (p.label or p.id))
		end
	end
	local saveNow = SSS:FindFirstChild("DataSaveNow")
	if saveNow then saveNow:Fire(player) end
	busy[player] = nil
	return { ok = true, msg = "Redeemed! " .. table.concat(parts, " ") }
end

-- v250 (review fix): an error inside redeem used to leave busy[player] set, so every later try said "One sec..." until rejoin
rf.OnServerInvoke = function(player, raw)
	local ok, res = pcall(redeem, player, raw)
	if ok then return res end
	busy[player] = nil
	warn("[CodesServer] " .. tostring(res))
	return { ok = false, msg = "Try again in a sec!" }
end

Players.PlayerRemoving:Connect(function(p) busy[p] = nil end)
````

## s0153-part-1

Path: `ServerScriptService/CoinHandler.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `a0f6a5d7191e6bf63c3a278d5419e684c16ec10d86a9f9cdd8da3cd37abcbfc7`.

````lua
-- ===== COIN SYSTEM =====
-- Gives coins to players for eliminations and round wins

local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local PlayerEliminated = SSS:WaitForChild("PlayerEliminated", 30)
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))

-- Create leaderstats for each player
Players.PlayerAdded:Connect(function(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player
	end
	if not leaderstats:FindFirstChild("Coins") then
		local coins = Instance.new("IntValue")
		coins.Name = "Coins"
		coins.Value = 0
		coins.Parent = leaderstats
	end
end)

-- Nov 10 economy (task c50d45ee, the owner 3:29 PM: "50 for a player KO, 50 for a bot too"): with ReplicatedStorage.EconomyNov10 on,
-- the KO cash (still 50, players and bots alike, same pass math) is paid only if the knocker's hit landed in the last
-- EconomyNov10.KO_WINDOW (15) seconds before the victim went out, and it shows on the results card's breakdown.
-- Off = exactly the old code below. The kill credit itself (kill feed, Eliminations, quest, BP XP) is not changed.
-- Nov 23 (pay per kill): every KO also pays 25 BattlePassXP, in both paths below. KO cash unchanged (50).
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 10)) end)
local Econ = nil
pcall(function() Econ = require(SSS:WaitForChild("EconomyNov10", 10)) end)

-- Batch 39 (blessing mastery, Pet Simulator 99 pattern): KOs feed XP to the
-- knocker's equipped blessing. 100 XP = 1 level; -2% Q cooldown per 10
-- levels, cap -10% at level 50 (see KitAbilityHandler). "Default" has no Q
-- ability, so it earns nothing. Bot KOs count, same as the 50-coin KO pay.
local KitManager = nil
pcall(function() KitManager = require(SSS:WaitForChild("KitManager", 10)) end)
local function awardMasteryXP(plr, amount)
	if not plr or not KitManager then return end
	local kitName = KitManager:getKitName(plr)
	if type(kitName) ~= "string" or kitName == "Default" or kitName == "" then return end
	local key = "MasteryXP_" .. string.gsub(kitName, "[^%w_]", "_")
	plr:SetAttribute(key, (tonumber(plr:GetAttribute(key)) or 0) + amount)
end

-- Batch 42 (earnable titles, BedWars Scholar / Anime Vanguards tournament-title
-- pattern): titles are earned from stats the game already saves (wins, KOs) and
-- shown above the player's head. Four titles:
--   PillarKing   100 round wins (leaderstats Wins)
--   Untouchable  10 wins in a row (TitleProg_WinStreak; an elimination breaks it)
--   FirstBlood   50 first KOs of a round (TitleProg_FirstBloods)
--   ComebackKid  win a round with 0 KOs this round (roundKOs, this script)
-- Earned flags are attributes Title_<id> (saved by DataManager, same prefix-scan
-- pattern as MasteryXP_); the shown title is the EquippedTitle attribute, owned
-- by SOPSettingsServer (persisted in SOPSettings_v1, rendered over the head).
-- A newly earned title auto-equips (latest earned wins); the picker is a v2
-- follow-up. No coins/XP/roll odds/prices/gamepasses touched.
local function awardTitle(plr, id)
	if not plr or plr:GetAttribute("Title_" .. id) == true then return end
	plr:SetAttribute("Title_" .. id, true)
	plr:SetAttribute("EquippedTitle", id) -- auto-equip the latest earned title
end

local roundKOs = {} -- [Player] = KOs this round (knocker side); cleared on RoundStart
local firstBloodDone = false -- this round already had a first KO with a knocker

local RoundStateEvent42 = nil
pcall(function() RoundStateEvent42 = SSS:WaitForChild("RoundStateEvent", 30) end)
if RoundStateEvent42 and RoundStateEvent42:IsA("BindableEvent") then
	RoundStateEvent42.Event:Connect(function(state)
		if state == "RoundStart" then
			roundKOs = {}
			firstBloodDone = false
		end
	end)
end

local RoundWon42 = nil
pcall(function() RoundWon42 = SSS:WaitForChild("RoundWon", 30) end)
if RoundWon42 and RoundWon42:IsA("BindableEvent") then
	RoundWon42.Event:Connect(function(plr)
		if not plr or plr.Parent ~= Players then return end
		-- RoundSystem fires RoundWon AFTER addWins, so leaderstats Wins is current.
		local streak = (tonumber(plr:GetAttribute("TitleProg_WinStreak")) or 0) + 1
		plr:SetAttribute("TitleProg_WinStreak", streak)
		if streak >= 10 then awardTitle(plr, "Untouchable") end
		local wins = 0
		local ls = plr:FindFirstChild("leaderstats")
		local w = ls and ls:FindFirstChild("Wins")
		if w and w:IsA("IntValue") then wins = w.Value end
		if wins >= 100 then awardTitle(plr, "PillarKing") end
		if (roundKOs[plr] or 0) == 0 then awardTitle(plr, "ComebackKid") end
	end)
end

-- Listen for eliminations and reward knocker
if PlayerEliminated then
	PlayerEliminated.Event:Connect(function(targetPlayer, knockerPlayer, botModel)
		-- Batch 42 (titles): bookkeeping runs before either KO-pay branch.
		if targetPlayer then
			-- eliminated = lost the round: the win streak breaks here, never on a win.
			targetPlayer:SetAttribute("TitleProg_WinStreak", 0)
		end
		if knockerPlayer and knockerPlayer ~= targetPlayer then
			roundKOs[knockerPlayer] = (roundKOs[knockerPlayer] or 0) + 1
			if not firstBloodDone then
				firstBloodDone = true -- first KO of the round with a knocker (a
				-- self-drown with no knocker does not take it)
				local n = (tonumber(knockerPlayer:GetAttribute("TitleProg_FirstBloods")) or 0) + 1
				knockerPlayer:SetAttribute("TitleProg_FirstBloods", n)
				if n >= 50 then awardTitle(knockerPlayer, "FirstBlood") end
			end
		end
		if knockerPlayer and knockerPlayer ~= targetPlayer and Econ and Econ.on() then
			local victim = targetPlayer or botModel
			local age = KnockTag and KnockTag.lastKnockAge and KnockTag:lastKnockAge(victim)
			if age ~= nil and age > Econ.KO_WINDOW then return end -- an old hit: no KO cash (unknown age = paid, as before)
			local reward = Econ.KO
			if knockerPlayer:GetAttribute("Pass_DoubleCoins") then reward *= 2 end
			if knockerPlayer:GetAttribute("Pass_VIPPass") then reward = math.floor(reward * 1.5) end
			if ServerUtil:addCoins(knockerPlayer, reward) then Econ.addPart(knockerPlayer, "KO", reward) end
			ServerUtil:addAttribute(knockerPlayer, "BattlePassXP", 25, 0) -- Nov 23: pay per kill (BP XP)
			awardMasteryXP(knockerPlayer, 10) -- Batch 39: +10 mastery XP per KO
			return
		end
		if knockerPlayer and knockerPlayer ~= targetPlayer then
			local reward = 50
			if knockerPlayer:GetAttribute("Pass_DoubleCoins") then reward *= 2 end
			if knockerPlayer:GetAttribute("Pass_VIPPass") then reward = math.floor(reward * 1.5) end
			ServerUtil:addCoins(knockerPlayer, reward)
			ServerUtil:addAttribute(knockerPlayer, "BattlePassXP", 25, 0) -- Nov 23: pay per kill (BP XP)
			awardMasteryXP(knockerPlayer, 10) -- Batch 39: +10 mastery XP per KO
		end
	end)
end
````
