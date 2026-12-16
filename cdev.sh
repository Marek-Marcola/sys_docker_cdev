#!/bin/bash
#
# Docker/OCI image lifecycle management.

VERSION_BIN="261217"

SN="${0##*/}"
ID="[${SN%.sh}]"

PREFIX="is"
SUFFIX=""
REGP=""
DEBUG=0
BUILDKIT=0

DFILE=""
EFILE=""
INST=""
TYPE=""
FREG=""
FROM=""
REPO=""
VER=""
VERS=""
TAG=""
DATE=""
GZIP=1
SDIR="/dep/i"

WIDTH=80
KEEPR=20

ARCHIVE=0
ARCHIVE_DIR="/tmp"
INSTALL_RSYNC=0
INSTALL_RSYNC_HL="$(hostname -s)"
INSTALL_ANPB=0
INSTALL_ANPB_HP="cdev"
VERSION=0
STAGE_LIST=0
PULL=0
BUILD=0
BUILDF=0
PUSH=0
SAVE=0
SLIST=0
SLOAD=0
ARCH=0
LIST=0
HIST=0
CHAIN=0
FILES=0
INSPECT=0
PRUNE=0
PRUNE_TYPE=""
RUN=0
EXEC=0
EVAL=0
DEL=0
DEL_KEEP=5
DELR=0
ESHOW=0
HELP=0
QUIET=0

PODMAN=""

declare -a ARGS1
ARGS2=""
NA1=0
NA2=0

s=0

ls | grep -q Dockerfile
[[ $? -eq 0 ]] && REPO="$(basename $(pwd))"

: ${COMM:=$(readlink -f ${BASH_SOURCE})}

if [ $(type -t podman) ]; then
  PODMAN=1
fi

while [ $# -gt 0 ]; do
  case $1 in
    --ver*|-ver*)
      VERSION=1
      shift
      ;;
    --arch*|-arch*)
      ARCHIVE=1
      [[ -n "$2" && ${2:0:1} != "-" ]] && ARCHIVE_DIR="$2" && shift
      shift
      ;;
    --inst*|-inst*)
      INSTALL_RSYNC=1
      [[ -n "$2" && ${2:0:1} != "-" ]] && INSTALL_RSYNC_HL="$2" && shift
      shift
      ;;
    --anpb|-anpb)
      INSTALL_ANPB=1
      [[ -n "$2" && ${2:0:1} != "-" ]] && INSTALL_ANPB_HP="$2" && shift
      shift
      ;;
    --stage|-stage)
      STAGE_LIST=1
      shift
      ;;
    -P)
      PULL=1
      shift
      ;;
    -bpd)
      BUILD=1
      CHAIN=1
      PUSH=1
      LIST=2
      DEL=1
      EVAL=1
      shift
      ;;
    -bpsd)
      BUILD=1
      CHAIN=1
      PUSH=1
      LIST=2
      SAVE=1
      SDIR=/tmp
      DEL=1
      EVAL=1
      shift
      ;;
    -lpa)
      QUIET=1
      SLOAD=1
      PUSH=1
      ARCH=1
      shift
      ;;
    -b)
      BUILD=1
      CHAIN=1
      shift
      ;;
    -bf)
      BUILDF=1
      shift
      ;;
    -p)
      PUSH=1
      shift
      ;;
    -l)
      LIST=1
      shift
      ;;
    -lr)
      LIST=2
      shift
      ;;
    -H*)
      [[ "$1" != "-H" ]] && HIST=${1:2} || HIST=$WIDTH
      shift
      ;;
    -i)
      INSPECT=1
      shift
      ;;
    -ip)
      PRUNE=1
      PRUNE_TYPE="$2"
      shift; shift
      ;;
    -ic)
      CHAIN=1
      shift
      ;;
    -if)
      FILES=1
      QUIET=1
      shift
      ;;
    -is)
      SAVE=1
      SDIR="$2"
      shift; shift
      ;;
    -z)
      GZIP=1
      shift
      ;;
    -il)
      SLOAD=1
      SDIR="$2"
      shift; shift
      ;;
    -ls)
      QUIET=1
      SLIST=1
      shift
      ;;
    -A)
      ARCH=1
      shift
      ;;
    -r)
      RUN=1
      CHAIN=1
      shift
      ;;
    -rr)
      RUN=2
      shift
      ;;
    -rs)
      RUN=1
      ARGS2="bash -l"
      CHAIN=1
      shift
      ;;
    -rse)
      RUN=1
      ARGS1+=('--entrypoint=["bash","-l"]')
      CHAIN=1
      shift
      ;;
    -k)
      RUN=3
      shift
      ;;
    -e)
      EXEC=1
      shift
      ;;
    -x)
      EVAL=1
      shift
      ;;
    -dr*)
      [[ "$1" != "-dr" ]] && DELR=${1:3} || DELR=$KEEPR
      shift
      ;;
    -d*)
      DEL=1
      [[ "$1" != "-d" ]] && DEL_KEEP=${1:2}
      shift
      ;;
    -R)
      REPO="$2"
      shift; shift
      ;;
    -V)
      VER="$2"
      shift; shift
      ;;
    -T)
      TAGS="$TAGS $2"
      shift; shift
      ;;
    -t)
      DATE=$(echo -n $2|sed 's/^\(......\)\(....\)\(.*\)/\1 \2/')
      DATE=$(date -d "$DATE" +%s)
      shift; shift
      ;;
    -FR)
      FREG="$2"
      shift; shift
      ;;
    -F)
      FROM="$2"
      shift; shift
      ;;
    -D)
      DEBUG=1
      shift
      ;;
    -bk)
      BUILDKIT=1
      shift
      ;;
    -DF)
      DFILE=$2
      shift; shift
      ;;
    -I*)
      [[ "$1" != "-I" ]] && INST="${1:2}" || INST="-i"
      shift
      ;;
    -bt)
      TYPE="$2"
      shift; shift
      ;;
    -S*)
      [[ "$1" != "-S" ]] && SUFFIX="${1:2}" || SUFFIX=""
      shift
      ;;
    -s)
      ESHOW=1
      QUIET=1
      [[ -n "$2" ]] && REPO="$2" && shift
      shift
      ;;
    -na1)
      NA1=1
      shift
      ;;
    -na2)
      NA2=1
      shift
      ;;
    -h|-help|--help)
      HELP=1
      shift
      ;;
    -q)
      QUIET=1
      shift
      ;;
    --)
      shift
      ARGS2=$*
      break
      ;;
    *)
      ARGS1+=("$1")
      shift
      ;;
  esac
