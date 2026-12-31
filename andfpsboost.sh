#!/bin/sh
# Tema desenvolvido por Matheus Plaviak.
# AND FPS BOOST: logo e cores no painel do OpenWrt (LuCI, tema Bootstrap).
#   sh andfpsboost.sh            aplica
#   sh andfpsboost.sh remover    desfaz
#   sh /etc/brand/aplicar.sh atualizar   atualiza o QoS-Ex e reaplica o tema
#   sh /etc/brand/aplicar.sh liberar|ocultar   tela Maintenance
# Menu lateral proprio para o QoS-Ex (choppyc79, GPL-3.0).
R="${ROOT:-}"
M="$R/etc/brand"
T="$R/www/luci-static/bootstrap"
D="$R/www/luci-static/brand"
CSS="$T/cascade.css"
MENU="$R/usr/share/luci/menu.d/luci-app-qos-ex.json"
# nome "QoS-Ex" em todas as telas (arquivos, enderecos e testes internos ficam)
titulo() {
	V="$R/www/luci-static/resources/view"
	for h in "$V"/qos-ex/*.js "$V"/qos-ex/*/*.js "$V"/status/include/*qos-ex*.js; do
		[ -f "$h" ] || continue
		if [ "$1" = marca ]; then
			sed -i -E \
				-e "s/'QoS', E\('span', \{ 'class': 'qx-acc' \}, '-Ex'\)/'And-', E('span', { 'class': 'qx-acc' }, 'OS')/" \
				-e "s/'And-', E\('span', \{ 'class': 'qx-acc' \}, 'Boost'\)/'And-', E('span', { 'class': 'qx-acc' }, 'OS')/" \
				-e 's/And-Boost/And-OS/g' \
				-e "s/'Boost-', E\('span', \{ 'class': 'qx-acc' \}, 'Pah'\)/'And-', E('span', { 'class': 'qx-acc' }, 'OS')/" \
				-e 's/Boost-Pah/And-OS/g' \
				-e "s/'AND-', E\('span', \{ 'class': 'qx-acc' \}, 'OS'\)/'And-', E('span', { 'class': 'qx-acc' }, 'OS')/" \
				-e 's/AND-OS/And-OS/g' \
				-e "s/Set up QoS-Ex/Set up QoS/g" \
				-e '/# QoS-Ex settings/!s/(^|[^\/A-Za-z0-9_.-])QoS-Ex($|[^-.\/A-Za-z0-9_]|\.$|\.[^A-Za-z0-9])/\1And-OS\2/g' "$h"
		else
			sed -i -e "s/'And-', E('span', { 'class': 'qx-acc' }, 'OS')/'QoS', E('span', { 'class': 'qx-acc' }, '-Ex')/" -e "s/'And-', E('span', { 'class': 'qx-acc' }, 'Boost')/'QoS', E('span', { 'class': 'qx-acc' }, '-Ex')/" -e 's/And-OS/QoS-Ex/g' -e 's/AND-OS/QoS-Ex/g' -e 's/Boost-Pah/QoS-Ex/g' -e 's/And-Boost/QoS-Ex/g' -e "s/'Set up QoS'/'Set up QoS-Ex'/g" "$h"
		fi
	done
}
# Liga/desliga o tema de menu lateral (arquivo do cabecalho).
atalho() {
	for t in "$R"/usr/share/ucode/luci/template/themes/bootstrap*/header.ut; do
		[ -f "$t" ] || continue
		sed -i '/luci-static\/brand\/\(menu\|tema\)\./d' "$t"
		# endereco novo para o navegador largar o icone antigo
		sed -i 's/\(logo_48\.png\|logo\.svg\)?fa"/\1"/' "$t"
		[ "$1" = marca ] && sed -i 's/\(\/logo_48\.png\|\/logo\.svg\)"/\1?fa"/' "$t"
		[ "$1" = marca ] && sed -i 's|^\([[:space:]]*\)</head>|\1<link rel="stylesheet" href="/luci-static/brand/tema.css?10">\n\1<script src="/luci-static/brand/tema.js?13" defer></script>\n&|' "$t"
	done
}
# Quadro da tela inicial: 05 = primeiro da pagina (o original e 35) e acima do titulo.
quadro() {
	I="$R/www/luci-static/resources/view/status/include"
	for q in "$I"/[0-9][0-9]_qos-ex*.js; do
		[ -f "$q" ] || continue
		sed -i '/^\/\*brand:ini\*\/$/,/^\/\*brand:fim\*\/$/d' "$q"
	done
	if [ "$1" = marca ]; then para=04; else para=35; fi
	# o 35 e o original (atualizacao do QoS-Ex o recria); ele tem prioridade
	for de in 35 05 04; do
		[ "$de" = "$para" ] && continue
		for q in "$I"/${de}_qos-ex*.js; do
			[ -f "$q" ] || continue
			[ "$de" = 35 ] && rm -f "$I"/04_qos-ex*.js "$I"/05_qos-ex*.js
			mv "$q" "$I/$para${q##*/$de}"
		done
	done
	[ "$1" = marca ] || return 0
	cat > "$M/subir.js" <<'SUBIR'
/*brand:ini*/
(function () {
	function subir() {
		var t = document.querySelector('#view .qos-ex-tiles');
		var sec = t && t.closest('.cbi-section');
		var h = document.querySelector('#maincontent h2');
		if (!sec || !h) return false;
		h.parentNode.insertBefore(sec, h);
		return true;
	}
	var o = new MutationObserver(function () { if (subir()) o.disconnect(); });
	o.observe(document.body, { childList: true, subtree: true, attributes: true });
})();
/*brand:fim*/
SUBIR
	for q in "$I"/04_qos-ex*.js; do
		[ -f "$q" ] || continue
		awk -v s="$M/subir.js" '/^return baseclass\.extend\(/{while((getline l < s)>0)print l}{print}' "$q" > "$q.tmp" && cat "$q.tmp" > "$q"
		rm -f "$q.tmp"
	done
}
[ -f "$CSS" ] || { echo "ERRO: tema Bootstrap nao encontrado."; exit 1; }

limpar_css() {
	grep -q 'brand:ini' "$CSS" || return 0
	sed '/\/\* brand:ini \*\//{s///;q;}' "$CSS" > "$CSS.tmp" && printf '%s\n' "$(cat "$CSS.tmp")" > "$CSS"
	rm -f "$CSS.tmp"
}

# Tela Maintenance: so aparece se existir o arquivo de liberacao.
TRAVA='"depends": { "fs": { "/etc/brand/manutencao-liberada": "file" } }, '
manutencao() {
	[ -f "$MENU" ] || return 0
	sed -i "s|$TRAVA||" "$MENU"
	[ "$1" = marca ] && sed -i "s|\"action\": { \"type\": \"view\", \"path\": \"qos-ex/router/maintenance_|$TRAVA&|" "$MENU"
	rm -f "$R"/tmp/luci-indexcache*
}

case "$1" in
atualizar)
	# unico caminho de atualizacao: instalador oficial do QoS-Ex e o tema de novo
	[ -f "$R/root/QoS-Ex-install.sh" ] || { echo "ERRO: /root/QoS-Ex-install.sh nao encontrado."; exit 1; }
	sh "$R/root/QoS-Ex-install.sh" || exit 1
	exec sh "$M/aplicar.sh" ;;
liberar) touch "$M/manutencao-liberada"; rm -f "$R"/tmp/luci-indexcache*; echo "Maintenance liberada. Para ocultar: sh /etc/brand/aplicar.sh ocultar"; exit 0 ;;
ocultar) rm -f "$M/manutencao-liberada" "$R"/tmp/luci-indexcache*; echo "Maintenance oculta."; exit 0 ;;
esac

if [ "$1" = remover ]; then
	limpar_css
	titulo original
	atalho original
	quadro original
	manutencao original
	[ -f "$MENU" ] && sed -i -E 's/"title": "(And-Boost|Boost-Pah|AND-OS|And-OS)"/"title": "QoS-Ex"/' "$MENU"
	rm -f "$R"/tmp/luci-indexcache*
	for f in logo_48.png logo.svg; do [ -f "$M/orig/$f" ] && cp "$M/orig/$f" "$T/$f"; done
	rm -rf "$D" "$M" "$R/etc/uci-defaults/99-brand" "$R/usr/lib/lua/luci/i18n/boostpah.pt-br.lmo"
	sed -i '\|/etc/brand|d; \|99-brand|d' "$R/etc/sysupgrade.conf" "$R/etc/crontabs/root" 2>/dev/null
	echo "OK: painel original de volta. Recarregue com Ctrl+F5."
	exit 0
fi

b64() { ucode -e 'import { stdin, stdout } from "fs"; stdout.write(b64dec(replace(stdin.read("all"), /[ \r\n]+/g, "")));' > "$M/$1"; }

mkdir -p "$M/orig" "$D" "$R/etc/uci-defaults"
# Na primeira vez guarda o script dentro do roteador.
[ "$0" -ef "$M/aplicar.sh" ] || {
	cp "$0" "$M/aplicar.sh"
}
chmod 755 "$M/aplicar.sh"

