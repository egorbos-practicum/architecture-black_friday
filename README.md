# pymongo-api

## Как запустить

Переходим в директорию sharding-repl-cache

```shell
cd sharding-repl-cache
```

Запускаем mongodb и приложение

```shell
docker compose up -d
```

Инициализируем кластер mongodb выполнив скрипт

```shell
./mongo-init.sh
```

Либо вручную выполнив поэтапно следующие команды

```shell
# Инициализация конфигурационных серверов
docker compose exec -T mongodb-config mongosh <<EOF
rs.initiate({
    _id: "rs0",
    configsvr: true,
    members: [
        { _id: 0, host: "mongodb-config:27017" },
        { _id: 1, host: "mongodb-config1:27017" },
        { _id: 2, host: "mongodb-config2:27017" }
    ]
});
EOF
```

```shell
# Инициализация шарда №1
docker compose exec -T mongodb-shard1 mongosh <<EOF
rs.initiate({
    _id: "rs1",
    members: [
        { _id: 0, host: "mongodb-shard1:27017" },
        { _id: 1, host: "mongodb-shard1-1:27017" },
        { _id: 2, host: "mongodb-shard1-2:27017" },
        { _id: 3, host: "mongodb-shard1-3:27017" }
    ]
});
EOF
```

```shell
# Инициализация шарда №2
docker compose exec -T mongodb-shard2 mongosh <<EOF
rs.initiate({
    _id: "rs2",
    members: [
        { _id: 0, host: "mongodb-shard2:27017" },
        { _id: 1, host: "mongodb-shard2-1:27017" },
        { _id: 2, host: "mongodb-shard2-2:27017" },
        { _id: 3, host: "mongodb-shard2-3:27017" }
    ]
});
EOF
```

```shell
# Добавление шардов
docker compose exec -T mongodb-router mongosh <<EOF
sh.addShard("rs1/mongodb-shard1:27017,mongodb-shard1-1:27017,mongodb-shard1-2:27017,mongodb-shard1-3:27017");
sh.addShard("rs2/mongodb-shard2:27017,mongodb-shard2-1:27017,mongodb-shard2-2:27017,mongodb-shard2-3:27017");
EOF
```

```shell
# Создание тестовой базы данных и включение шардинга
docker compose exec -T mongodb-router mongosh <<EOF
use somedb;
sh.enableSharding("somedb");
db.createCollection("helloDoc");
sh.shardCollection("somedb.helloDoc", { name: "hashed" });
EOF
```

```shell
# Наполнение БД данными
docker compose exec -T mongodb-router mongosh <<EOF
use somedb;
for(var i = 0; i < 1000; i++) db.helloDoc.insertOne({age:i, name:"ly"+i});
EOF
```

```shell
# Проверка распределения данных по шардам
docker compose exec -T mongodb-router mongosh <<EOF
use somedb;
db.helloDoc.getShardDistribution();
EOF
```

## Как проверить

### Если вы запускаете проект на локальной машине

Откройте в браузере http://localhost:8080

### Если вы запускаете проект на предоставленной виртуальной машине

Узнать белый ip виртуальной машины

```shell
curl --silent http://ifconfig.me
```

Откройте в браузере http://<ip виртуальной машины>:8080

## Доступные эндпоинты

Список доступных эндпоинтов, swagger http://<ip виртуальной машины>:8080/docs