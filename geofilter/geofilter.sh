#!/bin/sh
# =====================================================================
#  Geo-Filter per Asuswrt-Merlin 3006.102.x
#  Filtro connessioni basato sulla distanza (stile NetDuma) per console
#  e PC da gioco.
#
#  Uso:  geofilter.sh install | uninstall | start | stop | restart
#                     status | check | flush
# =====================================================================

VERSION="1.9.10"
# Formato dei file di cache qui sotto (geo_cache ... decisions): va aumentato SOLO
# quando cambia il formato di uno di questi file. A ogni cambio il daemon li
# cancella e li ricostruisce (nuove richieste a ip-api).
CACHE_FORMAT=3
ADDON_DIR="/jffs/addons/geofilter"
SCRIPT_PATH="$ADDON_DIR/geofilter.sh"
PAGE_SRC="$ADDON_DIR/geofilter.asp"
WEB_DIR="/www/user/geofilter"          # servito come /user/geofilter/
TMP_DIR="/tmp/geofilter"
GEO_CACHE="$TMP_DIR/geo_cache"         # ip lat lon cc city epoch
PING_CACHE="$TMP_DIR/ping_cache"       # ip rtt epoch          (Ping Assist, ICMP)
LAT_CACHE="$TMP_DIR/lat_cache"         # ip rtt epoch  rtt: "85", "~85" (traceroute) o "-"
# hosts (e decisions, che il daemon copia in hosts), 16 colonne:
#   ip state dist dev cc city lat lon rtt lastseen kind rport bytes act lrtt origine
#   origine: 2 connessione aperta dal dispositivo, 1 aperta da fuori e il dispositivo
#   ha risposto, 0 aperta da fuori e mai risposta (il mittente puo' essere falso)
# Monitor Linea e Game Mode le leggono per posizione ($1 ip, $4 dev, $10 lastseen,
# $11 kind, $12 rport): se cambiano, aumenta CACHE_FORMAT e aggiorna anche
# update_match() in netmon/netmon.sh e scan_flows() in gamemode/gamemode.sh.
HOSTS_DB="$TMP_DIR/hosts"
ACTIVE="$TMP_DIR/active"
WAN_GEO="$TMP_DIR/wan_geo"            # lat lon cc city della connessione Internet
PID_FILE="$TMP_DIR/daemon.pid"
UPTIME="/proc/uptime"
RELOAD_FLAG="$TMP_DIR/reload"
IPSET_NAME="GeoFilterBlock"
WAIT_SET="GeoFilterWait"   # host che chiamano da fuori e aspettano un controllo (vedi fw_pair)
SET_MAX=131072             # voci al massimo in ciascuna delle due liste
CHAIN="GEOFILTER"
BLOCK_TIMEOUT=3600      # secondi di blocco per un host fuori raggio
PINGLIMIT_TIMEOUT=900   # secondi di blocco per un server con ping sopra il Ping Limit
LAT_TTL=$PINGLIMIT_TIMEOUT  # una misura di latenza vale quanto il blocco che puo' causare
LOGIN_GRACE=90          # secondi senza blocchi dopo un nuovo accesso a Call of Duty (vedi login_check)
LOOP_SECS=2             # intervallo di controllo connessioni
LOOKUP_MIN_INTERVAL=5   # ip-api.com: max 15 richieste batch al minuto
HOST_TTL=600            # per quanto tempo un host resta visibile sulla mappa
MAX_PINGS_PER_CYCLE=10  # Ping Assist: ping per giro, tutti insieme (al massimo ~1 s)
PINGS_INBOUND=3         # di cui riservati a chi chiama da fuori, se ce n'e' in attesa
WAIT_TIMEOUT=60         # secondi in lista d'attesa, rinnovati a ogni giro
MAX_INBOUND=1000        # host che chiamano da fuori seguiti insieme: gli altri aspettano
MAX_HISTORY=500         # host di quel tipo, non piu' collegati, tenuti nell'elenco
GEO_TTL=86400           # una posizione vale un giorno, poi si richiede
GEO_API="http://ip-api.com/batch?fields=status,query,lat,lon,countryCode,city"

[ -f /usr/sbin/helper.sh ] && . /usr/sbin/helper.sh

log() {
	logger -t "GeoFilter" "$*"
	[ -t 1 ] && echo "GeoFilter: $*"
	return 0    # senza terminale il test qui sopra vale 1: chi finisce con log restituirebbe errore
}

setting() {
	_v="$(am_settings_get "geofilter_$1" 2>/dev/null)"
	[ -z "$_v" ] && _v="$2"
	printf '%s' "$_v"
}

# Tiene solo indirizzi IPv4 validi da una lista separata da virgole/spazi
clean_ip_list() {
	echo "$1" | tr ',;' '  ' | tr -s ' ' '\n' |
		grep -E '^([0-9]{1,3}\.){3}[0-9]{1,3}$' | sort -u | tr '\n' ' '
}

# ---------------------------------------------------------------------
#  Profili gioco: stessi giochi del Game Mode, ma senza le porte dei servizi
#  di piattaforma (qui verrebbero bloccate). Porte UDP in formato iptables
#  multiport (max 15 porte, un intervallo conta 2). Due elenchi:
#   game_ports   porte "di entrambi i lati": la connessione e' di gioco se
#                la porta locale o quella remota e' nell'elenco; se anche la
#                porta remota lo e', l'altro capo e' un giocatore (peer, P2P)
#   game_rports  porte dei server: conta solo la porta remota, l'altro capo
#                e' sempre un server
#  Entrambi vuoti (profilo "all") = tutto il traffico UDP del dispositivo.
# ---------------------------------------------------------------------
GAME_KEYS="cod fortnite valorant apex eafc rocket overwatch steam psn xbox all custom"

game_ports() {
	case "$CFG_GAME" in
		cod)    echo "3074:3079" ;;      # Call of Duty / Warzone (console e PC)
		xbox)   echo "3074" ;;
		# porte 1-65535, intervalli crescenti, max 15 slot (limite di multiport)
		custom) setting ports '' | tr -d ' ' | tr '-' ':' | awk -F, '
			/^[0-9]+(:[0-9]+)?(,[0-9]+(:[0-9]+)?)*$/ {
				s = 0
				for (i = 1; i <= NF; i++) {
					n = split($i, a, ":")
					for (j = 1; j <= n; j++) if (a[j] + 0 < 1 || a[j] + 0 > 65535) exit
					if (n == 2 && a[1] + 0 >= a[2] + 0) exit
					s += n
				}
				if (s <= 15) print
			}' ;;
	esac
}

game_rports() {
	case "$CFG_GAME" in
		fortnite)  echo "9000:9100" ;;
		valorant)  echo "7000:8000,8180:8181" ;;
		apex)      echo "37000:40000" ;;
		eafc)      echo "3659,9000:9999" ;;        # EA Sports FC / Battlefield
		rocket)    echo "7000:9000" ;;
		overwatch) echo "26400:27000" ;;
		# esclusi i servizi di piattaforma, che il filtro bloccherebbe come server lontani:
		# client Steam 27015-27030, STUN Sony 3478-3479, Teredo Xbox 3544
		steam)     echo "27031:27200" ;;           # CS2, Dota 2, Steam Datagram Relay
		psn)       echo "3658" ;;                  # PlayStation Network
	esac
}

# Reti dei servizi online (matchmaking, login, relay): mai bloccate,
# ovunque si trovino, con qualsiasi profilo (anche "Tutti i giochi" e
# "Personalizzato" possono essere usati per giocare a Call of Duty).
#   Call of Duty: Demonware (Activision), AS60229 -> 185.34.106.0/23
SERVICE_NETS="185.34.106.0/23"

is_number() {
	echo "$1" | grep -qE '^-?[0-9]+(\.[0-9]+)?$'
}

# Percorso di un programma (nelle cartelle del PATH e in quelle di sistema).
# Non si usa "command -v": la busybox del firmware puo' non averlo, e "fc"
# e' anche un comando interno della shell (serve il programma vero).
find_bin() {
	_o="$IFS"; IFS=:
	for _b in $PATH:/bin:/sbin:/usr/bin:/usr/sbin; do
		[ -n "$_b" ] && [ -x "$_b/$1" ] && [ ! -d "$_b/$1" ] && { IFS="$_o"; echo "$_b/$1"; return 0; }
	done
	IFS="$_o"
	return 1
}

# Impostazione numerica intera (parte decimale tolta, default se non valida)
int_setting() {
	_v="$(setting "$1" "$2")"
	is_number "$_v" || _v="$2"
	printf '%s' "${_v%%.*}"
}

load_config() {
	# scadenza delle connessioni UDP. cat e non read: read di BusyBox legge un byte alla
	# volta, e i file di /proc/sys danno solo il primo ("1" invece di 180)
	UDP_TMAX="$(cat /proc/sys/net/netfilter/nf_conntrack_udp_timeout_stream 2>/dev/null)"
	case "$UDP_TMAX" in ''|*[!0-9]*) UDP_TMAX=180 ;; esac
	CFG_ENABLED="$(setting enabled 0)"
	CFG_MODE="$(setting mode filter)"
	CFG_LAT="$(setting lat 45.4642)"
	CFG_LON="$(setting lon 9.1900)"
	CFG_RADIUS="$(setting radius 1500)"
	CFG_DEVICES="$(clean_ip_list "$(setting devices '')")"
	CFG_PING="$(int_setting ping 0)"
	CFG_PINGLIMIT="$(int_setting pinglimit 0)"
	CFG_TCP="$(setting tcp 0)"
	CFG_ALLOW="$(clean_ip_list "$(setting allow '')")"
	CFG_DENY="$(clean_ip_list "$(setting deny '')")"
	is_number "$CFG_LAT" || CFG_LAT=45.4642
	is_number "$CFG_LON" || CFG_LON=9.1900
	is_number "$CFG_RADIUS" || CFG_RADIUS=1500
	[ "$CFG_MODE" = "spectate" ] || CFG_MODE="filter"
	CFG_GAME="$(setting game cod)"
	case " $GAME_KEYS " in *" $CFG_GAME "*) ;; *) CFG_GAME="cod" ;; esac
	CFG_PORTS="$(game_ports)"
	CFG_RPORTS="$(game_rports)"
	# con un profilo di gioco si filtra solo UDP: TCP e' login/store/download
	[ "$CFG_GAME" = "all" ] || CFG_TCP=0
	# profilo personalizzato senza porte valide: non filtrare nulla
	GAME_OK=1
	[ "$CFG_GAME" = "custom" ] && [ -z "$CFG_PORTS" ] && GAME_OK=0
	# filtro che blocca davvero (non disattivato, non spettatore)
	CFG_FILTER=0
	[ "$CFG_ENABLED" = "1" ] && [ "$CFG_MODE" = "filter" ] && CFG_FILTER=1
}

