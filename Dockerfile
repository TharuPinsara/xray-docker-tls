FROM alpine:3.20
LABEL maintainer="TharuPinsara <TharuPinsara@proton.me>"

RUN apk add --no-cache bash curl socat openssl ca-certificates tzdata busybox-extras

WORKDIR /root
COPY xray.sh /root/xray.sh
RUN set -ex \
    && chmod +x /root/xray.sh \
    && /root/xray.sh \
    && rm -fv /root/xray.sh

# acme.sh handles Let's Encrypt issuance/renewal; run at container
# startup (not here) since the HTTP-01 challenge needs the container's
# port 80 actually published and reachable from the internet.
RUN curl https://get.acme.sh | sh -s email=admin@example.com

COPY config.json /etc/xray/config.json
COPY index.html /usr/share/www/index.html

COPY .env /root/.env
COPY env.sh /root/env.sh
COPY certs.sh /root/certs.sh
COPY run.sh /root/run.sh
RUN set -ex \
    && chmod +x /root/env.sh \
    && chmod +x /root/certs.sh \
    && chmod +x /root/run.sh

CMD ["/root/run.sh"]
