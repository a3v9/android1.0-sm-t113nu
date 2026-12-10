# Build host for AOSP 1.0: Ubuntu 12.04 (amd64 + multilib), gcc 4.4, JDK 5.
# Same package set FroyoComb's envsetup.sh installs for 12.04.
FROM ubuntu:12.04

RUN sed -Ei 's|https?://[a-z.]*archive\.ubuntu\.com|http://old-releases.ubuntu.com|g; s|https?://security\.ubuntu\.com|http://old-releases.ubuntu.com|g' /etc/apt/sources.list \
 && apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      gnupg flex bison gperf build-essential gcc-multilib g++-multilib zip unzip curl wget \
      python python-markdown xsltproc libc6-dev libncurses5-dev:i386 x11proto-core-dev \
      libx11-dev:i386 libreadline6-dev:i386 libgl1-mesa-dev gcc-4.4 g++-4.4 \
      gcc-4.4-multilib g++-4.4-multilib mingw32 tofrodos libxml2-utils zlib1g-dev lib32z1-dev \
      git-core ca-certificates patch \
 && ln -sf /usr/lib/i386-linux-gnu/mesa/libGL.so.1 /usr/lib/i386-linux-gnu/libGL.so \
 && rm -rf /var/lib/apt/lists/*

# AOSP 1.0 builds all host tools with -m32, and gcc-4.4 on 12.04 only looks in
# /usr/lib32 for 32-bit libraries, not in the multiarch dirs where the :i386
# -dev packages put them. Mirror them into /usr/lib32. A few modules (e.g.
# clearsilver's libneo_cgi) set LOCAL_NO_DEFAULT_COMPILER_FLAGS and build
# 64-bit instead, so the native zlib1g-dev is installed too.
RUN for d in /usr/lib/i386-linux-gnu /lib/i386-linux-gnu; do \
      for f in "$d"/lib*.so "$d"/lib*.so.* "$d"/lib*.a; do \
        [ -e "$f" ] || continue; \
        [ -e "/usr/lib32/$(basename "$f")" ] || ln -s "$f" /usr/lib32/; \
      done; \
    done \
 && echo 'int main(){return 0;}' > /tmp/t.c \
 && gcc-4.4 -m32 /tmp/t.c -o /tmp/t -lz -lncurses -lreadline -lX11 \
 && gcc-4.4 /tmp/t.c -o /tmp/t -lz \
 && rm /tmp/t /tmp/t.c

# Sun JDK 1.5.0_22 (AOSP 1.0 refuses anything else). Same file and checksum as
# FroyoComb's envsetup.sh.
RUN wget -q -O /tmp/jdk5.bin https://archive.org/download/jdk-1_5_0_22-linux-i586/jdk-1_5_0_22-linux-amd64.bin \
 && echo "5383e5e28872a1c7e75e9df40d931797e8bef1e11d49f662492da2b75f7cc3c0  /tmp/jdk5.bin" | sha256sum -c - \
 && chmod +x /tmp/jdk5.bin && cd /tmp && (yes | ./jdk5.bin >/dev/null) \
 && mkdir -p /usr/lib/jvm && mv /tmp/jdk1.5.0_22 /usr/lib/jvm/ && rm /tmp/jdk5.bin \
 && for i in /usr/lib/jvm/jdk1.5.0_22/bin/*; do ln -sf "$i" /usr/bin/$(basename "$i"); done \
 && java -version

ENV USER=builder
WORKDIR /src
