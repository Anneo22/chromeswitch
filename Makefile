APP   := $(HOME)/Applications/ChromeSwitch.app
LABEL := io.github.anneo22.chromeswitch
AGENT := $(HOME)/Library/LaunchAgents/$(LABEL).plist

build:
	mkdir -p build/ChromeSwitch.app/Contents/MacOS
	swiftc -O main.swift -o build/ChromeSwitch.app/Contents/MacOS/ChromeSwitch
	cp Info.plist build/ChromeSwitch.app/Contents/
	codesign --force --sign - build/ChromeSwitch.app

install: build uninstall
	mkdir -p $(dir $(APP)) $(dir $(AGENT))
	cp -R build/ChromeSwitch.app $(APP)
	plutil -create xml1 $(AGENT)
	plutil -insert Label -string $(LABEL) $(AGENT)
	plutil -insert ProgramArguments -array $(AGENT)
	plutil -insert ProgramArguments.0 -string $(APP)/Contents/MacOS/ChromeSwitch $(AGENT)
	plutil -insert RunAtLoad -bool true $(AGENT)
	launchctl bootstrap gui/$$(id -u) $(AGENT)

uninstall:
	launchctl bootout gui/$$(id -u)/$(LABEL) 2>/dev/null || true
	rm -rf $(APP) $(AGENT)

.PHONY: build install uninstall
