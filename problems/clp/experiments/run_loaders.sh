#!/bin/bash
# Comparacion de los cargadores de un ULD (bsg, grasp, rvcs) dentro del mismo framework, con y sin
# la fase de reduccion. Reanudable: un directorio terminado con el mismo binario no se repite.
#
# uso: run_loaders.sh <salida> [JOBS]      (JOBS por defecto: nucleos - 2)
#   INSTANCES: training (por defecto) o Final_instances
#   SETTINGS:  por defecto "paquay adapted one";  REPS: semillas, por defecto "1 2"
#   TIMES:     limites de tiempo t, por defecto "0.1 0.05 1"
# resumen: summarize_loaders.py <salida>
# Los limites son de tiempo de CPU: comparar solo corridas de la misma maquina y tanda.
set -e
ROOT=$(cd "$(dirname "$0")/../../.." && pwd)
OUT=$(mkdir -p "$1" && cd "$1" && pwd)
N=$(nproc); export JOBS=${2:-$(( N>2 ? N-2 : 1 ))}
export INSTANCES=${INSTANCES:-training}
SETTINGS=${SETTINGS:-paquay adapted one}; REPS=${REPS:-1 2}; TIMES=${TIMES:-0.1 0.05 1}
mkdir -p $ROOT/build && (cd $ROOT/build && cmake .. -DCMAKE_BUILD_TYPE=Release > /dev/null && make BSG_ULD > /dev/null)
export BIN=$OUT/BSG_ULD
cp $ROOT/build/BSG_ULD $BIN
MD5=$(md5sum $BIN | cut -c1-32)
{ echo "fecha: $(date -u)"; echo "commit: $(cd $ROOT && git rev-parse HEAD)"; echo "binario: $MD5"
  echo "instancias: $INSTANCES"; echo "procesos en paralelo: $JOBS"; lscpu; } > $OUT/environment.txt
run(){ # run <nombre> <escenario> <opciones...>
	local d=$OUT/$1 conf=$2; shift 2
	[ -f $d/.done ] && [ "$(cat $d/.done)" = "$MD5" ] && return
	rm -rf $d
	$ROOT/problems/clp/experiments/run_uld.sh $conf $d "$@"
	echo $MD5 > $d/.done; echo "$(date -u +%H:%M) $(basename $d)"
}
for t in $TIMES; do for r in $REPS; do for v in $SETTINGS; do for red in red nored; do
	x=""; [ $red = nored ] && x="--no_eliminate"
	run $v.bsg.$red.t$t.r$r $v -t $t $x
	run $v.grasp.$red.t$t.r$r $v -t $t $x --loader grasp --grasp_d 0.8 --seed $r
	run $v.rvcs.$red.t$t.r$r $v -t $t $x --loader rvcs --grasp_d 0.5 --seed $r
done; done; done; done