# ---------------------------------------------------------------------
#  Firewall
# ---------------------------------------------------------------------
fw_apply() {
	load_config
	# contatori di byte per connessione (servono a riconoscere il server della partita)
	[ -w /proc/sys/net/netfilter/nf_conntrack_acct ] && echo 1 > /proc/sys/net/netfilter/nf_conntrack_acct
	ipset create "$IPSET_NAME" hash:ip timeout "$BLOCK_TIMEOUT" maxelem "$SET_MAX" -exist 2>/dev/null
	ipset create "$WAIT_SET" hash:ip timeout "$WAIT_TIMEOUT" maxelem "$SET_MAX" -exist 2>/dev/null
	iptables -N "$CHAIN" 2>/dev/null
	iptables -F "$CHAIN"
	while iptables -D FORWARD -j "$CHAIN" 2>/dev/null; do :; done
	iptables -I FORWARD 1 -j "$CHAIN"

	[ "$CFG_FILTER" = "1" ] && [ "$GAME_OK" = "1" ] || return 0

	_protos="udp"
	[ "$CFG_TCP" = "1" ] && _protos="udp tcp"
	# i servizi online del gioco passano sempre, anche se finiti nella lista negati
	for net in $SERVICE_NETS; do
		iptables -A "$CHAIN" -s "$net" -j RETURN
		iptables -A "$CHAIN" -d "$net" -j RETURN
	done
	_fail=0; _wfail=0
	for dev in $CFG_DEVICES; do
		for proto in $_protos; do
			if [ -z "$CFG_PORTS" ] && [ -z "$CFG_RPORTS" ]; then
				fw_pair "" ""                            # profilo "all": tutte le porte
			fi
			[ -n "$CFG_PORTS" ] && fw_pair "--ports $CFG_PORTS" "--ports $CFG_PORTS"
			[ -n "$CFG_RPORTS" ] && fw_pair "--dports $CFG_RPORTS" "--sports $CFG_RPORTS"
		done
	done
	[ "$_fail" = "1" ] && log "ERRORE: regole di blocco non applicate (porte: ${CFG_PORTS:-} ${CFG_RPORTS:-}). Il filtro NON blocca."
	[ "$_wfail" = "1" ] && log "Lista d'attesa non disponibile: chi chiama da fuori passa finche' non e' controllato"
	deny_apply
}

# Mette nella lista dei blocchi, senza scadenza, gli IP negati dall'utente
deny_apply() {
	for ip in $CFG_DENY; do
		ipset add "$IPSET_NAME" "$ip" timeout 0 -exist 2>/dev/null
	done
	for ip in $CFG_ALLOW; do
		ipset del "$IPSET_NAME" "$ip" 2>/dev/null
	done
}

# Coppia di regole DROP per $dev/$proto (variabili di fw_apply):
# $1 = filtro porte verso il server (andata), $2 = filtro porte dal server (ritorno)
fw_pair() {
	# shellcheck disable=SC2086
	iptables -A "$CHAIN" -p "$proto" -s "$dev" ${1:+-m multiport $1} -m set --match-set "$IPSET_NAME" dst -j DROP || _fail=1
	# shellcheck disable=SC2086
	iptables -A "$CHAIN" -p "$proto" -d "$dev" ${2:+-m multiport $2} -m set --match-set "$IPSET_NAME" src -j DROP || _fail=1
	# lista d'attesa: scarta solo i pacchetti di chi ha aperto la connessione da fuori
	# (--ctdir ORIGINAL). Cio' che il dispositivo invia, e le risposte alle connessioni
	# aperte da lui, passano sempre: un pacchetto con il mittente falsificato non basta
	# a impedire al dispositivo di contattare un server. Eccezione: se il falso usa le
	# stesse porte, conntrack vede una connessione sola aperta da fuori e le risposte
	# del server aspettano il ping (per questo ping_hosts riserva PINGS_INBOUND posti)
	# shellcheck disable=SC2086
	iptables -A "$CHAIN" -p "$proto" -d "$dev" ${2:+-m multiport $2} -m conntrack --ctdir ORIGINAL -m set --match-set "$WAIT_SET" src -j DROP 2>/dev/null || _wfail=1
}

fw_remove() {
	while iptables -D FORWARD -j "$CHAIN" 2>/dev/null; do :; done
	iptables -F "$CHAIN" 2>/dev/null
	iptables -X "$CHAIN" 2>/dev/null
	ipset destroy "$IPSET_NAME" 2>/dev/null
	ipset destroy "$WAIT_SET" 2>/dev/null
}

# Le connessioni gia' accelerate in hardware (Broadcom flow cache)
# saltano iptables: dopo un nuovo blocco vanno svuotate.
flush_flows() {
	_fc="$(find_bin fc)" && "$_fc" flush >/dev/null 2>&1
	return 0
}

block_count() {
	ipset list "$IPSET_NAME" 2>/dev/null | grep -cE '^([0-9]{1,3}\.){3}[0-9]{1,3}'
}

# Solo i blocchi temporanei: le voci della lista Negati (timeout 0) vengono
# rimesse subito da fw_apply, quindi non contano come "sbloccate"
temp_block_count() {
	ipset list "$IPSET_NAME" 2>/dev/null | grep -E '^([0-9]{1,3}\.){3}[0-9]{1,3}' | grep -vc ' timeout 0$'
}

# ---------------------------------------------------------------------
#  Raccolta connessioni, geolocalizzazione, decisione
# ---------------------------------------------------------------------

