#!/usr/bin/with-contenv bash
# Keuzes
MUZIEK="false"   # true = ook muziek/audioboeken (audio.bash, beets, flac, opus)
SMA="true"       # true = nodig voor video.bash met enableSma="true"

scriptVersion="4.0"
repo="https://raw.githubusercontent.com/mrmuiz/arr-scripts/main/sabnzbd"
# Marker staat in de container zelf: na een nieuwe container wordt alles opnieuw geinstalleerd
marker="/var/tmp/arr-setup-$scriptVersion-$MUZIEK-$SMA"

# haal <bestand> <doel>: overschrijft alleen als de download lukt
haal () {
  if curl -fsSL "$repo/$1" -o "$2.tmp"; then
    mv "$2.tmp" "$2"
  else
    rm -f "$2.tmp"
    echo "ERROR: download van $1 mislukt, bestaande versie blijft staan"
    return 1
  fi
}

installeer () {
  apk add -U --no-cache jq git ffmpeg mkvtoolnix || return 1
  if [ "$MUZIEK" = "true" ]; then
    apk add --no-cache flac opus-tools || return 1
    pip install --no-cache-dir --break-system-packages -U \
      "beets[fetchart,lyrics,lastgenre,embyupdate,chroma,plexupdate,embedart,scrub]" \
      beets-audible beets-copyartifacts3 || return 1
  fi
  if [ "$SMA" = "true" ]; then
    rm -rf /config/scripts/sma
    git clone --depth 1 https://github.com/mdhiggins/sickbeard_mp4_automator.git /config/scripts/sma || return 1
    pip install --no-cache-dir --break-system-packages -r /config/scripts/sma/setup/requirements.txt || return 1
    mkdir -p /config/scripts/sma/config
    touch /config/scripts/sma/config/sma.log
  fi
}

mkdir -p /config/scripts /config/logs

if [ -f "$marker" ]; then
  echo "Pakketten al geinstalleerd"
elif installeer; then
  touch "$marker"
else
  echo "ERROR: installatie mislukt, volgende start opnieuw"
fi

# Scripts: altijd de nieuwste uit de repo
scripts="video.bash video2.bash"
[ "$MUZIEK" = "true" ] && scripts="$scripts audio.bash audiobook.bash beets-config.yaml"
for f in $scripts; do
  haal "$f" "/config/scripts/$f"
done

# Instellingen: alleen als ze nog niet bestaan
[ -f /config/extended.conf ] || haal extended.conf /config/extended.conf
if [ "$SMA" = "true" ]; then
  for f in sma.ini sma_defaultlang.ini; do
    [ -f "/config/scripts/$f" ] || haal "$f" "/config/scripts/$f"
  done
fi

chmod -R 777 /config/scripts
echo "Setup $scriptVersion klaar"
