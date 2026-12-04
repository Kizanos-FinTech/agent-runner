PREFIX ?= /usr
LIBDIR = $(DESTDIR)$(PREFIX)/lib/kizano-agent-runner
SHAREDIR = $(DESTDIR)$(PREFIX)/share/kizano-agent-runner

.PHONY: all install check deb clean

# The scripts need no build.
all:

install:
	install -D -m 0755 sbin/agent-net $(LIBDIR)/agent-net
	install -D -m 0755 sbin/agent-runner-loop $(LIBDIR)/agent-runner-loop
	install -D -m 0644 config/opencode/opencode.jsonc $(SHAREDIR)/opencode/opencode.jsonc
	install -D -m 0644 config/opencode/ci-mode.md $(SHAREDIR)/opencode/ci-mode.md
	install -D -m 0644 config/AGENTS.md $(SHAREDIR)/AGENTS.md

# dh_auto_test runs this during the package build.
check:
	shellcheck sbin/agent-net sbin/agent-runner-loop debian/kizano-agent-runner.init

deb:
	dpkg-buildpackage -us -uc -b
	mkdir -p dist
	mv ../kizano-agent-runner_*_all.deb dist/

clean:
	rm -rf dist
