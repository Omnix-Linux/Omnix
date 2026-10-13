# RAWmakase (pch/rawmakase, MIT), a Rust RAW photo editor: the unmodified
# upstream x86_64-linux tarball, run through nix-ld and the FHS tree in the
# same IceWM session as tests/apps-gui.nix.
{ pkgs, guiTest }:
let
  version = "0.2.4";
  # Hash matches the release's SHA256SUMS.
  tarball = pkgs.fetchurl {
    url = "https://github.com/pch/rawmakase/releases/download/v${version}/rawmakase-${version}-x86_64-linux.tar.gz";
    hash = "sha256-VLl6PekAJ31yjD/vARgtrXtkw5baXiCKPBXG7+3IBaY=";
  };
in
guiTest "rawmakase" { } ''
  # The tarball is a /usr tree: usr/bin/rawmakase execs usr/lib/rawmakase/rawmakase.
  machine.succeed("mkdir -p /opt/rawmakase")
  machine.succeed("tar -xzf ${tarball} -C /opt/rawmakase --strip-components=1")

  with subtest("--version runs"):
      print(machine.succeed("/opt/rawmakase/bin/rawmakase --version"))
      machine.succeed("/opt/rawmakase/bin/rawmakase --version | grep -q 'rawmakase ${version}'")

  with subtest("main window appears"):
      # A transient unit, so the app outlives the shell that started it.
      machine.succeed(
          "systemd-run --unit=rawmakase -E DISPLAY=:0 -E LIBGL_ALWAYS_SOFTWARE=1 -E HOME=/root"
          # Its launcher script needs coreutils (dirname); transient units get a bare PATH.
          " -E PATH=/run/current-system/sw/bin"
          " /opt/rawmakase/bin/rawmakase"
      )
      machine.wait_until_succeeds("DISPLAY=:0 xdotool search --onlyvisible --name RAWmakase", timeout=120)
      machine.succeed("sleep 10")
      machine.succeed("systemctl is-active rawmakase")
      print(machine.succeed("DISPLAY=:0 xdotool search --onlyvisible --name RAWmakase getwindowname %@"))
      machine.screenshot("rawmakase")
''
