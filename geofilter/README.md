# Geo-Filter for Asuswrt-Merlin

NetDuma-style geo-filter, tested on the GT-AX11000 Pro (Asuswrt-Merlin 3006.102.x). Also tested by users on the RT-AX88U Pro, the RT-AX86U and the GT-BE98 (REAPER firmware). On other routers run `geofilter.sh check` first: see [Compatibility](../README.md#compatibility).
It limits online matches to servers and players within a radius of your home.

![Geo-Filter](../docs/screenshots/geofilter-top.png)

## Features
- **Game selection**: the filter only acts on the traffic of the chosen game.
  - *Call of Duty / Warzone*: UDP ports 3074-3079. Voice chat, video apps, login and downloads are not touched.
  - The same games as Game Mode, filtered on the UDP ports of their servers: *Fortnite* (9000-9100),
    *Valorant* (7000-8000, 8180-8181), *Apex Legends* (37000-40000), *EA Sports FC / Battlefield*
    (3659, 9000-9999), *Rocket League* (7000-9000), *Overwatch* (26400-27000),
    *CS2 / Dota 2 / Steam* (27031-27200), *PlayStation Network* (3658), *Xbox Live* (3074).
    Platform service ports (Steam client 27015-27030, Sony NAT test 3478-3479,
    Xbox Teredo 3544) are not filtered, otherwise they would be blocked as distant servers.
    Valorant, EA FC and Rocket League use wide ranges, so other UDP apps on the device that use
    those ports (e.g. Zoom 8801-8810) can be blocked if their server is out of range.
    In CS2 official matchmaking only Valve's relays are visible, not the game servers: see [Limits](../README.md#limits).
    For games with dedicated servers only the remote port counts, so other apps on the device
    that happen to use a local port in that range are not touched.
  - *All games*: all UDP traffic of the device, as in the first version.
  - With every profile, the Activision/Demonware online services (185.34.106.0/23) are never blocked.
  - When Call of Duty signs in, blocking pauses for 90 seconds and the temporary blocks are removed: at startup the game probes dozens of data centers and would otherwise hang on the loading screen ("Waiting for inventory"). IPs in your Deny list stay blocked. You can leave the filter on when you start the game.
  - *Custom*: enter the game's UDP ports yourself (e.g. `3074-3079,9000`, max 15).
- **Interactive map** in the router's web interface. Drag the house to move the center,
  drag the dot on the edge (or the slider) to change the radius, or search for a city.
- **Tilted map and globe**: two more views next to the flat map, drawn in Arteria's style
  (line icons, dark labels, pipes with packets: blue towards home, orange towards the server).
  The *tilted map* shows the real map seen at an angle, with servers on stands and the faraway
  ones on the edge in their direction; the *globe* shows arcs from home to each server and can be
  dragged to rotate. Both zoom with the mouse wheel (after a click on the map, or with Ctrl) or the + / − buttons (the house button goes back
  home), and the tilted map moves when dragged with the mouse.

  | Tilted map | Globe |
  |---|---|
  | ![Tilted map](../docs/screenshots/geofilter-tilt.png) | ![Globe](../docs/screenshots/geofilter-globe.png) |

  Tap a server for its details and the Allow/Deny buttons. They only display:
  change home and radius in the flat map, with the search or with the slider.
- **One map style for all three views ("neon coast")**: near-black sea, slightly lighter land,
  coastlines drawn as a glowing blue line and country borders dashed in the same blue. The flat map
  no longer uses OpenStreetMap tiles: it draws the same coastlines as the other two views (so it has
  no street or city names). The browser loads them once (Natural Earth 1:110m, public domain,
  `world-atlas` package, about 100 KB) from cdn.jsdelivr.net; the chosen view is remembered by that browser.
- **Main cities**: each country's capital and largest cities (up to 5 for the biggest countries,
  381 in all, Natural Earth 1:50m, built into the page) are labelled in the same neon style on all
  three maps: a blue diamond and name, capitals in spaced capitals. The most important come first;
  labels that would cover another label, home or a server are skipped. On the flat map more cities
  appear as you zoom in (only capitals when zoomed far out); the globe starts with the 25 most important and adds more as you zoom in. They are only a reference: not clickable.
- **Match server on the map**: only the server where the match is being played is highlighted,
  with an icon, a line from home and a box with city, distance and ping. The other servers
  (the ones Warzone "probes" from the menu) and the players stay as colored dots. The router
  recognises it because it has ongoing traffic and the most bytes exchanged. With *All games*, only
  UDP flows to remote ports from 1024 up and below 150 KB/s count, so a video or a download is not taken for a match.
