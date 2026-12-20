# GoldSrc dedicated server (Half-Life DM / Counter-Strike 1.6) on ReHLDS.
# The image contains SteamCMD plus the open-source/freeware add-ons only. The Valve server files
# (Steam app 90) are installed/updated into /data at container start, so no game content is redistributed.
FROM debian:trixie-slim AS addons
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip xz-utils && rm -rf /var/lib/apt/lists/*
WORKDIR /dl
# name|url|sha256
RUN set -eu; while IFS='|' read -r n u s; do \
      curl -fsSL -o "$n" "$u"; echo "$s  $n" | sha256sum -c -; \
    done <<'LIST'
rehlds.zip|https://github.com/rehlds/ReHLDS/releases/download/3.15.0.896/rehlds-bin-3.15.0.896.zip|997baeb7ef3842dab3e034d82dc651ebfe560c23b158adce660a6b97976b4e2b
libsteam_api.so|https://raw.githubusercontent.com/rehlds/ReHLDS/3.15.0.896/rehlds/lib/linux32/libsteam_api.so|d9e7a793e17e34a4cf0b79f09205ad234997255c2f54bafc9e848e14a8f11065
metamod.zip|https://github.com/rehlds/Metamod-R/releases/download/1.3.0.149/metamod-bin-1.3.0.149.zip|ede7f59c4e0220afe8c02aa348a130cce527f87d36ffdb674e37a501ce57be94
regamedll.zip|https://github.com/rehlds/ReGameDLL_CS/releases/download/5.30.0.814/regamedll-bin-5.30.0.814.zip|457f5c96a4d10280fcad47f106cbd5be86363a47df1ccab91c514e9d1bc6fd18
bhl.zip|https://github.com/tmp64/BugfixedHL-Rebased/releases/download/v1.13.2/BugfixedHL-1.13.2-server.zip|bae74ccc002f3e05b5cb25f3474059e7c1550e9f27860ea4c376ab8a6f95997d
yapb.tar.xz|https://github.com/yapb/yapb/releases/download/4.4.957/yapb-4.4.957-linux.tar.xz|8c095ac89b9b2ccc70a66a71d608e1a570b5268c57c6083ced8c06161533a4b1
jk_botti.tar.xz|https://github.com/Bots-United/jk_botti/releases/download/v1.62/jk_botti-v1.62-linux_ubuntu2404.tar.xz|ed98ad1eabe31c0ff061e188e2a5d74c1015fc84ad5c716a05a096493552fa45
LIST
RUN set -eu; mkdir -p /out/engine /out/common/addons /out/valve /out/cstrike; \
    unzip -q rehlds.zip 'bin/linux32/*' -d r && cp -a r/bin/linux32/. /out/engine/ && cp libsteam_api.so /out/engine/; \
    unzip -q metamod.zip 'addons/metamod/*' -d /out/common; \
    unzip -q regamedll.zip 'bin/linux32/cstrike/*' -d g && cp -a g/bin/linux32/cstrike/. /out/cstrike/; \
    tar -xJf yapb.tar.xz -C /out/cstrike; \
    unzip -q bhl.zip 'BugfixedHL-1.13.2-server/valve_addon/dlls/hl.so' 'BugfixedHL-1.13.2-server/valve_addon/delta.lst' -d b && \
      mkdir -p /out/valve/dlls && cp b/BugfixedHL-1.13.2-server/valve_addon/dlls/hl.so /out/valve/dlls/ && cp b/BugfixedHL-1.13.2-server/valve_addon/delta.lst /out/valve/; \
    tar -xJf jk_botti.tar.xz -C /out/valve; \
    chmod 755 /out/engine/hlds_linux /out/engine/hltv; chmod -R a+rX /out

FROM debian:trixie-slim
LABEL org.opencontainers.image.title="ReHLDS GoldSrc server (Half-Life DM / Counter-Strike 1.6)" \
      org.opencontainers.image.source="https://github.com/danpowell88/rehlds-server"
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl lib32gcc-s1 lib32stdc++6 libc6-i386 && \
    rm -rf /var/lib/apt/lists/* && \
    mkdir -p /opt/steamcmd && curl -fsSL https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz | tar -xz -C /opt/steamcmd
COPY --from=addons /out /opt/addons
COPY entrypoint.sh /opt/entrypoint.sh
RUN chmod 755 /opt/entrypoint.sh
ENV GAME=valve \
    PORT=27015 \
    MAP="" \
    MAXPLAYERS=16 \
    SV_LAN=0 \
    UPDATE=1 \
    VALIDATE=0 \
    BOTS=1 \
    REGAMEDLL=1 \
    BUGFIXEDHL=1 \
    EXTRA_ARGS="" \
    HOME=/data/home
VOLUME ["/data"]
WORKDIR /data
EXPOSE 27015/udp
ENTRYPOINT ["/opt/entrypoint.sh"]
