ARG DEVCON_REF_IMAGE
FROM ${DEVCON_REF_IMAGE}
USER root
COPY devcon-firewall /usr/local/bin/devcon-firewall
# "" = no arguments allowed, so the agent cannot point it at a list of its own
RUN chmod 0755 /usr/local/bin/devcon-firewall \
 && printf 'node ALL=(root) NOPASSWD: /usr/local/bin/devcon-firewall ""\n' > /etc/sudoers.d/devcon-firewall \
 && chmod 0440 /etc/sudoers.d/devcon-firewall \
 && visudo -cf /etc/sudoers.d/devcon-firewall \
 && mkdir -p /devcon/base /devcon/config
USER node
