# Three servers

This example has two web hosts and one database host of a fictional organization. They run a website, an API on the two
web hosts, a background program, and PostgreSQL. [`model.xfg`](model.xfg) and the templates make the files for each
host: nginx, systemd, nftables, the PostgreSQL settings and a deploy script. They also make one `inventory.md` for all
the hosts.

Each fact is at one place. A service gives its hosts in `on`. xfg calculates the effect for each host:

| Task | Change | Effect |
|---|---|---|
| Move the database to a different port | [`set services.shopdb.port 5433`](changes/database-port.do) | PostgreSQL, its firewall, and the settings of all the programs that use it |
| Add a web host | [`isa hosts.web3 roles.web` and its address](changes/another-web-host.do) | Its own files, nginx on the other hosts, and the hosts that the database accepts |
| Move the mailer to a different host | [`set services.mailer.on '["hosts.web2"]'`](changes/move-mailer.do) | The deploy scripts stop and remove it on one host, and start it on the other host |

```sh
export XFG_DB=servers.db
xfg init
xfg import examples/servers
xfg show
xfg try do examples/servers/changes/another-web-host.do    # what it would change, and nothing is saved
xfg gen out
```

`sh examples/servers/test.sh` makes these changes, and makes sure that the hosts agree. With `--docker`, nginx, nft,
systemd and shellcheck also read all the files, in a container without a network.

Each host also calculates its own contents from the services. `xfg show hosts.web1` shows its services, its sites and
its ports. The templates use these values, and so do two rules. `xfg check` finds these errors, and then xfg writes no
files:

- Two services on a host use the same port.
- A database is on two hosts.
- Two services have the same domain.

Use these files to learn. They have not run on a server. The model does not contain passwords, keys or certificates. You
must put those on the hosts manually.