done

#
# stage: HELP
#
if [ $HELP -eq 1 ]; then
  echo "Container development tools (docker,podman)."
  echo ""
  echo "$SN -ver                                                    # version"
  echo "$SN -arch [dir]                                             # archive"
  echo "$SN -inst [host_list]    [-x]                               # install with rsync"
  echo "$SN -anpb [host_pattern] [-x]                               # install with ansible"
  echo "$SN -stage                                                  # stage list"
  echo ""
  echo "$SN -P  [-R repo] [-F from] [-FR reg]                       # pull, repo, from_image, from_reg"
  echo "$SN -b  [-R repo] [-V vers] [-T tags] [-t date]             # build, repo, versions, tags, tag YYYYMMDDhhmm"
  echo "            [-F from] [-FR reg] [-D] [-bk]                      # from_image, from_reg, debug, BuildKit"
  echo "            [-DF dockerfile] [-I[inst]]                         # dockerfile, instance (default: inst=i)"
  echo "            [-bt type] [-S-suffix]                              # build type, suffix"
  echo "$SN -bf [-R repo]                                           # build from list, repo"
  echo "$SN -p  [-R repo] [-V ver] [-T tags] [-t date]              # push, repo, version, tags, tag YYYYMMDDhhmm"
  echo "$SN -l  [-R repo]                                           # list prefix/repo"
  echo "$SN -lr [-R repo]                                           # list regs/prefix/repo"
  echo ""
  echo "$SN -r  [-R repo] [-V ver|tag] [args1] [-- args2]           # docker run prefix/repo:tag"
  echo "$SN -rr [-R repo] [-V ver|tag] [args1] [-- args2]           # docker run reg/prefix/repo:tag"
  echo "$SN -rs                                                     # alias: -r -- bash -l"
  echo "$SN -rse                                                    # alias: -r --entrypoint=[\"bash\",\"-l\"]"
  echo "$SN -e  [-R repo] [-V ver|tag] [args1]                      # docker exec in reg/prefix/repo:tag cdev-repo-xxxxx"
  echo "$SN -k  [-R repo] [-V ver|tag] [args1] [-- args2]           # k8s run reg/prefix/repo:tag"
  echo ""
  echo "$SN -dr[k] [-R repo] [-x]                                   # image delete regs/prefix/repo (default: k[eep]=$KEEPR),show,run"
  echo "$SN -d[k]  [-R repo] [-x]                                   # image delete prefix/repo (default: k[eep]=$DEL_KEEP),show,run"
  echo "$SN -H[w]  [-R repo]                                        # image history (default: w[idth]=$WIDTH)"
  echo "$SN -i                                                      # image inspect"
  echo "$SN -ic                                                     # image chain"
  echo "$SN -if                                                     # image files"
  echo "$SN -is dir  [-R repo] [-V ver] [-t date] [-S-suffix] [-z]  # image save, repo, version, YYYYMMDDhhmm, suffix, gzip"
  echo "$SN -il dir  [-p] [-A]                                      # image load (all from dir), push, archive"
  echo "$SN -il file [-R repo -V ver -t date [-S-suffix]] [-p] [-A] # image load, repo, version, YYYYMMDDhhmm, suffix, push, archive"
  echo "$SN -ip d|is|a                                              # image prune: dangling, unused is/*, all unused"
  echo ""
  echo "$SN -ls                                                     # spooler list"
  echo "$SN -lpa                                                    # alias: -il /dep/i -p -A -q"
  echo ""
  echo "$SN -bpd                                                    # alias: -b -p -lr -ic -d -x"
  echo "$SN -bpsd                                                   # alias: -b -p -lr -ic -d -x -is /tmp"
  echo ""
  echo "$SN -s [re]                                                 # env show"
  echo "$SN                                                         # info"
  echo ""
  echo "opts:"
  echo "  -q   quiet"
  echo "  -na1 clear args1"
  echo "  -na2 clear args2"
  echo "  -Sd  sdir ($SDIR)"
  echo ""
  echo "env files: /usr/local/etc/cdev.env \$HOME/.cdev.env .cdev.env \$CDEVENV"
  echo "save name: is-repo-ver-date[-suffix].tar[.gz]"
  echo ""
  echo "note (build image):"
  echo "  c"
  echo "  c -b"
  echo "  c -bpd"
  echo "  c -bpsd"
  echo ""
  echo "note (load images):"
  echo "  c -ls"
  echo "  c -lpa"
  exit 0