b64 logo-header.png <<'B64'
iVBORw0KGgoAAAANSUhEUgAAAOgAAABgCAMAAAAglM7/AAADAFBMVEVfXV/l4+Fxj6lQVFpmnMsr
UXGd3+5Zdpm3zNqhpq6vytgjZqgwKypUWWIsLzjM3OU7UG4kNVNZYG6inp0wlNfi6OqVnqmTmqW6
u8VuhqCSqsT17awgJzY1xPq+2NpZbYbFu7c6XoezvcTm6Op/iIh4e42Yf3YmKDI5PUTAvMCZtck7
P0mZZjM9R1N88v1+yfBzmcd1iahCfMMobsV/f4RaSzxAP0gAAAABBA4JFiv1+PoBDCXk6OxweYUY
IzD+/v4sOEkMJ04kKTHa4+pOWWg3Q1QEh/YNEhvP1NqEipTFys96hJALNnHS2+SPmaUEZtBsc3xk
anOkqrIIRpT5+flZY3ADG0ivusa3xNENlvovSWovMzuapLBFSlIGVbABS6cCeeuvtLpPVFsDOogC
Kmkup/cvWY1yue2Nk5tMt/UYNFVriqtMeKpKaI2Kxu0wl+01VHUuaawzZJVxxvJWhLEAW8VTdJex
1+80tfoVpftwlLQ1da8YVpRwptCS1vZLqexqmMgpeckniukUdtMXQ3Mwhc6u5fpUls/U9vyRttUW
ZbZRyPlLiMiqy+WMq8lx1PmJvOVVptKmqayP5vni5ehst9nU1NVrq+Wx9PzX19fHyc1DXYkkPGO0
t7s0ldZS0/iWmJvQ09Smqa97fHzn5ubn6etQWGnKycq1t7e3t7fFyMyts7gWhNv39/fFyMxx4/lx
eYdqa2+RlJohLkOpqalHSlKEiY8AbeTExchWWmKGiItUk7iJiYmztbnDxsrHyc2zu8UxSHCRlJl4
fYSQlJqSlZvn5Oe4ws1Km+dESlbR1NaxtLdoaW5SWGXV2No2PEikp62IiY07Q1NEbKUlToVRWWi7
xc5hboKlqbCkqK+5vMPx29vQ0tWZpK6Fi5J1eHpbZHGwtLqTmqeXwdwYsvry9Pb//9loaW9maXEx
gbk0dJpXV1rR1diTmaNxeoWTk5NZY3KGipKEiI4bYZR+gone4+ePkpaSmKF3gY/Y4+dMaIrm6edo
cXxwdHp3eXxwdHpSZggzAAABAHRSTlMbHeJg6+3r3Vxkovcbpa2srNbSHPVtq94llPIK1/8loymx
jcceGAtqjlFzbAVP/7auW///XhGtAP7+/v/9/v4K/v7/+v7+//79/v7+/vz+//7+/f4u/v/+/v/+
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
3/9n1b+Hpn8DVVpJMqy2Vj8AAAAASUVORK5CYII=
B64
b64 logo-login.png <<'B64'
iVBORw0KGgoAAAANSUhEUgAAAoAAAAEdCAMAAACrAyYRAAADAFBMVEWXnaMaIC2YnKIUGyxVWmKY
nqYQGCqUn6daXmZdYmq42+ReZW0TK1DT2t+cq8UmTWkVHS14i58iL1JkeJypseATLVIdMU9fdY3M
0NTT0OEdYqgpzPtqeIZxiZ42Rl1b3/Vte41ulqlelc9wi6GmydW4yNEwSGCxusUjndu7yM4SaeFH
escoX5mtusTBzeForNQoZqR///81jbE2TU4iPoN0rccA//8AAP85YY1dGRkqVSq8wL6HeIeff3/U
qv//qqr/AACAf4H//wB3qt1/f/8QOIZfXz///6oAAAABBQ4IFiv0+foBDCbl6e4XIzLQ2uUKJk/Y
5O0FiPZveIYsOEoKNXHP1doDGkkMEhuwusUHRZMNlvkkKjIEVbMEZ9B5hJG3xdGPmaYEKWoEOYmE
ipTFytEDeOpPWWmutLtZZHIDSqiZpLCkqrJka3U3Q1KNk5pFSVLR+P1tc3ssqPctSGsuMzuw1+wC
W8YUpfpNuPNQVFqw5vctWI0XM1QytfnN1uPM1eMMdNdvx/DO1uiOx+qP1/PN1uT9/v6x9/2RttDN
1uQ2VHVNaIoCauRMqelx1/fN1eMrmOtsueqR5vksaKxRxvYYRHUyZZMwhtJRhrJxp89TdZFLeKvN
1eOS9v3r7e9ylrEQZLZuianR1tiqy+ZPl8+Mq8kvdrECAwgteczm6OoiLUQXVJPy9fclSowCK4dy
5vsmWadRpdRT1fgyltZqmckjO2pxttbKyueTxNpNick0xfjM4+jn6evKy9QXtPqKu+Xz9fcADEcC
BQ4WhNgDBg8ECBQCHGRVlLM0hbe00twuiuM2c5e42tppqeUHPKTm6ezy9vhjboPl5u8qa8hCTmNF
W4bN09tStNoDBxG5vLzz9vhzpLoDBg9UhJo4ptfz9/hHa6bm6OuCjqG8vNbP09fx9fd3xNsIFC3q
6+/Z4ena4+8KFSxFmuJ58vwXFxdoZ3B4e3vT19uxtrsbYpTO///a4+sQGSl4g5DHys7DyM0CS8Q1
ZHsQNWzFyc0NFyv9VZLPAAABAHRSTlNeXyEkI6Cb2l2iEdago/Hw0p4W5xXRZGNqJO//LCmf+KD0
6F3eZFNl/6P//2+Z/2CTAv8c/5gBAS0EBv8RCAYDAf8BHgJ/CAMA/v7+/v7+/P7+//7+/v7+/v7+
//7//v7+/v7//v7//v7+//7+/v7+///+//7+/v////7//v7/rC/+/xP//k4G//7S/v7///6P//7/
/v/+/v7+//7/bf9Z/v7/DP/+/v4r/tf//lf+///+///+////C/7+/wxoDf//Lf9s/0/T/////v//
B///sW7/Dv///yz/kQnR/7H//7D/kP8M0ZH/ky5yUdT//w0QClDS/wXQE9FPrf//0cxrGSGfNgAA
r5xJREFUeNrt/QdgG9e1NopKsmVZdmynt5OenF7+fu+7r5d73xMGbSB0CCA6ARAdBEgRACmRIiVS
pEmxV9kkJYqSRasXS+62HMuO7bgmjtN7OclJLyd/kvPW2ntPQyFB0bEth8sWCzgzGMx8s/aq39qw
bV3W5c2Sff+6dcP6VViX1wdMm25Y5R6bvqfObFwH4Lq8Pvi7zbgqAG569IVvqDNPbFsH4Lq8Lvi7
PbIq/N2rVRs8oSe2rQNwXV4P+H1vS+KOfbVrv3u/oVZ7p1u/um0dgOvyOsDv3t+4Te+uefMNt92j
VnuKi61f2rYOwHV5HeD35Z5s9mO1bv7F59VqtWHGvzD+1W3rAFyXtcqhe7+s/4KvWCv+PgRrL6q/
kwsz7zy6DsB1WaPc8t0vq4/w5mPZo7Vs/Z17CfzUs/6TxxbfKSzI61dxXa5Nbvzr36jV2j6rY3Cx
Fgd4wy/vIfDT9z4J+Lvp6DoA12VN8ovbAE1H+Mccn5v4mxoc398b1FrE37zvSf/EokZUmesAXJdr
0X4f/B7iad76ZMP2ifetuPWG2yDsZ0DrL2v1+SfarY9vWwfgulyzbPrFb9Rag9rQZ/U1DA6aVzAA
P/K3+9VavQHwajBan/Q52tt9X9q2DsB1uVZ57733GPRBvdpj0vgaGhsdyxuAH/3nprRBT9Sf3WT1
+VzbJ8Y23rAOwHW5Vsf3tt/ogx6PXu22Wn2OK21171jW8/h7Q9rg+ReEnz7EAf7m2hodNym2WL+k
67IK7XdAb7HfbvdoDV8A/DWca6z7Y9UUyHs/svk2gN9hD8JP7dUB/MxX2hrH3vHudQCuy7XZfrd5
7NGo3e4x2I+DM+EaHHSZqy3AH31vz9PptKHpMIGfPcHxPp//SuPXHfxPt60DcF2uBX6b7Xav13sE
8GeE1dTV3nil4Y8bqzge77rUVEgXmg7rEX5a3N4H7sfgGfMfSxC7DsB1qUk+utnuNbrd87fbg/pX
NLzfdaVtwuV/fzX4dRcKha5OAj91VKcB+JkRf2PmUsSuA3BdapCPbPF6IxGj0W23W+y81e9vrm9s
b3a888byTX/7z/+jq7u7G+DXRDMfr+Dq6zM3tLe9ajb/x7Z1AK7LKuXoO97lNYYifdNGrz1mCYD1
19BQt6O9zvzOsk0fveXTnxlG+HUy+Km9ZPX1+QB/HWZzucZcB+C6rAC/v4m4jVnAXwTUn13/Imd2
NLiat1+ZMP/4aMmmr336M12w9HYPd11i8PNA6M+M+HPUNY6afRVCNusAXJdlwPfEl34cB+0X6oXl
1+sJeyxZq9nhqqura//62PtK3In/56ff1TV81/DwcEcHg586wPvMZgCgHzRmi9nHbVsH4LrULE88
8VWVLYTwC0Wmjd/2eKJ6MP/Mftedd95Z93djfEkA8KP/o2N4WAE/yHyY/QBAs7+heXvbGM+9fx2A
61Ib9jY+/lmVSsVFAH69IXQ+ev7FHjO4YT0FZVZfXzc4xvM/k5l+f/2fPj5wCqWjo8DgpzUC/Px+
hr/7x/jKKZN1AK5Lidz4vvc5OY5TcaD9EllcfN1RUH92AyIK7L+6+rr2JR9/s9CEtI+ibwBkVISf
+vYLPr+DABDwt+P+O3ju6DoA12Ul2XTz5kDEpOM4G8Ivm82G+sD4s3vA+wDzz+8A/IEF6HKYeSGe
8v/4T58aOAsyMHC2ZUiEn74PN3YgAh0u147RqvhbB+C6iPL+DZuT7hCgD9RfyutOJAj+onYP4M/g
Oc7w10zwR+PJ+370nz7Vcj/I6MBAS4tg+0HsxexzMGlodg3C+sv9x7Z1AK5Lddm4dUssakwR9NlU
Jrc7m0gkwPoL6wF9do86yvso/lx1DQ1m/sfoAX/0Pw31t7Xd33Y/KMCWli4Rfvasr6GhwdXgaGhw
uJqbB0fHrNwTN6wDcF2qyM8e/ectUW88AejT6XQqVcLtDiWyiWwEIi+esN0DtX/EoQBAAf4cS2az
CTIg7/7PE+d27Nix8+G2s6Nff7UpLcDP0md2oTSggL5sebXVat1Y9c3XAfgXLof+/UDY7g6ZdKbj
JpMJ4ef1guebBed33hME5eexqA0hgj8H6DQXeBa+Vs9tn/jPi+3tdXfW79jZBiJpP1h9HWAkEgC6
cL0enbRa+R9sWwfgulTwdx/94Lc8UWMIVtsEoM/kBPglvZEQETe6HqD99Gp91ofOBFmB4Qcf3zoz
PlIHCGtGAO5o7BK1HzgffohS1zWDIPyar4yOPOZbDn/rAPyLBd8P//qXYTsJM4cAga+EQiYVuB4C
/IwePcLPYtGr7a1m5lC45vw+n9VKksEgzaAB6xsHAH5pBsEjJEvCBNTf9tEiZIJv2rYOwHVRyHv/
9rbvWsLJeCQSCSHiIsYQaL98VISfXU+1n16r9vr8gkfrMvt4DvDnQ3vQhWruWEd3GoWqv2821LUT
7N1Zfyd+G+www8byiPU6AP/i5eiNGzZ/N2iPuo0gL/YBAkNGYwhsv3wsStGYjUDOLeoB9GEr27fF
gArgz4rCm2l0r6FhsbM7XUBBBBrmMUcil8ZXW6ES4R0371sH4LqwYMu/bw6H7dGAkUoExehOcQC/
cAxWY4AjwO/pHgo/vQH7yGGtleOPh+I+RGCD6zJUvjQ1EQDChkc+3Fy/fTtF3nYUKP/DUoT3rUCb
tQ7Avwz53zZs27v5T+DWRgNuKGwm6i8Sd3u9RjD9VKmw3RhBbZiIRD3Q9aE/LODPTPxZB0Zg/FYr
R/BHyqsWBoa7QJpAQAH2jLgo7CS5/wyEDv3md2xbB+C63PjX996+P2iPRb2BwLcp/OLGQDRqTIDy
U4UgDjPd19cH2s/u8c569E1NFH+GPkczC+m55sxWDvFHAFhc6BoY6GrqIhAsNJ0fqdu+Q4a9HTu2
77z/KUBpg/kH29YB+Jctmz+x4e7f6y0eAB8Rt5sA0BuNugn6YPH1eI3G6Uhvdhrg5/UY9B4Bf8UG
iKgQBM4t+oj6A3nSvNgyMNrS0tHV2dkJdfdNlxvaISC9g+AOv2B0+uzZuZOwSvt/sG0dgH/JsmnT
B38JkZRgLIrCAAjFLfaY0WRTSfAz9mWzbo993utpOnwY9Z8BqAz0p5tpRK/Z1b7IE+sPPODiwuho
2842AGBHR2dHZ9eZhrrGnYg/Aryd8H/b6MDw6J3N7e3tjgub1gH4lyu3bPj9PVq11hL02MMxhr+A
OxC1h41OLPZD+IHOA0T2ZXu9nuh81HPYcxgASPF3eK6ungZVEH+8FeE3tvjqwOjOnZB+ayEI7Oh/
ua6xbSdVf5AUOXtq4NTA8PBoI7jA9zf6s4cf3fbzd9/483UAbvvLS7C98C0sCtXrLUEAoJ0qwKQ3
5rG7c4A8DYWfJTo/D/ALeQGH0SZPTw/iDxxbwF+Pi/i0mNZoHEG7z8qPXxxoQ5zB/40toAf7B9vr
Bu/fSbEHqPyrU90kJFgYvuuuUy2L5icdi//5PxeLH1uPA/6FgW/Dg9+lNclarQEQiNVUxAKE3Jo7
hejTIP5SMT30mc9Hevui9ll3D8LPc5g4taj/plzoTRAEDv4K4eeb/v5AIy60iD9YgtsaG+ubP9fW
Rg0/yAiPAvxoPiTdfddAY/uVK4NX6trbR/747vUl+C9H9v11LKwVErNagkAEYCwW9gTDJOKiQVGp
cjGDJ+qdne6DlO/svKfJcwTwh/AzIPzSU3XUnwX89RcBfydmuwYamYMBAvUHjYN17bAcE214duDU
Xd3dLCOSTncPnxpthF3Bd65b4m9YtwH/QuShfd96Xi0XBsBgEDAYwFybhkPlB/AzxbR6+5HovDHq
gY5zjx60H1N/AL+02rBQv4M6tvX1/dkn/TOXukYfRgdjhySNjf3DwwOnPn7q3+6iQnNyAL9To4Pb
oVThJJDH1Dnev+6E/EXIFz902/NadakAAOGLJUnBxxH4Af4SMa3Bc+RI1NuDpp++CdDXSYw/AxF1
4RyqOYrA9g+fPgPVzkJ8hdp7958dphoPWtDvuoshsJtI19Ag6D4I3GC2rt38H+te8F9ArGXD779b
Dj5WHhWOmziEnSAayHoAJj2eniNHZmfn7RD1s1+i8AP8kVXUMLGj7eGHEYLb67cD+u7H2Aop+4PS
Z1hsGdYo/rrvOnUKCqJH4a/nOlpgDzD7sFLLQfC3cds6AN/G8ovf37zp0du+a6gCPm3QnedA81mp
MPh51Ab904C/2Zn5Hr0a6NM8BHwUfrgb6L/7z/4VAeBgC8Dv/tGzp9g6SwCHMlygALxroKWReCGQ
/60f7CdBG4hcYzOSo26O37htHYBvmux+9ENf/DNrvi3hoIWZemXos8Rg3QXNZxUFV+AQwg/UHcBv
9ml1uukwJDOaBM+XArkw+PBfnf34/Q8//Fd/BVE9cG27qaZj4Bumgr8VuruIW0yTcPUT/bQKFXpB
AH8NdS7rxm3rAHzD5ac33vjRTf++edc3LFs27fuzvcsNm/79739jIaIHAuYSBGqDkOOVg4+k0DgO
4Af4azrcc362BxJtTZ2dAv4E7Qd/b3z44x+HNfXjoPX+TXIsKAgBeST9SwlgRiEsI8Kvrr0fkQdF
+6QXc26iRvytA/B1kBtv/sCGDRs2//JP3/3NPfdYsIhEHTS+88/1bi/de+9tUKkcJO1CiEA9QaAA
wWA071RxHC/HHohVgF/n1MJUUzpd6BwaglxaF1V+Yk1999fv//i/nSVBFfZKmtp6WHSF6COg7exC
/LU1sgIEjBa2n0Pc+bEXHf5fPOa3/se2dQC+QfIZVrspiMFr4h7/syi+Dff+6DcezKxBYA+7JQkC
Lax0CtddcDko+gT9R9AHhQSvwOILq+8j5y9fLABxbmcHwK+rFH7q9MfP/hsGVCRtSvCH6MPSF8j9
EnmkqbtrYrCRgQ/g19x+zgy1f1A7jUwc/sURX634WwfgmuVv/wfefLShqBryGE3cZ4/+GWLMj/4e
2OljmNGNMgCCCiRigTcOeiM50lbJE29XAT9r1q42HD7c2XN+8ogh3dTRgdqvgy6lcvypDUJ1vRx/
iL6mJqb7UHqa0hfn6oTqU3A7GuomIFPn480OKFY1+9uXzNYfbFsH4Bsjn+7puIh2l4GgTxv9QtZs
2vi6g++HL3z3u2GoG4AaPqwrQAAKCIQ3DnrjTtB8vImH1l6NiD9h9SXw65l6bmGhp4BLbwupJOjq
GibwS6urShofqwKxEoniA7nU8wjgb97xOYAfsGS1YwtmQ90xbFUC4jYogfaZ55bM3E0b1gH4xsj/
6fJQ/5QYdTOaQAm874nXF3y/eOFP+8PeTCRudAdA+yECEX8gdotea/EacwA+VH3HOZJno+6HgD5r
NmpoIujrHyoUOlpa+hsb21pGOwaI/ksvg780wR+i77AAPwDgpR59esZxpb2dtl9iyG9uEVqVYOE3
Ey245BjjVvEErgNwbfhbHGxpHGLm/4tAxO2vysJzbcvuC9C9BuCLRDJGLCVFABKJ2cH2syczTgo+
IjTTwcnwZ7WGepo6WvpRQOV1APgaCf6AyQoV4HLaj8BPj/Cj+IN8Sc+lSx6PwVB0MPjRkMvcImhd
KxBBW3281bHkd6zKAF4H4FrkA8eOdXQ0Eg1o7+N9Dj+wprxe+Nv37y/cBvUCGWwVymTiUDXqRg2I
JmAYwBdGIheVjSU4EH8MflaOtQ4R+HUNAegG+/tbOoZaSNRkZyMUrgCX1UDt+DtMLT8AH4ih6QTW
STeTtRdDLnMj6PdoGP5coP9W5YCtA/Da5f/2gcsTQ8MtLaABo1nkAvU5fNzG1yXMd/Pf36YPJ0nL
LhOKQKwnDVrCRkhxiOCj8OMl4494HgC/yKXOMxPbB0H6AYW0hoCk1EZHoWi5exn4UetPz/B32HPp
UmfnYYI/tcdM8NeM+TaMuBx7hiz7WLHK80UgzlLlNq0D8I1Rf+8B/TfcMdDxiLrP1+AAKuQl/qaj
r4fRB6EV4CyIR+LxiFwybqiqihmxi1KGProC87zS93iMn77U0chKlQcbxUIqLOUD9BWW8z0Y/gT9
B7CzE/Ad9jSpe3wNjHmDRpyfegYrvDgCeb645DBrvrq6APw6AK9Z7jjWPlSAiNhk5yOuOQzAuvgv
rTnK/Oj3YKx9MGmkrZMAQAJC0ISZZNgeyyRsCuyJ6o/gT0SflTPNdg6d2y42CYnoawTwyaLM1cQg
KEA5/nBCYdTnQs/DReoNoOBgYpxUGFqtrT6redwxxmsev2F1n3gdgNesAEcWOg2FS31+F5Rq1sHN
mFuz+/vFF75MIomBQIC0TgIAM3GgKzAGwmGPMWWjms8G32XoQ8S1tso9D00i2tVxjmm/HfKl99Rd
MiaN6qKVFmDUewL8DNCm7iKur4vh79yYitT3c62t1t7xMTOnWnUA/u0PwH33/vPGP8NhP3Z6oSnd
WTR/vnmwpb6+Gagq3nfD2o746DeweA9Gi2P7Lu3dBe1nTEK4z53XIfhQOPwnwk/MtCniLl39Qn/u
jkZSs3w/FLScuosVUdEyPhqDSVcFIGRXlPovaEj3+erk+HN9vRXxByfSylvHx8darwF/b3cA7nv0
e1/23nTD63/gvyle7mqa9p0klN3bt9c1rBF/H3oQ4acNogIMR7F9DSAYAIJIeyCPXUQq2kWpUq69
UtDFRxkLrE+O9xQ6KPpgwQXbD8D3cagqEKqpILGBbOJQVsAoXarjTy/qPur+Gk74kXuIAhDDLwx/
GquZ5/t6zfy14O/tDUBAn1of/zOUBdzwsfHF/uccMDKybnvbX0Hx3HbX/7EW/P3whS/jbddaoLwK
eKmi3mTAG4WpbMm8kyy7DH2l5h/FHyErwHEckIUA+A00SkYfLrpCxTwpphoYHX2VoQ/SIJUBWBF/
lrTngqO9Xgj/QcHp4jnS1w4OMASgi9nWa8Pf2xmA96JOceu++u7X/9DZmZGRRYf1SYfr2OBTi08t
Xv7wP9W+89GjpcoPLD8tVlXpPfAdetjCMJHSHmWaTwAfASIK/YUE/YjbQcEHxKU+gN9wRyNtU3v4
/rMDUgXpv506O3r//Tv/rmXgFCmpor2XlQAowI/iDgse7MT96PG5aOa3jqzA/qcmOXoevJnL9mXB
8fnsNRVgvF0BePe9X4arGTa9rokJAUHvPOGYWBjxO04XP/yxd9wA8pHaZ1/dtPFoieNxjxYTyVjL
YAcMYoVfMBbKqZYXIejHk/S/H0MiM1Bl1dUyiNXJjaPYLUSLSP/t7P1ttMS+rUOo51OUoCq7SCj+
BPiRkhvE3xGfi9S+MAA6JjD8ggtwq5nr64PlV/fZa7uYb0sA7n3hy+RqxrlW7vHX3wDcauybmSz+
8R3vuOmJ1Q6/+mwu9rwsTPbaLwB9eouB1tIAGbhaG/bGczbVSvCj6o9nXGnokIJL1D0M8NuxfRDW
XejTQKdjeOB+wN7D4BAPApfLcBetgSmpgS7zfrGTU8QfAtCgnvXV0Sa5OpoBWfiDigCQM7dy071k
sMPRdQAKXu836OUMOzXZP0Nd3sb/eNfHbnr86Cqv976fbfwq3K8AhFm+8ahw7Q/Ac0IrSuG2AxK1
sYxTpVoZfSL+0PhD/lLXQiHdPdCCpl/bKdR5Z09Bt9DZNtba1jjU1TUANVhYhMWKoAn9RrqkhY4u
vnoZ+oj+M6Sn/ccghzxIEehqcJ27g7lEoPqms3g2qmu90G8zAH7xhW8ITREhFVfkb/ozOCCrf9R/
/rd/eys4Ek6EH1Rt3cs8JFR+rKQZC0rDGZ2qFhEqDnge3Q5QgK4zBXW6C32PxtHhu06N3j8Kg7MQ
fDvRHGzsaML60yGCP7EIX1+iAAXlR+Fnt8vwpzV8AdgAO1raBneQTnXXXOMYw18rx/fx4Adzn73p
/7sOwG37RPThnGSNdWmMu+HNP6sbN/3tljgoNi5DCga16i/vQzX9PWANIsWkpK9DrfWmpFhLrfoP
HV//3KvAk9tB4DcA6INKg7OjjZSkD9rKsQYGCgCHJAAeLgWgljSwU/hZFPAjANTqTzRsHx3oGG1B
96a+3dX+qpmeCuSfTRGoRIC1+NoN7bcLAH/6kgx9aj2oP+t4UfPm4+/mzWEvqRwIBdndVn95280P
3mMJUvVCMKjWB5y1gE/UfjT2gvhzfR3g17KdUFOdbWmEOoM22iiJ6OssdEEtlgA/AGCnAECyAmvZ
uitYftBnooQf1vyrPRdc24EGoQUAiGtw3cSrrRL+shp8IlRrSAG9PQD40Ae/KzdnYqD+rJPPaL70
pp7Uphtv3uwNEzIqAX6IwLA7CZV8tKQeMWjRBuNcbfATV1+q/oCCdGIA4i4Yc4aJWSiNIqXGQmeT
En0gBH8iALUi+socD7u9R8Cf3dy8fSdWEba0IBFR3eDXeYY/jkskCMvbZ9eSgnw7APCLtym7EuMQ
nLI+NcN96U3tlPsEtO0moXgA/ovL4JeMAvzCoo4Jaj0R1ergx5hKQQPOdHU1Emoq0E47GwWXY3t7
+08AfVh5L0ceFQX+DKLhJ196ScEr63mCIQ11JKOHdaxtO7ZfabnKCSkZVcJE8bemC3XdA3DTP39D
2ZZtN6ngDi1OWn/8pp3Tz2++NRCze5AHEuCXsYjwi2WiUGkVpvX08D2oj6VUNUpJubPVN3OpY5CA
A/Qe43JBs68ddF9Tp6T2Ojrl8CMAlPCn1wuOhxx9IHY6pGveV1cvkGI1AtjPXkVuI5KAU4US5Ke1
4e86B+CmDwIlj7Ir2w3FQXzx3GW+WmP0v7/wZ9Z9WzcHgAcyQJ0KOfyiAL8gAR/2dMSgrjmZqx19
suUXqz9nOocGZdUu6HWA7ju20FloIi2/NOIiQY/B77BoACr8Do8SflQBWtQweKteoH3e+fDOwYGv
aTRCStr4uuDvOgbgvkc3/x76EeUNuVBJlwDvw/rMmQXeWs0B+aX6+df+bCf10XdtScbs4UCKLqpy
+HkzMb3FjnoPetpiUFYfrDHsQpZecfmlNafTnR0y+NHal/YJqA+jDUSdJVqP0b9Q/5fir9z0C0cl
/IGCBuM0JOEPYzptA72EWxDhxxudrwv+rlMAbrr7tud/Y9CTCIZcARqxPcZaPDNlrhoBfBcQBPxm
85/lrG7ausUbhloWRB+p3YvLtZ9Xj44vJnqhrS1sCYdWFXaR1l+rhp/uGC0ZylFfd+z8Yew8P8yq
6OEHBexk8NMbSlyPktU3Gu3B9VcP4T/EnwDA7W0Dd1D9B2djCnGvD/6uRwDe+IvvAvE7DaIp8Gcx
4Q16bGzhornqgMZPH/mKGvb44Ot/Vhu2GEH50ZgLAZYMfslMjMZd4D6D+vNYoonaPA85sxppOILu
n8mOlu3iPCKKvpcXDgPZC4KrqZLoZWIwyPCniDoL8DtyBNdfQzALc1frhbrCHTtaLkLVNXV/NVm6
/L4O+LvuAHjjvx+wGOC5DQIrhZIQQx2g65O57VUoDaqy+7s/OXSeYPa2W17XaN8HoHbPG4tiwJlV
rMgCL7D4Gix2eq+J6Rdw1gA/yeyTicZ0taN/eztBHyMmaK77x0cMWEVP0aUvF0NFKU26CQg8gvov
qLVj81G9WNi6Y/Qi8H1Q94OLrAZ/N9+79aa3DQC/+EHIWhFVEgxSUh6pjSGlQePI6htC/FWLzH/6
uf4FSgP65b//6OuUmrt5q9EN1Xv2AGnYoMCStJ8habQbDKiu4V6j32uP12T6lak+XIb5qx1fb78T
tR+kxLA5t9l1+RG9Wmu4BikHINqnjG9Ba8fi+3oJgANTsPZT/JmmdbXiDwYj/klr33r07QHAWx78
MtxJFr4NKuGnjuoIIRRvneox+7hqkdEbPzPUv9DElMXtH3gdjNEPvGcLFI/GguEIJ9p0tryo/SzJ
gJ0QNZNpCR6LIZZQrSrmJ7geCD/TbEcjTimHUAtpDHed/scjemhgoypuJRQSBi0p9izzgBXJD/J0
A/7m7ryzjq3zQAJ46qqVxF+AXj8RYae4PAHOhg0f/OU9eIOMK2x3veQ6/vV5QJ9YoBtUrr6WECUC
5a2TPWaHtVoE+m+OPLLQf66Tdtx4Dh/Z8qG1nNJrGzZvSWKfuN1uzMk8CgX8gjTdhWmuoMETcNYc
9VMoQJ7C7wyovXqcHkN03wyS/FnYCsuQpdXK8hvSCzL6Nq08AG2xCBdUnv21YPiZAJ2pwM91TXMM
f1zfivjbCNflT/ew90s6V8gTb7hOwn2E1zgoiEWJP6g8QPUHGPxalHdUc4D33TjbCRQV5zrV7PIb
7Js/co1n9PNNm7f8Eme/QJ94LG+TmXSS7WcJuINCqh/cdW04b1tlzFmMvHAIPxgLU18vDC8amdIL
9l4p0pSirkRdXpICUYpe7fY1MwASH2ewq6hh6y/Xl1gGfzds/PTmX8KMdXlSYCWisLc+AG/ccBve
QRF7pIDJIMOfFtQfwR9nnfkKUORUc4B/1nfkOZCfDNG2fwPWINlvvibSjAd/ibNfIJoSDAZy8rJ5
SfsF3e6gWGuiBTTWGnMuBSDCr3V26Fw7ar962pPxqcOStyFbYNVqraTmlu27FKuvLE0l8IPQap8f
8FcnKMD6/q7ex6wYgOE0uj5BhX+1BFe/3bjhR1vk2MNLEILTP3p9e8E3bvg9XFui/CxBkY1RL7+8
4eOQ+qARsmdmOb61agnWpy+R1FT/VJrSwafxdvX89SorZl7692+BF474i1ksRPlV0n7hjNtC4UAs
L0/Itir4KXjtuexXhgbb28HwaycM9DNHDPA8eiwy/K0EuGqdv/pS7QdUg/qsH3WssAK3txSyVoY/
rpclglUKI2fj+zds8ei1auVJBCM2Tsc9cT2HYTZtOAB30cC4kKWoglYZe0YmAMIIWpyFPD33RJXR
ZO8uTk5OPTLU3w/pgs6pmSLIzOTMdN/frMYS/cX3YPwaMZg8FqrUJGSJ8IO4C9h+4hqojaZWhz75
XAWA35mWc2wWOVBBOkD5IWya9Ja14E9bgj/io5PKMGh+A/TVCSqwfegST/AH7geXFfBnu1EwRf5m
62Zo37NYiO9sEQ0jrSUO5aq6GgrSN7yF0WdgxI+lRrW88uCC1ezjKQl8dhKt9Woq//3vKfodPn5p
ZKS4NNfe7jqNrQ1+/x2198xt+vfvafF5wHtl0SstPwi8iPALRJIW0SVQGwCmUi9bjXkPCX69UxB1
xoUQdFFzwzeP6A1I0iLGlsWLUgPq0k09BgX+JPTRJxz+V98O3C93UiGQ7+gR8KfhTAL+nMFHcdHd
+gkIP8Vo+DCGuTti1mgNMa8dvC0d0GVez3NCtloUI6cqW9VuHkipGACz81AFWF3l3zF0DKg7Z8x+
F5hSSG3ici2Z3/H+G2s7m5/tu+17uKbi5CtYbYJGpfKTCq4sgVBSb2AaG0w/yPdylE1j1QC0arg/
nGnZwTyBuobTs00GCpqn/0VYEmrDn8Fw+LnzP/k7cL9E/EmNv0GLRVhjtJR7o66O4a+9vesImqB4
TqDQJF3v3vqJDJIVeglfHODvdkidwMUJGlP5SMRr8HKcqZWvmo66PpbgjYmIcd6uN1S/rpas2eUg
AIRVuHUS+cmqlgC+f+Tc4mJxIWteamjAKEZdu8v8jhrNv5d+8S2L4D3ifSpVflLON5iJRDHgQomb
1Z68zaZzEgYD26rdDw03/iqj2NjeXtfwzR4DZoA8NAYg2iTM/a0KvaZHnrt8DGzH7VBOVVDiT69/
+mmFbaNVE+4NEX93tnfNWpH2DefL6QT8caYXjX2Rvj5GFwdshUESzwlE4KF0JvFUcPlt5XU/uM5T
cY9rsOvmQijiBdeswsX1mpdwKA9sg+VJkzrQf9Xx9+FjExNPnRnjgcMPjZs6xx9/UFMd740/fOEb
TAerJXdWrtOcIvzC8UyM2IdoUVm0sZSNc1IhGFyN76HR6J652H+F1gK0N58+36Q20NXyX/SSxmJ1
VZXwB5bC7e/5JtgZ8Gl37ICpMw+3FZT2X1nCTq39gl8Gv/o7J4anEX9kuKuOrb+cKREKUdrCuBHJ
CuHDJuOEwAH+liRvkAK66tZWne2J6xyAP72J48FQMwPdk8aZymdiQYvcyYJaDdKiisSQPutkK/jC
VUk4fnvH3NzEuTNmq3/uys4ddQ5g0a4Jfbt/9BuBgJwO/ovlOUbPwgCYSwp3PxyJxOxsfEJQD+EZ
my7nlAPQVqPuwzWvdfJi4xVaCtWOEWcMBDxNrDW93CWriD9D8PYXv3DC52hw1bFqFsTfaLe6VAEq
s8Vq/QkHgx8BYN3E8PhjdP3VYHCBUDPoTAmQXiDs8kJe0R6IpIS4jA2sYHIihhzRf7VSxb6lwzA/
UFld7ciDY7bSQqBcKp/04Oe0h4oTpEUQ55IBAK8mNMs4IO++o3emp3PavHTsJxPjY/yPb3qiBut4
06Mv3KNVy2MLnvhxyUMgwT+nVyy3isS9MTJAAZekcIizOUX4AQDpLsvDTyN5HmdIXxsx/Vwzh7VQ
+4OmGg2D6uUALIGfweMNfeECjOtocDWTrAmWM+Ms8786my71gJXwA9X+3xsQfu2IPvi/7sxwL7of
6H8ADxKcPKAPJBFxQ8lZ2OPOywKb+HQZmV2Uw3YlnalWquK3dhzwCY5znLuC68ISLrMc6caHYjSL
J9rZj7enGQAICDzTC/qPr6ryP1acfXo2az4xZtZ99qtPPFFT7uW2e5ThXL03i8XIVhF/8DiI8EuG
4t4o4W+GtDDWOXNOhayk/2Sur4rrvdgySD0PcDzO69V6jxSCV2o/uf4L2r2h7AXe50f0gVAAkkKW
tvsfHk2rqwKQejGEepesvNT9Heq6gOqPpN9gHcZvppAxCjo+kE+VZBQ1Ks4WYw8p/An0vemdR98e
5Vgb4dMvAv9j3fYJl8MHNGAQ6bPyWYPa09W/gyIQIPj1cYxDV1tV930i22cEBsebbvpSbXwGmzbv
hzmSwJihldDXByEbYmwKOFHlooIv5IYbg9hLJgMxSzjulK29AgBttdp+XOT7LduJ6mp3Eccj6CnB
n0Wht4jas7tDWR45Oui0LILA5jpatLW9EUiJOsqyIAbhEKw/02521bcT/NEir67v8yz8TJjgTNkX
je6kN5LKVc5b68KsHxHVoU53vGb8veVTcU/AzRmb+Bzw751bHEMEIAVjHwa1WkgLDjRKN5xbxEax
qj7XB0Khd9x0U42EBlBA9F1Y7Cwk3UIBqO0B9AHO/T6eTT1F+MWEdTkDay/iLxkIxILRhK1E+dUA
P0n76aYvDV1BRQQxvxPzTVBFaFfAT18CPoM9ZkxcgBo05OdwENJm/AljTKgAwX3eMXr/wzuHytNw
itCqWj1/kizYLPsB+LtoJeuvhvA/g+Fncla3ICDhwfAXUBH9p3vnE2+fgtSjX4UuD/PcYJ2juAQc
nASBIbj03QO0AfvO5r97ymr1+ap7Ff9t429rfK+bN2yh/WAWKeGinz/hbyDw8/FMAUqLrzYWh/Y3
HJ+VdHvtYWB24UqVX85Za85Nxbu/33KF1ho4vgmjpO1R2rzukfQfWzIRe8BiZDoOnxyY2Rj0RA3o
IAC8s77uyujZtjL8VQjsG/0MezT7O1H4Ckfwh944a4OrJjbAn9NOk9AZJDBEf+uGt1VFNBl76zhz
zizWJplwjgUDYPuORmySXTMJx89u3vw7OobjdkQgrk2QxoiOA/MPuto+gj869FnQfsEAaXND/ZeM
AaUaOB6lkstxtcFPo2r9WmfLFSh2mXP5T8xDwgMfhbBd4E8Q1l+SHbJ7X2TYY4jzK4QBsLn53Nn7
oV1zqKwYRiurnsFX+hztUoH/9vaF9LwQftGsGD0CBegMks5ECL8Q/OlUX/3p2wqARz9LrIxnFsW2
bM6ibkoPEybG+h1tOCGPe8ehtbWRb/4dYWV2z2NkPwhRNAjLeowweJmw0ZoJ/qx05jiDX9jt9mCV
DnSTxTwYdeGcuTL86WqEnybxFYQf+PUN/uIRfRALvaJHhIFwLLKNoAl6jYnjcA3MZkLKVgl/frIE
N7vaR3HueSn+BCoYCX/BbIMMftuvdKb7rD6OlV+tDD/OCdQiOC0R1D8yuELq5+fb3l49ITfbVCQW
z6M9gk6IZou6OEmZkK+cnQP8WdfCwrYJauqNRiCjfxEhGIgCV0Y4aACv1+xooMMwKPxIT0TKLtQb
JEk9FyDQAo6Hrlz5VVt9NSS0ofQ8ei92DtaTDOGJ93gs9tl5r9SeSwCIBqklGoDhSJyg+BxyKVGA
IHVtfwXW347tQ5XqAYUyCZJON7uEwnssfh4spMef5DUK/HG6ZdRfwqK14NMqBEi5x2/c9zYD4L6N
X6J0nPiBgZHYrHGrs9YFCPJvbx89B5ecv+mn16r6PrLhE2QMB4T2jcZQCGhbLFC6bIhFiGkFx0YG
IAY/jSpPje2gMR7TMqohaPowVXA8cPW1VVV9soQvqNW+ix3nsNKqwdF3RO/xumdpfvUIpSjwoMsR
DsA8TI7S8QpWHpMG4TzxVP1mqhId50Yf3gm0qPWPrFSiMO+v2y7rvfxJd/qb8EAr8GerXknLcXkg
tgZjxW4j1iB8opvell1xj7NwE5Q+m2Ee4CsGnpvAUMP2RlizfNfIArjp0+8CxQeR/SwCMJRIBbDh
zmKAib8w+tZP7irhnifeh0ZDq03B8ciERW0SBOVXFnWpov40FRrdoMn30tAEFtk7Tsx7PFG3cd7L
EvyIPow7J2EAsQA+svLSKAsTNjHQzAAIcvKkY2L0fjKX5krnSvgz+tsF9O3csXN7S7p7BPDHkfgf
g50uqavugeRhCaD4U1H8/WDb27Mt83GWLgB/Y463mjwabgTvwg5YtszXgL99276zYTNovIQpkU1k
X8EfQl6w58D6C6RAyxLqRzMDH6o/DSt4sSQzSTEjqIdGuEprbyXnQ1MBfpBy+9r3h6DUuc4Flp8n
Og826OwsDWhHPZD5gFGFxwn2GA8+czCaWbFePW2Mo/lI/Cv+O7l0BnwPQpJ/pWmliUh9n6fqD7eG
BbsjXRg5SXKfWP/Hko1RU1X9Z4toPViKGrYxviyO2/Z27Qt+nOQLkJdsboznjRoO003Ean/f6g92
y+Z3RV7BvBIVk9OUCUO21WABV5YTp7/QAXzE9tMR+AG5kDGsFTIknjhXGX3l6q9yjy94Hh39WJnT
4Jixw3A49/z8vPuTUOYU9YAh4I4wxQdDoH1mwe5zoX8rEGaQXB1y5hIzFZ+ZsaXFc2337yT5tx3t
K+FPf8JFV1+EX1vbzmF1Z8NJvw8VoOh+JKJV40g6Lg74A8ec4o9kyDe+fRvTCQLBAvctuXi+V8OZ
XQ04t8L1vqOrO86N7yXo4xn8UgmnM+WFZCtEPqBjVyPyr1h59p1jRUZBdxwrTZn9DoymVeGnsP4q
go/Wmg6dw3n3jhFQflDZNI8DgWdB83k87pCJsbAJuo9SQdP4MiTYGlsoGSACEDwOh2tk8fLCmTNn
vj907srDlChrZfxFiflHp8g9fH/b1wvpKYSylUxdZ2ef8lTuZbHp+ASX0WMLMQk/E4uR++zGtzMz
whOADoj5+811kJODxRg8veb6uj8eXR1f7rveE8qajgvKL2XS5YweyLYaLMkEabvWyFrBqedBos6W
JFh+pGgYI9RByLdxzhrUXzX0aXTTF89MYMS5eN5unzUS9IHmC3pi8VfQnyxBH117aa/adsTfKFKh
Am/4YGNLR8f3v3/x4ie/9swfsqArr7TtqBF/8wx/oPqAXvX+/jTgDwxqVIAi/iKWXMXUB15ALmMg
+IuzF6+NqeN6YkY4+llYkBwufx2UaIEy9Lsamusdq3jmPrrhXZGQCS8eWX3B9TA5QzFEVZAwNNPY
g7ImXmWCsJ/BG8oH7NhZjnWmFij0I3WmVeDHVWmvFHssocly/tIZCBRDuu2Sxzs9PQ9hFySOSYLi
U5HZp3QCgxx9BH51FH5t93eQeVtdXZcufeVrf8i2smwFhAe/vpOtznUr4e+bfrKQNxJuVZhjk06f
ceHQWbAARfy5tbmK8IOzM6mMeijD16rzolL87NueG+bojwGAzVDn5iAAdMDU0HfUuOu7P7D1dy8C
+nImBj/wO5wJN4lheUKcorRD7AqHFSiIhX6peBTDzcCrG9QGId9mIxV+ukoQlELPlVQfbV6BoPOC
C0auwdKL6PP2wKoLk1h1+MZW0f6UGX6C39uOiy+MOz813OXZ4o70mniNTNHCsZfadrKA3kr4Q+Zx
AlVA3/2jMPU4nV5opvluEX82r74i/tBINtkCFoiTGyT8cZ/9SyAn+rG5obmuod21hNk5qJ98R40V
Bp8wRhImUQB+CVMuT/yJoDdBh2CVVkeBIQ59bhZjKuTGDnQvdgGLyk+Q6qsvV4Y/alBqeqc6zmH4
5OWpI8ZpMPk8Yab4aJTdylsl+DkcNKrscs21X4F1d6Cj4+LU1b5ekzxBy94Hdh1pEzpI5lbAn+dC
Qz3zfgF/wHOuLkxgFgbwx/EMf7nYv1RefwGBJs5rgdJHg1bEn+rHfxHsWDfwWAddV/eUhoMKkPZa
8PeRDRuMgLfjMviB25v3Yo8RbezlKpaLOt0GQzRkiri92PoQSALBGnLZQ65dVwWAOVnmrZLu4wm7
1eggVPC45ianpo547FFjQodIFfweQfmxgDNAb6594lx/S8fQq2fIYstyFEJUR6qmAfQutgm95K4m
MeVREX9egXkSDMD77x+GHunCxJ3NSvyFwnZT5dgzVB9wMQ/U3xoMsi2O/mXQs93wR8gY1NVdhRmh
jrkP37AyedDvjLDw6hTo0yWMGFQBw08nzZ8sucypGLS+JUJGzBDDP3c0iNX4OiwtlUNQqf5sqspT
LSm2QCfe8ZWOBTj/4mRP09PRT0KMT8MWXTn86Pwth+vDExP9/RfPfPLq9B8SrTquNJytESOLzGV/
6mGhpAXxtxw3x3sw+kzppQF/p6BYtekYnBakvGX4OxLNV2GtcTo5qMb3evV6CX+f/di+6xSA39mw
4dMbmLzrPb/73e9uXd6t+O0/tcPU+AUola5zvX8l3Qex5oRT55TgZ4Lf4nbS3ZHi6HICcOJ0Svw5
gVk3HAH4gWSMmUwyHHZT5Scf1lsCQLn6U5UCEDMpfKSnYwJU32SP58i0CbvNZBYflScBeo6Rp56C
iMrCU5PP9LbyFYqhSj1rAl0r/193MjaDutNNilbWyuYfWX8Rf2ehWaQDAlrUARGsSqPXG6mafuPC
UcCfwSIZHJ89uu16Jah8V4+hSSpPa2rqedd7V9jjn+BqTfDc0rHlRqTesulvNxvzJhEiFH46XT5G
0BdyCqsk0WeKWCvYhvpAiio/GFoOBX9JWKhtOiWoSgBI1J+twuLLLD8uMds5NHFsYeor8yETb6XJ
DZ+P5fp8pKqvOILIu3r1a3+4g9dxyySSS/CHGnSscUdzHcOfHjuBJcKiEvzZ/7tLzH4gAO9Kq4cw
HOmX4c8GJm+8egGCPQYmiTYozNBWaX78xHXLkPpPkz1pMryx0NRV8FxdmKnBrPtwXf0xM7/4qapK
/8Z9f/u7OMJNgT9AX1JPcrkcHcQrIklaO1W5APRTxkPY8goAjBu9dm8EF+rl4eckmTckQKgwThqV
33RP5xnIecwUYZXzCWlbmlpb+tXi4sTCwtTUJyene1t13Iqtm+XqD/DXtr2ZNnM0n5YRVlZAoFh8
QAZaowIsLJBwOMGfkH1zR43VS1Dt0aQ7IMOf6sdHt12nAHzgXQv9QwU2QbQw5VocqyWv+9t/mms0
mz9VjeF0E7q8sNSKzqqToM+EdEHqmMRPytACG4gDyUH5WQIRbDAKoP7zhqHI2aZYeiuuwNT6q4A+
avoBtdrQMQijgJYBt4JW7EFcZWQRYTc0dfVr088kdDpbbaxFmhLlylP9t51UJ7TXN48Y1KX0gIrk
b0O9lH1DAA4XjjVjbxdpd2D2r91ody+Hv4A7aQjaXof1900H4EcXWhrPGHB2baHQdbnBwX+1tv3+
82Vz7/+nMvre9a4Q1X2CmKCdgUsQpshwvCSvaZP7H05UfhnQeUDkDKQTEBo25gBUFeDHlbjBXGXt
h6ERQqv7Ewg6Izzq5uY+vAj9yWfODA1BOOVrfXe8U7dyyeeyth94LLx1qZGyBtaB/lPgr7RtkyZ/
xcEfkP89Nfwy4g8cYKuAv1B0RfwB479NHJi0Jvy9uQD8wNBo286/K6SbjszOz0D9E7+xxrq+l26P
VDrxj2z9HYQ1dKwVnOg+SExwJkQf0LSUZ9VZ9A/NNzAOg15oK9JbyCgF6PfPV0GfPAyjo85HJfBR
6f3KwOi5c/0QSIGhlUOdl6auTk//AVfaFVotVibMF91mbryxnVZn1TdQ/aevogCPONp3SHM/sABh
oGOO6D/EHye4H332QHX7zxMNfDug99jEEOTa8PcmAnDfvo9+qh/mm23vmjT7IcXbAPirfecNL1VC
X8jJiYYZmn1OqFfJEPRV54ckDeag/DxROw6Nxr5vUhWDyV6dEoA6ZgoqAIgt6lXwx/d9BRB3dfLq
5Nemod6QvwbYVabslak/nnumrY7ir73hmwa1gjdV6QfPO6TZNqQCoe3UmQbIyID9xwv4syW9fZ5k
1dNw2r2Bb7stXskhXiP+3kwA9iz046i9xoHLWOXhcrxv4zUf6yhU1YPdJ9lmxwn6dCZjmKBveYK+
FExRCMcslLscKAKSIScp89OVuB7k0CX40wH4qqo/vhX83cdoxBgxJDqxa4WfiD9YfxcbGf7qGvrU
Eu2GjJic4W+mQTbaC+DX2HJqAvDXgP4HG8Ggcka9xmXwl4N67YBbn5ROq2b83fCWA+AHLvfvgJai
xjkYAQ8R/6X3XeujdMOmT8ShWV8ODGL3mQKWGtCXC9gt9piHKD/kU0umOMy2OXW6suVXVyagYaui
r7z+igaPr039aaooQOvVQTn+SoeDSAA0FOuU6m/naMdIAy1m5QX8meze6WXW35THCwA0ZMRwp0pV
k9LYtGnrVt2GtxgAfzs91FIPPYgOSMujg/jHa+ur/PmGrVDhQtuxRKdXsvtWQB+4vdBfG7Mw2l+S
6uUkB5ojKlBXDYBE/dUshObiWvBXuaaB6j/+4kSzgL8ZOf70JTZgYbGdoE7EX+NAh0PAn4ZZBnmP
e7n1N+WBtGRAG5fwt5L+uwH6/P/+G98wqIO3btv3FgPge5ouupDACf23OeDqe/c1HOOjW7fGweyT
AYTysJgIP3hwJV5wU9ICnWZQhAedZ1BpGs6Xpno54V9F9afjVMsBTlcJg9eAQK4a/niftfXiBKnS
mqurc8yrDfpKACT4a+oHd08ujQMXScupn+CP6r+Mx2gMequeSN6OSXERf7bl8Hf0xvdu2Lp5f5Cy
luvjX33L2YDv6px0uNonjs1BvYeZf8c7rgV+N9+BXoZ0x50mSfetiD5d3G6JQUABxrtBVzlkep2q
SiCrYPeJr9qWQ5+u2p/Wqv5k+DNdmkAONsSff7YC/gTu1PTU14cHFAAE98NPe07NnNBw6AWA6avj
L+SB6LxXK0uQVMTf0Q0bbt1yT1DGK2px6x5/yzkhHzgyPrI4MsZzPwbWlhtWv/revPcDt+qOs0Qa
Qx9oJKgvJXZfMrVCWDfltUMDGiWZjXmiIUSfk2k/AW2cDIC65UTho+hWWopr5oteXv0B/rId4ETQ
9dd/u9pQYT4ci768fA4qCOUqcHR4ooFoP7NZ5B2PRo3zlurrb9xj9Bq9arn+U+bfjm7ccPfmX95T
wiUKlMXOrx59y3nBt3qivYl33PR4bWxV5exVW9wJASwEgKRKJRUPU/QlVrjDuQwUHyP6AILAN2bE
ldepAJQizpfLkVIrJk5dhWqsnCz0yH5yOivDVEFvuTr8Wa2yqi2zNTvULth/DrsMfxZpBUYI9Cy2
Dw4MDw8PQJ86xv7g60DXiIN10gkWgTMGTVH6ZNVIVcQTDxgV+s95g2w20tYtQOlUXvYQDR032R5/
64Vhjn5sK4Dv2vb9yMHbAxkTJ91UHVFdKeLyAvpMK9xbiDh7vBkjRBOgzgCqXHJsvqXoT9hKwyyi
UJzL8IVOsPLP8t9VKuHQEoZATzNY1cCcX0n5ieFna6Szjiy/UBvk8KgrDshE7TfSPth4drjQXRhA
nqyHQe4fHnIR/QetNZJ9B5wQhmRlA0ED+LND377XILl0uVhw09GNG2/esOF3v9RKc2klzQeljq+Y
IBzx46Nvo3rA1zb96PZo3EQ0nqCq8M7kCfq04UBupXuaQszFodAlHnHH7GSweQpigNEklShw/KWA
W1dSWzmLTKAi2p0R1R7UMGSQthTJOfBfABCTsZRKEOhE8fiBpDuCbQCpkEklW42XQWEV/FEAcpHO
OUJoDxHUYlMJ/gwCf5u92HClsXF0YLiQTg8PjLa1Pdz28NnuBcYrK+EvYIcFQVsZf3CGtjjiL6oX
8cfl4oHAlrBAliSLd0ONbzKTz+k4VgB809G3TUHqu7+4BeiwTcqCZMh0xKMG2rK74iBAk9GOSy+p
MYUmD2jrNaWcpqBWMQdCnTQ6ZaumKqOWWKTgSyZuEnmfOZUJX6RA0yI5D6cKqPXyyW1sJCCbb4f0
uklgYYDz1q20Gpcak1bFAgz4g6rqubrmubmGor6C/UdIQ2ag8qWxbZQCsHv47Cj0Hw0Q/JHlV4Sb
F/AX1QYqzTC24QkS/HlJgxwYOoEwEgUb9PLxDgR74WQmxz6OM2Ak1Zc3vV0qon/2wx99Bvjw5DYV
JrZy8TDp2A2kVjSqdPFY2IsrL9RYRT043xIUnQ0Q4zYE5XPotFF3ipN5v061Xj5y0pKPUzMPAYjE
UFo2FEQdT6HOStBcLNuc3SRkzWezKME9jKZIqZjcLVkJfjyvxB+sv3PNCMC5OUeftmL8BeruHa76
7YONbS0IQHCFhwfOjrYNQPELmW0h4Y+LxYzumDpQ2fqDhyoeRvx5TCbAHj5G2B3oCdIJI4RFOxhF
q0j6FLqkJQ6rr4776tukJH/3X//JK9p9OtKVBdBIue3qSiUula5j3BuM4VwLKDAFIkkyZoY+76lM
UFq4CGiC+bxNBKAtlyspLs5kRI8D4AYA1NLdtKYQAFCXQ7Unbi/OpJRBXK+Ohdw6kzLPrMSghhOt
C1pTIwMgZei8COvvHCBwzv8etdpgKKccV3uKDmR9aYSqewbAAizCw53guGDuzSyUPmP2wz1vV1f2
PyDPqIrEoDTcbYfLTce6ImccmYOCjF0xd7zU7rHFtfacCeKztqM/fTsA8KF7fw/LK8cJPi9QGvC6
UCCKMU7oGlo5rmbLe4NhtvQmw3a3nN3dBpW9Ats8E0subhO9VlsuL3KV04Um6EyIgxd0KXH5Vluc
eTicLqWc6yQAUC7Qyp3M6EzluT6x6kUIAVllJX+y+j8u9AiuvygQflFOXWDOh36Gdp0j/tpGuwrQ
9gFrcCHdgUQeMFpFMv9CkN7werTxKviD3vRYBAOAyWiMssfimEScfxzLxCua3HkLzO9LRXTcD46+
DZqSvrh5sxe9DrokUfCZGDea3v0KtyKHos2UBP54LG+OQ2NRUJ6aQ/fUmNFrxYwVI91IZQQ/Fd3W
QGlsIYVBF4odZ0pqPgua8nBEZ75ksBiFhwx+mPLT5mLQQVeGQA1zmIVAkERQY5VngDWRSwR/4AH7
7aT6Wa/kfFan5/0NhPRqJwIQluBCNyIw3Q1ESMgkI8Nf0gKKTatNVWO/UhmjRoGtKwbcTWjxIvSq
Xm+v2mKCqcKc7abrvivu6O4P/nOUok9HuqEBfZwuQtCn9cyfwBLKFeqbEoGwB5deY+RFr92TVPDc
4c02JaPlzYtxt4q5qIixZCkAwyonAyD4MALjI5Rag3cLHeuh0tl2lJHeQlAojpoFng9nBQAqMs5i
p1Irr6hA4KYvIUUMANDlqIQ/4Hw50UB62FnZPXohoAPT6nQLzh1BC1CMPkM83oPdzlXxlAxjwBTG
76ADhWxdy9k7nCoXVAc4DvucH7/e2zI/stkbi6eEGwJE7SYwAlNRwht+ZObEyZPYRLMc/GyppB0I
bQn5Kbq/Sj+FwiuZUZd37WQymGRj8TtTuKyrMaVi9pvNlFcLNJXgHnPE+1OGxORQlEWHLYkkp6tQ
b8NR2gEZPxfMvLIq2o+46Yug/zD9tgTubxnlPRp/fsrgQRj/kPUKEDjcDa2//Th0juBPYPsETk4y
gqvadXRC0ArYksiCG1oht4nuSl5tyKtMvVBbeOu+6xqAN279+1ggwQmZMaL7nClsKTJ4Zr/pcOHT
jyQSVVP7tkQS8rtuI2ksinlioVL0kbUulAyWh1DVsYxJCi6nLOpyFahjGjAhW5/jcayr1nlkWaig
XCxSuAfeLGWsiD/07eXoA1JKXtn/xk33uKgB6JgxkCFiisVX7ZlxNNcL+NtJO9/aWobThaFBOngJ
Uu+kMofW9zNavypBUxgIb4/GIXi5YozBRpaMgDrKqRJZxN+j13FjOkxJj3lTQp4XlR+Pug8ebou3
iONWtw+2N/hwjABXTfd5PR4IuSTdL0aMsWB5JwjBHxCbRqOi1pMpOksqpGJBYpszVaGxO6ViOZhU
VHoxlCFOTVAaZsflkPwtkUqlKBFXSjbEOh5fpt5QQB/G6nhlh51mesrR0EzcD69arS0d9+H5JhnF
KHZ9kLoXMAG7zpC5hxR/VqE4jCo5Y6KaFW3KO6VJXMumbPCsbVwYXBkua1pdl8hbDYCbPvj7cDKv
k3kdx+FGe0H32V+8YIVhgzBrGjsYrNVWDUi1hcMBEnKBiXrBcHl8msAPD58U7Tu7Ki7rHEu4BQCq
TKYKxBZh5qToEjGJbcCEfqTTKSlMT86UE7h7kRIpkYpLAMynbDquOv5aW1sJResYr2xx4qancAKD
C0Y59Ki10sgPDP2AafIefzPlhhHht6OxY6ATyBiQVbCdDCAx84T/j149U9zuWTmOsIKfxwk5IxjT
pUvAVMMvXbfUHB+59/lgNKQTIy4Yy3TmYwa1JRrigTjXseTCeTGk01tTBX1BuxHDBkaY3hZkAb/y
2Cq+gVO2AANG5F5IUgRgKl+JWiVFvRRnStJ3eggDAgBlCjOJE9VkaWGVKiYBMJVSVe51YnYfYO/D
fzfxK16ZDOHmF6CEkrgfHjWdtSCrOvX62bgFUfntbBnoWqhrFvmk5xx49ThqueQywH+u9ehUaxIh
c27LW6CTmIfFSvX4dcoNc+iDf9IjYwHnPE7ICrC2LxeBTAeU9nEaTmRQYZWdFXIdeSBQc78YehG8
jjgswgFTFWOFPrAJaQEOOHOytVMdz4j1BPmAuqoKBCdYglswhEwqppBsTYbPIsef0xmUrM1IRMVV
RyDovl99ve2Kw1qywdcuU3Z8R1FoPpcC5D3Fhjol/hoh7DxJRsNTcjf28JLAQS4Q1OIAYuM1d0kx
3chUhcoYxoo2LIk7el2SE/23DX/6MnaukZtwHPvIMdNhwVFsTikvL2PlKfPXIsAWZnwRIy5ApwaB
54o1WbJCK6dXxJ/dCQxtMiMwkMmpKG5sKQmAMoSqTSRHmsrJ9oknSgCYinMqebVBzik7Qsaoqtzv
SRSg2bx46u/mzKX4cy84CJh8fXLuDVrx/E0Z/HaQtXdgGMoFBcHGX2HtUNlCwPWqt/foPYmaKrSr
FEzIinxUgSQhroTk29HrkB1r08E/ARNanrMJDUU6zoRJXuDIcCopUQROstICvzi0khMaqzh4HZZg
xZosm01enKeLh0U85NAMl6m6ICyQ9KJzeSkMmNHLHGUSdDDJ1ucMOVWTLGpoyijWX1XKJNmHllAV
ANIV2Pzhs0/5y/AXvUzwt2T2qrXCrGpmtc676gTbr5FWPA8Mw/AHF+FhwDkiPkZ3DU8vkI/oPfae
I550lOe45QFIz78yAGXwc8aMxBTkuK9uu/7YsbYG1QZAGgMfKHGorkJe0hoKDOiNNYZjSRwzQ0qs
gnZak1V60ZQ1zbBYBEUHwujEtTolc4PBoWDLZl7SWia7TAUSFZkrjcJwOWkbfc6ownsnnkcoJQ4q
UoeJo12pkRMhaH6qbQ6pmkvwN+NYWoLl1xdVG5Sj0m+HyIug+9pQRk8N9OPoB7+D8M+YfQLduoYD
SmILqYowGKatK7TpLVewI1d/cXueLsaqVeu/NxuAh/79MwC1OHgECSQwRd7lOMSatdF4ba0TNqBu
9rpxxlZfJAKlGrJEr60MfpxU5OJ0hqOC/WbhElBHqsrJnYwM2z2Rk6w8TgZRVIFgfntluxhJmZyk
5IK5gBKA+ZQYl4aPnKgMQDg569JTz5ilwcRCkiQ6g6psyXwhqJYKrkjB/ekGEX6Y+W3DtRctPjrm
CTmHBG5qaNbS6sn8TX26J0tcuWUQuAz+bPLabncYurN0oE1VT1xf1BybNtwGq0fAxDH6SEAfshgE
A6baVB8XD0C0LxRBuy8CWY+qFYGcvK2IXjZg/BNycHldgiw0Ci+EXfR8ThqwBqygShXIOSW7UZsj
AJR5JeGEka5hogaMCGWjFi0mU6s0M/HFIjL1lv5hyzd9yNfrC2mV+LOfcNSJo46Qb/Ls8NCxZqy4
8tM5O1bKFazhjhvtUJ7owRMAPrxJnzgPWMH2q6mwwi5XKmvjvAFi/sFmT1xPzAjf+eDzqEiAf8WJ
WTZAHxTVa/XJfI1dY04o6iPoM1L0eavqTEqtpmzMSAWNWpqaVXu5FC2PlwVJYhGmSKXQnd4C5fSy
uqwoAtAi7mJJ5QkApWMY88oEKxcCRjOaE/FoU8DRBW9ZAYGtEPpjU7HlDXFb+hB/fqtbbbDI1l99
n79ZDDtD4cHowEB/XTMl+6PzPZmOg6UXK1TJrnp9ugnmEVpFqlXRzuZbufJmvGUrtaE0P4/VYxDM
+eq264ea47UNz5NZ40iegZS5WGJgAEpcU42xJ1MA+jpouK8PONSAR2j5JBGn6AyCV4KZMCvP00Mv
J3V542oLmZIOpQNBEwNPzo0FzkRrhTkTBxASa6qQK59Wo+Jv4RSZMhKHzWlRlDofUn4aJyS22OzL
mB5MQLLIlxIe8Flew9x9Tj5N88g4zkT38TE1eWwE/2Pe3IBTa2jODeA33IXDH2D1ZfMVBRPPCUa1
lvUogf+cnnKQdZkpQA2bQOVYGtOUsXBpqi++pFY66VRRlH71uuGG2fTDXXAlLEYY9YK6D+w/8HgN
tZSVksfP5A7EoLwK51q5sU7X407Q6yKxhwqcVzZZoFSe+VIB+x+dBW3XxjkhXpNSBy0kZwv/8nkB
6QRyiNUkBycMxcBUi3mwgcypxl4Q/M0QwKizyhbT0/0tFnUqpAzxJkzBMBW71wJRa+pcakq4ZDiN
2MAus/+mikDe5OBNUPePlf1s+b09S6oOhKKX0WHUfjA5Dqs0GL7IFYvg0qs3SNbBeZJJ4hj44NB+
DNTUHRNb5DSUC6QkSVzWX6riAkbyskb12cfffZ0AcNPf30MJmsHwy8GgSSDuMwRrdXideQDft3Gg
5Lch5gLg87hNFa4MZUvTYG1AK1ndlRgEDt5QGKrbIGUXDnImASdOA9FPWPKrZwCEXJuF2OwA16QT
Vs1MMEpL6+1RvVOV0oaFHeKk2sEWJhvjF4MzrvxM+VDQG6PiDuZCopOkkTsgGk6OPwpCTSvBn9ka
AguOdGPQMdNfgKy4UPSyo2VguGWivb59zkWYhqxCfIXLQxGkB0e+ivgz/KOfjt6mmm9xez2UDsLU
wzmrRkFEiLVu4uweTQWmB6iVSdGLr/rsDdcHO9YXf/QNvHTQugLEfVBtHIG+qmS+NtUHwT7STG4k
mi8A0T5iqSlViE1Dx8ygcoH1LJs1VWrOtYeSSVJk6bWkZN5yDIgpUUMBMgPUFNU5LUxrRT3oGnE2
jwAiL3D4BCzst6iFZIJVOUuMbR+26EpqjEOhIKvs9Lo9zlS5XtFxKhn+mOcA/xIXTyCVNOeGzMW/
6AkA4Rr2+UjNH4462rmj5VRXP05RIskOqxRdgWJcaI88QiZeCwhsGvGTWTQMf+egSGYQxos0N1gV
bAzAeyRagBqhLEmp//JR5kmVtqi/RQH42ubnKV0QIdXjUkmYRxrP1Wj1JYCw1AvRFpyphiPV7O6U
jQ61EurVpTtHxlpnx8eBY54HDdhaqgDdgQjO/YBOyagdItjAhoqc24F8IAzoiJGhNGGnk2bP9Axi
SUsE59nYIp4AbIDbBII2QCUdrZq0OENkFQ8mGT5jQWeJXRqB1lvs/IQ9k0lTopx6g/1cQgOtSUxh
WQKvixrIoDDAH2o/n4ON7RqErsvhgQnCkCXk2qja0kXCQTjPqL2HGJ56A+OolOs/68QgjGoYbaxv
dogNAWRcE5YskCNBBn5pzMzrytffTNJGB7SqHr8O+AE3ffD5L1N2eqQEh6L6YDBaq8Obi+A9dhP0
eWPwTHtDJo18qBUvZevxNvJjk2euPtNKakpAeCUAbaZYnkyeQRH0GQokU5IUTkl3OEEQAtWAgSh5
zW0x4WIPAzLYRl53OB5OEhwnAwBY4nFkogyR3mgslyhxgt3Yk4diDMdTzgrBDo1KBkCGQFWW4A+6
n3AwJanoVxuMvB+nZtKae0j4HsO5Xw4yZkuEXyIJU3CIvsVq+h6MPBOKaCzwEvWf7wqQFA2caoTq
NuYKk4GkIE8S6v7sM2cWJotlKRk8L503jq17cO3Xov7eKAB+8bYvE683R4ro3FADXqvqy+WTUXv0
20b3t3GapB2c0YiJPruyob5WWiuHk2Cs5vEzo2eegWvG4Ac4VPIJ2WL5jJGQ4FMJBOh3zOQFmBjt
LIYCfFGAR/jfGEwgxKDnI2hEdYl7JdmebtiGakwgOwoQTLqhnDZX4gTHjOxtI/Z83laCP42oDeX4
06giU5AY4TmjFi3LIPaBa7/t8yEj0Z0YfYaE78WRBsJyZaaLL8GfM+OxROcRfbPeI0e8+JMHGyjt
F8w+WseGio73uXa2QafcYJ3fKhl/Vkid4AEXF14dbXlqiecq0CNB2D4KkXTsVuG+uu2tzpC66Uf3
UMYWWMGQvsWTrNHlyIWgE8sLt/rbAWSxCuohO6dTzPNj+IO6YZ8VL92vro4OjE6OwSutZgo+BfxI
ozlUocczRjr/yEg1oRv/kwSG03hDFICBmJEg0m0MEw0Ii3I4STcGO9RIxR33BuiIzJiRQhoQHE/o
Soo7wyG2fcgumoDC3WU1FhIAGf6mj+AHxOWX2HGg/qIXYF4o1LbASIYr/V1dCxBwJixDPppp0xC/
wwPpIbBw56Gc3uNN4ALisUMm2004+5mq46xPNjSOnhrdXt8s4Q+m4c5dGSR9TB3nlsjo9Ir8XpGk
TkPXnmtIvr2hALzxF98jtAWAORuqvnCmNtVniiD4MNrybeCvCnssYVJep6K6zyeIQFNrBfD91++f
OjUwOYaPZauIvzIPOBUzxSPxTEYAD4NegKhAQTJuVkyDRf0EbO6kiZ54AmLYbnFjepxINEXRaQ8x
JWeEuKDyKUuFwqEMvC/skA+qUkoLkBX5yLBIb7R7CougE1AY70H9p1XbX+EdtLaq/nMdXRe/6T8J
2CMTZqxMj4JpDSHSebQRAH5o5oTssHTEgD0hJOU5yCKy1HG28RhOCBbwx1n958CkhMs4tDDi9/HW
KvxyXCCDvfLQLaV5Ys0I+bMCcMMv0fUK44KTT8Ksv0QtVh+QPyRj4ahgTEETdDSQdzKOZU4JQJxT
/+STftfE1wdOnTp7bgka5cwEfUw7lvBSgR8bBvxFIvE40YJuud5zC5jKwF+jRKXZgkxrRQKZFCNR
hiEuGbZZhooxFKQqLRfMM1gbw1xCpchKc7EIfV+Af5jLyZ1gaf6MFHshysw9i7gKEPWHlArBEAzI
w/q+5rrBjs7LDvLxfbyEPpMRnlRYcUH3AfrsbvD1NG4PXkWo6c0pKfetxZavL5EaLQZLmP440fZX
p4YHWiZctHarCv4S3pDGileY+2yV2ud3/+y/7fvZmw7ATQ/i0ouTXpxxLJGqYeHNpUIB7LuP0XgF
DEsABlN25+m6RFqzcZafn07S9ftPn4Pp4WdPnf36iJnMmGwV0cfryvCnSmYS8VCEYsEYFY0+wkzk
TcYBWADNeCQUTZDAsieCSMvEQ96U0NaUSiFRBYKUCOIwYqEATMWEVRYA6OScOWGIpjOVsbtDcfq+
KW88x8nxJ7odYuiFrnOz85CuNcGqgfjTQ+QFkhU4vLW5vaUDQoNP0iWA1rmg4Re36z1g9AH8gHUT
DB3SNO31ABqhRiestAg01qVFM4kXMnZoldXc3gj0WY0TkMcTQtkV8ReZb0UvGfCnKiM++JsP/P2W
Lbff/pn9hl/e/OYCcNOGMI34gcNr0UOZgK1qpozOeXGG4kkPxkxjTPeB0wdcNzZVyfhxKzppfv/n
aZnlxKsDAx//+MDZMyN+Nl+8lbXSlqk/WuAczsWBHIggIRJLxfP5fAj+5VMp/AKEbRRZkVCALKqI
NaIRUx6TMLpPl/Aa4xkJfiDGMHV53W4RgIEgjUd7KItF0AOWJwNgPmgySUOF5fPfNIp1LjoPFlhc
b4fgth0qYIxWhB8Quk+0vDpjFknaqOMB6Q6oMe3B0CZeOdIBTV62G6LzSB1WSvzC8SWVWLxj7qk5
IG1rwBJCYUmvJO5pLBjD/vjHf1ty0/d9bGyyq8sAHcgG9zvezCX4txu+hdWkmVQmqYfRV7jw2uRx
V5G8kY69N+WNGLeA4B6232OYA8AXNpZqTIo/HrUfaIG6YwsXu4bv+rdTHx89N+JghUcYMOPl+k/B
Swr3BHDE4BcPxVK6lMAtSb7pEsl8BpfICJT0k6rCTAyVHbwWCpOWD2YFojXH8AfDNI1xbzJHIBXL
REQAJqnz4iZ+seDbwJFfjCRjnKnC/EHlgGuNbksfADIW9GJyxWAx8j4c89VQN9hytdeqsVrl/QnQ
X6832I8cwQilRx92k2oiotjC6jBMVVWXE2+UNDVoMPBMTBq/2bwM/GDqWK+PlHjx7yw3/37QOtLf
1Vko9Mz0fuyGNw+A70Wv1x7IJIMGSzLulKpDGZckYVVDEmUnMH3BKMoo3h9YNFAgHAfhabu7UohQ
Q9Uf3IfmwaEmjGqlu+8aaGlvAHVI6e6IBmytAj98BgLxVCYUIXZYKBBw6mzyJmGb0+YNGSMMnlH8
ozEQIfZePB7LiQAEsgR3hNh/xNpzuzMxI83nheNGybcJJCmdRSxKxCu6OYacias4AVNeAWDaEoJY
PYTyQIMa9Ebe6kf1d6zl1Wd4pWOqwSI/g8HT0wMAhGeYFnQw7ebV3u71wtT3lYo8GOeCjxLvW6vT
C/fOm8AMRfxpypg3bvjB+NQjjzR1Lozz77x535vlhGz6xS5weoMxoPGisT6JIRQXW9B2cXcgGQ2T
sJQ+7HVDDb0b9R/WBsCYLEvYnbdVG1QF6g8W37r+rjQJ6qcLo1h1TkYNQLGwQ4a/cvgREzOccyP+
iP6yO8tuiy0WcTMAgrMMKeVkhPgqoNiiORk5qNPOAjksIhhMkXN2WiIsnoj4ww+F4W07ze7B2kji
hkZ9wJZQrQBAVb4HWCzdFsyiGQzzAD947OrOtfzXLCcLVuP6rXvRkzY0HcZch15P+2ekGtOMPur+
tkcd41bmQbdaRQJCMTBUHoF5ZoYnA2bB/dj2Wqn5xxcvTyy+fMxlft9/vFle8I249JLyzKA7ZZM6
wFFrgB0eDcqbvLVhYwiLSVHA1wXwBaPxqo6Khuk/x7GhYSTaUWOrfz0MKIUElOsYku2jBvTJnI9S
WnD4F02BgqMhmEg4V07txCVDyUicGmoxiPqgD8Kc4LgsY+10JqPktFlOxKulabdUMBKgEZ0AwV+U
4I9WOIRREeK2+oAqxVWagSkDoCo0y6mO2z3eI3aDwc1bcXz6sa9/fVxXMm2JC0WhVgzLIQ7DqKc4
q8sQF9eUAaKBQXVg5RmI1ebqlNSKXS2S5dfHa8q83w1boWkWKWtg4NWbFYa5cTOtKablBUIlMJQd
ZGAMQklfoyUG6HuRoS+G98eY0q1wjTTWscVXT90FMtw11DKIiSgo5PjcuXNX5hr8kvYrpwSnfTXQ
uuCOuON02TRGM1w5AG2BTNRIrbtIIOJUOYNEy0GrUzgna9+2pZweL3rNUVpdFWROcCBIEnliMg7L
bUgAJRikLgnSU2ZUKadqWQ0I4ZdpSIFAxhESPwR+S+2Nrz7TqhFStRrqvCS8FgM0F/VAljfoDek0
qpIC55zebvTqtflapnCW4E04GXmdkSZ7NSvgrzz5S5pJl0aOjRRXO/DldQLgjXufJ6U+4YjI/Qh9
HvFy6CGxlTGUChFzCcEXhswot/IV4seeevXs2dHRFoAekk9gESaw3w22wwJMFl/qAFcgpKc0Q9BC
FEthIjeJCdyoHcoAy981jmOCKQIDMactpwelhZUvRlZsIASVbbEwrUwFojwkxqL1qzEY+RVlyVdi
/WGxVtCil7FbWlK2lHLl18iVGq0l80ZUumjQa2eux9zEmau9nPxikIJwD9p9oPoMnmSIBXCoXhSI
hyxA/GcIOlc7BFaY6lT6Ut+kz0yILa3vrECid+t73vOe333yXX/zgQ1vSiB604PIrhfO0HXXmUtl
wKnQV+jottgDoZQpj6ZVErEHv9lWvkL82OKZ0dHRtsErMNr7fzZDGh6av2DM5vZ2bNJm+GOLb+XB
HPgvGYqRahKkFdcmEpXuTCqZRHMthpFfrZGLW2IkihIMB3PyAeJOZ8ggq+9Ue1P41LmDGMFk2EPl
R9JnFr1WevLiulxeV2UIupCJ46DAFrwPCj+Hq+7c18f50rLkVFTvOXLkCJh9mBqX55ClbaKW6agh
alvJ/NOUzYHlxKygLCjUOlm0QkcUciVtrDT49M3MhNx4958g4odxTxsEkpNhj0FdUYLAtmYygeoj
Jl/Mm6+l9wh6JMbPgd4bnEBKGKzdbW7/3ODgFSigxDHLDQr4VcYf6y+KuzP5FFRgpxI5IG0xVWIE
teXgGWJUQok8BJFyKZREKh9JZBQbRpIpSSAUjRZ/GDUrwhfqasJiXSDI/4V8BcMECL5yVRUQW/R0
vTpYywF+fVaro+7cuafGShW1CRglo7OAPk8UzARJ90n4w29GfSSsdq88glhTbgOWW3+a7GQreL8Y
d9Q8/joHTdYKwE0vfNkSy6dy+UwsqFVXEQOUEaRMqUgc6p9gNmXYnaolI8zdUZzph2X3zOISodSx
+sxLixOARNbrT0ZNyeDHV4YfRyvzc4xCjNJOGitqXl0ASYQSJjqRJiRQJNGZ6IriPrIJS3M4TQGo
DjYJg+rYmyoGhMCfgJyojNyxLPysae1VJTxQ+dxnfdKxeO5cbyn6wO8g6GuCTgSdVExY1l4Z0k/b
taGazD8FAFkupgSDvb2Q+zBjKcNapwO/zgC88e7nAX35jN2iriqg+EwpU8QIJQXQCBSLhXI11cLo
7rjaMtrSf25xqZVeXqu5CMO9AHGYgSOqT277UfOv+mAs6gfLZshUtjudzhLbkdmPpYkcElJyslZj
J04Jw+Jg2dQkMlrJJBfAZlXrX/imMWU5N9SthaBS5di5Z/iyVKXb3hPtOezxho6X6i0l/kyePrsl
t/ox7JymXANqdNMmDc29aT77Z6gXWIvl991wwB1bBnxgHydMqTjYewA+oDrM1VZ9z/c+s3Dm3MQI
1ANx9Brxpmx2DMfaIm+Pn4m5NPNbEX6rGMz2xkpp8A89Cd0rFig54HyuicWypdd2RxQ96WjExFUI
nCg0IBeNeDycqnYAClU5rCdKufxO81ihj9Vej297ywDw3Yfufh7SbZaqq67WnsQMqzGJsXwoHc47
a0OCjoBvEcvASUABOQJJzbOGFp3yZrnwisxbRQWoUtneuvCT32v4zRQF1hjOPLI4Xqb8TO6mtCEK
666mCvrkAJyfXmbqr9IAWHHKdm/RSgeVaFTv/OlbBID79r3wZfVyYk9C6QeE/6BfDAY35WrFXrZ3
/OqZp1DvcWzGPaJKI1UOW2XUoaD6WpWJX11l/L11lZ9Ye8UUT8hggYKrkaXWUq+Xi/Q0QTmNsjpZ
mbfQUNZd4oFEZp/O1DaGfSUAakx9FwhNA66/7/hvr1PIrkYAfui1n23atOnmm7/znZtvfO21G3+2
59mbb/z5z39248b/uNWNjRBCGZNYzkR/zGDSAE1uWHxNulpJDk3Z3t4/YBsRJ6dzIU1ZiqvEV5bK
8FvlaNQ3EH0l3iZ6AipTLBjhzcXSpZfT9c4eme0t0XzS4CS5CqQADNnt+RofAhH7moraz2rqNfHM
RlXFf788rja+H/7fuHHj0W03vH/jtt/esA3G8L77ho2C3AyyYcOGzW7vlhtqA+DN0PCPA8Gg+x9H
/eDYPVZgBLP3aBaUJDczJCPvZsWcRNziT5nM/8uIFSNC4XFA2IttQfj8QoQdQc63KXiTFfqhq8Cv
dKjvW1UFVoz7YvWB22OEPlKzpkRLtfZNTieUnqpsZCZfrgM1x/X2Cqa2RtGBUmZ9lqWj4Wq2msEO
AqIQ5Cs0m7O9JEt+663yMl6qd1jqJ8qCoCQ9BDAJYwyVZYIsFmkaQaBGDfhpkezdg4PBPDSpTuP7
lurGX4kpSHktgpht8wqYRfhFoA4vha5hLcHAyjyOAvz46mOk32oaUFh5yxCYnY1wGgURAVVnWPau
KZ1ayLOa8DIEYnEr35QsJSRmj+ZxUwI6pUNUaNEF+U5f6A0ppa83i0yFrQi93t7xkZmZmcnJ+VmQ
r0wdmQI5cqSnp7OziQily0ynGfXH8pDI1QjArQIAATyIPKFI3kvmlnjorDBtORDZkEgAXZCgDvEW
CZmcqx9XXxWIuhVlFUOh33C3t5IK1C33qTUl41p9rPiWcZ5axWUcMOuMRq7B7xD7UTQVVxudYHln
UU4UiYyMLM5cXjjz3HPPDQ11djIoFnBsjnxmogwgrFDF8oMaAZiRECUMPCPMKdgerTdoq6lAcUAV
pVRB4gqCXSxGwso6UH3IBQgB3FVDRBbYLcGarmLy4w3EVu2Oh5T6kNMPVWTpk9AqzCkk0POLgr8q
7EAVN5tY4SRUstMQ3PAKsCSLjLWiwU0DEGOOJYjLLk4sLCxMTQ090tn5SA8VNNOa9IxCqcKSGPtS
jQCkbHhAZYc165Fb4V88gj/mUYHH8WfU33lRIljZnjOxNALK670CylMLOhGHbybwFOE0DSdn16uF
fFklYx3WlOJYhgpS/4xoO4mwI+0Inwfx+09KOpDiqZev6WlQvI3iM8ihiGg7zgZPJ7KC9PYW+0Bm
JhfOT01dRN3X2YVCfroECLSTiZph1umPVUMkOR4N45y5oD5wtDYAPkEzax4ylMWmUk6hl3ILXOmQ
ehlWbEoR/lCJh1hKWMh2kOfTKLwkAIowZKpRsfnKUmXzBJg7aPJE4Ar/YXwcL/T0tHsavxGje/pr
04L0jY+PF8fHI6Hsca40J0bJfUBLgCwVmcD2iyMgi4vj4yPjxeKSwzEmBjOl3jgFGjieLrZms4Py
k9e1t1+ZmJgYHATFMzGxuDhHijFEJkA5g7ucY0FQXVhPCuckhFF9ivZqK6dwiDWaCvTcMvddHpXN
CkezKhjdBGVBBqWk3EDOGrQHMzXGATdSBZpRsdySbnklYxOTVxxLnypFJyRFiXYkCSw2kZdO7WCj
QeS7kuSqUxjOS8Ym2QQ3WeqR5kzOHBX6pJoSgghJMPq3HPtJPLauQumWE7e/cCErk97eUC8KMdSZ
iH+8kE30Tru/Nn1cvC10IQTz/YJZFjWnK+aJEySB6GBpHOZGwFbZ8T7gRRXxI8RHzONFs9B+ehIV
H+DvypW/O9PRNdzVdWqg7RwU4pLh03CcCwBxB8/JNaqozegBmQUpHLAkjkMB5bOKKKtBbbNjPikc
UEZpaRMCGCRTScb0AA8aeA52T6JGAG5lI30gppdzivObkcgxht6sGGaJKyQSYgsyrSMB3LPyEqQC
hG85qMtLcLmUBBP6RxEw7CvdWnwZB10BkzNRrAo3IxEIxHVsF+lIEvhEkR8MzipUYVAMHM6oKGMh
8QSBs83Dhp7Tb2G2zMCw8VcSvKmvTyjexBvTO2Lms31RYW+ZeNhRgiyghbxbXmMfTPfT8L298sIW
Ff8MsLJc6Iv2CHsePtykl3xNqAk36JuaDsNBepBwqy/byvtOOHiNIi+CLvPY+NfAdcUmV/EUUBNJ
AiexBY4QAXJMDX/CygLUKk3x6ieJ2idan8VdPvnJT84SV1iQKdnP8zQah8sDutZ3ENJ5MtvWmYIy
XLwcnrDlphoBeCslDIUsBja4igqLk9PJrxyFUfom0J4VsuUymbw4t8/AhkXrpaErlQR8J4wGuTmJ
7R7x4gwE8hFvsNaQEHXJ8CvwU6k4WzkAjxvUafWqRT/dyvdlxWEmY5dHRnpqOAzMT0UhP3q2ZFXZ
rGjKaXTPLBSz857VnIyhp8+qybbKnQyzLzvblE7XepS0Z5q3njAz7TYzUpDOcpVXJN2dLkxPmcgy
A4RAqFCgZQbhHw5urBGAW9Bk1FvI0HbSSOkU+R2r+r6KCbklgi6xNsq4b0Nq0MWCUqHKgAQsLZWF
BHViYNGG88KsGTQFUoEI9LwaLOI8SiQsrSKkLj5I1U7QYLJXsBrhc1rd6QUoN2TyORT2g/AS/gMj
bIJ8Qbl8eagArFOaGRNbg/mL5xcAx52f+hRsc+zYMXaUn/T3t4x2UGnpb8SD/sM/QFUjbHH5uU4Y
5+u2Fs1M+2jGzh3LeqGu0tA1NNTf/5OfkN3hAESGQOAb/N44eE44FThGOu25oIFR1EKw0ewaWYDj
Dg/1M4GdOmBycKHQ1YGvsU8C5/gykX/8SWe3Yfqx7BjJ0rUuFtOFrs6OIbL7c8+Jh2DSAefRIUhX
F34o+DN7p8bRrkv8NPMTObR+YOoZtDhD+C5Way74u3jXtGGykMPN1onrsE0+2G8lIIpCwjjqOCPG
i6sZk60MdFL0qIouNAQ9kWRSUFzQQpTJWLTinsqh9QbZ+4t/EfmdYym7qtTPwUNafZHuCTpwqAaB
DevJv7qFdLqXv0prmcxnZmbVhoWXcWplfX09OxqyiAPnT1tLC3YVtDU2wu94CCqAw8sF9ax1kWdV
gf2ucYO68NxEO5IQ0SEMdAQDHACOAMeAQ2BTgniQO+uajz2XbjJbZzhCssZZHSOuTmjd+gfF+MLG
FsTLaBuwWu7YLp7AnSBQ4Htn3dwj6fOPFck6bn5qPt3SLnwG6ZNslzj5qbS1kW+DO3aIh4SvHdFs
r+CCUAR5PZjECG6pEYAbERwebYYCEJu6Sf0bdRW0SDFfghT55DxhUj1DhMDzrdfqyNRjDhqmg6X6
rhxD8gNSnao1pGJJ4gzD8hvLJ7Xy/cibyIaXahXolwMQBmUFBAZpBQCz5kj3lZoBKMmdC+km62SW
3LfBY/Pqzro7lRuQO9YIAGwj2qONAGCHBOX6+uZz6fSFE0WqRS+7iob0eQSftD8BoKSAGP52SEeA
YyykO63FLC21N4+MdKk7X66TnQEBIEWvtHO9QpqH1H3W0/hBiuPn02e2l34MAX0C/toaBdkhng05
667MeK9Kno/ngiQcE/xEjQC8GfFn16Yk91ZF863wW0Qt01eVlZV409n9JxpQG7TFMeTvtAW1papP
trVyBLhWshZhqEIwYXeTrAHgL6wmO5eMDFc8FBTCci1IjpKL5lU2ZWibaJ4+s7fQXgGAwkWvisD2
rvSF8XFEz8TElLqprr7S/kxXtJFvO0sR2N6lnudHiBIdG/EfTi80yxQo1YAC+NrIIRRHEOCT7rOO
kyCOdXHxYnqoWXEK5M0J/Bt3lO0rKOOugu80qEDN5B1D3ed2VLoWwgNBhY7lVFwg1Jhd2ZlWlTw0
59S7CSnyTTUCcLMW/T2LTRZfURH02Zwwll5v0C6zVpatv1Qs6oCNMHebdEBMLgJQqfUMWrn2k70D
ggimHwB3n5v0kKc8YP3RmRnSnsufDdODBosOZvtUAuAk7+kSFiz4IiFPIZUQCIpjZJFwLo8Y0hMV
8SfeMnbblAeqr+9P9/hGyBq86JtRTynwp1iCKf4a5XecrZR3Hkv3PFkkjXbPTEwUOptLls2ddJJX
Ofol2d6fLjqygOAZc0dhsNJn3SHBmZ1EyZXBs/5cEz+vjOTkgSUOIBjeWCMAt2CPl8ejUsSRSZe5
SRfW6rUrStk6CM5nIkd6gVI5aGUttftWADQ9ELxvKorsE5lUTL3CDtUeCYs6qbPbynIraFrM6Awd
lUG3PAh37DiXfo9rTGPlihMz6qEqClQJwMbSowymO/0zWAppXvQ3FagJuV22BlPlydDX2LhTfh6o
cxBIdYW0+TTG8qxTro6CXBEzAJJVc6fyEygBOKGe4YsajW7mvxeGq+t8crjBnZUvCRylsYcv6Yjy
RpECLxqttSD1uxDqClsCqpIUB/wY0lm01yhcijjBoYRaQN8qQEQRCLNUgb/Zmcyor+H92WjxeMIo
Sy+LGFQlxk3pIQEu5OrulKQqEsm3/nTfHALwqdNH0hPK+ybAj959JYLk2/Wre/yLZAV2jKSH6ij+
5EuwcnclAhmQAID+EVhAVRcWRtJTdWVnQU5i5w4ldtk7iQCctS5pwAn+QnqgHIA7yswS2AYu1mDJ
pkOz5pKiiDCGCDPeLTUCcGMQWU0sIVVZV4UtlCu796X+bxXxqCJONrZPgN9qAQQsjU6IKbnzFvU1
PgQAQF08oUwDMgD2jk2r+0VNIXh2NUjjjqF0dgJK57gzjqbCFYZL0WISNcYgRF/ogQcVaoN8a1Ef
oQAc95+HVVy5AO8QbDi5yV+mi+vrDAb/MQRgcWQq/XIlM7bSXopvgwBAh0aTHZ9XdwgbSie6o6Jh
XL4odESyWWW7F0yojQM78dYaAbjVAu3ZMUuFhIwzFVJXLMOqEIgpgWlSlbGRyeZGtUVvWC36RDWa
0OUyAbW2SjVYWSi8FIDqoCqgU2aiGQAnzdH0OSG2QO2tjo6BgS65DA9jHqyDGt87iDZBWDQZHBOQ
imo9U0x3KW82ht7YnrBrgQp5YaBFrla3d6hn/XMaYgL2pIkrJFtBG1swiCicC/k+AKE3cIZ3yDVT
e1rvv4x1Nv91pKmpRAFuH1QIi2xul8dXKADnfSc0mpnikXQXHJ8+N42DFPSDO8q0O/0mPFF4ANi2
rcPUq6wwS8USQHqXst9UIwBvDRIAVsgEhnLe5aKAy+BQHddlKF832G/LYqw8lyJTYFDHFUqhApQn
WlbKgCifg1hpKQQF4DzvSbNVjt7v7nRlUaeHT7VIBl3L/S3pHtfiYxxnnugDE1DST4Ojw+luAFy6
gk+WTncPyJHapJ5pcGASZNFXAPDIcNECuO2GQxQKbFf2HQ/cPdy4XVwKt0+kDwMAOatmcsTQUS9X
XDvgTATpFj9Xd2F4eKBRAal+9QwmQ6bGL8F23d3DVOCtyPe7hk81KgHY3zXMHivYusC2G2jh+5QL
p9doSoQiIe/RGgG4JYaUabEKAPQ6g6u46/K7D5PJiQ8SAQe2VHnVoM6Ew0ApQSivrlQIW3qkyqu4
OpMLKOfRM/zpJlvThbZRGulFbTM8NTkycvo0lrKcOHEafgAOOJTi+GRn1zDzR5FSfrRDPdkM0TPN
2LEZdf8gXWRBZTQOFGaLjhJh7ML+hpGp7pYdkhI0qE/PQSpE1TpSTD9ypwyAXd0XLx8j3fguKtiS
j4eAF4qThbsaJZV7DgbRoDNuBROwX75gDnY1TV2dvHp1cpHkPhahLmdubs7lmht5pqe763Nyja3u
w4xyz8jC1UkQrLpZPLZ4DHZ6CuTMxYuFfrlv3VHomZ0UBcqmScFPxxQ/rTTcwpCOC4UygRoBeDSI
Nf7BCr1VtkBOu6q0oAyAtjhpljHmDeoaFs9qh4NJI9C+uAZJxd0VAAiFDZMhdVcLwR6R7in/SYYZ
hwMLWU6gOE6fgJEwPgesw6MkKgeqsqUrXXwZwfPM6SPqfkExtsEQmeKTwK3mKOKOpCbrNFYSn6bi
93d2if7EYGNai+YbWF9L0+rnxED2jvqB4ZGTwM92Gm7sadh1hAo7hsNaHO4YbBEO06+edy3BMm4+
P5n+nLRAbt8xfNl/8iTj1cZPgs8UfRZ8vsvdQ4OSYXlRfcIBi/h4A522znagXAANDacbptITMlek
o7t4UtgCPylcIyz2cmRLTUCPEwFozNfYlnlzEMoIvcEKzVU5Y8VUcIX0LToZOM5U8jZsbuKDGFOV
YcrCf7IYTiWQ6p3ArGsvJ2CIp2qUgDMTKa9IBAD29hrVHaMIPWLqdaVHkPYNq65asT/HTGY/0GK6
ot/x/YKYCR1oKRz2H8MJME85POlBTHi0kRTV8NBJIBWhQyOEmpxsFv4lsmOmbNF3qUtKJQypm/wT
mAoeH5tVT0g6ZrB7wu/CykGhOiiLR6A/jGWLDnOhgyRGiNqFcGQdJpSLC0fS9ZLPCoaov4HgBM9+
zEwLAsdIZaDDN1boamxpo05X42BnmnfBY7A0/iuQ8V8t/epXS0t33HHH2BhUMC5NjDguFep3SHZn
oedJLGhkHAGyPtmSxuZ84DiuwLGtNQJwaxBbnSwVav9SqWQF0ivg3ala+SmyozhtSUIkGsiUHSAu
1OkpJZcqJzqKIs1FGTK1UBSYqAy4BCsMw2pAKEuDTqikqaSSkdR5qaZbe9QXBygAUdInGrJSfaei
9VtzYq7QPTBA4Aca8Eza61jCCpSrDn16kCQrEBT96Um/v3qvB282dDQK2Y3+TojCTJBouLlHfUy2
xnXD/FVN1d5es9/AcnMAoUHQxMcwlPjMiKepXWarDV91+IS2kRJ2aN5sLXR3jNI6idHRc4XPcMWq
55w9vdTUVE/tTZSJtNFaU6NPIGN6BQrowzfXCMBb7UjxGa5wJGOuggmYVFHC+VAoLzRV0V9J1xXh
pQ/hd2J7pfLhMvhwpG4wL+/KggaAUAQGRpeKEee8lr0aA5pwAefVRMcqXE1GrlQDIgw1s62GdAvA
jzqbA8NN/gZeU0HQj+qbTA9jWQGxGFuG1F847cMSlMkT6kLjKL4K/xpb0kW/r+o9aTVn0/1E9RC0
NqnPNxSxR+MpX8HQLhn5XZcaGnjZECV5DyXCB4w9xC/RgBMFcMYJiMf1nTIAXikUT1iR20ClBCD5
pchfKmA1PdXm/d2z3IUqfS8azaLrdLpTFnXpV/f5agJgLESG20eP1gjALbGAN2B3VwRghXUxrgqp
aupqIw9DvgzCYVWkSqG1qdyCgwLbkFrhbsPXfMK5ll4TvLy6yYS6qWVgVFAGw1MnHVJ9saIuXdVr
vpQm0CHoaSwYzCMIjNaZXnUXAyC83GXwO6zVtQnfl14QV+DBgnpkBMoZNPykL91ZL8Xfuqccjur3
2MyfL5wTHfKJtN2/iJUECzPq52TxlfbCCb8cdvKGEE3RV3ScPGkm5iCUaY+3Vq+G1pyDGPnUdiH6
B/5R+kJNAORw4g/wFm+ukZrjCSD3h3mkFRr8uEClelSnLlT77c6YKmjQTLVxcRXWWpOuJA0CLyd0
qrWKaQZCKAw7KMMjfr+mrCWCfn8mmwb/AQLWaL239aejDgfB5UifuqNtlFUMDBYOnyxWvz3j1tn0
BPOXGxu3G9QfPtaKVSxPXUgPiQCEBN2M31G9On6c7+ncTg6CwbqfqG9v+BVq0TOT6st3ismN7XWF
4pNZs1VTsZ0PukHM2RNoD46RJgO+elMTt+iYTC9I0eftBb3VXAsAU7E4cDF7y8PQVQB4sycJnZT6
Ckoll6ngg1hUplTt6qYChFNOY5WpXYEyZQk0HioAoDJ7rA5GQilubY2V2V6v+gzN9OOX/i7XySrr
p8Y8Pg2rJ/UaIbsBC9EIrpKqZ5ZuV/e3CfVS59JHThar3k1Nn/VS0+eEkOHgRNrgv4JW2tLcF9IL
sgRdesSXrX7ai+amM9tZEHjn9ucglDiGWnRhUn2sTkrw3jnUVAR3o1g0V0RXKR1qdaX9jKMnfUxK
7kyke6z+Wi67MQr0fKDSbq4RgLdC7ZY3GqywLML8gnIAesuIt1XLDT4vA5Val6pMZuI0hdVaZSgn
AMUQ0BWgL6mkCYajQE+azORz19iZCZMBs02GCVm9QAdEIMaypB8pIpPe4vj0+AlDFwk309WoI20u
kpWZOsFCsuxceuZkdXteN84XHtlOExnwZQF8kBG08EZAyUhOcP1z3Q5/a/WzHjcbxI13tHeqs0tY
UW9emEy/XEcEK6zgfyhNjfZlEYO9rdf+oPYWzVAmIdVlLajnrSdqMgGT3wZqUm/shhoBuMWOQZhK
DF+BSj6IW5Wq/banyiEcVMUrA9gEQW95mT9EkeM4BdCpFqrwRYE5BUng+zBmkoF4PLH6a2zTfM1k
6JRl0Rpf9ZlJLyV0Z05jdyYV/D3b21SYkJJSV7pnzWZiJj5l1hd2kBQy/IPVs+g3V/dBijyuZgLQ
zqgvO4pYyLfoO2KoqxdqVOqGnvYtYwK2FosGUdPBSmvAgi6NZgwAeKy5ThBE4Ll+KPtvik73Qjil
OMZfGwgh6GPorBOLTuvB+eKztVxcPQynR27Do7UB8Ch0EUeTlkp2mTtXIf0QsqVWYQKmyhgtY6p4
ZQDnE2qDvJ4ealrBiYXibK3QTBIUBMkaYKtgIBDKZzIwmChjWp0u5GZM6TOytOgglJZGxS4yj+dp
EKpymwrprgl59rTDBxN3sRtz0kx8RKrT6vvBB+Grvl/C3EdXM2qldapPnM7i/OBFvqmT1gK2gzQ3
9ViXAWC2dbLQcGc7g9nLUA04gn255olxCsDmZlEP1m9vn8C+EUO078LYGOj11tWjcM5RhBobCfCH
wQdprWG/BIycAD4hy+Ya+QFvwJFZXkMFildnwFQhxWFbmQOSk7nRZcnZTDUnOpWBqgWxp4i0Ndlg
BTbpYJYcjiCS9RmyhkePBaxCvTeQj2dg2HQmV/s15scj6sukAIq6j1Ca2Y/tP48wGRLluYWJOnkJ
3aDDRxSgqnW6V70g1kbVdTT5itUB2MvfbqgTq6CaoZAP66g0/FN89xR0ZzBpNsxDbcoyjsxU5+fF
bY+l530O0tI5YTacb2jGycICBOto48jcseegTc6TjEAcfLyvt6JjssyCvzSjvlxHnw34VmcAH6S1
hhCDESe2g/bYWiMAN1jw9hoqhaHz8QoZ1uSKAoMLBQhnwICTFd5jhXxCl6jS7B5kyBOacoNhVQJX
5kAwRiRc1nsbxsYXGM+njwWA5z4DmjBVGz9mb9arPiavTYdrTG8ezGO6E/t2SO8O3kbZJu131u/8
sHWM9qOPZUGpiX9s7iTVyVWxwx8+XEePAnQHddBUsog+SOvIhfRlcfVsHkkXrcv5INZLU/5mmiGu
azif7iOPgoqb4L8y7BBSxyII29tJ81Ld5eeAzkqPNuFYETgZdbWCkC86JtUviyt73cvqqPXEMuEH
m0CNEA2gZrAEN9YIwK1Qjo/3uoI3k1AWsjAgESIi0mcdQ5I4yhbHBmYgStQx0c3Ng2NrsSiaNtUQ
HC4j6rDZ4JNlDLLmaYBaDOxSyGLY4jmLVzx8TNFEzjjkcOihVgvUwCmYORM1ulf2kqZ5e6Gu/c66
9jqltNeXCd5IxCf5c8sC78NGNPh/nI8WmuuFA7gK7ieX90HON9dL9/KIdQTVaNEBIAbIMExNLrvI
cSN8YebzLqFG4WIaSBLIH5bGWrum/Djc1SWiUPg8uDA3u16+fHvBADYhcj/09Y7VBEKzY6zH0CBe
mebL6mnNCc0yTBkkD6bTqSAAE4SZPvajNQJwC3RseCyVfRCYv6po8LEQ64zAD9WPQOPGiCjZ8EgL
jN0QTMCc3SJZblRgtA1lVBWFECvkk2p7TCFeT4oMG48nknZKixj1CjBkUBR+jJJp67ggx5LxVCiS
NGZMy67HfTqwvWTAIwCQ4RAVSF2ZtP9kxsppWJ5gnPd0Svu4Cr2+seruw5Kpe1HSdJPqeTP6IJpx
33xaRI3LP9VkNVfXMdniBcOJBkH8TbAiWlnAjnsmPXWyQVZCI1uNyTsCCEcuP9IEmtANmrD3C2XU
rOUyVjQXOhvqhOM1PJLOKtVzzukUWFJgFhadZ+uG6ATw+cFAMYO7RgAeDeuBVs1QITKii+XU+mpt
30HKNRFjKpDQUVI+h0DQlhcW2WROW8JZEQzH9GW9cESCwtg1gZfQaLERq04XcAajAZGuUI5BAj4m
hJoJBpNAmBBm0eXdAWN1x4Sb5rsnAT1zrhIpB50Cpief5EkoFge4jfsM513C/XGNGGCuUHXsmCNp
Fx5pDg8Dq2d2aQwBuGjtafq8BMDOZX2Q8da+gl8s83J0ex4TssZjJzRfS0M1jx9JjRQoRCA2s48F
30/PPALVinZjNmvqm25dXg8uFS+kp6RDNTQVrEr1HI6F3GS6HvnnFu6/26uHobOGiiZgJQDeiJaX
XVth0TJlMupgRfEwA4zddvbOTAEmwyphRoszkDAkhXWTai2k8fIKDNOC4nQT2l83o3+lNLCwATEB
0RaNmGDqF+OmFmFIQBdlYylFgd28QIYAM2QjMDAiUGV2rqmYTY+4KkszFVdzyatwC49NTZp5hjO+
eEE9I/7ZcRmUV3UAFvlok3gv5xp6DPwcLuTcU5qmI346hAfKn/yF6eUCbU/pZi/5RAAWu72PiWEf
x5gm29M0Ne730UnXcl1ITx/fd66uGV4HTVhIP+3OtmaXcZpAXI6sesbhYgdrcKXtGsUn5CzQbMMx
IimkJEqQpP6LL0YCGEezvK9GAG7QkrhGBWVhhFpm1HQi7JhvINpelIkyICCP0EYb4zEjJwybzIeM
QXfUG1UIteKI4mLqk8JR4JQWJG7P2JhrDlOHkvqYO0NGQwckFCqEEFnDX+jj4A1bLLFQIm6suKT1
mqYLhAGtwcWuMKl/qyzSbZwD8gvooSC3ASqW0idIvSgZfH/e81i2elZ1XOM5ItN0TR6OABBgWJj0
N4jVq4bssj4Id+k84IvW+flmuvusUtzRDDRDpumeSz3nFx2gCf0VTl7Q8RSEXWl71mruXSZZNAL2
6ekGF3k04P+RtFej+IROD6TpoR7EhHUfPC0+Q1axiDHiBlso+HiNANyKTEDBStXQSZNHW8r4FLYz
Bt8oUzcCXzm1AQCAkWBKl5e8mFigAlYkpSVgr4LE2QpMvWmTKQojhgNoZggIJfsmycRUSaGSY5Gz
ihu9hrAuF+Aq+iDRS7IbD9d3bnFxpkRY2e+iZNw3NCw1pXup4hk3uwvSIcyds49ll/FBAGji6tjg
MMxqltCRyY4l0uPiqmouFmAYxTJeKVf4pk+kSz2fVmysg6yIVaOLfOUzhaYjM6exIFX+EDlK0AjF
pk3qvsdG+GVcHvOk7AP6L6eNGsUnzBhDplcSHONjA/TRaqgXYUH7thvsoKM1AvBP6NRW8kFsyRxY
U2EFhZlk8gsc5IwAn+EvHjdG7Dpx3njSaXGzQeMKocARXpZpUEncoXBGZZJNTQtBCWDSrg8nAVlG
d6CCUF5+Ab/UHwqqEhUSz7ZpzjPrY7YUqQKemzrSU026RvwuQUH6l9I9GmIGLvLRThE7UCjaJ6ye
whBVWSFU6x189zhRJLTIHxgNxphVlz7hZ3X7Zt9MYVkfpDWbvkAnRiHd4FATp1zzOR4LVnneFJq9
1NTUOTtCqqId0mOm1IkNjibDBd941UguP2LtueTDAX1+0lnQk04o1XMgkk+YQjo6vgzYrHI65AUM
GfHKJ72BrTUOqjkaRmpnfaVqaG9CTcZBKgx+SW+VDGsQqAONcM8ZcDhvzoBT0tnQBrl6M7KvRrew
dmfIbHNR8DiKoYFc3pgBTmB3FNQ1gBBR6BaHQZQoT+kwUDvmLf9sume4QtEsUEdibdJCUfOY9bHH
HrPCF40Gv8NP+IvVqvlCp0xZ+qYM/BioQM0zVs8UWw+RjTKd5cfK2MkFCP6htTctaxMZSV8wk3s5
zs0azMJZmH3nezTLOKfj/HTB5xfpTruimgtcWZ0Bb74ALQQ8n53uaWq6NIuq0OeXnhOmCQkIG46p
5zVPcdUA2OqyGqZ8QlOL39xZgIMrMr4mGLjBpXROysSIX1OkAvgdN9109OjRWicl3WyxA719JR8k
FAqoMfAhM+HENVMWdCHQkwAYSUY5YRy6KRO35EWVpgCGUY5dJeslevPGeMiSUJnKymVghYePmEl6
LDFvII6DiMuXbrkaNdrtKnd54sWUNRUUQ8Ac/QSIDnEooqDYINTmsDadYN1FCMD5NMwyUKms41bD
pMQf3mfgWZagvJ4VVnxuuklCgW+hYB3jySqnueSRYapnlssuU4ulmcWKeLatrzCtuVC1+JpQAV/4
wiyg8PDUzAn0TfwOpSoEwwJM0ZFsldpr1ZiDV8/4xCfMXLik9EF0dgBgyJTXcTpKpPvVL6FUhV41
AH5Mjw6BvXIYWl9qwDH4KW4z4oXNoUETMBzhQjZhzGkynDdWEbI1xZ68/IRCMJKCDpVK8x9tznwm
kMnncyl3ElShl6nCkpVXkqSFC5Wvar2tfZeswp2Ewkyf6ydmUg5tEzAjg9A4/3Sxgd0Is9/3KTUB
oHmsNV00Cyuib/5pTVZXAX/kaNwzmiNHpHv55COXNEuoefglrjBrlWFK7laUJw81T08+yU7Z7LuQ
TmjMy03mgrP0Ye9y7+SUp6nnyGTRf1KJQRd0HPHmE9WKied8J9RFUcWbi+lZpXpOZZDJ9scMdCD/
27XNittsiWFPZqUwtDMYdstCH5Luc7uroyoSNokD7yPOoDsUl6+t5TovIs5OEeepxOOhOOKv6mrE
meCgeej6iAdiMI/Y6ybTmUg8p8yU1HP58uMUualZQp/MI28z3M5jE2ZrNYbkotVD9J/ZT9fJNI/q
a8ncm85KYxR7ejRZTQX4EQC2jnNNk5Km45u+ohnniCPdmu4TMcWbCyYfzzBcwqmvwY15Q9HHWKTN
1mKa580rjYcj3VVA4dBanO0xFHpGJDUIbonLvwAArKwBQaUtWmfSshERM+mSPIg7gqvuxrUOKzzq
9USjgVigwjnEnOpAibUvmX1x+bIrWz2NcbtNyoM4tZFQRPCPBX0nQS8eUcBPwGAoH7CkVM7l02k2
4GyI5xM5Z8qYDFo8MTeanxV8GQuXt5Wn2bmuPqtEGu/zTZz2WasMPLAW+R6fX1onjxh4LHwmFpkE
wCY3uojScBDFYOnsBb67KG7sMxumNUUaHQypsz6mhn3WYhPn4CqCGI8yzmcNPgmAk00aM19L6S3X
miW6kL8w29XhEtsuIWTtP1/gzebKmTUwD6xfOSxqbQc8d1mrItVoJGbfE2sF4A2g/7xuj6k8s5wL
pLQZ0dKnixxThbKkBLUMZUE+4HgLCT5IJqdPUADK9V2kAuxkkk8YgzGnqqbKFg5640Jg9jrzxpjF
Aw5ymUb2erhUhSGxukKWl00tMPc7qjY7tPZmp6ySteg7/LQV1deINdpppcoLMZXuJX5t+WAkBOA4
3yszOX1jQLBKAnDjmvcYyO4MU5c0jjItKnYljWimmwTSewDU9yv4IMugEEega6xPtTgkHYiZP74y
iGEF5sfByfIRF5gAsNMAK4UcIDEIv7yS+O1aAbgxGPAmjRZnOQDjeSMwzBhlPkQ8GotnVpSQUzC6
8vl4MEEa5SKCtotQDIovCMuutAKHjFEvcNo7ay/v4wgIgZo9ngzaM0oARmIxW3kyJHEh0SQfC2R1
dJirlsv1XujrkQHQXNhiHYccxrj16Sk6QQv/FcEJNstmUipGY3IzmvnDMm1ZTJuIw8IVNT0AATMd
BOez9kQ1Y2UDtgT8gQn4lSnU2hSAkg/CRizTD8IpBneUXKcxn+biUz7JDDx5+JLVoas8JE01tgRO
lg+jVASE5gJEfeQ9CzovRF0i71zzvOCtQQjKuWPl+AMTMBYDiiO6fpK7GQrmahoEHNcJK3DSm5AX
uIdCKTbRQSl5aNGM4PodgEgPtLNzudUWT0KjZzyTT3DwiCgBGMxw5Ut5r9XdI5/DaV084ysHIHNH
ntHNUkfBh1jzZdNGvojFyVbDe4TV08xPG2DOoDSdUMQQmeTCL6p6JF/DbJ1O65Z4zIM4uCbENjVG
fdYmo/VChWGNBMUqaAPomZQ0YBZWRDN1eXky3xIb4nkyTq56PsasuTolA6DfELUucVUAuARtpN+U
Ms9FCH9m5WZyyghs+JGb1gzAzZBjdXujpTWmNgwi642y5RPtN48tgRToQuctHQvBRsbIx8SIYeig
MRWSr7nxqKdiapnM5owmk8ZQzrYq7ac451w+l/GUANCQqADmcU2PW6EBz1z2Ve0OA1U3LQNgXzph
dmAFlCldlAA422Qdk5lvSvRkIYXRJ2lA69TTNBEHqOmmvgmdhmkIEYaBih3/AAhrU5GhD3zx6TRP
KwMA+DCV5/hxuB9kzBbPVc2laHyayfM+KSR4Ano8lqqMiYQ4+ziJkTMAzqTnNYpyRyMMbElEnlgz
AJMxAGA0VF7kzAWc2pAiOBIxhlWrace1JTk9a1cX7Dv7SuPdbJDZufYJcJwuUKIB41pn+QrMFbmm
XsVkvo4Rs7WqCWhOF+k6SZ1ggxXj0OOtIajdEwF40U7cCk35iEzSC26i2zIb8FIPeEGgXosQni6K
zrHPXHiF5yqMy6I+yAhvbsJnwCeCmCRm+ckpmGCDnQNN+NVQuGitOrdON6aZmpEA6J9Rh6zFKhM7
oU7nqlR60+CfheSNMg8CYA+Fjq4VgDeGISWWgaXVVkpNmYqnLCYxMkJUWDLDmVYBh1wmFzTJ3YuE
OwDjH5zS8DdpTFyF+XOrF2fc6QnES53gcrOBN/GFC4qBkAPFKgqQS/RpvibY/gQmTXbNCR79Cjdz
gony6urhqhJqAHNUX5fPJ7Mi55EVF/3aaUiJ+KXXs5B2kca/0QgM+w4PzTOdPmpx4psWotSRhjBL
FzARicdYQt7CKlNauQs66NcU4zCQXON9Y1LYR+GDWEc0PZdOihUNsG2rImJjswNzaOTWbWsF4M3g
g3iNdk6aIShgIJMKhJUAzIdTztUAEOi5YgoAmqIpnW0tjAYcFkCCyYijPMXqh4wQBI+HTDFPRKkA
o+FKJqAuchiNeSEIwxcHHGYrfwGKhXFM4TwdTgUu/VdmJ8e51qYZq3Df/eYLEI+FKAwoiGiTFJzh
OwGkPG3qDH3hC9hVh14bjj2En1u5zskn/WyGHJQcpL8AVSiAEUht6KVcF+QapjWUHYk2h+K+8IWO
q4Mn5NKMD88AjwL22TRdPcesCECBB87hd3WYNTiOrpd2+NEBjH3kR+iOm+3y+QX8QU3O0xos7NGU
zvrEFbh13No05Rczx0BjDUOV5A97EjJwxneuGYCbPViZElOVD8F0c7FAQhYdBgAGTYnVADDuTLoT
svU3lAirVtnHm7dDmb2b1C7QIDgNQUYoG40g1LOBnhCPJ17qg7i5Sibg7BErcz3JAjrS4Ti9RMZY
8q3ycXOmVt76haZLvE8cQujrU0ceK2JT3WOeHhIloyviZPekVSPzX2GBF9ijwIO42OVjVSyY3ZtJ
X3BgNSr4tT1NPlmSb7K7l+PkfeOiI0OIaB4RZwfDMTB+SP0px/BIg6yuZ+jiBV45B1PwjLlET6Ho
k/Igp8GvmOMI3soB6Bi7kJ6Uqmc+DNsqaB/ibh0A8D/WDEAIQ8eiYSAnp+zQNpWgAYHaKhhJhRQq
MGwLrYYSI6kLR0KKwF9SlVid0ktBe1OIOOGZOLKNAAzhcWHNSWQankeqV/TEjKGSMGDckHNWSKpy
HnArhDmSYFeNDCxMzlydn4Wx9DiZHnRfDxx5S7TnUmdT9xRTfzQeOwVFUGOYF7M2nWdhWlRLvqnh
S2x882EY4EylAP93dV7suQiHEMn6GvxTBeucGX2QouZSj7lBRmU51dXV9PTTuGvnpc5OOBQeE2ZD
XwTpOOP3ifR9wKhlJlWJ4BiMF4SCViKuDspcWmgSBX58Gg/b3bl0UkgFQy3C5fTMY3MU8Mo1GAE4
x/emTwvFrNgtNas5LQdgJgT1p/En1grAn8agxDRmSdlUEj8+BaDT6NQn5PiLRzJhsdC0phXT67Sk
5FneVDK+mo5i6uvn86ZcTj6gVTENMyGn2IpEMqVxaG9QVf7IgPUOYWjBfEN0OUaAG3QK5MgRsSgL
fjwyNXP58pJPLMHDmNiwhyOZ4KK1MO93+EUKVPP45NR53F8uU+fPX52dnSFcjsLS52oo9Dy2yMNl
HhvTdPWQQi+pzJ6cBTmPI/Qk4BDngZN0YXJEXtPiLzT5XBwNJU4XxJpaUi/mOD0zKRdS2UjqG0+w
aguCvzro8biAEU1N6QR34nQvQrCoAZBH6sOhISnNkjeCeOEWXIMJWArAmy3hoCesNYkTqm2SAZcP
ykxAKDyJJOPOiG01PkjekqB70hRIKgZYWh0A4ymTPFwYKkkak9hhdXFDFNBWDsDW1kSTT14Kg6V4
vpN0Ti8RP/sGctLvl5IHUEjVHSVlwWMAwE/5lVS8sIcw7Vcm8joUsvKNqN8DLZmwBBfNXFenQ0IP
AsvP3lfcXcrGijlcUh4fpc0j4M18rcCaBxTFp8Ks9c9/nv5Mj9BArT+q1QDEWBFdSiFIw0CLj00V
pI441yOQvBkr4eB95RpMwFIAbjV4cOwk2kklXqgxF0APQorCZEL2vCm+Gu2Vz4RTYgwxA4ZbUBVa
ZYA5Cqm2hMhE+UooVFa2UApAWZ2EOxAyVArqZLlpj1UOP7+yTMklrxsWVzdyY/0wHIuEwwCATedl
f3UoCvoVR1CWgjY3TKmBIQ0HnAMz2mcKUudJg6tSAb0CWi5aUO1qWFBPP0aicgDA2e65ZldtIp0F
NLgA85p1pLUyAMEHebKp0yW0kda7mqBsQQ7AXCAXCrlvWjMAN0NDXNAQVklLrwhAWxjMr5AUBTSG
wrlUZDVOcC6ZDMWFOlOoUsh4VPFV+r1ep5A4yZeqP1b9qsCeUJBF/wWgQ19VwWsqqmajvN9fqlsE
26jSnWevN4x0F3jMg8CNt3qeKy14r9iDoeyVhB67QsHnuEAAaNZcTNNmNQmEtUkBMn9FQrY2AgB8
ublOaC2uSUjHZvNU+pvA7FGhAgMK/KAY0Ge4SPuYsVP6GDTSj8mzxvGACXo/nlgzAJMWfdCirQAL
W4azMPyxKhcocwHC+1WgJ+C0gN0oaag4TH0LrQ6AuYAzJAOfPCpeqvfKBVxmvZOr4DWB8znjU0Kv
kvar0CvX0JWe0WR5anvNFiSM0S8Nih60CodAtE2pJx8b0WHdfjHLzaQn6oSOyYqteWW4QuxAHR+0
b44hdqxPQT/mBOWFEbZvlotwsJL2vnbAVMHhyKrKg9YYo4WGlxPpBZGR5M7L6Z7HFE5wJpIIueNr
BuBGYF+x6NWpSqxqTjTgZItcxu3l3Ksw4YBf3xCR4yRuj3P51QEwAs8ZhFhCAv2vUPJVAXuQz1E0
nWBbMdD+V8jccFld04nS8mABfFQ5yHq62X0kP4PZfulJniakilxv+gx0mDWLDbjl3eASKtirMKZ3
IV3w8ePkvo+NcNl0h8TNINuwrtJRhF//57HudPGxEYIHiEcCQ1LFvSofhNGP1AM90nmfi9dUAeCI
bzH9OXGi153PgRPcyynL8SPe/NG1AvAmmMkLAwEr3KV8Kh5OROSaJh4OcV6dirPV7MBGDCGhMJ4c
wJMzrdIJNiYS8nU3Hn+xosqjHXIEeLJCMW/Uo6qkAC+Ye5sqdS0q7j4ww5TcQHhhKN0EcxLoqmX2
cZcESiolbNqpVMAA4O9MOv1NbEUjkb05q2+om07pUmxWp+AFKTlGfTPgb/YxB7PIgCBwtvtYs3SI
O+9cEYtIGdORTp/wFSsl7ciM6NNPXsXBD9J42pKOuLApEom9b9taAXgzmUMYrHDrsZAlZJSvdBE7
zOuwcUoA2qrjMZ4PSGkJYppZbCnT6gBoT8nwJz0NAugCVXuEsUgxDDVmlcKWfdykLMSvAN6dd8pn
timmSm6vn2hSN514bJyl+qFyr7dQONYs3m9pU3qAemk6+Z10RHld3faWNLQVU1IOEJffWuwebq9n
byvRINVXHm1JDld3phsWYAhiC72amjE4jzqBSqmyiH+jW915DIjb5qv0ZAIAVfzpkz3d0kTCK8Pp
iFXeQqwLJF402t+5ZgBuwTms6kq0RAEu7FYudfEwl7erOIZAmxgwqhqGdlrsTPdRvHghjs2tygt2
4sAxEX9GBfxK8RYV6ZHY16A+V1EBcl9QfQUMNgxRNPxPKmxxIjipF8aN76B3n74I5G1d6fQl82NF
UQ+YzZqZ9F39wG9UJ4JMxA7cOrbrPzQ3/wP8ByBv7x8YRvz5FoUav7E5q+ZqumtwUDqCeBRxHLn0
OhwFBqN2dacvWq3jOpwSTKiG4Ty64Ty2g1pTHKK+9BEQnoT2zw0V0unzj42NVe5oAnqhsbnPNxWA
lp2dw0ShO6voYQ8FYHGz/8eaAZgkM9gq+SBGm760wcLOxZNYRWBTVgxVBaANqAxolzjh2kjaA6o4
tyoEhmJ5MYqdkRbegKD0ZKiLlfK2aVH/VTJZW03WzmMTg4P9TESWckIG2NkJIxtoCgOHA7YMtZAR
hh2FtLowA0XzWalYMAtlhMPdp0Zb+vulYw0NdXSSY3Ti0ciLZ/B1GG8zDCPbDhcfI9hhAoQa1tnu
7oEOPMagdJCODjwCYe8nQ0X6gaEavsDrpyDNMQP44zGXTAGzxGuKw91dOEWiX34q5BO1KF4kr3d0
3dWdhoOYK5PJcTzHq5aAKnN49Owo8A/jLKmu7oI1K6/yghti9EYfXysAb7AQAFYwzPKZnKWktj3p
5bx55AGxCWRcy0IwB7RElLGAoSWpz+iMqwRgUkjiUXdIUoGExoPhEAFIs3IY0wTWVPhuUMd0ULlQ
sbxKUxSGc6GcIkIG893VjWP9GB8nzvi7iwm+DJUATz55wix6jZBBGDNbzVPD4jbd8t3VZEhgt/wY
3V3zJ3irr6iT1VtBMsTaOzXczY4yLGyKExLVdNAg+8u//Rv9S9N582O+cVJCwM6Eg1lv5ovdd50S
BD4KPRd6DneVCmD4vPnJauNwQAPyqsV2cJLJNWHXZcraJ79zAeh1jBnXDMCNBjJdsMJ9cseNFpk5
j4O87EbObkIAapQlk1iwRtLmJSZgPGABHiIZhZrFzUVWB0DGKsPUGxDTiCS9ZVPC6IQwkcgwGFfp
TBVrF3moKrnY0XHx1ZZXz7z66pkzLUzFISi7yJhKabAkTlzF8UhTk+NZnG5ASk5lBdM8tGZACg4m
+nXQIa0Fad4mm9Ha2fH973//4vcvTk32XbA+puEdJ+RdRypsvtVYzSPnL14cIgqPDnrFuZjCpEuc
IkaHyuBRirj5mDJ6hwjUjI2fvwifgTxKAvwohIdPnRKeNnqMvqzP+qTDXLWmEpyQBcfpoaGpMwtn
FhYmr05OT2d9vIJfIpZyGz3xo2sF4GbEH3CGlzsSFsLU52UtmehgGt05Z4wwIXGq8oLxck0Yy1AC
I0Lg5iWERIF4SLUaADq9Yk+Ugg8mKXs0aLcoJdsijjA4TilsEElUoQccD/X26WgnnE8ssnKwkX44
FvDYsX/8x388BvLyadKijqm1J61W3uwoYTPDIj04xJMkn0xCiqdh54mJy5cvw6zJl0dOY36OVgta
ifiAtZ6nvB0a6RDwDvB3sS6CnEwDHgknVh47NnKakGPgeUDlNhA1mMuJqDUI48fg+Gb4DDDnc+Rl
2Hlh4Sew4i7AQeZcNM9sZvU/1segE7R6yyv4IGPHcECjmXxwEBi6pFFUgnKBvNvtcW5bKwADhHW8
gg+SCpdpRZsuh1RIBIBVqsZJ/Y8AHm3AVlbOB20Eq6k4ta26XpAW88BokVTVSUqzyJbFTlinY/WA
rCiBxKYxf8oyqHADEDs8QYVAC6iY+qLhhZIGH83qieGdz38e92fow5pXPERFimZsWBO24uWpZBor
F/LLpHoRqvkqVs4SGPNCJppmgdHFoidyUjoA+TQOs3WZknQySx61CjslUlFWYqF5Q8ACedNaAXg0
TOdKVzDg8tDqKCtBod8TJt2yAJSbhDmoo0oRyhCpUwSOaVpVQapgatJJhk7hbCgJSSJFfkrRohhx
VCG8Zc5pq17WT4iM4UPI6qGxpecCSwyPCVNaGUMHlsBns2bZLdCUj33hBX4PWu5C+QIdQrEqNAuZ
sTKwuu6HJ5fUZZNDLOFgVQfOZiUDX2H0K44gxkGXF0zLHIT1JsEEJPIJlvAAcBp04jGd+cnOhl92
FYIWO7LAkwotW5UmOwjQwWjBx9cKwI0WDAOqV5GdIPdOVRGAOlZk/3qrtTdE5EwEYk9bGcPQcrtX
6geubecKx6k2MUxT+yHEclRNJaqa5W/xSi/ZIBHn9tq9awbgzWDAG/Ta1XTgMgDKLzUBHqxluuoN
qdeBaErbcUuApFJpVgU/WuO5KvgtB8bl74ry7xVORbWGO1PiX9qQOMsb8kYtgW1rBeCtevQmg6tR
SuzKyj4cTw0Foaxbc12CUNnLJmodaeLucgBUyfvRK1LDXKsyvqaDVFOj13hjSrUfApALhKJ2Q2bN
AAxgKaAhoAAgUWjLNKfR50lAIG0pMzP8aTTXqwqsfNdXcf+q7KFZ0yPB5quu8qHWrAm+tXSGqVLR
CLBwv3OtADwaBGpKjzYvAyDMT3DqVrbkhK5/DE4A/KzyVYdddY5TXc+qcAUwSngtA2CFJse3kZAW
WkgQuD16/ca1AnBjEIYMeQwiCymHbioOGl8RgUz9EScRlmCpfcsqrtArPENC0OQtCr8V1WGpelmj
vnvLi3BDaVwiYIx5tJ7H1wrArcEYDltjc924BBD8mAT8rQhAWHnHzEKMlS3GSGpLcFmNZtYmpfBs
b0H8qeQj7qsjjvszLnBvXdWHSgm/oHIJG+1BbfLoWgF4KxKQM3b8XAS6upHppVT/2UpiJzaB64t2
daMHQkK1PhLq95ldc0tm/np2hyXPtZxlo1KQRdr87Y0/G8xj4GgiwhkLeILaa3OC5QD8JWbbsBzf
CfNuIilCNOREznOW7wAeApNJxymaBfBCCwF1K+MJM7Pidtdc+5WJDzuISXhd3w1NZZKXCvnHvyBF
iODDLEAqZErZvTCZL75WAD6B6d6wIZUKeI0hTFnkcrgA5wjtVSpiBCIDp4KQ1GTCJmYdXWsxK0QS
T652mD7VfuVcI0ytn3CZrcwOfDtccyUCyQezMinRgyrNX8YyDH4CJKBCHhwN+bG1AvBmD5YwWfLe
SOoVMWWGgx7i3gDM+1OEp7lE5EUcS86J6y7Ar8FVd2xwcHv7YGPj6NmB0TNzfqucFfRtg0BOcPkl
kdD39nR0RWOdjgBx5li+k5TFBSwEgDetFYBbYTxD0ACNt3lMoL4SAhSGjAGYPZ43lRJEATWlU3CB
rEB7YvWd/HzDy1PDUHE0NDBwdmB44MyI/0mZZpCt21CBkNIBS2VIztIhCrDv0G9I5zM9zb7iF3yZ
tnMaM8L3TEb4Xt6OLvQDCxNIxH4ROXl+JnLrrRlhu2TlSn5W5koZEuw9PZdIFdjTT1PKjKepkHnZ
hLpAmmChGFpHSnCrSEA2KS8ZWF5YmY+4Kxvys4KwGiFZrZD8vSXGb4lv3i27bqzPQaxEAoIJpEIR
JoRbYkG7Rx/euFYA3qoNQhldigIjbgwkY/ZYsmzOLpdwu0PHOXEAENRI8FBu4Zro6CZll93DZ892
TDrEug8ZFw5KIhkMhzBPB3Xe/PHjx7GagXx5vcRJmRmPmyoKeXCzWVG/C3sd18EO2QpCaKmQ3aoP
6CzmkWqj55HOwwA8Ms4zTWduw+iNR3qOTE2dnwfGi2/2AfVUsdhLhR0D3lIuprWJ/NNV+KTHa9wV
fmHCH4d1jF4JWS6f2P4oUNUAfze1yq9iFrqA3d+GWaS0LhOc4G1rBWBMC2kQ7GY0fttrt4SjmfIK
Jlh5jcZeoXqChmetPr/rWOPAXcOFNAHgACy9fjIWRaYA6dJkMtrDmRwHQ2F48SK0Uvop+ITyy3fc
RMAJf2utgjMEGRXZhayEOzqzRwAT4qmvL4QQhAGlittF/v4FihysOiFfxvvGCfiAXWX+/PkpMr4L
EHj4sEj0c/gwcAUBewtQtpxfuEw4VxCC48IhJCAykaFQHCjEQHkN2OT5WraSoX65B4DBkCXzhdog
OezoU4k9OX3GeRjIbBdG2V9jIk4GwCcgDae1wBy4oCXmNlUqSEi4vcZeyQ0mCtDqc0y0nCVSAPwV
ho41kCFnWCzJWeVcYKaAJ5xxcsehhouxUVZTYtyaRfH08uQRboXrCP/zlCGtwvvo6IUGBjYsl8Iy
pdYLF2S4IXAcQShCgel5BCMRAjsQRN7iyMg4LZnqLZZo0uWAhad0/DhfKjoRA7iF8BvZoSrOTGVg
qS4M+MrTa2UIpHpPOBrdWNiR9IT1Ad+h13uEARBGIdy6VgDeBBOF4X9PppS/jHZamozR+VCvMgqj
8S21D7a1NIK0DAwXPFMjLizbNEvhaMH+M7ntYbcJCkMTx0U2VLFka/WIs60OjLpSrHP0Gis3RJAi
SgUxmS4gO+QYeeYJ/MYXhZGZlxeInCeywBinRgT8iQrvgnAo8ZBUzQhClj8l6ETBP5HHh4LuOLVX
jq+o6EC/KdDXK/Sx0hUgJMeg8Cdk0WRqWqacKeh6K03OQHMcbOYoWsMe0heh37pWAN6qjoLz4bQp
q71IoFvFxe2eb4f6jHJvRGN1tEOvIPSKDjZC58LUjAODMA5aKy7BDw6RN9q9cQAeEOEiIEw6Agvn
tVpACVNCwRlZTtFWIlJxKnYVU0KjV6R6VVbBSi6rcH0pFSkRo3F+/j3zVGaRGo0oP+UkzSNHiCqc
pVtNUyF8pivNQKl0cyXnrJKbRonF4nS8RUYgJaFjfqQ+/TVKCdMJ9TzcdJCk1PnPHBzy/203rhGA
N4bjuSyWOJeVM+siMJfXG4h55UxWGp8L4Lcd+vQHRwcuzmd9lDSPdSoI+g8nWgY83gg8u62tqHR4
okJllYMy/SRflUn0m5OrR53ym04nqlD2T1y/xSPIDiZ/WdhDJ9ujsjnAk//FH8kCCBT0JhlrKi5P
pU8IW/rpvxWFKzkNTnlFKqh07nURwr3H2SQqAVu1KAz5JxE2Y0gG/0FLBjzb+fitmAO+edu2NQLw
JlQlfBn8uHhMrwUvOxhNkcpDij7e8eFBQF9d+7mOgYvTZtJXQMcWkEYDij5wkFPumBvmx+LiphOr
9/Hz5IwBaTgwPl4BWbAkULskkzVsxIY6BUqmuJb8WXhBeQast4nEKry1C2MFSZLARkAWAap4Zm5x
qHbJp3dXmdxNh+DJib/civlV0o+BShxNZGBzZfomdopS1EYYJy41XLOOa49FTxo4vrxv25qEAfCJ
vIkqBinxa4NlMqDXWqCpVh8wUeJWsvSOLQL6gFdiYqjjYqTVis0qQv+LoP3AP9ZFknb3K8S2EpBN
ON90ML8IY0geOm0dvzJ+XUFkP4ZZe7m0YVjxnf4fFjawS5tVOFKpyGa+1yaecqGvi3+rtmfp+8p/
Wek0VxTKTWyXPpLy4137hyud3iI1vpJ+V/XzLzy6b98a8UcBuG/rO522mx6n8sRPfwpUvT/d9tcW
j14N/bVai5Gn4X90e81zE4OAvvZzQx1f+QPP8gKk+oCYfoRAW6VxGqN2YwJrYlrJ2svsSi4X93pK
unjfEkI6iS3kmcZra8C+YvgBnDIt6TKGF0jEj7Yasx/Jy7K/Ci/TI67q7fEMajpD4WfxJzhnvbgz
notBz/5gKT+ocBDyOejH1bJtpBZqSdTYJEm+qdkL4p+ef/DBNUNPDsBN2278P5f84UPPq8mbByO8
lSgwwJV1CRhHQPX1t1y82qujldAaxgFvFbK+GhOQNMRBoQL4qOaj5oUulLSTpwe87XtQ4ODae7Rq
mWiF37TyF7T33IP/7tHi1mwPxW7kr/eIf9XSf8pDs+207Hv57mRPuK73PAhCDvXgg8/DP/K+TMim
8CrdWi3eJLW4hVZb4W1XEi19C3FXrfKjasVPSD+4lv0Iglv96HlxS+FzCJ+05HOqxYPcc8+3HtSq
v/Ug/McOBR/rW996/kEiz9/zYGUhGo/KttdLNlR5/VHSo672REiLB+DKyjvm6reD09Ey9BXgkpV1
Y6vkjcCIvoiJxDFFcxcnm8McX/qQ3XPP83fTz/DDe++9d9++e++9WxD8TfyZ/PTCl1+4+1741Hfj
Lvfeve9R+IX85Vt3y+RecrhH4a+4xb37Xrr37pcevReOLx6L/nTvS7Az/HzvD/fdzV4hX+hlhT+I
lxX/Dr88+ij8KBM84W30JXgf2A8OCO/+6L3SjcHf5Od29wvfI98efPBupcBW33rhwW+R09v3Q/x8
d7NdvwefZB85A/L7t75xN57xvn3spL/3Arl2+OO3Hn303h9ug+tItmRn8dK9wnWFve793oP0I5NL
KX4IBBD9LNtwV/a5RHn94HWtANz3PQK/aNbKU7vO7HABz932xjOXx+/gKpbkIxCzxvnpLK1GFUOA
YPTBiFTU9vd8Cy/2tnVZlxUAuO+FL6NWRvjRSj9AX/32wXPnFqsTOEBhznhflob4xMwvZ4oYY0EA
n2H/PQ/+6771q70uNQBw3x7Q0o/+67uyPHVrAX7tg+cmRp6ZOiL55OSbl9Z80J/tTXb4GrbHhGqQ
LVs+seGDP/rRwV/8Yu/dP1y/0OtSIwB3794DX9//RzryzArZtonFJXOvN2TX1yboC+7f9aN/ffTR
R3+454Fbfr1+jdeldgDet3f3vm3/1/e/z0dKCszFyatFM599xauvXfbvOrj3i4e+CEDe8+z6qrsu
qwHga7v37t626f1/dCCVjmPk3FPjrXzIa18l+PYQuW9NrvpLu3crfv/1Q+TboUMvoZFw6Nk9DzyE
P23bs4dtcOgQMR8OsV/37H6AGRSH9hx64JaSp2w32wtO84E9t+w59P+G18hLr7H9DxFn96H7cOOH
Htjz7KE9r7E9fi3YKfc9e4v0AQ/t3s02+PWhBw49q7Ro9hx6aJ9wMg8cuk88ZZCH4BXxKM/u3iPf
Ed53z32H3iv+vueh/4KHeOAQ/WXbtvfe951bDn3nEJ7Svvu+89ChBx4ibyG9GznXQw+RM7vloZee
ve/X5O8PHNrzwHce+C9vQQAe2v3Avvf+04nTx9pdjpGnniq2ZkNeDwu26oMwXVp/ZFrUhXYgH1Vi
c/+BvbsReg8demiNJ7V7Fx5ur/TCnv36A+Sb4SD5th/fDyB6aP9+BrRderx7B/cT3H4I9z9Abudu
3Hb/gT2lB99Nd4Kf4P9D2w7tgi/b9u3avwtu0gO7foPv9tL+XT/ftu0A+Wh6+jzA0Q7SH8gnPkBf
3XcQD0L/sGu/eHT2duQFegJ76XUSIffQfmnHPfhGu6QdHyCfUS+9cNCAF2Tvb/Dg9+l3sTMDgf0P
kI0PkCsgXroDv9l1n7gb2WD/a3glxb3eYgDcs3v3vls+UVxcmHAtuUbmPV6TV681UGQdOLj3g/+8
YXMWMBhkH8Dj7uuzy1Xf7kN7HtpzaN/P177sAs72H9glv/i7IdsAt3CvwXCA3v0DIADzQ3o9AyCF
yAHyFf6+68Auw3686bsNsK3eIF3uQ/sNu4SDH9gFP+zadXDftv+yH4//3v0GfH2v3rBrG7nL8FkO
7tq1SzyXA2DePkBPCM4QThNf3ncATvfAfsMB/OTs6Htkp46fhZ7MQdzwwAHxCu3BD0IfqmfJZzbs
v0/2N3xn6Roc0BIkGQy7AEYIQDgz3Ok2eHkXvuuug+QMxUt3wIBHZgA07IeDwTs/e2DXAXJ59r7F
AHgLaK/3fmL8xMgI9JH3Gt0kqwSXC5XafXsPHtx78IDeE8oCDRfB23540oMemozahRs99OtNr1v8
8oBh1yFyt56V3UV8ZPfTpxx+E9AkA+AeAYAAI7i6Pz9AwYpY2k12Ew5+kOii/Xtk+6Hm2kMUKm65
i77NA3iXqfJh+uIh+Kzkfm77Im5x30EC1L0EXfftN+wWNPEB7UEZAGHLB+jJHNQeUD5p+l3Cp4FD
wac9KKlqAGDpVdnLlOhe2GcX04pM75L3xhtA3vogOxUE4l4GQNk779d/5y1nA4Lxt/uTk/OT4+Y+
Nwx0gcfo4N4PPYBX43/ZfXDXgYNUxwch2w6oZL8B+siqe+j/tw/spVtu2ffefbfc8tChZx966JZ9
t9x36NChPc/+Gv4dOvTsoWfBVIHvzx66D+ShBx544KX7mLz0wH3wHxpie/ZJqMI33rdfUoFwF3ft
f2i3/qAAwN17D+4tAeBukF24yxcpPu/T6z/EALhXBkCGuF0USPAmDzAAPoA3HbTlawALsv0hAYAH
hbsHN5McT4D0Q+Rgu+h50q12wZvuYQeXAIinvI9ssnvv3t2VACj7sCIAYdPdh8oAeHD//g/tKQPg
QTgweQQBgPDsUQDiAyIAcNdu8WD7RQWNZuZ9t+D9wFvy0gMPwR2hd+cQ3j9y6/bgj7++79ew5a8P
3Qd3+c8AwGf3HtwNCs4D/3v0t/3oR7v3CCvBnr24ZuwXV9qDB/aihieqD1Zd+CAPPHvfHvjwe0FL
EjkgE9T6u2qW3eKl339IhhF2F/ca4BSFu4knsIveJRGAesFm2ksxAn97li7H8tX8vv37/1dpQUMA
HmIAhBX9FrDq9LsP6ilgn2V3ebegLeGW/t/ZDkynEs3D7ifF/S49Lg67ni0B4Ev78RgHDYKpJn5S
YQner99TBkCUD5UAEFZUgPGhUgCSbffSJRg+L3l/UMb7AcQMgDK7T3wvsHz313Bj2D3EG4p3dffr
DsDdcB6w9hw8uPulB/a9JP3tO7DuAqL2799PDemDexGLpOYDwfe/CH7evmcBhIfgaXoIXZAHQJmR
34jQ74f27Cn9/aGHhNeFPz4kXfo9ZQDcBcvf/gOiOtlLFYlcAyL6iR5hSuoWPUIFAEgNO+Fk91N0
HxA1oLAEv0SW2P8C+Nm1W64B94jKiZlse4UlmCk/9ne6LMLNBzNQ7vOQLe9jGnDXXrkGPCS5A/v1
D5UBED7Q3j2lGtCw9zVQbeUacC/TgAY0DDfRk3sAr5SeaUA42u4SAH5nNxXx7uCtuA+/sR9Qdt+H
v913aM99wj19vQG4b++P9sIblLkCRKch+gGAEF5B1UeDzAf3PvDntAr27SLXbI/MlMebCw7A7r2G
Mhtwn9IG/CJ5cTfByK5NBI37dsl8kG30l0PsJuxT2ICo80BL7WULLL3L0nNwkC0DewRY7SVbUEuQ
AQSO95BeciXELck2pTYgQPw7NH7EFnC42yvYgOhToEW8X2EcMBuQbnWIPRFojoIhTQEoe+f/df/+
PW/tXDBefFxVdx8kqygADuxAUmpGbL4/+zmB1gKTZr9BbsnvAijt3yMCcDc1eQBre3cTlSL3gg+S
V+krqA53Kx1qWGd372d3TglA1HmwLL6XgmYPg5fwZvBg7H7o0H3kZsMJ7QaTgBwXnHY44gHq6KJO
ZIgUT13c8iBaYnv3HlLYgKLnf0A4ZwGAuO195RqQOOO7SgB4kBmXaAOCV/QQAyC4RnrRBhR0L1sE
3sIAfACvEtj5EH5B1b5rPwHfrr2736CTgjgI/CcL3iGMDsHb71UfYEEZ0MW7cZnFn3B1oz7oAeYP
kP1/QfbUYsBCu0ta4ADZeHB6D/YJapZ4r6C79u2Dt9nNDMxdBBgku3hAXNr3aiE6Q0+BhSp3k22o
Wtlv+NC21+TPzl5Sr0q3PEiOJYHskCwmuJuc1kHZEkw+pPTCLjXRgOjlPrtfyzSgVgAglpji6R1Q
w993aQ8IHwnefq/0zoLnf99bGYCv4bN03wP4+IF5QNbd/aj53si0Gjq5crQ/wH7b86+7yW9E9mDw
iMg+3INE/ZjNhPs/JO0B1oTMaLhFdvB9gj7ajdvfJ7wNNTDx677d9C1gaf/i3bvpEfe+F/6GIiiS
QxinoukWclq7/3WvzJKRtqQ/S1rtkPyq7lF+ZvoOsld2/6v0CXf/KwuMC99xU/Lzh3Ar8qH37WWb
7pHeeQ/7zG/hJRhvHQZE/newRw5iWB9DzG+hsNG6vJ1zwfC4H9z9EH0awfPdjyHm9Uu0Lm8QAF/7
IvEwfr4bjT5cdA+tX551ecMAeB86Sbcc2guRvl271hXfuryhAIRkBtQSoNG3vuquyxsOQDD9MOYC
4Nu9Dr51eYMB+NpDEGyBeoMDu7+4fjXW5Y0HIMLv4ME961diXd4U+f8DlP+CQpHcl7wAAAAASUVO
RK5CYII=
B64
b64 icone.png <<'B64'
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
B64
b64 boostpah.pt-br.lmo <<'B64'
RmlsYWRlc2xpZ2FkbwAAAGxpZ2FkbwAAc2VtIGxpbWl0ZQAAYXV0b23DoXRpY28AJWQgZGUgJWRD
b25maWd1cmHDp8OjbyBhdXRvbcOhdGljYQAAQSBhw6fDo28gZmFsaG91AENvbmZpZ3VyYXIgbyBR
b1NTw7MgbyBQaW5nIEZpbHRlcgAAAEFwYXJlbGhvcwAAAE1vZGVsYWRvcgAAAE1lZGluZG/igKYA
AENvbmNsdcOtZG8AAGZhbGhvdQAASm9nb3MAAABmb3JhIGRhIHJlZGUgYWdvcmEAAENsYXNzZQAA
UHJvdG9jb2xvAAAAT3JpZ2VtAABQb3J0YSBvcmlnLgBEZXN0aW5vAFBvcnRhIGRlc3QuAFRheGFw
YWNvdGVzL3MAAABDb25leMO1ZXMAAABhcGFyZWxobyBkZSBqb2dvIGNvbmZpZ3VyYWRvU2Vydmlk
b3JlcwAASm9nb2Fnb3JhAAAAUm9kYXIgY29uZmlndXJhw6fDo28gYXV0b23DoXRpY2FzaW0AbsOj
b21vZGVsYWRvcgAAAEF0dWFsaXphciBhZ29yYQBhdHVhbGl6YcOnw6NvIGRpc3BvbsOtdmVsAAAA
YXR1YWxpemFkbwAAUmVjYXJyZWdhcgAAQXZhbsOnYWRvAAAAZmVpdG8AAABNYW51dGVuw6fDo29G
aWxhIHJhaXogbmEgV0FOR2FuY2hvIGRlIGRvd25sb2FkIChpbmdyZXNzIG91IGNsc2FjdCkAAERp
c3Bvc2l0aXZvIGRlIGRvd25sb2FkIHByZXNlbnRlUmVzdGF1cmHDp8OjbyBEU0NQIChjdGluZm8p
AFRhYmVsYSBuZnRhYmxlcyBjYXJyZWdhZGEAAABTZXJ2acOnbyBwcm9jZCBpbnN0YWxhZG9HYW5j
aG8gaG90cGx1ZyAoaWZ1cCkAAABUcsOhZmVnbyBkZSBqb2dvIG5vcyDDumx0aW1vcyAlZCBtaW51
dG9zLCBwaWNvICVzAAAAVmlzw6NvIGdlcmFsTW9kZWxhZG9yIGxpZ2Fkb01vZGVsYWRvciBkZXNs
aWdhZG8g4oCUIFBpbmcgRmlsdGVyIHRhbWLDqW0ATsOjbyBmb2kgcG9zc8OtdmVsIHBhcmFyTGlt
aXRhciBhIGxpbmhh4oCmAABSZWluaWNpYXIAAABNb2RlbGFkb3IgcmVpbmljaWFkb1JlY2FycmVn
YXIgcmVncmFzAAAAUmVncmFzIG5mdCByZWNhcnJlZ2FkYXMAQ29uZmlndXJhw6fDtWVzAFBhaW5l
bAAAVHLDoWZlZ28gZGUgam9nb21vZGVsYWRvciBkZXNsaWdhZG8AbWVkaW5kb+KApgAAZmlsYUVG
IGNhaSBhcXVpIMK3IGxpbWl0ZSAlc0F0cmFzbyBtw6lkaW8AAABhbHZvUGljbyDCtyBlc3BhcnNv
AFBlcmRhcyDCtyBFQ04AAAAlZCBlc3BhcnNvcyDCtyAlZCBlbSBtYXNzYQAARW52aWFkbwBwYWNv
dGVzAHNlbSBjbGFzc2UgZGUgam9nbyAoMToxMCkAAABBdHJhc28AAG3DqWRpYSBkZSAlZCBtaW5F
bXByZXN0YWRvIMK3IHRvbWFkb0ZhdGlhIGVtIHRlbXBvIHJlYWwAZW52aWFkbwBQZXJkYXMgwrcg
ZXhjZXNzb3MAAHRheGEgJXMgwrcgcHJpby4gMAAAdGVtcG8gcmVhbCAlcwAAAHJhamFkYSAlcyAv
ICVzAABXQU4gZGlmZXJlbnRlOiBhanVzdGUgAAAsIGEgbGluaGEgZXN0w6EgZW0gAERlc2xpZ2Fy
IGVzdMOhIGRlc2xpZ2FkbyDigJQgcmVpbmljaWUgbyBtb2RlbGFkb3IAAABFc3RlcyBhanVzdGVz
IGZvcmFtIGZlaXRvcyBlbSBvdXRybyBlcXVpcGFtZW50by4gAAAAUHJlY2lzYSBkZSBhdGVuw6fD
o29Fc3RhZG8AAEluZm9ybWUgYSB2ZWxvY2lkYWRlIGRhIGxpbmhhIGUgbGlndWUgbyBtb2RlbGFk
b3IAAABFc2NvbGhhIHNldSBjb25zb2xlIG91IFBDIGRlIGpvZ28AAABDb21lw6dhckpvZ2FuZG8g
YWdvcmEAAABNYXBhUGluZyBGaWx0ZXIgZGVzbGlnYWRvAAAAUHJvY3VyYW5kbyBwYXJ0aWRh4oCm
AAAAQWd1YXJkYW5kbyB1bWEgcGFydGlkYQAAJWQgc2Vydmlkb3IoZXMpIGF2YWxpYWRvcyBuZXN0
YSBzZXNzw6NvLkFicmEgdW0gam9nbzogbyBzZXJ2aWRvciBhcGFyZWNlIGFxdWkuAABMb2NhbCBk
ZXNjb25oZWNpZG8AAE5vdGEgJXMAbWVkaWRvAABlc3RpbWFkb3Zhcmlhw6fDo28AAG5vdGFzZW0g
bGltaXRlAABTw7MgUGluZyBGaWx0ZXIgwrcgYXMgZHVhcyB0YXhhcyBlbSAwAAAARnVuY2lvbmFu
ZG8AbmFkYSBsaW1pdGFkbwAAAExpZ2FkbywgbWFzIHBhcmFkbyDigJQgUmVpbmljaWUARGVzbGln
YWRvAAAARGVzbGlnYWRvIOKAlCBmYWx0YSAlcwAAdW0gYXBhcmVsaG8gZGUgam9nbyBlIHN1YSBj
YXNhAAB1bSBhcGFyZWxobyBkZSBqb2dvAHN1YSBjYXNhQXJtYWRvIOKAlCByb2RhIHF1YW5kbyBv
IG1vZGVsYWRvciBsaWdhckVtIHBhcnRpZGEAAFByb2N1cmFuZG8gcGFydGlkYQAAT2JzZXJ2YW5k
bwAAZGUgJXMgTWJwcwAAQ29uZXjDtWVzIGRlIGpvZ28AAABGaWxhIGRlIGpvZ29Fc3RhdMOtc3Rp
Y2FzAAAAc2VtIHNpbmFsIHJlY2VudGUAAABBcGFyZWxob3MgZGUgam9nbwAAAG5lbmh1bSBlc2Nv
bGhpZG8lZCBwZXJtaXRpZG9zIC8gJWQgYmxvcXVlYWRvcwAAAGNhc2EgZGVmaW5pZGEAAABjYXNh
IG7Do28gZGVmaW5pZGEAACVkIHNlbXByZSBwZXJtaXRpZG9zLCAlZCBzZW1wcmUgYmxvcXVlYWRv
cwAAbsOjbyB2ZXJpZmljYWRvAHZlcmlmaWNhw6fDo28gYXV0b23DoXRpY2EgZGVzbGlnYWRhAFNh
w7pkZSBlIGF0dWFsaXphw6fDtWVzAFNhw7pkZQAAJWQgcHJvYmxlbWEocykAAHR1ZG8gY2VydG8A
AEF0dWFsaXphw6fDtWVzAABBdHVhbGl6YXIAAABGaWxhIHJhaXoAAABMaWdhZG8AAFJlZ3JhcyBu
ZnQAAEFkYXB0YXRpdm8AAExpbmhhAAAAQWp1c3RlcwBQYWNvdGVzAGF0csOhcwAAUGFyYWRvAABh
dGl2YWRvAGRlc2F0aXZhZG8AAG5lbmh1bQAAUGFkcsOjbwBBZ3VhcmRhbmRvIHBhY290ZXMgZGUg
dW1hIHBhcnRpZGEuAABsaW1pdGUAAGxhdMOqbmNpYQAAAHBhY290ZXMvcwAAAHBlcm1pdGlkb3MA
AGJsb3F1ZWFkb3MAAHNlbXByZSBwZXJtaXRpZG9zZW1wcmUgYmxvcXVlYWRvZW0gbWVtw7NyaWEA
cmV0aWRvAABzZXJpYSBibG9xdWVhZG8AbyBtb2RlbGFkb3IgbsOjbyBpbmljaW91IC0gdmVqYSBN
YW51dGVuw6fDo28g4oaSIEVzdGFkbwBPIGJhY2t1cCBmYWxob3UAQSByZXN0YXVyYcOnw6NvIGZh
bGhvdQAAbsOjbyDDqSB1bSBhcnF1aXZvIGRlIGFqdXN0ZXMgZG8gQW5kLU9TAFJlc3RhdXJhciBh
anVzdGVzAAAAQ29uZmVyaW5kbyBlIHNhbHZhbmRvIG9zIGFqdXN0ZXNSZWluaWNpYW5kbyBvIEFu
ZC1PU2JhY2t1cCBhbnRpZ286IGJhaXhlIHVtIG5vdm9BdHVhbGl6YcOnw6NvIGRvIEFuZC1PUyBk
aXNwb27DrXZlbABUZXN0YW5kbzogZGlzdMOibmNpYSDiiaQgJWQga20AAERpc3TDom5jaWEg4omk
ICVkIGttVGVzdGFuZG86IGJsb3F1ZWFyaWEgc2Vydmlkb3JlcyBhbMOpbSBkZSAlZCBrbQAAQmxv
cXVlYW5kbyBzZXJ2aWRvcmVzIGFsw6ltIGRlICVkIGttVGVzdGFuZG86IHBpbmcg4omkICVkIG1z
VGVzdGFuZG86IGJsb3F1ZWFyaWEgc2Vydmlkb3JlcyBhY2ltYSBkZSAlZCBtcwAAQmxvcXVlYW5k
byBzZXJ2aWRvcmVzIGFjaW1hIGRlICVkIG1zU8OzIG9ic2VydmFyU8OzIG9ic2VydmFuZG8sIHNl
bSBsaW1pdGUgZGUgcGluZwAARmFsaGEgYW8gZmFsYXIgY29tIG8gQW5kLU9TOiAAAABuw6NvIMOp
IHBvcnRhIG91IGZhaXhhIGVudHJlIDEgZSA2NTUzNQAAQW8gdml2bwBTaXN0ZW1hAE5hZGEgw6kg
bGltaXRhZG86IGFzIGR1YXMgdGF4YXMgc8OjbyAwAABOYWRhIMOpIGxpbWl0YWRvIGUgbyBQaW5n
IEZpbHRlciBlc3TDoSBkZXNsaWdhZG9Nb2RlbGFuZG8AAABMSUdBRE8AAERFU0xJR0FETwAAAGVt
IHBhcnRpZGEAAEjDoSB0csOhZmVnbyBkZSBqb2dvIGFnb3JhAABwcm9jdXJhbmRvIHBhcnRpZGEA
AENvbnNvbGUgb25saW5lIOKAlCBhZ3VhcmRhbmRvIHRyw6FmZWdvIGRlIGpvZ28AAHBhcmFkbwAA
U2VtIHRyw6FmZWdvIGRlIGpvZ29SZWluaWNpYXIgbyBQaW5nIEZpbHRlcgBQaW5nIEZpbHRlciBy
ZWluaWNpYWRvAABOb3ZvIGpvZ28AAABMaW1wYXIgbWVtw7NyaWEARXNjb2xoYSB1bSBhcGFyZWxo
byBkZSBqb2dvIGUgbWFycXVlIHN1YSBjYXNhIGFudGVzAExpZ3VlIG8gUGluZyBGaWx0ZXIgYW50
ZXMAAABNb2RvIGUgbGltaXRlAAAAVGF4YSBsaW1pdGFkYQAAAEluaWNpYXIAUGFyYXIAAABBdGl2
YWRvAERlc2F0aXZhZG8AAEF0aXZlIGFudGVzAErDoSBlc3TDoSByb2RhbmRvAAAAU8OzIHJlY3Jp
YSBhcyByZWdyYXMgbmZ0TsOjbyBlc3TDoSByb2RhbmRvAABOb3RhcG9udG9zAABlbmdhc2dvc2pv
Z2FuZG8gYWdvcmEAAABjb25lY3RhZG8gYWdvcmEAZml4YWRvIMOgIG3Do28AAGZvcmEgZG8gam9n
byBhdMOpIG8gcGluZyBkZWxlIHNlciBhdmFsaWFkbwAAdW0gbW9kbyBlc3TDoSBlbSB0ZXN0ZTog
bmFkYSDDqSBibG9xdWVhZG8AAABleHBpcmEgZW0AAABSZXN1bHRhZG8AAABtZWRpZG8gKHBpbmcg
SUNNUCkAAG1lZGlkbyAodGVtcG8gZGUgY29uZXjDo28pAABlc3RpbWFkbyBwb3IgdW0gc2Vydmlk
b3IgbWVkaWRvIG5hIG1lc21hIC8yNGVzdGltYWRvIHBvciB1bSBzZXJ2aWRvciBtZWRpZG8gcHLD
s3hpbW9lc3RpbWFkbyBwZWxhIGRpc3TDom5jaWFtZWRpbmRvAGVzdGltYWRvbmVuaHVtIGFpbmRh
ZGEgc3VhIGNhc2EAbG9jYWwgZHV2aWRvc286IG8gcGluZyBpbmRpY2EgcXVlIGVzdMOhIGEgYXTD
qQAATG9jYWwAAABhdmFsaWFkb3Bpb3JhbyB2aXZvAFZhcmlhw6fDo28AAGZhbGhhcyBlbSBwYXJ0
aWRhcyBhdmFsaWFkYXNmYWxoYXMAAGEgbWFpb3IARW5nYXNnb3Ntw6lkaWEgYXZhbGlhZGEAUGFj
b3RlcyBwb3Igc2VndW5kbwB0cmVjaG9zAGFpbmRhIHNlbSBub3RhAAB2aXN0byBwb3Igw7psdGlt
bwAAAEpvZ2FkbwAATW9kb0ZhbGhhIGFvIHRyb2NhciBkZSBtb2RvACVzOiAlZCBwYXJhICVkAABB
dmFsaWEgb3Mgc2Vydmlkb3JlcyBuZXN0ZSBtb2RvIHNlbSBibG9xdWVhciBuYWRhAAAAVGVzdGFy
IGFudGVzVGVzdGFuZG86IG5hZGEgw6kgYmxvcXVlYWRvLkJsb3F1ZWFyaWEgJWQgc2Vydmlkb3Jl
cy4AAABBdMOpIGFnb3JhIG7Do28gYmxvcXVlYXJpYSBuZW5odW0uAABFbSB1c28gYWdvcmE6ICVz
SsOhIGJsb3F1ZWlhIG5lc3RlIG1vZG8sIGluY2x1c2l2ZSBvcyBzZXJ2aWRvcmVzIGVtIHVzbwBC
bG9xdWVhciBhZ29yYQAAVm9sdGFyIGFvIHF1ZSB2YWxpYSBhbnRlcyBkbyB0ZXN0ZQAAUGFyYXIg
byB0ZXN0ZQAAAE1lZGUgc2V1IHBpbmcgYmFzZSBlIGRlZmluZSBvIGxpbWl0ZXBpbmcgYmFzZSAr
ICVkIG1zAAAAQmxvcXVlYXIgc2Vydmlkb3JlcyBhY2ltYSBkZSAlZCBtcwAAQmxvcXVlYXIgc2Vy
dmlkb3JlcyBhY2ltYSBkZSB1bSBsaW1pdGUgZGUgcGluZwAAQ29tcGV0aXRpdm8ATGltaXRlIGRl
IHBpbmcAAERpc3TDom5jaWEAAEJsb3F1ZWFyIHNlcnZpZG9yZXMgYWzDqW0gZGUgJWQga20AAFJh
aW9EZWZpbmlyIG5vIG1hcGEAQWNoYSBlIGF2YWxpYSBzZXJ2aWRvcmVzLCBzZW0gbGltaXRlIGRl
IHBpbmdBcGFyZWxob3MgZGUgam9nbyBvYnNlcnZhZG9zQWx0ZXJhcgBNYXJxdWUgc2V1cyBhcGFy
ZWxob3MgZGUgam9nbwAAAEFudGVzLCBtYXJxdWUgdW0gYXBhcmVsaG8gY29tbyBKb2dvcyBlbSBB
cGFyZWxob3MgZSBwb3J0YXMAAFN1YSBjYXNhIG5vIG1hcGFDYXNhIGRlZmluaWRhAAAATWFycXVl
IHN1YSBjYXNhIG5vIG1hcGEAUHJvbnRvOiBwb2RlIGxpZ2FyLgBQcm9udG86IGxpZ3VlIGFjaW1h
LkNvbWXDp2EgY29tOiAlcy5MaWdhciBvIFBpbmcgRmlsdGVyAE1hcnF1ZSB1bSBhcGFyZWxobyBk
ZSBqb2dvIGUgc3VhIGNhc2EgYW50ZXMAQ29uZmlndXJhciBvIFBpbmcgRmlsdGVyU8OzIG8gUGlu
ZyBGaWx0ZXI6IG5hZGEgw6kgbGltaXRhZG8ATyBtb2RlbGFkb3IgbsOjbyBlc3TDoSByb2RhbmRv
AABPIG1vZGVsYWRvciBlc3TDoSBkZXNsaWdhZG8ATGlndWUgbyBtb2RlbGFkb3IgcGFyYSB2ZXIg
YXMgdGF4YXMgYW8gdml2by5TaXR1YcOnw6NvAABTZXJ2aWRvclZpc3RvIHBvciDDumx0aW1vAAAA
RGVzYWZpeGFyICh2b2x0YSBhIGF2YWxpYXIgcG9yIHBpbmcgb3UgZGlzdMOibmNpYSkAAENvbmhl
Y2lkbyBkYSBtZW3Ds3JpYSwgbWFzIHNlbSByZWdyYSBhZ29yYQAARm9yYSBkbyBqb2dvIGF0w6kg
byBwaW5nIGRlbGUgc2VyIGF2YWxpYWRvAABOw6NvIGJsb3F1ZWFkbzogdW0gbW9kbyBlc3TDoSBl
bSB0ZXN0ZQAARm9yYSBkbyByYWlvLCBsaWJlcmFkbyBwZWxvIHBpbmcgY2F0Y2gAAGxvY2FsPwAA
YWluZGEgbsOjbyB2aXN0b2FpbmRhIG7Do28gbG9jYWxpemFkbwAAAEpvZ2FuZG8gbmVzdGUgc2Vy
dmlkb3IgYWdvcmFDb25lY3RhZG8gYWdvcmEAU2Vydmlkb3IgSVB2NgAAAEEgcGFydGlyIGRhIHN1
YSBjYXNhQWluZGEgbsOjbyBtZWRpZG8AAABFc3RpbWFkbyBwb3Igc2Vydmlkb3JlcyBwcsOzeGlt
b3MsIGFpbmRhIG7Do28gbWVkaWRvQWluZGEgbsOjbyBqb2dhZG8AAABQZXJtaXRpclNlbXByZSBw
ZXJtaXRpcgBCbG9xdWVhclNlbXByZSBibG9xdWVhcgBFc3F1ZWNlciBlc3RlIHNlcnZpZG9yAABO
b3RhICVkAG5lbmh1bSBtYXJjYWRvAABtYWlzKHBpbmcgYmFzZSAlZCArICVkKQBQYXJ0aWRhAE1l
bGhvciBjb25leMOjbyBhdmFsaWFkYW1lbGhvcgAATWVkaWRvIGFvIHZpdm87IGdhbmhhIG5vdGEg
ZGVwb2lzIGRlIGpvZ2FyIHVtIHRlbXBvAHBlbmRlbnRlUGFjb3RlcyBhbyB2aXZvAE3DqWRpYSBk
ZSBwYWNvdGVzIG5hcyBzZXNzw7VlcyBhdmFsaWFkYXMgYW8gdml2b0Fmcm91eGFyIG8gbGltaXRl
IHBhcmEgJWQgbXNBZnJvdXhhciBvIFBpbmcgQ2F0Y2ggcGFyYSAlZCBtc0F1bWVudGFyIG8gcmFp
byBwYXJhICVkIGttAABlbmdhc2dvc2VtICVkIHRyZWNobyhzKSBhdmFsaWFkb3MAAADDmmx0aW1h
IHBhcnRpZGEgJXMgZW0gJXMlczogJXMsIG5vdGEgJXMuQXJtYWRvOiByb2RhIHF1YW5kbyBvIEFu
ZC1PUyBsaWdhcgAAVGVzdGFuZG86IG5hZGEgYmxvcXVlYWRvIGFpbmRhAABBcGFyZWxob3Mgb2Jz
ZXJ2YWRvc1NlbXByZSBwZXJtaXRpciAvIGJsb3F1ZWFyAAAlZCBzZXJ2aWRvcihlcykgbmFzIGxp
c3RhcwAATmVuaHVtIG5hcyBsaXN0YXMAAABkZSAlZCBtcyBkZSBjYXRjaAAAAGRlICVkIG1zIGRl
IGxpbWl0ZQAAU8OzIG9ic2VydmFyOiBzZW0gbGltaXRlc8OzIGRpc3TDom5jaWE6IHNlbSBsaW1p
dGUgZGUgcGluZwAAc2VtIGpvZ28gYWdvcmEAACVkIHNlcmlhbSBibG9xdWVhZG9zJWQgYmxvcXVl
YWRvcwAAACslZCBlbSBtZW3Ds3JpYQBuYWRhIGVtIG1lbcOzcmlhbm9zIMO6bHRpbW9zICVkIG1p
bnV0b3MATm90YTogAAAgw7N0aW1vACBib20gcnVpbQAAAHBhc3NlIG8gbW91c2UgbmEgbm90YSBw
YXJhIHZlciBvcyBwb250b3NTZXJ2aWRvcmVzIGF2YWxpYWRvc1JhbmtpbmcgZGUgcXVhbGlkYWRl
TmVuaHVtIHNlcnZpZG9yIGF2YWxpYWRvLiBKb2d1ZSB1bWEgcGFydGlkYS5TZXJ2aWRvcmVzIGNv
bSB0csOhZmVnbyBuZXN0ZSBqb2dvAABQYWluZWwgZG8gUGluZyBGaWx0ZXIAAABQaW5nIGFnb3Jh
AABQZXJtaXRpZG9zAABTZXJ2aWRvcmVzIHZpc3RvcwAAAE1hcGEgZG8gUGluZyBGaWx0ZXIATW9z
dHJhciBvdSBvY3VsdGFyIGVzdGVzIG5vIG1hcGFUYW1hbmhvIGRvIG1hcGE6IAAAAEZhbGhhIGFv
IHplcmFyIGEgc2Vzc8Ojb01lbcOzcmlhIGNvbmZlcmlkYQAARmFsaGEgYW8gY29uZmVyaXIAAABD
b25mZXJpciBtZW3Ds3JpYQAAAE1vZG8gZGUgYmxvcXVlaW86IGRpc3TDom5jaWEgZGEgY2FzYU1v
ZG8gZGUgYmxvcXVlaW86IHBpbmcAAEZhbGhhIGFvIGRlZmluaXIgbyBtb2RvAE1vZG86AAAAc8Oz
IG9ic2VydmFyRmFsaGEgYW8gZGVmaW5pciBvIGxpbWl0ZSBkZSBwaW5nAAAATGltaXRlIGRlIHBp
bmc6AEZhbGhhIGFvIGRlZmluaXIgbyByYWlvAFJhaW86AAAARmFsaGEgYW8gZGVmaW5pciBvIFBp
bmcgQ2F0Y2gAAABBcHJveGltZSBzdWEgY2FzYSBubyBtYXBhIGUgY2xpcXVlIGVtIE1hcmNhciBj
YXNhAAAATWFyY2FyIGNhc2EgYXF1aU1hcGEgZG8gUGluZyBGaWx0ZXIgQW5kLU9TAABDYXNhQ2Fz
YSBzYWx2YQAARmFsaGEgYW8gc2FsdmFyIGEgY2FzYQAAQ2FzYSByZW1vdmlkYQAAAEZhbGhhIGFv
IHJlbW92ZXIgYSBjYXNhAFNlcnZpZG9yIFVEUCBlbSBsb2NhbAAAAEZpeGFkbywgYWluZGEgc2Vt
IGxvY2FsOkxvY2FsaXphcgAAACBzZXJ2aWRvcgAAAEJsb3F1ZWFkbywgbWFzIGjDoSB0csOhZmVn
bwBDb25lY3RhZG8gbm8gbW9tZW50b09yaWdlbTogcGluZyBJQ01QIG1lZGlkb3Nlc3PDtWVzVGly
YXIgZG9zIHNlbXByZSBwZXJtaXRpZG9zAFRpcmFyIGRvcyBzZW1wcmUgYmxvcXVlYWRvcwBkZQAA
cm9sZSBwYXJhIHZlciBtYWlzAABMb2NhbGl6YWRvAABOZW5odW0gbG9jYWwgcGFyYQAAAEZhbGhh
IG5hIGJ1c2NhIGRlAAAAVG9kb3MAAABCbG9xdWVhZG9zAABTZXJpYW0gYmxvcXVlYWRvcwAAAFNl
bXByZSBwZXJtaXRpZG9zAAAAU2VtcHJlIGJsb3F1ZWFkb3MAAABFbSBtZW3Ds3JpYQBCdXNjYXIg
SVAsIHBhw61zLCBjaWRhZGUgb3Ugam9nb+KApgBPcmRlbmFyOiAAAABEaXN0w6JuY2lhLCBkZXBv
aXMgcGluZwBQYcOtcywgZGVwb2lzIHBpbmcAAE1lbGhvciBub3RhIHByaW1laXJvTWFpb3IgcGlu
ZwAATWFpcyByZWNlbnRlcwAAAElQIG91IGZhaXhhIGRvIHNlcnZpZG9yLCBleC46IDEuMi4zLjQg
b3UgMS4yLjMuMC8yNAAlczogcmVtb3ZlciB0b2RvcyBvcyAlZD9TZXLDo28gYXZhbGlhZG9zIGRl
IG5vdm8gbmEgcHLDs3hpbWEgdmFycmVkdXJhLgBDbGlxdWUgbnVtIHNlcnZpZG9yIHBhcmEgdmVy
IG9zIGRldGFsaGVzLgAAAG5lbGUgYWdvcmEAAGZpeGFyIChjbGlxdWUgZGUgbm92byBwYXJhIGRl
c2FmaXhhcikAAABlc3F1ZWNlckFkaWNpb25hciBzZXJ2aWRvcgAATGltcGFyIHNlbXByZSBwZXJt
aXRpZG9zTGltcGFyIHNlbXByZSBibG9xdWVhZG9zTmVuaHVtIHNlcnZpZG9yIG5vIGZpbHRyby4A
ACVkIGZvcmEgZG8gbWFwYSAoc2VtIGxvY2FsKQBDb250aW51YXI/AABSYWRhciBkb3Mgc2Vydmlk
b3JlcyBlbSB2b2x0YSBkYSBzdWEgY2FzYQAAAENBU0FFTSBKT0dPAHJldGlkbyBvdSBzZXJpYSBi
bG9xdWVhZG8AAAByYWlvIGRlIGNhc2FQaW5nIHBhcmFkbwBjb25leMOjb05vdGFUcsOhZmVnbyBw
b3IgY2xhc3NlAE1vZGVsYWRvciBkZXNsaWdhZG8uTWVsaG9yZXMgc2Vydmlkb3JlcwBlbSBqb2dv
AFNhbGEgZGUgc2Vydmlkb3JlcwAAZGUgJXMgTWJwcyBsaW1pdGFkb3NhdGl2bwAAAEF0dWFsaXph
w6fDo28gZGlzcG9uw612ZWwAAABCYWl4YXIgYWdvcmFFbnZpYXIgYWdvcmFwcmlvcmlkYWRlAABz
ZW0gc2Vydmlkb3IgZGUgam9nb0ZvbGdhAAAAVGlwbyBkZSBsaW5rUmVncmFzAABJbnRlcmZhY2Ug
V0FOAAAAVmVsb2NpZGFkZSBkZSBkb3dubG9hZCAoTWJwcykAAABWZWxvY2lkYWRlIGRlIHVwbG9h
ZCAoTWJwcykAQXBhcmVsaG9zIGUgcG9ydGFzAABEaXNwb3NpdGl2byBXQU4ARG93bmxvYWQgKHZl
bG9jaWRhZGUgZGEgbGluaGEpAABVcGxvYWQgKHZlbG9jaWRhZGUgZGEgbGluaGEpRmlsYSBkYSBj
bGFzc2UgZGUgam9nbyAoSEZTQyAvIEhUQikAQWp1c3RlIGRlIE1TUyBUQ1AAAABGaWxhIGZpbmFs
IChIRlNDIC8gSFRCKQBDb25qdW50byBkZSByZWdyYXMAAERvd25sb2FkIGxpbWl0YWRvIGVtRGlz
cG9zaXRpdm8gTEFOAEF0dWFsaXphw6fDo28gZGFzIHRlbGFzIGFvIHZpdm8AU2Vydmlkb3JlcyBn
dWFyZGFkb3NTYWx2YXIgYSBsaXN0YSBkZSBzZXJ2aWRvcmVzRGlzdHJpYnVpw6fDo28gZGUgcGFj
b3RlcwAAAEF1dG9tw6F0aWNvAEZpYnJhIC8gRXRoZXJuZXRDYWJvIChET0NTSVMpAAAAQ2VsdWxh
ciAoNEcgLyA1RykAAABTYXTDqWxpdGUAAABEZWNpZGUgdW1hIHZleiBwb3IgY29uZXjDo286IMOp
IG8gcGFkcsOjbywgbGV2ZSBwYXJhIGEgQ1BVLgBVbWEgY2xhc3NlIHBvciBjb25leMOjbyAoU2lt
cGxlSEZTQ2dhbWVyc2NyaXB0KTogbyBtYWlzIGxldmUuAAAARGVjaWRlIHBvciBwYWNvdGU6IG1h
aXMgZGV0YWxoZSwgbWFpcyBDUFUuAABhIGxpbmhhAGEgcG9ydGEgV0FOAGEgQ1BVIGRvIHJvdGVh
ZG9yAAAAYsOhc2ljbwBpbnRlcm1lZGnDoXJpbwAAYXZhbsOnYWRvAAAAbGlnYWRvLCB0b2RhcyBh
cyBDUFVzAAAAcGFkcsOjbyAobGlnYWRvKTEwMCUgKGRlc2xpZ2FkbylvIGRpc3Bvc2l0aXZvIExB
TgAAAG8gSUZCIGRhIFdBTmEgY2FkYSAlcyBzAGEgY2FkYSAlcyBoAGFjb21wYW5ob3UAAGZpY291
IGFiYWl4b1Rlc3RlIGRhIGZpbGEsIE1iaXQgZW50cmVndWVzIGRhIHRheGEgZGVmaW5pZGE6AHNl
Z3VyYSAlcyBNYml0AABNYW50ZXIgb3MgYWp1c3RlcyBhdHVhaXNDb25maWd1cmFyIMOgIG3Do28A
AE5hZGEgbXVkYSBhdMOpIHZvY8OqIGFwbGljYXIgb3UgcmVzdGF1cmFyLgAAVGVzdGEgYSBsaW5o
YSBlIHN1Z2VyZSB0b2RvcyBvcyBhanVzdGVzIHBhcmEgZXN0ZSByb3RlYWRvci4ATsOjbyBsaW1p
dGEgYSBiYW5kYTogc8OzIGZpbHRyYSBzZXJ2aWRvcmVzIGRlIGpvZ28gcG9yIHBpbmcgb3UgZGlz
dMOibmNpYS4AAE7Do28gbXVkYSBuYWRhIGUgZmVjaGEgYSBjb25maWd1cmHDp8OjbyBhdXRvbcOh
dGljYS5Db21lw6dhIHBlbG8gcGFkcsOjbzsgaW5mb3JtZSBhIGxpbmhhIGUgb3MgYXBhcmVsaG9z
IGVtIEFqdXN0ZXMuUmVzdGF1cmFyIHVtIGFycXVpdm8gZGUgYWp1c3RlcwBVbSBhcnF1aXZvIEFu
ZC1PUyBTZXR0aW5ncy5jZmcgc2Fsdm8gbmEgTWFudXRlbsOnw6NvLgAAAFNldSByb3RlYWRvclJv
dGVhZG9yTWVtw7NyaWFQcsOzeGltb0J1ZmZlcmJsb2F0LCBzZW0gbGltaXRlAFRlc3RhciB2ZWxv
Y2lkYWRlAAAAQ29uZmlybWFyIHZlbG9jaWRhZGVzAAAAVGlwbyBkZSBsaW5oYQAAAFZlbG9jaWRh
ZGUgZGEgbGluaGEAb3UgaW5mb3JtZSBhIHN1YToAAABUaXBvIGRlIGxpbmhhOgAARGVmaW5lIG92
ZXJoZWFkIGUgZm9sZ2E7IHVzZSBBdXRvbcOhdGljbyBuYSBkw7p2aWRhLlByb2N1cmFuZG8gYXBh
cmVsaG9z4oCmAE1hcnF1ZSBzZXVzIGNvbnNvbGVzIGUgUENzIGRlIGpvZ28gY29tbyBKb2dvcyBl
IGF2YW5jZS4ASm9nb3MgZmljYW0gbmEgZmlsYSBtYWlzIHLDoXBpZGE7IGJhaXhhIHByaW9yaWRh
ZGUgY2VkZSBhIHZleiBhb3MgZGVtYWlzLgAAAENhbGN1bGFuZG8gb3MgYWp1c3Rlc+KApkEgZXNj
b2xoYSBzdWdlcmlkYSBwYXJhIGVzdGUgcm90ZWFkb3IgZSBsaW5oYSBlc3TDoSBtYXJjYWRhOyBt
dWRlIG8gcXVlIHF1aXNlci4AQ29tbyBvIHRyw6FmZWdvIMOpIHNlcGFyYWRvIGVtIGNsYXNzZXMu
IEFwYXJlbGhvcyBkZSBqb2dvIHbDqm0gcHJpbWVpcm8gZW0gcXVhbHF1ZXIgY29uanVudG8uAAAA
RXN0ZSByb3RlYWRvcgAAAFJldmlzYXIgZSBhcGxpY2FyAAAAQWdvcmEgbsOjbz8AUmVzdGF1cmFy
IGFycXVpdm8gZGUgYWp1c3Rlc+KApgBkaWdpdGFkb2Rvd25sb2FkIGRpZ2l0YWRvAAAAdXBsb2Fk
IGRpZ2l0YWRvAGF1dG9tw6F0aWNvICh0ZXN0ZSBkZSB2ZWxvY2lkYWRlKQAAACVkIGRlIGpvZ28g
wrcgJWQgZGUgYmFpeGEgcHJpb3JpZGFkZWxpbWl0YWRvIGVtICVzAAAlZCBhIG11ZGFyAABuYWRh
IGEgbXVkYXIxIG7DumNsZW8AAAAlcyBuw7pjbGVvcwBtZW3Ds3JpYSBpbnRlcm5hOiAlcyBsaXZy
ZXMgZGUgJXMAAABlbSAlcwAAACVzIGZpbGFzIGRlIHJlY2Vww6fDo28gLyAlcyBkZSBlbnZpb3Np
bmNyb25pemFkbyBlbSDihpMgJXMg4oaRICVzAAAARmFsdGFtIG3Ds2R1bG9zIGRvIGtlcm5lbAAA
AEZhbHRhbSBwYWNvdGVzAABIw6Egb3V0cm8gbGltaXRhZG9yIGRlIGJhbmRhIGVtICVzOiAlcwAA
dGVzdGFuZG/igKYAcHLDs3hpbW9wb3IgJXMAAGNvbmZlcmluZG/igKYAAABsaW1pdGU6ICVzAABp
bmljaWFuZG/igKZhaW5kYSBuw6NvIHRlc3RhZG8AACVzIG1zIHBhcmFkb01lZGlkbyBwZWxvIHRl
c3RlIGRlIHZlbG9jaWRhZGUAJXMgbXMgYmFpeGFuZG8AACVzIG1zIGVudmlhbmRvAABhZ29yYSBt
ZXNtbwBow6EgJWQgbWluAABow6EgbWFpcyBkZSB1bWEgaG9yYU8gQW5kLU9TIG1hbnTDqW0gbyBw
aW5nIGJhaXhvIGNvbSBhIGxpbmhhIGNoZWlhLlRlc3RhbmRvIGRvd25sb2FkAAAAQ29uZmVyaW5k
byBzZSAlcyBhY29tcGFuaGEgbyB1cGxvYWQgYSAlc0NvbmZlcmluZG8gc2UgJXMgYWNvbXBhbmhh
IG8gZG93bmxvYWQgYSAlcwAAQ29uZmVyaW5kbyBxdWFsIGZpbGEgYWNvbXBhbmhhAABUZXN0YW5k
byB1cGxvYWQASW5pY2lhbmRvOiBwYXVzYW5kbyBvIGxpbWl0ZSBlIG8gUGluZyBGaWx0ZXIsIG1l
ZGluZG8gbyBwaW5nIHBhcmFkb+KApgAAbyB0ZXN0ZSBkZSB2ZWxvY2lkYWRlIG7Do28gY29tZcOn
b3UgLSB2ZWphIFNpc3RlbWEg4oaSIExvZ3MAVGVzdGUgZGUgdmVsb2NpZGFkZQBSb2RhciB1bSB0
ZXN0ZSBkZSB2ZWxvY2lkYWRlIGFnb3JhPwBMZXZhIGF0w6kgJWQgcyBlIHVzYSBhdMOpICVkIE1C
IGVtIGNhZGEgc2VudGlkby4gTyBsaW1pdGUgZSBvIFBpbmcgRmlsdGVyIHBhcmFtIGR1cmFudGUg
byB0ZXN0ZS5BdXRvbcOhdGljbzogb3MgdmFsb3JlcyBkbyB0ZXN0ZS4gTXVkZSB1bSBkZWxlcyBw
YXJhIHVzYXIgbyBzZXUgZSBjb25maXJtZS4ATWFudWFsOiBzdWFzIHZlbG9jaWRhZGVzLiBDb25m
aXJtZSBwYXJhIHVzYXIuAAAARGlnaXRlIGRvd25sb2FkIGUgdXBsb2FkIGVtIE1iaXQgKDAgPSBz
ZW0gbGltaXRlKQAAAFNlbSBzdWdlc3TDtWVzAABTYWx2YW5kbyBvcyBhanVzdGVzAEluaWNpYW5k
byBvIEFuZC1PUwAASW5pY2lhbmRvIG8gbW9kZWxhZG9yAAAAbsOjbyBpbmljaW91IOKAlCBjb25m
aXJhIGEgV0FOIGUgYXMgdmVsb2NpZGFkZXMgZW0gQWp1c3RlcwAAc3VnZXJpZG9BdHVhbDogJXMA
AABTdWdlcmlkbzogJXNOYWRhIHBhcmEgYWp1c3RhciBhcXVpLgBOZW5odW0gYWp1c3RlIGEgbXVk
YXIuAABVc2FyIHPDsyBvIFBpbmcgRmlsdGVyAABBcGxpY2FyAEFwbGljYXIgZSBsaWdhcgBDb25j
bHVpckNvbmNsdWlyIGUgbGlnYXJEZXNmYcOnYSBxdWFuZG8gcXVpc2VyOiBTaXN0ZW1hIOKGkiBN
YW51dGVuw6fDo28uAAAAVm9sdGFyAABMaWdhciBhIGRpc3RyaWJ1acOnw6NvIGRlIHBhY290ZXM/
IE7Do28gcHJlY2lzYSByZWluaWNpYXIgYSByZWRlLgAAAExpZ2FyAAAATmVuaHVtIGFwYXJlbGhv
IGVuY29udHJhZG86IG1hcnF1ZSBkZXBvaXMgZW0gQWp1c3RlcyDihpIgQXBhcmVsaG9zIGUgcG9y
dGFzLkJhaXhhIHByaW9yaWRhZGVGaWx0cmFyIHBvciBub21lLCBJUCBvdSBNQUMARmlsdHJhciBh
cGFyZWxob3MAAABNYXJjYWRvcyBjb21vIEpvZ29zIHBlbG8gbm9tZTogJXMuIENvbmZpcmEgYW50
ZXMgZGUgYXBsaWNhci5Ow6NvIGVzdMOhIG5hIGxpc3RhPyBBZGljaW9uZSBkZXBvaXMgZW0gQWp1
c3RlcyDihpIgQXBhcmVsaG9zIGUgcG9ydGFzLgBJbmZvcm1lIHVtYSBwb3TDqm5jaWEgZGUgZG9p
cyBlbnRyZSAxNiBlIDY1NTM2LgBQcmVjaXNhIHNlciBwb3TDqm5jaWEgZGUgZG9pczogMjU2LCA1
MTIsIDEwMjQsIDIwNDgsIC4uLkNvbmV4w6NvTyBkaXNwb3NpdGl2byBvbmRlIGVzdMOhIHN1YSBp
bnRlcm5ldDogJXMuAABPIGRpc3Bvc2l0aXZvIG9uZGUgZXN0w6Egc3VhIGludGVybmV0LgAARXNj
b2xoYSBvIGRpc3Bvc2l0aXZvIFdBTgAAADEgYSAxNSBjYXJhY3RlcmVzOiBsZXRyYXMsIG7Dum1l
cm9zLCBwb250bywgc3VibGluaGFkbywgaMOtZmVuAABWZWxvY2lkYWRlIGRlIGRvd25sb2FkIGRh
IGxpbmhhLiAwID0gc2VtIGxpbWl0ZTsgYXMgZHVhcyBlbSAwID0gc8OzIFBpbmcgRmlsdGVyLlZl
bG9jaWRhZGUgZGUgdXBsb2FkIGRhIGxpbmhhLiAwID0gc2VtIGxpbWl0ZTsgYXMgZHVhcyBlbSAw
ID0gc8OzIFBpbmcgRmlsdGVyLgAATGltaXRhIHVtIHBvdWNvIGFiYWl4byBkYSBsaW5oYSwgcGFy
YSBhIGZpbGEgZmljYXIgbm8gcm90ZWFkb3IuADEwMCUg4oCUIGRlc2xpZ2FkbwAAQVRNIHBhcmEg
QURTTCAoY8OpbHVsYXMgZGUgNTMgYnl0ZXMpOyBFdGhlcm5ldCBwYXJhIG8gcmVzdG8uRXRoZXJu
ZXQsIFZEU0wsIGNhYm8sIGZpYnJhIChwYWRyw6NvKQAAAEJ5dGVzIHF1ZSBjYWRhIHBhY290ZSBh
Y3Jlc2NlbnRhIG5hIGxpbmhhLiBFdGhlcm5ldCAzOCwgKzggY29tIFBQUG9FLgAAAE1lbm9yIHRh
bWFuaG8gZGUgcGFjb3RlIGNvbnRhZG8uIDg0IGVtIEV0aGVybmV0LkNBS0U6IHF1YXNlIHNlbSBh
anVzdGUuIEhGU0MgLyBIVEI6IGNsYXNzZSBkZSBqb2dvIGF0ZW5kaWRhIHByaW1laXJvLgAAAENB
S0UgKHBhZHLDo28pAABEaXNwb3NpdGl2byBMQU46IG1haXMgbGV2ZSwgc8OzIGVsZTsgdGFtYsOp
bSBsaW1pdGEgcm90ZWFkb3LihpJMQU4uAElGQiBkYSBXQU4gKHBhZHLDo28pRGlzcG9zaXRpdm8g
TEFOLCBuYSBzYcOtZGEgZG8gdHLDoWZlZ28AAE8gZGlzcG9zaXRpdm8gZGEgc3VhIHJlZGUgbG9j
YWw6ICVzLk8gZGlzcG9zaXRpdm8gZGEgc3VhIHJlZGUgbG9jYWwuIFZhemlvID0gZGV0ZWN0YWRv
IGEgY2FkYSBpbsOtY2lvLgAAR2VyYWwAAABNb2RvIGRpZmZzZXJ2AAAARGl2aXPDo28gZGUgZmls
YXMgZG8gQ0FLRS4gZGlmZnNlcnY0ID0gRW0gbWFzc2EsIE5vcm1hbCwgVsOtZGVvLCBWb3ouAAAA
SXNvbGFtZW50byBwb3IgYXBhcmVsaG8ARGl2aXPDo28ganVzdGEgZW50cmUgYXBhcmVsaG9zLiBE
ZXNsaWdhZG86IHRyaXBsZS1pc29sYXRlLgAATW9kbyBkZSBlbnRyYWRhAERvd25sb2FkOiBwYWNv
dGVzIGRlc2NhcnRhZG9zIGNvbnRhbSBuYSB0YXhhLgAAAFJhcGlkZXogZGUgcmVhw6fDo28gZG8g
Q0FLRS4gMTAwbXMgc2VydmUgcGFyYSBxdWFzZSB0b2RhIGxpbmhhLgBVbSB0ZW1wbyBjb21vIDEw
MG1zLCA1MG1zIG91IDFzAENvbnN1bHRhIE5BVCwgZW50cmFkYQAAAElkZW50aWZpY2EgY2FkYSBh
cGFyZWxobyBhdHLDoXMgZG8gTkFUIG5vIGRvd25sb2FkIChzw7MgSUZCKS4AAABDb25zdWx0YSBO
QVQsIHNhw61kYUlkZW50aWZpY2EgY2FkYSBhcGFyZWxobyBhdHLDoXMgZG8gTkFUIG5vIHVwbG9h
ZC4AAABQYXLDom1ldHJvcyBleHRyYXMgZG8gQ0FLRSwgZW50cmFkYQBFbnRyYW0gY29tbyBlc2Ny
aXRvcyBubyBDQUtFIGRlIGRvd25sb2FkLCBleC46IGRvY3Npcy4AAFBhcsOibWV0cm9zIGV4dHJh
cyBkbyBDQUtFLCBzYcOtZGEAAEVudHJhbSBjb21vIGVzY3JpdG9zIG5vIENBS0UgZGUgdXBsb2Fk
LgBDbGFzc2UgZGUgam9nbyDigJQgMToxMABUYXhhIGRlIGpvZ28gKCUpRXN0ZSAlIGRlIGNhZGEg
c2VudGlkbyBtYWlzIG8gcGlzbzsgbm8gbcOheGltbyA4NSUuAFBpc28gZGEgdGF4YSBkZSBqb2dv
IChrYml0KQBTb21hZG8gw6AgdGF4YSBkZSBqb2dvIChvIEFkYXB0YXRpdm8gcG9kZSBhdW1lbnRh
cikuUmFqYWRhIFJUICjDlyB0YXhhKQBIRlNDOiB1bWEgcmFqYWRhIGN1cnRhIGRlc3RlIHZhbG9y
IMOXIGEgdGF4YSBkZSBqb2dvLgAAAEZpbGEgZmluYWwgZGUgam9nbwAARmlsYSBkZW50cm8gZGEg
Y2xhc3NlIGRlIGpvZ28uIHNmcSBkw6EgYSB2ZXogYSBjYWRhIGNvbmV4w6NvLgAAAHNmcSAocGFk
csOjbykAAABBdHJhc28gbcOheGltbyAobXMpAEVzcGVyYSBtw6F4aW1hIGRlIHVtIHBhY290ZSBk
ZSBqb2dvOyBkZWZpbmUgbyB0YW1hbmhvIGRhIGZpbGEuAABQaXNvIGRvIGxpbWl0ZSBwZmlmbyAo
cGFjb3RlcykAAFBhY290ZXMgc29tYWRvcyBhbyBsaW1pdGUgY2FsY3VsYWRvLlRhbWFuaG8gZG8g
cGFjb3RlIChieXRlcykAAABUYW1hbmhvIHTDrXBpY28gZGUgcGFjb3RlIGRlIGpvZ287IGRlZmlu
ZSBhIGZpbGEgZGUgam9nby4AAABQaXNvIGRvIGxpbWl0ZSBiZmlmbyAoYnl0ZXMpTWVub3IgbGlt
aXRlIGVtIGJ5dGVzIGRhIGZpbGEuAABTZWd1bmRvcyBlbnRyZSB0cm9jYXMgZGUgaGFzaC4gMCA9
IG51bmNhLgAAAEJ5dGVzIHF1ZSB1bWEgY29uZXjDo28gZW52aWEgcG9yIHZlei4AAABMaW1pdGUg
ZnFfY29kZWwgKHBhY290ZXMpAAAATcOheGltbyBkZSBwYWNvdGVzIG5hIGZpbGEuAEZsdXhvcyBm
cV9jb2RlbABEaXZpc8O1ZXMgZGUgZmx1eG8uAFF1YW50dW0gZnFfY29kZWwgKGJ5dGVzKUFsdm8g
ZnFfY29kZWwgKG1zKQAAQXRyYXNvIGRlIGZpbGEgZGVzZWphZG8uSW50ZXJ2YWxvIGZxX2NvZGVs
IChtcykAUXVhbnRvIHVtIGF0cmFzbyBkdXJhIGFudGVzIGRlIGNvbWXDp2FyIGEgZGVzY2FydGFy
LkNsYXNzZXMgMToxMSBhIDE6MTUAQ3VydmEgUlQgZGUgdm96AEhGU0M6IFZveiAoMToxMSkgdGFt
YsOpbSB0ZW0gdW1hIHBlcXVlbmEgdGF4YSBnYXJhbnRpZGEuRmlsYSBmaW5hbAAARmlsYSBkZW50
cm8gZGFzIGNsYXNzZXMgMToxMSBhIDE6MTUuIHNmcTogbWVub3MgQ1BVLmZxX2NvZGVsIChwYWRy
w6NvKQAAQWp1c3RlIGRhcyBmaWxhc0F1dG9tw6F0aWNvIGRpbWVuc2lvbmEgYXMgZmlsYXMgcGVs
YSB2ZWxvY2lkYWRlIGRhIGxpbmhhLgAAAEF1dG9tw6F0aWNvIChwYWRyw6NvKQAAAEF0cmFzbyBk
ZSBmaWxhIGRlc2VqYWRvLCBhYmFpeG8gZG8gaW50ZXJ2YWxvLgAAAExpbWl0ZSBkZSBtZW3Ds3Jp
YSBkYSBmaWxhLCBlbSBNQi4AAE1hcmNhIHBhY290ZXMgY29tIEVDTiBlbSB2ZXogZGUgZGVzY2Fy
dGFyLgAATGltaXRlIHNmcSAocGFjb3RlcylQcm9mdW5kaWRhZGUgc2ZxIChwYWNvdGVzKQAATcOh
eGltbyBkZSBwYWNvdGVzIHBvciBjb25leMOjbywgYXTDqSAxMjcuAABEaXZpc29yIHNmcQBEaXZp
c8O1ZXMgZGUgaGFzaCwgcG90w6puY2lhIGRlIGRvaXMuAAAARmx1eG9zIHNmcQAATcOheGltbyBk
ZSBjb25leMO1ZXMgbmEgZmlsYSBhbyBtZXNtbyB0ZW1wby5EZXNjYXJ0YSBvIHBhY290ZSBtYWlz
IGFudGlnbywgbsOjbyBvIG1haXMgbm92by5SZWZpbmFtZW50b3NGaWx0cm8gZGUgQUNLAAAAUmVk
dXogQUNLcyBubyB1cGxvYWQuIEF1dG9tw6F0aWNvOiBsaWdhIHNlIGRvd25sb2FkID4gMTQgw5cg
dXBsb2FkLgBUZXRvIGRhIHByb3BvcsOnw6NvIGRlIGRvd25sb2FkAEhGU0MgLyBIVEI6IGxpbWl0
YSBvIGRvd25sb2FkIGEgdXBsb2FkIMOXIHByb3BvcsOnw6NvLCBwZWxvcyBBQ0tzLgAAUHJvcG9y
w6fDo28gZml4YURlc2xpZ2FkbyAoc2VtIHRldG8pUHJvcG9yw6fDo28gKDHigJM5OSlEb3dubG9h
ZCBsaW1pdGFkbyBhIHVwbG9hZCDDlyBlc3RlIHZhbG9yLgAAAFBhY290ZXMgVENQIG1lbm9yZXMg
ZW0gbGluaGEgbGVudGEsIHBhcmEgbyBqb2dvIGVzcGVyYXIgbWVub3MuAABNU1MgZml4b1ZhbG9y
IGZpeG8gZGUgTVNTLgAATGltaWFyIGRvIE1TUyAoa2JwcylTw7MgYWp1c3RhIG8gc2VudGlkbyBs
aW1pdGFkbyBhYmFpeG8gZGlzc28uIDAgPSBudW5jYS4AAE1BQyBvdSBlbmRlcmXDp28gSVAAQWRp
Y2lvbmFyIGFwYXJlbGhvAABwZWxvIGVuZGVyZcOnbwAATmVuaHVtIGFwYXJlbGhvIGVuY29udHJh
ZG8g4oCUIGFkaWNpb25lIGFiYWl4by4ASW5mb3JtZSB1bSBNQUMgKGFhOmJiOmNjOmRkOmVlOmZm
KSBvdSB1bSBJUABBZGljaW9uYXIAAABKb2dvcyBwcmltZWlybywgYmFpeGEgcHJpb3JpZGFkZSBw
b3Igw7psdGltby4gTsOjbyBlc3TDoSBuYSBsaXN0YT8gSW5mb3JtZSBvIE1BQyBvdSBJUC4ATGlz
dGFzIGRlIHBvcnRhc1BvcnRhcyB3ZWIAAFRyw6FmZWdvIHdlYiwgbnVuY2EgY29udGEgY29tbyBq
b2dvIChRVUlDIHRhbWLDqW0pLiBBY2VpdGEgZmFpeGFzLgAAUG9ydGFzIFRDUCBlbSBtYXNzYQBQ
b3J0YXMgZW52aWFkYXMgcGFyYSBFbSBtYXNzYSAoTEUpLCBlbSBxdWFscXVlciBwb250YS4gVmF6
aW8gPSBkZXNsaWdhZG8uAAAAUG9ydGFzIFVEUCBlbSBtYXNzYQBQb3J0YXMgZGUgdmlkZW9jaGFt
YWRhAABQYXJhIGVzdGEgcG9ydGE6IFVEUCDihpIgQ1M0IChDQUtFOiBBRjQxKSwgVENQIOKGkiBB
RjQxLiBWYXppbyA9IGRlc2xpZ2Fkby4AQ2xhc3NpZmljYWRvcgAAAEFkYXB0YXRpdm86IHBvciBj
b25leMOjby4gQXZhbsOnYWRvOiBwb3IgcGFjb3RlLiBTaW1wbGVzOiBTR1MuAABBZGFwdGF0aXZv
IChwYWRyw6NvKVNpbXBsZXMgKFNHUykAAABMaW1wYXIgRFNDUCBubyBkb3dubG9hZABSZW1vdmUg
bWFyY2FzIERTQ1AgZG8gcXVlIGNoZWdhIGFvcyBzZXVzIGFwYXJlbGhvcy4ATGltcGFyIERTQ1Ag
bm8gdXBsb2FkAAAAUmVtb3ZlIG1hcmNhcyBEU0NQIGRvIHF1ZSBzYWkgcGFyYSBhIGludGVybmV0
LgAAUmVncmFzIERTQ1AATGltaXRlcwBNYXJjYXIgRFNDUCBFRiDigJQgYXBhcmVsaG9zIGRlIGpv
Z29VRFAgZG9zIGFwYXJlbGhvcyBkZSBqb2dvLCBmb3JhIGRhcyBwb3J0YXMgd2ViIOKGkiBFRiAo
Sm9nb3MpLgAATWFyY2FyIERTQ1AgQ1M0IC8gQUY0MSDigJQgcG9ydGFzIGRlIHZpZGVvY2hhbWFk
YQAAAFVEUCDihpIgQ1M0IChWb3o7IENBS0U6IEFGNDEsIFbDrWRlbyksIFRDUCDihpIgQUY0MSAo
VsOtZGVvKS4AAABNYXJjYXIgRFNDUCBDUzEg4oCUIGFwYXJlbGhvcyBkZSBiYWl4YSBwcmlvcmlk
YWRlAAAAVHLDoWZlZ28gZG9zIGFwYXJlbGhvcyBkZSBiYWl4YSBwcmlvcmlkYWRlIOKGkiBDUzEg
KEJhaXhhKS4ATWFyY2FyIERTQ1AgTEUg4oCUIHBvcnRhcyBlbSBtYXNzYQAAUG9ydGFzIFRDUCAv
IFVEUCBlbSBtYXNzYSDihpIgTEUgKEVtIG1hc3NhKS5NYXJjYXIgRFNDUCBBRjExIOKAlCBVRFAg
csOhcGlkb1VEUCBhY2ltYSBkYSB0YXhhIHLDoXBpZGEg4oaSIEFGMTEsIHNhbHZvIGpvZ28gb3Ug
YWJhaXhvLgAAAE1hcmNhciBEU0NQIENTMCDigJQgVENQIG5vdm9UQ1AgY29tIG1lbm9zIGRlIDUw
MCBtcyBkYSBsaW5oYSBlbSBieXRlcyDihpIgQ1MwIChOb3JtYWwpLgBNYXJjYXIgRFNDUCBBRjQx
IOKAlCBUQ1AgbGVudG8AAFRDUCBhYmFpeG8gZGEgdGF4YSBsZW50YSDihpIgQUY0MSAoVsOtZGVv
KS4ATWFyY2FyIERTQ1AgTEUg4oCUIFRDUCBlbSBtYXNzYQBUQ1AgcXVlIHBhc3NhIGRlIDEwIHMg
ZGEgbGluaGEgZW0gYnl0ZXMg4oaSIExFIChFbSBtYXNzYSkuAABVRFAgZG9zIGFwYXJlbGhvcyBk
ZSBqb2dvLCBmb3JhIGRhcyBwb3J0YXMgd2ViIOKGkiBFRiwgZW0gcXVhbHF1ZXIgdGF4YS5NZWRp
ciBwYWNvdGVzIGRlIGRvd25sb2FkAAAAQ29udGEgcGFjb3RlcyBkZSBkb3dubG9hZCBwYXJhIGFz
IHRheGFzIHdlYiBUQ1AuIERlc2xpZ2FkbzogbWVub3MgQ1BVLgAATWFyY2FyIERTQ1AgQUY0MiDi
gJQgVENQIHdlYiBsZW50bwAAVENQIHdlYiBhYmFpeG8gZGEgdGF4YSBsZW50YSDihpIgQUY0MiAo
VsOtZGVvKS4ATWFyY2FyIERTQ1AgTEUg4oCUIFRDUCB3ZWIgZW0gbWFzc2EAVENQIHdlYiBwZXNh
ZG8gYWzDqW0gZGEgamFuZWxhIOKGkiBMRSBlbnF1YW50byBjb250aW51YXIgcGVzYWRvLlBvciBw
YWNvdGUAAFdlYjogcGVxdWVubyBDUzAsIG3DqWRpbyBBRjQyLCByw6FwaWRvIEFGMTEuIE91dHJv
IFRDUCBBRjQxLCBVRFAgQ1M1OyBhY2ltYSBkYSB0YXhhIENTMCAvIEFGNDEuAEFzIGxpc3RhcyBk
ZWNpZGVtIHVtYSB2ZXogKGpvZ29zLCBiYWl4YSwgbWFzc2EsIGNoYW1hZGFzLCBWUE4pLiBPIHJl
c3RvOiBUQ1AgbGVudG8gQUY0MiwgVURQIGludGVuc28gQUYxMSwgcGVzYWRvIExFLgAAAEVtIG1h
c3NhOiBmYXRpYSBkYSBsaW5oYSAoJSlDb25leMOjbyBvdSBhcGFyZWxobyBhY2ltYSBkZXN0ZSAl
IGRhIHRheGEgw6kgcGVzYWRvLgAAAEVtIG1hc3NhOiBzdXN0ZW50YWRvIHBvciAocylUZW1wbyBz
ZW5kbyBwZXNhZG8gYW50ZXMgZGUgaXIgcGFyYSBFbSBtYXNzYS4AAABQMlA6IGNvbmV4w7VlcyBu
b3ZhcyBwb3IgbWludXRvAEFwYXJlbGhvIHF1ZSBhYnJlIG1haXMgcXVlIGlzc28gcG9yIG1pbnV0
byDDqSBQMlAg4oaSIEVtIG1hc3NhLiAwID0gZGVzbGlnYWRvLgAAMCwgb3UgZGUgMTAgYSAxMDAw
MABQb3J0YXMgZGUgVlBOAAAAVMO6bmVpcyBWUE4gZmljYW0gZW0gTm9ybWFsLCBudW5jYSByZWJh
aXhhZG9zIChwb2RlbSBsZXZhciB1bSBqb2dvKS5UYXhhIGRlIFVEUCByw6FwaWRvIChwcHMpAAAA
VURQIGFjaW1hIGRpc3NvIMOpIHLDoXBpZG8g4oaSIEFGMTE7IGNvbmV4w6NvIGRlIGpvZ28gcGVy
ZGUgbyBFRi4AAABSYWphZGEgZGUgVURQIHLDoXBpZG8gKHBhY290ZXMpAFBhY290ZXMgcGVybWl0
aWRvcyBhbnRlcyBkZSB2YWxlciBhIHRheGEgcsOhcGlkYS4AAABUZXRvIGRlIHBhY290ZSBVRFAg
cGVxdWVubyAoYnl0ZXMpAABVRFAgY29tIHBhY290ZXMgbcOpZGlvcyBkZXN0ZSB0YW1hbmhvIG91
IG1lbm9yIOKGkiBDUzUuAFRheGEgZGUgVENQIGxlbnRvIChwcHMpAFRDUCBjb20gbWVub3MgcGFj
b3RlcyBwb3Igc2VndW5kbyBxdWUgaXNzbyDDqSBsZW50byDihpIgQUY0Mi4AAABUYXhhIGRlIFRD
UCBwZXNhZG8gKHBwcylUQ1AgYWNpbWEgZGlzc28sIHN1c3RlbnRhZG8sIMOpIHBlc2FkbyAoY2Vy
Y2EgZGUgMTIgTWJpdC9zKS5UZXRvIGRhIGphbmVsYSBkZSBUQ1Agbm92byAoTWJpdCkAAABKYW5l
bGEgZGUgVENQIG5vdm8gKENTMCk6IDUwMCBtcyBkZSBkb3dubG9hZCwgY29tIGVzdGUgdGV0by5U
ZXRvIGRhIGphbmVsYSBkZSBUQ1AgZW0gbWFzc2EgKE1iaXQpAAAASmFuZWxhIGVtIG1hc3NhIChM
RSk6IDEwIHMgZGUgZG93bmxvYWQsIGNvbSBlc3RlIHRldG8uAABubyBzZXUgZG93bmxvYWQgZGUg
JXMgTWJpdAAAZG93bmxvYWQgc2VtIGxpbWl0ZQBUYXhhIHdlYiAocHBzKQAAQ29uZXjDo28gd2Vi
IGFjaW1hIGRpc3NvLCBwYWNvdGVzIG3DqWRpb3M6IG8gZXhjZXNzbyDihpIgQUYxMS4AAFRheGEg
VENQIChwcHMpAABUQ1AgbsOjbyB3ZWIgYWNpbWEgZGlzc286IG8gZXhjZXNzbyDihpIgQ1MwLlRh
eGEgVURQIChwcHMpAABVRFAgbsOjbyB3ZWIgYWNpbWEgZGlzc286IG8gZXhjZXNzbyDihpIgQUY0
MS4AAABQYWNvdGUgcGVxdWVubyAoYnl0ZXMpAABQYWNvdGVzIHdlYiBkZXN0ZSB0YW1hbmhvIG91
IG1lbm9yIGZpY2FtIGVtIENTMC5NYWlvciBwYWNvdGUgY2xhc3NpZmljYWRvIChieXRlcykAAABQ
YWNvdGVzIGFjaW1hIGRlc3RlIHRhbWFuaG8gZmljYW0gZW0gQ1MwLgAAAFByZWNpc2Egc2VyIG1l
bm9yIHF1ZSBvIG1haW9yIHBhY290ZSBjbGFzc2lmaWNhZG8gKCVkIGJ5dGVzKVplcmFyIHRheGEg
KHBvciAxMDAwKQAAAFBhY290ZXMgYWNpbWEgZGEgdGF4YSwgYSBjYWRhIDEwMDAsIHF1ZSBzZWd1
ZW0gbm9ybWFsLiAwID0gZGVzbGlnYWRvLgAAAFBlcm1hbsOqbmNpYSBlbSBtYXNzYSAocykAAABV
bSBwYXIgZW0gbWFzc2EgZmljYSBlbSBMRSBwb3IgZXN0ZSB0ZW1wby4gMCA9IGRlc2xpZ2Fkby4A
AAAodGFiZWxhIG7Do28gY2FycmVnYWRhIOKAlCBvIEFuZC1PUyBlc3TDoSByb2RhbmRvPykAcGF1
c2FkbyDigJQgcm9sZSBhdMOpIG8gdG9wbyBwYXJhIGNvbnRpbnVhcgBSZWdyYXMgYXRpdmFzIOKA
lAAAAABy6JsAAAABAAAr6AAAAAUAfhS4AAAAAQAAM8gAAABQAIXtaAAAAAEAACW4AAAABwCW1XYA
AAABAAAs4AAAAAwAl8+vAAAAAQAATEwAAAAiALemtwAAAAEAACNwAAAAEgC9dtYAAAABAAAfiAAA
ABEA2LG4AAAAAQAAKhAAAABPARazqQAAAAEAACy0AAAACgFY+RkAAAABAABBmAAAABMBo4RNAAAA
AQAAP9QAAAANAcIemwAAAAEAABDQAAAABwIQ8IIAAAABAAARfAAAAAgCZdvkAAAAAQAARvQAAAA7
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
B64

