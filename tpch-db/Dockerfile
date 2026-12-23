FROM postgres:18 AS build
RUN apt-get update && apt-get install -y --no-install-recommends gcc make libc6-dev curl ca-certificates
WORKDIR /kit
RUN curl -sSfL https://github.com/gregrahn/tpch-kit/archive/852ad0a5ee31ebefeed884cea4188781dd9613a3.tar.gz | tar xz --strip-components=1
# gnu89: the kit's old C does not compile under gcc 14 defaults
RUN cd dbgen && make CC="gcc -std=gnu89" MACHINE=LINUX DATABASE=POSTGRESQL dbgen

FROM postgres:18
COPY --from=build /kit/dbgen/dbgen /kit/dbgen/dists.dss /kit/EULA.txt /tpch/
COPY --from=build /kit/dbgen/dss.ddl /tpch/tables.sql
COPY keys.sql /tpch/
COPY init.sh /docker-entrypoint-initdb.d/
