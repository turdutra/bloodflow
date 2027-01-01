# Built in one stage, run in another: the final image has no compiler in it.
FROM debian:trixie-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git clang lld && rm -rf /var/lib/apt/lists/*
# Installer and compiler are both checked: the first against the sum below, the second by the installer.
ARG BLOOD_VERSION=0.0.24
ARG INSTALLER_SHA256=274a4dcb8b763c0f565110f77aa764f26b1d46dd071cbed569ecf195ede8adb3
RUN curl -fsSL "https://raw.githubusercontent.com/anomalyco/blood/v${BLOOD_VERSION}/tools/install/install.sh" -o /tmp/install.sh \
 && echo "${INSTALLER_SHA256}  /tmp/install.sh" | sha256sum -c - \
 && sh /tmp/install.sh --version "${BLOOD_VERSION}" --root /root/.blood
ENV PATH=/root/.blood/bin:$PATH
WORKDIR /src
COPY package.blood package.lock ./
RUN blood pkg fetch
COPY src ./src
# For a processor without AVX2 (before about 2013): --build-arg BLOOD_CPU=generic
ARG BLOOD_CPU=
COPY sandbox/bf-box.c ./
RUN clang -O2 -Wall -Wextra -Werror -D_FORTIFY_SOURCE=2 -fstack-protector-strong -o /bf-box bf-box.c
RUN if [ -n "$BLOOD_CPU" ]; then export BLOOD_CPU; else unset BLOOD_CPU; fi; blood build bloodflow.main -o /bloodflow

FROM debian:trixie-slim AS run
LABEL org.opencontainers.image.source=https://github.com/turdutra/bloodflow org.opencontainers.image.licenses=MIT
# ffmpeg does the work; curl talks to other services; python3 hashes passwords, handles archives
# and runs Python scripts; libarchive, poppler and exiftool are for comics, PDFs and photos; tesseract reads scanned
# pages and qpdf puts what they say into the PDF; tini passes signals on and clears up finished programs; tzdata is for schedules.
# Languages for scans, by tesseract's names: tesseract-ocr-NAME has to be a package of Debian.
ARG OCR_LANGUAGES="eng deu fra ita por spa"
# Debian's ffmpeg brings the drivers for drawing on a screen (Mesa, LLVM, Z3), 195 MB that nothing here
# loads. They are never unpacked, and the last line fails the build if a program does miss a library.
RUN printf 'path-exclude=/usr/lib/*/%s\n' 'libLLVM*' 'libgallium*' 'libz3*' 'dri/*_dri.so' > /etc/dpkg/dpkg.cfg.d/no-screen \
 && apt-get update && apt-get install -y --no-install-recommends ffmpeg curl python3 ca-certificates tzdata tini libarchive-tools poppler-utils libimage-exiftool-perl tesseract-ocr qpdf $(printf 'tesseract-ocr-%s ' $OCR_LANGUAGES) && rm -rf /var/lib/apt/lists/* && date +%s > /etc/bloodflow-built \
 && for p in ffmpeg ffprobe curl python3 bsdtar pdftotext pdftoppm tesseract qpdf; do if ldd "/usr/bin/$p" | grep "not found"; then echo "$p lacks a library"; exit 1; fi; done
COPY --from=build /bloodflow /bf-box /usr/local/bin/
# 568 is the "apps" user on TrueNAS. Override it with `user:` to match who owns your media.
RUN mkdir -m 700 /data && chown 568:568 /data
USER 568:568
ENV BF_DATA=/data BF_HOST=0.0.0.0 BF_PORT=19200
EXPOSE 19200
VOLUME /data
# A login request (401) counts as healthy, an error of the server (500) or no answer (000) does not.
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s CMD case "$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:${BF_PORT}/")" in 5*|000) exit 1;; esac
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/bloodflow"]
