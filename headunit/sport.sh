#!/bin/ksh
# sport.sh — runs ON THE HEAD UNIT (NBT Evo ID6, over SSH): the sport HUD test kit. Plain ksh (the head unit has no
# printf / awk / head on every node). Files live in /var/opt/hudsport (copied there by install.bat or by hand).
#
# STEP 1 — by hand, nothing installed into iDrive (Ctrl-C or Enter stops it and clears the HUD):
#   ksh /var/opt/hudsport/sport.sh demo [secs]       made-up revs, gears and modes: checks the look (engine not needed)
#   ksh /var/opt/hudsport/sport.sh live [secs]       real revs (MOST 05.00 CD0); gear and mode if the plugin is there
#   ksh /var/opt/hudsport/sport.sh text 2|3|4|draw   demo with the drive mode on text handle 2 / 3 / 4 or drawn: which
#                                                    one shows best on your HUD? Then: sport.sh set text <that>
#   ksh /var/opt/hudsport/sport.sh grid [secs]       a measuring grid: outlines, rulers, colour squares 0..15 (photo it)
#   ksh /var/opt/hudsport/sport.sh list [secs]       music-list test: big cluster text lines (2,3,4), then surfaces 11,13,14,15,22
#   ksh /var/opt/hudsport/sport.sh probe [secs]      the other HUD surfaces (handles 7..16), each filled white for 8 s with
#                                                    1..10 black stripes: where is each one? (photo / video it)
#   ksh /var/opt/hudsport/sport.sh scan              read-only: the size of every HUD surface (ImageGetSize, 82/00, 82/02)
#   ksh /var/opt/hudsport/sport.sh clear             the HUD as the BMW navigation leaves it after a route (the undo)
#   ksh /var/opt/hudsport/sport.sh trace [secs]      every MOST message for a while (to look for other car data)
#   ksh /var/opt/hudsport/sport.sh kombidemo [a,b] [secs]  the rev screen (demo) in surfaces a,b (default 19,20: 250 x 116,
#                                                    not on the HUD: on the cluster's screen?) instead of 5,6; kombityre: tyres
#   ksh /var/opt/hudsport/sport.sh bmp [h,h,..] [secs]  ImageAddBitmap test cards (colour bars + the surface's number)
#   ksh /var/opt/hudsport/sport.sh grabrle            finds the head unit's picture encoder files (hud-tool 26 copies them)
#   ksh /var/opt/hudsport/sport.sh bmpvar [h] [secs] the picture's pixel forms one by one on surface h (default 19)
#   ksh /var/opt/hudsport/sport.sh bmp3 [secs] [hdr]   the picture probe on every surface with header hdr (default 03010000)
#   ksh /var/opt/hudsport/sport.sh bmpscan [h] [secs]   finds the picture header the cluster takes (surface h, default 5)
#   ksh /var/opt/hudsport/sport.sh bmpsport <h> [secs]  the rev screen as a bitmap on surface h (demo revs)
#   ksh /var/opt/hudsport/sport.sh restart           app on, then iDrive restarted (appreset): the HUD surfaces are set up again
#   ksh /var/opt/hudsport/sport.sh kombilog          the cluster log the worker keeps by itself (this run and the last)
#   Options before the command:  GEAR=3 MODE=4 (fixed values for live)  BOX=x,y,w,h  SOFT=90 HARD=160
#                                GAP=20 (ms between HUD calls; more if the cluster refuses calls)
#
# STEP 2 — the iDrive app (My Vehicle -> Shift Light), so it runs by itself at every start and knows gear and mode:
#   ksh /var/opt/hudsport/sport.sh check             read-only: plugin ids (230 must be free), space, frameworks
#   ksh /var/opt/hudsport/sport.sh install           the plugin + worker into Plugins/ShiftLight, sport HUD on
#   ksh /var/opt/hudsport/sport.sh status            switches, car data, worker, logs
#   ksh /var/opt/hudsport/sport.sh set layout wide   wide (default: rev line in the lane layer 9/10, big gear + mode in
#                                                    the picture), large (curved rev line + gear + mode in the picture),
#                                                    classic. For one run only: LAYOUT=large before the command
#   ksh /var/opt/hudsport/sport.sh set text 3        the mode's text handle (2, 3, 4 or draw)
#   ksh /var/opt/hudsport/sport.sh set box "0 0 126 77"   move / scale the layout
#   ksh /var/opt/hudsport/sport.sh set ratios 657 420 282 226 173 131 108 84   rpm per km/h x10, gears 1..8
#   ksh /var/opt/hudsport/sport.sh set modes "3 COMFORT" "4 SPORT" "5 SPORT+" "7 ECO PRO"
#   ksh /var/opt/hudsport/sport.sh shiftlight        back to jdog-35's shift light (sport HUD off)
#   ksh /var/opt/hudsport/sport.sh uninstall         the plugin folder moved to PluginBackups. Then restart iDrive
#
# LOGS ON A USB STICK (FAT32 stick in the car's USB port):
#   ksh /var/opt/hudsport/sport.sh usblog on         an empty hudsport.log on the stick: from now on the worker (by hand or
#                                                    the iDrive app) appends every line it prints to it (4 MB per run)
#   ksh /var/opt/hudsport/sport.sh usblog off        renames it to hudsport-<time>.log: no more live log
#   ksh /var/opt/hudsport/sport.sh savelog [trace]   copies everything to <stick>/hudsport-logs/<time>/: worker and plugin
#                                                    logs, events, car data, settings, status, file list (trace: + 30 s MOST)
# sshd may run on hu-jacinto; the HMI, its MOST service and these files are on hu-omap: run there
case "$(uname -n 2>/dev/null)" in
hu-jacinto*) exec on -f hu-omap /bin/ksh /var/opt/hudsport/sport.sh "$@" ;;
esac
# settings given as leading words (run.bat passes them so): GEAR=3 MODE=4 BOX=4,0,126,77 SOFT=40 HARD=80
while :; do
  case "$1" in
  GEAR=?*) GEAR=${1#GEAR=}; shift ;;
  MODE=?*) MODE=${1#MODE=}; shift ;;
  BOX=?*) BOX=${1#BOX=}; shift ;;
  SOFT=?*) SOFT=${1#SOFT=}; shift ;;
  HARD=?*) HARD=${1#HARD=}; shift ;;
  GAP=?*) GAP=${1#GAP=}; shift ;;
  LAYOUT=?*) LAYOUT=${1#LAYOUT=}; shift ;;
  WHITE=?*) WHITE=${1#WHITE=}; shift ;;
  BAR=?*) BAR=${1#BAR=}; shift ;;
  *=) shift ;;
  *) break ;;
  esac