# Output: dev ip proto rport kind bytes act origine  (solo IP pubblici remoti dei
# dispositivi filtrati; origine: 2, 1 o 0 come in hosts)
# In ordine di priorita': prima gli host contattati dal dispositivo, dal piu' trafficato;
# poi quelli che hanno chiamato da fuori e hanno avuto risposta, poi quelli senza risposta,
# in ordine di arrivo ($TMP_DIR/since: dev ip epoch). geo_lookup (100 IP per richiesta) e
# ping_hosts servono i primi della lista: cosi' chi manda pacchetti con mittenti falsi non
# passa davanti a nessuno, e chi e' in coda viene sempre servito.
# Di chi chiama da fuori se ne seguono al massimo MAX_INBOUND: gli altri finiscono in
# $TMP_DIR/overflow e aspettano bloccati (process_cycle), non passano senza controllo
collect_active() {
	: > "$ACTIVE"; : > "$TMP_DIR/overflow"
	[ -n "$CFG_DEVICES" ] && [ "$GAME_OK" = "1" ] || return 0
	_wan="$(nvram get wan0_ipaddr)"
	touch "$TMP_DIR/since"
	: > "$TMP_DIR/since.new"; : > "$TMP_DIR/login.new"
	awk -v login="$TMP_DIR/login.new" -v now="$(date +%s)" -v devs=" $CFG_DEVICES " -v wan="$_wan" -v tcp="$CFG_TCP" -v ports="$CFG_PORTS" -v rports="$CFG_RPORTS" -v svc="$SERVICE_NETS" -v excl="$MATCH_EXCLUDE" '
	BEGIN {
		np = ranges(ports, lo, hi); nr = ranges(rports, rlo, rhi); ne = ranges(excl, elo, ehi)
		all = (np == 0 && nr == 0)
		nd = split(devs, dv, " ")
		ns = (svc == "") ? 0 : split(svc, sv, " ")
		for (k = 1; k <= ns; k++) { split(sv[k], c, "/"); sbase[k] = ip2n(c[1]); ssize[k] = 2 ^ (32 - c[2]) }
	}
	# "3074:3079,9000" -> L[k] e H[k], restituisce il numero di intervalli
	function ranges(str, L, H,  n, k, pr, ab) {
		n = (str == "") ? 0 : split(str, pr, ",")
		for (k = 1; k <= n; k++) { L[k] = pr[k] + 0; H[k] = (split(pr[k], ab, ":") == 2) ? ab[2] + 0 : L[k] }
		return n
	}
	# la porta v sta in uno degli n intervalli?
	function inr(v, n, L, H,  k) {
		for (k = 1; k <= n; k++) if (v + 0 >= L[k] && v + 0 <= H[k]) return 1
		return 0
	}
	function ip2n(ip,  o) { split(ip, o, "."); return ((o[1] * 256 + o[2]) * 256 + o[3]) * 256 + o[4] }
	# IP dei servizi online del gioco (mai bloccati)
	function service(ip,  n, k) {
		n = ip2n(ip)
		for (k = 1; k <= ns; k++) if (n >= sbase[k] && n < sbase[k] + ssize[k]) return 1
		return 0
	}
	# la connessione usa una porta del profilo gioco? (elenco "entrambi i lati"
	# su una porta qualsiasi, elenco dei server sulla porta remota rp)
	function portok(rp,  i) {
		if (all || inr(rp, nr, rlo, rhi)) return 1
		for (i = 4; i <= NF; i++)
			if ($i ~ /^(sport|dport)=/ && inr(substr($i, index($i, "=") + 1), np, lo, hi)) return 1
		return 0
	}
	# la riga contiene un dispositivo filtrato? Controllo veloce e piu largo di
	# quello vero (che segue): serve solo a scartare subito le righe estranee
	function hasdev(  k) {
		for (k = 1; k <= nd; k++) if (index($0, "src=" dv[k] " ")) return 1
		return 0
	}
	function priv(ip,  o) {
		split(ip, o, ".")
		if (o[1]==10 || o[1]==127 || o[1]==0 || o[1]>=224) return 1
		if (o[1]==192 && o[2]==168) return 1
		if (o[1]==172 && o[2]>=16 && o[2]<=31) return 1
		if (o[1]==169 && o[2]==254) return 1
		if (o[1]==100 && o[2]>=64 && o[2]<=127) return 1
		return 0
	}
	FILENAME == ARGV[1] { first[$1 " " $2] = $3; next }
	$1=="ipv4" {
		p=$3
		# accesso al gioco: TCP 3074 verso i servizi online (serve a login_check)
		if (p == "tcp" && $6 == "ESTABLISHED" && $10 == "dport=3074" && index(devs, " " substr($7, 5) " ") && service(substr($8, 5)))
			print substr($7, 5), substr($9, 7) > login
		if (p!="udp" && !(p=="tcp" && tcp=="1")) next
		if (!hasdev()) next
		# tupla originale (s1 d1 sp1 dp1) e sorgente della risposta (s2)
		s1=d1=sp1=dp1=s2=""; b = 0
		for (i=4; i<=NF; i++) {
			if ($i ~ /^bytes=/)      b += substr($i, 7) + 0   # byte (se il kernel ha l accounting)
			else if ($i ~ /^src=/)        { if (s1 == "") s1 = substr($i, 5); else if (s2 == "") s2 = substr($i, 5) }
			else if ($i ~ /^dst=/)   { if (d1 == "") d1 = substr($i, 5) }
			else if ($i ~ /^sport=/) { if (sp1 == "") sp1 = substr($i, 7) }
			else if ($i ~ /^dport=/) { if (dp1 == "") dp1 = substr($i, 7) }
		}
		if (index(devs, " " s1 " "))      { dev = s1; peer = d1; rp = dp1 }   # partita dal dispositivo
		else if (index(devs, " " s2 " ")) { dev = s2; peer = s1; rp = sp1 }   # partita dall esterno
		else next
		if (peer == wan || priv(peer)) next
		if (!portok(rp)) next
		# server dedicato: porta remota fuori dall elenco "entrambi i lati" (o nell elenco
		# dei server); peer: giocatore che usa le stesse porte del dispositivo
		kind = all ? "host" : (inr(rp, np, lo, hi) ? "peer" : "server")
		if (service(peer)) kind = "service"
		# traffico negli ultimi ~10 s: il timer della connessione e vicino al massimo
		act = ($5 + 0 >= tmax - 10) ? 1 : 0
		key = dev " " peer
		# priorita: tutto il traffico della coppia, e chi ha aperto la connessione
		tot[key] += b
		o = (dev == s1) ? 2 : ($0 ~ /\[UNREPLIED\]/) ? 0 : 1
		if (o > org[key] + 0) org[key] = o
		# profilo "tutti i giochi": video (QUIC 443), download TCP, VPN e videochiamate non
		# possono essere la partita. Traffico e attivita (usati solo per riconoscerla)
		# contano solo per UDP verso una porta remota >= 1024 non esclusa
		can = !all || (p == "udp" && rp + 0 >= 1024 && !inr(rp, ne, elo, ehi))
		if (!(key in info)) order[++nk] = key
		if (!(key in info) || (can && !(key in bytes))) info[key] = dev " " peer " " p " " rp " " kind
		if (!can) next
		bytes[key] += b
		if (act) active[key] = 1
	}
	END {
		for (j = 1; j <= nk; j++) {
			key = order[j]
			t = (key in first) ? first[key] : now
			w = now - t; if (w < 0) w = 0; if (w > 999999) w = 999999
			b = (tot[key] > 999999999) ? 999999999 : tot[key]
			o = org[key] + 0
			# chiave a larghezza fissa (sotto 2^31 per il %d di busybox): basta sort -r
			print o sprintf("%09d%09d", (o == 2) ? b : w, (o == 2) ? w : 0), t, info[key], bytes[key] + 0, (key in active) ? 1 : 0, o
		}
	}' "$TMP_DIR/since" tmax="${UDP_TMAX:-180}" \
		/proc/net/nf_conntrack 2>/dev/null | sort -r |
	awk -v max="$MAX_INBOUND" -v since="$TMP_DIR/since.new" -v over="$TMP_DIR/overflow" '
		{ print $3, $4, $2 > since }
		$10 < 2 && ++n > max { if ($7 != "service") print $4, $10 > over; next }
		{ print $3, $4, $5, $6, $7, $8, $9, $10 }' > "$ACTIVE"
	mv -f "$TMP_DIR/since.new" "$TMP_DIR/since"
}

# Il server della partita e' quello con la velocita' di traffico piu' alta
# (byte/s tra due controlli), sopra MATCH_MIN_RATE. Lo marca con kind "match".
# Warzone dal menu sonda decine di data center con pochi pacchetti: quelle
# connessioni sono "attive" ma quasi senza traffico, quindi restano "server".
# Aggiunge a ogni riga il campo 15 = velocita' in byte/s (0 se non nota).
# Candidati: "server" (profilo gioco), "host" (profilo Tutti i giochi) e,
# nel profilo personalizzato, anche "peer" (il server puo' usare le stesse porte).
# Il traffico e' contato per coppia dispositivo+IP (campo 4 + campo 1).
# Il campo 15 in ingresso e' la latenza da evaluate ("?" = mai misurata): se
# il server della partita non e' ancora stato misurato avvia latency_probe in
# background (poi il campo 15 diventa la velocita'): il risultato arriva in pochi secondi e serve sia
# al riquadro sulla mappa sia al Ping Limit. Usa _now di process_cycle.
# Nel profilo "Tutti i giochi" non sono una partita le porte MATCH_EXCLUDE (VPN, STUN,
# Zoom, Google Meet) e i flussi sopra MATCH_MAX_RATE (streaming, download): stessi
# valori di AUTO_EXCLUDE e MAX_RATE in gamemode/gamemode.sh.
MATCH_MIN_RATE=2000
MATCH_MAX_RATE=150000
MATCH_EXCLUDE="1194,1701,3478:3481,4500,5349,8801:8810,19302:19309,51820"
mark_match_server() {
	touch "$TMP_DIR/bytes_prev"
	# quando process_cycle non blocca, nemmeno qui un server "pinglimit" va
	# escluso dalla partita
	_blk=0
	can_block && _blk=1
	_need="$(awk -v now="$_now" -v minrate="$MATCH_MIN_RATE" -v maxrate="$MATCH_MAX_RATE" -v game="$CFG_GAME" \
		-v filter="$_blk" -v dec="$TMP_DIR/decisions.new" -v prev="$TMP_DIR/bytes_prev.new" '
	function cand(k) { return k == "server" || k == "host" || (k == "peer" && game == "custom") }
	# esclusi: bloccati, negati, in analisi; scartati per ping alto solo se il
	# filtro li blocca davvero (in modalita spettatore restano il server partita)
	function excl(s) { return s == "blocked" || s == "denylist" || s == "pending" || (s == "pinglimit" && filter == 1) }
	BEGIN { printf "" > dec; printf "" > prev }
	FILENAME == ARGV[1] { pb[$1, $2] = $3; pt[$1, $2] = $4; next }
	{
		row[++n] = $0; unk[n] = ($15 == "?"); key = $1 SUBSEP $4; r = 0
		if ((key in pb) && now > pt[key] && $13 + 0 >= pb[key] + 0) r = int(($13 - pb[key]) / (now - pt[key]))
		rate[n] = r
		if (cand($11) && $14 == 1 && $16 != "0" && r >= minrate && !($11 == "host" && r > maxrate) && !excl($2))
			if (!best || r > br) { best = n; br = r }
	}
	END {
		for (i = 1; i <= n; i++) {
			$0 = row[i]
			if (i == best) { $11 = "match"; if (unk[i]) need = $1 }
			$15 = rate[i]
			print > dec
			print $1, $4, $13 + 0, now > prev
		}
		if (need != "") print need
	}' "$TMP_DIR/bytes_prev" "$TMP_DIR/decisions")"
	mv -f "$TMP_DIR/decisions.new" "$TMP_DIR/decisions"
	mv -f "$TMP_DIR/bytes_prev.new" "$TMP_DIR/bytes_prev"
	[ -n "$_need" ] && latency_probe "$_need"
}

# Funzioni awk per la distanza in km tra due punti (usate da min_rtt e evaluate)
AWK_DIST='
function rad(d) { return d * 3.14159265358979 / 180 }
function dist(a1, o1, a2, o2,  dl, dn, h) {
	dl = rad(a2 - a1); dn = rad(o2 - o1)
	h = sin(dl/2)^2 + cos(rad(a1)) * cos(rad(a2)) * sin(dn/2)^2
	return 2 * 6371 * atan2(sqrt(h), sqrt(1 - h))
}
'

# Meta' del ping minimo possibile verso il server $1, in ms: distanza tra la
# connessione Internet (WAN_GEO) e il server, con la fibra a ~100 km per ms di
# andata e ritorno. Non stampa nulla se una delle due posizioni manca.
min_rtt() {
	[ -s "$WAN_GEO" ] && [ -s "$GEO_CACHE" ] || return 0
	awk -v ip="$1" "$AWK_DIST"'
	FILENAME == ARGV[1] { a1 = $1; o1 = $2; next }
	$1 == ip && $2 != "x" && $3 != "x" { a2 = $2; o2 = $3; ok = 1 }
	END { if (ok) printf "%.1f\n", dist(a1, o1, a2, o2) / 200 }' "$WAN_GEO" "$GEO_CACHE"
}

