# Example queries

Once neo4j is running (see the [README](../README.md)), you can try the queries below in the neo4j browser
at http://localhost:7474/.
You can use them as-is, or change them to explore different domains.

The results shown here come from the domain Web Graph of October, November and December 2025 (`cc-main-2025-oct-nov-dec`).
Most queries also work on the host Web Graph, where each node is a host instead of a domain.

## Indexes

The Web Graph neo4j database already comes with indexes.
They speed up queries by finding the matching nodes without scanning the whole graph.

You can list them with:

```cypher
SHOW INDEXES
```

You should see four indexes on the host Web Graph, and five on the domain Web Graph, all in state `ONLINE`.
On the host Web Graph the output looks like this (the names of the two `LOOKUP` indexes may differ on your database):

```
id  name              state   type    entityType    properties    readCount  lastRead
--  ----------------  ------  ------  ------------  ------------  ---------  --------------------
3   host_parts_index  ONLINE  RANGE   NODE          [host_parts]  1009       2026-02-24T11:55:55Z
4   id_index          ONLINE  RANGE   NODE          [id]          0          -
2   index_1b9dcc97    ONLINE  LOOKUP  RELATIONSHIP  -             0          -
1   index_460996c0    ONLINE  LOOKUP  NODE          -             4          2026-02-24T11:21:27Z
```

The domain Web Graph has the same indexes, plus one on the `num_hosts` property:

```
name              state   type   entityType  properties
----------------  ------  -----  ----------  -----------
num_hosts_index   ONLINE  RANGE  NODE        [num_hosts]
```

An index whose state is `POPULATING` is still being built: queries work, but may be slower until it is `ONLINE`.

If the indexes are missing, you can create them with:

```cypher
CREATE INDEX host_parts_index FOR (n:Node) ON (n.host_parts);
CREATE INDEX id_index FOR (n:Node) ON (n.id);
// domain Web Graph only
CREATE INDEX num_hosts_index FOR (n:Node) ON (n.num_hosts);
```

## Find the domains with the largest number of hosts

This query works on the domain Web Graph only, because the host Web Graph has no `num_hosts` property.

```cypher
MATCH (n:Node)
WHERE n.num_hosts IS NOT NULL
RETURN n.host_parts AS domain, n.num_hosts AS num_hosts
ORDER BY num_hosts DESC
LIMIT 10
```

Result:

```
domain                  num_hosts
----------------------  ---------
["com", "blogspot"]     4048701
["com", "wordpress"]    2043731
["biz", "hub"]          1553903
["com", "uptodown"]     918480
["com", "tumblr"]       698956
["com", "weebly"]       570399
["com", "bandcamp"]     491727
["com", "wixsite"]      489261
["kr", "adgo"]          474388
["com", "list-manage"]  454377
```

## Count the outgoing links of a domain

Domain names are stored in reverse order, split on dots: `commoncrawl.org` is `["org", "commoncrawl"]`.
Replace it with your own domain to try it.

```cypher
MATCH (source:Node)
WHERE source.host_parts = ['org', 'commoncrawl']
WITH source
MATCH (source)-[r]->(target:Node)
RETURN source.host_parts AS source_domain,
       COUNT(target) AS outlink_count
ORDER BY outlink_count DESC
LIMIT 20
```

Result:

```
source_domain           outlink_count
----------------------  -------------
["org", "commoncrawl"]  339
```

## List the domains a domain links to

This query returns 10 domains linked from `commoncrawl.org`, sorted by top-level domain.

```cypher
MATCH (source:Node)-[r]->(target:Node)
WHERE source.host_parts = ['org', 'commoncrawl']
RETURN target.host_parts AS domain
ORDER BY domain[0]
LIMIT 10
```

Result:

```
domain
------------------------------
["ai", "spawning"]
["ai", "thealliance"]
["ai", "eleuther"]
["ai", "readyai"]
["ai", "eventual"]
["au", "com", "spatialsource"]
["be", "youtu"]
["blog", "liyanxu"]
["ca", "citizenlab"]
["cc", "neurips"]
```

## Count the incoming links of a domain

```cypher
MATCH (target:Node)
WHERE target.host_parts = ['org', 'commoncrawl']
WITH target
MATCH (source:Node)-[r]->(target)
RETURN target.host_parts AS target_domain,
       COUNT(source) AS backlink_count
ORDER BY backlink_count DESC
LIMIT 20
```

Result:

```
target_domain           backlink_count
----------------------  --------------
["org", "commoncrawl"]  1552
```

## List the domains linking to a domain

This query returns 10 domains that link to `commoncrawl.org`, in reverse alphabetical order.

```cypher
MATCH (source:Node)-[r]->(target:Node)
WHERE target.host_parts = ['org', 'commoncrawl']
RETURN source.host_parts AS domain
ORDER BY domain DESC
LIMIT 10
```

Result:

```
domain
------------------------------------
["zone", "axion"]
["za", "co", "stuff"]
["za", "co", "fastcompany"]
["xyz", "wildpeaches"]
["xyz", "thefutureofworkinstitute"]
["xyz", "terminallyonchain"]
["xyz", "pluvial"]
["xyz", "imran"]
["xyz", "chainofthought"]
["wtf", "zrt"]
```

## Get in touch

We welcome feedback and suggestions.
You can reach us through our [contact form](https://commoncrawl.org/contact-us), on our
[Discord server](https://discord.gg/njaVFh7avF), or by [opening an issue](https://github.com/commoncrawl/cc-web-graph-neo4j/issues)
in this repository.
If you find this project useful, feel free to star it on GitHub.