done
DEV=/var/opt/hudsport
P=/var/opt/hmi/data/ID5/Plugins/ShiftLight
BK=/var/opt/hmi/data/ID5/PluginBackups
HMI_ENV="LD_LIBRARY_PATH=/opt/hmi/lib:/opt/hmi/otf:/boot/lib:/lib:/usr/lib:/opt/sys/lib:/opt/car/lib DSI_IP_ADDRESS=160.48.199.254 DSI_APS_PARTITION_NAME=interaction"
CAR=/dev/shmem/shiftlight-car
PID=/dev/shmem/shiftlight.pid
WLOG=/dev/shmem/shiftlight.log
PLOG=/dev/shmem/shiftlight-plugin.log

die() { echo "sport.sh: $*"; exit 1; }
lastlines() { # lastlines <n> <file> (no tail on every node)
  [ -f "$2" ] || return 0
  typeset -i t=$(wc -l < "$2") f
  f=t-$1+1; [ $f -lt 1 ] && f=1
  sed -n "$f,\$p" "$2"
}
[ -f $DEV/hudsport-worker.so ] || die "$DEV/hudsport-worker.so is missing: copy the files first (install.bat)"

# the first USB stick that can be written: hu-omap's own (/fs/usb*, /mnt/umass*), then hu-jacinto's over the network
find_usb() {
  for d in /fs/usb* /mnt/umass* /net/hu-jacinto/fs/usb* /net/hu-jacinto/mnt/umass*; do
    [ -d "$d" ] || continue
    echo > "$d/.hudsport-test" 2>/dev/null || continue
    rm -f "$d/.hudsport-test"
    echo "$d"; return 0
  done
  return 1
}
stamp() { t=$(date +%Y%m%d-%H%M%S 2>/dev/null); [ -z "$t" ] && t=run$$; echo $t; }

