#!/usr/bin/env bash
# Start a minimal sharded MongoDB (one config server, one shard, one mongos) in
# a single container, run the sharding scripts through mongos, and check that
# they report the sharded collection. Used by .github/workflows/test.yml.
set -euo pipefail

CID=dmc-shard
NS=dmc.orders

mongo_eval() { # mongo_eval <port> <javascript>
  docker exec "$CID" mongosh --port "$1" --quiet --eval "$2"
}

wait_for() { # wait_for <port> <javascript that exits non-zero until ready>
  for _ in $(seq 1 60); do
    if mongo_eval "$1" "$2" >/dev/null 2>&1; then return 0; fi
    sleep 1
  done
  echo "::error::port $1 never became ready"; docker exec "$CID" sh -c 'tail -n 30 /tmp/*.log' || true; exit 1
}

PRIMARY='if (!db.hello().isWritablePrimary) quit(1)'

docker run -d --name "$CID" mongo:7 sleep infinity >/dev/null
docker exec "$CID" mkdir -p /tmp/cfg /tmp/s0
docker exec "$CID" mongod --configsvr --replSet cfg --port 27019 --dbpath /tmp/cfg --fork --logpath /tmp/cfg.log >/dev/null
docker exec "$CID" mongod --shardsvr --replSet s0 --port 27018 --dbpath /tmp/s0 --fork --logpath /tmp/s0.log >/dev/null
mongo_eval 27019 'rs.initiate({_id: "cfg", configsvr: true, members: [{_id: 0, host: "localhost:27019"}]})' >/dev/null
mongo_eval 27018 'rs.initiate({_id: "s0", members: [{_id: 0, host: "localhost:27018"}]})' >/dev/null
wait_for 27019 "$PRIMARY"
wait_for 27018 "$PRIMARY"
docker exec "$CID" mongos --configdb cfg/localhost:27019 --port 27017 --fork --logpath /tmp/mongos.log >/dev/null
wait_for 27017 'db.runCommand({ping: 1})'
mongo_eval 27017 'sh.addShard("s0/localhost:27018")' >/dev/null
mongo_eval 27017 'sh.enableSharding("dmc")' >/dev/null
mongo_eval 27017 "sh.shardCollection('$NS', {_id: 'hashed'})" >/dev/null
mongo_eval 27017 "db.getSiblingDB('dmc').orders.insertMany(Array.from({length: 100}, (_, i) => ({n: i})))" >/dev/null

export DMC_MONGO_CMD="docker exec -i $CID sh -c \"cat > /tmp/dmc.js && mongosh --port 27017 --quiet /tmp/dmc.js\""
python3 bin/dmc-dba mongodb sharding --report md --out reports-sharded

# Exit code 0 is not enough: the scripts must actually see the collection.
report=$(ls reports-sharded/*.md)
cat "$report"
for script in balancer-status chunk-distribution; do
  section=$(sed -n "/^## .* $script /,/^## .*balancer-status\|^## .*chunk-distribution/p" "$report")
  grep -q "$NS" <<<"$section" || { echo "::error::$script does not report $NS"; exit 1; }
done
if grep -qE 'unknown uuid|Error:|not connected to a mongos' "$report"; then
  echo "::error::sharding report contains an error"; exit 1
fi
