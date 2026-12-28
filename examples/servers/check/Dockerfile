# What reads the files of this example the way a server would. See ../test.sh.
FROM debian:stable-slim
RUN apt-get update && apt-get install -y --no-install-recommends nginx nftables openssl shellcheck systemd && rm -rf /var/lib/apt/lists/*
COPY check.sh /check.sh
CMD ["sh", "/check.sh"]