worker_running() {
  [ -f $PID ] || return 1
  w=$(cat $PID 2>/dev/null)
  [ -n "$w" ] && kill -0 $w 2>/dev/null
}

# run the worker by hand: $1 = SL_MODE, the rest SL_/SP_ settings
run() {
  mode=$1; shift
  if worker_running; then
    echo "The iDrive app's worker is running (pid $(cat $PID)) and owns the HUD. Untick My Vehicle -> Shift Light -> Shift"
    echo "light first (or: sport.sh stop), then try again."
    exit 1
  fi
  extra=""
  [ -n "$GEAR" ] && extra="$extra SP_GEAR=$GEAR"
  [ -n "$MODE" ] && extra="$extra SP_MODE=$MODE"
  [ -n "$SOFT" ] && extra="$extra SP_SOFT=$SOFT"
  [ -n "$HARD" ] && extra="$extra SP_HARD=$HARD"
  [ -n "$GAP" ] && extra="$extra SL_GAP=$GAP"
  [ -n "$LAYOUT" ] && extra="$extra SP_LAYOUT=$LAYOUT"
  [ -n "$WHITE" ] && extra="$extra SP_WHITE=$WHITE"
  [ -n "$BAR" ] && extra="$extra SP_BAR=$BAR"
  dir=$DEV
  [ -d $P ] && dir=$P
  if [ -n "$BOX" ]; then
    echo "$BOX" > /dev/shmem/hudsport-box.tmp
    mkdir -p /dev/shmem/hudsport-cfg
    cp $dir/mode-names $dir/gear-ratios $dir/sport-text /dev/shmem/hudsport-cfg/ 2>/dev/null
    mv /dev/shmem/hudsport-box.tmp /dev/shmem/hudsport-cfg/sport-box
    dir=/dev/shmem/hudsport-cfg
  fi
  echo "sport.sh: SL_MODE=$mode $* $extra (settings from $dir)"
  [ -f $CAR ] && { echo "car data ($CAR):"; cat $CAR; } || echo "no car data (the iDrive app is not installed): no gear / mode unless GEAR= MODE="
  eval "$HMI_ENV SL_MODE=$mode SL_DIR=$dir $* $extra LD_PRELOAD=$DEV/hudsport-worker.so /bin/cat"
}

case "$1" in
demo)  run sport SL_DEMO=1 SL_SECONDS=${2:-120} ;;
live)  run sport SL_SECONDS=${2:-600} ;;
text)
  [ -z "$2" ] && die "usage: sport.sh text 2|3|4|draw"
  run sport SL_DEMO=1 SL_SECONDS=${3:-40} SP_TEXT=$2 ;;
grid)  run sport SP_GRID=1 SL_SECONDS=${2:-120} ;;
probe) run sport SP_PROBE=1 SP_EACH=${2:-8} ;;
colours) run sport SP_COLOURS=1 SP_EACH=${2:-4} ;;
zones) run sport SP_PROBE=1 SP_HANDLES=16,19,20,5,9,13,22,23,12 SP_EACH=${2:-8} ;;
watch) run sport SP_WATCH=1 SL_SECONDS=${2:-40} ;;
rdc) run sport SP_RDC=1 ;;
tyre) run sport SP_TYRE=1 ;;
tyredemo) run sport SL_DEMO=1 SP_TYRE_DEMO=1 SL_SECONDS=${2:-30} ;;
props)
  echo "searching /opt and /usr/lib for the files that hold car data names (can take a few minutes) ..."
  find /opt /usr/lib -type f 2>/dev/null | while read f; do grep -l "driving.speedActual" "$f" 2>/dev/null; done > /dev/shmem/hudsport-files
  echo "files with car data names:"; cat /dev/shmem/hudsport-files
  files=""; while read f; do files="$files $f"; done < /dev/shmem/hudsport-files
  [ -z "$files" ] && die "no file holds 'driving.speedActual'"
  eval "$HMI_ENV SL_MODE=strings SL_FILES=\"$files\" LD_PRELOAD=$DEV/hudsport-worker.so /bin/cat" < /dev/null
  ;;
