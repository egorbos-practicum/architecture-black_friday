#!/bin/bash

echo "Инициализация конфигурационного сервера"
docker compose exec -T mongodb-config mongosh <<EOF
rs.initiate({
    _id: "rs0",
    configsvr: true,
    members: [
        { _id: 0, host: "mongodb-config:27017" }
    ]
});
EOF

echo "Ожидаем 1 секунду"
sleep 1

echo "Инициализация шарда №1"
docker compose exec -T mongodb-shard1 mongosh <<EOF
rs.initiate({
    _id: "rs1",
    members: [
        { _id: 0, host: "mongodb-shard1:27017" }
    ]
});
EOF

echo "Ожидаем 1 секунду"
sleep 1

echo "Инициализация шарда №2"
docker compose exec -T mongodb-shard2 mongosh <<EOF
rs.initiate({
    _id: "rs2",
    members: [
        { _id: 0, host: "mongodb-shard2:27017" }
    ]
});
EOF

echo "Ожидаем 5 секунд"
sleep 5

echo "Добавление шардов"
docker compose exec -T mongodb-router mongosh <<EOF
sh.addShard("rs1/mongodb-shard1:27017");
sh.addShard("rs2/mongodb-shard2:27017");
EOF

echo "Создание тестовой базы данных и включение шардинга"
docker compose exec -T mongodb-router mongosh <<EOF
use somedb;
sh.enableSharding("somedb");
db.createCollection("helloDoc");
sh.shardCollection("somedb.helloDoc", { name: "hashed" });
EOF

echo "Наполнение БД данными"
docker compose exec -T mongodb-router mongosh <<EOF
use somedb;
for(var i = 0; i < 1000; i++) db.helloDoc.insertOne({age:i, name:"ly"+i});
EOF

echo "Проверка распределения данных по шардам"
docker compose exec -T mongodb-router mongosh <<EOF
use somedb;
db.helloDoc.getShardDistribution();
EOF