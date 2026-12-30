# AND FPS BOOST no OpenWrt

Tema do painel (LuCI, Bootstrap): menu lateral, logo e cores. O nome QoS-Ex aparece como Boost-Pah, e o motor é o [QoS-Ex](https://github.com/choppyc79/QoS-Ex) (choppyc79, GPL-3.0). Volta sozinho depois de atualizações.

No PC ligado ao roteador:

```sh
scp -O andfpsboost.sh root@192.168.1.1:/tmp/
ssh root@192.168.1.1 sh /tmp/andfpsboost.sh
```

Desfazer: `ssh root@192.168.1.1 sh /etc/brand/aplicar.sh remover`

![Prévia](previa.png)

A prévia é uma simulação. OpenWrt e QoS-Ex são dos respectivos autores.
