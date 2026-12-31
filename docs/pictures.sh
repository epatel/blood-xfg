#!/bin/sh
# Takes the pictures in docs/img of the editor again: sh docs/pictures.sh
# It needs Google Chrome (or $CHROME), node, and ./xfg and ./xfg-web, which `make build web` makes (or $XFG and $XFG_WEB).
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
XFG=${XFG:-$root/xfg}
XFG_WEB=${XFG_WEB:-$root/xfg-web}
work=$(mktemp -d)
trap 'kill $plain $pages $festival $demos 2> /dev/null || true; rm -r "$work"' EXIT
cd "$work"

cat > header <<'END'
# Made by xfg. Edit the model instead.
END
cat > nginx <<'END'
%block:site%
%ifdef:url%
%file:nginx/$(this#name).conf%
%include:header%
server {
    listen $(port);
    server_name $(this#name).$(^.host);
    access_log /var/log/$(this#name).log info;
}
%endfile%
%endif%
%endblock%
END
cat > sites <<'END'
%file:sites.csv%
name,url
%block:site%
%ifdef:url%
$(this#name),$(url)
%endif%
%endblock%
%endfile%
END

cat > map <<'END'
%note% The sites, drawn: a row for each.
%file:sites.svg%
%set:HEIGHT=$(calc:($(site#num)-1)*90+20)%
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 $(HEIGHT)" width="640" font-family="Georgia, serif">
<rect width="640" height="$(HEIGHT)" fill="#f4efe6"/>
%set:MIDDLE=$(calc:$(HEIGHT)/2)%
%set:Y=20%
%block:site%
%ifdef:url%
<path d="M200 $(MIDDLE) C270 $(MIDDLE) 270 $(calc:$(Y)+35) 340 $(calc:$(Y)+35)" fill="none" stroke="#4f7f8c" stroke-width="3"/>
<rect x="340" y="$(Y)" width="270" height="70" rx="8" fill="#4f7f8c"/>
<text x="360" y="$(calc:$(Y)+31)" font-size="20" fill="#f4efe6">$(this#name)</text>
<text x="360" y="$(calc:$(Y)+54)" font-size="14" fill="#f4efe6">port $(port)</text>
%set:Y=$(calc:$(Y)+90)%
%endif%
%endblock%
<rect x="30" y="$(calc:$(MIDDLE)-35)" width="170" height="70" rx="8" fill="#c8553d"/>
<text x="115" y="$(calc:$(MIDDLE)+7)" font-size="20" text-anchor="middle" fill="#f4efe6">$(site.host)</text>
</svg>
%endfile%
END
cat > readme <<'END'
%file:README.md%
# Our sites

All of them run on **$(site.host)**.

| Site | Port | Address |
|---|---|---|
%block:site%
%ifdef:url%
| $(this#name) | $(port) | [$(url)]($(url)) |
%endif%
%endblock%

## Each on its own

%block:site%
%ifdef:url%
- `$(this#name)` listens on port $(port), and logs to `/var/log/$(this#name).log`
%endif%
%endblock%
%endfile%
END

export XFG_DB=plain.db
"$XFG" init
"$XFG" do <<'END'
set kinds.web.port 80
set kinds.web.port#form-type int
set kinds.web.port#form-max 65535
set kinds.web.port#form-help "The port it listens on."
set kinds.database.port 5432
set kinds.web.database#form-kind kinds.database
isa databases.main kinds.database
isa databases.stats kinds.database
set site.host example.org
isa site.shop kinds.web
set site.shop.database databases.main
isa site.blog kinds.web
set site.blog.port 8080
set site.blog.database databases.main
set kinds.web.url 'http://$(this#name).$(^.host):$(port)/'
set kinds.web.url#form-readonly yes
template put header header
template put nginx nginx --entry
template put sites sites --entry
END

cp plain.db pages.db
XFG_DB=pages.db "$XFG" do <<'END'
unset kinds.web.database#form-kind
rm site.shop.database
rm site.blog.database
rm kinds.web.database
isa themes.paper.colours.white
isa themes.paper.colours.cream
isa themes.slate.colours.blue
isa themes.slate.colours.graphite
isa features.comments
isa features.newsletter
isa features.search
set kinds.web.theme#form-choices '$(themes#subitems)'
set kinds.web.colour#form-choices '$(themes.$(^.theme).colours#subitems)'
set site.shop.theme slate
set site.shop.colour graphite
isa site.shop.features.search
set ui.title 'Our sites'
set ui.sites.title Sites
set ui.sites.of site
set ui.sites.skip host
set ui.sites.new kinds.web
set ui.sites.show 'port, url'
set ui.sites.inside.features.title Features
set ui.sites.inside.features.of features
set ui.sites.inside.features.pick features
template put map map --entry
template put readme readme --entry
END
"$XFG" check
XFG_DB=pages.db "$XFG" check

"$XFG_WEB" 8393 > plain.log 2>&1 &
plain=$!
XFG_DB=pages.db "$XFG_WEB" 8394 > pages.log 2>&1 &
pages=$!
# The model that the reference shows.
mkdir text
sed -n '/^```xfg$/,/^```$/p' "$here/reference.md" | sed '/^```/d' > text/model.xfg
export XFG_DB=festival.db
"$XFG" init
"$XFG" import text
"$XFG_WEB" 8397 > festival.log 2>&1 &
festival=$!
# The examples, at the address that they are built for.
mkdir site
ln -s "$here" site/blood-xfg
python3 -m http.server 8398 --bind 127.0.0.1 --directory site > site.log 2>&1 &
demos=$!
sleep 1
node "$here/pictures.mjs" "$here/img" http://localhost:8393 http://localhost:8394 http://localhost:8397 http://127.0.0.1:8398/blood-xfg/demo