# Misura la latenza di un server in background (una misura alla volta).
#  1) ping ICMP x3, si tiene il minimo (metodo "icmp");
#  2) se il server non risponde al ping (tipico dei server Azure di Call of
#     Duty) si usa traceroute e si prende l'ultimo router che risponde lungo il
#     percorso (metodo "hop"): sta nel data center del server, quindi la stima
#     e' di poco inferiore al ping reale.
# Scrive in LAT_CACHE: ip rtt epoch  (rtt "~N" se da traceroute, "-" se nessuna misura)
latency_probe() {
	mkdir "$TMP_DIR/probe.lock" 2>/dev/null || return 0
	(
		_r="$(ping -c 3 -W 1 "$1" 2>/dev/null | sed -n 's#.*= \([0-9]*\)[.0-9]*/.*#\1#p')"
		if [ -z "$_r" ] && _tr="$(find_bin traceroute)"; then
			# si ferma dopo 6 salti consecutivi senza risposta (traceroute riceve SIGPIPE).
			# Se rispondono solo i primi 2 salti (modem, primo router del provider) la
			# stima sarebbe falsamente bassa: in quel caso la misura resta "-"
			# Se il percorso si spegne poco dopo il provider, l'ultimo salto e' vicino a casa e
			# i suoi pochi ms non dicono nulla del server: la stima vale solo se e' almeno
			# meta' del minimo per quella distanza (come hop_near in netmon.sh)
			_min="$(min_rtt "$1")"
			_r="$("$_tr" -n -q 2 -w 1 -m 30 "$1" 2>/dev/null | awk -v min="${_min:-0}" '
				!/^ *[0-9]+ / { next }
				{
					b = ""
					for (i = 2; i < NF; i++) if ($(i + 1) == "ms" && (b == "" || $i + 0 < b + 0)) b = $i
					if (b != "") { last = b; hop = $1 + 0; miss = 0 } else if (++miss >= 6) exit
				}
				END { if (last != "" && hop >= 3 && last + 0 >= min + 0) print "~" int(last + 0.5) }')"
		fi
		# ora di fine misura: la validita' (LAT_TTL) copre tutto il blocco che ne segue
		echo "$1 ${_r:--} $(date +%s)" >> "$LAT_CACHE"
		rmdir "$TMP_DIR/probe.lock"
	) </dev/null >/dev/null 2>&1 &
}

# Funzioni awk per le risposte di ip-api.com. Arrivano in HTTP semplice, quindi chi sta
# sul percorso puo' falsificarle: si leggono solo i primi byte (dd), i testi sono corti e
# senza caratteri pericolosi, le coordinate devono essere numeri veri ed entro i limiti
# (finiscono in status.js senza virgolette)
AWK_GEO='
function gs(r, k,  m) {
	if (!match(r, "\"" k "\":\"[^\"]*\"")) return "?"
	m = substr(r, RSTART + length(k) + 4, RLENGTH - length(k) - 5)
	# conserva le lettere accentate (UTF-8); toglie spazi e caratteri pericolosi per JSON/HTML/CSV
	gsub(/[[:space:][:cntrl:]"\\<>&;]/, "_", m)
	if (length(m) > 60) { m = substr(m, 1, 60); sub(/[^ -~]+$/, "", m) }
	return (m == "" ? "?" : m)
}
function country(r,  m) { m = gs(r, "countryCode"); return (m ~ /^[A-Z][A-Z]$/) ? m : "--" }
function coord(r, k, max,  m) {
	if (!match(r, "\"" k "\":[^,}]*")) return "x"
	m = substr(r, RSTART + length(k) + 3, RLENGTH - length(k) - 3)
	return (length(m) <= 20 && m ~ /^-?(0|[1-9][0-9]*)(\.[0-9]+)?$/ && m + 0 >= -max && m + 0 <= max) ? m : "x"
}
'

geo_lookup() {
	_now=$(date +%s)
	[ $((_now - LAST_LOOKUP)) -lt $LOOKUP_MIN_INTERVAL ] && return 0
	# nell'ordine di priorita' di ACTIVE, ogni IP una volta sola
	awk 'FILENAME==ARGV[1] { known[$1]=1; next } !($2 in known) { known[$2]=1; print $2 }' \
		"$GEO_CACHE" "$ACTIVE" | head -n 100 > "$TMP_DIR/lookup"
	[ -s "$TMP_DIR/lookup" ] || return 0
	LAST_LOOKUP=$_now
	_json="[$(awk '{ printf "%s\"%s\"", (NR>1 ? "," : ""), $1 }' "$TMP_DIR/lookup")]"
	curl -s -m 8 -X POST -H "Content-Type: application/json" --data "$_json" "$GEO_API" 2>/dev/null |
	dd bs=1 count=40960 2>/dev/null |     # 100 risposte vere ne occupano meno della meta'
	awk -v now="$_now" "$AWK_GEO"'
	# solo gli indirizzi richiesti, una volta ciascuno
	FILENAME == ARGV[1] { req[$1] = 1; next }
	{
		q = gs($0, "query"); if (!(q in req)) next
		delete req[q]
		la = lo = "x"
		if (gs($0, "status") == "success") { la = coord($0, "lat", 90); lo = coord($0, "lon", 180) }
		if (la == "x" || lo == "x") { print q, "x", "x", "--", "?", now; next }
		print q, la, lo, country($0), gs($0, "city"), now
	}' "$TMP_DIR/lookup" RS='}' - >> "$GEO_CACHE"
}

# Output: dev ip state dist cc city lat lon kind rport bytes act lrtt origine
# lrtt = latenza da latency_probe: "N", "~N" (traceroute), "-" (nessuna risposta), "?" (mai misurata).
# Ping Limit: un host nel raggio (o non localizzato) con latenza misurata sopra
# la soglia diventa "pinglimit" e viene bloccato come quelli fuori raggio.
evaluate() {
	awk -v hlat="$CFG_LAT" -v hlon="$CFG_LON" -v R="$CFG_RADIUS" \
	    -v allow=" $CFG_ALLOW " -v deny=" $CFG_DENY " \
	    -v now="$_now" -v ttl="$LAT_TTL" -v plim="$CFG_PINGLIMIT" "$AWK_DIST"'
	FILENAME == ARGV[1] { lat[$1]=$2; lon[$1]=$3; cc[$1]=$4; city[$1]=$5; next }
	FILENAME == ARGV[2] { if (now - $3 < ttl) lr[$1] = $2; next }
	{
		ip = $2
		if ($5 == "service") st = "service"
		else if (index(allow, " " ip " ")) st = "allowlist"
		else if (index(deny, " " ip " ")) st = "denylist"
		else if (!(ip in lat)) st = "pending"
		else if (lat[ip] == "x") st = "unknown"
		else st = ""
		d = -1
		if ((ip in lat) && lat[ip] != "x") {
			d = int(dist(hlat, hlon, lat[ip], lon[ip]))
			if (st == "") st = (d <= R) ? "inside" : "outside"
		}
		la = (ip in lat) ? lat[ip] : "x"; lo = (ip in lon) ? lon[ip] : "x"
		c = (ip in cc) ? cc[ip] : "--"; ci = (ip in city) ? city[ip] : "?"
		lt = (ip in lr) ? lr[ip] : "?"
		v = lt; sub(/^~/, "", v)
		if (plim > 0 && (st == "inside" || st == "unknown") && v ~ /^[0-9]+$/ && v + 0 > plim) st = "pinglimit"
		print $1, ip, st, d, c, ci, la, lo, $5, $4, $6, $7, lt, $8
	}' "$GEO_CACHE" "$LAT_CACHE" "$ACTIVE"
}

