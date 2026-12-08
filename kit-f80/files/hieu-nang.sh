#!/bin/ksh
# READ-ONLY: CPU and memory of the HUD worker and of the iDrive HMI, with the HUD running (A) and stopped (B).
# Nothing is written except the app's "on" switch (removed for B, put back at the end with sport.sh on).
P=/var/opt/hmi/data/ID5/Plugins/ShiftLight
PID=/dev/shmem/shiftlight.pid
snap() {
  echo "--- $1  $(date)"
  pidin info 2>&1 | head -6
  w=$(cat $PID 2>/dev/null)
  if [ -n "$w" ] && kill -0 $w 2>/dev/null; then
    echo "worker pid $w"; pidin -p $w times 2>&1 | head -8; pidin -p $w mem 2>&1 | head -14
  else
    echo "worker: not running"
  fi
  pidin times 2>&1 | grep -i -e HmiMain -e "pid " | head -12
}
hog() {
  if which hogs >/dev/null 2>&1; then echo "--- hogs $1 (6 x 5 s)"; hogs -i 6 -s 5 2>&1 | head -80
  else echo "--- hogs not found on this unit"; fi
}
echo "=== A: HUD running (engine on, revs moving if possible)"
/bin/ksh /var/opt/hudsport/sport.sh on >/dev/null 2>&1; sleep 8
snap A0; sleep 30; snap A1; hog A
echo "=== B: HUD stopped (idle)"
rm -f $P/on; sleep 5
snap B0; sleep 30; snap B1; hog B
/bin/ksh /var/opt/hudsport/sport.sh on >/dev/null 2>&1
echo "=== end (HUD switched on again)"