for f in logo_48.png logo.svg; do
	# guarda o original; se o tema foi atualizado, guarda o novo
	[ -f "$T/$f" ] && ! grep -q brand-icone "$T/$f" && ! cmp -s "$T/$f" "$M/icone.png" && cp "$T/$f" "$M/orig/$f"
done
cp "$M/logo-header.png" "$M/logo-login.png" "$D/"
cp "$M/icone.png" "$D/"
cp "$M/icone.png" "$T/logo_48.png"
# favicon: o navegador nao le arquivo externo dentro do SVG, a imagem vai embutida
echo '<svg xmlns="http://www.w3.org/2000/svg" id="brand-icone" viewBox="0 0 48 48"><image width="48" height="48" href="data:image/png;base64,'"$(ucode -e 'import { stdin } from "fs"; print(b64enc(stdin.read("all")));' < "$M/icone.png")"'"/></svg>' > "$T/logo.svg"
chmod 644 "$D"/* "$T/logo_48.png" "$T/logo.svg"

rm -f "$D/menu.js"
cat > "$D/tema.css" <<'TEMACSS'
:root{--bp-lado:272px;--bp-fundo:#0a0f1a;--bp-barra:#0d1526;--bp-azul:#2f8cff;--bp-texto:#aab6cc;--bp-fraco:#7d8aa5;--bp-fonte:Rajdhani,Bahnschrift,"Segoe UI",sans-serif}
body.bp{background:var(--bp-fundo);padding-left:var(--bp-lado)}
body.bp>header{display:none}
body.bp #tabmenu>ul:first-child.bp-dup{display:none}
.bp-lado{position:fixed;inset:0 auto 0 0;width:var(--bp-lado);display:flex;flex-direction:column;background:var(--bp-barra);border-right:2px solid var(--bp-azul);font-family:var(--bp-fonte);overflow-y:auto;z-index:1000}
.bp-logo{display:block;height:92px;margin:20px 18px 8px;background:url(/luci-static/brand/logo-login.png) center/contain no-repeat}
.bp-grupo{margin:14px 16px 6px;font-size:12px;font-weight:700;letter-spacing:.28em;color:var(--bp-fraco)}
.bp-lado a,.bp-lado summary{display:flex;align-items:center;gap:12px;min-height:44px;padding:0 16px;margin-right:16px;color:var(--bp-texto);font-size:17px;font-weight:600;text-decoration:none;cursor:pointer;list-style:none;transition:background-color .15s,color .15s}
.bp-lado summary::-webkit-details-marker{display:none}
.bp-lado a:hover,.bp-lado summary:hover{background-color:#15233f;color:#fff;text-decoration:none}
.bp-lado :focus-visible{outline:2px solid #fff;outline-offset:-3px}
.bp-lado .on{margin-right:0;color:#fff;background:linear-gradient(90deg,#1e6fe0,#122b55);clip-path:polygon(0 0,100% 0,calc(100% - 14px) 100%,0 100%)}
.bp-n{width:20px;font-size:13px;font-weight:700;color:var(--bp-azul)}
.on .bp-n{color:#fff}
details>summary::after{content:"\25BE";font-size:11px;margin-left:-4px}
details[open]>summary::after{content:"\25B4"}
.bp-lado details a{min-height:34px;padding-left:48px;font-size:15px}
.bp-pe{margin-top:auto;padding:16px 0}
.bp-pe a{min-height:36px}
/* conteudo ocupa a largura toda, sem vao ao lado do menu */
body.bp #maincontent{max-width:none;margin-left:0;margin-right:0;padding-left:24px;padding-right:24px}
/* "Ligado/Desligado" nao cabe no botao: fica so a chave */
.qx-sw-txt{font-size:0!important}
/* mapa: agua preta e paises claros (marcadores nao mudam) */
body.bp .leaflet-tile-pane{filter:url(#bp-mar)}
body.bp .leaflet-container{background:#011031}
/* "Sair" e o aviso "Atualizando" na mesma linha */
.bp-pe{display:flex;align-items:center;justify-content:space-between;gap:8px}
.bp-lado .bp-pe a{margin:0}
.bp-lado #indicators{float:none;position:static;margin:0;padding:0 16px 0 0;align-items:center}
.bp-lado #indicators>*{float:none;margin:0;position:static}
/* tela de login propria */
body:has(input[name="luci_username"]) header,body:has(input[name="luci_username"]) footer{display:none}
body:has(input[name="luci_username"]) #modal_overlay{background:radial-gradient(circle at 50% 30%,#132a52,#070b14 65%)}
.modal:has(input[name="luci_username"]){background:#0d1526;border:0;border-top:3px solid #2f8cff;border-radius:4px;box-shadow:0 18px 60px rgba(0,0,0,.6);color:#e8eefc}
.modal:has(input[name="luci_username"]) h4{text-align:center}
.modal:has(input[name="luci_username"]) input{min-height:40px}
/* celular */
@media (max-width:900px){
body.bp #maincontent{padding-left:10px;padding-right:10px}
body.bp #tabmenu ul,body.bp #view .cbi-section,body.bp .qos-ex-card{overflow-x:auto}
body.bp #tabmenu ul{white-space:nowrap}
}
.bp-botao{display:none}
#indicators{display:flex;flex-wrap:wrap;gap:6px;padding:0 16px 8px}
#indicators>*{cursor:pointer;font-size:12px;color:#fff}
body[data-page*="qos-ex"] #maincontent::after{content:none!important}
@media (max-width:900px){
body.bp{padding-left:0;padding-top:52px}
.bp-lado{transform:translateX(-100%);visibility:hidden;transition:transform .2s ease-out,visibility .2s}
body.bp-aberto .bp-lado{transform:none;visibility:visible}
.bp-botao{display:block;position:fixed;top:8px;left:8px;z-index:1001;width:40px;height:36px;border:1px solid var(--bp-azul);background:var(--bp-barra);color:#fff;font-size:18px}
body.bp-aberto .bp-botao{left:calc(var(--bp-lado) - 48px)}
}
@media (prefers-reduced-motion:reduce){.bp-lado,.bp-lado a,.bp-lado summary{transition:none}}
TEMACSS
cat > "$D/tema.js" <<'TEMAJS'
// Monta o menu lateral a partir do menu do proprio roteador.
(function () {
	var NOMES = { overview: 'Visão geral', system: 'Suporte' };
	function el(tag, props, filhos) {
		var e = Object.assign(document.createElement(tag), props || {});
		(filhos || []).forEach(function (f) { e.append(f); });
		return e;
	}
	function montar(ui, arvore) {
		var atual = (L.env.dispatchpath || []).join('/'), n = 0;
		var admin = ui.menu.getChildren(arvore).filter(function (c) { return c.name === 'admin'; })[0];
		if (!admin) return;
		var secoes = ui.menu.getChildren(admin);
		var rede = secoes.filter(function (c) { return c.name === 'network'; })[0];
		var boost = rede && ui.menu.getChildren(rede).filter(function (c) { return c.name === 'qos-ex'; })[0];
		// na entrada do painel, abre a Visao geral do And-OS
		if (boost && /\/cgi-bin\/luci(\/admin)?\/?$/.test(location.pathname)) {
			location.replace(L.url('admin/network/qos-ex/overview'));
			return;
		}
		function ativo(p) { return atual === p || atual.indexOf(p + '/') === 0; }
		function numero() { n++; return el('span', { className: 'bp-n', textContent: (n < 10 ? '0' : '') + n }); }
		function link(caminho, texto, comNumero) {
			var a = el('a', { href: L.url(caminho) }, comNumero ? [ numero(), _(texto) ] : [ _(texto) ]);
			if (ativo(caminho)) { a.className = 'on'; a.setAttribute('aria-current', 'page'); }
			return a;
		}
		var lado = el('nav', { className: 'bp-lado' }, [ el('a', { className: 'bp-logo', href: L.url(boost ? 'admin/network/qos-ex/overview' : 'admin'), ariaLabel: 'Início' }) ]);
		if (boost) {
			lado.append(el('div', { className: 'bp-grupo', textContent: 'And-OS' }));
			var ORDEM = [ 'overview', 'pingfilter', 'live', 'setup', 'autosetup', 'system' ];
			var pos = function (p) { var i = ORDEM.indexOf(p.name); return i < 0 ? ORDEM.length : i; };
			ui.menu.getChildren(boost).sort(function (x, y) { return pos(x) - pos(y); }).forEach(function (p) {
				lado.append(link('admin/network/qos-ex/' + p.name, NOMES[p.name] || p.title, true));
			});
		}
		lado.append(el('div', { className: 'bp-grupo', textContent: 'Roteador' }));
		secoes.forEach(function (s) {
			if (s.name === 'logout') return;
			var filhos = ui.menu.getChildren(s).filter(function (f) { return !(s.name === 'network' && f.name === 'qos-ex'); });
			if (!filhos.length) { lado.append(link('admin/' + s.name, s.title, true)); return; }
			var d = el('details', { open: ativo('admin/' + s.name) && !ativo('admin/network/qos-ex') },
				[ el('summary', {}, [ numero(), _(s.title) ]) ]);
			filhos.forEach(function (f) { d.append(link('admin/' + s.name + '/' + f.name, f.title)); });
			lado.append(d);
		});
		lado.append(el('div', { className: 'bp-pe' }, [ el('a', { href: L.url('admin/logout'), textContent: 'Sair' }) ]));
		// filtro do mapa: agua azul-marinho, terra verde-azulada, nomes claros
		var mapa = document.createElement('div');
		mapa.innerHTML = '<svg width="0" height="0" style="position:absolute" aria-hidden="true"><filter id="bp-mar" color-interpolation-filters="sRGB"><feColorMatrix in="SourceGraphic" type="matrix" values="4.11 0 -4.11 0 .855  4.11 0 -4.11 0 .855  4.11 0 -4.11 0 .855  0 0 0 1 0"/><feColorMatrix type="matrix" values=".098 0 0 0 .004  0 .212 0 0 .063  0 0 .129 0 .192  0 0 0 1 0" result="fundo"/><feColorMatrix in="SourceGraphic" type="matrix" values="0 0 0 0 .78  0 0 0 0 .81  0 0 0 0 .86  0 -5 0 3 0" result="nomes"/><feColorMatrix in="SourceGraphic" type="matrix" values="0 0 0 0 .45  0 0 0 0 .55  0 0 0 0 .6  5 -10 5 0 -.1" result="divisas"/><feMerge><feMergeNode in="fundo"/><feMergeNode in="divisas"/><feMergeNode in="nomes"/></feMerge></filter></svg>';
		document.body.append(mapa.firstChild);
		var botao = el('button', { type: 'button', className: 'bp-botao', textContent: '☰', ariaLabel: 'Menu' });
		botao.onclick = function () { botao.setAttribute('aria-expanded', document.body.classList.toggle('bp-aberto')); };
		var avisos = document.getElementById('indicators');
		if (avisos) lado.querySelector('.bp-pe').append(avisos);
		document.body.append(botao, lado);
		document.body.classList.add('bp');
		// na tela Estado, a versao do sistema base vira o nome do produto
		var tela = document.getElementById('view');
		if (tela && ativo('admin/status/overview')) new MutationObserver(function () {
			tela.querySelectorAll('td, .td').forEach(function (c) {
				if (/^\s*OpenWrt \d/.test(c.textContent)) c.textContent = 'And-OS';
			});
		}).observe(tela, { childList: true, subtree: true });
		// no celular o menu fecha com Esc ou tocando fora
		function fechar() { document.body.classList.remove('bp-aberto'); botao.setAttribute('aria-expanded', false); }
		document.addEventListener('keydown', function (e) { if (e.key === 'Escape') fechar(); });
		document.addEventListener('click', function (e) { if (!lado.contains(e.target) && e.target !== botao) fechar(); });
		// esconde a fileira de abas que repete o menu lateral
		var abas = document.getElementById('tabmenu');
		if (abas && ativo('admin/network/qos-ex'))
			new MutationObserver(function () { if (abas.firstElementChild) abas.firstElementChild.classList.add('bp-dup'); })
				.observe(abas, { childList: true });
		if (abas && abas.firstElementChild && ativo('admin/network/qos-ex')) abas.firstElementChild.classList.add('bp-dup');
	}
	document.addEventListener('DOMContentLoaded', function () {
		// na tela de login nao ha sessao: nao monta menu
		// o tema e escuro: forca o modo escuro nas telas do roteador
		document.documentElement.setAttribute('data-darkmode', 'true');
		// nome na aba do navegador, sem o "OpenWrt | "
		document.title = 'And-OS' + document.title.replace(/^[^|]*/, ' ').replace(/\s+$/, '');
		// rodape proprio, sem nome e versao do sistema base
		var rodape = document.querySelector('footer > span');
		if (rodape) rodape.textContent = 'And-OS · Tema desenvolvido por Matheus Plaviak';
		if (!window.L || document.querySelector('input[name="luci_username"]')) return;
		L.require('ui').then(function (ui) { return ui.menu.load().then(function (t) { montar(ui, t); }); });
	});
})();
TEMAJS
chmod 644 "$D/tema.css" "$D/tema.js"
# textos das telas do QoS em portugues (catalogo do proprio LuCI)
mkdir -p "$R/usr/lib/lua/luci/i18n"
cp "$M/boostpah.pt-br.lmo" "$R/usr/lib/lua/luci/i18n/"
chmod 644 "$R/usr/lib/lua/luci/i18n/boostpah.pt-br.lmo"
atalho marca
quadro marca

limpar_css
cat >> "$CSS" <<'CSSEOF'
/* brand:ini */
:root{--primary-color-high:#1e7ef0;--primary-color-medium:#1668cc;--primary-color-low:#0d47a1}
:root[data-darkmode="true"]{--primary-color-high:#2f8cff;--primary-color-medium:#1e7ef0;--primary-color-low:#1565c0;--background-color-h:220;--background-color-s:30%;--background-color-l:10%;--border-color-s:30%}
header{background:linear-gradient(#111c33,#060a14);border-bottom:2px solid #1e7ef0}
header .brand{display:inline-block;width:170px;height:42px;padding:0;margin:0 12px 0 0;font-size:0;background:url(/luci-static/brand/logo-header.png) left center/contain no-repeat}
header .brand:hover{background-color:transparent}
.cbi-button-positive,.cbi-button-save,.cbi-button-apply,.modal .btn.important,.modal .cbi-button-positive{background:#1e7ef0!important;border-color:#1e7ef0!important;color:#fff!important}
.modal:has(input[name="luci_username"])::before{content:"";display:block;height:230px;margin-bottom:12px;background:url(/luci-static/brand/logo-login.png) center/contain no-repeat;border-radius:6px}
:root:not([data-darkmode="true"]) .modal:has(input[name="luci_username"])::before{background-color:#101624}
:root,[class*="qos-ex"],[class*="qx-"]{--qx-acc:#2f8cff!important;--qx-acc-2:#7cc0ff!important}
/* brand:fim */
CSSEOF

# Menu Network: QoS-Ex vira And-OS (o credito fica no rodape das telas).
if [ -f "$MENU" ]; then
	sed -i -E 's/"title": "(QoS-Ex|And-Boost|Boost-Pah|AND-OS)"/"title": "And-OS"/' "$MENU"
	rm -f "$R"/tmp/luci-indexcache*
fi

titulo marca
manutencao marca

# Painel em portugues (so baixa se ainda nao tiver).
if [ -z "$R" ] && [ ! -f /usr/lib/lua/luci/i18n/base.pt-br.lmo ]; then
	echo "Baixando o portugues..."
	if command -v apk >/dev/null; then apk update >/dev/null; I18N="apk add"; else opkg update >/dev/null; I18N="opkg install"; fi
	for p in base firewall package-manager; do $I18N luci-i18n-$p-pt-br >/dev/null || echo "AVISO: nao instalei luci-i18n-$p-pt-br"; done
fi
if [ -z "$R" ] && [ -f /usr/lib/lua/luci/i18n/base.pt-br.lmo ]; then
	uci set luci.main.lang='pt_br'
	uci commit luci
fi

# Volta sozinho depois de atualizacoes.
printf '#!/bin/sh\n[ -f /etc/brand/aplicar.sh ] && sh /etc/brand/aplicar.sh >/dev/null\nexit 1\n' > "$R/etc/uci-defaults/99-brand"
chmod 755 "$R/etc/uci-defaults/99-brand"
for l in /etc/brand/ /etc/uci-defaults/99-brand; do grep -qxF "$l" "$R/etc/sysupgrade.conf" 2>/dev/null || echo "$l" >> "$R/etc/sysupgrade.conf"; done
grep -q /etc/brand/aplicar.sh "$R/etc/crontabs/root" 2>/dev/null || echo '45 4 * * * sh /etc/brand/aplicar.sh >/dev/null' >> "$R/etc/crontabs/root"
[ -n "$R" ] || { /etc/init.d/cron enable; /etc/init.d/cron restart; /etc/init.d/uhttpd restart; }
echo "OK: tema aplicado. Recarregue o painel com Ctrl+F5."