# Ping Assist: misura gli host fuori raggio che non hanno una misura recente, al massimo
# MAX_PINGS_PER_CYCLE per giro e tutti insieme. Prima gli host contattati dal dispositivo,
# poi gli altri, sempre nell'ordine di ACTIVE. Usa _now.
ping_hosts() {
	_pids=""
	for _ip in $(awk -v now="$_now" -v lt="$LAT_TTL" -v max="$MAX_PINGS_PER_CYCLE" -v res="$PINGS_INBOUND" '
		FILENAME == ARGV[1] { if (now - $3 < lt && $2 ~ /^[0-9]+$/) ok[$1] = 1; next }
		FILENAME == ARGV[2] { if (now - $3 < 300) ok[$1] = 1; next }
		$3 == "outside" && !($2 in ok) { ok[$2] = 1; if ($14 == 2) a[++na] = $2; else if (nb < max) b[++nb] = $2 }
		END {
			if (res > nb + 0) res = nb + 0
			for (i = 1; i <= na && i <= max - res; i++) { print a[i]; n++ }
			for (i = 1; i <= nb && n < max; i++) { print b[i]; n++ }
		}
	' "$LAT_CACHE" "$PING_CACHE" "$TMP_DIR/eval"); do
		(
			_r="$(ping -c 1 -W 1 "$_ip" 2>/dev/null | sed -n 's/.*time=\([0-9.]*\).*/\1/p' | cut -d. -f1)"
			echo "$_ip ${_r:--} $_now" >> "$PING_CACHE"
		) &
		_pids="$_pids $!"
	done
	# solo questi: latency_probe puo' essere ancora in corso
	# shellcheck disable=SC2086
	[ -n "$_pids" ] && wait $_pids
	return 0
}

# Avvio di Call of Duty: subito dopo l'accesso ai servizi online il gioco sonda
# decine di data center e resta fermo ("In attesa dell'inventario") finche' non
# rispondono; a gioco avviato invece tollera i blocchi. A ogni nuovo accesso si
# tolgono i blocchi temporanei e per LOGIN_GRACE secondi non se ne aggiungono.
# Un accesso e' nuovo se la coppia "dispositivo porta" non c'era al giro prima.
# Non contano: il primo giro (avvio del daemon o Applica: il gioco puo' essere gia'
# aperto) e una riconnessione durante una partita.
login_check() {
	_now=$(date +%s)
	if [ "$GRACE_UNTIL" -gt 0 ] && { [ "$_now" -ge "$GRACE_UNTIL" ] || [ $((GRACE_UNTIL - _now)) -gt "$LOGIN_GRACE" ]; }; then
		GRACE_UNTIL=0
		[ "$CFG_FILTER" = "1" ] && log "Avvio del gioco finito: il filtro riprende a bloccare"
	fi
	[ -f "$TMP_DIR/login.new" ] || return 0
	touch "$TMP_DIR/login"
	_dev=""
	[ "$LOGIN_SEED" = "0" ] && _dev="$(awk -v now="$_now" '
		FILENAME == ARGV[1] { old[$1 " " $2] = 1; next }
		FILENAME == ARGV[2] { if ($11 == "match" && now - $10 < 15) busy[$4] = 1; next }
		!(($1 " " $2) in old) && !($1 in busy) { print $1; exit }
	' "$TMP_DIR/login" "$HOSTS_DB" "$TMP_DIR/login.new")"
	mv -f "$TMP_DIR/login.new" "$TMP_DIR/login"
	LOGIN_SEED=0
	[ -n "$_dev" ] && [ "$CFG_FILTER" = "1" ] || return 0
	GRACE_UNTIL=$((_now + LOGIN_GRACE))
	log "Avvio del gioco su $_dev: sbloccati $(temp_block_count) host, nessun nuovo blocco per $LOGIN_GRACE secondi"
	ipset flush "$IPSET_NAME" 2>/dev/null
	ipset flush "$WAIT_SET" 2>/dev/null
	deny_apply
}

# In questo momento il filtro deve bloccare? No con impostazioni appena cambiate
# (il prossimo giro ricarica la configurazione) e durante l'avvio del gioco
can_block() {
	[ "$CFG_FILTER" = "1" ] && [ ! -f "$RELOAD_FLAG" ] && [ "$GRACE_UNTIL" = "0" ]
}

process_cycle() {
	collect_active
	login_check
	[ -s "$ACTIVE" ] || return 0
	geo_lookup
	_now=$(date +%s)
	evaluate > "$TMP_DIR/eval"
	[ "$CFG_PING" -gt 0 ] 2>/dev/null && ping_hosts
	_blk=0
	can_block && _blk=1
	: > "$TMP_DIR/set.block"; : > "$TMP_DIR/set.wait"; touch "$TMP_DIR/wait0"
	if [ "$_blk" = "1" ]; then
		ipset list "$IPSET_NAME" > "$TMP_DIR/set.block" 2>/dev/null
		ipset list "$WAIT_SET" > "$TMP_DIR/set.wait" 2>/dev/null
	fi
	# Un solo awk decide tutto e prepara i comandi per due soli "ipset restore": con un
	# processo per indirizzo, molti mittenti (anche falsi) rallenterebbero il filtro.
	# Un host fuori raggio che aspetta il ping di Ping Assist resta "pending": se lo ha
	# contattato il dispositivo passa, come chi non e' ancora localizzato, ed e' tra i
	# primi a essere misurato; se ha chiamato da fuori va nella lista d'attesa.
	awk -v now="$_now" -v blk="$_blk" -v assist="${CFG_PING:-0}" -v plim="${CFG_PINGLIMIT:-0}" -v lt="$LAT_TTL" \
	    -v bto="$BLOCK_TIMEOUT" -v pto="$PINGLIMIT_TIMEOUT" -v wto="$WAIT_TIMEOUT" \
	    -v bset="$IPSET_NAME" -v wset="$WAIT_SET" -v allow=" $CFG_ALLOW " \
	    -v brst="$TMP_DIR/block.rst" -v wrst="$TMP_DIR/wait.rst" -v newf="$TMP_DIR/newblocks" \
	    -v w0f="$TMP_DIR/wait0.new" '
	# in attesa, con la sua origine (0 o 1). Le connessioni con traffico nei due sensi
	# possono essere accelerate e saltare iptables: alla prima volta vanno svuotate
	function hold(ip, o) {
		if (o == 1 && (!(ip in inw) || (ip in w0))) fresh = 1
		if (!(ip in wait) || o > wait[ip]) wait[ip] = o
	}
	BEGIN { printf "" > brst; printf "" > wrst; printf "" > w0f; nb = 0 }
	FILENAME == ARGV[1] { if ($2 == "timeout") inb[$1] = 1; next }
	FILENAME == ARGV[2] { if ($2 == "timeout") inw[$1] = 1; next }
	# misura ICMP di latency_probe, poi quella di Ping Assist. Le stime "~N" da
	# traceroute non valgono: sono piu basse del ping reale e farebbero passare
	# server lontani. Un ping riuscito vale, anche se scaduto, finche non arriva quello nuovo
	FILENAME == ARGV[3] { if (now - $3 < lt && $2 ~ /^[0-9]+$/) lat[$1] = $2; next }
	FILENAME == ARGV[4] { if ($2 != "-" || now - $3 < 300) png[$1] = $2; else delete png[$1]; next }
	FILENAME == ARGV[5] { w0[$1] = 1; next }
	FILENAME == ARGV[6] {
		if (blk && !($1 in inb) && !index(allow, " " $1 " ")) hold($1, $2 + 0)
		next
	}
	{
		dev = $1; ip = $2; st = $3; lrtt = $13; rtt = "-"
		if (st == "outside" && assist > 0) {
			rtt = (ip in lat) ? lat[ip] : (ip in png) ? png[ip] : "wait"
			if (rtt == "wait") {
				st = "pending"; rtt = "-"
				if (blk && $14 < 2) hold(ip, $14 + 0)
			} else if (rtt != "-" && rtt + 0 <= assist && (plim <= 0 || rtt + 0 <= plim)) {
				# Ping Assist non fa passare chi supera il Ping Limit
				st = "assist"
				# bloccato prima (es. un ping perso): ora passa, quindi si sblocca subito
				if (ip in inb) { print "del " bset " " ip > brst; delete inb[ip] }
			}
		}
		# ping mostrato: quello di Ping Assist, altrimenti la latenza misurata
		if (rtt == "-" && lrtt != "?" && lrtt != "") rtt = lrtt
		# durata del blocco secondo il motivo (0 = non si blocca)
		to = (st == "outside" || st == "denylist") ? bto : (st == "pinglimit") ? pto : 0
		if (to && blk) {
			if (st == "outside") st = "blocked"
			# la regola DROP agisce su ogni pacchetto (anche connessioni gia
			# aperte) e solo sulle porte del gioco: le altre connessioni restano
			if (!(ip in inb)) { inb[ip] = 1; add[++nb] = "add " bset " " ip " timeout " to; fresh = 1 }
		}
		# gia controllato e ammesso (anche per un altro dispositivo): non deve aspettare
		if (st != "pending") seen[ip] = 1
		# campo 15 = lrtt, usato e poi sostituito da mark_match_server
		print ip, st, $4, dev, $5, $6, $7, $8, rtt, now, $9, $10 + 0, $11 + 0, $12 + 0, lrtt, $14 + 0
	}
	END {
		for (i = 1; i <= nb; i++) print add[i] > brst
		for (ip in inw) if (!(ip in wait) || (ip in seen)) print "del " wset " " ip > wrst
		for (ip in wait) if (!(ip in seen)) {
			print "add " wset " " ip " timeout " wto > wrst
			if (wait[ip] == 0) print ip > w0f
		}
		if (fresh) print "" > newf
	}' "$TMP_DIR/set.block" "$TMP_DIR/set.wait" "$LAT_CACHE" "$PING_CACHE" "$TMP_DIR/wait0" "$TMP_DIR/overflow" "$TMP_DIR/eval" > "$TMP_DIR/decisions"
	mv -f "$TMP_DIR/wait0.new" "$TMP_DIR/wait0"
	if [ "$_blk" = "1" ] && [ ! -f "$RELOAD_FLAG" ]; then
		set_restore "$TMP_DIR/block.rst"
		set_restore "$TMP_DIR/wait.rst"
	fi
	mark_match_server
	if [ -f "$TMP_DIR/newblocks" ]; then
		rm -f "$TMP_DIR/newblocks"
		flush_flows
	fi
}

# Esegue i comandi ipset del file $1; se falliscono (es. lista piena) lo scrive nel log,
# al massimo una volta all'ora
set_restore() {
	[ -s "$1" ] || return 0
	ipset -exist restore < "$1" 2>/dev/null && return 0
	[ $((_now - SET_ERR)) -lt 3600 ] && return 0
	SET_ERR=$_now
	log "ERRORE: lista dei blocchi non aggiornata del tutto (piena?): alcuni host non sono bloccati"
}

# Geolocalizza l'IP pubblico del router (richiesta senza IP = chi chiama)
geo_wan() {
	curl -s -m 8 "http://ip-api.com/json/?fields=status,lat,lon,countryCode,city" 2>/dev/null |
	dd bs=1 count=1024 2>/dev/null |
	awk "$AWK_GEO"'
	{
		la = coord($0, "lat", 90); lo = coord($0, "lon", 180)
		if (gs($0, "status") == "success" && la != "x" && lo != "x") print la, lo, country($0), gs($0, "city")
		exit
	}' > "$WAN_GEO.new"
	if [ -s "$WAN_GEO.new" ]; then mv -f "$WAN_GEO.new" "$WAN_GEO"; else rm -f "$WAN_GEO.new"; fi
}

merge_hosts() {
	_now=$(date +%s)
	touch "$TMP_DIR/decisions"
	# i piu' recenti stanno in cima. Degli host che hanno chiamato da fuori se ne tengono
	# MAX_HISTORY: con mittenti falsi sempre nuovi l'elenco crescerebbe senza limite
	awk -v now="$_now" -v ttl="$HOST_TTL" -v max="$MAX_HISTORY" '
		FILENAME == ARGV[1] { seen[$1] = 1; print; next }
		!($1 in seen) && (now - $10) < ttl && ($16 == "2" || ++n <= max) { print }
	' "$TMP_DIR/decisions" "$HOSTS_DB" > "$HOSTS_DB.new"
	mv -f "$HOSTS_DB.new" "$HOSTS_DB"
	: > "$TMP_DIR/decisions"
}

# --- durata di un controllo e carico del router, per la riga in fondo alla pagina ---
# (blocco uguale in geofilter.sh, netmon.sh e gamemode.sh: se cambia uno, cambiano tutti)
# CS: centesimi di secondo da /proc/uptime, senza altri processi. Solo il resto di
# 1000000 s, perche' i conti della shell del router sono a 32 bit; "1xx - 100" evita
# che 08 e 09 siano letti come numeri ottali
now_cs() { _cu=0.00; read -r _cu _ 2>/dev/null < "$UPTIME"; CS=$((${_cu%.*} % 1000000 * 100 + 1${_cu#*.} - 100)); }
# MS: quanto e' durato il controllo iniziato al centesimo $1; vuoto = nessun controllo
sample_ms() { now_cs; MS=$(((CS - $1) * 10)); [ "$MS" -ge 0 ] || MS=0; }
# parte comune di status.js
foot_js() {
	_ld=""; read -r _ld _ 2>/dev/null < /proc/loadavg
	printf '"ms":%s,"load":"%s","every":%s,' "${MS:-null}" "$_ld" "$1"
}

write_status() {
	_now=$(date +%s)
	_out="$WEB_DIR/status.js"
	mkdir -p "$WEB_DIR"
	{
		printf 'var gf_status={'
		foot_js "$LOOP_SECS"
		printf '"ver":"%s","time":%s,"enabled":%s,"mode":"%s","blocked":%s,"grace":%s,"wan":' \
			"$VERSION" "$_now" "${CFG_ENABLED:-0}" "$CFG_MODE" "$(block_count)" \
			"$([ "${GRACE_UNTIL:-0}" -gt "$_now" ] && echo $((GRACE_UNTIL - _now)) || echo 0)"
		# posizione approssimativa della connessione Internet (per "Autolocalizza")
		if [ -s "$WAN_GEO" ]; then
			awk '{ printf "{\"lat\":%s,\"lon\":%s,\"cc\":\"%s\",\"city\":\"%s\"}", $1, $2, $3, $4 }' "$WAN_GEO"
		else
			printf 'null'
		fi
		printf ',"hosts":['
		awk -v now="$_now" '
		function num(v) { return (v ~ /^-?(0|[1-9][0-9]*)(\.[0-9]+)?$/) ? v : "null" }
		{
			k = ($11 == "") ? "host" : $11; rp = ($12 == "") ? 0 : $12
			printf "%s[\"%s\",\"%s\",%s,\"%s\",\"%s\",\"%s\",%s,%s,\"%s\",%d,\"%s\",%d,%d]", (NR>1 ? "," : ""),
				$1, $2, num($3), $4, $5, $6, num($7), num($8), $9, now - $10, k, rp, $15 + 0
		}' "$HOSTS_DB"
		printf '],"devices":['
		awk '
		{
			n = $4; gsub(/[^A-Za-z0-9._-]/, "", n); if (n == "") n = "*"
			printf "%s[\"%s\",\"%s\",\"%s\"]", (NR>1 ? "," : ""), $3, $2, n
		}' /var/lib/misc/dnsmasq.leases 2>/dev/null
		printf ']};\n'
	} > "$_out.tmp"
	mv -f "$_out.tmp" "$_out"
}

run_daemon() {
	mkdir -p "$TMP_DIR" "$WEB_DIR"
	# un solo daemon: un secondo daemon con la configurazione vecchia continuerebbe
	# a bloccare anche dopo aver disattivato il filtro
	kill_daemons
	echo $$ > "$PID_FILE"
	# cache con un formato diverso (non una versione qualsiasi): si ricostruisce.
	# Solo dopo kill_daemons: il daemon vecchio riscriverebbe i file nel formato vecchio
	_cv=""; read -r _cv 2>/dev/null < "$TMP_DIR/cache_ver"
	if [ "$_cv" != "$CACHE_FORMAT" ]; then
		rm -f "$GEO_CACHE" "$PING_CACHE" "$HOSTS_DB" "$TMP_DIR/decisions" "$WAN_GEO" "$LAT_CACHE" "$TMP_DIR/bytes_prev"
		echo "$CACHE_FORMAT" > "$TMP_DIR/cache_ver"
	fi
	touch "$GEO_CACHE" "$PING_CACHE" "$LAT_CACHE" "$HOSTS_DB"
	rmdir "$TMP_DIR/probe.lock" 2>/dev/null   # misura interrotta da un daemon precedente
	# alla chiusura toglie il file PID solo se e' ancora il suo (non quello di un
	# daemon nuovo, avviato mentre questo finiva il suo "sleep")
	trap '[ "$(cat "$PID_FILE" 2>/dev/null)" = "$$" ] && rm -f "$PID_FILE"; exit 0' TERM INT
	load_config
	LAST_LOOKUP=0; SET_ERR=0
	LOGIN_SEED=1; GRACE_UNTIL=0   # vedi login_check
	_tick=0
	log "Daemon avviato (v$VERSION)"
	while true; do
		if [ -f "$RELOAD_FLAG" ]; then
			rm -f "$RELOAD_FLAG"
			load_config
			# le decisioni dell'ultimo giro e l'elenco host sono della configurazione
			# vecchia: li svuota il daemon stesso, cosi' merge_hosts non puo' riportarli
			: > "$TMP_DIR/decisions"
			: > "$HOSTS_DB"
			LOGIN_SEED=1
		fi
		if [ "$CFG_ENABLED" = "1" ] && [ -n "$CFG_DEVICES" ]; then
			now_cs; _s0="$CS"
			process_cycle
			sample_ms "$_s0"
		else
			MS=""
		fi
		# posizione della connessione: subito, poi ogni ~6 ore (o finche' non riesce)
		if [ ! -s "$WAN_GEO" ] && [ $((_tick % 30)) -eq 0 ] || [ $((_tick % 10800)) -eq 1 ]; then
			geo_wan
		fi
		_tick=$((_tick + 1))
		# aggiorna lo stato per la pagina web ogni ~4 secondi
		if [ $((_tick % 2)) -eq 0 ]; then
			merge_hosts
			write_status
		fi
		# evita che le cache crescano senza limite
		if [ $((_tick % 150)) -eq 0 ]; then
			# le ultime 5000 posizioni, piu' quelle degli host collegati ora; mai quelle
			# scadute, cosi' una risposta sbagliata non resta fino al riavvio
			touch "$ACTIVE"
			awk -v n="$(wc -l < "$GEO_CACHE")" -v now="$(date +%s)" -v ttl="$GEO_TTL" '
				FILENAME == ARGV[1] { use[$2] = 1; next }
				now - $6 < ttl && (FNR > n - 5000 || ($1 in use))' "$ACTIVE" "$GEO_CACHE" > "$GEO_CACHE.new" && mv -f "$GEO_CACHE.new" "$GEO_CACHE"
			tail -n 2000 "$PING_CACHE" > "$PING_CACHE.new" && mv -f "$PING_CACHE.new" "$PING_CACHE"
			tail -n 500 "$LAT_CACHE" > "$LAT_CACHE.new" && mv -f "$LAT_CACHE.new" "$LAT_CACHE"
		fi
		sleep "$LOOP_SECS"
	done
}

daemon_running() {
	[ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null
}

start_daemon() {
	mkdir -p "$TMP_DIR"
	# lock atomico: due avvii ravvicinati (Applica premuto due volte, eventi
	# simultanei) non devono lanciare due daemon
	# lock rimasto da un avvio interrotto (piu' vecchio di 1 minuto): si toglie
	# (date -r: il find del router non ha -mmin ne' -maxdepth)
	_m="$(date -r "$TMP_DIR/start.lock" +%s 2>/dev/null)" &&
		[ $(($(date +%s) - _m)) -gt 60 ] && rmdir "$TMP_DIR/start.lock" 2>/dev/null
	mkdir "$TMP_DIR/start.lock" 2>/dev/null || return 0
	if ! daemon_running; then
		nohup sh "$SCRIPT_PATH" daemon >/dev/null 2>&1 &
		echo $! > "$PID_FILE"
	fi
	rmdir "$TMP_DIR/start.lock"
}

# Ferma ogni processo del daemon, anche quelli rimasti senza file PID, tranne
# chi la chiama. ps scrive su file e non dentro $(...): una subshell avrebbe la
# stessa riga di comando del daemon e verrebbe scambiata per un altro daemon.
kill_daemons() {
	mkdir -p "$TMP_DIR"
	ps w > "$TMP_DIR/ps.$$" 2>/dev/null
	# qui ps ha gia' finito: nella subshell gira solo awk
	_pids=$(awk -v self="$$" '/geofilter\.sh daemon/ && $1 != self { print $1 }' "$TMP_DIR/ps.$$")
	rm -f "$TMP_DIR/ps.$$"
	[ -z "$_pids" ] && return 0
	# shellcheck disable=SC2086
	kill $_pids 2>/dev/null
	# il daemon esce solo quando finisce il comando in corso (curl ha -m 8): aspetta
	# fino a 10 s, poi chiude a forza chi resta (non deve scrivere dopo chi lo sostituisce)
	_w=0
	while [ -n "$_pids" ] && [ "$_w" -lt 10 ]; do
		sleep 1; _w=$((_w + 1))
		_pids=$(for _p in $_pids; do kill -0 "$_p" 2>/dev/null && echo "$_p"; done)
	done
	# shellcheck disable=SC2086
	[ -n "$_pids" ] && kill -9 $_pids 2>/dev/null
	return 0
}

stop_daemon() {
	kill_daemons
	rm -f "$PID_FILE"
}

# ---------------------------------------------------------------------
#  Interfaccia web (Merlin Addon API)
# ---------------------------------------------------------------------
# La nostra voce di menu si riconosce dal nome della scheda: niente regex sul
# nome della pagina (user1.asp non deve toccare user10.asp di un altro addon)
MENU_TAG='tabName: "Geo-Filter"'

# modifica /tmp/menuTree.js riscrivendo lo stesso file: sed -i lo rinomina e,
# se il file e' occupato da un bind mount, fallisce con "Device or resource busy"
menutree_sed() {
	sed "$1" /tmp/menuTree.js > /tmp/menuTree.js.gf && cat /tmp/menuTree.js.gf > /tmp/menuTree.js
	rm -f /tmp/menuTree.js.gf
}

remount_menutree() {
	umount /www/require/modules/menuTree.js 2>/dev/null
	mount -o bind /tmp/menuTree.js /www/require/modules/menuTree.js
}

# Le pagine utente (/www/user/userN.asp) e /tmp/menuTree.js sono condivisi
# fra gli addon e all avvio partono insieme: un lock evita che due addon
# prendano lo stesso slot o si cancellino a vicenda la voce di menu.
# Due lock: la cartella /tmp/addons_webui.lock (fra i nostri addon) e il
# flock su /tmp/addonwebui.lock, lo standard della Addons API di Merlin
# usato da Arteria e dagli altri addon di terzi. Il file si apre in append
# (mai troncato) sul descrittore 9. BusyBox flock non ha -w: si riprova
# con -n per al massimo 30 s, poi si va avanti comunque come prima.
ui_lock() {
	_uil=0; UI_LOCKED=0
	while ! mkdir /tmp/addons_webui.lock 2>/dev/null; do
		_uil=$((_uil + 1))
		[ $_uil -ge 30 ] && break
		sleep 1
	done
	# dopo 30 s si va avanti senza: il lock resta di chi lo ha preso
	[ $_uil -lt 30 ] && UI_LOCKED=1
	_uil=0
	# un exec fallito chiuderebbe la shell: niente lock se non e un file
	if [ ! -d /tmp/addonwebui.lock ] && [ ! -L /tmp/addonwebui.lock ]; then
		exec 9>>/tmp/addonwebui.lock
		while ! flock -n -x 9 2>/dev/null; do
			_uil=$((_uil + 1))
			[ $_uil -ge 30 ] && break
			sleep 1
		done
	fi
}
ui_unlock() {
	flock -u 9 2>/dev/null
	exec 9>&-
	[ "$UI_LOCKED" = 1 ] && rmdir /tmp/addons_webui.lock 2>/dev/null
	UI_LOCKED=0
}
# Posto della voce di menu: Traffic Analyzer, dopo Statistic. Il firmware nasconde quel
# menu senza il motore Trend Micro (bwdpi) o fuori dalla modalita' router: li' _ta
# resta vuoto e la voce va nel menu Game / System Info.
menu_ta() {
	_ta=""
	case " $(nvram get rc_support) " in *" bwdpi "*) ;; *) return 0 ;; esac
	case "$(nvram get sw_mode)" in ''|1) ;; *) return 0 ;; esac
	menu_block | grep -q '^[[:space:]]*{url: "TrafficAnalyzer_Statistic.asp", tabName:' && _ta="TrafficAnalyzer_Statistic.asp"
	return 0
}
# righe di menuTree.js dove deve stare la voce: il blocco Traffic Analyzer
menu_block() { sed -n '/index: "menu_TrafficAnalyzer"/,/index: "menu_/p' /tmp/menuTree.js; }
# vero se la voce c'e' gia', nel menu giusto
menu_ok() {
	if [ -n "$_ta" ]; then menu_block; else cat /tmp/menuTree.js; fi | grep -qF "url: \"$am_webui_page\", $MENU_TAG"
}
mount_ui() {
	ui_lock
	# lo slot gia' usato, se contiene ancora questa pagina: am_get_webui_page la riconosce solo
	# se il contenuto e' identico, e dopo un aggiornamento la vecchia copia restava in un altro slot
	_old="$(cat "$TMP_DIR/page" 2>/dev/null)"
	if [ -n "$_old" ] && grep -qF "<title>Geo-Filter</title>" "/www/user/$_old" 2>/dev/null; then
		am_webui_page="$_old"
	else
		am_get_webui_page "$PAGE_SRC"
	fi
	if [ "$am_webui_page" = "none" ]; then
		log "Nessuno slot libero per la pagina web (max 20 addon)"
		ui_unlock
		return 1
	fi
	cp -f "$PAGE_SRC" "/www/user/$am_webui_page"
	mkdir -p "$TMP_DIR" "$WEB_DIR"
	echo "$am_webui_page" > "$TMP_DIR/page"

	if [ ! -f /tmp/menuTree.js ]; then
		cp /www/require/modules/menuTree.js /tmp/
		remount_menutree
	fi
	menu_ta
	if ! menu_ok; then
		# eventuale voce rimasta da una pagina precedente
		menutree_sed "/$MENU_TAG/d"
		_anchor=""
		for a in $_ta Advanced_GameBoost_Content.asp Tools_Sysinfo.asp Tools_OtherSettings.asp; do
			if grep -q "^[[:space:]]*{url: \"$a\", tabName:" /tmp/menuTree.js; then _anchor="$a"; break; fi
		done
		if [ -n "$_anchor" ]; then
			menutree_sed "/^[[:space:]]*{url: \"$_anchor\", tabName:/a {url: \"$am_webui_page\", $MENU_TAG},"
			remount_menutree
		else
			log "Voce di menu non aggiunta: apri direttamente http://router/$am_webui_page"
		fi
	fi
	ui_unlock
	log "Pagina web montata come $am_webui_page"
}

unmount_ui() {
	ui_lock
	_page="$(cat "$TMP_DIR/page" 2>/dev/null)"
	if [ -z "$_page" ]; then
		am_get_webui_page "$PAGE_SRC"
		_page="$am_webui_page"
	fi
	if [ -n "$_page" ] && [ "$_page" != "none" ]; then
		if [ -f /tmp/menuTree.js ]; then
			menutree_sed "/$MENU_TAG/d"
			remount_menutree
		fi
		rm -f "/www/user/$_page"
	fi
	rm -rf "$WEB_DIR"
	ui_unlock
}

# ---------------------------------------------------------------------
#  Installazione
# ---------------------------------------------------------------------
add_hook() {
	_f="/jffs/scripts/$1"
	[ -f "$_f" ] || printf '#!/bin/sh\n\n' > "$_f"
	grep -q "# GeoFilter" "$_f" || echo "$2 # GeoFilter" >> "$_f"
	chmod 755 "$_f"
}

remove_hook() {
	[ -f "/jffs/scripts/$1" ] && sed -i '/# GeoFilter/d' "/jffs/scripts/$1"
}

set_default() {
	[ -z "$(am_settings_get "geofilter_$1")" ] && am_settings_set "geofilter_$1" "$2"
}

do_install() {
	if [ ! -f /usr/sbin/helper.sh ]; then
		echo "Errore: serve Asuswrt-Merlin con supporto Addon API."
		exit 1
	fi
	if [ ! -f "$PAGE_SRC" ]; then
		echo "Errore: manca $PAGE_SRC. Copia entrambi i file in $ADDON_DIR."
		exit 1
	fi
	if [ "$(nvram get jffs2_scripts)" != "1" ]; then
		echo "Attivo 'Enable JFFS custom scripts and configs'..."
		nvram set jffs2_scripts=1
		nvram commit
	fi
	chmod 755 "$SCRIPT_PATH"
	set_default enabled 0
	set_default mode filter
	set_default lat 45.4642
	set_default lon 9.1900
	set_default radius 1500
	set_default ping 0
	set_default pinglimit 0
	set_default tcp 0
	set_default game cod

	add_hook services-start "sh $SCRIPT_PATH startup &"
	add_hook firewall-start "sh $SCRIPT_PATH firewall"
	add_hook service-event "case \"\$2\" in geofilter*) sh $SCRIPT_PATH service_event \"\$1\" \"\$2\" & ;; esac"

	do_startup
	echo ""
	echo "Geo-Filter $VERSION installato."
	echo "Apri l'interfaccia web del router: la pagina 'Geo-Filter' e' in $(cat "$TMP_DIR/page" 2>/dev/null)"
	echo "(nel menu Traffic Analyzer, o Game / System Info se manca). Ricarica la pagina con Ctrl+F5."
}

do_uninstall() {
	stop_daemon
	fw_remove
	unmount_ui
	remove_hook services-start
	remove_hook firewall-start
	remove_hook service-event
	rm -rf "$TMP_DIR"
	sed -i '/^geofilter_/d' /jffs/addons/custom_settings.txt 2>/dev/null
	echo "Geo-Filter rimosso. Per cancellare i file: rm -rf $ADDON_DIR"
}

do_startup() {
	mkdir -p "$TMP_DIR"
	mount_ui
	fw_apply
	start_daemon
}

do_restart() {
	load_config
	# Applica (e ogni riavvio) sblocca sempre tutti i server
	if [ "$CFG_FILTER" = "1" ]; then
		log "Impostazioni applicate: sbloccati $(temp_block_count) host (quelli fuori raggio verranno ribloccati se il gioco li ricontatta)"
	else
		log "Filtro non attivo: sbloccati $(temp_block_count) host"
	fi
	# il flag va messo PRIMA di svuotare l'ipset: un giro del daemon gia' in
	# corso (con la vecchia configurazione) lo vede e non aggiunge nuovi blocchi
	touch "$RELOAD_FLAG"
	# tutti i blocchi vengono rimossi; se il filtro e' attivo verranno rivalutati
	# con le nuove impostazioni, se e' disattivato (o spettatore) restano sbloccati
	ipset flush "$IPSET_NAME" 2>/dev/null
	ipset flush "$WAIT_SET" 2>/dev/null
	# anche le misure di latenza: un server scartato per ping alto va rimisurato,
	# altrimenti verrebbe ribloccato subito con la misura vecchia
	rm -f "$HOSTS_DB" "$PING_CACHE" "$LAT_CACHE"
	touch "$HOSTS_DB" "$PING_CACHE" "$LAT_CACHE"
	fw_apply
	flush_flows
	start_daemon
}

do_status() {
	load_config
	echo "Geo-Filter $VERSION"
	if daemon_running; then echo "  Daemon:      attivo (PID $(cat "$PID_FILE"))"; else echo "  Daemon:      fermo"; fi
	echo "  Abilitato:   $CFG_ENABLED   Modalita': $CFG_MODE"
	echo "  Gioco:       $CFG_GAME   Porte: ${CFG_PORTS:--}   Porte server: ${CFG_RPORTS:--}"
	echo "  Servizi mai bloccati: $SERVICE_NETS"
	echo "  Casa:        $CFG_LAT, $CFG_LON   Raggio: $CFG_RADIUS km"
	echo "  Dispositivi: ${CFG_DEVICES:-nessuno}"
	echo "  Ping Assist: $CFG_PING ms   Ping Limit: $CFG_PINGLIMIT ms   Anche TCP: $CFG_TCP"
	echo "  Host bloccati ora: $(block_count)"
	echo "  Pagina web:  $(cat "$TMP_DIR/page" 2>/dev/null)"
}

# ---------------------------------------------------------------------
#  check: dice se questo router ha cio' che serve all'addon, anche prima
#  di installarlo (sh <addon>.sh check). Non cambia le impostazioni.
#  Questo blocco (ck_*) e' identico in geofilter.sh, netmon.sh e
#  gamemode.sh: se lo cambi, cambialo in tutti e tre.
# ---------------------------------------------------------------------
CK_ISSUES="https://github.com/Uncle-Disturbo/router-geofilter/issues"

# Testo in italiano ($1) o in inglese ($2), come le pagine
ck_t() { if [ "$CK_EN" = 1 ]; then echo "$2"; else echo "$1"; fi; }

# Una riga del risultato: $1 OK|WARN|FAIL|INFO, $2 voce, $3 italiano, $4 inglese
ck() {
	case "$1" in
		OK)   _s="ok" ;;
		WARN) _s="!!"; CK_WARN=$((CK_WARN + 1)) ;;
		FAIL) _s="NO"; CK_FAIL=$((CK_FAIL + 1)) ;;
		*)    _s="--" ;;
	esac
	printf '  %s  %-13s %s\n' "$_s" "$2" "$(ck_t "$3" "${4:-$3}")"
}