grabrle)
  # the head unit's own picture encoder (CGVRLE16/32Compressor), so the cluster's 16-bit form can be read from it.
  # No find on every node (the first try found nothing in seconds): a ksh walk.
  echo "searching for the files with the picture encoder (several minutes) ..."
  echo "find: $(which find 2>&1)  grep: $(which grep 2>&1)"
  : > /tmp/hudsport-rle.list
  n=0
  rlewalk() {
    for f in "$1"/*; do
      if [ -d "$f" ] && [ ! -L "$f" ]; then
        rlewalk "$f"
      elif [ -f "$f" ]; then
        n=$((n+1))
        if grep -q RLE16 "$f" 2>/dev/null || grep -q RLE32Compressor "$f" 2>/dev/null; then
          echo "$f" >> /tmp/hudsport-rle.list; echo "  found: $f"
        fi
      fi
    done
  }
  for d in /opt /usr/lib /lib /net/hu-jacinto/opt; do
    [ -d $d ] || continue
    echo "  $d ..."; rlewalk $d
  done
  echo "$n files read"
  echo "files:"; while read f; do ls -l "$f"; done < /tmp/hudsport-rle.list
  [ -s /tmp/hudsport-rle.list ] || die "no file holds the encoder's name"
  ;;
grabrlepack)
  L=""; while read f; do L="$L $f"; done < /tmp/hudsport-rle.list
  if which tar > /dev/null 2>&1; then tar cf - $L 2>/dev/null; else pax -w $L 2>/dev/null; fi
  ;;
extra)
  echo "== extra car data now ($( [ -f /dev/shmem/shiftlight-extra ] && echo /dev/shmem/shiftlight-extra || echo none)):"
  cat /dev/shmem/shiftlight-extra 2>/dev/null
  echo "== the plugin's log, extra lines:"
  grep "extra" $PLOG 2>/dev/null
  ;;
zone)
  [ -z "$2" ] && die "usage: sport.sh zone <handle> [secs]"
  run sport SP_PROBE=1 SP_HANDLES=$2 SP_EACH=${3:-20} ;;
say)
  [ -z "$3" ] && die "usage: sport.sh say 2|3|4 TEXT [secs]  (TEXT without spaces; _ = space)"
  run sport SP_SAY=1 SP_SAY_H=$2 SP_SAY_T=$3 SL_SECONDS=${4:-20} ;;
list)  run sport SP_PROBE=1 SP_BIGTEXT=1 SP_HANDLES=11,13,14,15,22 SP_EACH=${2:-10} ;;
scan)  run sport SP_SCAN=1 ;;
clear) run clear ;;
trace) run trace SL_SECONDS=${2:-60} SL_RPM=0 ;;
kombidemo) run sport SL_DEMO=1 SP_BUFS=${2:-19,20,16} SL_SECONDS=${3:-40} ;;
kombityre) run sport SL_DEMO=1 SP_TYRE_DEMO=1 SP_BUFS=${2:-19,20,16} SL_SECONDS=${3:-40} ;;
bmp)   run sport SP_BMP=1 SP_EACH=${3:-8} ${2:+SP_HANDLES=$2} ;;
bmpscan) run sport SP_BMPSCAN=${2:-5} SP_EACH=${3:-10} SP_BMPALL=1 ;;
bmpvar) run sport SP_BMPVAR=${2:-19} SP_EACH=${3:-6} ${4:+SP_VARS=$4} ${5:+SP_GAP=$5} ;;
bmp3)  run sport SP_BMP=1 SP_EACH=${2:-8} SP_BMPHDR=${3:-03010000} ;;
bmpsport) [ -z "$2" ] && die "usage: sport.sh bmpsport <surface> [secs]"
       run sport SP_BMPSPORT=$2 SL_SECONDS=${3:-30} ;;
kombilog)
  for f in $P/kombi-log.old.txt $P/kombi-log.txt; do
    echo "== $f ($( [ -f $f ] && wc -l < $f || echo 0) lines)"; cat $f 2>/dev/null
  done ;;
stop)
  [ -d $P ] && rm -f $P/on && echo "the app's switch \"on\" removed: the worker clears the HUD and ends within a second"
  ;;
check)
  echo "== plugins installed in iDrive and their connector ids (this app uses 230):"
  used=""
  for d in /var/opt/hmi/data/ID5/Plugins/*; do
    [ -d "$d" ] || continue
    ids=""
    for m in $d/*.manifest; do
      [ -f "$m" ] || continue
      i=$(sed -n 's/.*<id>\([0-9]*\)<\/id>.*/\1/p' "$m")
      ids="$ids $i"
    done
    echo "  ${d##*/}:${ids:- (no manifest)}"
    [ "${d##*/}" = ShiftLight ] || used="$used$ids "
  done
  case " $used " in
  *" 230 "*) echo "!! id 230 is already used by another plugin: do NOT install (tell Claude which one)"; bad=1 ;;
  *) echo "  id 230: free" ;;
  esac
  [ -d $P ] && echo "  ShiftLight folder exists already (install keeps a backup of it)" || echo "  ShiftLight: not installed yet"
  echo "== free space"; df -k /var/opt 2>/dev/null
  echo "== frameworks the plugin needs"
  for f in /opt/hmi/ID5/lib/libAppFramework.A.so /opt/hmi/ID5/lib/libCoreFramework.A.so; do
    [ -f $f ] && echo "  $f: $(wc -c < $f) bytes" || { echo "  !! $f missing"; bad=1; }
  done
  echo "== files ready in $DEV"; ls -l $DEV
  [ -z "$bad" ] && echo "CHECK OK: ready for sport.sh install" || echo "CHECK FAILED: do not install"
  ;;
