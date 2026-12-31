#!/bin/sh
# Makes the files for three servers, then changes one fact at a time and looks if every host follows.
# Usage: sh examples/servers/test.sh [--docker]. With --docker, nginx, nft, systemd and shellcheck read the
# files too, in a container without network. Set XFG to an xfg that is already built to skip building one.
set -e
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset XFG_DB
if [ -n "$XFG" ]; then
    cp "$XFG" "$work/xfg"
else
    (cd "$here/../.." && blood build xfg.main -o "$work/xfg" > /dev/null)
fi
cd "$work"

make() { # NAME CHANGE...: the files in all/NAME, with these changes made
    name=$1; shift
    export XFG_DB="$work/$name.db"
    ./xfg init
    ./xfg import "$here"
    for change in "$@"; do ./xfg do "$here/changes/$change.do" > /dev/null; done
    ./xfg check
    ./xfg gen "all/$name" > /dev/null
    for script in "all/$name"/*/deploy.sh; do sh -n "$script"; done
}
is() { # WHAT WANTED FOUND
    if [ "$2" != "$3" ]; then printf 'FAILED: %s\nwanted: %s\nfound:  %s\n' "$1" "$2" "$3"; exit 1; fi
}
opens() { # NAME HOST PORT: who the firewall of HOST lets in there
    sed -n "s/.*ip saddr { \(.*\) } tcp dport $3 accept.*/\1/p" "all/$1/$2/nftables.conf"
}
allowed() { # NAME: who PostgreSQL itself lets in
    sed -n 's/^host shop shop \(.*\)\/32 .*/\1/p' "all/$1/db1/postgresql/pg_hba.conf" | paste -s -d ' ' -
}
everywhere() { # NAME FILE PATTERN: what sed finds in all files with that name, each once
    find "all/$1" -path "*/$2" -exec sed -n "$3" {} + | sort -u | paste -s -d ' ' -
}
runs() { # NAME PROGRAM: the hosts that have its unit and its settings, and start it
    for host in "all/$1"/*/; do
        if [ -e "$host/systemd/$2.service" ] && [ -e "$host/env/$2.env" ] && grep -q "^systemctl restart $2\$" "$host/deploy.sh"; then
            basename "$host"
        elif [ -e "$host/systemd/$2.service" ] || [ -e "$host/env/$2.env" ] || ! grep -q "systemctl disable --now $2\$" "$host/deploy.sh"; then
            echo "$(basename "$host"):half"
        fi
    done | paste -s -d ' ' -
}
agree() { # NAME PORT WEB MAILER: all that depends on where things are, for these web hosts
    is "$1: the database's firewall" "$3" "$(opens "$1" db1 "$2")"
    is "$1: PostgreSQL's own list" "$(echo "$3" | tr -d ,)" "$(allowed "$1")"
    is "$1: the port that programs use" "$2" "$(everywhere "$1" 'env/*.env' 's/^DB_PORT=//p')"
    is "$1: the port that PostgreSQL has" "$2" "$(everywhere "$1" 'postgresql/shopdb.conf' 's/^port = //p')"
    for conf in "all/$1"/web*/nginx/*.conf; do
        is "$1: the upstream in $conf" "$3" "$(sed -n 's/^ *server \(.*\):8080;.*/\1/p' "$conf" | paste -s -d , - | sed 's/,/, /g')"
    done
    for host in "all/$1"/web*; do
        is "$1: the API's firewall on $host" "$3" "$(opens "$1" "$(basename "$host")" 8080)"
        is "$1: the sites on $host" "shopapi.conf www.conf" "$(cd "$host/nginx" && echo *)"
    done
    is "$1: where the API runs" "$(cd "all/$1" && echo web*)" "$(runs "$1" shopapi)"
    is "$1: where the mailer runs" "$4" "$(runs "$1" mailer)"
}

two="192.0.2.11, 192.0.2.12"
make start
agree start 5432 "$two" web1
echo "ok: the hosts agree on who runs what and who may connect"
make port database-port
agree port 5433 "$two" web1
is "the old port is nowhere" "" "$(grep -rl 5432 all/port || true)"
echo "ok: another database port, in one command"
make third another-web-host
agree third 5432 "$two, 192.0.2.13" web1
echo "ok: a third web host, in two commands"
make moved move-mailer
agree moved 5432 "$two" web2
echo "ok: the mailer on another host, in one command"
make every database-port another-web-host move-mailer
agree every 5433 "$two, 192.0.2.13" web2
echo "ok: all of it together"

# The API and the mailer are what uses the database, so without them on a host it isn't let in there.
make fewer
./xfg set services.shopapi.on '["hosts.web2"]'
./xfg gen all/fewer > /dev/null
is "both still have something that uses the database" "$two" "$(opens fewer db1 5432)"
./xfg set services.mailer.on '["hosts.web2"]'
./xfg gen all/fewer > /dev/null
is "web1 has nothing that uses it" "192.0.2.12" "$(opens fewer db1 5432)"
echo "ok: a host is only let in for what runs there"

# A special sort of web host is a web host too.
make special
printf '%s\n' "isa roles.front roles.web" "isa hosts.web4 roles.front" "set hosts.web4.address 192.0.2.14" | ./xfg do > /dev/null
./xfg gen all/special > /dev/null
agree special 5432 "$two, 192.0.2.14" web1
echo "ok: a host of a kind of a role has all that the role has"

# An address that isn't one is found before anything is made.
./xfg set hosts.web4.address 192.0.2.x 2> /dev/null
if ./xfg check > wrong.txt 2>&1 || ! grep -q "hosts.web4.address: '192.0.2.x' does not match the form" wrong.txt; then echo "FAILED: a wrong address"; cat wrong.txt; exit 1; fi
echo "ok: a wrong address is found"

# So is what no service can know by itself. Nothing is made then.
finds() { # WHAT SAID, with the changes on stdin
    rm -f "$work/wrong.db"
    make wrong > /dev/null
    ./xfg do > /dev/null 2>&1
    if ./xfg check > wrong.txt 2>&1 || ! grep -q "$2" wrong.txt || ./xfg gen all/refused > /dev/null 2>&1; then echo "FAILED: $1"; cat wrong.txt; exit 1; fi
    echo "ok: $1 is found"
}
finds "a port that two want" "hosts.web2.ports: '8080' occurs two times: services.shopapi.port and services.second.port" <<END
isa services.second kinds.server
set services.second.description Another
set services.second.on '["hosts.web2"]'
set services.second.port 8080
END
finds "a database on two hosts" "services.shopdb.copies: '2' is above 1: hosts.web1 and hosts.db1" <<END
set services.shopdb.on '["hosts.db1", "hosts.web1"]'
END
finds "a domain that two answer to" "services.shopapi.domain: 'www.example.org' is also the value of services.www" <<END
set services.shopapi.domain www.example.org
END

[ "$1" = --docker ] || exit 0
docker build -q -t xfg-server-check "$here/check" > /dev/null
docker run --rm --network none --cap-add NET_ADMIN -v "$work/all:/all:ro" xfg-server-check