# Programma che deve esserci ($3 = FAIL) o che serve a una sola funzione ($3 = WARN)
ck_bin() {   # $1 nome, $2 voce, $3 FAIL|WARN, $4 italiano, $5 inglese (cosa manca senza)
	if _p="$(find_bin "$1")"; then ck OK "$2" "$_p"; else ck "$3" "$2" "$1 non trovato: $4" "$1 not found: $5"; fi
}

# Estensione di iptables (match -m o target -j): $1 m|j, $2 nome
ck_ipt() {
	if iptables -"$1" "$2" --help >/dev/null 2>&1; then ck OK "iptables" "-$1 $2"
	else ck FAIL "iptables" "-$1 $2 non disponibile" "-$1 $2 not available"; fi
}

ck_common() {
	CK_WARN=0; CK_FAIL=0
	CK_EN=1; case "$(nvram get preferred_lang 2>/dev/null)" in IT|it) CK_EN=0 ;; esac
	_m="$(nvram get odmpid 2>/dev/null)"; [ -n "$_m" ] || _m="$(nvram get productid 2>/dev/null)"
	CK_MODEL="$_m"
	_b="$(nvram get buildno 2>/dev/null)"; _x="$(nvram get extendno 2>/dev/null)"
	# 3006: firmver 3.0.0.6 e buildno 102.x = 3006.102.x; prima: buildno 388.x, 386.x
	[ "$(nvram get firmver 2>/dev/null)" = "3.0.0.6" ] && _b="3006.$_b"
	ck INFO "Model" "${_m:-?}"
	ck INFO "Firmware" "${_b:-?}${_x:+_$_x}"
	ck INFO "Kernel" "$(uname -r 2>/dev/null) $(uname -m 2>/dev/null)"

	if [ -f /usr/sbin/helper.sh ] && type am_get_webui_page >/dev/null 2>&1; then
		ck OK "Merlin API" "addon API presente (helper.sh)" "addon API present (helper.sh)"
	else
		ck FAIL "Merlin API" "manca: serve Asuswrt-Merlin 384.15 o successivo (il firmware ASUS originale non va)" \
			"missing: needs Asuswrt-Merlin 384.15 or later (stock ASUS firmware will not work)"
	fi
	case "$_b" in
		3006.*) ck OK "Version" "famiglia 3006, quella provata" "3006 family, the tested one" ;;
		388.*|386.*) ck WARN "Version" "$_b: dovrebbe funzionare, ma non e' stato provato" "$_b: should work, but it has not been tested" ;;
		*) ck WARN "Version" "${_b:-?}: non provato" "${_b:-?}: not tested" ;;
	esac

	if [ -d /jffs ] && [ -w /jffs ]; then
		if [ "$(nvram get jffs2_scripts 2>/dev/null)" = "1" ]; then ck OK "JFFS" "/jffs scrivibile, script personalizzati attivi" "/jffs writable, custom scripts enabled"
		else ck WARN "JFFS" "script personalizzati spenti: install li accende" "custom scripts disabled: install turns them on"; fi
	else
		ck FAIL "JFFS" "/jffs mancante o non scrivibile" "/jffs missing or not writable"
	fi
	if [ -r /proc/net/nf_conntrack ]; then ck OK "conntrack" "/proc/net/nf_conntrack"
	else ck FAIL "conntrack" "/proc/net/nf_conntrack non leggibile" "/proc/net/nf_conntrack not readable"; fi
	ck_bin awk "awk" FAIL "gli script non funzionano" "the scripts will not run"

	_p="$(nvram get wan0_proto 2>/dev/null)"
	case "$_p" in pppoe|pptp|l2tp) _w="$(nvram get wan0_pppoe_ifname 2>/dev/null)" ;; *) _w="$(nvram get wan0_ifname 2>/dev/null)" ;; esac
	if [ -n "$_w" ] && [ -d "/sys/class/net/$_w" ]; then ck OK "WAN" "$_w (${_p:-?})"
	else ck WARN "WAN" "interfaccia di wan0 non trovata (${_w:-vuota}, ${_p:-?})" "wan0 interface not found (${_w:-empty}, ${_p:-?})"; fi
	set -- $(nvram get wans_dualwan 2>/dev/null)
	if [ -n "$2" ] && [ "$2" != "none" ]; then
		ck WARN "Dual WAN" "attiva ($1 + $2): gli addon usano solo la prima WAN (wan0)" "enabled ($1 + $2): the add-ons use the first WAN only (wan0)"
	fi
}

