#!/bin/bash
# Dos casas con su router y un "internet" en medio, en un solo Linux. Comprueba que se entra en una
# sala por internet sin abrir puertos, y que donde es imposible se explica.
# Uso (con sudo, mosquitto y python3): nat_test.sh <godot> <proyecto>
set -u
GODOT=$1; PROJECT=$2; HERE=$(cd "$(dirname "$0")" && pwd); TMP=$(mktemp -d); BAD=0

clean() {
	for n in casaA casaB routerA routerB red; do ip netns pids $n 2>/dev/null | xargs -r kill 2>/dev/null; ip netns del $n 2>/dev/null; done
}
trap clean EXIT
clean

ip netns add red
ip -n red link add br0 type bridge
ip -n red link set br0 up; ip -n red link set lo up
ip -n red addr add 203.0.113.1/24 dev br0; ip -n red addr add 203.0.113.2/24 dev br0
i=10
for x in A B; do
	ip netns add router$x; ip netns add casa$x
	ip link add wan$x type veth peer name p$x
	ip link set wan$x netns router$x; ip link set p$x netns red
	ip -n red link set p$x master br0 up
	ip link add lan$x type veth peer name eth$x
	ip link set lan$x netns router$x; ip link set eth$x netns casa$x
	ip -n router$x addr add 203.0.113.$i/24 dev wan$x; ip -n router$x link set wan$x up
	ip -n router$x addr add 10.$i.0.1/24 dev lan$x; ip -n router$x link set lan$x up
	ip -n casa$x addr add 10.$i.0.2/24 dev eth$x; ip -n casa$x link set eth$x up; ip -n casa$x link set lo up
	ip -n casa$x route add default via 10.$i.0.1
	ip netns exec router$x sysctl -qw net.ipv4.ip_forward=1
	# Nada entra si no responde a algo que salió.
	ip netns exec router$x iptables -P FORWARD DROP; ip netns exec router$x iptables -P INPUT DROP
	ip netns exec router$x iptables -A FORWARD -i lan$x -j ACCEPT
	ip netns exec router$x iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
	# Retraso como el de internet
	ip netns exec router$x tc qdisc add dev wan$x root netem delay 20ms 3ms loss 1%
	i=$((i + 10))
done
# Copia aparte: el perfil de AppArmor del paquete no le deja leer configuraciones de otra carpeta.
cp "$(command -v mosquitto)" $TMP/tablon
printf 'user root\nlistener 9001 203.0.113.1\nprotocol websockets\nallow_anonymous true\n' > $TMP/m.conf
ip netns exec red $TMP/tablon -c $TMP/m.conf > $TMP/mosquitto.log 2>&1 &
ip netns exec red python3 "$HERE/stun_server.py" 203.0.113.1:3478 203.0.113.2:3479 &
sleep 1
ip netns exec red ss -ltn | grep -q :9001 || { echo "[FAIL] el tablón de prueba no arranca"; cat $TMP/mosquitto.log; exit 1; }

router() { # router A|B normal|estricto
	ip netns exec router$1 iptables -t nat -F
	ip netns exec router$1 iptables -t nat -A POSTROUTING -o wan$1 -j MASQUERADE $([ $2 = estricto ] && echo --random-fully)
	ip netns exec router$1 conntrack -F > /dev/null 2>&1
}

peer() { # peer A|B host|guest secreto
	ip netns exec casa$1 env XDG_DATA_HOME=$TMP/$1 timeout 110 "$GODOT" --headless --path "$PROJECT" --script res://tests/tools/nat_peer.gd -- $2 $3 ws://203.0.113.1:9001/ 203.0.113.1:3478,203.0.113.2:3479 > $TMP/$2.log 2>&1
}

try() { # try nombre routerAnfitrión routerInvitado texto-esperado-en-el-invitado texto-en-el-anfitrión
	router A $2; router B $3
	local secret; secret=$(head -c 6 /dev/urandom | od -An -tx1 | tr -d ' \n')
	peer A host $secret & local h=$!
	peer B guest $secret
	[ "$4" = "RESULTADO guest: OK" ] || kill $(ip netns pids casaA) 2>/dev/null
	wait $h
	if grep -q "$4" $TMP/guest.log && grep -q "$5" $TMP/host.log && ! grep -q "SCRIPT ERROR" $TMP/*.log; then
		echo "[OK] $1: $(grep -h "RESULTADO guest\|PING" $TMP/guest.log $TMP/host.log | tr '\n' ' ')"
	else
		echo "[FAIL] $1"; tail -n 25 $TMP/host.log $TMP/guest.log; BAD=1
	fi
}

ip netns exec casaA ping -c1 -W1 10.20.0.2 > /dev/null && { echo "[FAIL] las casas se ven sin pasar por internet"; BAD=1; }
try "routers normales" normal normal "RESULTADO guest: OK" "SALA: open"
try "anfitrión con router estricto" estricto normal "RESULTADO guest: OK" "SALA: strict"
try "invitado con router estricto" normal estricto "RESULTADO guest: OK" "SALA: open"
try "routers estrictos en los dos lados" estricto estricto "otra persona cree la sala" "SALA: strict"
rm -rf $TMP
exit $BAD
