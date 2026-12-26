FROM	rust:1.100-trixie AS rodger-build

RUN	apt-get update \
	&& apt-get install git -y \
	&& mkdir -p /rodger-build \
	&& git clone --depth 1 --branch 0.12.1 https://codeberg.org/raidriar/Rodger /rodger-build/Rodger \
	&& cd /rodger-build/Rodger \
	&& tar -czvf /rodger-build/rodger.tar.gz . \
	&& cargo build --release

FROM	debian:trixie-slim

LABEL	author="Voxel Bone Cloud" maintainer="github@voxelbone.cloud"
LABEL	org.opencontainers.image.source=https://github.com/voxelbonecloud/resonite-headless-docker
LABEL	org.opencontainers.image.description="Docker image based on Debian trixie Slim image with .NET 10 for hosting Resonite Headless servers. Supports automatic modding of the Headless."
LABEL	org.opencontainers.image.licenses=MIT-0
LABEL	org.opencontainers.image.authors="Voxel Bone Cloud"

RUN	apt-get update \
	&& apt-get install curl -y \
	&& curl https://packages.microsoft.com/config/debian/13/packages-microsoft-prod.deb -o /tmp/packages-microsoft-prod.deb \
	&& dpkg -i /tmp/packages-microsoft-prod.deb \
	&& rm /tmp/packages-microsoft-prod.deb \
	&& dpkg --add-architecture i386 \
	&& apt-get update \
	&& apt-get install git lib32gcc-s1 libfreetype6 dotnet-runtime-10.0 dotnet-runtime-11.0 libmsquic gettext-base -y \
	&& rm -r /var/lib/apt/lists/* \
	&& groupadd -g 1000 container \
	&& useradd -u 1000 -g 1000 -m -d /home/container -s /bin/bash container

COPY	./scripts /scripts

RUN	mkdir -p /tools/rodger
COPY	--from=rodger-build /rodger-build/Rodger/target/release/rodger /tools/rodger/rodger
COPY	--from=rodger-build /rodger-build/rodger.tar.gz /tools/rodger/rodger.tar.gz

RUN	chmod +x /scripts/*

RUN	mkdir /Logs \
	&& chown -R container:container /Logs

RUN	mkdir /Config \
	&& chown -R container:container /Config

RUN	mkdir -p /home/container/.config/Rodger \
	mkdir -p /home/container/.cache \
	mkdir -p /home/container/.local/state \
	&& chown -R container:container /home/container/.cache \
	&& chown -R container:container /home/container/.config/Rodger \
	&& chown -R container:container /home/container/.local/state

COPY	./templates/engineconfig/Config.json /tools/Config.json
COPY	./templates/engineconfig/ConfigPortrange.json /tools/ConfigPortrange.json
RUN	chown -R container:container /home/container/.config

RUN	mkdir -p /RML /RML/rml_mods /RML/rml_libs /RML/rml_config \
	&& chown -R container:container /RML

USER	container
ENV	USER=container 
ENV	HOME=/home/container
ENV	DEBIAN_FRONTEND=noninteractive

WORKDIR	/home/container

STOPSIGNAL SIGINT

ENTRYPOINT ["/scripts/update-resonite.sh"]
CMD ["/scripts/launch-resonite.sh"]