# Avviso IPv6 attivo: $1 italiano, $2 inglese (cosa non funziona su IPv6)
ck_v6() {
	case "$(nvram get ipv6_service 2>/dev/null)" in ''|disabled) ;; *) ck WARN "IPv6" "$1" "$2" ;; esac
}

ck_end() {
	echo
	if [ "$CK_FAIL" -gt 0 ]; then
		ck_t "Risultato: NON compatibile (problemi bloccanti: $CK_FAIL, avvisi: $CK_WARN)" "Result: NOT compatible (blocking problems: $CK_FAIL, warnings: $CK_WARN)"
	elif [ "$CK_WARN" -gt 0 ]; then
		ck_t "Risultato: compatibile, avvisi: $CK_WARN (righe con !!)" "Result: compatible, warnings: $CK_WARN (lines marked !!)"
	else
		ck_t "Risultato: compatibile" "Result: compatible"
	fi
	# il router provato, senza problemi: niente invito ad aprire una issue
	case "$CK_FAIL$CK_WARN:$CK_MODEL" in
		00:GT-AX11000_[Pp][Rr][Oo]) ;;
		*) ck_t "Router diverso dal GT-AX11000 Pro o qualcosa non va? Incolla questo risultato in una issue: $CK_ISSUES" \
			"Router other than the GT-AX11000 Pro, or something wrong? Paste this output in an issue: $CK_ISSUES" ;;
	esac
	[ "$CK_FAIL" -eq 0 ]
}

