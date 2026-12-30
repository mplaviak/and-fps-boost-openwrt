# AND FPS BOOST no OpenWrt

Tema do painel (LuCI, Bootstrap): menu lateral, logo e cores. O nome QoS-Ex aparece como Boost-Pah, e o menu traz o crédito "Com base no QoS-Ex", com link para o projeto. Volta sozinho depois de atualizações.

No PC ligado ao roteador:

```sh
scp -O andfpsboost.sh root@192.168.1.1:/tmp/
ssh root@192.168.1.1 sh /tmp/andfpsboost.sh
```

Desfazer: `ssh root@192.168.1.1 sh /etc/brand/aplicar.sh remover`

![Prévia](previa.png)

A prévia é uma simulação. OpenWrt e QoS-Ex são dos respectivos autores.
