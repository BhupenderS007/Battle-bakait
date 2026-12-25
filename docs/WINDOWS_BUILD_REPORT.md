# Windows build
- File: BattleBakait.exe, 130633264 bytes, 64-bit, all game data inside the file
- SHA-256: 5a9638b9a94d8887fb8891b29862f79d0a8df048e2d5f77165ed0d93bd961e86
- Export: Godot 4.6.3 release template, no errors
- Run test: started under Wine 9 with software rendering, played a 2 v 2 match for 8 seconds, drew the screen correctly and closed itself.
- Workaround used: Godot makes a system call that Wine 9 crashes on. A temporary test copy had 3 bytes changed to avoid it. The shipped file is unchanged and has not itself been run.
- Not tested on real Windows. The file is not code-signed, so SmartScreen may warn.
- Self-check on your PC: `BattleBakait.exe -- --smoke=C:/Users/Public/shot.png` plays a match, saves a picture and quits.