install)
  [ -f $DEV/libShiftLight.so ] || die "$DEV/libShiftLight.so is missing"
  if [ -d $P ]; then
    t=$(date +%Y%m%d-%H%M%S 2>/dev/null); [ -z "$t" ] && t=$$
    mkdir -p $BK/ShiftLight-before-hudsport-$t && for f in $P/*; do [ -f "$f" ] && cp "$f" $BK/ShiftLight-before-hudsport-$t/; done
    echo "the old Plugins/ShiftLight saved to $BK/ShiftLight-before-hudsport-$t"
    rm -f $P/on; sleep 2
  fi
  S=$DEV/stage-ShiftLight
  rm -rf $S; mkdir -p $S || die "cannot write $S"
  cp $DEV/libShiftLight.so $DEV/ShiftLight.manifest $DEV/ShiftLight.xml $S/ || die "copy failed"
  cp $DEV/hudsport-worker.so $S/shiftlight-worker.so || die "copy failed"
  [ -d $P ] && for f in on sport-only manual-only shift-rpm car-map mode-names gear-ratios sport-text sport-box sport-tyres sport-tyre-scale sport-white sport-bar sport-layout car-extra; do
    [ -f $P/$f ] && cp $P/$f $S/
  done
  chmod 755 $S/libShiftLight.so $S/shiftlight-worker.so
  echo > $S/sport-hud
  echo > $S/on
  for f in libShiftLight.so ShiftLight.manifest ShiftLight.xml shiftlight-worker.so; do
    src=$DEV/$f; [ $f = shiftlight-worker.so ] && src=$DEV/hudsport-worker.so
    [ -f $S/$f ] && [ "$(wc -c < $S/$f)" = "$(wc -c < $src)" ] || die "$f did not copy"
  done
  rm -rf $P && mv $S $P || die "cannot move the folder into Plugins"
  echo "installed in $P (sport HUD on). Now restart iDrive (parked): hold the volume knob until the screen goes dark."
  echo "After the restart: My Vehicle -> Shift Light shows the menu; \"Shift light\" ticked = the sport HUD."
  ;;
uninstall)
  [ -d $P ] || die "nothing installed in $P"
  rm -f $P/on; sleep 2
  t=$(date +%Y%m%d-%H%M%S 2>/dev/null); [ -z "$t" ] && t=$$
  mkdir -p $BK && mv $P $BK/ShiftLight-$t && echo "moved to $BK/ShiftLight-$t. Restart iDrive (hold the volume knob)."
  ;;
on)    [ -d $P ] && echo > $P/on && echo "the app's switch \"on\" set again: the sport HUD comes back (if not: untick and tick Shift light, or restart iDrive)" ;;
restart)
  # the app's switch on, then iDrive restarted the head unit's own way (OnOffDSICommander appreset, as st1ng's installer does):
  # the navigation sets the cluster's HUD surfaces up again and the app starts with them
  [ -d $P ] && echo > $P/on && echo > $P/sport-hud
  ONOFF=
  for f in /opt/core/bin/OnOffDSICommander /opt/car/bin/OnOffDSICommander; do [ -z "$ONOFF" ] && [ -f $f ] && ONOFF=$f; done
  sync 2>/dev/null
  if [ -n "$ONOFF" ]; then
    echo "restarting iDrive ($ONOFF appreset): the screen goes dark, the BMW logo comes back in about 1 minute. The SSH link closes."
    $ONOFF appreset
  elif [ -f /net/hu-jacinto/opt/car/bin/OnOffDSICommander ]; then
    echo "restarting iDrive (hu-jacinto OnOffDSICommander appreset): back in about 1 minute. The SSH link closes."
    on -f hu-jacinto /opt/car/bin/OnOffDSICommander appreset
  else
    die "no OnOffDSICommander on this head unit: restart iDrive by hand (hold the volume knob until the screen goes dark)"
  fi ;;
shiftlight) [ -d $P ] && rm -f $P/sport-hud && echo "sport HUD off: untick and tick Shift light (or restart iDrive)" ;;
sporthud)   [ -d $P ] && echo > $P/sport-hud && echo "sport HUD on: untick and tick Shift light (or restart iDrive)" ;;
set)
  dir=$DEV; [ -d $P ] && dir=$P
  case "$2" in
  text)   echo "$3" > $dir/sport-text ;;
  layout) echo "$3" > $dir/sport-layout ;;
  white)  echo "$3 $4" > $dir/sport-white ;;
  extra)  shift 2; rm -f $dir/car-extra; for m in "$@"; do echo "$m" >> $dir/car-extra; done ;;
  bar)    echo "$3" > $dir/sport-bar ;;
  tyres)  echo "$3" > $dir/sport-tyres ;;
  tyrescale) echo "$3 $4" > $dir/sport-tyre-scale ;;
  box)    echo "$3" > $dir/sport-box ;;
  ratios) shift 2; echo "$*" > $dir/gear-ratios ;;
  modes)  shift 2; rm -f $dir/mode-names; for m in "$@"; do echo "$m" >> $dir/mode-names; done ;;
  *) die "usage: sport.sh set text|layout|white|bar|box|ratios|modes ..." ;;
  esac
  echo "written to $dir (the worker reads it when it starts: untick and tick Shift light)"
  ;;
status)
  for d in $DEV $P; do
    [ -d $d ] || continue
    echo "== $d"; ls -l $d
    for f in on sport-hud sport-text sport-box gear-ratios mode-names; do [ -f $d/$f ] && echo "  $f: $(cat $d/$f)"; done
  done
  echo "== car data ($CAR)"; cat $CAR 2>/dev/null || echo "  none (the iDrive app is not running)"
  if worker_running; then echo "== worker running, pid $(cat $PID)"; else echo "== no worker running"; fi
  echo "== worker log ($WLOG), last lines"; lastlines 25 $WLOG
  echo "== plugin log ($PLOG), last lines"; lastlines 12 $PLOG
  [ -f $P/events.log ] && { echo "== events.log"; lastlines 15 $P/events.log; }
  ;;
usblog)
  u=$(find_usb) || die "no USB stick found that can be written (FAT32 stick in the car's USB port? looked in /fs/usb*, /mnt/umass*, /net/hu-jacinto/fs/usb*)"
  case "$2" in
  on)
    [ -f "$u/hudsport.log" ] || echo "=== hudsport.log made by sport.sh usblog on, $(date 2>/dev/null)" > "$u/hudsport.log" || die "cannot write $u/hudsport.log"
    echo "live log on: $u/hudsport.log (every line the worker prints is appended; 4 MB per run)"
    case "$u" in
    /fs/usb[0-3]) ;;
    *) echo "NOTE: the worker only looks in /fs/usb0..3 of hu-omap; this stick is at $u, so it gets no live log."
       echo "      Use: sport.sh savelog (copies the logs at that moment)." ;;
    esac ;;
  off)
    [ -f "$u/hudsport.log" ] || die "no $u/hudsport.log"
    t=$(stamp); mv "$u/hudsport.log" "$u/hudsport-$t.log" && echo "live log off: kept as $u/hudsport-$t.log" ;;
  *) die "usage: sport.sh usblog on|off" ;;
  esac
  sync 2>/dev/null; echo "wait 5 s before pulling the stick out" ;;
savelog)
  u=$(find_usb) || die "no USB stick found that can be written (FAT32 stick in the car's USB port?)"
  t=$(stamp); o="$u/hudsport-logs/$t"
  mkdir -p "$o" || die "cannot make $o"
  echo "saving to $o ..."
  for f in $WLOG $PLOG $CAR /dev/shmem/shiftlight.pid /dev/shmem/shiftlight.log.old /dev/shmem/shiftlight-plugin.log.old; do
    [ -f $f ] && cp $f "$o/" 2>/dev/null && echo "  ${f##*/}"
  done
  for d in $P $DEV; do
    [ -d $d ] || continue
    n=${d##*/}
    mkdir -p "$o/$n"
    for f in $d/*; do
      case "$f" in *.so) continue ;; esac   # the programs themselves are not needed
      [ -f "$f" ] && cp "$f" "$o/$n/" 2>/dev/null
    done
    ls -l $d > "$o/$n/files.txt" 2>&1
    echo "  $n/ (settings, events, file list)"
  done
  /bin/ksh /var/opt/hudsport/sport.sh status > "$o/status.txt" 2>&1; echo "  status.txt"
  { echo "node: $(uname -a 2>/dev/null)"; echo "date: $(date 2>/dev/null)"; echo "usb: $u"
    ls -l /dev/shmem/ 2>/dev/null | grep -i "shift\|hud\|carplay"; } > "$o/system.txt" 2>&1; echo "  system.txt"
  if [ "$2" = trace ]; then
    if worker_running; then
      echo "  (no trace: the iDrive app's worker is running; untick Shift light first)"
    else
      echo "  tracing the MOST bus for 30 s (keep the engine running, change drive modes / gears if you can) ..."
      eval "$HMI_ENV SL_MODE=trace SL_DIR=$DEV SL_SECONDS=30 SL_RPM=0 LD_PRELOAD=$DEV/hudsport-worker.so /bin/cat" > "$o/trace.txt" 2>&1 < /dev/null
      echo "  trace.txt ($(wc -l < "$o/trace.txt") lines)"
    fi
  fi
  sync 2>/dev/null
  echo "done: $o. Wait 5 s before pulling the stick out." ;;
*) sed -n 2,49p /var/opt/hudsport/sport.sh ;;
esac
