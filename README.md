# openwrt-feed

OpenWrt packages:

| Package | What it is |
|---|---|
| `prplmesh` | [prplMesh](https://github.com/julyworlds/prplMesh) (EasyMesh controller and agent) built for stock OpenWrt; the recipe builds the `openwrt` branch of that fork |
| `luci-app-prplmesh` | LuCI pages for prplMesh: network status, clients, settings |
| `unblock` | Routes the addresses an ISP blocks through another exit (a VPN, another line), from published lists and from a detector of answers that don't come from the real server. Generic: nothing is configured by default |
| `luci-app-unblock` | LuCI pages for unblock: status, settings, profile import and export |

## Use

Add the feed to `feeds.conf` (or `feeds.conf.default`) of an OpenWrt tree:

```
src-git custom https://github.com/julyworlds/openwrt-feed.git
```

then:

```
./scripts/feeds update custom
./scripts/feeds install -p custom -a
make menuconfig   # select the packages
```

## Tests

```
make -C net/unblock/src test                       # unblockd (C)
for t in luci-app-*/tests/*.test.js; do node --test "$t"; done
net/unblock/tests/profile.test.sh /path/to/openwrt  # profile import/export (needs an OpenWrt build tree)
OPENWRT_TREE=/path/to/openwrt node --test luci-app-unblock/tests/minify.test.js
```

The last two use host tools of an OpenWrt build tree; the CI runs the others.