fi

#
# stage: FUNCTIONS
#

# get ipv4 of network interface
ipa() {
  ifconfig $1 | grep mask | awk '{print $2}'
}

# get ipv4 of host name
n2a() {
  getent -i ahostsv4 $1 | head -1 | awk '{print $1}'
}

#
# stage: CONFIG
#
for f in /usr/local/etc/cdev.env $HOME/.cdev.env .cdev.env $CDEVENV; do
  if [ -e $f ]; then
    [[ "$EFILE" != "" ]] && EFILE="$EFILE $f" || EFILE="$f"
    . ${f}
  fi
done

if [ "$RUN_OPT_CUSTOM1" != "" ]; then
  RUN_OPT_CUSTOM1=$(echo $RUN_OPT_CUSTOM1|xargs)
fi
if [ "$RUN_OPT_CUSTOM2" != "" ]; then
  RUN_OPT_CUSTOM2=$(echo $RUN_OPT_CUSTOM2|xargs)
fi

VERS=$(echo $VER|tr "," " ")
VER=$(echo $VERS|awk '{printf "%s",$1}')

[[ "$NA1" = "1"  ]] && RUN_OPT_CUSTOM1=""
[[ "$NA2" = "1"  ]] && RUN_OPT_CUSTOM2=""
[[ "$DATE" = ""  ]] && DATE="$(date '+%s')"
[[ "$VER" != ""  ]] && TAGS="$VER.$(date -d @$DATE '+%y%m%d%H%M') $TAGS"
[[ "$TAG" != ""  ]] && TAGS="$TAGS $TAG"
[[ "$FREG" != "" ]] && FROM="$FREG/$FROM"

TAGS=$(echo $TAGS|tr "," " ")

for t in $TAGS; do
  T="$T ${t}${SUFFIX}"
done

TAGS=$(echo $T)

if [ $DEBUG != 0 -o $BUILDKIT != 0 ]; then
  export DOCKER_BUILDKIT=1
  BUILD_OPT_DEBUG="--progress plain"
fi

: ${BUILDAH_FORMAT:=docker}
export BUILDAH_FORMAT

: ${SRC_URI:="http://repo"}
: ${SRC_OPT:="-sSL -f -k"}

if [ "$DFILE" != "" ]; then
  :
elif [ -f Dockerfile-${REPO}-${VER}${INST} ]; then
  DFILE=Dockerfile-${REPO}-${VER}${INST}
elif [ -f Dockerfile-${REPO}${INST} ]; then
  DFILE=Dockerfile-${REPO}${INST}
elif [ -f Dockerfile-${VER}${INST} ]; then
  DFILE=Dockerfile-${VER}${INST}
elif [ -f Dockerfile${INST} ]; then
  DFILE=Dockerfile${INST}
fi

#
# stage: VERSION
#
if [ $VERSION -eq 1 ]; then
  echo "${0##*/}  $VERSION_BIN"
  [[ "$VERSION_ENV" != "" ]] && echo "cdev.env $VERSION_ENV"
  if [ $(type -t docker) ]; then
    set -ex
    docker --version
    { set +ex; } 2>/dev/null
  fi
  if [ $(type -t podman) ]; then
    set -ex
    podman --version
    { set +ex; } 2>/dev/null
  fi
  if [ $(type -t containerd) ]; then
    set -ex
    containerd --version
    { set +ex; } 2>/dev/null
  fi
  exit 0
fi

