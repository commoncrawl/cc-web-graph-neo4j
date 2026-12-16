# cc-web-graph-neo4j

This repo contains documentation and code related to the Common Crawl Foundation's [Web Graphs](https://commoncrawl.org/web-graphs),
stored in a [neo4j graph database](https://neo4j.com/).
We have been computing these web graphs since 2018, and currently every crawl has
a web graph covering the previous 3 crawls.

These graphs are computed by the [WebGraph Framework](https://webgraph.di.unimi.it/). Historically CCF only distributed these graphs in a
not-commonly-used format.
This repo contains instructions for downloading and using the graphs in neo4j form.
The code to convert from the WebGraph Framework format to neo4j is not published yet.

## Status

This project is in beta-testing. Please give it a try with the one Web Graph we've converted: we provide both the domain and host version.

The host Web Graph contains each hostname as a separate node, and links between them as edges.
The domain Web Graph is built by aggregating the host graph at the pay-level domain (PLD) level based on the public suffix
list maintained on publicsuffix.org.

> [!TIP]
> We are collecting feedback on the instructions and the code, and will be making improvements based on your needs and suggestions.
> Eventually we will provide all of our web graphs in neo4j format.

## Motivation

These papers give good examples of what web graphs are useful for:

- Bharat, Krishna, et al. "Who links to whom: Mining linkage between web sites." Proceedings 2001 IEEE International
  Conference on Data Mining. IEEE, 2001.
- Somboonviwat, Kulwadee, Masaru Kitsuregawa, and Takayuki Tamura. "Simulation study of language specific web crawling."
  21st International Conference on Data Engineering Workshops (ICDEW'05). IEEE, 2005.
- Lehmberg, Oliver, Robert Meusel, and Christian Bizer. "Graph structure in the web: aggregated by pay-level domain."
  Proceedings of the 2014 ACM conference on Web science. 2014.

## Hardware Requirements

We recommend 2–4 CPU cores or more, 16–32 GB of memory, and ample storage -- 512GB to 1TB.

## Docker container

These instructions set up a neo4j image inside a docker container.
The container is configured to accept exec operations as described in this README.

```
mkdir -p data/neo4j_db data/import data/export logs plugins
PW=asdfasdf CONAME=web-graph-neo4j bash create.sh
docker stop web-graph-neo4j
```

> [!IMPORTANT]
> Buglet: `logs/`, `data/neo4j_db` end up owned by user:group 7474:7474

The proper way to fix the permissions is to create a user with that uid/gid on the host and chown the directories to
that user.

```shell
sudo groupadd -g 7474 neo4j
sudo useradd -u 7474 -g 7474 neo4j;
sudo chown -R neo4j:neo4j data logs
```

You could also add your own user to group neo4j for simplified access.

At this point you have a container (with Neo4J not running yet) that you can stop and start and run commands in.
For example,

```
docker start web-graph-neo4j
docker exec web-graph-neo4j ls /data
docker stop web-graph-neo4j
```

Also, note that there are 3 special directories on the local disk, one for the neo4j database, one for incoming files,
and one for files created by running commands in the container. These are:

- data/neo4j_db
- data/import
- data/export

## Download and use an existing neo4j web graph

Our pre-made neo4j format web graphs are stored as neo4j dump files.
To use them, you have to download the dumps and then load them.

> [!TIP]
> Consider allocating around 500Gb-700Gb at max, for the whole process (the dump can be removed after loading it).

The dump for the domain Web Graph is ~100Gb and for the host Web Graph is 180Gb.
However, the loaded database is about 2.5-3 times the dump size, and this may increase when creating more indexes.

> [!IMPORTANT]
> neo4j community edition supports only one database per instance, so we
> strongly recommend to pick one dump to load and work with.

### Download

The dumps are very large and we recommend to use the [huggingface hub CLI](https://huggingface.co/docs/huggingface_hub/en/guides/cli).

#### Domain Web Graph

```
hf download --repo-type dataset commoncrawl/web-graph-testing-v1 --include "cc-main-2025-oct-nov-dec-domain*"
```

or from inside AWS:

```
s3://commoncrawl/projects/web-graph-testing/v1/cc-main-2025-oct-nov-dec-domain-system.dump
s3://commoncrawl/projects/web-graph-testing/v1/cc-main-2025-oct-nov-dec-domain-neo4j.dump
```

#### Host Web Graph

```
hf download --repo-type dataset commoncrawl/web-graph-testing-v1 --include "cc-main-2025-oct-nov-dec-host*"
```

or from inside AWS:

```
s3://commoncrawl/projects/web-graph-testing/v1/cc-main-2025-oct-nov-dec-host-system.dump
s3://commoncrawl/projects/web-graph-testing/v1/cc-main-2025-oct-nov-dec-host-neo4j.dump
```

### Load

This step turns the dump files into a neo4j database. Note that the database will be about 2.5X the size of the dump.

> [!NOTE]
> The dumps were created with neo4j 2025.11.2, which is the version `create.sh` uses.
> If you use a different neo4j version, loading the dumps may fail or require a migration.

Move the dumps into the import directory, renaming them to `system.dump` and `neo4j.dump`
(`neo4j-admin` looks for `<database name>.dump` in the folder it loads from).

For the domain Web Graph:

```shell
mv cc-main-2025-oct-nov-dec-domain-system.dump data/import/system.dump
mv cc-main-2025-oct-nov-dec-domain-neo4j.dump data/import/neo4j.dump
```

For the host Web Graph:

```shell
mv cc-main-2025-oct-nov-dec-host-system.dump data/import/system.dump
mv cc-main-2025-oct-nov-dec-host-neo4j.dump data/import/neo4j.dump
```

> [!IMPORTANT]
> Load and dump operations should always be performed with Neo4J in offline mode, or stopped.
> You can check using `docker exec web-graph-neo4j neo4j status`

Load the system and neo4j databases:

```shell
docker start web-graph-neo4j
docker exec web-graph-neo4j neo4j-admin database load --expand-commands system --from-path=/import --overwrite-destination=true
docker exec web-graph-neo4j neo4j-admin database load --expand-commands neo4j --from-path=/import  --overwrite-destination=true
docker stop web-graph-neo4j
```

At this point, you should see the unpacked database in `data/neo4j_db`. If you like, you can now remove the 2 dump files
in import/

### Use

The container is configured to sleep infinitely, after starting, you can "exec" to start up neo4j:

```shell
docker start web-graph-neo4j
docker exec web-graph-neo4j neo4j start
```

After, you can access it with a browser at http://localhost:7474/

#### Login credentials

Users and passwords are stored in the `system` database, so after loading `system.dump` they come from the dump,
not from the `PW` value you passed to `create.sh`.
Try logging in with user `neo4j` and password `neo4j`: if it is accepted, the browser asks you to choose a new password.

If that login fails, reset the password by temporarily disabling authentication:

```shell
docker exec web-graph-neo4j neo4j stop
docker exec web-graph-neo4j bash -c "echo 'dbms.security.auth_enabled=false' >> conf/neo4j.conf"
docker exec web-graph-neo4j neo4j start
# wait until neo4j is up (check with: docker exec web-graph-neo4j neo4j status), then:
docker exec web-graph-neo4j cypher-shell -d system "ALTER USER neo4j SET PASSWORD 'your-new-password' CHANGE NOT REQUIRED;"
docker exec web-graph-neo4j neo4j stop
docker exec web-graph-neo4j sed -i '/^dbms.security.auth_enabled=false$/d' conf/neo4j.conf
docker exec web-graph-neo4j neo4j start
```

Then log in with user `neo4j` and the password you just set.

If you want to run scripts against neo4j, write the output into /export

The web dashboard looks like:
<p align="center">
  <img src="images/dashboard_eg.jpg" alt="You might see a dashboard enabled to play with" width="800"/>
</p>

## Type of Nodes

Example Node details of `host-level` or `domain-level` Web Graph (Note: `num_hosts` is only provided in `domain-level`):

| Key        | Value                                           |
|--------------|--------------------------------------------------|
| `<id>`     | 4:5b402213-36e2-4fd4-af16-2f4de077133b:50869977 |
| num_hosts  | 2365                                            |
| host_parts | ["com", "microsoft"]                            |
| id         | "105638887"                                     |

## Credits

Our data originates from The [Web Graph](https://commoncrawl.org/web-graphs), and the insights align
with [Web Graph Statistics](https://commoncrawl.github.io/cc-webgraph-statistics/); the project presents results
on [neo4j](https://github.com/neo4j/neo4j).

## Contributing

We'd love to hear from you.
Feedback and code contributions are mostly welcome!

For example, let us know whether the instructions ran end-to-end on your machine, don't forget to note OS, RAM, disk,
and the Web Graph release you used.
Should you have ideas of analysis or queries you would like ot run on the Web Graph, please them our way as well and we
will be delighted to help you.