do_check() {
	echo "Geo-Filter $VERSION check"
	ck_common
	ck_bin iptables "iptables" FAIL "il filtro non puo' bloccare" "the filter cannot block"
	ck_ipt m set
	ck_ipt m multiport
	if iptables -m conntrack --help 2>&1 | grep -q ctdir; then ck OK "iptables" "-m conntrack --ctdir"
	else ck WARN "iptables" "conntrack --ctdir assente: chi chiama da fuori passa finche' non e' controllato" \
		"conntrack --ctdir missing: hosts calling from outside pass until they are checked"; fi
	_s="GFcheck$$"
	if ! find_bin ipset >/dev/null; then
		ck_bin ipset "ipset" FAIL "il filtro non puo' bloccare" "the filter cannot block"
	elif ipset create "$_s" hash:ip timeout 60 2>/dev/null; then
		ipset destroy "$_s" 2>/dev/null
		ck OK "ipset" "hash:ip timeout"
	else
		ck FAIL "ipset" "non crea un set hash:ip con timeout" "cannot create a hash:ip set with timeout"
	fi
	ck_bin curl "curl" FAIL "niente posizione dei server (ip-api.com)" "no server locations (ip-api.com)"
	ck_bin ping "ping" WARN "niente Ping Assist e Ping Limit" "no Ping Assist and Ping Limit"
	ck_bin traceroute "traceroute" WARN "niente ping al salto per i server che non rispondono" "no hop ping for servers that block ping"
	ck_v6 "attivo: il filtro vede e blocca solo le connessioni IPv4" "enabled: the filter sees and blocks IPv4 connections only"
	ck_end
}

case "$1" in
	install)    do_install ;;
	uninstall)  do_uninstall ;;
	startup)    do_startup ;;
	remount)    unmount_ui; rm -f "$TMP_DIR/page"; mount_ui; echo "Pagina aggiornata: ricarica il browser con Ctrl+F5" ;;
	start)      fw_apply; start_daemon ;;
	stop)       stop_daemon; fw_remove ;;
	restart)    do_restart ;;
	firewall)   fw_apply ;;
	# "Sblocca tutti" salva anche le impostazioni: il flag le fa ricaricare al daemon
	# e, messo prima dello svuotamento, evita che un giro in corso riblocchi subito
	flush)      touch "$RELOAD_FLAG"; ipset flush "$IPSET_NAME" 2>/dev/null; ipset flush "$WAIT_SET" 2>/dev/null; fw_apply; flush_flows
	            rm -f "$HOSTS_DB" "$LAT_CACHE"; touch "$HOSTS_DB" "$LAT_CACHE" ;;
	daemon)     run_daemon ;;
	status)     do_status ;;
	check)      do_check ;;
	service_event)
		case "$3" in
			geofilter)      do_restart ;;
			geofilterflush) sh "$SCRIPT_PATH" flush ;;
		esac
		;;
	*)
		echo "Uso: $0 {install|uninstall|start|stop|restart|status|check|flush|remount}"
		exit 1
		;;
esac