#
# stage: ARCHIVE
#
if [ $ARCHIVE -eq 1 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ARCHIVE (DIR=$ARCHIVE_DIR)"

  if [ ! -d "$ARCHIVE_DIR" ]; then
    echo "$ID: E: arch dir not found: $ARCHIVE_DIR"
    exit 1
  fi

  if [ ! -f cdev.sh ]; then
    echo "$ID: E: no files to archive"
    exit 1
  fi

  D=sys_docker_cdev_$(date "+%y%m%d%H%M")
  F=$ARCHIVE_DIR/$D.tar

  set -x
  tar cf $F --transform "s|^|$D/|" LICENSE README* *.sh *.env
  gzip -f $F
  ls -ogh --time-style=long $F.gz
  { set +x; } 2>/dev/null

  exit 0
fi

#
# stage: INSTALL-RSYNC
#
if [ $INSTALL_RSYNC -eq 1 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INSTALL-RSYNC (EVAL=$EVAL HL=$INSTALL_RSYNC_HL)"

  [[ $EVAL -ne 1 ]] && EVAL_OPT="-n" || EVAL_OPT=""

  if [ -f cdev.sh ]; then
    for d in /usr/local/bin/ /pub/pkb/pb/playbooks/999210-cdev/files/; do
      if [ -d $d ]; then
        set -ex
        rsync -ai $EVAL_OPT cdev.sh $d
        { set +ex; } 2>/dev/null
      fi
    done
  elif [ -f /pub/pkb/pb/playbooks/999210-cdev/files/cdev.sh ]; then
    for h in $(echo $INSTALL_RSYNC_HL|sed 's/,/ /g'); do
      set -ex
      rsync -ai $EVAL_OPT /pub/pkb/pb/playbooks/999210-cdev/files/cdev.sh $h:/usr/local/bin/cdev.sh
      { set +ex; } 2>/dev/null
    done
  fi

  if [ -f cdev.env ]; then
    for d in /usr/local/etc/ /pub/pkb/pb/playbooks/999210-cdev/files/; do
      if [ -d $d ]; then
        set -ex
        rsync -ai $EVAL_OPT cdev.env $d
        { set +ex; } 2>/dev/null
      fi
    done
  elif [ -f /pub/pkb/pb/playbooks/999210-cdev/files/cdev.env ]; then
    for h in $(echo $INSTALL_RSYNC_HL|sed 's/,/ /g'); do
      set -ex
      rsync -ai $EVAL_OPT /pub/pkb/pb/playbooks/999210-cdev/files/cdev.env $h:/usr/local/etc/cdev.env
      { set +ex; } 2>/dev/null
    done
  fi

  if [ -f zlocal-cdev.sh ]; then
    for d in /etc/profile.d/ /pub/pkb/pb/playbooks/999210-cdev/files/; do
      if [ -d $d ]; then
        set -ex
        rsync -ai $EVAL_OPT zlocal-cdev.sh $d
        { set +ex; } 2>/dev/null
      fi
    done
  elif [ -f /pub/pkb/pb/playbooks/999210-cdev/files/zlocal-cdev.sh ]; then
    for h in $(echo $INSTALL_RSYNC_HL|sed 's/,/ /g'); do
      set -ex
      rsync -ai $EVAL_OPT /pub/pkb/pb/playbooks/999210-cdev/files/zlocal-cdev.sh $h:/etc/profile.d/zlocal-cdev.sh
      { set +ex; } 2>/dev/null
    done
  fi

  exit 0
fi

#
# stage: INSTALL-ANPB
#
if [ $INSTALL_ANPB -eq 1 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INSTALL-ANPB (EVAL=$EVAL HP=$INSTALL_ANPB_HP)"

  if [ ! $(type -t anpb) ]; then
    echo "$ID: E: command not found: anpb"
    exit 1
  fi

  [[ $EVAL -ne 1 ]] && EVAL_OPT="--check --diff" || EVAL_OPT=""

  set -ex
  anpb cdev_install.yml -e h=$INSTALL_ANPB_HP $EVAL_OPT
  { set +ex; } 2>/dev/null

  exit 0
fi

#
# stage: STAGE-LIST
#
if [ $STAGE_LIST -eq 1 ]; then
  cat $COMM | grep '^#' | grep 'stage:'
  exit 0
fi

#
# stage: INFO
#
if [ $QUIET -eq 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INFO"

  [[ -n $INFO ]] && echo "info    = ${INFO}"
  echo "cwd     = $(pwd -P)"
  echo "efile   = ${EFILE:-[none]}"
  echo "dfile   = ${DFILE:-[none]}"
  echo "inst    = ${INST:-[none]}"
  echo "from    = ${FROM:-[none]}"
  echo "prefix  = ${PREFIX:-[none]}"
  echo "suffix  = ${SUFFIX:-[none]}"
  echo "type    = ${TYPE:-[none]}"
  echo "repo    = ${REPO:-[none]}"
  echo "ver     = ${VER:-[none]}"
  echo "vers    = ${VERS:-[none]}"
  echo "tags    = ${VER:-[none]}${SUFFIX} $TAGS"
  echo "regs    = ${REGISTRY_HOST:-[none]}"
  echo "regp    = ${REGP:-[none]}"

  if [ "$REGISTRY_HOST" = "" -o "$REPO" = "" ]; then
    regi="[none]"
  else
    regi=$(echo $REGISTRY_HOST|awk '{print $1}')
    [[ "$REGP" != "" ]] && regi=$regi/$REGP/$REPO || regi=$regi/$REPO
    [[ "$VER" = "" ]] && regi=$regi:latest || regi=$regi:${VER}${SUFFIX}
  fi
  echo "regi    = $regi"
  echo "save    = $PREFIX-$REPO-$VER-$(date -d @$DATE '+%y%m%d%H%M')$SUFFIX.tar"

  echo "src_uri = ${SRC_URI:-[none]}"
  echo "src_opt = ${SRC_OPT:-[none]}"

  echo "k8s     = ${KUBECONFIG:-[none]}"

  if [ "${ARGS1[*]}" != "" -o "$RUN_OPT_CUSTOM1" != "" ]; then
    echo "args1   = $(echo $RUN_OPT_CUSTOM1 ${ARGS1[*]}|sed 's/--/\n--/g'|grep -v '^$'|sed '2,$s/^--/          --/')"
  else
    echo "args1   = [none]"
  fi
  if [ "$ARGS2" != "" -o "$RUN_OPT_CUSTOM2" != "" ]; then
    echo "args2   = $RUN_OPT_CUSTOM2 $ARGS2"
  else
    echo "args2   = [none]"
  fi

  if [ "$DOCS" != "" ]; then
    echo -n "docs    = "
    for s in "${DOCS[@]}"; do
      echo "$s"
    done | sed '2,$s/^/          /'
  fi
fi

#
# stage: ENV-SHOW
#
if [ $ESHOW -eq 1 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ENV-SHOW"

  for f in /usr/local/etc/cdev.env $HOME/.cdev.env .cdev.env $CDEVENV; do
    if [ -e $f ]; then
      set -ex
      sed -n "/^if.*$REPO/,/^fi/p" $f
      { set +ex; } 2>/dev/null
      echo
    fi
  done
fi

#
# stage: SPOOLER-LOAD
#
if [ $SLOAD -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: SPOOLER-LOAD"

  if [ ! -f "$SDIR" -a ! -d "$SDIR" ]; then
    echo "$ID: E: access: $SDIR"
    exit 1
  fi

  if [ -d "$SDIR" ]; then
    if [ $PUSH -ne 0 ]; then
      P="-p -lr"
    fi
    if [ $ARCH -ne 0 ]; then
      A="-A"
    fi

    set -ex
    cd $SDIR
    tree --noreport -F -C -L 1 -f $SDIR
    { set +ex; } 2>/dev/null
    echo

    if [ -n "$(ls is-*.tar.gz 2>/dev/null)" ]; then
      ls is-*.tar.gz 2>/dev/null | sort | \
      while read I; do
        set -ex
        gunzip $I
        { set +ex; } 2>/dev/null
      done
      echo
    fi

    ls is-*.tar 2>/dev/null | sort | \
    while read I; do
      R=$(echo $I|sed -E -n 's/^is-([a-zA-Z-].*)-([0-9a-zA-Z.].*)-([0-9]{10}).*/\1/p')
      V=$(echo $I|sed -E -n 's/^is-([a-zA-Z-].*)-([0-9a-zA-Z.].*)-([0-9]{10}).*/\2/p')
      t=$(echo $I|sed -E -n 's/^is-([a-zA-Z-].*)-([0-9a-zA-Z.].*)-([0-9]{10}).*/\3/p')
      S=$(echo $I|sed -E -n 's/^(.*)-([0-9]{10})-(.*).tar/\3/p')
      S=${S:+-S-}$S
      set -ex
      cdev.sh -q -il $SDIR/$I -R $R -V $V -t $t $S -ic $P $A 2>&1 | sed 's/^/  /'
      { set +ex; } 2>/dev/null
      echo
    done

    exit 0
  fi

  if [ -f "$SDIR" ]; then
    set -ex
    docker load -i $SDIR
    { set +ex; } 2>/dev/null

    if [ "$REPO" != "" ]; then
      echo
      D="$(date -d @$DATE '+%y%m%d%H%M')"
      for t in ${VER}${SUFFIX} $TAGS; do
        TSRC=$PREFIX/$REPO:$VER.${D}${SUFFIX}
        TDST=$PREFIX/$REPO:$t
        if [ "$TSRC" != "$TDST" ]; then
          set -ex
          docker image tag $TSRC $TDST
          { set +ex; } 2>/dev/null
        fi
      done
    fi
    if [ $ARCH -ne 0 ]; then
      if [ -d archive ]; then
        echo
        set -ex
        mv -fv $SDIR archive/
        { set +ex; } 2>/dev/null
      fi
    fi
  fi
fi

#
# stage: SPOOLER-LIST
#
if [ $SLIST -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: SPOOLER-LIST"

  if [ ! -d $SDIR ]; then
    echo "$ID: E: no spooler dir: $SDIR"
    exit 1
  fi

  set -ex
  cd $SDIR
  tree --noreport -F -C -L 1 -f $SDIR
  { set +ex; } 2>/dev/null

  i=$(du -sh . | awk '{print $1}')

  if [ "$i" != "0" ]; then
    echo "[$i]"
  fi
fi

#
# stage: PULL
#
if [ $PULL -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PULL"

  set -ex
  docker image pull $FROM
  { set +ex; } 2>/dev/null
fi

#
# stage: BUILD
#
if [ $BUILD -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: BUILD"

  if [ "$REPO" = "" -o "$VER" = "" -o "$DFILE" = ""  ]; then
    echo "$ID: E: require dfile,repo,ver"
    exit 1
  fi

  D="$(date -d @$DATE '+%y-%m-%d_%H:%M')"
  HR="$(getent hosts repo | awk '{print $1}')"
  [[ "$HR" != "" ]] && BUILD_OPT_ADD_HOST="--add-host=repo:$HR"
  [[ "$FROM" != "" ]] && BUILD_OPT_ADD_ARG="--build-arg FROM="$FROM""

  if [ "$FREG" != "" ]; then
    set -ex
    docker image pull -q $FROM
    { set +ex; } 2>/dev/null
  fi

  set -ex
  time docker image build \
    --build-arg DATE="$D" \
    --build-arg TYPE="$TYPE" \
    --build-arg REPO="$REPO" \
    --build-arg VER="$VER" \
    --build-arg VERS="$VERS" \
    --build-arg SRC_URI="$SRC_URI" \
    --build-arg SRC_OPT="$SRC_OPT" \
    --label info.cdev="$D,REPO=$REPO,VER=$VER,FROM=$FROM" \
    --tag $PREFIX/$REPO:${VER}${SUFFIX} \
    --file $DFILE \
    --force-rm \
    $BUILD_OPT_ADD_HOST \
    $BUILD_OPT_ADD_ARG \
    $BUILD_OPT_CUSTOM \
    $BUILD_OPT_DEBUG \
    .
  { set +ex; } 2>/dev/null

  echo
  for t in $TAGS; do
    set -ex
    docker image tag $PREFIX/$REPO:${VER}${SUFFIX} $PREFIX/$REPO:$t
    { set +ex; } 2>/dev/null
  done
fi

#
# stage: PUSH
#
if [ $PUSH -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PUSH"

  if [ "$REPO" = "" -o "$VER" = "" -o "$REGISTRY_HOST" = ""  ]; then
    echo "$ID: E: require repo,ver,reg"
    exit 1
  fi

  for r in $REGISTRY_HOST; do
    REG=$(echo $r|sed -e 's#^http://##' -e 's#^https://##')
    [[ "$REGP" != "" ]] && REG=${REG}/${REGP}
    for t in ${VER}${SUFFIX} $TAGS; do
      set -ex
      docker image tag  $PREFIX/$REPO:${VER}${SUFFIX} $REG/$REPO:$t
      docker image push $REG/$REPO:$t -q
      docker image rm   $REG/$REPO:$t
      { set +ex; } 2>/dev/null
    done
  done
fi

#
# stage: SAVE
#
if [ $SAVE -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: SAVE"

  if [ "$REPO" = "" -o "$VER" = "" ]; then
    echo "$ID: E: require repo,ver"
    exit 1
  fi
  if [ ! -d "$SDIR" ]; then
    echo "$ID: E: access: $SDIR"
    exit 1
  fi

  T=$(date -d @$DATE '+%y%m%d%H%M')

  set -ex
  docker save -o $SDIR/$PREFIX-$REPO-$VER-${T}${SUFFIX}.tar $PREFIX/$REPO:$VER.${T}${SUFFIX}
  { set +ex; } 2>/dev/null

  echo
  set -ex
  chmod a+r $SDIR/$PREFIX-$REPO-$VER-${T}${SUFFIX}.tar
  ls -ogh --time-style=long $SDIR/$PREFIX-$REPO-$VER-${T}${SUFFIX}.tar
  { set +ex; } 2>/dev/null

  if [ $GZIP -ne 0 ]; then
    echo
    set -ex
    gzip $SDIR/$PREFIX-$REPO-$VER-${T}${SUFFIX}.tar
    gzip -lv $SDIR/$PREFIX-$REPO-$VER-${T}${SUFFIX}.tar.gz
    { set +ex; } 2>/dev/null

    echo
    set -ex
    chmod a+r $SDIR/$PREFIX-$REPO-$VER-${T}${SUFFIX}.tar.gz
    ls -ogh --time-style=long $SDIR/$PREFIX-$REPO-$VER-${T}${SUFFIX}.tar.gz
    { set +ex; } 2>/dev/null
  fi
fi

#
# stage: LIST
#
if [ $LIST -eq 1 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: LIST"

  set -ex
  docker image list $PREFIX/$REPO
  { set +ex; } 2>/dev/null
fi

#
# stage: LIST-REG
#
if [ $LIST -eq 2 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: LIST-REG"

  if [ "$REGISTRY_HOST" = ""  ]; then
    echo "$ID: E: require reg"
    exit 1
  fi

  for r in $REGISTRY_HOST; do
    if [ "$REPO" != "" ]; then
      [[ "$REGP" != "" ]] && FREPO=$REGP/$REPO || FREPO=$REPO
      echo | xargs -L1 -t curl -sSL -f -k --netrc-file $REGISTRY_AUTH $r/v2/$FREPO/tags/list | jq
    else
      echo | xargs -L1 -t curl -sSL -f -k --netrc-file $REGISTRY_AUTH "$r/v2/_catalog?n=500" | jq
    fi
  done
fi

#
# stage: DELETE-REG
#
if [ $DELR -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: DELETE-REG (keep=$DELR,EVAL=$EVAL)"

  if [ "$REPO" = "" -o "$REGISTRY_HOST" = ""  ]; then
    echo "$ID: E: require repo,reg"
    exit 1
  fi

  H="-H Accept:application/vnd.oci.image.manifest.v1+json"
  H="$H -H Accept:application/vnd.oci.image.index.v1+json"
  H="$H -H Accept:application/vnd.docker.distribution.manifest.v2+json"

  for r in $REGISTRY_HOST; do
    [[ "$REGP" != "" ]] && FREPO=$REGP/$REPO || FREPO=$REPO
    echo "[$r/$FREPO]"
    TAGS=$(curl -sSL -f -k --netrc-file $REGISTRY_AUTH $r/v2/$FREPO/tags/list|jq|grep -E '\.[0-9]{10}'|xargs -L1|
      sed 's/,$//' |awk -F. '{print $NF,$0}'|sed 's/^20//'|sort -nr|cut -f2- -d' '|sed "1,${DELR}d"|sort -n)
    for TAG in $TAGS; do
      DCD=$(curl -sSL -f -k --netrc-file $REGISTRY_AUTH -I $H $r/v2/$FREPO/manifests/$TAG|
        grep -i docker-content-digest|awk '{print $2}' | tr -d "\t\r\n")
      if [ "$DCD" != "" ]; then
        echo "# TAG=$TAG"
        if [ $EVAL -ne 0 ]; then
          echo | xargs -L1 -t curl -sSL -f -k --netrc-file $REGISTRY_AUTH $H -X DELETE $r/v2/$FREPO/manifests/$DCD
        fi
      fi
    done
  done
fi

#
# stage: DELETE
#
if [ $DEL -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: DELETE (keep=$DEL_KEEP,EVAL=$EVAL)"

  if [ "$REPO" = "" ]; then
    echo "$ID: E: require repo"
    exit 1
  fi

  if ! [[ $DEL_KEEP =~ ^[0-9]+$ ]] ; then
    echo "$ID: E: keep not integer"
    exit 1
  fi

  if [ -z "$PODMAN" ]; then
    R="$PREFIX/$REPO"
  else
    R="--filter reference=$PREFIX/$REPO"
  fi

  if [ $DEL_KEEP -eq 0 ]; then
    docker image ls -q $PREFIX/$REPO | tac | xargs -L1 -tr docker image rm -f
  else
    B=$(docker image ls --format "{{.ID}}" $PREFIX/$REPO | uniq | head -$DEL_KEEP | tail -1)
    if [ "$B" != "" ]; then
      docker image ls -q --filter before=$B $R | tac | \
      while read ID; do
        echo "# ID=$ID"
        if [ $EVAL -ne 0 ]; then
          set -ex
          docker image rm -f $ID
          { set +ex; } 2>/dev/null
        fi
      done
    fi
  fi
fi

#
# stage: HISTORY
#
if [ $HIST -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: HISTORY"

  if [ "$REPO" = "" -o "$VER" = ""  ]; then
    echo "$ID: E: require repo,ver"
    exit 1
  fi

  set -ex
  docker image history \
    --format "table {{printf \"%.19s\" .ID}}\t{{.CreatedSince}}\t{{printf \"%.${HIST}s\" .CreatedBy}}\t{{.Size}}" \
    --no-trunc \
    $PREFIX/$REPO:$VER
  { set +ex; } 2>/dev/null
fi

#
# stage: INSPECT
#
if [ $INSPECT -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INSPECT"

  if [ "$REPO" = "" -o "$VER" = ""  ]; then
    echo "$ID: E: require repo,ver"
    exit 1
  fi

  set -ex
  docker image inspect $PREFIX/$REPO:$VER
  { set +ex; } 2>/dev/null
fi

#
# stage: PRUNE
#
if [ $PRUNE -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PRUNE (TYPE=$PRUNE_TYPE)"

  if [ "$PRUNE_TYPE" = "d" ]; then
    set -ex
    docker image prune -f
    { set +ex; } 2>/dev/null
  elif [ "$PRUNE_TYPE" = "is" ]; then
    set -ex
    docker image prune --all --filter label=info.from
    { set +ex; } 2>/dev/null
  elif [ "$PRUNE_TYPE" = "a" ]; then
    set -ex
    docker image prune --all
    { set +ex; } 2>/dev/null
  else
    echo "$ID: E: supported image prune types: d - dangling, is - is/*, a - all"
    exit 1
  fi
fi

#
# stage: BUILDF
#
if [ $BUILDF -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: BUILD-FROM-LIST"

  if [ "$REPO" != "" ]; then
    echo "$PREFIX/$REPO:$VER"
    F=$(cdev.sh -R $REPO|grep ^from|awk '{print $3}')
    R=$(echo $F|awk -F: '{print $1}')
    echo " - $F"

    while [[ $R =~ ^${PREFIX}/ ]]; do
      F=$(cdev.sh -R ${R:3}|grep from|awk '{print $3}')
      R=$(echo $F|awk -F: '{print $1}')
      echo " - $F"
    done
  fi
fi

#
# stage: CHAIN
#
if [ $CHAIN -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: CHAIN"

  if [ "$REPO" = "" -o "$VER" = ""  ]; then
    echo "$ID: E: require repo,ver"
    exit 1
  fi

  echo "ManifestType    $(podman image inspect --format '{{ .ManifestType }}' $PREFIX/$REPO:$VER$SUFFIX)"

  docker image history $PREFIX/$REPO:$VER$SUFFIX | grep info.cdev > /dev/null 2>&1

  if [ $? -eq 0 ]; then
    docker image history --format "table {{printf \"%.1000s\" .CreatedBy}}" --no-trunc $PREFIX/$REPO:$VER$SUFFIX | \
      grep info.cdev | \
      awk -FLABEL '{print $2}' | \
      xargs -L1 | \
      sed 's/^.*info.cdev=//' | \
      xargs -L1 | sed 's/,/ /g' | \
      column -t
  else
    docker image history --format "table {{printf \"%.1000s\" .CreatedBy}}" --no-trunc $PREFIX/$REPO:$VER$SUFFIX | \
      grep ENV | \
      grep INFO_DATE | \
      awk -FENV '{print $2}' | \
      xargs -L1 | \
      sed 's/INFO_//g' | \
      sed 's/DATE=//g' | \
      column -t
  fi

  true
fi

#
# stage: FILES
#
if [ $FILES -ne 0 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: FILES"

  if [ "$REPO" = "" -o "$VER" = ""  ]; then
    echo "$ID: E: require repo,ver"
    exit 1
  fi

  p=cdev-tmp-$(shuf -zer -n5 {a..z} {0..9}|col -b)
  docker create --name $p $PREFIX/$REPO:$VER > /dev/null && docker export $p | tar tv
  docker rm $p > /dev/null
fi

#
# stage: RUN
#
if [ $RUN -eq 1 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: RUN"

  if [ "$REPO" = "" ]; then
    echo "$ID: E: require repo"
    exit 1
  fi

  [[ "$VER" = "" ]] && T=latest || T=$VER$SUFFIX
  NAME=cdev-$REPO-$(shuf -zer -n5 {a..z} {0..9}|col -b)

  set -ex
  docker run --rm -ti --name $NAME $RUN_OPT_CUSTOM1 "${ARGS1[@]}" $PREFIX/$REPO:$T $RUN_OPT_CUSTOM2 ${ARGS2[*]}
  { set +ex; } 2>/dev/null
fi

#
# stage: RUN-REG
#
if [ $RUN -eq 2 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: RUN-REG"

  if [ "$REPO" = "" -o "$REGISTRY_HOST" = ""  ]; then
    echo "$ID: E: require repo,reg"
    exit 1
  fi

  [[ "$VER" = "" ]] && T=latest || T=$VER
  NAME=cdev-$REPO-$(shuf -zer -n5 {a..z} {0..9}|col -b)
  REG=$(echo $REGISTRY_HOST|awk '{print $1}'|sed -e 's#^http://##' -e 's#^https://##')
  [[ "$REGP" != "" ]] && REG=$REG/$REGP

  set -ex
  docker run --rm -ti --name $NAME $RUN_OPT_CUSTOM1 ${ARGS1[*]} $REG/$REPO:$T $RUN_OPT_CUSTOM2 ${ARGS2[*]}
  { set +ex; } 2>/dev/null
fi

#
# stage: RUN-K8S
#
if [ $RUN -eq 3 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: RUN-K8S"

  if [[ -z $REPO ]] || [[ -z $REGISTRY_HOST ]]; then
    echo "$ID: E: require repo,reg"
    exit 1
  fi

  [[ -z $VER ]] && T=latest || T=$VER
  [[ -z ${ARGS2[*]} ]] && C="" || C="--command -- ${ARGS2[*]}"
  NAME=cdev-$REPO-$(shuf -zer -n5 {a..z} {0..9}|col -b)
  REG=$(echo $REGISTRY_HOST|awk '{print $1}'|sed -e 's#^http://##' -e 's#^https://##')
  [[ -n $REGP ]] && REG=$REG/$REGP

  set -ex
  kubectl run $NAME --rm -ti --image=$REG/$REPO:$T --image-pull-policy=Always --restart=Never ${ARGS1[*]} $C
  { set +ex; } 2>/dev/null
fi

#
# stage: EXEC
#
if [ $EXEC -eq 1 ]; then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: EXEC"

  if [ "$REPO" = "" ]; then
    echo "$ID: E: require repo"
    exit 1
  fi

  [[ "$VER" = "" ]] && T=latest || T=$VER
  [[ "${ARGS2[*]}" = "" ]] && C="bash" || C="${ARGS2[*]}"
  NAME=$(docker container list --format "{{.Image}} {{.Names}} {{.ID}}"|grep "$PREFIX/$REPO:$T cdev-$REPO"|cut -f2 -d" ")

  if [ "$NAME" != "" ]; then
    set -ex
    docker container exec -ti $NAME $C
    { set +ex; } 2>/dev/null
  else
    echo "$ID: E: unable to find running container: image=$PREFIX/$REPO:$T name=cdev-$REPO-xxxxx"
  fi
fi
