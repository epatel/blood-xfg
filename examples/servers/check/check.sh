#!/bin/sh
# Has each program read its files, for each host in /all/*/. Runs in the container.
failed=0
try() { # WHAT COMMAND...: what the command says is shown only if it fails
    what=$1; shift
    if ! "$@" > /tmp/said 2>&1; then echo "FAILED: $what"; cat /tmp/said; failed=1; fi
}
units_ok() { # A setting that systemd doesn't know is only a remark, and it ends with 0
    systemd-analyze verify "$@" > /tmp/remarks 2>&1 || true
    cat /tmp/remarks
    [ ! -s /tmp/remarks ]
}
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=test -keyout /tmp/key.pem -out /tmp/cert.pem 2> /dev/null
rm -f /etc/nginx/sites-enabled/default
hosts=0
for host in /all/*/*/; do
    hosts=$((hosts + 1))
    try "$host firewall" nft -c -f "$host/nftables.conf"
    try "$host deploy script" shellcheck "$host/deploy.sh"
    rm -f /etc/nginx/conf.d/*
    if [ -d "$host/nginx" ]; then
        cp "$host"/nginx/*.conf /etc/nginx/conf.d/
        for folder in $(sed -n 's/^ *ssl_certificate  *\(.*\)\/fullchain.pem;/\1/p' "$host"/nginx/*.conf); do
            mkdir -p "$folder"
            cp /tmp/cert.pem "$folder/fullchain.pem"
            cp /tmp/key.pem "$folder/privkey.pem"
        done
        try "$host nginx" nginx -t
    fi
    [ -d "$host/systemd" ] || continue
    for program in $(sed -n 's/^ExecStart=\([^ ]*\).*/\1/p' "$host"/systemd/*.service); do
        mkdir -p "$(dirname "$program")"
        cp /bin/true "$program"
    done
    try "$host units" units_ok "$host"/systemd/*.service
done
[ $failed = 0 ] && echo "ok: nginx, nft, systemd and shellcheck accept the files of all $hosts hosts"
exit $failed
