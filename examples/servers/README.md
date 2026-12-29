# Three servers

Two web hosts and a database host of a made-up organisation: a website, an API on both web hosts, a program that works in
the background, and PostgreSQL. From [`model.xfg`](model.xfg) and the templates come the files for each host: nginx,
systemd, nftables, PostgreSQL's own settings and a deploy script, and one `inventory.md` for all.

A fact is in one place. A service says in `on` where it runs, and what follows from that is worked out for every host:

| To | Say | What follows |
|---|---|---|
| move the database to another port | [`set services.shopdb.port 5433`](changes/database-port.do) | PostgreSQL, its firewall and the settings of all programs that use it |
| add a web host | [`isa hosts.web3 roles.web` and its address](changes/another-web-host.do) | its own files, nginx on the others, and who the database lets in |
| move the mailer to another host | [`set services.mailer.on '["hosts.web2"]'`](changes/move-mailer.do) | it is stopped and removed on one host and started on the other |

```sh
export XFG_DB=servers.db
xfg init
xfg import examples/servers
xfg show
xfg try do examples/servers/changes/another-web-host.do    # what it would change, and nothing is saved
xfg gen out
```

`sh examples/servers/test.sh` makes these changes and looks if the hosts agree with each other. With `--docker`, nginx, nft,
systemd and shellcheck read all the files too, in a container without network.

Each host also says itself what it has, worked out from the services: `xfg show hosts.web1` tells what runs there, its sites and
its ports. The templates go through those, and two rules use them. Two services on a host that want the same port, a
database on two hosts, or two services with the same domain, are something for `xfg check` to tell of, and nothing is written.

These are files to learn from, and have not run on a server. There are no passwords, keys or certificates in the model:
they are put on the hosts by hand.
