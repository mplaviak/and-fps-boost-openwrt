# AND FPS BOOST no OpenWrt

Logo e cores no painel (LuCI, tema Bootstrap). O nome QoS-Ex aparece como Boost-Pah, com item próprio no menu principal, com o crédito "Powered by QoS-Ex" no rodapé. Volta sozinho depois de atualizações.

No PC ligado ao roteador:

```sh
scp -O andfpsboost.sh root@192.168.1.1:/tmp/
ssh root@192.168.1.1 sh /tmp/andfpsboost.sh
```

Desfazer: `ssh root@192.168.1.1 sh /etc/brand/aplicar.sh remover`

![Prévia](previa.png)

A prévia é uma simulação. OpenWrt e QoS-Ex são dos respectivos autores.