- **Table**: shows the last 10 connections; the CSV contains all of the last 10 minutes.
- **Locate me**: places the house using the browser's GPS/Wi-Fi (only if you open the router
  interface over HTTPS), otherwise uses the estimated position of your Internet connection.
- **Download CSV**: exports the detected connections and opens directly in Excel. Text that would be read as a formula gets an apostrophe in front.
- **Filter mode**: blocks hosts outside the radius.
- **Spectator mode**: shows on the map where servers and players are, without blocking anything.
- **Ping Assist**: allows hosts outside the radius if their ping is below a threshold (up to 10 are measured
  at once). While it waits for its ping, a server your device contacted stays reachable; a host that
  called from outside is held back.
- **Ping Limit**: as soon as it recognises the match server the router measures its latency
  (ping; if the server does not answer, like Call of Duty's Azure servers, it uses traceroute and takes
  the last router of the data center, shown with `~`). If it exceeds the threshold (e.g. 60 ms) the server
  is blocked for 15 minutes even if it is inside the radius: the match stops and the game looks for
  another one. If the last router that answers is too close to home for the server's distance, the
  latency counts as unknown and the server is not blocked. Measurements stay valid for 15 minutes. In Spectator mode the server is only flagged.
- **Allow/Deny lists**: with the buttons in the table or on the map dots.
- **Multiple devices**: filters only the chosen consoles/PCs; the rest of the network is not touched.
- **Preview**: when you change the radius you immediately see which hosts would enter or leave.
- **Unblock all**: removes all temporary blocks at once and saves the settings.
  **Apply** (and the Allow/Deny buttons) also unblocks all servers: with the filter on,
  out-of-range servers are blocked again as soon as the game contacts them.
- **Italian / English**: the page is in Italian if the router interface is in Italian,
  in English with any other language (CSV included, with a comma as separator).

## How it works
1. Every 2 seconds the router reads the active connections (`/proc/net/nf_conntrack`)
   of the filtered devices.
2. New IPs are geolocated with ip-api.com (in batches of 100, max 15 requests per minute),
   starting with the servers your device contacted, then the hosts that called from outside in order of
   arrival. A location is kept for a day. Replies are limited in size, and only the requested IPs are accepted.
3. If a host is out of range, it goes into the `GeoFilterBlock` ipset for 1 hour. An `iptables`
   rule (chain `GEOFILTER` at the top of `FORWARD`) drops its traffic to and from the console.
4. After a new block the Broadcom flow cache is flushed (`fc flush`), so hardware-accelerated
   connections are blocked too.
5. At most 1000 hosts that called from outside are followed at the same time. During a flood the others wait
   in the `GeoFilterWait` ipset: their packets are dropped until it is their turn, while your device can
   still open its own connections to them. Servers your device contacts are never limited.

Only **UDP** is filtered, and with a game profile only on that game's ports:
a connection counts if the local **or** remote port is in the list. The same host
stays reachable on all other ports. The "Filter TCP too" option exists only
in the "All games" profile.

## Installation
See the step-by-step guide in the [main README](../README.md#installation-windows-terminal-step-by-step).
Only `geofilter.sh` and `geofilter.asp` go on the router.

## Commands (via SSH)
| Command | Effect |
|---|---|
| `sh /jffs/addons/geofilter/geofilter.sh status` | Shows the status |
| `... check` | Checks that the router has what Geo-Filter needs (changes no settings) |
| `... restart` | Reloads the settings and clears the blocks |
| `... flush` | Unblocks all hosts |
| `... stop` / `start` | Stops or starts the filter |
| `... remount` | Updates the web page after copying a new version |
| `... uninstall` | Removes the add-on (then `rm -rf /jffs/addons/geofilter`) |

## Limits
- IP geolocation is not perfect: cloud servers (Azure, AWS) sometimes
  appear at the company's headquarters instead of the data center.
- The very first packets to a new host get through until the geolocation arrives (1-5 s).
- Ping Limit acts on the server the game has already chosen: the first match on a slow server
  is interrupted (after a few seconds), not avoided. The traceroute estimate is a few ms
  lower than the real ping, so leave some margin in the threshold.
- IPv4 only. If the console uses IPv6 to play, disable IPv6 for the console or on the LAN.
- Player IPs are sent to ip-api.com for geolocation.
- If a game disconnects you or cannot find matches, add the matchmaking server to the
  **Allow list** or increase the radius.
